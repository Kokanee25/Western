"""The fire library's simulations, baked in Blender's Mantaflow, headless (docs/briefs/flames.md, #2166).

    python tools/blender/fire/bake_sims.py --only=spill[,board] [--res=64] [--out=build/fire]

(`python` with the pip bpy, 5.3 here.) Each type in sims.json is one gas simulation: fuel through a
drifting cloud pattern, so no source burns evenly, round whatever stands in it (a wall with its opening,
a man). What's kept is the fire itself, not a picture of it: every frame's flame, smoke and heat grids,
as bytes, in <out>/<type>/ (memory-mapped .npy, [frame, z, y, x]), so render_sheets.py can draw it again
in seconds with other colours. Our own simulations only. `--res` and `--frames` for a quick
look at a type's shape.
"""
import json
import os
import shutil
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import manta_relink  # noqa: F401,E402  (before any bake)
import bpy  # noqa: E402
import numpy as np  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
# A standing man, arms a little out: boxes [size, centre], as a burning man is seen.
MAN = [([0.30, 0.20, 0.62], [0, 0, 1.18]), ([0.18, 0.2, 0.26], [0, 0, 1.66]), ([0.13, 0.15, 0.88], [-0.1, 0, 0.44]),
       ([0.13, 0.15, 0.88], [0.1, 0, 0.44]), ([0.10, 0.11, 0.62], [-0.27, 0, 1.12]), ([0.10, 0.11, 0.62], [0.27, 0, 1.12])]


def solid(shape, size, at):
    if shape == "disc":
        bpy.ops.mesh.primitive_cylinder_add(radius=0.5, depth=1.0, vertices=48, location=at)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=at)
    ob = bpy.context.object
    ob.scale = size
    bpy.ops.object.transform_apply(scale=True)
    return ob


def shapes(e):
    if e.get("shape") == "man":
        g = e.get("grow", 0.0) * 2.0
        return [solid("box", [s + g for s in size], [at[0], at[1], at[2] + 0.05]) for size, at in MAN]
    return [solid(e.get("shape", "box"), e["size"], e["at"])]


def build(spec, res, total, fps):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = fps
    sx, sy, sz = spec["domain_size"]
    dom = solid("box", [sx, sy, sz], [0, 0, sz * 0.5])
    d = dom.modifiers.new("Fluid", "FLUID")
    d.fluid_type = "DOMAIN"
    d = d.domain_settings
    d.domain_type = "GAS"
    d.resolution_max = res
    d.use_adaptive_domain = False
    d.use_noise = False
    for side in ("top", "front", "back", "left", "right"):  # open to the air but for the floor
        setattr(d, "use_collision_border_" + side, False)
    d.use_collision_border_bottom = True
    for k, v in spec["domain"].items():
        setattr(d, k, v)
    d.cache_directory = tempfile.mkdtemp(prefix="saltcreek_fire_")
    d.cache_type = "ALL"
    d.cache_frame_start, d.cache_frame_end = 1, total
    sc.frame_start, sc.frame_end = 1, total
    clouds = bpy.data.textures.new("clouds", "CLOUDS")
    clouds.noise_scale = spec["clouds"]
    clouds.contrast = 2.6
    clouds.intensity = 0.95
    for e in spec["emit"]:
        for ob in shapes(e):
            m = ob.modifiers.new("Fluid", "FLUID")
            m.fluid_type = "FLOW"
            f = m.flow_settings
            f.flow_type = "SMOKE" if spec.get("smoke_only") else "FIRE"
            f.flow_behavior = "INFLOW"
            f.flow_source = "MESH"
            f.surface_distance = 0.5
            f.volume_density = 1.0
            f.subframes = 1
            f.temperature = 1.5
            if spec.get("smoke_only"):
                f.density = e["fuel"]
            else:
                f.fuel_amount = e["fuel"]
            f.use_initial_velocity = True
            f.velocity_coord = (0.0, 0.0, e.get("up", 0.0))
            f.use_texture = True
            f.noise_texture = clouds
            f.texture_map_type = "AUTO"
            f.texture_size = 1.0
            f.texture_offset = 0.0
            f.keyframe_insert("texture_offset", frame=1)
            f.texture_offset = total / fps * 1.1
            f.keyframe_insert("texture_offset", frame=total)
    for e in spec.get("solid", []):
        for ob in shapes(e):
            m = ob.modifiers.new("Fluid", "FLUID")
            m.fluid_type = "EFFECTOR"
            m.effector_settings.effector_type = "COLLISION"
    strength, size = spec["turbulence"]
    bpy.ops.object.effector_add(type="TURBULENCE", location=(0.0, 0.0, sz * 0.4))
    tb = bpy.context.object.field
    tb.strength, tb.size, tb.seed, tb.flow = strength, size, spec["seed"], 0.0
    return sc, dom, d.cache_directory


def bake(kind, spec, cfg, out, res, quick=0):
    t0 = time.time()
    n = quick or cfg["frames"] + spec["blend"]
    total = spec["warm"] + n
    sc, dom, cache = build(spec, res, total, cfg["fps"])
    with bpy.context.temp_override(object=dom, active_object=dom, scene=sc):
        r = bpy.ops.fluid.bake_all()
    if "FINISHED" not in r:
        raise RuntimeError("%s: the bake didn't finish (%s)" % (kind, r))
    t1 = time.time()
    dst = os.path.join(out, kind)
    os.makedirs(dst, exist_ok=True)
    maps, top = {}, {"flame": 1.0, "smoke": 2.0, "heat": 0.0}
    for i in range(n):
        sc.frame_set(spec["warm"] + 1 + i)
        de = dom.evaluated_get(bpy.context.evaluated_depsgraph_get()).modifiers["Fluid"].domain_settings
        rx, ry, rz = tuple(de.domain_resolution)
        for name, src in (("flame", "flame_grid"), ("smoke", "density_grid"), ("heat", "heat_grid")):
            if spec.get("smoke_only") and name != "smoke":
                continue
            g = np.empty(rx * ry * rz, dtype=np.float32)
            getattr(de, src).foreach_get(g)
            if top[name] == 0.0:
                top[name] = max(float(g.max()) * 1.3, 0.01)
            if name not in maps:
                maps[name] = np.lib.format.open_memmap(os.path.join(dst, name + ".npy"), "w+", np.uint8, (n, rz, ry, rx))
            maps[name][i] = (np.clip(g / top[name], 0, 1) * 255.0 + 0.5).astype(np.uint8).reshape(rz, ry, rx)
    for m in maps.values():
        m.flush()
    json.dump({"cell": max(spec["domain_size"]) / max(rx, ry, rz), "res": [rx, ry, rz], "fps": cfg["fps"], "top": top,
               "frames": quick or cfg["frames"], "blend": 0 if quick else spec["blend"]}, open(os.path.join(dst, "meta.json"), "w"))
    shutil.rmtree(cache, ignore_errors=True)
    print("%s: %d frames of %dx%dx%d, baked in %.0f s, read in %.0f s" % (kind, n, rx, ry, rz, t1 - t0, time.time() - t1), flush=True)


def main():
    args = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    cfg = json.load(open(os.path.join(HERE, "sims.json")))
    out = os.path.join(ROOT, args.get("out", "build/fire"))
    for kind in args["only"].split(",") if args.get("only") else list(cfg["types"]):
        spec = cfg["types"][kind]
        bake(kind, spec, cfg, out, int(args.get("res", spec["res"])), int(args.get("frames", 0)))
    sys.stdout.flush()
    os._exit(0)  # Mantaflow aborts on the way out of the module ("some grids are still in use")


if __name__ == "__main__":
    main()
