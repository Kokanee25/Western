"""Verify and view a completed Realism 01 checkout from gpu-renders."""
import argparse
import html
import json
from pathlib import Path
import re
import statistics
import subprocess

from PIL import Image
from lab import HERE, names, read, require
from pod_review import SIDES


def clip(movie, frames, size):
    streams = json.loads(subprocess.check_output([
        "ffprobe", "-v", "error", "-count_frames", "-show_entries",
        "stream=codec_name,width,height,avg_frame_rate,nb_read_frames", "-of", "json", movie]))["streams"]
    require(len(streams) == 1 and streams[0]["codec_name"] == "h264"
            and streams[0]["avg_frame_rate"] == "30/1" and int(streams[0]["nb_read_frames"]) == frames
            and (streams[0]["width"], streams[0]["height"]) == size, f"Invalid clip {movie.name}")


def review(root, run, request, dest):
    meta = read(root / "job.json")
    require(str(meta["run"]) == run and meta["sha"] == request
            and root.name == "saloon-realism-01-t1", "Wrong job or request revision")
    require(meta["ok"] and meta["terminated"], "Check GPU job status and pod termination")
    run_id = meta["run_url"].split("/")[-1]
    require(run_id.isdigit() and run.isdigit(), "Invalid run")
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    require(re.fullmatch("[a-f0-9]{40}", revision), "Invalid results revision")
    require(not subprocess.check_output(["git", "status", "--porcelain", "--", "."], cwd=root),
            "Results checkout has local changes")
    url = f"https://raw.githubusercontent.com/Kokanee25/Western/{revision}/{root.name}/"
    summary = dict(run=run, revision=request, gpu_revision=revision, previews=url)
    for stage in ("first", "full", "walk"):
        folder = root / stage
        report = read(folder / "verified.json")
        summary[stage] = report
        if stage != "walk":
            rows = read(folder / "changes.json")
            keys = names(stage == "first")
            require([r["name"] for r in rows] == keys and report["matched_t1_rosters"] == len(keys)
                    and report["members"] == 7025, "Wrong camera, T1 or building count")
            for key in keys:
                for side in SIDES:
                    with Image.open(folder / side / (key + ".jpg")) as im:
                        require(im.size == (960, 540), "Unexpected preview resolution")
                        im.load()
            errors = [r["mean_abs_rgb"] for r in rows]
            report.update(zero_at_report_precision=errors.count(0), mean_abs_rgb=round(statistics.mean(errors), 5),
                          largest_mean_abs_rgb=max(errors), largest_difference=keys[errors.index(max(errors))])
            if stage == "full":
                all_rows = rows
            else:
                summary["motion"] = read(folder / "motion.json")
                require([p["frames"] for p in summary["motion"]] == [120] * 3, "Incomplete pans")
                for side in SIDES:
                    clip(folder / side / "tour.mp4", 360, (1280, 720))
        else:
            require(report["max_separation_m"] < 0.1 and all(len(report[s]) == 6 for s in SIDES),
                    "Check route checkpoints")
            for i, side in enumerate(SIDES):
                clip(folder / side / "walk.mp4", report["frames"][i], (960, 540))
    for key in ("gpu", "engine"):
        require(summary["first"][key] == summary["full"][key], f"Changed {key}")
    template = (HERE / "gpu_review.html.in").read_text(encoding="utf8")
    page = template.replace("__RUN__", run).replace("__ID__", run_id).replace(
        "__GPU__", html.escape(meta["gpu"])).replace("__ROWS__", json.dumps(all_rows).replace("<", "\\u003c"))
    dest.mkdir(parents=True, exist_ok=False)
    for name, base in (("index.html", root.as_uri() + "/"), ("online.html", url)):
        (dest / name).write_text(page.replace("__ROOT__", base), encoding="utf8")
    (dest / "verified-gpu.json").write_text(json.dumps(summary, indent=2) + "\n")
    print("Open", dest / "index.html")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="saloon-realism-01-t1 directory in a clean gpu-renders checkout")
    parser.add_argument("run", help="GPU render run number")
    parser.add_argument("request", help="Full SHA of the request commit")
    parser.add_argument("dest", type=Path, help="New output directory")
    args = parser.parse_args()
    review(args.root.resolve(), args.run, args.request, args.dest.resolve())
