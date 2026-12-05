//! The plugin's worker threads: a few long-lived threads taking jobs off one queue. Jobs hold no
//! Godot objects; they put their result where the main thread polls for it.
//!
//! A job that panics doesn't take its worker with it (the panic is caught; the crash guard's hook
//! has noted it in panic.txt). `shutdown()` (the library unloading, lib.rs) closes the queue and
//! joins the workers; a job submitted after that runs on the caller's thread. `each()` runs a
//! borrowed closure over 0..n across the workers and the caller, returning when every index is done
//! (cloth.rs: no threads spawned per call, #1585).

use crate::sync::lock;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::mpsc::{channel, Receiver, Sender};
use std::sync::{Arc, Condvar, Mutex, OnceLock};
use std::thread::JoinHandle;

type Job = Box<dyn FnOnce() + Send + 'static>;

struct Pool {
    queue: Mutex<Option<Sender<Job>>>,
    workers: Mutex<Vec<JoinHandle<()>>>,
    threads: usize,
}

static POOL: OnceLock<Pool> = OnceLock::new();

fn pool() -> &'static Pool {
    POOL.get_or_init(|| {
        // Leave the main thread its core: the game is pinned on one.
        let threads = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(2).saturating_sub(1).clamp(1, 4);
        let (tx, rx) = channel::<Job>();
        let rx: Arc<Mutex<Receiver<Job>>> = Arc::new(Mutex::new(rx));
        let mut workers = Vec::with_capacity(threads);
        for i in 0..threads {
            let rx = Arc::clone(&rx);
            let spawned = std::thread::Builder::new().name(format!("saltcreek-worker-{}", i)).spawn(move || loop {
                // (The lock is let go before the job runs: no job can poison it.)
                let job = lock(&rx).recv();
                match job {
                    Ok(f) => {
                        let _ = catch_unwind(AssertUnwindSafe(f));
                    }
                    Err(_) => return, // the queue closed: shutdown()
                }
            });
            if let Ok(h) = spawned {
                workers.push(h);
            }
        }
        let threads = workers.len();
        Pool { queue: Mutex::new(if threads > 0 { Some(tx) } else { None }), workers: Mutex::new(workers), threads: threads.max(1) }
    })
}

/// Run `f` on a worker (or here, once the pool is shut down or had no thread).
pub fn submit(f: impl FnOnce() + Send + 'static) {
    let job: Job = Box::new(f);
    let back = match lock(&pool().queue).as_ref() {
        Some(tx) => tx.send(job).err().map(|e| e.0),
        None => Some(job),
    };
    if let Some(job) = back {
        job();
    }
}

pub fn threads() -> usize {
    pool().threads
}

/// The queue closed and every worker joined (each finishes the job it's on and those already
/// queued). Only if the pool was ever started.
pub fn shutdown() {
    let Some(p) = POOL.get() else {
        return;
    };
    drop(lock(&p.queue).take());
    let workers = std::mem::take(&mut *lock(&p.workers));
    for h in workers {
        let _ = h.join();
    }
}

/// What `each()`'s helpers share. The closure is held as a raw pointer: it lives on the caller's
/// stack, and the caller doesn't return until every helper that got in has left.
struct Each {
    f: *const (dyn Fn(usize) + Sync),
    n: usize,
    next: AtomicUsize,
    panicked: AtomicBool,
    /// (closed: the caller is done and waiting, helpers that start now don't go in; in: helpers in)
    gate: Mutex<(bool, usize)>,
    left: Condvar,
}

// SAFETY: `f` is Sync and only called while the caller waits for it (see `each`).
unsafe impl Send for Each {}
unsafe impl Sync for Each {}

impl Each {
    fn run(&self) {
        // SAFETY: called only by the caller or by a helper inside the gate, while `f` is alive.
        let f = unsafe { &*self.f };
        let r = catch_unwind(AssertUnwindSafe(|| loop {
            let i = self.next.fetch_add(1, Ordering::Relaxed);
            if i >= self.n {
                break;
            }
            f(i);
        }));
        if r.is_err() {
            self.panicked.store(true, Ordering::SeqCst);
            self.next.store(self.n, Ordering::SeqCst); // the others stop too
        }
    }
}

/// The caller's side closes the gate and waits for the helpers in it, even if it unwinds.
struct Close<'a>(&'a Each);

impl Drop for Close<'_> {
    fn drop(&mut self) {
        let mut g = lock(&self.0.gate);
        g.0 = true;
        while g.1 > 0 {
            g = self.0.left.wait(g).unwrap_or_else(|e| e.into_inner());
        }
    }
}

/// `f(i)` for every i in 0..n, each once, shared out between this thread and up to `helpers` of
/// the workers as they come free (none free: this thread does them all). Returns when all are
/// done; a panic in any of them is raised here after. Not for jobs on the pool itself that wait on
/// one another: each index runs to the end where it starts.
pub fn each(n: usize, helpers: usize, f: &(dyn Fn(usize) + Sync)) {
    let helpers = helpers.min(threads()).min(n.saturating_sub(1));
    if helpers == 0 {
        (0..n).for_each(f);
        return;
    }
    // SAFETY: the lifetime is erased only to hand the pointer to the helpers; `Close` (dropped
    // before this function returns, also on unwind) waits until no helper is inside, and helpers
    // that start after it closed never touch `f`.
    let f: &'static (dyn Fn(usize) + Sync) = unsafe { std::mem::transmute(f) };
    let st = Arc::new(Each { f, n, next: AtomicUsize::new(0), panicked: AtomicBool::new(false), gate: Mutex::new((false, 0)), left: Condvar::new() });
    {
        let close = Close(&st);
        for _ in 0..helpers {
            let st = Arc::clone(&st);
            submit(move || {
                {
                    let mut g = lock(&st.gate);
                    if g.0 {
                        return;
                    }
                    g.1 += 1;
                }
                st.run();
                let mut g = lock(&st.gate);
                g.1 -= 1;
                st.left.notify_all();
            });
        }
        st.run();
        drop(close);
    }
    if st.panicked.load(Ordering::SeqCst) {
        panic!("pool::each: a job panicked");
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn each_does_every_index_once() {
        for n in [0usize, 1, 2, 7, 1000] {
            let hits: Vec<AtomicUsize> = (0..n).map(|_| AtomicUsize::new(0)).collect();
            each(n, 4, &|i| {
                hits[i].fetch_add(1, Ordering::SeqCst);
            });
            assert!(hits.iter().all(|h| h.load(Ordering::SeqCst) == 1), "n {}", n);
        }
    }

    #[test]
    fn a_panicking_job_keeps_its_worker() {
        let before = threads();
        for _ in 0..(before * 2) {
            submit(|| panic!("a job panics (on purpose)"));
        }
        // Every worker still takes jobs.
        let (tx, rx) = channel();
        for k in 0..(before * 4) {
            let tx = tx.clone();
            submit(move || {
                let _ = tx.send(k);
            });
        }
        drop(tx);
        assert_eq!(rx.iter().count(), before * 4);
    }

    #[test]
    fn a_panic_in_each_is_raised_after_all_stop() {
        let done = AtomicUsize::new(0);
        let r = catch_unwind(AssertUnwindSafe(|| {
            each(64, 4, &|i| {
                if i == 3 {
                    panic!("one index panics (on purpose)");
                }
                done.fetch_add(1, Ordering::SeqCst);
            })
        }));
        assert!(r.is_err());
        // The borrowed counter is still ours to read: no helper is left inside.
        assert!(done.load(Ordering::SeqCst) < 64);
    }
}
