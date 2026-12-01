# One-off (#1379): how spec_building.gd was split into the builder and four helpers, after #1365's
# split_valley_folk.py (the pattern). Run from the repo root on the unsplit file:
#   python3 tools/refactor/split_spec_building.py .
# then godot --headless --import, and tools/refactor/check_moves.py (its PREFIX for this split) for the proof.
"""Split src/structures/spec_building.gd into the builder (the node) + helpers (#1379). Moves only:
function bodies move verbatim, with bare references to the node's members (its own and those it
inherits from FalseFrontBuilding and Structure, and Node3D's) prefixed so they reach it."""
import re, sys, os, subprocess

ROOT = sys.argv[1]
SRC = os.path.join(ROOT, "src/structures/spec_building.gd")
PARENTS = [("FalseFrontBuilding", "src/structures/false_front_building.gd"), ("Structure", "src/structures/structure.gd")]
NODE = "bu"            # the helpers' handle on the builder (no local in the file is called this)
NODE_CLS = "SpecBuilding"  # the builder's script, preloaded in each helper under this name


def toplevel(l):
    return l and not l[0].isspace() and not l.startswith("#")


def chunks(lines):
    items = []
    for idx, l in enumerate(lines):
        if not toplevel(l):
            continue
        s = idx
        while s > 0 and (lines[s-1].startswith("#") or lines[s-1].strip() == "") and s - 1 >= (items[-1]["head"] + 1 if items else 0):
            s -= 1
        if items:
            items[-1]["end"] = s
        m = re.match(r"(static\s+)?func\s+(\w+)", l)
        if m:
            kind, name, static = "func", m.group(2), bool(m.group(1))
        else:
            m = re.match(r"(?:@\w+(?:\(.*?\))?\s+)*(static var|var|const|signal|class_name|extends|enum|class)\s+(\w+)", l)
            kind, name, static = (m.group(1), m.group(2), m.group(1) == "static var") if m else ("other", "", False)
        items.append(dict(kind=kind, name=name, start=s, head=idx, end=len(lines), static=static))
    if items:
        items[0]["start"] = 0
    return items


lines = open(SRC).read().split("\n")
if lines and lines[-1] == "":
    lines.pop()
items = chunks(lines)
funcs = {it["name"]: it for it in items if it["kind"] == "func"}
node_vars = {it["name"] for it in items if it["kind"] == "var"}
node_signals = {it["name"] for it in items if it["kind"] == "signal"}
node_consts = {it["name"]: it for it in items if it["kind"] in ("const", "static var", "enum", "class")}

# what the builder inherits: name -> (class, kind, static)
inherited = {}
for cls, path in PARENTS:
    for it in chunks(open(os.path.join(ROOT, path)).read().split("\n")):
        if it["name"] and it["name"] not in inherited:
            inherited[it["name"]] = (cls, it["kind"], it["static"])

# --- assignment ------------------------------------------------------------------------------------
HELPERS = {  # key: (class_name, node var, file, functions)
    "openings": ("BuildingOpenings", "doorways", "building_openings.gd",
                 ["_openings", "_leaves", "_leaf", "_corner_frame", "_diag", "_corner_entrance", "_bar_brackets",
                  "latched_door", "leaf_shut", "shut_leaf", "open_leaf"]),
    "stairs": ("BuildingStairs", "stairwork", "building_stairs.gd",
               ["_landings", "_side_ramp", "_stair", "_curtail", "_stairs_inside", "_outside_stair", "_balconies",
                "_gallery_rails", "_ladders"]),
    "furnishing": ("BuildingFurnishing", "furnisher", "building_furnishing.gd",
                   ["_hung", "_repairs", "_tilt_member", "_drop_leaf", "_snap_member", "_dust", "_chandelier",
                    "_furniture_members", "_lamp", "_lamps", "_kit_lamps", "_kit_lamp_light", "_kit", "_dressing",
                    "_spawn", "_stage", "open_curtain", "close_curtain"]),
    "use": ("BuildingUsePoints", "usepoints", "building_use_points.gd", ["_use_points", "traffic_ways"]),
}
where = {name: None for name in funcs}
for key, h in HELPERS.items():
    for name in h[3]:
        assert name in funcs, name
        assert not funcs[name]["static"], name
        assert name not in inherited, "an override stays on the node: " + name
        where[name] = key
helper_vars = {h[1] for h in HELPERS.values()}
assert not (helper_vars & (node_vars | set(funcs) | set(inherited)))

# Node3D / Node / Object members a moved body may use bare (the compiler catches the rest on RefCounted;
# Object's are listed because a RefCounted has them too, and they'd bind to the helper silently).
NODE_BUILTINS = {"add_child", "remove_child", "get_tree", "get_parent", "get_viewport", "get_world_3d", "get_node",
                 "get_node_or_null", "get_children", "get_child", "get_child_count", "has_node", "find_child",
                 "is_inside_tree", "is_node_ready", "add_to_group", "remove_from_group", "is_in_group", "queue_free",
                 "name", "owner", "position", "rotation", "basis", "transform", "global_position",
                 "global_transform", "global_basis", "global_rotation", "to_global", "to_local", "visible",
                 "set_physics_process", "set_process", "get_index", "move_child", "scale",
                 "set_meta", "get_meta", "has_meta", "remove_meta", "connect", "disconnect", "is_connected",
                 "emit_signal", "call", "call_deferred", "set_deferred", "get", "set", "has_method",
                 "get_instance_id", "notification", "get_script", "free", "is_queued_for_deletion"}

ident = re.compile(r"[A-Za-z_]\w*")


def tokens(line):
    j, L = 0, len(line)
    while j < L:
        c = line[j]
        if c == "#":
            return
        if c in "\"'":
            # &"x" and ^"x" are strings too
            q = c
            j += 1
            while j < L and line[j] != q:
                if line[j] == "\\":
                    j += 1
                j += 1
            j += 1
            continue
        m = ident.match(line, j)
        if m and (j == 0 or not (line[j-1].isalnum() or line[j-1] == "_")):
            yield m.start(), m.end(), m.group(0)
            j = m.end()
            continue
        j += 1


def header_text(body):
    hdr = []
    for bl in body:
        hdr.append(bl)
        if re.search(r"\)\s*(->\s*[\w\[\], ]+)?\s*:\s*(#.*)?$", bl):
            break
    return hdr


def locals_of(body):
    loc = set()
    m = re.search(r"\((.*)\)", " ".join(header_text(body)))
    if m:
        for p in re.finditer(r"(?:^|,)\s*(\w+)\s*(?::|=|,|$)", m.group(1)):
            loc.add(p.group(1))
    for bl in body[1:]:
        code = bl.split("#")[0]
        for mm in re.finditer(r"\b(?:var|const)\s+(\w+)", code):
            loc.add(mm.group(1))
        for mm in re.finditer(r"\bfor\s+(\w+)", code):
            loc.add(mm.group(1))
        for mm in re.finditer(r"\bfunc\s*\w*\s*\(([^)]*)\)", code):
            for p in mm.group(1).split(","):
                p = p.strip().split(":")[0].split("=")[0].strip()
                if p:
                    loc.add(p)
    return loc


report = []
delegates = set()
residue = {}      # bare identifiers left in moved bodies (globals, types, ...): for a look by hand
helper_consts = {k: set() for k in HELPERS}  # the node's preloads a helper uses, declared there too


def is_preload_const(name):
    it = node_consts.get(name)
    return it and it["kind"] == "const" and "preload(" in lines[it["head"]]


def rewrite(body, here, own_name):
    loc = locals_of(body)
    clash = loc & (node_vars | node_signals | set(node_consts) | set(funcs) | set(inherited) | helper_vars)
    if clash:
        report.append("%s (%s): locals shadow members %s" % (own_name, here, sorted(clash)))
    out = []
    for k, line in enumerate(body):
        edits = []
        for (s, e, w) in tokens(line):
            if k == 0 and w == own_name:
                continue
            if w in loc:
                continue
            pre = line[:s].rstrip()
            if pre.endswith(".") and not pre.endswith(".."):
                continue
            if s > 0 and line[s-1] in "&^$%":
                continue
            is_call = line[e:].lstrip().startswith("(")
            rep = None
            if w == "self":
                if here:
                    rep = NODE
            elif w == "super":
                report.append("%s: super" % own_name)
            elif w in funcs:
                h2 = where[w]
                st = funcs[w]["static"]
                if h2 is None:
                    if here:
                        rep = (NODE_CLS + "." + w) if st else (NODE + "." + w)
                elif not is_call:
                    delegates.add(w)  # a Callable: bound to the node, as before
                    rep = (NODE + "." + w) if here else None
                elif h2 != here:
                    rep = (NODE + "." if here else "") + HELPERS[h2][1] + "." + w
            elif here and (w in node_vars or w in node_signals):
                rep = NODE + "." + w
            elif here and w in node_consts:
                if is_preload_const(w):
                    helper_consts[here].add(w)
                else:
                    rep = NODE_CLS + "." + w
            elif here and w in inherited:
                cls, kind, st = inherited[w]
                if kind in ("const", "enum", "class") or st:
                    rep = cls + "." + w
                elif kind in ("var", "func", "signal"):
                    rep = NODE + "." + w
            elif here and w in NODE_BUILTINS:
                rep = NODE + "." + w
            elif here:
                residue.setdefault(w, set()).add(own_name)
            if rep:
                edits.append((s, e, rep))
        for (s, e, rep) in reversed(edits):
            line = line[:s] + rep + line[e:]
        out.append(line)
    return out


# delegates: moved functions named anywhere else in the game (a call on the builder, a Callable, a string)
def outside_refs():
    files = subprocess.run(["git", "ls-files", "src", "tests", "tools", "experiments", "config", "scenes"],
                           cwd=ROOT, capture_output=True, text=True).stdout.split()
    files = [f for f in files if f.endswith((".gd", ".json", ".tscn", ".tres", ".py", ".txt"))
             and "/refactor/" not in f]  # the builder itself too: a .name or a string there
    text = "\n".join(open(os.path.join(ROOT, f), errors="replace").read() for f in files)
    return {n for n in funcs if where[n] and re.search(r"(\.|[\"'&])" + re.escape(n) + r"\b", text)}


delegates |= outside_refs()

node_out = []
helper_out = {k: [] for k in HELPERS}
for it in items:
    chunk = lines[it["start"]:it["end"]]
    hoff = it["head"] - it["start"]
    lead, body = chunk[:hoff], chunk[hoff:]
    if it["kind"] == "func" and where[it["name"]]:
        h = where[it["name"]]
        helper_out[h] += lead + rewrite(body, h, it["name"])
    elif it["kind"] == "func":
        node_out += lead + rewrite(body, None, it["name"])
    else:
        node_out += chunk

# the helpers made with the builder, their vars next to its own
k = next(i for i, l in enumerate(node_out) if l.startswith("var spec_path"))
node_out[k:k] = ["## Its helpers (#1379): the code, by what it builds; the state stays here, where the game calls."] + \
    ["var %s := %s.new(self)" % (h[1], h[0]) for h in HELPERS.values()]

for key, (cls, var, fname, _) in HELPERS.items():
    names = [it["name"] for it in items if it["kind"] == "func" and where.get(it["name"]) == key and it["name"] in delegates]
    if not names:
        continue
    node_out += ["", "", "# --- %s (%s): its calls, as they were %s" % (cls, fname, "-" * max(3, 60 - len(cls) - len(fname)))]
    for name in names:
        hdr = header_text(lines[funcs[name]["head"]:funcs[name]["end"]])
        m = re.search(r"\((.*)\)\s*(->\s*([\w\[\], ]+))?\s*:", " ".join(h.strip() for h in hdr))
        params = [p.group(1) for p in re.finditer(r"(?:^|,)\s*(\w+)\s*(?::|=|,|$)", m.group(1))]
        ret = (m.group(3) or "").strip()
        call = "%s.%s(%s)" % (var, name, ", ".join(params))
        node_out.append("")
        node_out += hdr
        node_out.append("\t" + (call if ret == "void" else "return " + call))

DOCS = {
    "openings": "## The builder's openings (#1379, split from spec_building.gd, moves only): a wall's openings, doors'\n"
                "## leaves (one or a pair, inward or out), the corner entrance (saloon B, #848), and the line shack's\n"
                "## doors: the barred door's brackets and the latched doors shut and opened (#1250).",
    "stairs": "## The builder's stairs (#1379, split from spec_building.gd, moves only): stairs and their landings,\n"
              "## balconies and gallery rails, a side door's plank ramp, ladders on a wall. (The ramps going with\n"
              "## their stair, `_physics_process`, stay on the builder.)",
    "furnishing": "## The builder's furnishing (#1379, split from spec_building.gd, moves only): things hung on a wall and\n"
                  "## the repair jobs (#1126), the chandelier, furniture as members, lamps, the kit and its lamps, the\n"
                  "## dressing, and the stage with its curtain (saloon B).",
    "use": "## The builder's use points (#1379, split from spec_building.gd, moves only): the spec's use points as\n"
           "## markers (seats, beds, work) and the ways people walk through the building (`traffic_ways`).",
}
for key, (cls, var, fname, _) in HELPERS.items():
    body = helper_out[key]
    while body and body[0].strip() == "":
        body.pop(0)
    while body and body[-1].strip() == "":
        body.pop()
    consts = ["const %s" % lines[node_consts[c]["head"]].split("const ", 1)[1] for c in sorted(helper_consts[key])]
    head = ["class_name %s" % cls, "extends RefCounted", DOCS[key], "",
            "const %s := preload(\"res://src/structures/spec_building.gd\")" % NODE_CLS] + consts + [
            "", "## The building it works for: the builder, which holds the state.",
            "var %s: %s" % (NODE, NODE_CLS), "", "", "func _init(building: %s) -> void:" % NODE_CLS, "\t%s = building" % NODE, "", ""]
    open(os.path.join(ROOT, "src/structures", fname), "w").write("\n".join(head + body) + "\n")
while node_out and node_out[-1].strip() == "":
    node_out.pop()
open(SRC, "w").write("\n".join(node_out) + "\n")
print("delegates:", len(delegates), sorted(delegates))
print("\n".join(report))
for key in HELPERS:
    print(key, sum(1 for n in funcs if where[n] == key), "consts", sorted(helper_consts[key]))
print("residue:", " ".join(sorted(residue)))
