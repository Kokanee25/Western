#!/usr/bin/env python3
"""A GPU job on a Runpod pod, from a GitHub runner (.github/workflows/render.yml, #1411).

    python3 tools/gpu/runpod_job.py run --bundle=B.tar.zst --request=REQ --out=DIR [--max-minutes=40]
    python3 tools/gpu/runpod_job.py sweep          # terminate any of our pods left running (> 90 min old)
    python3 tools/gpu/runpod_job.py spend [--json=F]   # this month's pod spend and the cap
    python3 tools/gpu/runpod_job.py --self-test    # the cap's sums, offline

The budget is config/gpu_budget.json (main's copy, --budget=; #1565): the month's cap (Sean's one
setting), the dearest hourly rate a pod may cost, the cards to try. `run` refuses a job when the
month's billed pods, plus a worst case for every pod of ours still running and for this job (the
max rate for its --max-minutes), would pass the cap: billing lags by minutes and runs on other
branches go at once, so "under the cap now" alone let jobs through (Dec 2026: $10.15 against $9).
If billing can't be read it refuses too. Then it makes a pod with a GPU from the budget's cards
(the cheapest with capacity, never above the max rate), waits for its SSH, copies the bundle (the game, imported, with its
native plugin and Godot) over, runs tools/gpu/pod_job.sh on it, copies DIR back, terminates the pod
and checks it's gone (GET answers 404 or TERMINATED), and writes DIR/job.json: the pod, the GPU,
its rate, the minutes it ran and what it cost.

The pod holds no secrets: it gets only a public key made for this job (the private half stays on
the runner). RUNPOD_API_KEY is read from the environment (a repo secret) and never printed. Nothing
this writes or prints holds the account's balance or the pod's SSH address (`scrub`, #1583): the
repository and its Actions logs are public. The balance is only checked (a job is refused below $0.50).
Runpod's REST API v2: https://docs.runpod.io/api-reference-v2/overview (create, get, terminate a
pod; billing). Stdlib only.
"""
import argparse
import datetime as dt
import json
import os
import re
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
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BUDGET_FILE = os.path.join(ROOT, "config", "gpu_budget.json")
STALE_MIN = 90           # a pod of ours older than this is a leftover: sweep terminates it
BUDGET = {}              # config/gpu_budget.json, loaded in main()


def load_budget(path=None):
    """The budget: main's copy when the workflow fetched it (--budget=), else this checkout's."""
    for p in (path, BUDGET_FILE):
        if p and os.path.exists(p) and os.path.getsize(p) > 0:
            b = json.load(open(p))
            b["_from"] = p
            return b
    sys.exit("no config/gpu_budget.json: nothing started")


def reserve(budget, minutes):
    """The most one job of `minutes` can cost: the dearest rate a pod may have, for all of them."""
    return float(budget["max_rate_per_hour"]) * minutes / 60.0


def committed(billed, running, budget, minutes):
    """What the month will have cost if every running pod of ours and this job run their full time."""
    return billed + (running + 1) * reserve(budget, minutes)


def refusal(billed, running, budget, minutes):
    """None when the job may start, else why not (a clear line for the log, job.json and the comment)."""
    cap = float(budget["month_cap_usd"])
    if billed is None:
        return "Runpod's billing couldn't be read, so the month's spend is unknown: no pod started (try again later)"
    total = committed(billed, running, budget, minutes)
    if total > cap:
        return (f"the GPU's monthly cap: this month's pods have cost ${billed:.2f}; with {running} still running and "
                f"this job's worst case (${reserve(budget, minutes):.2f} each) that could reach ${total:.2f}, past the "
                f"${cap:.2f} cap (config/gpu_budget.json, Sean's setting). Render on software, or ask Sean (#1565)")
    return None


ENDPOINT = re.compile(r"\b(?!127\.0\.0\.1\b|0\.0\.0\.0\b)\d{1,3}(?:\.\d{1,3}){3}(?::\d+)?\b"
                      r"|\broot@[^\s:'\"]+|\b[\w.-]+\.(?:proxy\.)?runpod\.(?:net|io)\b(?<!api\.runpod\.io)")


def scrub(text):
    """The text without a pod's address (an IP, root@host, a Runpod proxy host): for anything public."""
    return ENDPOINT.sub("<pod>", str(text))


def log(*a):
    print(*(scrub(x) for x in a), flush=True)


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
    """The budget's cards, those with capacity now first (by price, none above the max rate); the rest
    after, in case the catalog is wrong (create() still drops a pod dearer than the max rate)."""
    gpus, clouds = BUDGET["gpus"], BUDGET["clouds"]
    code, b = api("GET", "/catalog/gpus?include=AVAILABILITY&product=POD&cloud=ALL")
    if code != 200:
        return [(g, c) for g in gpus for c in clouds]
    cap_rate = float(BUDGET["max_rate_per_hour"])
    have = {}
    for g in (b or {}).get("gpus", []):
        if g.get("id") in gpus:
            have[g["id"]] = g
    good, rest = [], []
    for g in gpus:
        for c in clouds:
            info = have.get(g, {})
            price = (info.get("price") or {}).get(c.lower())
            avail = str(info.get("availability") or "").upper()
            item = (g, c)
            if price and float(price) > cap_rate:
                continue   # dearer than the budget allows here: never tried
            if info and info.get(c.lower()) and price and avail not in ("", "NONE", "UNAVAILABLE"):
                good.append((price, gpus.index(g), item))
            else:
                rest.append(item)
    return [i for _, _, i in sorted(good)] + rest


def create_or_wait(pubkey, run_name, create_=None, sleep=time.sleep, now=time.time):
    """create(), and when no card's free, again every CARD_EVERY_S until CARD_WAIT_MIN are up (a request's tries
    share it). The build in hand took 15 minutes to make and waiting costs nothing: no pod is running (#1879)."""
    global _wait_until
    create_ = create_ or create
    if _wait_until is None:
        _wait_until = now() + CARD_WAIT_MIN * 60
    told = False
    while True:
        pod = create_(pubkey, run_name)
        if pod or now() + CARD_EVERY_S > _wait_until:
            return pod
        if not told:
            log(f"no card free: trying again every {CARD_EVERY_S} s for up to {CARD_WAIT_MIN} min")
            told = True
        sleep(CARD_EVERY_S)


def create(pubkey, run_name):
    for gpu, cloud in catalog_order():
        if gpu in SKIP_GPUS:
            continue
        body = {"name": f"{NAME}-{run_name}"[:60], "image": IMAGE, "gpu": {"id": gpu, "count": 1},
                "cloud": cloud, "disk": 40, "ports": ["22/tcp"],
                "env": {"PUBLIC_KEY": pubkey, "NVIDIA_DRIVER_CAPABILITIES": "all",
                        "NVIDIA_VISIBLE_DEVICES": "all"}}
        code, p = api("POST", "/pods", body)
        if code == 201 and p and p.get("id"):
            rate = float(p.get("costPerHr") or p.get("cost") or 0)
            if rate > float(BUDGET["max_rate_per_hour"]):   # the catalog's price was stale: don't keep it
                log(f"pod {p['id']}: {gpu}, {cloud} at ${rate}/h, over the budget's "
                    f"${BUDGET['max_rate_per_hour']}/h: terminated:", terminate(p["id"]))
                continue
            log(f"pod {p['id']}: {gpu}, {cloud}, ${rate}/h")
            return p
        if code == 202 and p:   # queued: we never ask to queue, but cancel it if it happens
            api("DELETE", "/queued-pods/" + str(p.get("id")), ok404=True)
        log(f"no {gpu} ({cloud}): {code} {str((p or {}).get('detail') or (p or {}).get('title') or p)[:160]}")
    return None


## The longest a pod may take to come up (minutes): they take seconds to two minutes (#1879: one never did, in 15).
POD_UP_MIN = 3
## Pods tried for one request before it fails, none begun later than TRY_FOR_MIN after the first: a bad pod is let go
## in a minute or three for a cent, and the build it carries takes 15 to 25 to make again (#1879: 3 bad in a row).
POD_TRIES = 10
TRY_FOR_MIN = 35
## How long a request waits for a card to come free, all its tries together (minutes), and between looks (s).
CARD_WAIT_MIN = 20
CARD_EVERY_S = 45
_wait_until = None


def wait_ssh(pod_id, minutes=POD_UP_MIN):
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

    def put(self, src, dst, timeout=None):
        subprocess.run(["scp", "-P", str(self.port)] + self.opts + [src, f"root@{self.host}:{dst}"], check=True,
                       timeout=timeout)

    def link_rate(self, src, mb=32):
        """MB a second up to the pod: the first `mb` MB of `src` sent and thrown away (None: it couldn't be sent)."""
        t = time.time()
        p = subprocess.run(f"head -c {mb * 1048576} {shlex.quote(src)} | ssh -p {self.port} "
                           f"{' '.join(shlex.quote(o) for o in self.opts)} root@{self.host} 'cat > /dev/null'",
                           shell=True, timeout=300)
        return None if p.returncode else mb / max(time.time() - t, 0.01)

    def get_dir(self, src, dst):
        os.makedirs(dst, exist_ok=True)
        # tar over ssh: one stream, keeps the tree
        p = subprocess.run(f"ssh -p {self.port} {' '.join(shlex.quote(o) for o in self.opts)} root@{self.host} "
                           f"'tar -C {shlex.quote(src)} -cf - .' | tar -C {shlex.quote(dst)} -xf -", shell=True)
        return p.returncode


## The longest the game's bundle may take to reach a pod (minutes; it normally takes about 4).
UPLOAD_MAX_MIN = 20
## Cards not to be tried again in this job: one whose pod's link was too slow (#2127: two films each lost 20
## minutes to an RTX A4000 that an A5000 took in 40 s; the catalog offers the cheapest card first every time).
SKIP_GPUS = set()


def upload_minutes(size_bytes, mb_per_s):
    """How long a bundle would take at a measured rate (minutes; inf at none)."""
    return float("inf") if not mb_per_s or mb_per_s <= 0 else size_bytes / 1048576.0 / mb_per_s / 60.0


def run(args):
    t_start = time.time()
    os.makedirs(args.out, exist_ok=True)
    job = {"ok": False, "started": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")}
    if not os.environ.get("RUNPOD_API_KEY"):
        job["error"] = "RUNPOD_API_KEY isn't in the repository's Actions secrets: no pod was started"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(job["error"])
        return 2
    if args.request and not re.fullmatch(r"requests/render/[^/]+\.txt", os.path.relpath(args.request, ROOT)
                                         if os.path.isabs(args.request) else args.request):
        job["error"] = f"{args.request} isn't a request (only requests/render/<name>.txt are): no pod started"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(job["error"])
        return 2
    swept = sweep()
    if swept:
        job["swept"] = swept
    total, balance = spend()
    running = len([p for p in ours() if p.get("desiredStatus", p.get("status")) not in ("TERMINATED", "EXITED")])
    job["month_spend_before"] = total
    job["month_cap"] = float(BUDGET["month_cap_usd"])
    log(f"this month's pods so far: ${total if total is not None else '?'} of the ${BUDGET['month_cap_usd']} cap "
        f"({running} of ours running)")
    why = refusal(total, running, BUDGET, args.max_minutes)
    if why:
        job["error"] = job["refused"] = why
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(why)
        return 2
    if balance is not None and balance < 0.5:
        job["error"] = "the Runpod balance is under $0.50: Sean adds credit (Billing in the Runpod console)"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        log(job["error"])
        return 2
    tmp = tempfile.mkdtemp()
    key = os.path.join(tmp, "id")
    subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "", "-f", key, "-C", "render-job"], check=True)
    pub = open(key + ".pub").read().strip()
    pod = create_or_wait(pub, args.name)
    if not pod:
        job["error"] = "no GPU pod could be made (no capacity in the list, or the API refused): see the log"
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
        return 3
    pod_id = pod["id"]
    job.update({"pod": pod_id, "gpu": (pod.get("gpu") or {}).get("id"), "cloud": pod.get("cloud"),
                "rate_per_hour": pod.get("costPerHr") or pod.get("cost"), "data_center": pod.get("dataCenterId")})
    open(os.path.join(args.out, "pod_id"), "w").write(pod_id)   # for the workflow's always() terminate
    t_pod = time.time()
    rc = 1
    try:
        p, host, port = wait_ssh(pod_id)
        if not host:
            job["error"] = "the pod never offered SSH"
            job["no_ssh"] = True
            raise RuntimeError(job["error"])
        if p:
            job["data_center"] = p.get("dataCenterId") or job.get("data_center")
            job["rate_per_hour"] = p.get("costPerHr") or p.get("cost") or job.get("rate_per_hour")
        job["ready_s"] = round(time.time() - t_pod)
        pod_ = Pod(host, port, key)
        for _ in range(24):   # sshd comes up a little after RUNNING
            if pod_.ssh("true", timeout=30) == 0:
                break
            time.sleep(5)
        t = time.time()
        pod_.ssh("mkdir -p /job", check=True)
        # (#1879: no driver's graphics library mounted: known now, in a second, not after a 5-minute upload.)
        if pod_.ssh("ldconfig 2>/dev/null; ldconfig -p | grep -q libGLX_nvidia.so.0 || "
                    "ls /usr/lib/x86_64-linux-gnu/libGLX_nvidia.so.0 >/dev/null 2>&1 || exit 7", timeout=60) == 7:
            job["no_vulkan"] = True
            job["error"] = "the pod's driver has no graphics libraries: let go"
            raise RuntimeError(job["error"])
        if args.bundle and os.path.getsize(args.bundle) > 0:   # none: a probe (the GPU and Vulkan only)
            # (#1927: a pod's link stalled and the 3.3 GB bundle crawled for 115 minutes until the run's limit
            # cancelled it and the two films queued behind it; it normally takes ~4. A slow pod is let go.)
            # (#2127: the link is measured first, a few seconds, so a slow pod is let go in a minute, not twenty.)
            try:
                rate = pod_.link_rate(args.bundle)
            except subprocess.TimeoutExpired:
                rate = 0.0
            if rate is not None:
                need = upload_minutes(os.path.getsize(args.bundle), rate)
                job["link_mb_s"] = round(rate, 2)
                log(f"the pod's link: {rate:.1f} MB/s, the bundle in about {need:.1f} min")
                if need > UPLOAD_MAX_MIN:
                    job["slow_link"] = True
                    job["error"] = (f"the pod's link is too slow ({rate:.2f} MB/s: the bundle would take "
                                    f"{need:.0f} minutes, over {UPLOAD_MAX_MIN}): let go")
                    raise RuntimeError(job["error"])
            try:
                pod_.put(args.bundle, "/job/bundle.tar.zst", timeout=UPLOAD_MAX_MIN * 60)
            except subprocess.TimeoutExpired:
                job["slow_link"] = True
                job["error"] = f"the bundle's upload to the pod passed {UPLOAD_MAX_MIN} minutes (a slow pod): stopped"
                raise RuntimeError(job["error"])
        pod_.put(args.request, "/job/request.txt")
        pod_.put(os.path.join(os.path.dirname(os.path.abspath(__file__)), "pod_job.sh"), "/job/pod_job.sh")
        job["upload_s"] = round(time.time() - t)
        t = time.time()
        try:
            if is_live(args.request):
                # A live game played turn by turn over the job's own SSH tunnel (#1853, live_relay.py).
                import live_relay
                rc = live_relay.serve(pod_, args.request, args.out, job, log=log)
                if rc == 3:
                    job["error"] = "the pod's GPU gave no Vulkan surface"
                    job["no_vulkan"] = True
            else:
                rc = pod_.ssh("bash /job/pod_job.sh", timeout=args.max_minutes * 60)
                if rc == 3:
                    job["error"] = "the pod's GPU gave no Vulkan surface"
                    job["no_vulkan"] = True
        except subprocess.TimeoutExpired:
            rc = 124
            job["error"] = f"the job passed {args.max_minutes} minutes and was stopped"
        job["job_s"] = round(time.time() - t)
        pod_.get_dir("/job/out", args.out)
        job["ok"] = rc == 0
        job["exit"] = rc
    except Exception as e:   # noqa: BLE001 - the pod is terminated below whatever went wrong
        job.setdefault("error", scrub(e))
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
        total2, _ = spend()
        job["month_spend_after"] = total2
        job["wall_s"] = round(time.time() - t_start)
        json.dump(job, open(os.path.join(args.out, "job.json"), "w"), indent=1)
    if not job["terminated"]:
        return 5
    return 0 if job["ok"] else 1


def is_live(request):
    """A request whose first command is `@live`: a game played from a session (live_relay.py)."""
    if not request or not os.path.exists(request):
        return False
    for line in open(request):
        line = line.strip()
        if line and not line.startswith("#"):
            return line.startswith("@live ")
    return False


def pod_fault(job):
    """Why a failed job was its pod's fault, not the request's ("" if it wasn't): worth another pod."""
    if job.get("no_vulkan"):
        return "no Vulkan surface on that pod"
    if job.get("slow_link"):
        return "that pod's link was too slow"
    if job.get("no_ssh"):
        return "that pod never came up"
    return ""


def run_once_more(args, run_=None):
    """run(), and when the pod gave no Vulkan surface, its link was too slow or it never came up (#1879), again on
    another pod, POD_TRIES in all (#1853, #1855, #2127), and on another card (after a slow link, #2127; after no
    Vulkan surface, #2163: three jobs in one day lost both tries to RTX A4000 pods while the A4500s drew). Never
    once a pod wasn't seen gone (rc 5): one at a time."""
    run_ = run_ or run
    out_job = os.path.join(args.out, "job.json")
    base = args.name
    tries = []
    global _wait_until
    _wait_until = None
    t0 = time.time()
    for n in range(POD_TRIES):
        if n:
            args.name = f"{base}-{chr(ord('a') + n)}"
        rc = run_(args)
        if not os.path.exists(out_job):
            return rc
        j = json.load(open(out_job))
        if tries:
            j["first_try"] = tries[0]
            j["tries"] = tries
            json.dump(j, open(out_job, "w"), indent=1)
        why = pod_fault(j)
        if rc in (0, 5) or not why or n == POD_TRIES - 1 or time.time() - t0 > TRY_FOR_MIN * 60:
            return rc
        tries.append({k: j.get(k) for k in ("gpu", "cloud", "pod_minutes", "cost_estimate", "error")})
        if j.get("gpu"):
            SKIP_GPUS.add(j["gpu"])
            if all(g in SKIP_GPUS for g in (BUDGET or {}).get("gpus", [])):
                SKIP_GPUS.clear()   # every card's had its turn: another machine with one of them may be sound
                SKIP_GPUS.add(j["gpu"])
        log(f"{why}: trying another, not on {j.get('gpu')}")
    return rc


def self_test():
    b = {"month_cap_usd": 30.0, "max_rate_per_hour": 0.30}
    assert abs(reserve(b, 60) - 0.30) < 1e-9
    assert refusal(10.0, 0, b, 60) is None
    assert upload_minutes(3300 * 1048576, 14.0) < 5 and upload_minutes(3300 * 1048576, 2.0) > UPLOAD_MAX_MIN
    assert upload_minutes(3300 * 1048576, 0.0) == float("inf")
    # Another pod after a pod's own fault, POD_TRIES at most; not after the request's, nor with a pod still there.
    skipped = set(SKIP_GPUS)
    for seq, want in (([(1, "no_ssh"), (1, "slow_link"), (0, "")], (0, 3)), ([(1, "no_ssh")] * (POD_TRIES + 2), (1, POD_TRIES)),
                      ([(1, ""), (0, "")], (1, 1)), ([(5, "no_ssh"), (0, "")], (5, 1))):
        with tempfile.TemporaryDirectory() as d:
            ran = []

            def fake(a, seq=seq, ran=ran):
                code, fault = seq[len(ran)]
                ran.append(a.name)
                json.dump({"gpu": "G%d" % len(ran), fault or "x": True}, open(os.path.join(a.out, "job.json"), "w"))
                return code
            got = run_once_more(argparse.Namespace(out=d, name="t"), fake)
            assert (got, len(ran)) == want and len(set(ran)) == len(ran), (seq, got, ran)
    SKIP_GPUS.clear()
    SKIP_GPUS.update(skipped)
    # No card free: looked for again till one is, or the wait's up (#1879).
    global _wait_until
    for free_at, want in ((3, "pod"), (10 ** 6, None)):
        clock, looks = [0.0], []
        _wait_until = None
        got = create_or_wait("", "t", lambda *_a: looks.append(1) or ("pod" if len(looks) == free_at else None),
                             lambda s: clock.__setitem__(0, clock[0] + s), lambda: clock[0])
        assert got == want and clock[0] <= CARD_WAIT_MIN * 60 and (want or len(looks) > 10), (free_at, got, len(looks))
    _wait_until = None
    assert refusal(29.71, 0, b, 60) is not None          # 29.71 + 0.30 > 30
    assert refusal(29.2, 2, b, 60) is not None           # two running: 29.2 + 3 x 0.30 = 30.1
    assert refusal(28.0, 2, b, 60) is None
    assert refusal(None, 0, b, 60) is not None           # billing unknown: refuse
    assert refusal(9.73, 0, {"month_cap_usd": 9.0, "max_rate_per_hour": 0.3}, 60) is not None
    for bad in ("requests/render/out/x/godot_0.log.txt", "requests/render/out/x/pod.txt"):
        assert not re.fullmatch(r"requests/render/[^/]+\.txt", bad)
    assert re.fullmatch(r"requests/render/[^/]+\.txt", "requests/render/fp-look.txt")
    leak = "scp ['root@213.173.110.22:/job/x'] -p 22131 at 213.173.110.22:22131 x.proxy.runpod.net; bridge 127.0.0.1:8737"
    clean = scrub(leak)
    assert "213." not in clean and "root@" not in clean and "proxy.runpod" not in clean and "127.0.0.1:8737" in clean, clean
    real = load_budget(None)
    assert real["month_cap_usd"] > 0 and 0 < real["warn_at"] < 1 and real["gpus"]
    log("self-test ok")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", nargs="?", choices=["run", "sweep", "spend", "terminate"])
    ap.add_argument("--budget", help="the budget file (the workflow passes main's copy)")
    ap.add_argument("--json", help="spend: also write the figures here")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--bundle")
    ap.add_argument("--request")
    ap.add_argument("--out", default="build/gpu_out")
    ap.add_argument("--name", default=str(int(time.time())))
    ap.add_argument("--pod")
    ap.add_argument("--max-minutes", type=int, default=40)
    a = ap.parse_args()
    BUDGET.update(load_budget(a.budget))
    if a.self_test:
        return self_test()
    if a.what == "sweep":
        log("swept", sweep())
        return 0
    if a.what == "spend":
        t, b = spend()
        d = {"month_spend": t, "cap": float(BUDGET["month_cap_usd"]),
             "warn_at": float(BUDGET["warn_at"]), "month": month_start().strftime("%Y-%m"), "pods": [
            {k: p.get(k) for k in ("id", "name", "status", "createdAt")} for p in ours()]}
        log(json.dumps(d))
        if a.json:
            json.dump(d, open(a.json, "w"), indent=1)
        return 0
    if a.what == "terminate":
        ok = terminate(a.pod)
        log("terminated:", ok)
        return 0 if ok else 5
    return run_once_more(a)


if __name__ == "__main__":
    sys.exit(main())
