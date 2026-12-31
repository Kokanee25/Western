//! Salt Creek's native plugin (docs/DESTRUCTION_BRIEF.md). Step 1, the foundation: the extension
//! loads in Godot 4.7.2, and `NativeBench` proves the round trip the later steps live on: a job
//! runs on a worker thread with no Godot objects in it, and the main thread collects its result
//! as packed arrays (here, a voxel sphere's visible cube faces as mesh arrays).
//! Step 2, members that take damage: `VoxelMember` (member.rs) over the brick volume
//! (volume.rs, from Pixel-factory), carving (carve.rs), greedy meshing (mesh.rs) on the worker
//! pool (pool.rs).
//! The sight service (docs/briefs/more-cores.md step 3): `SightWorld` (sight.rs) over the sight
//! layers' shapes (sight_geo.rs), rays answered in batches across the pool.
//! The fire's member tick (more-cores step 8): `FireCore` (fire.rs).
//! The quit's last layer (issue #435): `QuitWatchdog` (watchdog.rs).
//! The blast's face sums (issue #538): `BlastCore` (blast.rs).
//! Crash and freeze reports (issue #624): `CrashGuard` (crash_guard.rs).
//! Our own cloth (docs/briefs/garment-cloth.md, #973): `ClothCore` (cloth_core.rs over cloth.rs).
//! The support graph's broadphase (#1239): `BoxPairs` (box_pairs.rs).
//! The skeleton's rig (sixty-people step 5b, #1496): `RigCore` (rig.rs).
//! A man's pose (sixty-people step 15, #1714): `PoseCore` (pose.rs).
//! A man's look (sixty-people step 16, #1717): `LookCore` (look.rs).
//! The structure's load solver (#2324): `LoadCore` (loads.rs).

use godot::classes::Node;
use godot::prelude::*;
use std::sync::{Arc, Mutex};
use std::thread::JoinHandle;
use sync::lock;

pub mod blast;
pub mod box_pairs;
pub mod carve;
pub mod cloth;
pub mod cloth_core;
pub mod crash_guard;
pub mod fire;
pub mod loads;
pub mod look;
pub mod member;
pub mod mesh;
pub mod pool;
pub mod pose;
pub mod rig;
pub mod sight;
pub mod sight_geo;
pub mod smoke;
pub mod sync;
pub mod volume;
pub mod voxel;
pub mod watchdog;

struct SaltCreekNative;

#[gdextension]
unsafe impl ExtensionLibrary for SaltCreekNative {
    fn on_stage_deinit(stage: InitStage) {
        // Past the cleanup that can hang (issue #435): the quit's watchdog stands down before the
        // library unloads.
        if stage == InitStage::Scene {
            // The workers joined first, while the quit's watchdog still guards a job that hangs.
            pool::shutdown();
            watchdog::stand_down();
            crash_guard::stand_down();  // (its thread ends before the library goes, #624)
        }
    }
}

/// A job's output: positions, normals and colours of every visible cube face, as triangles.
pub struct MeshJob {
    pub positions: Vec<[f32; 3]>,
    pub normals: Vec<[f32; 3]>,
    pub colours: Vec<[f32; 4]>,
    pub voxels: usize,
    pub millis: f32,
}

#[derive(GodotClass)]
#[class(base = Node)]
pub struct NativeBench {
    base: Base<Node>,
    worker: Option<JoinHandle<()>>,
    result: Arc<Mutex<Option<MeshJob>>>,
}

#[godot_api]
impl INode for NativeBench {
    fn init(base: Base<Node>) -> Self {
        NativeBench { base, worker: None, result: Arc::new(Mutex::new(None)) }
    }
}

/// A bench freed mid-job waits for its thread (#1585): none is left running past its node.
impl Drop for NativeBench {
    fn drop(&mut self) {
        if let Some(w) = self.worker.take() {
            let _ = w.join();
        }
    }
}

#[godot_api]
impl NativeBench {
    /// The plugin's version, so F3 and the tests can show it loaded.
    #[func]
    fn version(&self) -> GString {
        GString::from(concat!("saltcreek_native ", env!("CARGO_PKG_VERSION")))
    }

    /// How many threads the machine offers the plugin.
    #[func]
    fn threads(&self) -> i64 {
        std::thread::available_parallelism().map(|n| n.get() as i64).unwrap_or(1)
    }

    /// Start a job on a worker thread: voxelise a sphere of `radius` metres at `per_m` cubes a
    /// metre, carve a bite of `bite` metres out of its side, and mesh the visible faces.
    /// Returns false if a job is already running.
    #[func]
    fn start_sphere(&mut self, radius: f32, per_m: f32, bite: f32) -> bool {
        if self.worker.is_some() {
            return false;
        }
        let slot = Arc::clone(&self.result);
        *lock(&slot) = None;
        self.worker = Some(std::thread::spawn(move || {
            let t0 = std::time::Instant::now();
            let mut vol = voxel::Volume::sphere(radius, per_m);
            if bite > 0.0 {
                vol.carve_sphere([radius, 0.0, 0.0], bite);
            }
            let (positions, normals, colours) = vol.mesh_faces();
            let job = MeshJob { positions, normals, colours, voxels: vol.solid, millis: t0.elapsed().as_secs_f32() * 1000.0 };
            *lock(&slot) = Some(job);
        }));
        true
    }

    /// True once the job has finished (poll from _process; never blocks).
    #[func]
    fn done(&mut self) -> bool {
        let finished = self.worker.as_ref().map(|w| w.is_finished()).unwrap_or(false);
        if finished {
            if let Some(w) = self.worker.take() {
                let _ = w.join();
            }
        }
        self.worker.is_none() && lock(&self.result).is_some()
    }

    /// Block until the job is done (for tests and tools, not the frame loop).
    #[func]
    fn wait(&mut self) {
        if let Some(w) = self.worker.take() {
            let _ = w.join();
        }
    }

    /// The finished job's mesh arrays, in Mesh.ARRAY_* order (vertex, normal, colour), or an
    /// empty array if nothing has finished.
    #[func]
    fn mesh_arrays(&self) -> VarArray {
        let guard = lock(&self.result);
        let mut out = VarArray::new();
        if let Some(job) = guard.as_ref() {
            let pos: PackedVector3Array = job.positions.iter().map(|p| Vector3::new(p[0], p[1], p[2])).collect();
            let nrm: PackedVector3Array = job.normals.iter().map(|p| Vector3::new(p[0], p[1], p[2])).collect();
            let col: PackedColorArray = job.colours.iter().map(|c| Color::from_rgba(c[0], c[1], c[2], c[3])).collect();
            out.push(&pos.to_variant());
            out.push(&nrm.to_variant());
            out.push(&col.to_variant());
        }
        out
    }

    /// Solid voxels in the finished job, 0 if none.
    #[func]
    fn voxels(&self) -> i64 {
        lock(&self.result).as_ref().map(|j| j.voxels as i64).unwrap_or(0)
    }

    /// Milliseconds the worker took.
    #[func]
    fn millis(&self) -> f32 {
        lock(&self.result).as_ref().map(|j| j.millis).unwrap_or(0.0)
    }
}
