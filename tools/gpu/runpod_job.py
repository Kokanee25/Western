#!/usr/bin/env python3
"""A GPU job on a Runpod pod, from a GitHub runner (.github/workflows/render.yml, #1411).

    python3 tools/gpu/runpod_job.py run --bundle=B.tar.zst --request=REQ --out=DIR [--max-minutes=40]
    python3 tools/gpu/runpod_job.py sweep          # terminate any of our pods left running (> 90 min old)
    python3 tools/gpu/runpod_job.py spend          # this month's pod spend and the balance

`run`: checks this month's spend is under the cap (MONTH_CAP), makes a pod with a GPU from GPUS
(the first with capacity), waits for its SSH, copies the bundle (the game, imported, with its
native plugin and Godot) over, runs tools/gpu/pod_job.sh on it, copies DIR back, terminates the pod
and checks it's gone (GET answers 404 or TERMINATED), and writes DIR/job.json: the pod, the GPU,
its rate, the minutes it ran and what it cost.

The pod holds no secrets: it gets only a public key made for this job (the private half stays on
the runner). RUNPOD_API_KEY is read from the environment (a repo secret) and never printed.
Runpod's REST API v2: https://docs.runpod.io/api-reference-v2/overview (create, get, terminate a
pod; billing). Stdlib only.
"""
import argparse
import datetime as dt
import json
import os
import shlex
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

API = "https://api.runpod.io/v2"
NAME = "saltcreek-render"
IMAGE = "runpod/base:1.0.2-ubuntu2204"   # Runpod's own: starts sshd from PUBLIC_KEY
# Smallest cards that run Vulkan well first; the RTX 2000 Ada is the Shadow's (Sean's) card.
GPUS = ["NVIDIA RTX 2000 Ada Generation", "NVIDIA RTX A4000", "NVIDIA RTX 4000 Ada Generation",
        "NVIDIA RTX A5000", "NVIDIA GeForce RTX 3090", "NVIDIA RTX A4500", "NVIDIA GeForce RTX 4090"]
CLOUDS = ["SECURE", "COMMUNITY"]
MONTH_CAP = 9.0          # USD: refuse a job once the month's pods have cost this (Sean: ask before $10)
STALE_MIN = 90           # a pod of ours older than this is a leftover: sweep terminates it


def log(*a):
    print(*a, flush=True)


def api(method, path, body=None, ok404=False):
    key = os.environ.get("RUNPOD_API_KEY", "")
    if not key:
        sys.exit("RUNPOD_API_KEY isn't set (a repository secret): nothing started")
    req = urllib.request.Request(API + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={"Authorization": "Bearer " + key, "Content-Type": "application/json",
                                          "User-Agent": "saltcreek-render/1"})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                raw = r.read()
                return r.status, (json.loads(raw) if raw else None)
        except urllib.error.HTTPError as e:
            raw = e.read().decode(errors="replace")
            if e.code == 404 and ok404:
                return 404, None
            if e.code in (429, 500, 502, 503, 504) and attempt < 4:
                time.sleep(5 * (attempt + 1))
                continue
            try:
                detail = json.loads(raw)
            except ValueError:
                detail = {"detail": raw[:300]}
            return e.code, detail
        except (urllib.error.URLError, TimeoutError) as e:
            if attempt < 4:
                time.sleep(5 * (attempt + 1))
                continue
            return 0, {"detail": str(e)}


def month_start():
    now = dt.datetime.now(dt.timezone.utc)
    return now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)


def spend():
    """This month's pod spend (USD) and the balance."""
    fmt = "%Y-%m-%dT%H:%M:%SZ"
    end = dt.datetime.now(dt.timezone.utc) + dt.timedelta(days=1)
    q = "?startTime=" + month_start().strftime(fmt) + "&endTime=" + end.strftime(fmt) + "&bucketSize=day"
    code, b = api("GET", "/billing/pods" + q)
    total = None
    if code == 200:
        total = float(((b or {}).get("metadata") or {}).get("totals", {}).get("totalAmount") or 0.0)
    else:
        log("pod billing answered", code, str(b)[:300])
    code2, bal = api("GET", "/billing/balance")
    balance = float(bal.get("balanceAmount")) if code2 == 200 and bal else None
    return total, balance


def ours():
    code, b = api("GET", "/pods")
    if code != 200:
        log("couldn't list pods:", code, b)
        return []
    return [p for p in (b or {}).get("pods", []) if str(p.get("name", "")).startswith(NAME)]


def terminate(pod_id):
    """Terminate, then check: True once GET says it's gone."""
    for attempt in range(6):
        code, b = api("DELETE", "/pods/" + pod_id, ok404=True)
        if code not in (200, 204, 404):
            log("terminate answered", code, b)
        for _ in range(12):
            code, p = api("GET", "/pods/" + pod_id, ok404=True)
            if code == 404 or (p and p.get("status") == "TERMINATED"):
                return True
            time.sleep(5)
    return False


def sweep():
    now = dt.datetime.now(dt.timezone.utc)
    n = 0
    for p in ours():
        made = p.get("createdAt") or ""
        try:
            age = (now - dt.datetime.fromisoformat(made.replace("Z", "+00:00"))).total_seconds() / 60
        except ValueError:
            age = 1e9
        if age > STALE_MIN:
            log(f"sweep: {p['id']} ({p.get('status')}, {age:.0f} min old) terminated:", terminate(p["id"]))
            n += 1
    return n


def catalog_order():
    """GPUS, those with capacity now first (by price); the rest after, in case the catalog is wrong."""
    code, b = api("GET", "/catalog/gpus?include=AVAILABILITY&product=POD&cloud=ALL")
    if code != 200:
        return [(g, c) for g in GPUS for c in CLOUDS]
    have = {}
    for g in (b or {}).get("gpus", []):
        if g.get("id") in GPUS:
            have[g["id"]] = g
    good, rest = [], []
    for g in GPUS:
        for c in CLOUDS:
            info = have.get(g, {})
            price = (info.get("price") or {}).get(c.lower())
            avail = str(info.get("availability") or "").upper()
            item = (g, c)
            if info and info.get(c.lower()) and price and avail not in ("", "NONE", "UNAVAILABLE"):
                good.append((price, GPUS.index(g), item))
            else:
                rest.append(item)
    return [i for _, _, i in sorted(good)] + rest


def create(pubkey, run_name):
    for gpu, cloud in catalog_order():
        body = {"name": f"{NAME}-{run_name}"[:60], "image": IMAGE, "gpu": {"id": gpu, "count": 1},
                "cloud": cloud, "disk": 40, "ports": ["22/tcp"],
                "env": {"PUBLIC_KEY": pubkey, "NVIDIA_DRIVER_CAPABILITIES": "all",
                        "NVIDIA_VISIBLE_DEVICES": "all"}}
        code, p = api("POST", "/pods", body)
        if code == 201 and p and p.get("id"):
            log(f"pod {p['id']}: {gpu}, {cloud}, ${p.get('cost')}/h")
            return p
        if code == 202 and p:   # queued: we never ask to queue, but cancel it if it happens
            api("DELETE", "/queued-pods/" + str(p.get("id")), ok404=True)
        log(f"no {gpu} ({cloud}): {code} {str((p or {}).get('detail') or (p or {}).get('title') or p)[:160]}")
    return None


def wait_ssh(pod_id, minutes=15):
    deadline = time.time() + minutes * 60
    last = None
    while time.time() < deadline:
        code, p = api("GET", "/pods/" + pod_id, ok404=True)
        if code == 200 and p:
            st = p.get("status")
            if st != last:
                log("pod", st)
                last = st
            direct = ((p.get("ssh") or {}).get("direct")) if st == "RUNNING" else None
            if direct and direct.get("host") and direct.get("port"):
                return p, direct["host"], int(direct["port"])
            if st in ("ERROR", "TERMINATED", "EXITED"):
                return p, None, None
        time.sleep(5)
    return None, None, None


class Pod:
    def __init__(self, host, port, key):
        self.host, self.port, self.key = host, port, key
        self.opts = ["-i", key, "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=/dev/null",
                     "-o", "ServerAliveInterval=30", "-o", "ConnectTimeout=20", "-o", "LogLevel=ERROR"]

    def ssh(self, cmd, timeout=None, check=False):
        r = subprocess.run(["ssh", "-p", str(self.port)] + self.opts + ["root@" + self.host, cmd],
                           timeout=timeout)
        if check and r.returncode != 0:
            raise RuntimeError(f"on the pod: {cmd[:80]} -> {r.returncode}")
        return r.returncode

    def put(self, src, dst):
        subprocess.run(["scp", "-P", str(self.port)] + self.opts + [src, f"root@{self.host}:{dst}"], check=True)

    def get_dir(self, src, dst):
        os.makedirs(dst, exist_ok=True)
        # tar over ssh: one stream, keeps the tree
        p = subprocess.run(f"ssh -p {self.port} {' '.join(shlex.quote(o) for o in self.opts)} root@{self.host} "
                           f"'tar -C {shlex.quote(src)} -cf - .' | tar -C {shlex.quote(dst)} -xf -", shell=True)
        return p.returncode


def run(args):
    t_start = time.time()
    os.makedirs(args.out, exist_ok=True)
    job = {"ok": False, "started": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")}
    if not os.environ.get("RUNPOD_API_KEY"):
        job["error"] = "RUNPOD_API_KEY isn't in the repository's Actions secrets: no pod was started"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(job["error"])
        return 2
    total, balance = spend()
    job["month_spend_before"] = total
    job["balance_before"] = balance
    log(f"this month's pods so far: ${total if total is not None else '?'}; balance ${balance if balance is not None else '?'}")
    swept = sweep()
    if swept:
        job["swept"] = swept
    if total is not None and total >= MONTH_CAP:
        job["error"] = f"this month's pods have cost ${total:.2f}, at the ${MONTH_CAP:.0f} cap: ask Sean (#1411)"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(job["error"])
        return 2
    if balance is not None and balance < 0.5:
        job["error"] = f"the Runpod balance is ${balance:.2f}: Sean adds credit (Billing in the Runpod console)"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(job["error"])
        return 2
    tmp = tempfile.mkdtemp()
    key = os.path.join(tmp, "id")
    subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", key, "-C", "render-job"], check=True)
    pub = open(key + ".pub").read().strip()
    pod = create(pub, args.name)
    if not pod:
        job["error"] = "no GPU pod could be made (no capacity in the list, or the API refused): see the log"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        return 3
    pod_id = pod["id"]
    job.update({"pod": pod_id, "gpu": (pod.get("gpu") or {}).get("id"), "cloud": pod.get("cloud"),
                "rate_per_hour": pod.get("cost"), "data_center": pod.get("dataCenterId")})
    open(os.path.join(args.out, "pod_id"), "w").write(pod_id)   # for the workflow's always() terminate
    t_pod = time.time()
    rc = 1
    try:
        p, host, port = wait_ssh(pod_id)
        if not host:
            job["error"] = "the pod never offered SSH"
            raise RuntimeError(job["error"])
        if p:
            job["data_center"] = p.get("dataCenterId") or job.get("data_center")
            job["rate_per_hour"] = p.get("cost") or job.get("rate_per_hour")
        job["ready_s"] = round(time.time() - t_pod)
        pod_ = Pod(host, port, key)
        for _ in range(24):   # sshd comes up a little after RUNNING
            if pod_.ssh("true", timeout=30) == 0:
                break
            time.sleep(5)
        t = time.time()
        pod_.ssh("mkdir -p /job", check=True)
        if args.bundle and os.path.getsize(args.bundle) > 0:   # none: a probe (the GPU and Vulkan only)
            pod_.put(args.bundle, "/job/bundle.tar.zst")
        pod_.put(args.request, "/job/request.txt")
        pod_.put(os.path.join(os.path.dirname(os.path.abspath(__file__)), "pod_job.sh"), "/job/pod_job.sh")
        job["upload_s"] = round(time.time() - t)
        t = time.time()
        try:
            rc = pod_.ssh("bash /job/pod_job.sh", timeout=args.max_minutes * 60)
        except subprocess.TimeoutExpired:
            rc = 124
            job["error"] = f"the job passed {args.max_minutes} minutes and was stopped"
        job["job_s"] = round(time.time() - t)
        pod_.get_dir("/job/out", args.out)
        job["ok"] = rc == 0
        job["exit"] = rc
    except Exception as e:   # noqa: BLE001 - the pod is terminated below whatever went wrong
        job.setdefault("error", str(e))
        log("error:", e)
    finally:
        gone = terminate(pod_id)
        job["pod_minutes"] = round((time.time() - t_pod) / 60, 2)
        job["terminated"] = gone
        log("pod terminated and checked gone:" if gone else "POD STILL THERE after terminate:", pod_id)
        rate = float(job.get("rate_per_hour") or 0)
        job["cost_estimate"] = round(rate * (time.time() - t_pod) / 3600, 4)
        # Runpod's own figure, once billing has it (it can lag by minutes: the estimate stands till then).
        code, b = api("GET", "/billing/pods?podId=" + pod_id + "&lastN=1&bucketSize=day")
        if code == 200 and b:
            amt = ((b.get("metadata") or {}).get("totals") or {}).get("totalAmount")
            if amt:
                job["cost_billed"] = amt
        total2, bal2 = spend()
        job["month_spend_after"] = total2
        job["balance_after"] = bal2
        job["wall_s"] = round(time.time() - t_start)
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
    if not job["terminated"]:
        return 5
    return 0 if job["ok"] else 1


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", choices=["run", "sweep", "spend", "terminate"])
    ap.add_argument("--bundle")
    ap.add_argument("--request")
    ap.add_argument("--out", default="build/gpu_out")
    ap.add_argument("--name", default=str(int(time.time())))
    ap.add_argument("--pod")
    ap.add_argument("--max-minutes", type=int, default=40)
    a = ap.parse_args()
    if a.what == "sweep":
        log("swept", sweep())
        return 0
    if a.what == "spend":
        t, b = spend()
        log(json.dumps({"month_spend": t, "balance": b, "cap": MONTH_CAP, "pods": [
            {k: p.get(k) for k in ("id", "name", "status", "createdAt")} for p in ours()]}))
        return 0
    if a.what == "terminate":
        ok = terminate(a.pod)
        log("terminated:", ok)
        return 0 if ok else 5
    return run(a)


if __name__ == "__main__":
    sys.exit(main())
