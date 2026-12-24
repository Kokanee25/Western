"""Check the published Realism 02 job and produce a portable, private-data-free review."""
import argparse
import json
from pathlib import Path
import re
import subprocess

from PIL import Image

import measure
import viewer
from lab import names, read, require


def job_summary(job, run, request):
    require(job["run"] == run and job["sha"] == request and
            job["request"] == "requests/render/saloon-realism-01-t1.txt" and
            job["branch"] == "claude/saloon-realism-01-runpod", "Different render request")
    require(job["terminated"] is True and job["ok"] is True and job["exit"] == 0, "Check pod and job")
    require(job["cloud"] == "COMMUNITY" and 0 < job["rate_per_hour"] <= 0.30
            and job["month_cap"] == 44, "Review budget settings")
    require("first_try" not in job, "Review both pod charges separately")
    estimate = job["rate_per_hour"] * job["pod_minutes"] / 60
    require(abs(estimate - job["cost_estimate"]) < .001, "Check pod estimate")
    return {k: job[k] for k in ("run", "run_url", "sha", "gpu", "cloud", "rate_per_hour", "month_cap",
                                "pod_minutes", "cost_estimate", "terminated", "exit", "ok")}


def summarize(folder, gpu):
    results = read(folder / "results.json")
    sources = read(folder / "sources.json")
    motion = read(folder / "motion.json")
    counts = read(folder / "verified.json")
    require(counts == dict(stills=93, pans=9, frames=120), "Wrong capture counts")
    require(results["gpu"] == gpu and results["engine"].startswith(("4.7.2-stable", "4.7.2.stable"))
            and results["matched_t1"] and results["members"] == 7025
            and not results["issues"], "Check renderer, scene and capture faults")
    require(set(sources) == set(results["shots"]) == set(names(True)), "Source list mismatch")
    require(set(motion) == {k for k in names(True) if k.endswith("_21.5h")}, "Night camera mismatch")
    require(len(list(folder.rglob("*.jpg"))) == 120, "Preview count")
    for path in folder.rglob("*.jpg"):
        with Image.open(path) as img:
            require(img.size == (960, 540), "Wrong preview size")
    summary = dict(counts=counts, engine=results["engine"], members=results["members"],
                   matched_t1=results["matched_t1"], views={}, motion=motion)
    for key, rows in results["shots"].items():
        h = float(key.rsplit("_", 1)[1][:-1])
        require(rows["base"]["base"] == rows["original-base"]["original"] == 0, "Bad self-comparison")
        drift = rows["reset"]["base"]
        changes = {}
        for test in measure.labels(h, True):
            if test not in ("reset", "base", "cold"):
                require(rows[test]["edits"] > 0, "No edit for " + test)
                changes[test] = rows[test]["base"]
        values = dict(original_vs_copy=rows["base"]["original"], reset_vs_copy=drift,
                      original_reset=rows["original-reset"]["original"],
                      sources={k: len(v) for k, v in sources[key].items()},
                      mean_abs_rgb=changes, at_or_below_reset=[k for k, v in changes.items() if v <= drift])
        if h == 12:
            values.update(first_vs_settled_copy=rows["cold"]["base"],
                          first_vs_settled_original=rows["original-cold"]["original"])
        if key in motion:
            require(set(motion[key]) == set(measure.PANS), "Missing pan")
            for stats in motion[key].values():
                require(stats["frames"] == 120 and stats["peak_step"] > 0 and
                        0 <= stats["duplicates"] < 119, "Incomplete pan")
        summary["views"][key] = values
    return summary


def review(root, run, request, dest):
    require(root.name == "saloon-realism-01-t1", "Wrong results folder")
    job = job_summary(read(root / "job.json"), run, request)
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    require(re.fullmatch("[a-f0-9]{40}", revision), "Invalid results revision")
    require(not subprocess.check_output(["git", "status", "--porcelain", "--", "."], cwd=root),
            "Dirty results checkout")
    folder = root / "realism02"
    report = dict(job=job, gpu_revision=revision, **summarize(folder, job["gpu"]))
    viewer.build(folder, dest / "index.html")
    (dest / "verified-gpu.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print("Open", dest / "index.html")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="Published saloon-realism-01-t1 folder")
    parser.add_argument("run", help="GPU run number")
    parser.add_argument("request", help="Full request SHA")
    parser.add_argument("dest", type=Path, help="Local review folder")
    args = parser.parse_args()
    review(args.root.resolve(), args.run, args.request, args.dest.resolve())
