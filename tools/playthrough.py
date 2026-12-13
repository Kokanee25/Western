#!/usr/bin/env python3
"""Playthrough films for Sean's phone (#1855): a bot plays one chunk of the game with a player's
controls, filmed with its sound, captioned where a player would be lost, and put on the tour page.

On demand only: GitHub -> Actions -> "Playthrough video" -> Run workflow (.github/workflows/playthrough.yml),
with the chunk and the number of runs (1-3). That calls the GPU runner (render.yml, `play:`), which
writes a request with one `@play` a run (`request` below), and on the pod tools/lab_film.py runs each
`@play` (`play` below) one after the other: never two games at once.

    python3 tools/playthrough.py chunks                        # the chunks, and which have scripts
    python3 tools/playthrough.py request CHUNK RUNS --name=N [--commit=SHA]   # requests/render/N.txt
    python3 tools/playthrough.py play SCRIPT --out=DIR [--size=1280x720] [--fps=30] [--commit=SHA]
        [--no-movie] [--headless]     # a dry run: no film, the bot's notes only (a session's check)
    python3 tools/playthrough.py publish GPU_DIR --run=N --repo=OWNER/NAME   # the workflow's: release + index
    python3 tools/playthrough.py --self-test

A run's script is tools/playthroughs/<chunk>/<n>_<name>.txt: the dev bridge's commands (the bot's
hands are a player's: walk, turn, look, press, key E, nod...; no goto/teleport after the start), and:

    # title: one line           what the run tries (shown under the film)
    @beat TEXT                  a caption at the top as the bot starts on this ("2/5 Pressing the wound")
    @expect TEXT [SECS=20]      wait (game time) till a line on screen holds TEXT; a note if it took
                                over 15 s or never came
    @finish TEXT [SECS=60]      the same, and the run counts as finished once it's met

The bot's notes (the captions "where a player would be lost", and the list under the film):
a walk that stops short (stuck), a command the game refused, an @expect that was slow or never
came, a line on screen too short to read (ScreenText's `short`), and a long walk with nothing on
screen to say where to go. Film time is the frames drawn (`read frame`'s drawn, one a film frame
under Movie Maker) over the fps.

How it's filmed: Godot's Movie Maker (bridge.py --movie=*.avi: MJPEG and the game's own sound mix, in
step), on the pod's GPU: the game plays at its own clock at about play speed, every frame kept and the
sound in sync (a screen grab would drop frames whenever the valley dips under 30 fps). Then ffmpeg:
960x540 H.264 and AAC with the captions burned in (an ASS file; a .vtt beside it), the AVI deleted.
"""
import argparse
import contextlib
import glob
import io
import json
import os
import re
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCRIPTS = os.path.join(ROOT, "tools", "playthroughs")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import bridge  # noqa: E402  (nothing runs on import)

# The chunks, in the slice's order (#1855): one is filmed at a time, the one being worked on.
CHUNKS = {
    "opening": "Waking, the sheriff on the road, the wound, the carry, the doctor's (#1845)",
    "day1": "Day 1 between the doctor's and the saloon (#1850)",
    "no_law_night": "No Law's night: the card table, Earl, the doctor's door, sleeping",
    "no_justice": "No Justice: the Ute camp, Joe, the cabin, each ending (#1848)",
    "free_roam": "Free roam: a walk through town, the church stairs, doors and tight spaces",
}
GAME_ARGS = "--world=valley,--missions"
SLOW_S = 15.0        # an @expect met after longer than this is a note
QUIET_S = 30.0       # a walk this long with no line on screen: "nothing to say where to go"
BEAT_CAP_S = 4.0     # how long a beat's caption stays up
NOTE_CAP_S = 5.0     # and a note's
FILM_W = 960         # the film's width on the phone page (540p)
RELEASE = "playthrough"


# --- The script ----------------------------------------------------------------------------------

def parse(path):
    """(title, steps): steps are ("beat", text) / ("expect"|"finish", text, secs) / ("cmd", line)."""
    title = ""
    steps = []
    for raw in open(path).read().splitlines():
        line = raw.strip()
        if not line:
            continue
        if line.startswith("#"):
            m = re.match(r"#\s*title:\s*(.+)", line)
            if m:
                title = m.group(1).strip()
            continue
        line = re.sub(r"\s+#.*$", "", line)
        if line.startswith("@beat "):
            steps.append(("beat", line[6:].strip()))
        elif line.startswith(("@expect ", "@finish ")):
            word, rest = line.split(" ", 1)
            m = re.match(r"(.+?)\s+(\d+(?:\.\d+)?)$", rest.strip())
            text, secs = (m.group(1), float(m.group(2))) if m else (rest.strip(), 20.0 if word == "@expect" else 60.0)
            steps.append((word[1:], text.strip(), secs))
        elif line.startswith("@"):
            raise ValueError(f"{path}: unknown directive {line.split()[0]} (@beat, @expect, @finish)")
        elif re.match(r"(goto|camera|spawn|time|world|load|continue|newgame|quit)\b", line) and steps:
            # Teleports and the game's own levers only before the first beat (where the run starts).
            if any(s[0] == "beat" for s in steps):
                raise ValueError(f"{path}: `{line}` after the first @beat: the bot plays with a player's controls")
            steps.append(("cmd", line))
        else:
            steps.append(("cmd", line))
    return title, steps


def scripts(chunk):
    return sorted(glob.glob(os.path.join(SCRIPTS, chunk, "[0-9]*_*.txt")))


# --- Notes and captions --------------------------------------------------------------------------

def fmt_t(t):
    return "%d:%02d" % (int(t) // 60, int(t) % 60)


def short_text(t, n=70):
    t = " / ".join(x.strip() for x in str(t).splitlines() if x.strip())
    return t if len(t) <= n else t[: n - 1] + "…"


def quiet_gaps(spans, t0, t1, least=QUIET_S):
    """The stretches in [t0, t1] longer than `least` with no line on screen; spans: [(from, to)]."""
    cuts = sorted((max(a, t0), min(b, t1)) for a, b in spans if b > t0 and a < t1)
    gaps, at = [], t0
    for a, b in cuts:
        if a - at >= least:
            gaps.append((at, a))
        at = max(at, b)
    if t1 - at >= least:
        gaps.append((at, t1))
    return gaps


def ass_time(t):
    t = max(0.0, t)
    return "%d:%02d:%02d.%02d" % (int(t) // 3600, int(t) % 3600 // 60, int(t) % 60, int(round((t % 1) * 100)) % 100)


def ass_escape(s):
    return str(s).replace("\\", "/").replace("{", "(").replace("}", ")").replace("\n", " ")


def captions_ass(events, w=1280, h=720):
    """Beats white at the top left, notes amber at the top centre (the game's own lines are at the bottom)."""
    head = f"""[Script Info]
ScriptType: v4.00+
PlayResX: {w}
PlayResY: {h}
WrapStyle: 0

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Beat,DejaVu Sans,30,&H00FFFFFF,&H00FFFFFF,&H00000000,&H90000000,1,0,0,0,100,100,0,0,3,2,0,7,24,24,20,1
Style: Note,DejaVu Sans,32,&H0066D9FF,&H0066D9FF,&H00000000,&HA0000000,1,0,0,0,100,100,0,0,3,2,0,8,60,60,70,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
    rows = []
    for e in events:
        style = "Beat" if e["kind"] == "beat" else "Note"
        dur = BEAT_CAP_S if style == "Beat" else NOTE_CAP_S
        rows.append(f"Dialogue: 0,{ass_time(e['t'])},{ass_time(e['t'] + dur)},{style},,0,0,0,,{ass_escape(e['text'])}")
    return head + "\n".join(rows) + "\n"


def captions_vtt(events):
    def vt(t):
        t = max(0.0, t)
        return "%02d:%02d:%06.3f" % (int(t) // 3600, int(t) % 3600 // 60, t % 60)
    out = ["WEBVTT", ""]
    for e in events:
        dur = BEAT_CAP_S if e["kind"] == "beat" else NOTE_CAP_S
        out += [f"{vt(e['t'])} --> {vt(e['t'] + dur)}", str(e["text"]).replace("-->", "->"), ""]
    return "\n".join(out)


# --- Playing ------------------------------------------------------------------------------------

class Bot:
    def __init__(self, out, fps, movie, log):
        self.out, self.fps, self.movie, self.log = out, fps, movie, log
        self.events = []          # {"t", "kind": beat|note, "text"}
        self.seen = {}            # screen lines by (text, shown_at): their span in film time
        self.offset = 0.0         # film time - ScreenText's clock
        self.shorts = []          # lines gone short: (from, to, text) in film time

    def ask(self, line, timeout=900):
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            rep = bridge.send([line], timeout=timeout)
        ans = (rep or [None])[0]
        if len(json.dumps(ans)) > 4000:
            ans = json.dumps(ans)[:4000]
        self.log.write(json.dumps({"cmd": line, "wall": round(time.time(), 1), "answer": ans}) + "\n")
        self.log.flush()
        if not rep:
            raise ConnectionError(f"the game didn't answer `{line}` (crashed?)")
        return rep[0]

    def now(self):
        """Film time now (s), and keeps ScreenText's clock tied to it."""
        f = self.ask("read frame").get("frame", {})
        s = self.ask("read screen 80").get("screen", {})
        st = float(s.get("t", 0.0))
        t = float(f.get("drawn", 0)) / self.fps if self.movie else st
        self.offset = t - st
        self.take_screen(s)
        return t

    def take_screen(self, s):
        """Every line seen, with its span in film time; a note for each gone too quick to read."""
        for e in s.get("text", []) or []:
            k = (e.get("text"), e.get("shown_at"))
            a = float(e.get("shown_at", 0)) + self.offset
            self.seen[k] = (a, a + float(e.get("up_s", 0)), e)
        for e in s.get("log", []) or []:
            k = (e.get("text"), e.get("shown_at"))
            a = float(e.get("shown_at", 0)) + self.offset
            first = k not in self.seen or self.seen[k][2].get("short") is None
            self.seen[k] = (a, a + float(e.get("up_s", 0)), e)
            if first and e.get("short") and str(e.get("text", "")).strip():
                self.shorts.append((a, a + float(e.get("up_s", 0)), str(e.get("text"))))

    def short_notes(self):
        """A note for each line gone before it could be read; not for one only restacked or added to
        (the same words up again within a second: ScreenText logs the old label text as gone)."""
        said = set()
        first = min((e["t"] for e in self.events if e["kind"] == "beat"), default=0.0)
        for a, b, text in self.shorts:
            words = text.strip()
            if b - a < 0.3 or words in said or a < first:   # (not the loading screen's)
                continue
            head = words.split("\n")[0][:40]
            again = any(k[0] != text and head in str(k[0]) and b - 0.3 <= sa <= b + 1.0
                        for k, (sa, _sb, _e) in self.seen.items())
            if again:
                continue
            said.add(words)
            self.note(a, f"Too quick to read ({b - a:.1f} s): \"{short_text(words, 60)}\"")

    def visible(self, s):
        return [str(e.get("text", "")) for e in (s.get("text") or [])]

    def beat(self, t, text):
        self.events.append({"t": round(t, 2), "kind": "beat", "text": text})

    def note(self, t, text):
        if any(n["kind"] == "note" and n["text"] == text and abs(n["t"] - t) < 3 for n in self.events):
            return
        self.events.append({"t": round(t, 2), "kind": "note", "text": text})

    def expect(self, text, secs):
        """Wait (game time) till a line on screen holds `text`: (met, seconds waited)."""
        t0 = self.now()
        want = text.lower()
        while True:
            s = self.ask("read screen 80").get("screen", {})
            self.take_screen(s)
            if any(want in v.lower() for v in self.visible(s)):
                return True, self.now() - t0
            if self.now() - t0 >= secs:
                return False, secs
            self.ask("wait 1")


def play(script, out, size="1280x720", fps=30, movie=True, headless=False, commit=""):
    title, steps = parse(script)
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, ".gdignore"), "w").close()
    raw = os.path.join(out, "raw.avi")
    log = open(os.path.join(out, "bot.jsonl"), "w")
    bot = Bot(out, fps, movie, log)
    nbeats = sum(1 for s in steps if s[0] == "beat")
    summary = {"chunk": os.path.basename(os.path.dirname(script)), "script": os.path.relpath(script, ROOT),
               "run": os.path.splitext(os.path.basename(script))[0], "title": title, "commit": commit,
               "finished": False, "stuck_at": "", "error": ""}
    start = ["start", f"--size={size}", f"--fps={fps}", "--game-args=" + GAME_ARGS, "--wait=1200"]
    if movie:
        start.append(f"--movie={raw}")
    if headless:
        start.append("--headless")
    wall0 = time.time()
    beat_n, beat_text, t = 0, "", 0.0
    try:
        with contextlib.redirect_stdout(io.StringIO()) as buf:
            rc = bridge.start(start[1:])
        if rc != 0:
            raise RuntimeError("the game didn't start: " + buf.getvalue().strip()[-300:])
        for step in steps:
            kind = step[0]
            if kind == "beat":
                beat_n += 1
                beat_text = step[1]
                bot.beat(bot.now(), f"{beat_n}/{nbeats}  {beat_text}")
            elif kind in ("expect", "finish"):
                met, waited = bot.expect(step[1], step[2])
                t = bot.now()
                if not met:
                    bot.note(t - waited + 2, f"Waited {waited:.0f} s: no \"{short_text(step[1], 40)}\" on screen")
                    if kind == "finish":
                        summary["stuck_at"] = beat_text
                elif waited > SLOW_S:
                    bot.note(t - 3, f"Took {waited:.0f} s to get \"{short_text(step[1], 40)}\"")
                if kind == "finish" and met:
                    summary["finished"] = True
            else:
                line = step[1]
                t0 = bot.now()
                rep = bot.ask(line)
                t = bot.now()
                verb = line.split()[0]
                if rep.get("ok") is False:
                    bot.note(t, f"{verb}: {short_text(rep.get('error', 'refused'), 60)}")
                if verb == "walk":
                    if rep.get("arrived") is False:
                        where = line.split(" ", 1)[1].replace(" run", "") if " " in line else "?"
                        bot.note(t, f"Stuck walking to {where} ({rep.get('walked_m', '?')} m walked)")
                        summary["stuck_at"] = summary["stuck_at"] or beat_text
                    spans = [(a, b) for a, b, _ in bot.seen.values()]
                    for a, b in quiet_gaps(spans, t0, t):
                        bot.note(a + 5, f"{b - a:.0f} s walking with nothing on screen to say where to go")
        t = bot.now()
        if not any(s[0] == "finish" for s in steps):
            summary["finished"] = not summary["stuck_at"]
    except Exception as e:  # noqa: BLE001 - the game is stopped below whatever went wrong
        summary["error"] = short_text(str(e), 200)
        summary["stuck_at"] = summary["stuck_at"] or beat_text
        bot.note(t, "The game stopped answering: " + short_text(str(e), 50))
    finally:
        with contextlib.redirect_stdout(io.StringIO()):
            bridge.stop()
        for f in glob.glob(os.path.join(ROOT, "build", "bridge", "godot*.log")):
            try:
                open(os.path.join(out, "godot.log"), "w").write(open(f, errors="replace").read()[-200000:])
            except OSError:
                pass
            break
    bot.short_notes()
    # The film starts a second before the first beat: the loading frames (Movie Maker writes them too)
    # are cut, and every caption moves with it.
    beats = [e["t"] for e in bot.events if e["kind"] == "beat"]
    cut = max(0.0, min(beats) - 1.0) if beats and movie else 0.0
    for e in bot.events:
        e["t"] = round(max(0.0, e["t"] - cut), 2)
    t = max(0.0, t - cut)
    summary["cut_s"] = round(cut, 1)
    bot.events.sort(key=lambda e: e["t"])
    summary.update({"film_s": round(t, 1), "wall_s": round(time.time() - wall0, 1),
                    "beats": [e for e in bot.events if e["kind"] == "beat"],
                    "notes": [e for e in bot.events if e["kind"] == "note"]})
    w, h = (int(x) for x in size.split("x"))
    open(os.path.join(out, "captions.ass"), "w").write(captions_ass(bot.events, w, h))
    open(os.path.join(out, "captions.vtt"), "w").write(captions_vtt(bot.events))
    if movie:
        summary.update(encode(out, raw, cut))
    summary["line"] = summary_line(summary)
    json.dump(summary, open(os.path.join(out, "summary.json"), "w"), indent=1)
    # ok: the run was filmed (a stuck bot is a finding, not a failed job); finished: it got through.
    print(json.dumps({"ok": bool(summary.get("film")) or not movie, "finished": summary["finished"], "run": summary["run"],
                      "line": summary["line"], "film": summary.get("film", "")}))
    return 0


def encode(out, raw, cut=0.0):
    """raw.avi from `cut` s -> film.mp4 (960 wide, H.264, AAC, the captions burned in) and a poster; the
    AVI deleted."""
    if not os.path.exists(raw) or os.path.getsize(raw) < 10000:
        return {"film": "", "encode_error": "no film was written"}
    film = os.path.join(out, "film.mp4")
    ass = os.path.join(out, "captions.ass")
    base = ["ffmpeg", "-y", "-loglevel", "error", "-ss", "%.2f" % cut, "-i", raw]
    tail = ["-c:v", "libx264", "-preset", "medium", "-crf", "27", "-pix_fmt", "yuv420p", "-r", "30",
            "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", film]
    burned = True
    r = subprocess.run(base + ["-vf", f"scale={FILM_W}:-2,subtitles={ass}"] + tail, capture_output=True, text=True)
    if r.returncode != 0:   # no libass or no font: the film without, the .vtt beside it on the page
        burned = False
        r = subprocess.run(base + ["-vf", f"scale={FILM_W}:-2"] + tail, capture_output=True, text=True)
    res = {"film": "film.mp4" if r.returncode == 0 else "", "captions_burned": burned and r.returncode == 0}
    if r.returncode != 0:
        res["encode_error"] = r.stderr[-300:]
        return res
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-ss", "8", "-i", film, "-frames:v", "1", "-q:v", "4",
                    os.path.join(out, "poster.jpg")], capture_output=True)
    res["film_mb"] = round(os.path.getsize(film) / 1e6, 1)
    os.remove(raw)
    return res


def summary_line(s):
    how = "Finished" if s.get("finished") and not s.get("error") else \
        ("Stuck" + (f" at {s['stuck_at']}" if s.get("stuck_at") else ""))
    if s.get("error"):
        how += f" ({s['error'][:80]})"
    notes = len(s.get("notes", []))
    return (f"{how}. {fmt_t(s.get('film_s', 0))} of play, {notes} note{'s' if notes != 1 else ''}"
            + (f", commit {s['commit'][:7]}" if s.get("commit") else "") + ".")


# --- The request and publishing ------------------------------------------------------------------

def request(chunk, runs, name, commit=""):
    """The GPU runner's request for `runs` runs of `chunk` (render.yml's `play:`): its path."""
    if chunk not in CHUNKS:
        raise SystemExit(f"no chunk {chunk!r}: {', '.join(CHUNKS)}")
    have = scripts(chunk)
    if not have:
        raise SystemExit(f"{chunk} has no bot script yet (tools/playthroughs/{chunk}/): nothing filmed, no pod started")
    runs = max(1, min(3, int(runs)))
    if not re.fullmatch(r"[A-Za-z0-9_-][A-Za-z0-9._-]*", name):
        raise SystemExit(f"not a request name: {name!r}")
    lines = [f"# Playthrough: {chunk}, {runs} run{'s' if runs > 1 else ''} (#1855, tools/playthrough.py)"]
    for i in range(runs):
        script = os.path.relpath(have[i % len(have)], ROOT)
        lines.append(f"@play {script} $OUT/run{i + 1}" + (f" --commit={commit}" if commit else ""))
    path = os.path.join(ROOT, "requests", "render", name + ".txt")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "w").write("\n".join(lines) + "\n")
    return os.path.relpath(path, ROOT)


def publish(gpu_dir, run, repo):
    """The workflow's: each run's film and summary onto the `playthrough` release as
    play-<run>-<chunk>-<i>.mp4/.json (the tour page lists them). Prints what it did, as JSON."""
    jobs = sorted(glob.glob(os.path.join(gpu_dir, "*", "job.json")))
    job = json.load(open(jobs[0])) if jobs else {}
    films, files = [], []
    for summ in sorted(glob.glob(os.path.join(gpu_dir, "*", "run*", "summary.json"))):
        s = json.load(open(summ))
        d = os.path.dirname(summ)
        i = re.sub(r"\D", "", os.path.basename(d)) or "1"
        stem = f"play-{int(run):05d}-{s['chunk']}-{i}"
        s.update({"name": stem, "actions_run": int(run), "cost_pod": job.get("cost_billed") or job.get("cost_estimate"),
                  "gpu": job.get("gpu"), "pod_minutes": job.get("pod_minutes"),
                  "when": job.get("started", "")})
        if s.get("film") and os.path.exists(os.path.join(d, s["film"])):
            os.replace(os.path.join(d, s["film"]), os.path.join(d, stem + ".mp4"))
            files.append(os.path.join(d, stem + ".mp4"))
            s["film"] = stem + ".mp4"
        if os.path.exists(os.path.join(d, "captions.vtt")):
            os.replace(os.path.join(d, "captions.vtt"), os.path.join(d, stem + ".vtt"))
            files.append(os.path.join(d, stem + ".vtt"))
        json.dump(s, open(os.path.join(d, stem + ".json"), "w"), indent=1)
        files.append(os.path.join(d, stem + ".json"))
        films.append(s)
    if files and repo:
        # (gh's own output to stderr: this prints one JSON line, which the workflow reads, #1855's first run.)
        if subprocess.run(["gh", "release", "view", RELEASE, "--repo", repo], capture_output=True).returncode != 0:
            subprocess.run(["gh", "release", "create", RELEASE, "--repo", repo, "--title", "Playthrough videos",
                            "--notes", "The bot's playthrough films (#1855, tools/playthrough.py). Watch them on the "
                            "site's /tour/.", "--latest=false"], check=True, stdout=sys.stderr)
        subprocess.run(["gh", "release", "upload", RELEASE, "--repo", repo, "--clobber"] + files, check=True,
                       stdout=sys.stderr)
    print(json.dumps({"films": [{k: f.get(k) for k in ("name", "line", "film")} for f in films],
                      "cost": job.get("cost_billed") or job.get("cost_estimate"), "gpu": job.get("gpu"),
                      "pod_minutes": job.get("pod_minutes"), "error": job.get("error") or job.get("refused") or "",
                      "month_spend_after": job.get("month_spend_after"), "month_cap": job.get("month_cap")}))
    return 0


# --- Tests ---------------------------------------------------------------------------------------

def self_test():
    import tempfile
    d = tempfile.mkdtemp()
    p = os.path.join(d, "1_x.txt")
    open(p, "w").write("# title: A try\ngoto homestead\n@beat Waking\nwait 2  # a comment\n"
                       "@expect Nod 30\n@finish day's your own\nwalk sheriff run\n")
    title, steps = parse(p)
    assert title == "A try", title
    assert steps[0] == ("cmd", "goto homestead") and steps[1] == ("beat", "Waking"), steps
    assert steps[2] == ("cmd", "wait 2") and steps[3] == ("expect", "Nod", 30.0), steps
    assert steps[4] == ("finish", "day's your own", 60.0), steps
    open(p, "w").write("@beat Waking\ngoto sheriff\n")
    try:
        parse(p)
        raise AssertionError("a teleport after the first beat must be refused")
    except ValueError:
        pass
    assert quiet_gaps([(0, 5), (50, 60)], 0, 100) == [(5, 50), (60, 100)]
    assert quiet_gaps([(0, 100)], 10, 90) == []
    assert quiet_gaps([], 0, 20) == []
    ev = [{"t": 1.0, "kind": "beat", "text": "1/2 {Waking}"}, {"t": 61.5, "kind": "note", "text": "Stuck"}]
    ass = captions_ass(ev)
    assert "0:00:01.00,0:00:05.00,Beat" in ass and "(Waking)" in ass and "0:01:01.50,0:01:06.50,Note" in ass, ass
    assert "00:01:01.500 --> 00:01:06.500" in captions_vtt(ev)
    assert summary_line({"finished": True, "film_s": 125, "notes": [1, 2], "commit": "abcdef123"}) == \
        "Finished. 2:05 of play, 2 notes, commit abcdef1."
    assert summary_line({"finished": False, "stuck_at": "the ford", "film_s": 5, "notes": []}).startswith("Stuck at the ford.")
    for chunk in CHUNKS:
        for s in scripts(chunk):
            t, st = parse(s)
            assert t and any(x[0] == "beat" for x in st), f"{s}: a title and beats"
    assert scripts("opening"), "the opening has its runs"
    print("self-test ok")
    return 0


def main(argv):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", nargs="?", choices=["chunks", "request", "play", "publish"])
    ap.add_argument("args", nargs="*")
    ap.add_argument("--out")
    ap.add_argument("--size", default="1280x720")
    ap.add_argument("--fps", type=int, default=30)
    ap.add_argument("--no-movie", action="store_true")
    ap.add_argument("--headless", action="store_true")
    ap.add_argument("--commit", default="")
    ap.add_argument("--name")
    ap.add_argument("--run", default="0")
    ap.add_argument("--repo", default="")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args(argv)
    if a.self_test:
        return self_test()
    if a.what == "chunks":
        for c, what in CHUNKS.items():
            print(f"{c:14s} {len(scripts(c))} run scripts  {what}")
        return 0
    if a.what == "request":
        print(request(a.args[0], a.args[1] if len(a.args) > 1 else 1, a.name or f"play-{a.args[0]}", a.commit))
        return 0
    if a.what == "play":
        return play(a.args[0], a.out, a.size, a.fps, movie=not a.no_movie, headless=a.headless, commit=a.commit)
    if a.what == "publish":
        return publish(a.args[0], a.run, a.repo)
    ap.print_help()
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
