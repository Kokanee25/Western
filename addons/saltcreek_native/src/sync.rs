//! A lock that a panic elsewhere doesn't poison for good (issue #1585). `Mutex::lock()` errs once a
//! thread panicked holding the lock, and an `unwrap()` there turns one panic into a cascade: every
//! later frame, every worker. Here the guard is taken back, the poison cleared (the data is plain
//! numbers and buffers, each written whole: a half-finished step is the worst left behind), and the
//! recovery counted and printed once a lock.

use std::sync::atomic::{AtomicU32, Ordering};
use std::sync::{Condvar, Mutex, MutexGuard, WaitTimeoutResult};
use std::time::Duration;

static RECOVERED: AtomicU32 = AtomicU32::new(0);

/// The lock, recovered if a panic poisoned it.
pub fn lock<T>(m: &Mutex<T>) -> MutexGuard<'_, T> {
    m.lock().unwrap_or_else(|e| {
        m.clear_poison();
        note(std::any::type_name::<T>());
        e.into_inner()
    })
}

/// `Condvar::wait_timeout` with the same recovery.
pub fn wait_timeout<'a, T>(c: &Condvar, g: MutexGuard<'a, T>, d: Duration) -> (MutexGuard<'a, T>, WaitTimeoutResult) {
    c.wait_timeout(g, d).unwrap_or_else(|e| {
        note(std::any::type_name::<T>());
        e.into_inner()
    })
}

fn note(what: &str) {
    RECOVERED.fetch_add(1, Ordering::SeqCst);
    // Not Godot's printer: this may be a worker thread.
    eprintln!("[native] a lock on {} was poisoned by a panic: recovered (#1585)", what);
}

/// How many poisoned locks were taken back (the tests, F3).
pub fn recovered() -> u32 {
    RECOVERED.load(Ordering::SeqCst)
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::Arc;

    #[test]
    fn a_poisoned_lock_doesnt_cascade() {
        let m = Arc::new(Mutex::new(vec![1, 2, 3]));
        let m2 = Arc::clone(&m);
        let r = std::thread::spawn(move || {
            let mut g = m2.lock().unwrap();
            g.push(4);
            panic!("a worker panics holding the lock (on purpose)");
        })
        .join();
        assert!(r.is_err());
        assert!(m.is_poisoned());
        let before = recovered();
        assert_eq!(*lock(&m), vec![1, 2, 3, 4]);
        assert!(recovered() > before);
        assert!(!m.is_poisoned(), "the poison is cleared: the next lock is plain");
        lock(&m).push(5);
        assert_eq!(lock(&m).len(), 5);
    }
}
