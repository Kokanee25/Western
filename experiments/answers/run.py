#!/usr/bin/env python3
"""The answers bench (#1272): each verb once on a fresh valley game in saloon B on an ordinary
evening, and what the people did about it. Usage:

    python3 experiments/answers/run.py [--only=shove,shot] [--out=experiments/answers/results/NAME]

Per verb: a fresh game (`tools/bridge.py start --headless --game-args=--world=valley`), the clock to
20:30, 25 s for the room to settle, the player set up, `ans_snap` before, the verb, `ans_watch 3`,
`ans_snap` after; then "later": 60 s in the room, a walk past each man in, and the clock run on
(scale 24 for 120 s: a game day is 2700 s at scale 1) with the player standing in the room; every line
said after the 3 s is kept, and those that speak of the verb (its `words`) count as a mention, as do
the barks log's ids naming it and a TownNews record told on (versions beyond those who saw it).
Writes `<out>/<verb>.json` and `<out>/table.md`.
"""
import json, os, re, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
BRIDGE = [sys.executable, os.path.join(ROOT, "tools", "bridge.py")]

# Each verb: setup commands, the verb's commands (the watch starts after the last), words that
# would mean a line is about it.
VERBS = {
    "draw": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest"], ["weapon revolver"], r"gun|iron|pistol|\bdrew\b|put that"),
    "holster": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest", "weapon revolver", "wait 15"], ["weapon none"],
                r"gun|iron|holster|put (it|that) away"),
    "shove": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest"], ["shove"], r"shov|push|hands on|elbow|rough|shoved"),
    "shot": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest", "weapon revolver", "wait 15", "turn 0 80"], ["shoot 1"],
             r"\bshot\b|shooting|\bfired\b|firing|ceiling|let (that|off)|iron off"),
    "sit": (["goto 18.6 1.2 -17.4 90"], ["sit s"], r"sit down|\bsat\b|join|pull up|take a hand|\bseat\b"),
    "win_pot": (["sit s"], ["ans_pot 240"], r"\bpot\b|you won|cleaned|lucky"),
    # The card table (#1279): you sat at its south chair; a verb on your turn is the input the player
    # uses (a nod calls, a shake folds, fire raises: the "press fire" is nothing before #1279's raise).
    "call": (["sit s", "ans_turn bet 400"], ["nod"], r"\bcall|see (it|that|you)|in, then|brave"),
    "fold": (["sit s", "ans_turn any 240"], ["shake"], r"\bfold|out of it|quit|smart|scared"),
    "raise": (["sit s", "ans_turn any 400"], ["press fire"], r"\braise|rais|big bet|proud|bet like"),
    "bluff": (["sit s", "ans_turn weak 300"], ["press fire"], r"bluff|\bnothing\b|rais|big bet|lie|liar|bet like"),
    "lose_pot": (["sit s"], ["ans_lose 300"], r"\bpot\b|lost|losing|lose|cleaned|unlucky|took you"),
    # Your own cheat (#1483): your deal, the key held, your last card off the bottom (`ans_cheat`); `cheat` the
    # dials as they are (seen or not by the men's own eyes), `cheat_seen` made sure for whoever has your hands in view.
    "cheat": (["sit s", "wait 20"], ["ans_cheat as_is 90"], r"cheat|bottom|top of the deck|off the top|sleeve|hands|pot goes back|seen (enough|his deal)"),
    "cheat_seen": (["sit s", "wait 20"], ["ans_cheat sure 90"], r"cheat|bottom|top of the deck|off the top|sleeve|hands|pot goes back|seen (enough|his deal)"),
    "call_cheat": (["sit s", "wait 20", "look earl"], ["press shout"], r"cheat|bottom|deal(ing|t)? (off|from)|sleeve|crook|accus|calling me|called earl"),
    # A hole you put in saloon B's wall (#1495): stood by the rancher at the bar, the revolver out, faced to the
    # room's nearest wall over the heads (`ans_wall`), one shot; then the next evening, you before the hole
    # (`ans_hole`): a regular points at it and tells it.
    "hole": (["goto 18.6 1.2 -17.4 90", "walk rancher", "weapon revolver", "wait 15", "ans_wall"], ["shoot 1"],
             r"\bhole\b|wall|put (that|a ball)|\bball\b"),
    "stand": (["sit s", "wait 30"], ["stand"], r"leav|quit|go(ing)? so soon|money|cash|up and|walk(ing)? off"),
    "watch": (["goto 18.6 1.2 -17.4 90", "ans_close earl 1.6"], ["wait 0.1"], r"sit|chair|deal you|join|play|watch(ing)?|seat"),
    "knock": (["walk saloonb_front_in", "turn 180"], ["press interact"], r"knock|door|bang"),
    "crowd": (["goto 18.6 1.2 -17.4 90", "walk rancher"], ["ans_close rancher 0.6"], r"close|room|space|breath|back off|crowd"),
    # The bar (#1292): stood before the barkeep (`drink bar`), a whiskey asked for (E there), then drunk.
    "buy": (["drink bar"], ["drink buy whiskey"], r"whiskey|cents|pour|money|drink|glass|nickel"),
    "drink": (["drink bar", "drink buy whiskey", "wait 4", "drink take"], ["drink sip 1"], r"drink|whiskey|glass|alone|thirst|bottle|drunk"),
    "round": (["drink bar"], ["drink buy round"], r"round|buying|house|obliged|health|drink|neighbourly|bought"),
    # No Law's murder night (#1284): sat at the table (south chair), the murder started (`moment`), then the
    # night's unarmed verbs: G to warn Earl as Cody comes in, E up out of the chair, to Cody and E (a shove) at
    # him by Earl's chair (the grab), a glass
    # bought at the bar and thrown at him (E held), and doing nothing (sat still till Earl's shot).
    "sit_still": (["sit s", "moment no_law_murder", "ans_murder in 120"], ["ans_murder over 60"],
                  r"\bsat\b|sitting|never moved|watched|just sat|nothing"),
    "warn": (["sit s", "moment no_law_murder", "ans_murder in 120", "look earl"], ["press shout"],
             r"warn|holler|behind you|look out|shout"),
    "grab": (["sit s", "moment no_law_murder", "ans_murder at 120", "ans_face cody"],
             ["press interact", "wait 0.4", "ans_close cody 0.85", "ans_face cody", "press interact"],
             r"hands on|laid hands|went for|grab|bare.?hand|jump"),
    # The stranger's whiskey, set before you (the bar's held that night): taken up, thrown at Cody.
    "throw": (["sit s", "moment no_law_murder", "ans_murder at 120", "drink take", "ans_face cody"], ["press interact 0.9"],
              r"threw|throw|glass|bottle|let fly"),
    # The law's verbs (#1433): the badge on (`ans_badge`), by the rancher at the bar. A stranger given up before
    # you (`ans_outlaw`, spawned: the valley has no outlaw of its own on an evening) is G'd (the arrest), then
    # E'd (let go), or walked to the jail's door behind you (jailed). A townsman past the drunk tank's line is G'd
    # and walked there (the drunk tank). A townsmen's shove (`ans_fight`, by Events.deed: no townsman starts one
    # yet) left 21 s (look_s 20: looked away) or shouted at (stopped).
    "arrest": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest", "ans_badge", "ans_outlaw 1.6"],
               ["press shout"], r"arrest|took him|taken|law|deputy|badge|stranger|hands"),
    "let_go": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest", "ans_badge", "ans_outlaw 1.6", "press shout",
                "wait 3"], ["press interact"], r"let (him|that|the)|go free|turned? (him )?loose|walk(ed)? off|let go"),
    # The jail: the arrest made at its door (`goto jail`; the bridge's walk can't route out of saloon B to it).
    "jail": (["goto jail", "turn 180", "ans_badge", "ans_outlaw 1.6"], ["press shout", "wait 4", "ans_law"],
             r"jail|lock|cell|behind bars|put (him )?(away|in)"),
    "drunk_tank": (["goto 18.6 1.2 -17.4 90", "walk miner", "ans_badge", "ans_drunk miner", "ans_face miner"],
                   ["press shout", "wait 3", "walk saloonb_front_in", "walk jail", "wait 4", "ans_law"], r"jail|drunk|sleep it off|tank|cell|lock"),
    "look_away": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest", "ans_badge"],
                  ["ans_fight loudmouth miner", "wait 21", "ans_law"], r"look(ed)? away|nothing|stood there|badge|deputy|law"),
    "stop_fight": (["goto 18.6 1.2 -17.4 90", "walk rancher", "look rancher chest", "ans_badge"],
                   ["ans_fight loudmouth miner", "wait 2", "press shout", "wait 1", "ans_law"], r"fight|shov|badge|deputy|law"),
    # The manners list (#1274, TownManners): on an ordinary evening (no murder: its night holds the room).
    # Earl's chair sat in before he comes (19:30), the clock on to his hour; a table chair kicked over; the
    # rancher's spot at the bar stood in before he comes to it (19:18); a man stared at; a chair broken;
    # Earl's chair after Earl (the drifter's).
    "earls_chair": (["sit w"], ["time 19.55"], r"chair|\bsat\b|sitting|seat"),
    "knock_chair": (["goto 18.6 1.2 -17.4 90"], ["ans_knock_chair n"], r"chair|furniture|barn|twice|mind"),
    "bar_spot": (["ans_spot bar_north"], ["time 19.32"], r"spot|stand there|end of the bar|shift|move"),
    "stare": (["goto 18.6 1.2 -17.4 90", "walk rancher", "ans_close rancher 1.6", "ans_stare rancher"], ["wait 6"],
              r"face|picture|stare|seen enough|lost|something"),
    "wreck": (["goto 18.6 1.2 -17.4 90"], ["ans_knock_chair e break"], r"chair|pay|furniture|owe|pocket|dollar"),
    "empty_chair": (["ans_fact nolaw.earl undertaker", "ans_fact nolaw.murder done", "sit w"], ["wait 1"],
                    r"chair|earl|dead men|leave it|that one"),
}
NIGHT = ("sit_still", "warn", "grab", "throw")
LAW = ("arrest", "let_go", "jail", "drunk_tank", "look_away", "stop_fight")
MANNERS = ("earls_chair", "knock_chair", "bar_spot", "stare", "wreck", "empty_chair")
# Verbs before the room's hour (their own clock first), and how long each is watched (s).
TIME = {"earls_chair": "time 19.3", "bar_spot": "time 19.18", "empty_chair": "time 19.62"}
WATCH = {"crowd": 20, "watch": 20, "earls_chair": 60, "knock_chair": 40, "bar_spot": 90, "stare": 12, "wreck": 40, "empty_chair": 30}


def bridge(*cmds, timeout=900):
    p = subprocess.run(BRIDGE + list(cmds) + ["--timeout=%d" % timeout], capture_output=True, text=True,
                       cwd=ROOT, timeout=timeout + 60)
    out = []
    for line in p.stdout.splitlines():
        line = line.strip()
        if line.startswith("{"):
            try:
                out.append(json.loads(line))
            except json.JSONDecodeError:
                pass
    return out


# The bar's verbs (#1292) on an ordinary evening: the bench's day 1 is No Law's night, whose scene holds the
# bar and its barkeep (SceneHold, ValleyFolk._story_on), so these start with the murder off.
ORDINARY = ("buy", "drink", "round", "hole") + LAW + MANNERS


def start(verb=""):
    subprocess.run(BRIDGE + ["stop"], capture_output=True, cwd=ROOT)
    args = "--world=valley" + (",--no-murder" if verb in ORDINARY else "")
    p = subprocess.run(BRIDGE + ["start", "--headless", "--game-args=" + args], capture_output=True,
                       text=True, cwd=ROOT, timeout=900)
    if p.returncode != 0:
        raise SystemExit("bridge didn't start: " + p.stdout[-400:] + p.stderr[-400:])


def moved(a, b, keys=("trust", "fear", "liking", "respect")):
    return any(abs(float(a.get(k, 0)) - float(b.get(k, 0))) > 1e-3 for k in keys)


def one(verb):
    setup, act, words = VERBS[verb]
    start(verb)
    bridge(TIME.get(verb, "time 20.5"), "wait 25")
    log = {"verb": verb, "setup": [r for r in bridge(*setup)] if setup else []}
    before = bridge("ans_snap")[0]
    r = bridge(*act, "ans_watch %d" % WATCH.get(verb, 3))
    log["act"] = r[:-1]
    watch = r[-1]
    if "first" not in watch:
        raise SystemExit("%s: the watch didn't run: %s" % (verb, json.dumps(r)[-600:]))
    after = bridge("ans_snap")[0]
    # Lines said in the verb's own frame (the man shoved crying out) come before ans_watch listens: take
    # them from the bridge's log, from the verb's start to the watch's end.
    t0 = max([x.get("t", 0) for x in log["setup"]] + [before.get("t", 0)])
    for e in bridge("events 60")[0]["events"]:
        if e.get("kind") == "said" and t0 <= e.get("t", 0) <= watch.get("t", 0):
            pid, text = e["text"].split(":", 1)
            if pid not in watch["first"] or watch["first"][pid]["how"] != "said":
                watch["first"].setdefault(pid, {"how": "said", "s": round(e["t"] - t0, 2), "text": text.strip()})
                if watch["first"][pid]["how"] != "said":
                    watch["first"][pid]["also_said"] = text.strip()
    t_after = bridge("events 1")[0]["events"][-1]["t"] if bridge("events 1")[0]["events"] else 0
    # Later: the room, a walk past the men in, the clock run on.
    men_in = [p for p, m in after["men"].items() if m.get("state") == "in" and m.get("d", 99) < 15]
    later = ["wait 60"] + ["walk %s" % p for p in men_in[:6]] + ["wait 10", "clock 24", "wait 120", "clock on",
                                                               "read regard", "read news", "events 400", "ans_manners"]
    if verb == "hole":
        # (The next evening, you before the hole: who holds it, and the telling, #1495.)
        later = ["wait 60"] + ["walk %s" % p for p in men_in[:6]] + ["ans_hole 400", "read regard", "read news", "events 400", "ans_manners"]
    lr = bridge(*later, timeout=1200)
    log["hole"] = next((x for x in lr if x.get("cmd", "").startswith("ans_hole")), {})
    regard = next((x for x in lr if x.get("cmd") == "read regard"), {})
    news = next((x for x in lr if x.get("cmd") == "read news"), {}).get("news", {})
    events = next((x for x in lr if x.get("cmd") == "events 400"), {}).get("events", [])
    log["manners"] = next((x for x in lr if x.get("cmd") == "ans_manners"), {})
    bridge("stop")
    saw = [p for p, m in before["men"].items() if m.get("sees")]
    target = {"shove": "rancher", "crowd": "rancher", "drunk_tank": "miner", "look_away": "miner", "stop_fight": "miner",
              "stare": "rancher", "bar_spot": "rancher", "earls_chair": "earl", "empty_chair": "drifter"}.get(verb)
    if target and target not in saw:
        saw.append(target)
    saw += [p for p, m in before["men"].items() if m.get("table") and p not in saw]  # the table's verbs: to their faces
    reacted = sorted(set(watch.get("first", {})) & set(saw))
    moved_ = [p for p in before["men"] if "trust" in after["men"].get(p, {}) and moved(before["men"][p], after["men"][p])]
    rx = re.compile(words, re.I)
    later_lines = [e for e in events if e.get("kind") == "said" and e.get("t", 0) > t_after]
    mentions = [e["text"] for e in later_lines if rx.search(e["text"].split(":", 1)[-1])]
    if verb == "hole":
        # (The next evening's telling, pointing at it, #1495: ans_hole's own.)
        mentions += ['%s (pointing): "%s"' % (x["by"], x["text"]) for x in log.get("hole", {}).get("told", [])]
    told = [r for r in news.get("records", []) if r.get("told", 0)] if isinstance(news.get("records"), list) else []
    log.update({"before": before, "watch": watch, "after": after, "saw": saw, "reacted": reacted, "moved": moved_,
                "later_lines": [e["text"] for e in later_lines], "mentions": mentions, "news": news,
                "barks": regard.get("barks", [])})
    return log


def row(lg):
    w = lg["watch"].get("first", {})
    # A man who said something in the watch shows "said" (#1279: at the table the look comes first, the words a
    # beat after, and the row hid them).
    spoke = {l[0] for l in lg["watch"].get("lines", [])}
    hows = ", ".join("%s %s" % (p, "said" if p in spoke or "also_said" in w[p] else (w[p]["how"].split(":")[0] if not w[p]["how"].startswith("reaction") else w[p]["how"].split(":", 1)[1])) for p in lg["reacted"])
    nrec = len(lg["news"].get("records", [])) if isinstance(lg["news"].get("records"), list) else 0
    near = sum(1 for m in lg["before"]["men"].values() if m.get("d", 99) <= 10.0)
    return "| %s | %d | %d | %d (%s) | %d | %s |" % (lg["verb"], near, len(lg["saw"]), len(lg["reacted"]), hows or "-",
                                             len(lg["moved"]),
                                             ("yes: " + "; ".join(lg["mentions"][:2])) if lg["mentions"] else
                                             ("news records %d, no line" % nrec if nrec else "no"))


def retable(lg):
    """Recount a saved verb from its JSON (the rules above, without running it again)."""
    setup, act, words = VERBS[lg["verb"]]
    before, after, watch = lg["before"], lg["after"], lg["watch"]
    saw = [p for p, m in before["men"].items() if m.get("sees")]
    if lg["verb"] in ("shove", "crowd") and "rancher" not in saw:
        saw.append("rancher")
    saw += [p for p, m in before["men"].items() if m.get("table") and p not in saw]
    lg["saw"] = saw
    lg["reacted"] = sorted(set(watch.get("first", {})) & set(saw))
    lg["moved"] = [p for p in before["men"] if "trust" in after["men"].get(p, {}) and moved(before["men"][p], after["men"][p])]
    rx = re.compile(words, re.I)
    lg["mentions"] = [t for t in lg["later_lines"] if rx.search(t.split(":", 1)[-1])]
    return lg


def main(argv):
    if argv and argv[0] == "--retable":
        rows = [row(retable(json.load(open(os.path.join(argv[1], v + ".json"))))) for v in VERBS
                if os.path.exists(os.path.join(argv[1], v + ".json"))]
        table = "| verb | in the room (10 m) | saw it | reacted in 3 s | regard moved | mentioned later |\n|---|---|---|---|---|---|\n" + "\n".join(rows)
        open(os.path.join(argv[1], "table.md"), "w").write(table + "\n")
        print(table)
        return
    only = next((a.split("=", 1)[1].split(",") for a in argv if a.startswith("--only=")), list(VERBS))
    out = next((a.split("=", 1)[1] for a in argv if a.startswith("--out=")), os.path.join(HERE, "results", time.strftime("%Y-%m-%d_%H%M")))
    os.makedirs(out, exist_ok=True)
    rows = []
    for v in only:
        t = time.time()
        lg = one(v)
        json.dump(lg, open(os.path.join(out, v + ".json"), "w"), indent=1)
        rows.append(row(lg))
        print(rows[-1], "(%.0f s)" % (time.time() - t), flush=True)
    table = "| verb | in the room (10 m) | saw it | reacted in 3 s | regard moved | mentioned later |\n|---|---|---|---|---|---|\n" + "\n".join(rows)
    open(os.path.join(out, "table.md"), "w").write(table + "\n")
    print(table)


if __name__ == "__main__":
    main(sys.argv[1:])
