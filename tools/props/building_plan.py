"""The building planner (#2019; Sean, 2026-12-17: "have Claude do the construction and lighting and set list and
dimensions, then send that all off to chat to build then import it"). One plan per building, written from its
plan file (`tools/props/building_plans/<name>.json`) and, where the building has one, its spec
(`config/buildings/<name>.json`), checked against the prop kit (`assets/props/kit/`) so the kit never gets a
second of anything:

    python3 tools/props/building_plan.py barber            # writes docs/briefs/buildings/barber-plan.md
                                                           #    and docs/briefs/buildings/barber-chatgpt.md
    python3 tools/props/building_plan.py barber --check    # only checks; exit 1 on a fault or a stale output
    python3 tools/props/building_plan.py --all [--check]   # every plan file

The plan (`<name>-plan.md`): the building (size, storeys, grade and keeper, CANON's facts and what is only
proposed), then room by room the set list (every prop: its job, size in cm, material and finish, wear and age,
how many, where it stands, whether the kit has it, how it breaks), the lighting (lamps and windows per room,
and the building's `lighting` notes), and the period sources each number is cited from. Never guessed: a new
prop with no source, or a size with none, is a fault (`--check` fails).

The package (`<name>-chatgpt.md`): the new props only, split into ChatGPT days by `DAY_UNITS`, each job paste-ready
in docs/briefs/chatgpt-assets.md's conventions (members and grain, budgets, atlas, the darkening and wear #2022
asked for), and the import checklist for the Claude session that brings them in (the kit file, the placing from
the plan, the in-game test as #1940's).

Plan file fields (all sizes in cm as [width (x), depth (z), height (y)]; places in building metres [x, z] from
the front-left corner, +z into the building, as the specs' `rect`s):
  id, title, spec (optional path), identity {keeper, trade, grade, built, now, canon [..], proposed [..]},
  building {lot, width_m, depth_m, storeys, notes, sources [..]}, use {room: {traffic, smoking, damp, clean}},
  rooms [{id, level, rect [x0, z0, x1, z1], use, windows [{wall, at, w, h, sill}], lamps [{kit, wall, at, height,
  energy, reach, shadows, lit}], props [{id, kit, job, size_cm, material, finish, wear, qty, at|place, facing,
  class, members [{id, grain, material}], breaks, seen_from, source [..], note}]}],
  lighting {..notes the audit adds}, sources {key: {title, date, url, what}},
  quirks [{name, room, what, who, meets, lines [..], fixed}] (#2048: three to six, optional).
A prop's `kit` names the kit file it is (existing) or will be (new): `status` is worked out, never written; `part`
instead names a game part that isn't a kit file (a street's HitchingRail, WaterTrough, Horse; #2150). `fix: true`: made
once, reviewed and sent back to ChatGPT with its own note, so it's on the plan but in no day's jobs (#2178).
A plan's `kind` "street" (#2150) plans a street the same way: its stretches are the rooms, rects in world metres.

The lighting plan (#2163; docs/briefs/cinematography.md section 4): `lighting.plan` {lot (the valley lot the rig
loads), rule (the building's light in a sentence), rooms {id: {motive, sources [..every light and what 1882 thing
gives it..], sun, haze, shots [{name, from [x, y, z], at [x, y, z], fov, hours [..], what}] (two or three a room,
building metres), aim {day|night: {p50 [lo, hi], dark [lo, hi], ...}}}}, pass [..what the pass changed and how it
was judged..]}. Its lamps, doors and windows are never listed by hand: `tools/props/light_census.gd` asks the
building (`building_plans/light/<spec id>.json`) and the plan prints them, with the hours the sun stands at each
window. A plan of `kind` "light" is a lighting plan alone (a building furnished before the planner: its rooms come
from the census, it has no set list and no package). The rig shoots a plan's shots:
`tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/<name>.json`.
"""
import argparse
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
PLANS = os.path.join(HERE, "building_plans")
OUT = os.path.join(ROOT, "docs", "briefs", "buildings")
KIT = os.path.join(ROOT, "assets", "props", "kit")
SPECS = os.path.join(ROOT, "config", "buildings")

# chatgpt-assets.md "Budgets" (LOD0 triangles; atlas): hand-held 0.5-1.5 k, counter-top 1-3 k, furniture 3-6 k,
# large 6-10 k (proposed there). A prop's class is its own `class`, else from its largest side.
CLASSES = {
    "hand-held": {"tris": "0.5-1.5 k", "atlas": "one 1024 (albedo + ORM)", "lod1": False, "units": 1.0},
    "counter-top": {"tris": "1-3 k", "atlas": "one 1024 (albedo + ORM)", "lod1": False, "units": 1.5},
    "furniture": {"tris": "3-6 k", "atlas": "one 1024, 2048 only if its biggest face needs it", "lod1": True,
                  "units": 3.0},
    "large": {"tris": "6-10 k", "atlas": "one 2048 (albedo + ORM)", "lod1": True, "units": 4.0},
}
# The hand-over rule (Sean, 2026-12-18, #2047, after ChatGPT opened PR #2046 to merge its own batch): at the head of
# every building's ChatGPT package, so each new building's brief carries it.
HANDOVER_RULE = ("**The hand-over rule** (Sean, 2026-12-18): ChatGPT hands work over and never installs or merges it. It "
                 "pushes only to a branch named `chatgpt/<what>` (Western for its own original work; the Character Studio "
                 "for anything fitted to Sean's MetaHuman); never edits Western's docs (CLAUDE.md, DESIGN.md, docs/lanes, "
                 "docs/parts, PARTS.md, docs/status), CREDITS.md, project.godot, tests, src/ or assets/props/kit; never "
                 "opens a PR. Its work sits in its own folder with a README (each piece, its source, a suggested kit "
                 "entry). A Claude session reviews it (the import checklist below), brings in what passes and writes the "
                 "credits and docs.")

# PROPOSED (#2019): what one ChatGPT day makes, in the units above. #1940's chair and card table (two furniture
# pieces with members, grain and a 2K atlas, then a fix round) took ChatGPT about a day; so a day is two pieces of
# furniture and their fix, or about ten hand-held things. The first package measures it; change it here.
DAY_UNITS = 8.0

# #2022 (Sean's A, 2026-12-17; PR #2021's critic): ChatGPT's first furniture read "brand-new raw pine", pale and
# unworn. Every job now carries these, scaled by the prop's wear.
WEAR_RULES = [
    "No new wood. Oiled or varnished and darkened by years of hands and smoke: an oiled oak top about RGB (110, 78, 50), "
    "legs and frames about (90, 62, 40), roughness about 0.5 where varnish is worn.",
    "Wear where use puts it: grime darker on edges, corners and under hands; finish worn through on arms, seat fronts "
    "and foot rests; dents and scratches at kicking height; glass rings and a burn or two on tops.",
    "Boards at their real thickness (a table top 22-25 mm, not 44); frames sized for a seated man's thighs and boots.",
    "The albedo carries no lighting; the wear is in the albedo and the ORM's roughness, not in a normal map (optional).",
]


def _kit_index():
    """Every kit file: its kind, wood, look, member count, in_game, and where buildings place it."""
    idx = {}
    for f in sorted(glob.glob(os.path.join(KIT, "*.json"))):
        try:
            d = json.load(open(f))
        except ValueError:
            continue
        kid = os.path.basename(f)[:-5]
        mem = d.get("members")
        box = None
        if isinstance(mem, list):
            lo, hi = [1e9] * 3, [-1e9] * 3
            for m in mem:
                if isinstance(m, dict) and isinstance(m.get("size"), list) and isinstance(m.get("at"), list) \
                        and len(m["size"]) == 3 and len(m["at"]) == 3:
                    for i in range(3):
                        lo[i] = min(lo[i], m["at"][i] - m["size"][i] / 2)
                        hi[i] = max(hi[i], m["at"][i] + m["size"][i] / 2)
            if hi[0] > lo[0]:
                # cm as [w (x), d (z), h (y)]
                box = [round((hi[0] - lo[0]) * 100), round((hi[2] - lo[2]) * 100), round((hi[1] - lo[1]) * 100)]
        idx[kid] = {"box": box, "kind": d.get("kind", "members"), "wood": d.get("wood"), "look": d.get("look"),
                    "members": len(mem) if isinstance(mem, list) else 0, "in_game": bool(d.get("in_game")),
                    "doc": str(d.get("_doc", "")), "placed": []}
    for f in sorted(glob.glob(os.path.join(SPECS, "*.json"))):
        name = os.path.basename(f)[:-5]
        try:
            text = open(f).read()
        except OSError:
            continue
        for kid in set(re.findall(r'"kit":\s*"([a-z0-9_]+)"', text)):
            if kid in idx and name not in idx[kid]["placed"]:
                idx[kid]["placed"].append(name)
    return idx


def _class_of(p):
    if p.get("class") in CLASSES:
        return p["class"]
    big = max(p.get("size_cm") or [0])
    if big <= 30:
        return "hand-held"
    if big <= 60:
        return "counter-top"
    if big <= 200:
        return "furniture"
    return "large"


def _status(p, kits):
    if p.get("part"):
        # A game part that isn't a kit file (#2150: HitchingRail, WaterTrough, Horse, the Corral's fence).
        return "part", "the game's part (`%s`)" % p["part"]
    k = p.get("kit")
    if k in kits:
        e = kits[k]
        where = ", ".join(e["placed"]) if e["placed"] else "placed nowhere yet"
        return "kit", "in the kit (`%s`, %s; %s)" % (k, "in_game" if e["in_game"] else "kit only", where)
    return "new", "**new** (`%s`)" % k


def _breaks(p, kits):
    """How it breaks, in the game's terms: a wooden member cracks along its grain (WoodFracture, #1914); glass is a
    GlassProp; metal and stone are solid; cloth hangs. A kit prop's from its own file."""
    if p.get("breaks"):
        return p["breaks"]
    if p.get("part"):
        return "as the part does"
    k = p.get("kit")
    if k in kits:
        e = kits[k]
        if e["kind"] == "loose":
            return "a loose rigid prop (LooseProp): knocked about, dented, not broken"
        if e["members"] and e["wood"] in ("iron", "stone", "brass", "tin", None):
            return "%d members, %s (KitProp: knocked, tipped and thrown; metal doesn't crack)" % (e["members"], e["wood"] or "metal")
        if e["members"]:
            return "%d members, %s (KitProp: kicks, shots, falls; WoodFracture along each member's grain)" % (
                e["members"], e["wood"])
        return "as its kit file says (%s)" % e["kind"]
    mat = (p.get("material") or "").lower()
    if any(w in mat for w in ("glass", "china", "porcelain", "mirror")):
        return "GlassProp: chips, cracks, shatters"
    if any(w in mat for w in ("oak", "pine", "walnut", "wood", "ash", "maple", "cherry", "mahogany")):
        return "members (one per board or turned part) cracking along their grain (WoodFracture); metal fittings their own parts"
    return "solid (one rigid piece)"


def _fmt_size(s, p=None):
    if not s:
        return "the kit's" if p and p.get("kit") else "?"
    t = " x ".join(("%g" % v) for v in s)
    return t + " (kit)" if p and p.get("_size_from_kit") else t


def _place(p):
    if p.get("at"):
        a = p["at"]
        s = "(%g, %g)" % (a[0], a[1])
        if p.get("facing") is not None:
            s += ", facing %s" % p["facing"]
        return s + (": " + p["place"] if p.get("place") else "")
    return p.get("place", "?")


INHERIT = ("members", "breaks", "class", "chatgpt", "seen_from", "source", "seat")


def resolve(plan, kits):
    """A new kit listed more than once is one thing: later entries take what they leave out from its first entry.
    A kit prop's size is its kit file's (its members' box), never retyped."""
    first = {}
    for r in plan.get("rooms", []):
        for p in r.get("props", []):
            k = p.get("kit")
            if k in kits:
                if kits[k]["box"]:
                    p["size_cm"] = kits[k]["box"]
                    p["_size_from_kit"] = True
                continue
            if k in first:
                for f in INHERIT:
                    if f not in p and f in first[k]:
                        p[f] = first[k][f]
            else:
                first[k] = p
    return plan


def check(plan, kits):
    """Faults that stop a plan: what it says must come from a source, fit its room and not double the kit."""
    faults = []
    srcs = plan.get("sources", {})
    for key in plan.get("building", {}).get("sources", []):
        if key not in srcs:
            faults.append("building: source '%s' isn't in sources" % key)
    ids = set()
    for r in plan.get("rooms", []):
        x0, z0, x1, z1 = r["rect"]
        if not (x1 > x0 and z1 > z0):
            faults.append("%s: rect %s is empty" % (r["id"], r["rect"]))
        for p in r.get("props", []):
            tag = "%s/%s" % (r["id"], p["id"])
            if tag in ids:
                faults.append("%s: listed twice" % tag)
            ids.add(tag)
            need = ("job", "qty", "part") if p.get("part") else (
                ("job", "size_cm", "material", "wear", "qty", "kit") if p.get("kit") not in kits else ("job", "qty", "kit"))
            for f in need:
                if p.get(f) in (None, "", []):
                    faults.append("%s: no %s" % (tag, f))
            if p.get("size_cm") and len(p["size_cm"]) != 3:
                faults.append("%s: size_cm must be [w, d, h]" % tag)
            if not p.get("at") and not p.get("place"):
                faults.append("%s: no place (at or place)" % tag)
            if p.get("at"):
                ax, az = p["at"]
                if not (x0 - 0.01 <= ax <= x1 + 0.01 and z0 - 0.01 <= az <= z1 + 0.01):
                    faults.append("%s: at %s is outside its room %s" % (tag, p["at"], r["rect"]))
            st, _ = _status(p, kits)
            if st == "new":
                if not p.get("source"):
                    faults.append("%s: a new prop needs a period source (never guessed)" % tag)
                kid = p.get("kit") or ""
                if not re.fullmatch(r"[a-z][a-z0-9_]*", kid):
                    faults.append("%s: kit id '%s' isn't lowercase_with_underscores" % (tag, kid))
                if _class_of(p) in ("furniture", "large") and "wood" in _breaks(p, kits) and not p.get("members"):
                    faults.append("%s: breakable wooden furniture needs its members (and grain)" % tag)
            for key in p.get("source", []):
                if key not in srcs:
                    faults.append("%s: source '%s' isn't in sources" % (tag, key))
            for m in p.get("members", []):
                if m.get("grain") not in ("x", "y", "z", None, "none"):
                    faults.append("%s/%s: grain must be x, y, z or none" % (tag, m.get("id")))
        for l in r.get("lamps", []):
            if l.get("kit") not in kits:
                faults.append("%s: lamp kit '%s' isn't in the kit" % (r["id"], l.get("kit")))
    faults += check_light(plan)
    rooms = {r["id"] for r in plan.get("rooms", [])}
    for q in plan.get("quirks", []):
        for f in ("name", "room", "what", "who", "meets", "fixed"):
            if not q.get(f):
                faults.append("quirk %s: no %s" % (q.get("name", "?"), f))
        if q.get("room") and q["room"] not in rooms:
            faults.append("quirk %s: room '%s' isn't in the plan" % (q.get("name", "?"), q["room"]))
    if plan.get("quirks") and not 3 <= len(plan["quirks"]) <= 6:
        faults.append("quirks: three to six (#2048), not %d" % len(plan["quirks"]))
    for key, s in srcs.items():
        if not s.get("title") or not s.get("url"):
            faults.append("source '%s': needs a title and a url" % key)
    # A new kit id shared by two different props is a second of one thing.
    seen = {}
    for r in plan.get("rooms", []):
        for p in r.get("props", []):
            if _status(p, kits)[0] == "new":
                prev = seen.get(p["kit"])
                if prev and (prev.get("size_cm") != p.get("size_cm") or prev.get("material") != p.get("material")):
                    faults.append("%s: new kit '%s' differs from its other use (one kit, one thing)" % (p["id"], p["kit"]))
                seen.setdefault(p["kit"], p)
    return faults


def check_light(plan):
    """A lighting plan's faults (#2163): every room it lights is a room, has two or three key shots from inside it,
    each with its hours, and says what its light is for and where each light comes from."""
    lp = (plan.get("lighting") or {}).get("plan")
    if plan.get("kind") == "light" and not lp:
        return ["a lighting plan (kind light) needs lighting.plan"]
    if not lp:
        return []
    faults = []
    if not lp.get("lot"):
        faults.append("lighting plan: no valley lot (the rig loads it)")
    census = {r["id"]: r for r in plan.get("_census", {}).get("rooms", [])}
    if not census:
        faults.append("lighting plan: no census (godot --headless -s res://tools/props/light_census.gd -- --spec=res://%s)"
                      % plan.get("spec", "config/buildings/<name>.json"))
    for rid, r in lp.get("rooms", {}).items():
        tag = "lighting plan/%s" % rid
        if census and rid not in census:
            faults.append("%s: not a room of the building" % tag)
            continue
        for f in ("motive", "sources"):
            if not r.get(f):
                faults.append("%s: no %s" % (tag, f))
        shots = r.get("shots", [])
        if not 2 <= len(shots) <= 3:
            faults.append("%s: two or three key shots (cinematography.md section 4), not %d" % (tag, len(shots)))
        names = set()
        for sh in shots:
            st = "%s/%s" % (tag, sh.get("name", "?"))
            if not sh.get("name") or sh["name"] in names:
                faults.append("%s: a shot needs its own name" % st)
            names.add(sh.get("name"))
            for f in ("from", "at"):
                if len(sh.get(f, [])) != 3:
                    faults.append("%s: %s must be [x, y, z]" % (st, f))
            if not sh.get("hours") or any(not 0 <= float(h) < 24 for h in sh.get("hours", [])):
                faults.append("%s: hours must be a list of hours of the day" % st)
            if census and len(sh.get("from", [])) == 3:
                x0, z0, x1, z1 = census[rid]["rect"]
                x, y, z = sh["from"]
                if not (x0 - 0.05 <= x <= x1 + 0.05 and z0 - 0.05 <= z <= z1 + 0.05 and y >= census[rid]["floor"] + 0.3):
                    faults.append("%s: its camera %s isn't in its room (rect %s, floor %g)" % (st, sh["from"], census[rid]["rect"],
                                                                                         census[rid]["floor"]))
    return faults


def _hours(h):
    return "%d:%02d" % (int(h), round((h - int(h)) * 60))


def render_light(plan, L):
    """The census's table (every lamp, door and window the building has, by room) and the lighting plan."""
    cen = plan.get("_census")
    lp = (plan.get("lighting") or {}).get("plan")
    if cen:
        L.append("### The lights the building has (`tools/props/light_census.gd`, asked of the building itself)")
        L.append("")
        lt = cen.get("light", {})
        L.append("The building's own dials (its spec's `light`): `window_day` %s, `day_fill` %s. Faces are the valley's compass; "
                 "sun is when it stands in front of the opening (the game's sun: it crosses the %s sky)."
                 % (lt.get("window_day"), lt.get("day_fill"), "north" if cen.get("sun_north", True) else "south"))
        L.append("")
        L.append("| Room | Lamps (how many, energy, reach m, lit) | Doors and windows (faces, size m, sun) |")
        L.append("| --- | --- | --- |")
        rows = list(cen["rooms"]) + ([{"id": "outside (the walk)", "lamps": cen["stray"]["lamps"], "openings": cen["stray"]["openings"]}]
                                     if cen.get("stray", {}).get("lamps") or cen.get("stray", {}).get("openings") else [])
        for r in rows:
            groups = {}
            for l in r["lamps"]:
                key = (l["energy"], l["reach"], tuple(l["lit"]), l.get("shadows", False))
                groups[key] = groups.get(key, 0) + 1
            lamps = "; ".join("%d x %g, %g m, %d-%d h%s" % (n, k[0], k[1], k[2][0], k[2][1], ", shadows" if k[3] else "")
                              for k, n in sorted(groups.items(), key=lambda kv: -kv[1])) or "**none**"
            opens = "; ".join("%s %s %g x %g%s" % (o["kind"], o["faces"], o["w"], o["h"],
                                                 ", sun " + ", ".join("%s-%s" % (_hours(a), _hours(b)) for a, b in o["sun"])
                                                 if o["sun"] else ", no sun") for o in r["openings"]) or "**none**"
            L.append("| %s | %s | %s |" % (r["id"], lamps, opens))
        L.append("")
    if not lp:
        return
    L.append("### The lighting plan (%s; `docs/briefs/cinematography.md` section 4)" % lp.get("issue", "#2163"))
    L.append("")
    if lp.get("rule"):
        L.append(lp["rule"])
        L.append("")
    L.append("Shots are building metres (x along the front, y up, z back); the rig renders each at each of its hours in "
             "the valley: `tools/lighting_bakeoff/bakeoff.gd -- --plan=tools/props/building_plans/%s.json`." % plan["id"])
    for rid, r in lp.get("rooms", {}).items():
        L.append("")
        L.append("#### %s" % rid)
        L.append("")
        L.append("**What its light says:** %s" % r.get("motive", ""))
        L.append("")
        L.append("**Every light and its source:**")
        L.append("")
        for src in r.get("sources", []):
            L.append("- %s" % src)
        L.append("")
        if r.get("sun"):
            L.append("**Sun and sky:** %s" % r["sun"])
            L.append("")
        if r.get("haze"):
            L.append("**Haze and smoke:** %s" % r["haze"])
            L.append("")
        L.append("| Key shot | From | Looks at | fov | Hours | What it must show |")
        L.append("| --- | --- | --- | --- | --- | --- |")
        for sh in r.get("shots", []):
            L.append("| %s | %s | %s | %g | %s | %s |" % (sh["name"], ", ".join("%g" % v for v in sh["from"]),
                                                     ", ".join("%g" % v for v in sh["at"]), sh.get("fov", 66),
                                                     ", ".join("%g" % h for h in sh["hours"]), sh.get("what", "")))
        if r.get("aim"):
            L.append("")
            L.append("**Aims** (the audit's measures, cinematography.md section 5: the median in percent, the dark and "
                     "clipped shares, the brightest pool over the median): " + "; ".join(
                "%s: %s" % (when, ", ".join("%s %s-%s" % (k, v[0], v[1]) for k, v in m.items())) for when, m in r["aim"].items()))
    if lp.get("pass"):
        L.append("")
        L.append("#### The pass")
        L.append("")
        for para in lp["pass"]:
            L.append(para)
            L.append("")


def _src_refs(keys):
    return " ".join("[%s]" % k for k in keys) if keys else ""


# A street is planned the same way as a building (#2150): its stretches are the rooms, in world metres.
WORDS = {
    "building": {"plan": "the building plan", "the": "The building", "rooms": "The rooms", "room": "Room",
                 "set": "The set list, room by room",
                 "place": "Place: building metres (x, z) from the front-left corner, z into the building; facing in "
                          "degrees as the specs' (0 = its front to +z).",
                 "light": "The light, room by room (what the plan gives the shared rig)"},
    "light": {"plan": "the lighting plan", "the": "The building", "rooms": "The rooms", "room": "Room", "set": "",
              "place": "", "light": "The light, room by room"},
    "street": {"plan": "the street dressing plan", "the": "The street", "rooms": "The stretches", "room": "Stretch",
               "set": "The set list, stretch by stretch",
               "place": "Place: a lot's `along` (m east of its x0) and `out` (m off its front; minus is into the street: "
                        "the walk is 0 to -2.4, its street edge -2.4), or the street's world (x, z), as "
                        "`config/valley_street.json` has them; rects are world (x, z), north minus.",
               "light": "The light, stretch by stretch (what the plan gives the shared rig)"},
}


def render_plan(plan, kits, spec):
    b, ident = plan.get("building", {}), plan.get("identity", {})
    w = WORDS.get(plan.get("kind", "building"), WORDS["building"])
    L = []
    L.append("# %s: %s (%s)" % (plan["title"], w["plan"], plan.get("issue", "#2019")))
    L.append("")
    light_only = plan.get("kind") == "light"
    L.append("Written by `tools/props/building_plan.py %s` from `tools/props/building_plans/%s.json`%s: edit the JSON "
             "and re-run, never this file.%s" % (
                 plan["id"], plan["id"], " and `%s`" % plan["spec"] if spec else "",
                 "" if light_only else " Its ChatGPT package: [`%s-chatgpt.md`](%s-chatgpt.md)." % (plan["id"], plan["id"])))
    L.append("")
    L.append("## %s" % w["the"])
    L.append("")
    L.append("- **Keeper:** %s" % ident.get("keeper", "?"))
    L.append("- **Trade:** %s" % ident.get("trade", "?"))
    L.append("- **Grade:** %s" % ident.get("grade", "?"))
    L.append("- **Built / now:** %s / %s" % (ident.get("built", "?"), ident.get("now", 1882)))
    L.append("- **Lot:** %s" % b.get("lot", "?"))
    if plan.get("kind") == "street":
        L.append("- **Size:** %s m long, %s m between the fronts, %s %s" % (b.get("width_m"), b.get("depth_m"),
                                                                       b.get("storeys"), _src_refs(b.get("sources", []))))
    else:
        L.append("- **Size:** %s m wide by %s m deep, %s %s" % (b.get("width_m"), b.get("depth_m"), b.get("storeys"),
                                                           _src_refs(b.get("sources", []))))
    for n in b.get("notes", []):
        L.append("- %s" % n)
    if ident.get("canon"):
        L.append("")
        L.append("**Canon** (fixed): " + " ".join(ident["canon"]))
    if ident.get("proposed"):
        L.append("")
        L.append("**Proposed, not canon** (CANON: never build on one; the plan uses them only where they change no "
                 "fact): " + " ".join(ident["proposed"]))
    L.append("")
    # Rooms summary
    L.append("## %s" % w["rooms"])
    L.append("")
    L.append("| " + w["room"] + " | Level | Rect (x0, z0, x1, z1) m | Size m | Use |")
    L.append("| --- | --- | --- | --- | --- |")
    for r in plan["rooms"]:
        x0, z0, x1, z1 = r["rect"]
        L.append("| %s | %s | %s | %.2f x %.2f | %s |" % (r["id"], r.get("level", "ground"), ", ".join("%g" % v for v in r["rect"]),
                                                    x1 - x0, z1 - z0, r.get("use", "")))
    if plan.get("use"):
        L.append("")
        L.append("**Use (the material layers' numbers, as saloon B's §3):**")
        L.append("")
        L.append("| Room | traffic | smoking | damp | clean | Why |")
        L.append("| --- | --- | --- | --- | --- | --- |")
        for rid, u in plan["use"].items():
            L.append("| %s | %s | %s | %s | %s | %s |" % (rid, u.get("traffic"), u.get("smoking"), u.get("damp"), u.get("clean"),
                                                   u.get("why", "")))
    L.append("")
    # Set lists
    if not light_only:
        L.append("## %s" % w["set"])
        L.append("")
        L.append("Sizes in cm (width x depth x height). " + w["place"] + " Kit: what exists in `assets/props/kit/` "
                 "(PARTS.md, `docs/parts/props.md`); **new** goes to ChatGPT. Breaks: in the game's terms.")
    totals = {"kit": 0, "new": 0, "part": 0}
    for r in ([] if light_only else plan["rooms"]):
        L.append("")
        L.append("### %s" % r["id"])
        L.append("")
        L.append(r.get("use", ""))
        L.append("")
        L.append("| Prop | Job | Size cm | Material, finish | Wear, age | Qty | Place | Kit | Breaks | Source |")
        L.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |")
        for p in r.get("props", []):
            st, stx = _status(p, kits)
            totals[st] += int(p.get("qty", 1))
            mat = "; ".join(x for x in (p.get("material"), p.get("finish")) if x) or "the kit's"
            L.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (
                p["id"], p.get("job", ""), _fmt_size(p.get("size_cm"), p), mat,
                p.get("wear") or "the kit's (the building's wear layers age it)", p.get("qty", 1), _place(p), stx, _breaks(p, kits), _src_refs(p.get("source", []))))
        notes = [p for p in r.get("props", []) if p.get("note")]
        for p in notes:
            L.append("")
            L.append("- *%s:* %s" % (p["id"], p["note"]))
    if not light_only:
        L.append("")
        newk = sorted({p["kit"] for r in plan["rooms"] for p in r.get("props", []) if _status(p, kits)[0] == "new"})
        L.append("**In all:** %d things from the kit, %d new (%d new kit files: %s)%s." % (
            totals["kit"], totals["new"], len(newk), ", ".join("`%s`" % k for k in newk),
            ", %d of the game's parts" % totals["part"] if totals["part"] else ""))
        L.append("")
    # Lighting per room
    L.append("## %s" % w["light"])
    L.append("")
    if not light_only:
        L.append("| " + w["room"] + " | Windows (wall, at, w x h, sill) | Lamps (kit, wall, at, height, energy, reach, shadows, lit) |")
        L.append("| --- | --- | --- |")
    for r in ([] if light_only else plan["rooms"]):
        w = "; ".join("%s %g, %g x %g, sill %g" % (x["wall"], x["at"], x["w"], x["h"], x.get("sill", 0))
                      for x in r.get("windows", [])) or "none"
        lp = "; ".join("%s %s %g, h %g, %g/%g m%s, %s-%s h" % (l["kit"], l["wall"], l["at"], l["height"], l["energy"],
                                                            l["reach"], ", shadows" if l.get("shadows") else "",
                                                            l["lit"][0], l["lit"][1]) for l in r.get("lamps", [])) or "none"
        L.append("| %s | %s | %s |" % (r["id"], w, lp))
    lt = plan.get("lighting")
    if plan.get("_census") or (lt or {}).get("plan"):
        if not light_only:
            L.append("")
        render_light(plan, L)
    if lt:
        L.append("")
        for sec in lt.get("sections", []):
            L.append("### %s" % sec["title"])
            L.append("")
            for para in sec["body"]:
                L.append(para)
                L.append("")
    # Quirks (#2048): the building's small faults and habits, for Sean to pick
    if plan.get("quirks"):
        L.append("## Quirks: small faults and habits (#2048; PROPOSED, for Sean to pick)")
        L.append("")
        L.append("Each is systemic (a thing in the world with a rule, never a one-off script), proposed from the building's age, "
                 "grade and keeper. Any line in one is said through `Speech.say` with its `needs` and its tier (#2056); none is "
                 "written into the town's lines until Sean picks it.")
        L.append("")
        for i, q in enumerate(plan["quirks"], 1):
            L.append("%d. **%s** (%s). %s" % (i, q["name"], q["room"], q["what"]))
            L.append("   - *Who it bothers:* %s" % q["who"])
            L.append("   - *When someone meets it:* %s" % q["meets"])
            if q.get("lines"):
                L.append("   - *Lines:* %s" % " / ".join("\"%s\"" % s for s in q["lines"]))
            L.append("   - *Fixed?* %s" % q["fixed"])
        L.append("")
    # Sources
    L.append("## Sources")
    L.append("")
    for k, s in plan.get("sources", {}).items():
        L.append("- **[%s]** %s (%s). %s <%s>" % (k, s["title"], s.get("date", "n.d."), s.get("what", ""), s["url"]))
    L.append("")
    return "\n".join(L).replace("\n\n\n", "\n\n")


def _new_props(plan, kits):
    """The new kits, once each, with every place they go (a kit is made once, placed many times)."""
    out = {}
    for ri, r in enumerate(plan["rooms"]):
        for p in r.get("props", []):
            if _status(p, kits)[0] != "new" or p.get("fix"):  # `fix`: made once and sent back with its own note, not a new day's job
                continue
            e = out.setdefault(p["kit"], {"p": p, "rooms": [], "qty": 0, "order": ri})
            e["rooms"].append(r["id"])
            e["qty"] += int(p.get("qty", 1))
    return out


def split_days(news):
    """Greedy, biggest first, into days of DAY_UNITS: a day's jobs are made, previewed and fixed in it."""
    # Biggest first (fewest days), then the plan's room order, so a day's things tend to share a room and match.
    jobs = sorted(news.items(), key=lambda kv: (-CLASSES[_class_of(kv[1]["p"])]["units"], kv[1]["order"], kv[0]))
    days = []
    for kid, e in jobs:
        u = CLASSES[_class_of(e["p"])]["units"]
        for d in days:
            if d["units"] + u <= DAY_UNITS:
                d["jobs"].append(kid)
                d["units"] += u
                break
        else:
            days.append({"jobs": [kid], "units": u})
    return days


def render_package(plan, kits):
    news = _new_props(plan, kits)
    days = split_days(news)
    srcs = plan.get("sources", {})
    ident = plan.get("identity", {})
    L = []
    L.append("# %s: the ChatGPT package (%s)" % (plan["title"], plan.get("issue", "#2019")))
    L.append("")
    L.append("Written by `tools/props/building_plan.py %s` from the plan ([`%s-plan.md`](%s-plan.md)); the conventions are "
             "`docs/briefs/chatgpt-assets.md`'s (#1931), the wear #2022's. **%d new props in %d ChatGPT day%s** (a day is "
             "%g units: hand-held 1, counter-top 1.5, furniture 3, large 4; *proposed*, measured on the first package). "
             "Sean pastes the block for each day; nothing here is sent by a session." % (
                 plan["id"], plan["id"], plan["id"], len(news), len(days), "" if len(days) == 1 else "s", DAY_UNITS))
    L.append("")
    L.append(HANDOVER_RULE)
    L.append("")
    for i, d in enumerate(days, 1):
        L.append("## Day %d: %s (%g units)" % (i, ", ".join(d["jobs"]), d["units"]))
        L.append("")
        L.append("Paste everything in the box into ChatGPT, after the standing conventions (chatgpt-assets.md's \"Paste this "
                 "into ChatGPT\": Conventions, Budgets, Things that break, Never, Deliver), or with them if this is a new chat.")
        L.append("")
        L.append("```text")
        L.append("Salt Creek, %s. %s" % (plan["title"], plan.get("chatgpt_setting", "")))
        L.append("")
        L.append("Wear and colour, for every job below (from our test of your chair and card table):")
        for w in WEAR_RULES:
            L.append("- " + w)
        for kid in d["jobs"]:
            e = news[kid]
            p = e["p"]
            c = _class_of(p)
            cl = CLASSES[c]
            w, dp, h = p["size_cm"]
            L.append("")
            L.append("JOB %s (id `%s`, %d needed: %s)" % (kid.upper(), kid, e["qty"], ", ".join(sorted(set(e["rooms"])))))
            L.append("What: %s." % p["job"])
            if p.get("chatgpt"):
                L.append("Sources say: %s" % p["chatgpt"])
            L.append("Size: %g cm wide (x) by %g cm deep (z) by %g cm high (y), from the period sources below; keep to them "
                     "within 2 cm." % (w, dp, h))
            L.append("Material and finish: %s; %s." % (p["material"], p.get("finish", "")))
            L.append("Wear and age: %s." % p["wear"])
            if p.get("members"):
                L.append("Pieces (separate objects named exactly so; each wooden one with an empty Grain_X/Y/Z for its grain):")
                for m in p["members"]:
                    g = m.get("grain")
                    L.append("  - %s: %s%s" % (m["id"], m.get("material", p["material"]),
                                               ", grain %s" % g.upper() if g and g != "none" else ""))
            L.append("Breaks: %s." % _breaks(p, kits))
            L.append("Budget: %s triangles LOD0%s; %s." % (cl["tris"], ", LOD1 at ~40%" if cl["lod1"] else "", cl["atlas"]))
            if p.get("seen_from"):
                L.append("Seen from: %s." % p["seen_from"])
            # ChatGPT can't read the repo: only sources on the web, and the prop's own `chatgpt` line.
            refs = [srcs[k] for k in p.get("source", []) if k in srcs and srcs[k]["url"].startswith("http")]
            if refs:
                L.append("References (size and shape from these; make your own shape, no copied model, no brand):")
                for s in refs:
                    L.append("  - %s (%s): %s %s" % (s["title"], s.get("date", "n.d."), s.get("what", ""), s["url"]))
        L.append("")
        L.append("Hand it over, never install it: push only to a branch named chatgpt/%s-day%d (Salt Creek's game repo; "
                 "anything fitted to Sean's MetaHuman goes to the Character Studio instead), every file in one folder of "
                 "your own (one subfolder a job: blend, GLB, albedo and ORM, previews at 1, 3 and 10 m), with a README "
                 "listing each piece, its real size, triangles, references, what is documented versus your licence, and "
                 "a suggested kit entry. Never edit the game's docs, CREDITS.md, project.godot, tests, src/ or "
                 "assets/props/kit, and never open or merge a pull request: Claude reviews it and brings it in." % (plan["id"], i))
        L.append("```")
        L.append("")
    # Import checklist
    L.append("## The import checklist (the Claude session that brings them in)")
    L.append("")
    L.append("One session a day's delivery, props lane, branch `claude/props-%s-import-<day>`, as #1940 did (PR #2021):" % plan["id"])
    L.append("")
    steps = [
        "The review comes first (Sean, 2026-12-17, #2030): every ChatGPT batch is reviewed by a Claude session before "
        "any of it goes in, against this plan and the props already in the game: size, look (#2022's wear), kit file, "
        "breakage, cost, renders in the valley and one blind critic round; a verdict a prop: in, fix (a note Sean pastes "
        "to ChatGPT) or drop. The batch on ChatGPT's `chatgpt/<what>` branch is never merged as it stands: the session "
        "branches from main and brings in only what passes (sources, LODs and previews stay on ChatGPT's branch).",
        "Read the batch's branch and README; check it touched only its own folder (the hand-over rule above), no paid, "
        "licensed or bundle files (chatgpt-assets.md "
        "\"Never\"); open the GLB headless and list its objects against the job's pieces (names, Grain_ empties).",
        "Check scale and pivot against the plan's size (2 cm), +Z front, origin on the floor at the base's middle (a wall "
        "prop: its back; a hinged part: its hinge); count triangles and texture sizes against the job's budget.",
        "Copy the GLB (its embedded maps taken out, as `experiments/prop_lab/barber_bathhouse/integrate.py` does) and its maps to `assets/props/models/<id>.glb` and `<id>_albedo.png`, `<id>_orm.png` (their .import "
        "as the doctor's: mode 2, mipmaps; lane trap); credit \"made by ChatGPT, 2026-12\" in `CREDITS.md`.",
        "Write the kit file `assets/props/kit/<id>.json`: one member a piece (`draw: {shape: mesh, model: <id>, part: "
        "<piece>}`), its box, wood (`oak`, `pine`...) and grain from its Grain_ empty, `seat` for a seat, `holds` for what "
        "holds water, `in_game: false` until judged; glass as GlassProp, metal solid.",
        ("Place it from the plan in `config/valley_street.json` (a lot's `along`/`out` or the street's `x`/`z`), and "
         "run `tests/test_valley_street_dressing.gd`: nothing left out, every link still walkable."
         if plan.get("kind") == "street" else
         "Place it from the plan: a new dressing batch in the building's spec (or its factory script, never the JSON by "
         "hand where a script writes it), at the plan's (x, z) and facing; `use` points for what a man uses."),
        "The in-game tests as #1940's (`tests/test_chatgpt_furniture.gd`): it loads and stands; a kick slides or tips it; "
        "a square shot holes a board and a grazing one splits it along its grain; a man dropped on it; a seat sits a man "
        "(thigh clearance); what holds water leaks when holed. One test file a building (`tests/test_<name>_props.gd`).",
        "Its cost: draws, triangles and video memory with the building's props in view (`tools/perf_bench.gd`), against "
        "the 1 ms of \"everything else\" (`config/frame_budget.tres`); memory a member against the 15 KB rule.",
        "Render it in the valley by day and lamplight beside the room's other props (software; GPU only for the judged "
        "round, #1565), one blind critic round (a second only if the first fails), then the `waiting on Sean` sheet: "
        "pass, fix (the note to paste to ChatGPT) or fail.",
    ]
    for i, s in enumerate(steps, 1):
        L.append("%d. %s" % (i, s))
    L.append("")
    # Per prop place list for the importer
    L.append("**Where each goes** (from the plan):")
    L.append("")
    L.append("| Kit | Room | Qty | Place | Size cm | Class |")
    L.append("| --- | --- | --- | --- | --- | --- |")
    for r in plan["rooms"]:
        for p in r.get("props", []):
            if _status(p, kits)[0] == "new":
                L.append("| `%s` | %s | %s | %s | %s | %s |" % (p["kit"], r["id"], p.get("qty", 1), _place(p),
                                                          _fmt_size(p["size_cm"], p), _class_of(p)))
    L.append("")
    return "\n".join(L)


_KITS = []


def load(name):
    plan = json.load(open(os.path.join(PLANS, name + ".json")))
    resolve(plan, _KITS[0] if _KITS else _kit_index())
    spec = None
    if plan.get("spec") and os.path.exists(os.path.join(ROOT, plan["spec"])):
        spec = json.load(open(os.path.join(ROOT, plan["spec"])))
    census = os.path.join(PLANS, "light", (spec or {}).get("id", plan["id"]) + ".json")
    if os.path.exists(census):
        plan["_census"] = json.load(open(census))
        if plan.get("kind") == "light" and not plan.get("rooms"):
            plan["rooms"] = [{"id": r["id"], "level": r["level"], "rect": r["rect"], "use": r.get("use", "")}
                             for r in plan["_census"]["rooms"]]
    return plan, spec


def run(name, only_check=False, kits=None):
    kits = kits if kits is not None else _kit_index()
    _KITS[:] = [kits]
    plan, spec = load(name)
    faults = check(plan, kits)
    outs = {os.path.join(OUT, name + "-plan.md"): render_plan(plan, kits, spec)}
    if plan.get("kind") != "light":
        outs[os.path.join(OUT, name + "-chatgpt.md")] = render_package(plan, kits)
    if only_check:
        for path, text in outs.items():
            if not os.path.exists(path) or open(path).read() != text:
                faults.append("%s is stale: re-run tools/props/building_plan.py %s" % (os.path.relpath(path, ROOT), name))
    else:
        os.makedirs(OUT, exist_ok=True)
        for path, text in outs.items():
            with open(path, "w") as f:
                f.write(text)
    return faults


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("name", nargs="?")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args(argv)
    names = sorted(os.path.basename(f)[:-5] for f in glob.glob(os.path.join(PLANS, "*.json"))) if a.all else [a.name]
    if not names or names == [None]:
        ap.error("name a plan, or --all")
    kits = _kit_index()
    bad = 0
    for n in names:
        faults = run(n, a.check, kits)
        for f in faults:
            print("%s: %s" % (n, f))
        bad += len(faults)
        print("%s: %s" % (n, "%d fault(s)" % len(faults) if faults else "ok"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
