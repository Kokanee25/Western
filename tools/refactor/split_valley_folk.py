# One-off (#1365): how valley_folk.gd was split, kept as the pattern for the next split (spec_building.gd).
# Run from the repo root on the unsplit file: python3 tools/refactor/split_valley_folk.py . ; then post-step
# (helpers made in _init, their vars and docs: see split_valley_folk_post.py) and godot --headless --import.
"""Split src/people/valley_folk.gd into the node + helpers (#1365). Moves only: function bodies
move verbatim, with bare references to the node's members prefixed so they reach it."""
import re, sys, os, subprocess

ROOT = sys.argv[1]
SRC = os.path.join(ROOT, "src/people/valley_folk.gd")
lines = open(SRC).read().split("\n")
if lines and lines[-1] == "":
    lines.pop()

# --- chunks: leading comments/blanks + a top-level item + its body ---------------------------------
items = []  # dict(kind, name, start(0-based first line incl. leading), head, end(excl), static)
i = 0
pending = 0
n = len(lines)
def toplevel(l):
    return l and not l[0].isspace() and not l.startswith("#")
cur = None
lead_start = 0
idx = 0
while idx < n:
    l = lines[idx]
    if toplevel(l):
        # find where leading comments of this item start
        s = idx
        while s > 0 and (lines[s-1].startswith("#") or lines[s-1].strip() == "") and s - 1 >= (items[-1]["head"] + 1 if items else 0):
            s -= 1
        # body lines belong to previous item: shrink previous end
        if items:
            items[-1]["end"] = s
        m = re.match(r"(static\s+)?func\s+(\w+)", l)
        if m:
            kind, name, static = "func", m.group(2), bool(m.group(1))
        else:
            m = re.match(r"(var|const|signal|class_name|extends|static var)\s+(\w+)", l)
            kind, name, static = (m.group(1), m.group(2), False) if m else ("other", "", False)
        items.append(dict(kind=kind, name=name, start=s, head=idx, end=n, static=static))
    idx += 1
# first item keeps file header from 0
items[0]["start"] = 0
# blank-line-only leading parts: keep them where they are (fine either way)

funcs = {it["name"]: it for it in items if it["kind"] == "func"}
node_vars = {it["name"] for it in items if it["kind"] == "var"}
node_signals = {it["name"] for it in items if it["kind"] == "signal"}
node_consts = {it["name"] for it in items if it["kind"] in ("const", "static var")}

# --- assignment ------------------------------------------------------------------------------------
HELPERS = {  # key: (class_name, node var, file)
    "roster": ("FolkRoster", "roster", "folk_roster.gd"),
    "daybook": ("FolkDayBook", "daybook", "folk_day_book.gd"),
    "indoors": ("FolkIndoors", "indoors", "folk_indoors.gd"),
    "save": ("FolkSave", "saver", "folk_save.gd"),
}
STAY = {"_on_table_deed", "_init", "_ready", "_notification", "_physics_process", "_process"}
def line_of(name):
    return funcs[name]["head"] + 1
def assign(name):
    if name in STAY:
        return None
    ln = line_of(name)
    if name in ("report",):
        return "roster"
    if name in ("seen", "seen_man_at", "_log_view", "buildings", "_ready_once"):
        return "daybook"
    if name in ("_carry_step", "start_carry"):
        return "daybook"
    if name in ("save_dict", "load_dict", "load_laid"):
        return "save"
    if ln < 949:
        return "roster"
    if ln < 1562:
        return "daybook"
    if ln < 1762:
        return "roster"
    if ln < 2390:
        return "daybook"
    return "indoors"
where = {name: assign(name) for name in funcs}

NODE_BUILTINS = {"add_child", "remove_child", "get_tree", "get_parent", "get_viewport", "get_world_3d",
                 "is_inside_tree", "add_to_group", "global_position", "global_transform", "find_child"}

# --- identifiers in a line -------------------------------------------------------------------------
ident = re.compile(r"[A-Za-z_]\w*")
def tokens(line):
    """Yield (start, end, word) of identifiers outside strings and comments."""
    j = 0
    L = len(line)
    while j < L:
        c = line[j]
        if c == "#":
            return
        if c in "\"'":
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

def locals_of(body_lines):
    loc = set()
    head = body_lines[0]
    # params of the header (may span lines up to the ':' that ends it)
    hdr = ""
    for bl in body_lines:
        hdr += bl
        if re.search(r"\)\s*(->\s*[\w\[\], ]+)?\s*:\s*(#.*)?$", bl):
            break
    m = re.search(r"\((.*)\)", hdr)
    if m:
        for p in re.finditer(r"(?:^|,)\s*(\w+)\s*(?::|=|,|$)", m.group(1)):
            loc.add(p.group(1))
    for bl in body_lines[1:]:
        code = bl.split("#")[0]
        for mm in re.finditer(r"\b(?:var|const)\s+(\w+)", code):
            loc.add(mm.group(1))
        for mm in re.finditer(r"\bfor\s+(\w+)", code):
            loc.add(mm.group(1))
        for mm in re.finditer(r"\bfunc\s*\(([^)]*)\)", code):
            for p in mm.group(1).split(","):
                p = p.strip().split(":")[0].split("=")[0].strip()
                if p:
                    loc.add(p)
    return loc

delegates = set()

def rewrite(body, here, static_fn, own_name):
    """here: helper key or None (node)."""
    loc = locals_of(body)
    clash = loc & (node_vars | node_signals | node_consts | set(funcs))
    if clash:
        report.append("%s (%s): locals shadow members %s" % (own_name, here, sorted(clash)))
    out = []
    for k, line in enumerate(body):
        edits = []
        toks = list(tokens(line))
        for (s, e, w) in toks:
            if k == 0 and w == own_name:
                continue
            if w in loc:
                continue
            # preceded by '.' (allow spaces)?
            pre = line[:s].rstrip()
            if pre.endswith(".") and not pre.endswith(".."):
                continue
            nxt = line[e:].lstrip()
            is_call = nxt.startswith("(")
            rep = None
            if w == "self" and here:
                rep = "vf"
            elif w in funcs:
                h2 = where[w]
                st = funcs[w]["static"]
                if h2 is None:
                    if here:
                        rep = ("ValleyFolk." + w) if st else ("vf." + w)
                elif is_call:
                    if st:
                        rep = None if h2 == here else HELPERS[h2][0] + "." + w
                    elif h2 == here:
                        rep = None
                    else:
                        rep = ("vf." if here else "") + HELPERS[h2][1] + "." + w
                else:
                    # a Callable: bound to the node, as before
                    delegates.add(w)
                    rep = ("vf." + w) if here else None
            elif here and (w in node_vars or w in node_signals or w in NODE_BUILTINS):
                if static_fn:
                    report.append("%s: static uses member %s" % (own_name, w))
                rep = "vf." + w
            elif here and w in node_consts:
                rep = "ValleyFolk." + w
            if rep:
                edits.append((s, e, rep))
        for (s, e, rep) in reversed(edits):
            line = line[:s] + rep + line[e:]
        out.append(line)
    return out

report = []

# delegates: moved funcs referenced outside this file (by .name or "name")
def outside_refs():
    files = subprocess.run(["grep", "-rlE", "--include=*.gd", r"ValleyFolk|folk", "src", "tests", "tools"],
                           cwd=ROOT, capture_output=True, text=True).stdout.split()
    files = [f for f in files if not f.endswith("src/people/valley_folk.gd") and "/folk_" not in f]
    text = "\n".join(open(os.path.join(ROOT, f)).read() for f in files)
    found = set()
    for name in funcs:
        if where[name] is None:
            continue
        if re.search(r"(\.|[\"'])" + re.escape(name) + r"\b", text):
            found.add(name)
    return found
delegates |= outside_refs()

# --- build outputs ---------------------------------------------------------------------------------
node_out = []
helper_out = {k: [] for k in HELPERS}
for it in items:
    chunk = lines[it["start"]:it["end"]]
    hoff = it["head"] - it["start"]
    lead, body = chunk[:hoff], chunk[hoff:]
    # trailing blanks of body stay with the chunk
    if it["kind"] == "func" and where[it["name"]]:
        h = where[it["name"]]
        helper_out[h] += lead + rewrite(body, h, it["static"], it["name"])
    elif it["kind"] == "func":
        node_out += lead + rewrite(body, None, it["static"], it["name"])
    else:
        node_out += chunk

def header_text(body):
    hdr = []
    for bl in body:
        hdr.append(bl)
        if re.search(r"\)\s*(->\s*[\w\[\], ]+)?\s*:\s*(#.*)?$", bl):
            break
    return hdr

# delegates on the node, grouped by helper, in the file's order
for key, (cls, var, fname) in HELPERS.items():
    names = [it["name"] for it in items if it["kind"] == "func" and where.get(it["name"]) == key and it["name"] in delegates]
    if not names:
        continue
    node_out += ["", "", "# --- %s (%s): its calls, as they were ----------------------------------------------" % (cls, fname)]
    for name in names:
        it = funcs[name]
        body = lines[it["head"]:it["end"]]
        hdr = header_text(body)
        joined = " ".join(h.strip() for h in hdr)
        m = re.search(r"\((.*)\)\s*(->\s*([\w\[\], ]+))?\s*:", joined)
        params = []
        for p in re.finditer(r"(?:^|,)\s*(\w+)\s*(?::|=|,|$)", m.group(1)):
            params.append(p.group(1))
        ret = (m.group(3) or "").strip()
        target = cls if it["static"] else var
        call = "%s.%s(%s)" % (target, name, ", ".join(params))
        node_out.append("")
        node_out += hdr
        node_out.append("\t" + (call if ret == "void" else "return " + call))

for key, (cls, var, fname) in HELPERS.items():
    body = helper_out[key]
    while body and body[0].strip() == "":
        body.pop(0)
    while body and body[-1].strip() == "":
        body.pop()
    head = ["class_name %s" % cls, "extends RefCounted", "@@DOC@@", "", "## The town's people it works for: the node others call, which holds the state.",
            "var vf: ValleyFolk", "", "", "func _init(folk: ValleyFolk) -> void:", "\tvf = folk", "", ""]
    open(os.path.join(ROOT, "src/people", fname), "w").write("\n".join(head + body) + "\n")
while node_out and node_out[-1].strip() == "":
    node_out.pop()
open(SRC, "w").write("\n".join(node_out) + "\n")
print("delegates:", len(delegates))
print("\n".join(report))
for key in HELPERS:
    print(key, sum(1 for nme in funcs if where[nme] == key))
