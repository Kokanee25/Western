#!/usr/bin/env python3
"""The social lab (#1423): the town's minds run headless for many days, every rule checked.

    python3 experiments/social_lab/run.py --days=1000 --seeds=1-20 [--out=build/social_lab] [--jobs=N]
    python3 experiments/social_lab/run.py --report-only [--out=DIR]      # the reports again from DIR's JSON
    python3 experiments/social_lab/run.py --save-check=3:40 --seeds=1-3  # saved mid-day, loaded, the same after?

Each seed is one Godot process (`lab_main.gd`: no valley scene, the game's classes on tokens), writing
<out>/seed_N.json; then this writes, in <out>:
  summary.md     the failures (rule, seed, day, hour) and oddities first; verbs, incidents, acts, kinds,
                 encounters (and the pairs who never meet), seating, line coverage, script errors
  chronicle.md   the first seed's first week in plain words, a day at a time (oddities first)
  people.md      each person's full days of that week: where, when, with whom, every line said and heard
  demand.md      the LINE DEMAND LIST, worst first (demand.json the same as data)
Long output stays in <out>; a summary line is printed.
"""
import json, os, subprocess, sys, time, collections, statistics
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SCRIPT = os.path.join(ROOT, "docs", "scripts", "town.json")
FOLK = os.path.join(ROOT, "config", "valley_folk.json")
PEOPLE = os.path.join(ROOT, "docs", "story", "people.json")
# Errors the lab's tokens make by being bodiless (Player's @onready children): not findings.
TOKEN_NOISE = ("relative to \"/root/SocialLab",)


def seeds_of(s):
    out = []
    for part in s.split(","):
        if "-" in part:
            a, b = part.split("-")
            out += list(range(int(a), int(b) + 1))
        elif part:
            out.append(int(part))
    return out


def run_seed(seed, days, out, extra=()):
    log = os.path.join(out, "seed_%d.log" % seed)
    cmd = ["godot", "--headless", "--path", ROOT, "-s", "res://experiments/social_lab/lab_main.gd", "--",
           "--seed=%d" % seed, "--days=%d" % days, "--out=%s" % out] + list(extra)
    t0 = time.time()
    with open(log, "w") as f:
        r = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=max(600, days * 12))
    return seed, r.returncode, time.time() - t0


# --- The script's lines ------------------------------------------------------------------------------

def script_lines():
    d = json.load(open(SCRIPT))
    out = {}
    for s in d["scenes"]:
        for l in s.get("lines", []):
            out[l["id"]] = {"scene": s["id"], "speaker": l.get("speaker", ""), "who": l.get("who", ""),
                            "place": l.get("place", ""), "on": (l.get("if") or {}).get("on", ""),
                            "ex": l.get("ex", ""), "words": len(l.get("words", [])), "if": l.get("if") or {},
                            "story": l.get("story", False)}
    return out


def pools():
    return json.load(open(FOLK))["barks"]["pools"]


def names():
    try:
        ps = json.load(open(PEOPLE))["people"]
    except Exception:
        return {}
    out = {}
    for k, p in ps.items():
        out[k] = (p.get("name") or p.get("role") or k)
    return out


# --- Reports -------------------------------------------------------------------------------------------

def load_runs(out):
    runs = []
    for f in sorted(os.listdir(out)):
        if f.startswith("seed_") and f.endswith(".json"):
            runs.append(json.load(open(os.path.join(out, f))))
    return runs


def summary(runs, out, lines):
    days = sum(r["days"] for r in runs)
    md = ["# The social lab: summary", "",
          "%d seeds, %d days each (%d town days); %.0f s of lab time. The game's minds on tokens, no scene (README.md)." %
          (len(runs), runs[0]["days"] if runs else 0, days, sum(r["ms"] for r in runs) / 1000.0), ""]
    # Failures first.
    checks = collections.Counter()
    samples = collections.defaultdict(list)
    for r in runs:
        for k, n in r["agg"]["checks"].items():
            checks[k] += n
        for f in r["fails"]:
            if len(samples[f["rule"]]) < 4:
                samples[f["rule"]].append(f)
    md += ["## Rule failures (worst first)", ""]
    if not checks:
        md.append("None.")
    md += ["| rule | failures | per 100 town days | first seen |", "|---|---|---|---|"]
    for k, n in checks.most_common():
        f = samples[k][0] if samples[k] else {}
        md.append("| %s | %d | %.1f | seed %s day %s %s: %s |" % (k, n, 100.0 * n / max(days, 1), f.get("seed"), f.get("day"),
                  f.get("hour"), f.get("text", "")[:160].replace("|", "/")))
    md.append("")
    for k, fs in samples.items():
        md.append("**%s**" % k)
        for f in fs:
            md.append("- seed %s, day %s, %s: %s" % (f["seed"], f["day"], f["hour"], f["text"]))
        md.append("")
    odd = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["oddities"].items():
            odd[k] += n
    md += ["## Oddities", ""] + ["- %s: %d" % (k, n) for k, n in odd.most_common()] + ([""] if odd else ["None.", ""])
    errs = collections.Counter()
    for r in runs:
        for k, n in r.get("errors", {}).items():
            if not any(x in k for x in TOKEN_NOISE):
                errs[k] += n
    md += ["## Script errors in the game's code during the runs", ""]
    md += ["- %dx %s" % (n, k) for k, n in errs.most_common(20)] or ["None."]
    md.append("")
    st = runs[0].get("static", {}) if runs else {}
    md += ["## The missions table", ""]
    acts = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["acts"].items():
            acts[k] += n
    md += ["- acts played (all seeds): " + ", ".join("%s %d" % kv for kv in acts.most_common())]
    md += ["- an act no act's facts can start: " + ("; ".join(st.get("acts_never", [])) or "none")]
    kinds = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["kinds"].items():
            kinds[k] += n
    md += ["- day kinds: " + ", ".join("%s %d" % kv for kv in kinds.most_common()), ""]
    # Verbs.
    md += ["## Harlan's verbs: does each get an answer?", "",
           "| verb | tried | done | answered (line, news or regard) | a line | news | regard | nobody there | the game has it |", "|---|---|---|---|---|---|---|---|---|"]
    vt = collections.defaultdict(lambda: collections.Counter())
    miss = {}
    for r in runs:
        for v, x in r["agg"]["verbs"].items():
            for k in ("n", "done", "answered", "news", "regard", "no_target", "spoke"):
                vt[v][k] += int(x.get(k, 0))
            if x.get("missing"):
                miss[v] = x["missing"]
    vline = verb_lines(runs)
    for v in sorted(vt, key=lambda v: (v in miss, -vt[v]["done"])):
        x = vt[v]
        md.append("| %s | %d | %d | %d | %d | %d | %d | %d | %s |" % (v, x["n"], x["done"], x["answered"], x["spoke"] or vline.get(v, 0), x["news"],
                  x["regard"], x["no_target"], "MISSING: " + miss[v] if v in miss else "yes"))
    md.append("")
    # Incidents.
    md += ["## Incidents", "", "| incident | times | the news took it | men who saw it |", "|---|---|---|---|"]
    it = collections.defaultdict(collections.Counter)
    for r in runs:
        for k, x in r["agg"]["incidents"].items():
            for kk, n in x.items():
                it[k][kk] += n
    for k, x in sorted(it.items()):
        md.append("| %s | %d | %d | %d |" % (k, x["n"], x["news"], x["seen"]))
    md.append("")
    # Encounters.
    enc = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["encounters"].items():
            enc[k] += n
    pair = collections.Counter()
    where = collections.defaultdict(collections.Counter)
    for k, n in enc.items():
        a, b, area = k.split("|", 2)
        pair[(a, b)] += n
        where[(a, b)][area] += n
    people = runs[0]["people"] if runs else []
    weeks = days / 7.0
    md += ["## Encounters: who meets whom (hours together a week, where)", "",
           "| pair | hours a week | where (most) |", "|---|---|---|"]
    for (a, b), n in pair.most_common(40):
        md.append("| %s + %s | %.1f | %s |" % (a, b, n / weeks, ", ".join("%s %.1f" % (ar, c / weeks) for ar, c in where[(a, b)].most_common(3))))
    never = []
    for i, a in enumerate(sorted(people)):
        for b in sorted(people)[i + 1:]:
            if pair[(a, b)] == 0:
                never.append("%s + %s" % (a, b))
    md += ["", "**Pairs who never meet** (%d of %d): %s" % (len(never), len(people) * (len(people) - 1) // 2, ", ".join(never)), ""]
    # Seating.
    seats = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["seats"].items():
            seats[k] += n
    md += ["## Seating at the card table", "",
           "Who sits together is decided by each man's day (his block's `at` a card `chair`), not by a seating system: "
           "the same men in the same chairs at the same hours (Seating only puts a man in the nearest free chair). Hours a week:", ""]
    md += ["- %s: %.1f" % (k, n / weeks) for k, n in seats.most_common(10)] or ["- nobody sat at the cards"]
    md.append("")
    # Line coverage.
    used = collections.Counter()
    by = collections.defaultdict(collections.Counter)
    at = collections.defaultdict(collections.Counter)
    for r in runs:
        for k, x in r["agg"]["lines"].items():
            used[k] += x["n"]
            for s, n in x["by"].items():
                by[k][s] += n
            for s, n in x["at"].items():
                at[k][s] += n
    pl = pools()
    wrong = []
    for k, c in by.items():
        l = lines.get(k)
        if not l:
            continue
        for s in c:
            if l["who"] and l["who"] != s:
                wrong.append("%s (%s's) said by %s" % (k, l["who"], s))
            elif not l["who"] and l["speaker"] and l["on"] not in ("",) and l["speaker"] not in pl.get(s, pl["_default"]):
                wrong.append("%s (pool %s) said by %s" % (k, l["speaker"], s))
    reachable = {k: l for k, l in lines.items() if l["on"] or l["ex"]}
    never_used = [k for k in reachable if used[k] == 0]
    by_scene = collections.Counter(lines[k]["scene"].split(".")[0] for k in never_used)
    md += ["## Line coverage (docs/scripts/town.json)", "",
           "%d lines in the script; %d carry an `on` or an exchange (sayable by the town's systems); %d of those were said at least once, %d never." %
           (len(lines), len(reachable), len(reachable) - len(never_used), len(never_used)),
           "", "Never said, by scene: " + ", ".join("%s %d" % kv for kv in by_scene.most_common()), ""]
    over = [(k, n) for k, n in used.most_common() if k in lines and lines[k]["words"] <= 1][:15]
    md += ["**Most said (one wording only)**: " + ", ".join("%s %d" % kv for kv in over), ""]
    md += ["**Said by the wrong person**: " + ("; ".join(wrong[:30]) or "none"), ""]
    md += ["**Never said** (first 80): " + ", ".join(sorted(never_used)[:80]), ""]
    save = [f for f in os.listdir(out) if f.startswith("save_seed_")]
    if save:
        md += ["## Save and load mid-day", ""]
        for f in sorted(save):
            s = json.load(open(os.path.join(out, f)))
            md.append("- seed %s, saved day %s step %s:" % (s["seed"], s["day"], s["step"]))
            for k in s:
                if k not in ("seed", "day", "step", "errors"):
                    md.append("  - put back %s: %s" % (k, s[k][:300]))
        md.append("")
    open(os.path.join(out, "summary.md"), "w").write("\n".join(md))
    return checks, never_used


def verb_lines(runs):
    out = collections.Counter()
    for r in runs:
        for d in r["detail"]:
            for e in d["events"]:
                if e.get("what") == "verb" and e.get("spoke"):
                    out[e["verb"]] += 1
    return out


def chronicle(run, out):
    md = ["# The social lab: a week in Salt Creek (seed %d)" % run["seed"], "",
          "Each day in plain words: what went wrong first, then what happened, what spread to whom, whose view of "
          "Harlan moved, and what was said where. Harlan is the lab's stand-in player (README.md).", ""]
    for d in run["detail"]:
        md.append("## Day %d (%s)" % (d["day"], d["kind"]))
        if d["fail"] or d["odd"]:
            md.append("**Wrong:** " + "; ".join(d["fail"][:8] + d["odd"][:4]))
        walk = d.get("walk", {})
        if walk:
            stops = []
            last = None
            for h in sorted(walk, key=lambda x: int(x)):
                if walk[h] != last:
                    stops.append("%s:00 %s" % (int(h) % 24, walk[h]))
                    last = walk[h]
            md.append("Harlan: " + ", ".join(stops) + ".")
        for e in d["events"]:
            md.append("- %05.2f %s" % (e["h"], describe(e)))
        if d["told"]:
            told = collections.Counter("%s told %s (record %s)" % (t[1], t[2], t[3]) for t in d["told"])
            md.append("- the news went round: " + "; ".join(k for k, _ in told.most_common(12)) +
                      (" and %d more" % (len(told) - 12) if len(told) > 12 else ""))
        if d["moved"]:
            md.append("- views of Harlan moved: " + "; ".join("%s %s to %s" % tuple(m) for m in d["moved"]))
        spoken = collections.Counter(l[4] for l in d["lines"])
        md.append("- %d lines said in Harlan's hearing (%s)." % (len(d["lines"]), ", ".join("%s %d" % kv for kv in spoken.most_common(5))))
        for l in d["lines"][:14]:
            md.append("  - %05.2f %s at %s%s: \"%s\" (%s)" % (l[0], l[1], l[4], " to " + l[5] if l[5] else "", l[3], l[2]))
        if len(d["lines"]) > 14:
            md.append("  - ... %d more (people.md)" % (len(d["lines"]) - 14))
        md.append("")
    open(os.path.join(out, "chronicle.md"), "w").write("\n".join(md))


def describe(e):
    w = e.get("what")
    if w == "act":
        return "the story: %s (%s)" % (e["id"], ", ".join("%s=%s" % kv for kv in e.get("sets", {}).items()))
    if w == "verb":
        res = [k for k in ("spoke", "news", "regard") if e.get(k)]
        return "Harlan: %s%s at %s: %s" % (e["verb"], " " + e["whom"] if e.get("whom") else "", e.get("where", "?"),
                                          ("answered by " + ", ".join(res)) if res else "NO ANSWER")
    if w == "shots":
        return "%s fired %d at %s%s: %d saw, %d heard" % (e["by"], e["n"], e["whom"] or "the air", " (killed)" if e["kill"] else "",
                                                          e["saw"], e["heard"])
    if w == "incident":
        return "incident: %s, %s%s; %d saw it; %s" % (e.get("kind", "?"), e["whom"], " by " + e["who"] if e.get("who") else "", e["seen_by"],
                                                       "in the news" if e["news"] else "THE NEWS HAS NOTHING OF IT")
    if w == "found":
        return "%s found %s dead" % (e["by"], e["who"])
    return json.dumps(e)


def people_days(run, out):
    md = ["# Each person's days (seed %d, the first week)" % run["seed"], ""]
    who = sorted({p for d in run["detail"] for p in d["people"]})
    for p in who:
        md.append("## %s" % p)
        for d in run["detail"]:
            segs = d["people"].get(p, [])
            if not segs:
                continue
            md.append("**Day %d (%s)**" % (d["day"], d["kind"]))
            for s in segs:
                line = "- %05.2f %s, %s" % (s["from"], s["area"], s["do"] or "-")
                if s["with"]:
                    line += ", with " + ", ".join(s["with"])
                md.append(line)
                for x in s["said"]:
                    md.append("  - says %05.2f: \"%s\" (%s)" % (x[0], x[2], x[1]))
                for x in s["heard"]:
                    md.append("  - hears %05.2f %s: %s" % (x[0], x[1], x[2]))
        md.append("")
    open(os.path.join(out, "people.md"), "w").write("\n".join(md))


# --- The line demand list -----------------------------------------------------------------------------

VERB_ANSWERS = {
    # verb: the script's line ids (prefixes) that answer it, and how many answers one use asks for
    # (the man it's done to, two who saw it, and the town telling it the next day).
    "shove": (["react.shove", "news.rough", "drunk.shove"], 4), "kick": (["react.shove", "news.rough"], 4),
    "shoot_wound": (["react.", "news.shooting", "harlan.shot"], 4), "shoot_kill": (["react.", "news.killing", "harlan.killer", "undertaker."], 4),
    "shoot_air": (["react.shot_far", "news.shots"], 3), "draw": (["react.gun"], 2), "aim_at": (["react.gun"], 2),
    "drank": (["bar.drunk", "news.bar.drunk"], 2), "bought_round": (["bar.round", "room.toast", "news.bar.round"], 3),
    "won_pot": (["news.cards.won_pot"], 2), "bluff_called": (["news.cards.bluff_called"], 2),
    "called_cheat_true": (["news.cards.cheat_true"], 2), "called_cheat_false": (["news.cards.cheat_false"], 2),
    "warned_earl": (["news.night.warned_earl"], 2), "sat_still": (["news.night.sat_still"], 2), "grabbed_cody": (["news.night.grabbed_cody"], 2),
    "nod": (["drunk.nod"], 1), "shake": (["drunk.shake"], 1), "stood_sarge": (["drunk.drink", "news.bar.stood_sarge"], 2),
    "jail_sarge": (["drunk.lead", "drunk.jail", "news.bar.jailed_sarge"], 3), "let_go_sarge": (["drunk.let_go"], 1),
    "arrest": (["react.arrest", "news.arrest"], 4), "helped": ([], 3), "cheated_at_cards": ([], 3), "ignored_crime": ([], 3), "look_away": ([], 3),
    "detain": ([], 3), "drunk_tank": ([], 3), "take_to_jail": ([], 3),
}


## Exchanges a week wanted of a tied pair who are together where Harlan can hear (one every other day).
PAIR_CAP = 3.0


def demand(runs, out, lines):
    days = sum(r["days"] for r in runs)
    weeks = days / 7.0
    pl = pools()
    rows = []
    # 1. The exchanges: each cast at a place, an hour together awake at spots of that place = one exchange a
    #    player standing with them could hear (Overheard holds one, then they rest).
    opp = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["opps"].items():
            cast, place, _area = k.split("|")
            opp[(cast, place)] += n
    have_ex = collections.Counter()
    script = json.load(open(SCRIPT))
    ex_place = {}
    casts = {}
    for s in script["scenes"]:
        for l in s.get("lines", []):
            if "ex" in l:
                casts.setdefault(l["ex"], set())
                for c in (l.get("who"), l.get("to")):
                    if c:
                        casts[l["ex"]].add(c)
                ex_place[l["ex"]] = l.get("place", "")
    for ex, cast in casts.items():
        have_ex[(",".join(sorted(cast)), ex_place[ex])] += 1
    for (cast, place), n in opp.items():
        # The lab counts a chance per exchange an hour, so a cast with twelve written counted twelve an hour
        # (#1434): the hours they're together is that over the exchanges written for them.
        need = n / weeks / max(1, have_ex[(cast, place)])
        rows.append({"kind": "exchange", "who": cast, "where": place, "situation": "together, calm, at their place",
                     "need_week": round(need, 1), "have": have_ex[(cast, place)],
                     "short": round(max(0.0, need - have_ex[(cast, place)]), 1)})
    # 2. Each person's `pass` (Harlan comes by) and `chat` (Harlan stays by two of them): a line each time.
    pass_n = collections.Counter()
    chat_n = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["demand"].items():
            parts = k.split("|")
            if parts[0] == "pass":
                pass_n[parts[1]] += n
            elif parts[0] == "chat":
                chat_n[parts[1]] += n
    for who, n in pass_n.items():
        mine = pl.get(who, pl["_default"])
        have = sum(l["words"] for l in lines.values() if l["on"] == "pass" and l["speaker"] in mine)
        rows.append({"kind": "pass", "who": who, "where": "wherever Harlan comes by him", "situation": "Harlan passes (a greeting, a look, a word)",
                     "need_week": round(n / weeks, 1), "have": have, "short": round(max(0.0, n / weeks - have), 1)})
    for who, n in chat_n.items():
        mine = pl.get(who, pl["_default"])
        have = sum(l["words"] for l in lines.values() if l["on"] in ("chat", "chat.reply") and l["speaker"] in mine)
        rows.append({"kind": "chat", "who": who, "where": "by another man, Harlan near", "situation": "a word to the man by him",
                     "need_week": round(n / weeks, 1), "have": have, "short": round(max(0.0, n / weeks - have), 1)})
    # 3. Harlan's verbs: a player doing each once a day, each use wanting its answers (the man, two who saw, the
    #    town next day) in words not heard that week.
    for v, (ids, per) in VERB_ANSWERS.items():
        have = sum(l["words"] for k, l in lines.items() if any(k.startswith(p) for p in ids))
        need = 7 * per
        rows.append({"kind": "verb", "who": "anyone there", "where": "", "situation": "answer to " + v,
                     "need_week": need, "have": have, "short": max(0, need - have)})
    # 4. Incidents: event x tie x how known x when, as they happened (each man's first knowing of it a line).
    inc = collections.Counter()
    for r in runs:
        for k, n in r["agg"]["demand"].items():
            if k.startswith("incident|"):
                inc[k[len("incident|"):]] += n
    for k, n in inc.items():
        ev, tie, how, when = k.split("|")
        base = ev.split(".")[0]
        ids = ["news." + base]
        have = sum(l["words"] for kk, l in lines.items() if any(kk.startswith(p) for p in ids)) if tie in ("stranger", "none") and not ev.endswith(".story") else 0
        rows.append({"kind": "incident", "who": "a man who's its " + tie, "where": "", "situation": "%s, %s, %s" % (ev, how.replace("_", " "), when.replace("_", " ")),
                     "need_week": round(n / weeks, 2), "have": have, "short": round(max(0.0, n / weeks - have), 2)})
    # 5. Tied pairs (#1434): two people with a tie on their cards (people.json `ties`) who are together where
    #    Harlan could stand (a walk, the saloon's room, a public place) and have no exchange written for the two
    #    of them. Up to PAIR_CAP a week: what they are to each other is what they'd talk about.
    cards = json.load(open(PEOPLE))["people"]
    tie_of = {}
    for a, c in cards.items():
        for t in c.get("ties", []):
            tie_of[tuple(sorted((a, t["id"])))] = t["kind"] if a < t["id"] else tie_of.get(tuple(sorted((a, t["id"]))), t["kind"])
    pair_h = collections.Counter()
    pair_at = collections.defaultdict(collections.Counter)
    for r in runs:
        for k, n in r["agg"]["encounters"].items():
            a, b, area = k.split("|", 2)
            if area.split(":")[0] in ("lot", "hall", "at"):
                pair_h[tuple(sorted((a, b)))] += n
                pair_at[tuple(sorted((a, b)))][area] += n
    written = collections.Counter()
    for ex, cast in casts.items():
        cl = sorted(cast)
        for i, a in enumerate(cl):
            for b in cl[i + 1:]:
                written[(a, b)] += 1
    for pr, n in pair_h.items():
        if pr not in tie_of:
            continue
        need = min(PAIR_CAP, n / weeks)
        if need < 0.05:
            continue
        rows.append({"kind": "pair", "who": "%s,%s" % pr, "where": pair_at[pr].most_common(1)[0][0],
                     "situation": "tied (%s), together %.1f h a week where Harlan can hear" % (tie_of[pr], n / weeks),
                     "need_week": round(need, 1), "have": written[pr], "short": round(max(0.0, need - written[pr]), 1)})
    rows.sort(key=lambda x: -x["short"])
    by_kind = collections.Counter()
    for x in rows:
        by_kind[x["kind"]] += x["short"]
    total_need = sum(x["need_week"] for x in rows)
    total_have = sum(x["have"] for x in rows)
    total_short = sum(x["short"] for x in rows)
    per = collections.Counter()
    for x in rows:
        if x["kind"] in ("pass", "chat"):
            per[x["who"]] += x["short"]
        elif x["kind"] in ("exchange", "pair"):
            cast = x["who"].split(",")
            for c in cast:
                per[c] += x["short"] / len(cast)
    json.dump({"rows": rows, "total_need_week": total_need, "total_have": total_have, "total_short": total_short,
               "per_person": per}, open(os.path.join(out, "demand.json"), "w"), indent=1)
    md = ["# The line demand list", "",
          "What the town needs written so a player who's there for a whole play-week hears no repeat, against what "
          "docs/scripts/town.json has now, worst first. From %d seeds x %d days (%d play-weeks)." % (len(runs), runs[0]["days"], round(weeks)), "",
          "How each is counted (the assumptions, so they can be argued with):",
          "- **exchange**: an hour a cast is together, awake and calm at spots of the exchange's place = one exchange a player "
          "standing with them could hear (Overheard holds one, then its men rest). Need = such hours a week; have = the "
          "script's exchanges for that cast and place.",
          "- **pass / chat**: each time Harlan comes by a man (pass) or stays by two (chat) in the lab's walk (an hour at a "
          "place, the saloon most evenings) = one line. Have = the wordings in his pools.",
          "- **verb**: a player doing each verb once a day, each use wanting its answers (the man, two who saw, the town's "
          "next-day mention) unheard that week. Have = the wordings of the lines that answer it. A verb the game hasn't got "
          "(arrest's answers, help, look away...) has none.",
          "- **incident**: event x the man's tie to whom it happened (people.json `ties`: family, friend, enemy, owes, owed, "
          "works_for, employs; a like or dislike where there's no tie) x how he knows (saw, heard it, told first-hand by a witness, told third-hand) x "
          "when, each man's first knowing of it counted. Generic news lines (\"him\") count as had only for strangers.",
          "- **pair** (#1434): two people with a tie on their cards (family, friend, enemy, a debt, work) who are together "
          "where Harlan could stand, an hour = one exchange, at most %.0f a week a pair. Have = the exchanges written for "
          "the two of them. People with no tie use the chat pools." % PAIR_CAP,
          "",
          "Shortfall by kind: " + ", ".join("%s %.0f" % kv for kv in by_kind.most_common()), "",
          "**Total: %.0f lines a play-week wanted, %d there, shortfall %.0f.**" % (total_need, total_have, total_short), "",
          "The dead (#1434): on average %.0f of %d people were dead by a run's last day (incidents kill and nobody comes "
          "to replace them), so a long run's week is an emptying town's and reads low. For the living town run many "
          "seeds for a few weeks (`--days=28 --seeds=1-100`)." % (
              sum(len(r["agg"]["deaths"]) for r in runs) / float(len(runs)), len(runs[0]["people"])), "",
          "Per person (pass, chat and their exchanges' share): " + ", ".join("%s %.0f" % kv for kv in per.most_common()), "",
          "| short | need/week | have | kind | who | where | situation |", "|---|---|---|---|---|---|---|"]
    for x in rows[:150]:
        md.append("| %s | %s | %s | %s | %s | %s | %s |" % (x["short"], x["need_week"], x["have"], x["kind"], x["who"], x["where"], x["situation"]))
    if len(rows) > 150:
        md.append("| ... | | | | %d more in demand.json | | |" % (len(rows) - 150))
    never_meet_ex = [ex for ex, cast in casts.items() if opp[(",".join(sorted(cast)), ex_place[ex])] == 0]
    md += ["", "**Exchanges whose cast is never together at their place** (%d of %d: written, never heard): %s" %
           (len(never_meet_ex), len(casts), ", ".join(sorted(never_meet_ex)))]
    open(os.path.join(out, "demand.md"), "w").write("\n".join(md))
    return total_need, total_have, total_short


def main():
    args = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in sys.argv[1:] if a.startswith("--"))
    out = os.path.abspath(args.get("out", os.path.join(ROOT, "build", "social_lab")))
    os.makedirs(out, exist_ok=True)
    seeds = seeds_of(args.get("seeds", "1-4"))
    days = int(args.get("days", "100"))
    jobs = int(args.get("jobs", str(os.cpu_count() or 2)))
    if "report-only" not in args:
        for f in os.listdir(out):
            if (f.startswith("seed_") or f.startswith("save_seed_")) and (f.endswith(".json") or f.endswith(".log")):
                os.remove(os.path.join(out, f))
        extra = ["--save-check=%s" % args["save-check"]] if "save-check" in args else []
        if "proposed" in args:
            extra.append("--proposed=1")
        t0 = time.time()
        with ThreadPoolExecutor(max_workers=jobs) as ex:
            res = list(ex.map(lambda s: run_seed(s, days, out, extra), seeds))
        bad = [r for r in res if r[1] != 0]
        print("social_lab: %d seeds x %d days in %.0f s%s" % (len(seeds), days, time.time() - t0,
              (" (failed: %s)" % bad) if bad else ""))
        if extra:
            for s in seeds:
                p = os.path.join(out, "save_seed_%d.json" % s)
                if os.path.exists(p):
                    d = json.load(open(p))
                    print("  seed %d: " % s + "; ".join("%s: %s" % (k, str(v)[:90]) for k, v in d.items() if k not in ("seed", "day", "step", "errors")))
            return
    runs = load_runs(out)
    if not runs:
        print("social_lab: no runs in %s" % out)
        return
    lines = script_lines()
    checks, never = summary(runs, out, lines)
    chronicle(runs[0], out)
    people_days(runs[0], out)
    need, have, short = demand(runs, out, lines)
    print("social_lab: failures %s; lines never said %d; demand %.0f a week, have %d, short %.0f. Reports in %s" %
          (dict(checks.most_common()), len(never), need, have, short, out))


if __name__ == "__main__":
    main()
