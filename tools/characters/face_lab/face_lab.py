#!/usr/bin/env python3
"""The face lab (#2140): one command for a contact sheet of the MetaHuman's face (README.md beside this).

    python3 tools/characters/face_lab/face_lab.py run   [--out=build/face_lab] [--small] [LAB ARGS...]
    python3 tools/characters/face_lab/face_lab.py gpu   --name=NAME [--post=ISSUE] [LAB ARGS...]
    python3 tools/characters/face_lab/face_lab.py sheet DIR

run: face_lab.gd under lavapipe (xvfb-run, Vulkan in software), then the sheet. --small: the small
form lavapipe affords (480x270, the face and the player's view, overhead lamp and noon, hat on, the glow
off: under lavapipe a MetaHuman material gives a non-finite light the glow spreads over his face);
software renders are for iterating only: judge on the GPU.
gpu: the same at 1280x720 on one Runpod pod (tools/gpu_render.py run: the request is written in
build/, pushed as requests/render/NAME.txt on this claude/ branch, waited for; the results land in
requests/render/out/NAME/), then the sheet from them. About $0.03 a render (config/gpu_budget.json).
sheet: DIR's index.json -> DIR/sheet_<hat>.jpg (a row a light, a column a framing; with two runs each
tile is the first run left, the second right) and DIR/diff.txt (each pair's mean and largest pixel
difference: two runs with no dials must read 0, the lab's check that a run is the same frame).

LAB ARGS go to face_lab.gd: --lights=, --framings=, --hats=, --turn=, --runs="a:;b:mh_eye.cornea_coat=1.0",
--size=WxH.
"""
import glob
import json
import os
import shlex
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
LAB = "res://tools/characters/face_lab/face_lab.gd"
SMALL = ["--size=480x270", "--lights=door,noon", "--framings=face,talk", "--hats=on", "--no-glow"]
GODOT = os.environ.get("GODOT", "godot")


def lab_command(out, args):
    return ["--path", ".", "--rendering-driver", "vulkan", "--fixed-fps", "60", "-s", LAB, "--", f"--out={out}"] + args


def run(out, args):
    # Lavapipe on 4 cores deadlocks on the first drawn frame without more worker threads (a git-ignored
    # override.cfg, the characters lane's trap).
    cfg = os.path.join(ROOT, "override.cfg")
    if not os.path.exists(cfg):
        with open(cfg, "w") as f:
            f.write("[threading]\nworker_pool/max_threads=16\n")
    os.makedirs(os.path.join(ROOT, out), exist_ok=True)
    log = os.path.join(ROOT, out, "lab.log")
    cmd = ["xvfb-run", "-a", GODOT] + lab_command(out, args)
    print("face_lab:", " ".join(shlex.quote(c) for c in cmd), f"(log {os.path.relpath(log, ROOT)})", flush=True)
    with open(log, "w") as f:
        r = subprocess.run(cmd, cwd=ROOT, stdout=f, stderr=subprocess.STDOUT)
    if r.returncode != 0 or not os.path.exists(os.path.join(ROOT, out, "index.json")):
        tail = open(log).read().splitlines()[-25:]
        sys.exit("face_lab: the lab failed:\n" + "\n".join(tail))
    sheet(os.path.join(ROOT, out))


def gpu(name, post, args, cast="main"):
    # The runner splits a request's line on spaces and runs it without a shell (tools/lab_film.py): no
    # quoting, so no argument may hold a space.
    if any(" " in a or "'" in a or '"' in a for a in args):
        sys.exit("face_lab gpu: an argument with a space or a quote can't go in a request: " + str(args))
    if not any(a.startswith("--size=") for a in args):
        args = ["--size=1280x720"] + args
    lines = [f"# The face lab (#2140, tools/characters/face_lab/): the cast's MetaHuman under the real look and FSR2 at fixed framings and lights.",
             f"@cast {cast}",
             "@godot " + " ".join(lab_command("$OUT", args))]
    if post:
        lines.append(f"@post {post}")
    os.makedirs(os.path.join(ROOT, "build"), exist_ok=True)
    req = os.path.join(ROOT, "build", f"{name}.txt")
    with open(req, "w") as f:
        f.write("\n".join(lines) + "\n")
    r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "gpu_render.py"), "run", req, f"--name={name}"], cwd=ROOT)
    if r.returncode != 0:
        sys.exit(r.returncode)
    sheet(os.path.join(ROOT, "requests", "render", "out", name))


def _find(d, run, s):
    """A shot's file: the PNG the lab wrote, or the JPEG the GPU runner shrank it to."""
    base = os.path.join(d, run, os.path.splitext(s["file"])[0])
    for ext in (".png", ".jpg"):
        if os.path.exists(base + ext):
            return base + ext
    hits = glob.glob(os.path.join(d, "**", run, os.path.splitext(s["file"])[0] + ".*"), recursive=True)
    return hits[0] if hits else None


def sheet(d):
    from PIL import Image, ImageChops, ImageDraw, ImageStat
    idx = glob.glob(os.path.join(d, "**", "index.json"), recursive=True)
    if not idx:
        sys.exit(f"face_lab: no index.json under {d}")
    d = os.path.dirname(idx[0])
    meta = json.load(open(idx[0]))
    runs = [r["name"] for r in meta["runs"]]
    tile_w = 640 if len(runs) == 1 else 400
    diffs = []
    for hat in meta["hats"]:
        cols, rows = meta["framings"], meta["lights"]
        tw = tile_w * min(len(runs), 2)
        th = tile_w * 9 // 16
        pad, label = 4, 22
        im = Image.new("RGB", (120 + len(cols) * (tw + pad), label + len(rows) * (th + pad)), (24, 22, 20))
        dr = ImageDraw.Draw(im)
        for c, f in enumerate(cols):
            dr.text((120 + c * (tw + pad) + 4, 4), f + ("   " + " | ".join(runs[:2]) if len(runs) > 1 else ""), fill=(230, 220, 200))
        for r, l in enumerate(rows):
            dr.text((6, label + r * (th + pad) + th // 2), l, fill=(230, 220, 200))
            for c, f in enumerate(cols):
                shots = [s for s in meta["shots"] if s["hat"] == hat and s["light"] == l and s["framing"] == f]
                got = []
                for run in runs[:2]:
                    s = next((s for s in shots if s["run"] == run), None)
                    p = _find(d, run, s) if s else None
                    got.append(Image.open(p).convert("RGB") if p else None)
                for k, g in enumerate(got):
                    if g is not None:
                        im.paste(g.resize((tile_w, th), Image.LANCZOS), (120 + c * (tw + pad) + k * tile_w, label + r * (th + pad)))
                if len(got) == 2 and got[0] is not None and got[1] is not None:
                    diff = ImageChops.difference(got[0], got[1].resize(got[0].size))
                    mean = sum(ImageStat.Stat(diff).mean) / 3.0
                    most = max(v[1] for v in diff.getextrema())
                    diffs.append(f"{hat} {l} {f}: mean {mean:.3f}, largest {most}")
        out = os.path.join(d, f"sheet_hat_{hat}.jpg")
        im.save(out, quality=88)
        print("face_lab: sheet", os.path.relpath(out, ROOT))
    if diffs:
        with open(os.path.join(d, "diff.txt"), "w") as f:
            f.write(f"{runs[0]} against {runs[1]} (0-255 a channel)\n" + "\n".join(diffs) + "\n")
        print("face_lab: differences", os.path.relpath(os.path.join(d, "diff.txt"), ROOT))
        print("\n".join(diffs[:8]) + ("\n..." if len(diffs) > 8 else ""))


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("run", "gpu", "sheet"):
        sys.exit(__doc__)
    what, rest = sys.argv[1], sys.argv[2:]
    if what == "sheet":
        return sheet(rest[0])
    opts = {a.split("=", 1)[0]: a.split("=", 1)[1] if "=" in a else True for a in rest if a.split("=", 1)[0] in ("--out", "--name", "--post", "--small", "--cast")}
    args = [a for a in rest if a.split("=", 1)[0] not in opts]
    if what == "run":
        if opts.get("--small"):
            args = SMALL + args
        return run(opts.get("--out", "build/face_lab"), args)
    if not opts.get("--name"):
        sys.exit("face_lab gpu: --name=NAME (the request's, requests/render/NAME.txt)")
    gpu(opts["--name"], opts.get("--post"), args, opts.get("--cast", "main"))


if __name__ == "__main__":
    main()
