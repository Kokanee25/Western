"""A live game on the GPU pod, played turn by turn from a session (#1853, the mission critic). Runs on the
GitHub runner, called by runpod_job.py for a request whose first command is `@live`:

    @live claude/play-<name>          the channel (tools/gpu/play_channel.py): turns in, answers out
    @game-args --world=valley,--missions
    @start opening|found|packed|carried|door|evening  where the game starts (tools/play_starts/<start>.txt)
    @idle 15                          minutes with no turn before the run ends itself
    @max 40                           minutes the pod may live in all (Sean, #1860: a 30-min play)

The game runs on the pod with the dev bridge (a debug build, `--dev-bridge`: never an export), which
listens only on the pod's 127.0.0.1:8737. The runner reaches it through an SSH tunnel (the job's own key,
made for it and never written anywhere else: runpod_job.py), so the port is never open to the internet.

Each turn: the game let go (`pause off`), the turn's commands in order, a last screenshot and `read
screen`, the game stood still again (`pause on`) while the critic thinks: its thinking costs no game
time. A turn's `screenshot NAME` is taken on the pod and comes back as out/NNNN/NAME.jpg (960 wide).
Directives a turn may hold, alone on a line: `@restart [START]` (the game started again from a start:
after a crash, or to replay a beat), `@end` (the run ends: the pod is terminated).

The record (every turn, answer and screenshot, the status) is also left in the job's out folder, which
render.yml publishes to gpu-renders/<name>/ with the cost.
"""
import json
import os
import re
import shlex
import shutil
import socket
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
from play_channel import Channel, answer_path, turns_in  # noqa: E402

LOCAL_PORT = 18737
POD_GAME = "/job/game"
POD_SHOTS = "/job/shots"
STARTS = os.path.join(ROOT, "tools", "play_starts")
SHOT_NAME = re.compile(r"^[A-Za-z0-9_-]{1,40}$")
# Commands the relay itself adds round each turn.
TURN_HEAD = ["pause off"]
TURN_TAIL = ["read screen 30", "pause on"]
# How long the shader warm-up behind the load card may take after the start's commands (#2168: minutes on a
# slow pod's CPU; a turn sent before it's done meets a black screen or a game too busy to answer).
WARMUP_MIN = 15.0
# The longest the game may take to its first answer, its process still there (minutes, #1879).
UP_MIN = 18.0
# Where the game leaves its crash and freeze notes (user://blackbox, docs/layout/bug-reports.md).
POD_BLACKBOX = '"$HOME/.local/share/godot/app_userdata/Salt Creek/blackbox"'


def parse_request(lines):
    cfg = {"channel": "", "game_args": "--world=valley,--missions", "start": "opening", "idle": 15.0, "max": 40.0}
    for raw in lines:
        line = raw.strip()
        if not line.startswith("@"):
            continue
        word, _, rest = line.partition(" ")
        rest = rest.strip()
        if word == "@live":
            cfg["channel"] = rest
        elif word == "@game-args":
            cfg["game_args"] = rest
        elif word == "@start":
            cfg["start"] = rest
        elif word == "@idle":
            cfg["idle"] = float(rest)
        elif word == "@max":
            cfg["max"] = float(rest)
    if not re.fullmatch(r"claude/play-[A-Za-z0-9][A-Za-z0-9_-]{0,40}", cfg["channel"]):
        raise ValueError(f"@live needs a channel claude/play-<name> (got {cfg['channel']!r})")
    if not re.fullmatch(r"[A-Za-z0-9=,._-]*", cfg["game_args"]):
        raise ValueError(f"@game-args: only flags (got {cfg['game_args']!r})")
    return cfg


def start_lines(start):
    if not re.fullmatch(r"[a-z0-9_]+", start or ""):
        raise ValueError(f"no such start: {start!r}")
    path = os.path.join(STARTS, start + ".txt")
    if not os.path.exists(path):
        raise ValueError(f"no such start: {start} (tools/play_starts/: "
                         f"{', '.join(sorted(f[:-4] for f in os.listdir(STARTS) if f.endswith('.txt')))})")
    return [l.strip() for l in open(path) if l.strip() and not l.strip().startswith("#")]


def plan_turn(n, lines):
    """A turn's commands as the bridge gets them, and the screenshots to bring back: [(name, pod path)].
    Directives (@restart, @end) come back apart."""
    cmds, shots, directives = [], [], []
    for raw in lines:
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("@"):
            directives.append(line)
            continue
        words = line.split()
        if words[0].lower() == "screenshot":
            name = words[1] if len(words) > 1 else f"shot{len(shots) + 1}"
            name = os.path.splitext(os.path.basename(name))[0]
            if not SHOT_NAME.match(name):
                name = f"shot{len(shots) + 1}"
            path = f"{POD_SHOTS}/{n:04d}/{name}.png"
            shots.append((name, path))
            cmds.append(f"screenshot {path}")
            continue
        cmds.append(line)
    last = f"{POD_SHOTS}/{n:04d}/last.png"
    body = TURN_HEAD + cmds + [f"screenshot {last}"] + TURN_TAIL
    return body, shots + [("last", last)], directives


def warmed(reply):
    """Is the shader warm-up done, by `st_warmup`'s reply (ShaderWarmup.last: empty till it is)?"""
    return bool(reply.get("ok")) and bool((reply.get("warmup") or {}).get("frames"))


class Bridge:
    """The game's bridge through the tunnel: one connection a turn, an answer a command."""

    def __init__(self, port=LOCAL_PORT):
        self.port = port

    def up(self, timeout=5):
        try:
            with socket.create_connection(("127.0.0.1", self.port), timeout=timeout) as s:
                s.settimeout(timeout)
                s.sendall(b"ping\n")
                return b"\n" in s.recv(4096)
        except OSError:
            return False

    def send(self, lines, timeout=900):
        out = []
        try:
            s = socket.create_connection(("127.0.0.1", self.port), timeout=20)
        except OSError as e:
            return [{"ok": False, "cmd": lines[0] if lines else "", "error": f"the game didn't answer: {e}"}], False
        s.settimeout(timeout)
        buf = b""
        alive = True
        try:
            for line in lines:
                s.sendall((line + "\n").encode())
                while b"\n" not in buf:
                    chunk = s.recv(1 << 20)
                    if not chunk:
                        raise ConnectionError("the game closed the connection")
                    buf += chunk
                reply, buf = buf.split(b"\n", 1)
                try:
                    out.append(json.loads(reply))
                except ValueError:
                    out.append({"ok": False, "cmd": line, "error": "not JSON: " + reply[:200].decode(errors="replace")})
        except (OSError, ConnectionError) as e:
            alive = False
            out.append({"ok": False, "cmd": line, "error": f"lost the game: {e}"})
        finally:
            s.close()
        return out, alive


class Relay:
    def __init__(self, pod, cfg, out_dir, job, log=print):
        self.pod, self.cfg, self.out, self.job, self.log = pod, cfg, out_dir, job, log
        self.ch = Channel(ROOT, cfg["channel"])
        self.bridge = Bridge()
        self.tunnel = None
        self.t0 = time.time()
        self.last_turn_t = time.time()
        self.done = set()
        self.status = {"state": "starting", "start": cfg["start"], "turns": 0, "game_starts": 0}
        os.makedirs(os.path.join(out_dir, "play"), exist_ok=True)

    # -- the record and the channel ----------------------------------------------------------------

    def put_status(self, **kw):
        self.status.update(kw)
        rate = float(self.job.get("rate_per_hour") or 0)
        mins = (time.time() - self.t0) / 60.0
        self.status.update({"gpu": self.job.get("gpu"), "rate_per_hour": rate, "minutes": round(mins, 1),
                            "cost_so_far": round(rate * mins / 60.0, 3), "at": time.strftime("%H:%M:%S", time.gmtime())})
        text = json.dumps(self.status, indent=1)
        open(os.path.join(self.out, "play", "status.json"), "w").write(text)
        try:
            self.ch.commit({"out/status.json": text}, f"play: {self.status['state']}")
        except RuntimeError as e:
            self.log("status not pushed:", e)

    # -- the pod's game ----------------------------------------------------------------------------

    def open_tunnel(self):
        p = self.pod
        cmd = ["ssh", "-N", "-p", str(p.port)] + p.opts + ["-o", "ExitOnForwardFailure=yes",
               "-L", f"127.0.0.1:{LOCAL_PORT}:127.0.0.1:8737", "root@" + p.host]
        self.tunnel = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    def tunnel_ok(self):
        return self.tunnel is not None and self.tunnel.poll() is None

    def start_game(self, start):
        """The game (re)started on the pod and driven to `start`: (ok, the start's answers)."""
        self.pod.ssh(f"cd {POD_GAME} && python3 tools/bridge.py stop >/dev/null 2>&1; true", timeout=120)
        args = shlex.quote("--game-args=" + self.cfg["game_args"])
        rc = self.pod.ssh(f"cd {POD_GAME} && mkdir -p {POD_SHOTS} && GODOT={POD_GAME}/_godot/godot "
                          f"python3 tools/bridge.py start --size=960x540 {args} > /job/out/game_start.txt 2>&1 </dev/null",
                          timeout=900)
        if not self.tunnel_ok():
            self.open_tunnel()
        if not self.wait_up():
            return False, [{"ok": False, "error": f"the game didn't answer after starting (bridge.py start: {rc})"}]
        self.status["game_starts"] += 1
        replies, alive = self.bridge.send(start_lines(start) + ["pause on"], timeout=1200)
        if alive:
            alive, last = self.wait_warm()
            replies.append(last)
        return alive, replies

    def wait_up(self, sleep=time.sleep, now=time.time):
        """Wait for the game's first answer: it's still behind the load card compiling its shaders, minutes on a pod
        with an old processor (#1879: a Xeon E5-2650 v3 wasn't done in 8). False once the game's gone, or at UP_MIN."""
        t0 = looked = now()
        while now() - t0 < UP_MIN * 60:
            if self.bridge.up():
                return True
            if now() - looked > 30:
                looked = now()
                if self.game_gone():
                    return False
                if not self.tunnel_ok():
                    self.open_tunnel()
            sleep(2)
        return False

    def game_gone(self):
        """The game's process has ended on the pod (a link that won't answer isn't that: ssh's own failure is 255)."""
        try:
            return self.pod.ssh(f"case \"$(awk '/^State/{{print $2}}' /proc/$(cat {POD_GAME}/build/bridge/pid)/status)\""
                                f" in ''|Z*) exit 1;; esac", timeout=60) == 1
        except subprocess.TimeoutExpired:
            return False

    def wait_warm(self):
        """Wait for the load card's shader warm-up to end: (ok, the last answer)."""
        t0 = time.time()
        while True:
            rep, alive = self.bridge.send(["st_warmup"], timeout=600)
            if not alive or warmed(rep[-1]):
                return alive, rep[-1]
            if time.time() - t0 > WARMUP_MIN * 60:
                return False, {"ok": False, "cmd": "st_warmup",
                               "error": f"the shader warm-up wasn't done in {WARMUP_MIN:.0f} min"}
            time.sleep(3)

    def fetch_shots(self, n, shots):
        """The turn's screenshots from the pod, as JPEGs 960 wide: {name: bytes}."""
        local = os.path.join(self.out, "play", f"{n:04d}")
        os.makedirs(local, exist_ok=True)
        self.pod.get_dir(f"{POD_SHOTS}/{n:04d}", local)
        got = {}
        for name, _ in shots:
            png = os.path.join(local, name + ".png")
            if not os.path.exists(png):
                continue
            jpg = os.path.join(local, name + ".jpg")
            try:
                from PIL import Image
                im = Image.open(png).convert("RGB")
                if im.width > 960:
                    im = im.resize((960, round(im.height * 960 / im.width)))
                im.save(jpg, quality=85)
                os.remove(png)
                got[name] = open(jpg, "rb").read()
            except Exception as e:  # noqa: BLE001 - a picture that can't be read is said, not fatal
                self.log("screenshot", name, "not converted:", e)
        return got

    # -- the loop -----------------------------------------------------------------------------------

    def run_turn(self, n, lines):
        body, shots, directives = plan_turn(n, lines)
        answers = []
        end = False
        for d in directives:
            word, _, rest = d.partition(" ")
            if word == "@end":
                end = True
            elif word == "@restart":
                ok, rep = self.start_game(rest.strip() or self.cfg["start"])
                answers.append({"cmd": d, "ok": ok, "started": rest.strip() or self.cfg["start"],
                                "note": "the game started again from there"})
            else:
                answers.append({"cmd": d, "ok": False, "error": "directives: @restart [START], @end"})
        alive = True
        if not end:
            if not self.bridge.up():
                answers.append({"ok": False, "error": "the game isn't answering (crashed?): send @restart [START]"})
                alive = False
            else:
                rep, alive = self.bridge.send(body)
                answers += rep
                if not alive:
                    answers.append({"ok": False, "error": "the game stopped during this turn: send @restart [START]"})
        pics = self.fetch_shots(n, shots) if alive and not end else {}
        text = "".join(json.dumps(a) + "\n" for a in answers)
        open(os.path.join(self.out, "play", f"{n:04d}.jsonl"), "w").write(text)
        files = {answer_path(n): text}
        for name, data in pics.items():
            files[f"out/{n:04d}/{name}.jpg"] = data
        self.ch.commit(files, f"play: answers to turn {n}")
        return end

    def serve(self):
        cfg = self.cfg
        self.put_status(state="starting the game")
        ok, rep = self.start_game(cfg["start"])
        open(os.path.join(self.out, "play", "start.jsonl"), "w").write("".join(json.dumps(a) + "\n" for a in rep))
        if not ok:
            self.put_status(state="ended", error="the game didn't start", start_answers=rep[-3:])
            self.close()   # the game's log, before the pod goes (#1863: opening-6 died loading and left none)
            return 1
        self.put_status(state="live", note="send turns: in/NNNN.txt")
        self.log(f"live: {cfg['start']} ({len(rep)} start commands)")
        rc = 0
        while True:
            mins = (time.time() - self.t0) / 60.0
            if mins > cfg["max"]:
                self.put_status(state="ended", why=f"the run's {cfg['max']:.0f} minutes were up")
                break
            if (time.time() - self.last_turn_t) / 60.0 > cfg["idle"]:
                self.put_status(state="ended", why=f"no turn for {cfg['idle']:.0f} minutes")
                break
            if not self.ch.fetch():
                time.sleep(5)
                continue
            todo = [n for n in turns_in(self.ch.files("in")) if n not in self.done]
            if not todo:
                time.sleep(3)
                continue
            n = todo[0]
            lines = (self.ch.read(f"in/{n:04d}.txt") or "").splitlines()
            open(os.path.join(self.out, "play", f"{n:04d}.txt"), "w").write("\n".join(lines) + "\n")
            self.log(f"turn {n}: {len(lines)} lines")
            try:
                end = self.run_turn(n, lines)
            except Exception as e:  # noqa: BLE001 - said on the channel; the pod is ended by the caller
                self.log("turn failed:", e)
                self.put_status(state="ended", error=f"turn {n}: {e}")
                rc = 1
                break
            self.done.add(n)
            self.last_turn_t = time.time()
            self.status["turns"] = len(self.done)
            if end:
                self.put_status(state="ended", why="@end")
                break
            if len(self.done) % 5 == 0:
                self.put_status(state="live")
        self.close()
        # A little while for the session to read the last status, then the channel goes: the whole record
        # is in the job's out folder, published to gpu-renders/<name>/ with the cost.
        time.sleep(45)
        self.ch.delete()
        return rc

    def close(self):
        try:
            # The guard's notes first: a clean stop clears them (#2168: a freeze it ended read as a crash).
            self.pod.ssh(f"cd {POD_GAME} && cp -f {POD_BLACKBOX}/*.txt /job/out/ 2>/dev/null; "
                         f"python3 tools/bridge.py stop >/dev/null 2>&1; "
                         f"cp -f build/bridge/godot*.log /job/out/ 2>/dev/null; true", timeout=120)
        except Exception:  # noqa: BLE001
            pass
        if self.tunnel_ok():
            self.tunnel.terminate()


def serve(pod, request_path, out_dir, job, log=print):
    """runpod_job.py's live job: the pod set up (pod_job.sh setup), then the relay. 0 ok, 1 failed, 3 no
    Vulkan surface (the caller tries another pod once)."""
    cfg = parse_request(open(request_path).read().splitlines())
    rc = pod.ssh("bash /job/pod_job.sh setup", timeout=1500)
    if rc == 3:
        return 3
    if rc != 0:
        return 1
    r = Relay(pod, cfg, out_dir, job, log)
    try:
        return r.serve()
    except Exception as e:  # noqa: BLE001
        r.put_status(state="ended", error=str(e)[:300])
        r.close()
        raise


def self_test():
    cfg = parse_request(["@live claude/play-opening-1", "@start packed", "@idle 5"])
    assert cfg["channel"] == "claude/play-opening-1" and cfg["start"] == "packed" and cfg["idle"] == 5.0
    for bad in (["@live main"], ["@live claude/play-x", "@game-args --x;rm -rf /"]):
        try:
            parse_request(bad)
            raise AssertionError(f"accepted {bad}")
        except ValueError:
            pass
    body, shots, dirs = plan_turn(3, ["key W 2", "screenshot ../../etc/x.png", "screenshot a b", "@end", "# c", ""])
    assert body[0] == "pause off" and body[-1] == "pause on" and "read screen 30" in body, body
    assert shots[0] == ("x", "/job/shots/0003/x.png") and shots[-1][0] == "last", shots
    assert dirs == ["@end"], dirs
    for s in ("opening", "found", "packed", "carried", "door", "evening"):
        assert start_lines(s), s
    # A slow load is waited for; a game that's gone isn't, nor one past UP_MIN (#1879).
    for up_at, gone_at, want in ((700, 1e9, True), (1e9, 100, False), (1e9, 1e9, False)):
        w, clock = Relay.__new__(Relay), [0.0]
        w.bridge = type("Bridge", (), {"up": lambda _s, at=up_at: clock[0] >= at})()
        w.game_gone, w.tunnel_ok = (lambda at=gone_at: clock[0] >= at), (lambda: True)
        got = w.wait_up(lambda s: clock.__setitem__(0, clock[0] + s), lambda: clock[0])
        assert got == want and clock[0] <= UP_MIN * 60 + 2 and (gone_at > 1e8 or clock[0] < 200), (up_at, gone_at, got)
    # A game that dies at its start still has its log copied off the pod.
    r = Relay.__new__(Relay)
    r.cfg, r.out, r.tunnel, said, ran = cfg, tempfile.mkdtemp(), None, {}, []
    os.makedirs(os.path.join(r.out, "play"))
    r.put_status = said.update
    r.start_game = lambda _start: (False, [{"ok": False, "error": "lost the game"}])
    r.pod = type("Pod", (), {"ssh": lambda _self, cmd, **_kw: ran.append(cmd) or 0})()
    assert r.serve() == 1 and said["state"] == "ended" and "godot*.log /job/out/" in ran[-1], (said, ran)
    shutil.rmtree(r.out)
    # The channel both ways, on a throwaway remote: the session's turn and the runner's answer, made on
    # each other's tips without a working tree.
    with tempfile.TemporaryDirectory() as d:
        subprocess.run(["git", "init", "-q", "--bare", f"{d}/remote.git"], check=True)
        for who in ("session", "runner"):
            subprocess.run(["git", "init", "-q", f"{d}/{who}"], check=True)
            subprocess.run(["git", "-C", f"{d}/{who}", "remote", "add", "origin", f"{d}/remote.git"], check=True)
        a, b = Channel(f"{d}/session", "claude/play-t"), Channel(f"{d}/runner", "claude/play-t")
        a.commit({"README.md": "x"}, "make", create=True)
        assert b.fetch() and b.files() == ["README.md"]
        a.commit({"in/0001.txt": "key W 2\n"}, "turn 1")
        b.commit({"out/0001.jsonl": "{}\n", "out/0001/last.jpg": b"\xff\xd8"}, "answer 1")   # on a stale tip
        a.commit({"in/0002.txt": "nod\n"}, "turn 2")
        assert a.fetch() and turns_in(a.files("in")) == [1, 2] and a.read("out/0001/last.jpg", binary=True) == b"\xff\xd8"
    # The start waits for the shader warm-up, and says so if the game goes meanwhile (#2168).
    no, yes = {"ok": True, "warmup": {}}, {"ok": True, "warmup": {"frames": 24}}
    lost = {"ok": False, "error": "lost the game"}
    r = Relay.__new__(Relay)
    r.bridge = Bridge()
    sleep, time.sleep = time.sleep, lambda _s: None
    try:
        for given, want in (([(no, True), (yes, True)], (True, yes)), ([(no, True), (lost, False)], (False, lost))):
            left = list(given)
            r.bridge.send = lambda _l, timeout=0: (lambda rep, alive: ([rep], alive))(*left.pop(0))
            assert r.wait_warm() == want, (given, want)
    finally:
        time.sleep = sleep
    print("live_relay self-test ok")
    return 0


if __name__ == "__main__":
    sys.exit(self_test())
