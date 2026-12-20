#!/usr/bin/env python3
"""A lab's film made on a CI runner (.github/workflows/lab_film.yml, #973): for sessions whose
workspace can't build the native plugin (crates.io unreachable) or render fast enough.

    python3 tools/lab_film.py experiments/<lab>/film/request.txt

The request is the dev bridge's commands, one a line (# comments), and these of the runner's own:

    @start ARGS...                 tools/bridge.py start ARGS (e.g. --size=960x540 --game-args=--real)
    @stop                          tools/bridge.py stop
    @encode FRAMES_DIR OUT [FPS=60] [SKIP=0]   FRAMES_DIR/0000.png... to OUT (H.264 mp4; a WAV beside them, AAC)
    @still FRAMES_DIR N OUT        frame N of FRAMES_DIR as a JPEG, 960 wide
    @godot ARGS...                 godot ARGS (headless scripts: benches); its lines starting BENCH or RESULT (else its last 20) as the answer
    @shots DIR ARGS...             tools/screenshots.gd's views into DIR (Vulkan; xvfb unless DISPLAY), ARGS its own (--only=a,b --fresh --real)
    @golden DIR [--only=a,b]       tools/golden_check.py --render --out=DIR: the views as the goldens are made, then checked
    @play SCRIPT DIR [ARGS...]     tools/playthrough.py play SCRIPT --out=DIR ARGS: a bot's run of a chunk, filmed (#1855)

$OUT in a line is the out folder: the request's film/out, or LAB_FILM_OUT when set (the GPU runner's,
#1411). @encode finds the frames' names itself (0000.png or f00000.png...). Every answer carries
"secs", the command's wall time.

Every command's answer goes to film/out/replies.jsonl beside the request; OUT paths are relative to
the repository (put them under the request's film/out/). Exits 1 if a command answers ok: false.
"""
import glob
import json
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import film_world  # noqa: E402  (films only in the valley, #1882)


def _frames(d):
    """FRAMES_DIR's PNG pattern and first number: 0000.png, f00000.png, frame_000001.png..."""
    names = sorted(os.path.basename(f) for f in glob.glob(os.path.join(d, "*.png")))
    m = re.match(r"^(\D*)(\d+)\.png$", names[0]) if names else None
    if not m:
        return os.path.join(d, "%04d.png"), 0
    return os.path.join(d, "%s%%0%dd.png" % (m.group(1), len(m.group(2)))), int(m.group(2))


def main(req: str) -> int:
    # Films only in the valley (#1882; Sean, 2026-12-12): a filmed request on the old street or a lab's
    # ground stops here, before a game starts.
    lines = open(req).read().splitlines()
    if film_world.is_film(lines):
        why = film_world.check_lines(lines)
        if why:
            film_world.refuse(why, req)
    out_dir = os.environ.get("LAB_FILM_OUT") or os.path.join(os.path.dirname(os.path.abspath(req)), "out")
    os.makedirs(out_dir, exist_ok=True)
    # (Godot mustn't import the stills: their .import files would be new to every checkout.)
    open(os.path.join(out_dir, ".gdignore"), "w").close()
    replies = open(os.path.join(out_dir, "replies.jsonl"), "w")
    bridge = [sys.executable, os.path.join(ROOT, "tools", "bridge.py")]
    failed = 0
    for line in open(req).read().splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        line = line.replace("$OUT", out_dir)
        w = line.split()
        if w[0] in ("@post", "@probe", "@cast"):   # the GPU runner's (#1411): where results go; a pod-only probe
            continue
        t0 = time.time()
        if w[0] == "@start":
            # Movie Maker doesn't make its folder: without it no frame or WAV is written (#810's first film).
            for a in w[1:]:
                if a.startswith("--movie="):
                    os.makedirs(os.path.dirname(os.path.join(ROOT, a.split("=", 1)[1])) or ".", exist_ok=True)
            r = subprocess.run(bridge + ["start"] + w[1:], cwd=ROOT, capture_output=True, text=True)
            text = r.stdout.strip() or r.stderr.strip()
        elif w[0] == "@stop":
            r = subprocess.run(bridge + ["stop"], cwd=ROOT, capture_output=True, text=True)
            text = r.stdout.strip()
        elif w[0] == "@encode":
            fps = w[3] if len(w) > 3 else "60"
            pattern, first = _frames(os.path.join(ROOT, w[1]))
            skip = str(first + int(w[4])) if len(w) > 4 else str(first)
            os.makedirs(os.path.dirname(os.path.join(ROOT, w[2])), exist_ok=True)
            # The sound: Movie Maker writes the mix beside PNG frames as a WAV of their name (f.png ->
            # f.wav); muxed in from the same frame on (#810: a film of the sound building down the street).
            wavs = sorted(glob.glob(os.path.join(ROOT, w[1], "*.wav")))
            sound = ["-ss", "%.3f" % ((int(skip) - first) / float(fps)), "-i", wavs[0], "-c:a", "aac", "-b:a", "160k",
                     "-shortest"] if wavs else []
            r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-framerate", fps, "-start_number", skip,
                                "-i", pattern] + sound[:4] + ["-c:v", "libx264", "-preset", "slow",
                                "-crf", "26", "-pix_fmt", "yuv420p", "-movflags", "+faststart"] + sound[4:] +
                               [os.path.join(ROOT, w[2])], capture_output=True, text=True)
            text = json.dumps({"encoded": w[2], "ok": r.returncode == 0, "error": r.stderr[-300:]})
        elif w[0] == "@still":
            os.makedirs(os.path.dirname(os.path.join(ROOT, w[3])), exist_ok=True)
            pattern, first = _frames(os.path.join(ROOT, w[1]))
            r = subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i",
                                pattern % (first + int(w[2])), "-vf", "scale=960:-2",
                                "-q:v", "3", os.path.join(ROOT, w[3])], capture_output=True, text=True)
            text = json.dumps({"still": w[3], "ok": r.returncode == 0})
        elif w[0] == "@shots":
            os.makedirs(os.path.join(ROOT, w[1]), exist_ok=True)
            cmd = [os.environ.get("GODOT", "godot"), "--path", ROOT, "--rendering-driver", "vulkan", "-s",
                   "res://tools/screenshots.gd", "--", "--out=" + os.path.join(ROOT, w[1])] + w[2:]
            if not os.environ.get("DISPLAY"):
                cmd = ["xvfb-run", "-a", "-s", "-screen 0 1920x1080x24"] + cmd
            r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
            open(os.path.join(ROOT, w[1], "godot.log"), "w").write(r.stdout + r.stderr)
            made = sorted(os.path.basename(f) for f in glob.glob(os.path.join(ROOT, w[1], "*.png")))
            text = json.dumps({"shots": made, "ok": r.returncode == 0 and bool(made),
                               "error": "" if r.returncode == 0 else (r.stdout + r.stderr)[-400:]})
        elif w[0] == "@golden":
            r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "golden_check.py"), "--render",
                                "--out=" + os.path.join(ROOT, w[1])] + w[2:], cwd=ROOT, capture_output=True, text=True)
            lines = (r.stdout + r.stderr).strip().splitlines()
            text = "\n".join(l for l in lines if not l.startswith("rendering:"))[-1500:]
            text += "\n" + json.dumps({"golden": w[1], "ok": r.returncode == 0})
        elif w[0] == "@play":
            # A playthrough run (#1855, tools/playthrough.py): the bot plays a chunk's script, filmed
            # with its sound and captioned; one at a time, so never two games at once.
            r = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "playthrough.py"), "play", w[1],
                                "--out=" + os.path.join(ROOT, w[2])] + w[3:], cwd=ROOT, capture_output=True, text=True)
            lines = (r.stdout.strip() or r.stderr.strip()[-600:] or "{}").splitlines()
            text = lines[-1] if lines[-1].startswith("{") else json.dumps({"ok": False, "error": "\n".join(lines)[-600:]})
        elif w[0] == "@godot":
            r = subprocess.run([os.environ.get("GODOT", "godot")] + w[1:], cwd=ROOT, capture_output=True, text=True)
            # Its BENCH/RESULT lines if it prints any, else its last 20 lines.
            lines = (r.stdout + r.stderr).strip().splitlines()
            n_godot = len(glob.glob(os.path.join(out_dir, "godot_*.log")))
            open(os.path.join(out_dir, "godot_%d.log" % n_godot), "w").write(r.stdout + r.stderr)
            # perf_bench's report: its "== scene: avg..." and "budget" lines (#1411)
            keep = [l for l in lines if l.startswith(("BENCH", "RESULT", "==")) or l.lstrip().startswith(("budget", "main thread"))]
            text = "\n".join(keep or lines[-20:])
            if r.returncode != 0:
                text += '\n{"ok": false}'
        else:
            r = subprocess.run(bridge + ["--timeout=2400", line], cwd=ROOT, capture_output=True, text=True)
            text = r.stdout.strip() or json.dumps({"ok": False, "error": r.stderr.strip()[-300:]})
        secs = round(time.time() - t0, 1)
        print(f"> {line}  ({secs} s)\n{text[:600]}", flush=True)
        replies.write(json.dumps({"command": line, "reply": text, "secs": secs}) + "\n")
        replies.flush()
        if '"ok": false' in text.replace('"ok":false', '"ok": false'):
            failed += 1
    subprocess.run(bridge + ["stop"], cwd=ROOT, capture_output=True)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
