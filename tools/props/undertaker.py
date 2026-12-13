"""The undertaker's own props, batch U1 (#1181; the building and its stand-in U0 props are #1174's;
experiments/building_lab/undertaker/README.md "Period notes"): coffins, the bier and its drape, his
bench, the cellar's embalming table and cooling board, the pump, carboys, the ice bin and corpse cooler,
the safety coffin, the posing stand, the hair wreath, the box hearse and the horse's harness. Written from
the numbers here, so a change is one number and a re-run:

    python3 tools/props/undertaker.py [--only=coffin_hex,bier]   # writes assets/props/kit/<id>.json

No Blender this batch (no `bpy` in the session that made it): everything is kit members (sweeps, lathes,
cuts and boxes), woods from the material library (`lib:` looks), iron, brass, tin and cloth the kit's bare
`prop:` looks, glass the kit's `glass:` tints. Few members each (the valley is near Jolt's limit, #865:
prop bodies are counted in the PR). A prop faces +Z (its front), x along its length, origin on the floor at
its middle. Where each goes: `experiments/building_lab/undertaker/make_spec.py` (batch U1); what each is
against, and what stands in for what was not found: `experiments/prop_lab/undertaker/README.md`.
"""
import json
import math
import os
import random
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from doctor import KIT, OAK, OAK_TOP, PINE, PINE_TOP, ROOT, member, mesh, r  # noqa: E402
import wagons  # noqa: E402

# Oak, not the library's walnut: FN3 is parked ("use oak until it passes") and drew the coffins near black (#1190 r1).
WALNUT = "lib:furniture_oak/old"
WALNUT_TOP = WALNUT + "/top"
RAW = "wood:framing"          # unplaned pine: the shop's stock and the cellar's boards
IRON = "prop:iron"
BRASS = "prop:brass"
TIN = "prop:tin"              # zinc and tin: a dull grey sheet
CLOTH = "prop:canvas"
BLACK_CLOTH = "prop:hide_dark"
EBONY = "prop:ebony"          # the hearse's black paint
GLASS = "glass:clear"


def baked(model, part):
    """A member's draw from the batch U2 models (#1474, tools/blender/props/undertaker.py): its look and draw."""
    return {"look": "pbr:" + model, "draw": mesh(model, part)}


def drawn(m, model, part):
    """`m` drawn by `model`'s `part` (its members, physics and fire unchanged)."""
    m.update(baked(model, part))
    return m


def box(at, size, rot=None):
    b = {"size": r(size), "at": r(at)}
    if rot:
        b["rot"] = r(rot)
    return b


def stick(a, b, thick):
    return {"from": r(a), "to": r(b), "thick": r(thick)}


def dress(look, boxes):
    return {"look": look, "draw": {"shape": "boxes", "boxes": boxes}}


def lathe(look, profile, at=(0, 0, 0), seg=12, rot=None):
    d = {"shape": "lathe", "profile": [r(p) for p in profile], "segments": seg, "at": r(at)}
    if rot:
        d["rot"] = r(rot)
    return {"look": look, "draw": d}


def cut_xz(outline):
    return {"shape": "cut", "plane": "xz", "outline": [r(p) for p in outline]}


def prop(id_, doc, members, kind="members", wood="oak", **kw):
    doc = re.sub(r"\d+ physics bod", "%d physics bod" % len(members), doc)  # the count is the members', whatever the prose said
    d = {"_doc": doc, "id": id_, "kind": kind, "fixture": True, "in_game": True, "wood": wood,
         "splits_below": 0.4, "blow_wood_share": 0.5, "members": members}
    d.update(kw)
    return d


# --- Coffins ----------------------------------------------------------------------------------------
# The six-sided "toe-pincher" (shoulders widest, narrowing to the feet) was the Western undertaker's
# plain coffin of the 1880s, the rectangular "casket" coming in; a child's was often white. All built the
# same way: a bottom, walls standing on its edge (one a side of the outline), and a lid or a lining. Head at
# -x. Refs: Habenstein and Lamers (1955), the Smithsonian's and the Bowers' toe-pinchers; the Renouard manual.
HEX = [(-0.975, -0.18), (-0.45, -0.29), (0.975, -0.09), (0.975, 0.09), (-0.45, 0.29), (-0.975, 0.18)]
HEX_H = 0.40
RECT = [(-1.0, -0.28), (1.0, -0.28), (1.0, 0.28), (-1.0, 0.28)]
RECT_H = 0.44
CHILD = [(-0.52, -0.16), (0.52, -0.16), (0.52, 0.16), (-0.52, 0.16)]
CHILD_H = 0.26
CHILD_HEX = [(round(x * 0.56, 4), round(z * 0.6, 4)) for x, z in HEX]   # (#1552) a child's toe-pincher: 1.09 m, 0.35 at the shoulders
CHILD_HEX_H = 0.26
WALL = 0.022


def _ring(outline):
    n = len(outline)
    return [(outline[i], outline[(i + 1) % n]) for i in range(n)]


def _coffin_members(outline, h, look, top_look, lid, handles, handle_n, tag, model):
    xs = [p[0] for p in outline]
    zs = [p[1] for p in outline]
    L, W = max(xs) - min(xs), max(zs) - min(zs)
    ms = [drawn(member("base", "post", [L, WALL, W], [0, WALL * 0.5, 0]), model, "Base")]
    for i, (a, b) in enumerate(_ring(outline)):
        dx, dz = b[0] - a[0], b[1] - a[1]
        ln = math.hypot(dx, dz)
        yaw = -math.degrees(math.atan2(dz, dx))
        ms.append(member("wall%d" % i, "furniture_frame", [ln + WALL, h, WALL],
                         [(a[0] + b[0]) * 0.5, WALL + h * 0.5, (a[1] + b[1]) * 0.5], rot=[0, yaw, 0]))
        drawn(ms[-1], model, "Wall%d" % i)
    if lid:
        top = drawn(member("lid", "furniture_top", [L + 0.04, 0.026, W + 0.04], [0, WALL + h + 0.013, 0]), model, "Lid")
        if handles:
            top["dress"] = [baked(model, "Plate")]  # the name plate on the lid's crown (the plain stock coffin has none)
        ms.append(top)
        if handles:
            ms[1]["dress"] = [baked(model, "Handles")]  # the bar handles on the long sides (silver plate)
        if model == "coffin_rect":   # (#1709) the cloth casket's tacks on a wall (#1721: the braids and the lid's row gone)
            ms[1]["dress"] += [baked(model, "Tacks")]
    else:
        # A padded bed raised in the box and the lining's ruffle round the rim (#1190 r1: the open coffin read as a black void).
        bed = 0.16
        lining = drawn(member("lining", "trim", [L - 0.1, bed, W - 0.1], [0, WALL + bed * 0.5, 0], wood="canvas"), model, "Lining")
        ms.append(lining)  # the tufted bed, the shirred sides and the ruffle over the rim (#1474: round 2 read an empty trough)
        ms.append(drawn(member("pillow", "trim", [0.34, 0.08, min(W - 0.12, 0.3)], [min(xs) + 0.28, WALL + bed + 0.04, 0], wood="straw"), model, "Pillow"))
    return ms, L, W


def _side_z(outline, x):
    """The outline's z at x on the +z side (the handles ride the wall's outer face)."""
    best = 0.0
    for a, b in _ring(outline):
        if (a[0] - x) * (b[0] - x) <= 0 and a[0] != b[0]:
            t = (x - a[0]) / (b[0] - a[0])
            best = max(best, a[1] + t * (b[1] - a[1]))
    return best


def coffin_hex():
    ms, L, W = _coffin_members(HEX, HEX_H, WALNUT, WALNUT_TOP, True, True, 3, "hex", "coffin_hex")
    return prop("coffin_hex", "A six-sided \"toe-pincher\" coffin, closed (#1181; refs: Habenstein and Lamers 1955, the Bowers Museum's and the Smithsonian's): the plain walnut-stained coffin of an 1880s Western undertaker, %.2f m long, %.2f at the shoulders (head at -x), %.2f deep, a bottom, six walls on its edge and a lid with a moulded plate and a brass name plate, brass bar handles on each side. Wood from the material library (walnut, old). 8 physics bodies. Written by tools/props/undertaker.py." % (L, W, HEX_H),
                ms, wood="walnut", splits_below=0.5)


def coffin_hex_open():
    ms, L, W = _coffin_members(HEX, HEX_H, WALNUT, WALNUT_TOP, False, False, 0, "hex_open", "coffin_hex_open")
    return prop("coffin_hex_open", "A toe-pincher coffin open for viewing (#1181): as `coffin_hex` in planed pine (#1487: the target's pale box; stained it read near-black) with no lid (it stands beside on trestles: `coffin_lid`), a pleated white cotton lining and a pillow; for the parlour's bier. Nobody in it. 8 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="walnut", splits_below=0.5)


def coffin_lid():
    h = 0.026
    top = drawn(member("lid", "post", [1.99, h, 0.62], [0, h * 0.5, 0]), "coffin_lid", "Lid")
    top["dress"] = [baked("coffin_lid", "Plate")]
    return prop("coffin_lid", "The toe-pincher's lid (#1181), laid on its own on trestles beside the open coffin, face up: a six-sided board with its raised moulding and brass plate. 1 physics body. Written by tools/props/undertaker.py.",
                [top], wood="walnut")


def coffin_rect():
    ms, L, W = _coffin_members(RECT, RECT_H, WALNUT, WALNUT_TOP, True, True, 3, "rect", "coffin_rect")
    return prop("coffin_rect", "A rectangular casket, closed (#1181; the new fashion of the 1880s, Habenstein and Lamers): covered in black broadcloth (#1709: its nap's sheen, silver-headed tacks in rows and a silvered braid, the plate raised on its bed), %.2f m by %.2f, %.2f deep, a lid with a raised moulded panel, three silvered bar handles a side. 6 physics bodies. Written by tools/props/undertaker.py." % (L, W, RECT_H),
                ms, wood="walnut", splits_below=0.5)


def coffin_pine():
    ms, L, W = _coffin_members(HEX, HEX_H, PINE, PINE_TOP, True, False, 0, "pine", "coffin_pine")
    return prop("coffin_pine", "A toe-pincher in planed pine, not yet stained (#1477; the stock an undertaker kept made up in his cellar, the target's pale coffins on their racks): as `coffin_hex`, %.2f m long, no handles or plate till it's sold and finished. 8 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                ms, wood="weathered_pine", splits_below=0.5)


def coffin_child():
    ms, L, W = _coffin_members(CHILD, CHILD_H, PINE, PINE_TOP, True, True, 2, "child", "coffin_child")
    return prop("coffin_child", "A child's coffin (#1181): white-painted pine, %.2f m long, a plain lid, two small brass handles a side; a child's was often white (the undertaker's own notes). 6 physics bodies. Written by tools/props/undertaker.py." % L,
                ms, wood="weathered_pine", splits_below=0.5)


# --- Trestles, the bier and its drape --------------------------------------------------------------
TRESTLE_H = 0.56


def _trestle(x, tag, prefix=""):
    # Planed pine A-frames baked (#1474: round 2 read the dark legs as metal): model `trestles`, a brace across each A.
    ms = [drawn(member("beam_" + tag, "furniture_top", [0.1, 0.07, 0.56], [x, TRESTLE_H - 0.035, 0]), "trestles", "%sBeam_%s" % (prefix, tag))]
    for s, n in ((-1, "a"), (1, "b")):
        ms.append(drawn(member("leg_%s%s" % (tag, n), "post", [0.07, TRESTLE_H, 0.05], [x, TRESTLE_H * 0.5 - 0.02, s * 0.2],
                               rot=[-s * 14.0, 0, 0]), "trestles", "%sLeg_%s%s" % (prefix, tag, n)))
    return ms


def trestles():
    ms = _trestle(-0.7, "w") + _trestle(0.7, "e")
    return prop("trestles", "Two sawhorse trestles (#1181) 1.4 m apart, %.2f m to the top: what a coffin stands on in the showroom and the parlour, what the lid lies on; an A of two splayed legs under a beam, painted pine. 6 physics bodies. Written by tools/props/undertaker.py." % TRESTLE_H,
                ms, wood="weathered_pine")


def trestles_short():
    ms = _trestle(-0.35, "w", "S") + _trestle(0.35, "e", "S")
    return prop("trestles_short", "Two sawhorse trestles 0.7 m apart (#1181), for a child's coffin (1.05 m: it would fall between `trestles`' 1.4). 6 physics bodies. Written by tools/props/undertaker.py.", ms, wood="weathered_pine")


def bier():
    ms = _trestle(-0.7, "w") + _trestle(0.7, "e")
    for k, z in enumerate((-0.2, 0.2)):
        ms.append(member("board%d" % k, "furniture_top", [2.1, 0.03, 0.38], [0, TRESTLE_H + 0.015, z], look=PINE_TOP))
    y = TRESTLE_H + 0.03
    # The pall (#1474): black crepe over the boards, falling to the floor in folds all round (model `bier`).
    drape = drawn(member("drape", "trim", [2.3, 0.012, 0.86], [0, y + 0.006, 0], wood="canvas"), "bier", "Drape")
    drape["dress"] = [baked("bier", "Fringe")]   # (#1702) its silvered fringe along the edge
    ms.append(drape)
    return prop("bier", "The parlour's bier (#1181): two trestles carrying two boards, a black crepe pall over them falling to the floor in deep folds all round, deeper at the corners, a silvered fringe along its edge (#1702) (baked, tools/blender/props/undertaker.py) (the period's bier cloth was a black or purple wool or crepe). The coffin is `coffin_hex_open`, set on top (y %.2f). 9 physics bodies. Written by tools/props/undertaker.py." % (TRESTLE_H + 0.03),
                ms, wood="weathered_pine")


# --- The workroom ----------------------------------------------------------------------------------
BENCH_TOOLS = ("Board", "Plane", "Iron", "Square", "Mallet", "Offcuts", "Curls", "Planes", "Handles", "Tin", "Nails")   # bench_tools' parts on its top (the bake's)
BENCH_UNDER = ("Tote", "UnderOffcuts", "UnderHeap", "UnderCurls")   # (#1547) on its lower shelf (#1702: piled: boards, a heap of offcuts and ends)


def workbench():
    L, W, H = 2.4, 0.7, 0.86
    ms = []
    # (#1552, U12's critic: the legs and aprons in art's `wood:framing` read "bark": baked, pine handled dark (`pine_worn`).)
    for i, (sx, sz) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        ms.append(drawn(member("leg%d" % i, "post", [0.1, H - 0.07, 0.1], [sx * (L * 0.5 - 0.15), (H - 0.07) * 0.5, sz * (W * 0.5 - 0.1)]), "bench_tools", "Leg%d" % i))
    for s, n in ((-1, "b"), (1, "f")):
        ms.append(drawn(member("apron_%s" % n, "furniture_frame", [L - 0.4, 0.14, 0.04], [0, H - 0.07 - 0.1, s * (W * 0.5 - 0.1)]), "bench_tools", "Apron_" + n))
    for s, n in ((-1, "w"), (1, "e")):
        ms.append(drawn(member("end_%s" % n, "furniture_frame", [0.04, 0.14, W - 0.2], [s * (L * 0.5 - 0.15), H - 0.07 - 0.1, 0]), "bench_tools", "End_" + n))
    # (#1547, U11's critic: "a smooth flat-brown painted top": baked, three oak planks worked dirty, dented, glue-stained.)
    top = drawn(member("top", "furniture_top", [L, 0.07, W], [0, H - 0.035, 0], look=OAK_TOP), "bench_tools", "Top")
    top["dress"] = [
        dress(RAW, [box([0, 0.037, -W * 0.5 + 0.06], [L - 0.1, 0.02, 0.1])]),  # the tool well's back rail
        dress(IRON, [box([-L * 0.5 + 0.2, 0.05, W * 0.5 + 0.03], [0.04, 0.04, 0.2]), box([-L * 0.5 + 0.2, 0.0, W * 0.5 + 0.12], [0.03, 0.03, 0.22])]),  # the vise's screw and its guide
        dress(IRON, [box([x, 0.04, 0.04], [0.02, 0.012, 0.02]) for x in (-0.4, 0.5)]),  # bench dogs
    ] + [baked("bench_tools", p) for p in BENCH_TOOLS]
    # (#1511: U1's plane, saw and mallet were dress boxes at y 0.05 in the prop's space, i.e. on the floor under the bench
    # (a dress draw is in the prop's space, not its member's): "almost no tools on the bench". Baked on its top now.)
    ms.append(top)
    # The vise's jaw: the bench's own front jaw, a block at the left end a hand over the top.
    ms.append(member("vise_jaw", "trim", [0.06, 0.16, 0.22], [-L * 0.5 + 0.2, H + 0.02 - 0.0, W * 0.5 + 0.04], look=OAK, wood="oak"))
    shelf = drawn(member("shelf", "furniture_top", [L - 0.3, 0.025, W - 0.18], [0, 0.17, 0], look=RAW), "bench_tools", "Shelf")
    shelf["dress"] = [baked("bench_tools", p) for p in BENCH_UNDER]
    ms.append(shelf)
    return prop("workbench", "The cabinetmaker-undertaker's bench (#1181; refs: Roubo's and the Peterborough Museum's joiner's benches, the 1880s Sears catalogue's): 2.4 m long, 0.7 deep, 0.86 high, four stout pine legs, aprons and ends handled dark (baked, #1552), a lower shelf, a top of three oak planks 70 mm thick (baked, #1547: worked dark, dented, glue-stained; #1552: dished where it's planed, kerfed along its front, worn paler there) with its tool well along the back, a quick-screw vise (a jaw, screw and guide) at the left end, bench dogs, and on it (baked, #1511, #1547) a coffin's side board being planed, a wooden jack plane on it and its shavings heaped, a fore plane, a smoothing plane and a rabbet, a try square, a mallet, four chisels, a marking gauge, a pencil, a tin of coffin nails and offcuts; on the shelf under it (#1702: piled) a tool tote, coffin boards stacked along its back and out past its end, a jointer on a heap of offcuts, a fore plane on its side, short ends, curls and an oil can. 12 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="oak", splits_below=0.4)


TOOL_RACK = (2.0, 0.09, 0.025)   # (#1520) the peg rail: length, height, thickness; the tools hang on the wall boards round it


def tool_rack():
    # (#1520, U9's critic: U1's tools drawn as boxes on a dark board read "a dark poster with tool silhouettes": baked
    # (model `tool_rack`), a pine peg rail and the tools hung straight on the wall boards, no panel behind them.)
    L, H, T = TOOL_RACK
    rail = drawn(member("rail", "post", [L, H, T], [0, 0, T * 0.5], wood="weathered_pine"), "tool_rack", "Rail")
    rail["dress"] = [baked("tool_rack", p) for p in ("Pegs", "Shelf", "Templates", "Wood", "Steel", "Blades", "Teeth", "Gullets", "Strap", "Nuts")]   # (#1652: the saws' blades their own part; #1675 their teeth; #1702 the gullets' line)
    return prop("tool_rack", "His tools on the wall (#1181; #1520 baked, tools/blender/props/undertaker.py): a pine peg rail over the bench and, hung on its pegs straight on the wall boards, two coffin-lid templates, two panel saws, a brace, a drawknife, a claw hammer, a try square, a row of firmer chisels in a leather strap, and a jack and a smoothing plane on a shelf over its end (Disston's, Sargent's and Greenlee's lists of the 1880s). Hung on a nail at each end. 1 physics body. Written by tools/props/undertaker.py.",
                [rail], wood="weathered_pine", hangs={"nails": [[-0.8, 0.0, 0.004], [0.8, 0.0, 0.004]]}, drawn_bounds=True)


def glue_pot():
    pot = member("pot", "post", [0.2, 0.2, 0.2], [0, 0.1, 0], look=IRON, wood="iron")
    pot["draw"] = {"shape": "lathe", "profile": [[0.0, 0.0], [0.085, 0.0], [0.1, 0.1], [0.095, 0.18], [0.07, 0.2], [0.0, 0.2]], "segments": 12}
    pot["dress"] = [lathe(IRON, [[0.115, 0.19], [0.115, 0.2], [0.07, 0.2], [0.07, 0.19]]),
                    dress(IRON, [stick([0.1, 0.17, 0.0], [0.17, 0.12, 0.0], 0.012)]),
                    dress(RAW, [box([0.0, 0.22, 0.0], [0.014, 0.1, 0.014], [0, 0, 22])])]  # its bail and a brush
    return prop("glue_pot", "The glue pot (#1181; the cabinetmaker's hide glue: a cast iron pot in a water jacket, a bail, a brush in it) for the bench or the stove. 1 physics body. Written by tools/props/undertaker.py.",
                [pot], wood="iron")


def plank_stack():
    ms = []
    for k, x in enumerate((-0.7, 0.0, 0.7)):
        ms.append(member("sticker%d" % k, "post", [0.04, 0.04, 0.34], [x, 0.02, 0], look=RAW))
    for k, kind in enumerate(("furniture_frame", "furniture_top", "trim")):
        y = 0.04 + 0.03 * (2 * k + 1)
        m = member("layer%d" % k, kind, [2.0, 0.06, 0.34], [0, y, 0], look=RAW)
        m["draw"] = {"shape": "boxes", "boxes": [box([0, -0.015, 0], [2.0, 0.026, 0.34]), box([0, 0.015, 0], [1.9 - 0.1 * k, 0.026, 0.3])]}
        ms.append(m)
    return prop("plank_stack", "A stack of seasoning boards (#1181): raw pine planks 2 m by 34 cm in three layers of two on stickers, his coffin stock. 6 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


# --- The cellar: embalming --------------------------------------------------------------------------
# (#1709, U17's critic: "too long and wide for the room": 6 ft by 22 in, the trade's table for one laid out, not 1.9 by 0.62)
# (#1721, U18's critic: "a billiard table filling the cellar": 1.75 by 0.52, a body's width with its rim)
EMBALM_TABLE = (1.75, 0.52, 0.84)   # length, width, the top's height (the tray's bake reads it)


def embalming_table():
    L, W, H = EMBALM_TABLE
    ms = []
    for i, (sx, sz) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        ms.append(member("leg%d" % i, "post", [0.07, H - 0.05, 0.07], [sx * (L * 0.5 - 0.08), (H - 0.05) * 0.5, sz * (W * 0.5 - 0.06)], look=RAW))
    for s, n in ((-1, "b"), (1, "f")):
        ms.append(member("apron_%s" % n, "furniture_frame", [L - 0.2, 0.11, 0.025], [0, H - 0.05 - 0.07, s * (W * 0.5 - 0.06)], look=RAW))
    for s_, n in ((-1, "b"), (1, "f")):
        ms.append(member("stretcher_" + n, "furniture_frame", [L - 0.16, 0.05, 0.04], [0, 0.22, s_ * (W * 0.5 - 0.06)], look=RAW))
    # (#1721, U18's critic: "the frame painted dark green-black, not wood": raw pine, as the cellar's racks and boards)
    top = member("top", "furniture_top", [L, 0.05, W], [0, H - 0.025, 0], look=RAW)
    # The zinc tray baked (#1474; model `embalming_table`): its floor sloped a degree to the drain at the foot (+x),
    # a rim raised 4.5 cm with a rolled edge, the iron drain's rose and pipe. Its floor's top: 0.864 - x tan 1deg.
    # (#1503: U5's critic read the tray's dark streaks and the blood's spots as "matte felt with ink blots": the streaks gone,
    # the zinc's sheen does the work; the building's history still lays its stains on it.)
    top["dress"] = [baked("embalming_table", "Tray"), baked("embalming_table", "Drain")]
    ms.append(top)
    return prop("embalming_table", "The embalming table (#1181; the period note: 1880s tables were wood, porcelain is 1890s on): 1.75 m by 0.52 (#1709, #1721), 0.84 high, raw pine legs, aprons and top, a tray of sheet zinc on its top, sloped a degree to an iron drain at the foot (+x), its rim raised and rolled (the zinc dull, streaked dark: it has been used; baked, tools/blender/props/undertaker.py), a drain pipe down to where a pail stands (`zinc_pail`). Head at -x. 10 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine", splits_below=0.4)


def zinc_pail():
    # (#1506: the kit's lathe in `prop:tin` read "a dark bucket" in the cellar: baked in bright galvanised sheet, its
    # spangle, rolled rim, wire bail and ears, the stain inside kept.)
    p = drawn(member("pail", "post", [0.28, 0.26, 0.28], [0, 0.13, 0], wood="iron"), "zinc_pail", "Pail")
    p["dress"] = [baked("zinc_pail", part) for part in ("Bail", "Stain", "Dregs")]
    return prop("zinc_pail", "A galvanised pail (#1181; #1506 baked bright) under the embalming table's drain: sheet zinc with its spangle, a rolled rim, a wire bail on ears, stained brown inside with a tide-line and a pinkish dregs at the bottom (Sean's add-on). 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [p], wood="iron")


def _board_legs(L, H, W, tag, look=RAW):
    ms = []
    for k, x in enumerate((-L * 0.5 + 0.25, L * 0.5 - 0.25)):
        for s, n in ((-1, "a"), (1, "b")):
            ms.append(member("leg_%s%d%s" % (tag, k, n), "post", [0.06, H, 0.05], [x, H * 0.5 - 0.02, s * (W * 0.5 - 0.03)], look=look, rot=[-s * 9.0, 0, 0]))
        ms.append(member("cross_%s%d" % (tag, k), "furniture_frame", [0.05, 0.04, W + 0.04], [x, H - 0.05, 0], look=look))
    return ms


def cooling_board(sheet=False, tag="cooling_board"):
    L, W, H = 1.9, 0.42, 0.7
    ms = _board_legs(L, H, W, "c")
    boards = member("slats", "furniture_top", [L, 0.03, W], [0, H, 0], look=PINE_TOP)
    boards["draw"] = {"shape": "boxes", "boxes": [box([-L * 0.5 + 0.075 + k * (L - 0.15) / 12.0, 0, 0], [0.11, 0.03, W]) for k in range(13)]}
    ms.append(boards)
    ms.append(member("head_block", "trim", [0.2, 0.07, 0.3], [-L * 0.5 + 0.2, H + 0.05, 0], look=PINE, wood="weathered_pine"))
    if sheet:
        y = H + 0.015
        s = member("sheet", "trim", [1.8, 0.2, 0.5], [0.05, y + 0.1, 0], wood="canvas", look=CLOTH)
        # A sheet over a long form: the hump of head, chest, hips, knees and feet (a form, not a figure: the sheet's lumps).
        s["draw"] = {"shape": "boxes", "boxes": [box([-0.78, 0.09, 0], [0.26, 0.15, 0.24]), box([-0.45, 0.1, 0], [0.42, 0.16, 0.46]),
                                                  box([0.02, 0.08, 0], [0.5, 0.11, 0.34]), box([0.5, 0.09, 0], [0.5, 0.13, 0.28]),
                                                  box([0.92, 0.08, 0], [0.24, 0.1, 0.22]), box([0, 0.005, 0], [1.9, 0.01, 0.56])]}
        s["dress"] = [dress("prop:hide_dark", [box([-0.45, 0.185, 0.0], [0.16, 0.004, 0.14]), box([0.05, 0.145, 0.06], [0.2, 0.004, 0.12]),
                                                box([0.5, 0.165, -0.03], [0.12, 0.004, 0.16]), box([-0.1, 0.17, -0.12], [0.07, 0.004, 0.1])]),
                      dress("prop:hide_pale", [box([-0.42, 0.188, 0.02], [0.3, 0.003, 0.26]), box([0.52, 0.168, 0.0], [0.26, 0.003, 0.24])])]  # stained through in patches, pinkish at the edges
        ms.append(s)
    doc = "The cooling board (#1181; the period's: a board of slats on folding legs a body lay on to be cooled and washed before the coffin; refs Renouard 1878): %.1f m by %.2f, %.2f high, thirteen slats of pine on four splayed legs, a head block. " % (L, W, H)
    if sheet:
        doc += "A body under a sheet, the sheet stained through in patches: only the sheet, a form of lumps over the slats (nothing under it). "
    return prop(tag, doc + "%d physics bodies. Written by tools/props/undertaker.py." % len(ms), ms, wood="weathered_pine")


def sheeted_board():
    return cooling_board(True, "sheeted_board")


# The embalmer's table (#1503: U5's critic read the 0.56 stand and its short barrel "a stub"; the target's is a tall brass
# pitcher pump with a red hose coiled in loops beside a tray of instruments). Shared with the bake: the table's top,
# where the pump, the jar and the hose's coil stand on it (x, z in the prop's space). The instrument tray and two of
# the doctor's bottles are placed on it as their own props (`on`: make_spec.py's U6).
PUMP_TABLE = (0.9, 0.5, 0.65)        # length (x), depth (z), its top's height
PUMP_AT = (-0.3, 0.0)                # the pump's foot
PUMP_SCALE = 0.72                    # (#1709, U17's critic: "far too large for its table, a coffee urn") the bake's shrink
PUMP_R, PUMP_H = 0.054, 0.32         # its brass body's radius and height over the table (the cap's top), shrunk
PUMP_JAR = (-0.06, -0.13)            # the gallon jar
PUMP_COIL = (0.06, 0.12, 0.11)       # the hose's coil: middle (x, z) and its outer loop's radius


def embalming_pump():
    L, W, T = PUMP_TABLE
    ms = []
    for sx, sz in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        ms.append(member("leg%d" % len(ms), "post", [0.05, T - 0.03, 0.05], [sx * (L * 0.5 - 0.04), (T - 0.03) * 0.5, sz * (W * 0.5 - 0.04)], look=RAW))
    ms.append(member("top", "furniture_top", [L, 0.03, W], [0, T - 0.015, 0], look=PINE_TOP))
    # Baked (model `embalming_pump`): the brass body of a pitcher pump on its flange, its spout and the iron handle on a
    # fulcrum over the cap, the red hose coiled flat beside it, one end up into the jar, one off the table's front edge.
    px, pz = PUMP_AT
    pump = drawn(member("pump", "trim", [0.13, PUMP_H, 0.13], [px, T + PUMP_H * 0.5, pz], wood="iron"), "embalming_pump", "Barrel")
    pump["dress"] = [baked("embalming_pump", p) for p in ("Caps", "Lever", "Grip")]
    ms.append(pump)
    ms[4]["dress"] = [baked("embalming_pump", "Tubes")]  # the hose: on the table's top, coiled
    jx, jz = PUMP_JAR
    jar = member("jar", "glass", [0.2, 0.32, 0.2], [jx, T + 0.16, jz], look="glass:clear", wood="glass")
    turned(jar, [[0.0, -0.16], [0.09, -0.16], [0.1, -0.11], [0.1, 0.1], [0.065, 0.145], [0.06, 0.16], [0.0, 0.16]], 14)
    jar["dress"] = fluid(0.094, -0.155, 0.06, "cobalt", jar["at"]) + label(0.102, -0.07, 0.03, jar["at"])
    ms.append(jar)
    jar2 = member("bottle", "glass", [0.1, 0.22, 0.1], [0.38, T + 0.11, 0.17], look="glass:brown_bottle", wood="glass")
    turned(jar2, [[0.0, -0.11], [0.045, -0.11], [0.05, 0.02], [0.02, 0.07], [0.02, 0.11], [0.0, 0.11]], 10)
    ms.append(jar2)
    return prop("embalming_pump", "The embalmer's table (#1181; arterial embalming by hand pump spread after the Civil War, Renouard 1878; #1503 the target's tall brass pitcher pump): a pine table 0.9 by 0.5, 0.65 high, a brass force-pump standing 0.32 on it (#1709: 0.44 read as an urn) (a pitcher pump's body on its flange, a spout, an iron handle on its fulcrum), a red rubber hose coiled flat beside it, a glass gallon jar of fluid and a brown bottle; the instrument tray and the doctor's bottles are placed on it. The glass breaks as a member. 8 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


def fluid(r_, y0, y1, tint, at):
    """A jar's fluid (#1477): a turned glass of `tint` inside it from y0 to y1 over its middle `at` (the prop's space, as
    every draw is: PropKit.draw_mesh): the colour that reads."""
    return [lathe("glass:" + tint, [[0.0, y0], [r_, y0], [r_, y1], [0.0, y1]], at=at, seg=10)]


def label(r_, y0, y1, at, seg=10):
    """A paper label round a jar (#1477): a pale band that the cellar's lamp picks out (`seg` its bottle's sides, #1757)."""
    return [lathe(CLOTH, [[r_, y0], [r_ + 0.002, y0], [r_ + 0.002, y1], [r_, y1]], at=at, seg=seg)]


def turned(m, profile, seg):
    """`m` drawn as a lathe about its own middle (#1477: a lathe draw is placed in the prop's space, at its `at`; without
    one U1's jars, carboys and bottles were drawn round the prop's origin, under the floor: the critic's empty shelves)."""
    m["draw"] = {"shape": "lathe", "profile": profile, "segments": seg, "at": m["at"]}
    return m


def carboy():
    # #1477: its wicker basket baked (model `carboy`): the green glass alone read nothing in the cellar.
    base = drawn(member("cradle", "post", [0.36, 0.09, 0.36], [0, 0.045, 0], wood="weathered_pine"), "carboy", "Basket")
    c = member("carboy", "glass", [0.36, 0.5, 0.36], [0, 0.34, 0], look="glass:green", wood="glass")
    turned(c, [[0.0, -0.25], [0.14, -0.25], [0.18, -0.12], [0.18, 0.08], [0.1, 0.2], [0.05, 0.22], [0.05, 0.25], [0.0, 0.25]], 12)
    c["dress"] = [dress(RAW, [box([0.0, 0.605, 0.0], [0.06, 0.03, 0.06])])]  # its stopper (the prop's space: on the neck, 0.59)
    return prop("carboy", "A carboy (#1181): a green glass demijohn of embalming fluid (arsenic or zinc chloride in the 1880s), 36 cm across, set in a wooden cradle with slat posts. Breaks as a member and the fluid is lost. 2 physics bodies. Written by tools/props/undertaker.py.",
                [base, c], wood="weathered_pine")


def _shelf_unit(tag, contents):
    W, D, H = 1.0, 0.34, 1.9
    ms = []
    for s, n in ((-1, "l"), (1, "r")):
        ms.append(member("side_" + n, "post", [0.04, H, D], [s * (W * 0.5 - 0.02), H * 0.5, 0], look=RAW))
    ys = [0.1, 0.65, 1.2, 1.75]
    for k, y in enumerate(ys):
        ms.append(member("shelf%d" % k, "furniture_top", [W - 0.04, 0.03, D], [0, y, 0], look=RAW))
    ms += contents(ys, W, D)
    return ms


# (#1757) The fluids shelf's bottles: (glass, height, radius, shoulder, neck radius (0: a jar), sides, the fluid inside, labelled)
BOTTLES = (("brown_bottle", 0.32, 0.045, 0.11, 0.016, 12, None, True),   # a quart of embalming fluid, round-shouldered
           ("amber", 0.22, 0.036, 0.06, 0.013, 12, None, True),          # an amber pint
           ("clear", 0.25, 0.04, 0.07, 0.014, 12, "amber", True),        # a clear shop round, its fluid showing
           ("cobalt", 0.16, 0.03, 0.04, 0.011, 6, None, False),          # a ribbed hexagonal poison bottle
           ("aqua", 0.2, 0.035, 0.05, 0.012, 12, "green", True),         # a druggist's aqua pint
           ("clear", 0.15, 0.048, 0.0, 0.0, 14, "brown_bottle", True),   # a wide-mouthed jar, corked
           ("brown_bottle", 0.27, 0.04, 0.03, 0.014, 4, None, True),     # a square-sided bottle, its shoulders flat
           ("green", 0.3, 0.042, 0.1, 0.015, 12, None, False),           # a green quart
           ("aqua", 0.12, 0.042, 0.0, 0.0, 12, "aqua", False))          # a squat jar


def fluids_shelf():
    def jars(ys, W, D):
        # #1487 (the critic: "six squat jars on a big shelf; the panel's crowded tall brown bottles"): boards stocked with
        # tall bottles (the period's embalming fluids came in brown quarts). #1490 (the critic: "3-4 short, squat bottles,
        # red"): the lower two boards packed two rows deep with 34 cm bottles in `brown_bottle` (amber read red under the
        # lamps), the top board a few jars of fluid, aqua and clear flint.
        # (#1757, U20's critic: "a wine rack, identical dark bottles in rows": a chemist's mix, as the period's embalmers
        # bought them: brown quarts of fluid, amber and clear shop rounds with their fluid showing, aqua pints, a green, a
        # square-sided bottle, ribbed hexagonal cobalt poisons, wide-mouthed jars corked; set unevenly, not in ranks.
        # The same 18 members (#1741: no new body); each one's box its own bottle's.)
        ms = []
        rng = random.Random(1757)
        for k, y in enumerate(ys[1:3]):
            spots = [(-0.36 + 0.18 * n, 0.07) for n in range(5)] + [(-0.27 + 0.18 * n, -0.07) for n in range(4)]
            for i, (x, z) in enumerate(spots):
                kind = BOTTLES[(i * 5 + k * 4) % len(BOTTLES)]
                look, h, r_, shoulder, neck, seg, inside, lab = kind
                x += rng.uniform(-0.022, 0.022)
                z += rng.uniform(-0.012, 0.012)
                j = member("bottle%d_%d" % (k, i), "glass", [2 * r_ + 0.004, h, 2 * r_ + 0.004], [round(x, 3), y + 0.015 + h * 0.5, round(z, 3)],
                           look="glass:" + look, wood="glass")
                hh = h * 0.5
                if neck > 0:   # a bottle: body, shoulder, neck, lip
                    prof = [[0.0, -hh], [r_, -hh], [r_ + 0.001, hh - shoulder], [neck + 0.006, hh - shoulder * 0.35], [neck, hh - 0.045],
                            [neck, hh - 0.006], [neck + 0.004, hh], [0.0, hh]]
                else:          # a jar: straight sides, a short wide mouth, corked
                    prof = [[0.0, -hh], [r_, -hh], [r_, hh - 0.02], [r_ * 0.8, hh - 0.01], [r_ * 0.8, hh], [0.0, hh]]
                turned(j, prof, seg)
                dr = []
                if inside:     # the fluid seen through clear or pale glass
                    dr += fluid(r_ * 0.9, -hh + 0.004, -hh + h * rng.uniform(0.3, 0.6), inside, j["at"])
                if lab and z > 0:
                    lo = -hh + h * 0.22
                    dr += label(r_ + 0.001, lo, lo + h * 0.3, j["at"], seg if seg < 8 else 10)
                if neck <= 0:
                    a = j["at"]
                    dr.append(dress(RAW, [box([a[0], a[1] + hh + 0.008, a[2]], [r_ * 1.5, 0.016, r_ * 1.5])]))
                elif rng.random() < 0.5:
                    a = j["at"]
                    dr.append(dress(RAW, [box([a[0], a[1] + hh + 0.006, a[2]], [neck * 1.7, 0.014, neck * 1.7])]))
                if dr:
                    j["dress"] = dr
                ms.append(j)
        for i, x in enumerate((-0.3, -0.1, 0.1, 0.3)):
            h = 0.2
            j = member("jar2_%d" % i, "glass", [0.14, h, 0.14], [x, ys[3] + 0.015 + h * 0.5, 0.0], look="glass:" + ("aqua", "clear")[i % 2], wood="glass")
            turned(j, [[0.0, -0.1], [0.06, -0.1], [0.07, -0.05], [0.07, 0.05], [0.04, 0.09], [0.04, 0.1], [0.0, 0.1]], 10)
            j["dress"] = fluid(0.064, -0.095, 0.03 - 0.04 * (i % 2), ("brown_bottle", "green", "cobalt")[i % 3], j["at"]) + label(0.072, -0.045, 0.025, j["at"])
            ms.append(j)
        return ms
    return prop("fluids_shelf", "The embalmer's shelf (#1181; stocked #1487, #1490): raw pine uprights and four boards, the middle two stocked unevenly two rows deep with a chemist's mix of 18 bottles (#1757: brown quarts, amber and clear shop rounds with their fluid showing, aqua pints, a green quart, square-sided bottles, hexagonal cobalt poisons, corked jars), the top one four glass jars, aqua and clear flint. 28 physics bodies; the glass breaks. Written by tools/props/undertaker.py.",
                _shelf_unit("fluids", jars), wood="weathered_pine")


def shroud_shelf():
    def shrouds(ys, W, D):
        ms = []
        for k, y in enumerate((ys[1], ys[2])):
            for i, x in enumerate((-0.2, 0.22)):
                for j, kind in enumerate(("post", "furniture_top")):
                    ms.append(member("shroud%d_%d_%d" % (k, i, j), "trim", [0.4, 0.07, 0.3], [x, y + 0.015 + 0.035 + 0.07 * j, 0], wood="canvas", look=CLOTH))
        return ms
    ms = _shelf_unit("shroud", shrouds)
    return prop("shroud_shelf", "The shroud shelf (#1181): pine uprights and four boards, shrouds of white muslin folded in pairs on the middle two (the burial shroud was the undertaker's stock: a plain white gown folded flat). 16 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


# --- Ice and the corpse cooler ---------------------------------------------------------------------
ICE_H, ICE_SD = 0.40, 0.40  # (#1490: walls 0.40, the bin full: the sawdust at their rim) (#1477: walls 0.6 high hid the sawdust, 0.3 deep, from the room: lower walls, more sawdust)
ICE_BLOCKS = [(-0.3, -0.2), (0.15, -0.2), (-0.3, 0.2), (0.15, 0.2)]   # each block's middle (x, z) in the bin
ICE_YAW = [-2.67, 1.5, -0.45, -1.29]   # each block a little turned (degrees about y), the bake's and its shell's
ICE_BLOCK = (0.40, 0.42, 0.36)
ICE_CHIP = ((0.2, 0.0), (0.4, 0.2, 0.3), 6.0)   # the fifth block laid across two: middle, size, yaw
ICE_SHELL = 0.006   # (#1487) the glass shell over each baked block stands this far proud of it
ICE_CORE = 0.06     # (#1511) the milky core's inset from the clear block's faces (its top 4 cm, the bake's)
ICE_SINK = 0.15     # (#1490: the critic's blocks sat on the sawdust) each block's foot this far under the baked sawdust's
                    # level: the kit's sawdust member stops there (a block stands on it), the bake's surface stays at ICE_SD


def ice_shell(part):
    """A block's glass (#1487; #1511 the whole block): the baked block's clear outside, its edges melted round, drawn in
    `glass:ice_shell` (the kit's bottle glass, its edge thickening and catching the lamp), its milky core seen in it."""
    return {"look": "glass:ice_shell", "draw": mesh("ice_bin", part)}


def ice_box_shell(size, at, yaw):
    """The cooler's ice's glass (#1487): a box ICE_SHELL proud of the baked block all round, drawn in `glass:ice_shell`.
    (#1517: U8 renamed the bin's `ice_shell` to take a baked part and this call broke the factory's run from the cooler on.)"""
    return {"look": "glass:ice_shell", "draw": {"shape": "boxes", "boxes": [box(at, [v + 2 * ICE_SHELL for v in size], [0.0, yaw, 0.0])]}}


def ice_milk(m, part):
    """A block's milky heart (#1517, U9: an opaque baked core read "a bar of soap in glass"): the baked core's shape drawn in
    `glass:ice_milk`, half clear, no edge of its own, so it clouds the clear block's middle and fades into its rim."""
    m.update({"look": "glass:ice_milk", "draw": mesh("ice_bin", part)})
    return m


def _ice(id_, size, at, kind="trim"):
    return member(id_, kind, size, at, wood="stone", look="glass:ice")


def ice_bin():
    # #1474: blocks standing proud of red-brown sawdust in a lower bin (round 2 read low crates with holes); model `ice_bin`.
    L, W, H = 1.3, 0.9, ICE_H
    SD = ICE_SD  # the sawdust's depth
    ms = [member("floor", "post", [L, 0.04, W], [0, 0.02, 0], look=RAW)]
    for s, n in ((-1, "b"), (1, "f")):
        ms.append(drawn(member("wall_" + n, "furniture_frame", [L, H, 0.04], [0, 0.04 + H * 0.5, s * (W * 0.5 - 0.02)]), "ice_bin", "Wall" + n.upper()))
    for s, n in ((-1, "w"), (1, "e")):
        ms.append(drawn(member("end_" + n, "furniture_frame", [0.04, H, W - 0.08], [s * (L * 0.5 - 0.02), 0.04 + H * 0.5, 0]), "ice_bin", "End" + n.upper()))
    sd = SD - ICE_SINK  # (#1490) the member under the blocks; the baked surface 15 cm over their feet (25 broke the thin member under 55 kg blocks)
    ms.append(drawn(member("sawdust", "furniture_top", [L - 0.12, sd, W - 0.12], [0, 0.04 + sd * 0.5, 0], wood="hay"), "ice_bin", "Sawdust"))
    # (#1503's rime on the tops, white patches, read "stamped icons" (#1506): gone, #1511)
    top = 0.04 + sd
    bx, by, bz = ICE_BLOCK
    for k, (x, z) in enumerate(ICE_BLOCKS):
        b = ice_milk(_ice("block%d" % k, [bx, by, bz], [x, top + by * 0.5, z], "trim"), "Block%d" % k)
        b["dress"] = [ice_shell("Shell%d" % k)]
        ms.append(b)
    (cx, cz), csize, cyaw = ICE_CHIP
    ch = ice_milk(_ice("chip", list(csize), [cx, top + by + csize[1] * 0.5, cz]), "Chip")
    ch["dress"] = [ice_shell("ShellChip")]
    ms.append(ch)
    return prop("ice_bin", "The ice bin (#1181, baked #1474; ice cut in winter and kept in sawdust, the period note): a planked pine box 1.3 by 0.9 by 0.64, red-brown sawdust 30 cm deep heaped round four blocks of pond ice 40 by 42 by 36 cm standing in it, sunk 15 cm in a full bin (#1490), their tops proud of the bin, a fifth block laid across two. Each block clear glass at its rim, its edges melted round, milky at its heart (#1511). The ice is members (they don't burn). 10 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


def corpse_cooler():
    # Baked (#1474; model `corpse_cooler`): a panelled case on turned legs, its zinc lining rolled over the rim (round 2: a dark board on one leg).
    L, W, H = 2.15, 0.66, 0.42
    y0 = 0.46
    ms = []
    for k, (sx, sz) in enumerate([(-1, -1), (1, -1), (-1, 1), (1, 1)]):
        ms.append(drawn(member("leg%d" % k, "post", [0.07, y0, 0.07], [sx * (L * 0.5 - 0.06), y0 * 0.5, sz * (W * 0.5 - 0.06)]), "corpse_cooler", "Leg%d" % k))
    ms.append(member("floor", "furniture_frame", [L, 0.04, W], [0, y0 + 0.02, 0], look=PINE))
    for s, n in ((-1, "b"), (1, "f")):
        ms.append(drawn(member("wall_" + n, "furniture_top", [L, H, 0.03], [0, y0 + 0.04 + H * 0.5, s * (W * 0.5 - 0.015)], wood="weathered_pine"), "corpse_cooler", "Wall" + n.upper()))
    for s, n in ((-1, "w"), (1, "e")):
        ms.append(drawn(member("end_" + n, "furniture_top", [0.03, H, W - 0.06], [s * (L * 0.5 - 0.015), y0 + 0.04 + H * 0.5, 0], wood="weathered_pine"), "corpse_cooler", "End" + n.upper()))
    ms.append(drawn(member("ice_pan", "trim", [0.8, 0.06, 0.5], [0.15, y0 + 0.04 + 0.03, 0], wood="iron"), "corpse_cooler", "Pan"))
    for name, size, x, yaw in (("ice1", [0.34, 0.18, 0.4], -0.02, 4.0), ("ice2", [0.3, 0.16, 0.38], 0.34, -5.0)):
        ice = drawn(_ice(name, size, [x, y0 + 0.04 + 0.06 + size[1] * 0.5, 0.0]), "corpse_cooler", name.capitalize())
        ice["dress"] = [ice_box_shell(size, ice["at"], yaw)]  # (#1487: glass over the baked ice)
        ms.append(ice)
    ms[4]["dress"] = [baked("corpse_cooler", "Lining")]  # the zinc lining, its cap over the walls' tops and the drain, on the floor board
    # #1477 (the critic: "an open wooden trough"): the lid hinged open, standing on the back wall's top (to the cellar's wall),
    # zinc inside with the face plate's glass; strap hinges; zinc angles and a band round the case; the hasp on the front.
    lid = drawn(member("lid", "trim", [L, W, 0.03], [0, y0 + 0.04 + H + W * 0.5, -(W * 0.5 - 0.015)], wood="weathered_pine"), "corpse_cooler", "Lid")
    lid["dress"] = [baked("corpse_cooler", p) for p in ("LidZinc", "Window", "Hinges")]
    ms.append(lid)
    ms[5]["dress"] = [baked("corpse_cooler", "Bands")]
    ms[6]["dress"] = [baked("corpse_cooler", "Hasp")]
    return prop("corpse_cooler", "The corpse cooler (#1181, baked #1474; sold from the 1870s, the period note: a box with an ice pan over the chest): a case clad in sheet zinc 2.15 m by 0.66 on a pine trestle stand (#1487: the target's grey zinc case), lined with sheet zinc rolled over its rim, a zinc pan on the chest and two blocks of ice in it, a drain at the foot (+x). Open, its lid off. 18 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


# --- Coffin racks, the safety coffin, the posing stand, the wreath ----------------------------------
RACK_D = 1.4   # (#1487: 0.78, one coffin a tier, read as "a ladder-like frame": two a tier, the target's packed shelving)
# Each tier's bearers' foot (their rails' top). (#1490: at 1.0 the upper front rail, 22 cm over the lower coffins, was seen
# across them from a standing eye, "a crossbar through the lower coffin": it now sits just over their lids, a lintel.)
RACK_TIERS = (0.3, 0.9, 1.5)   # (#1503: a third tier, the target's shelving packed to the joists: children's coffins up top)
RACK_BED = 0.04
# (#1490: a front rail at 0.9 crossed the lower coffins' faces in the store's view) the upper tiers' front rails sit
# back at the middle, under where their coffins meet, on a middle pair of posts: nothing in front between the tiers.
RACK_MID_H = RACK_TIERS[-1]   # the middle posts' height: up to the top tier's set-back rail
RACK_H = 2.1   # the posts (#1503: 1.55 with two tiers; the cellar's 2.41 clear to the joists)
RACK_BEARERS = ((-0.7, 0.7), (-0.7, 0.7), (-0.95, -0.15, 0.15, 0.95))   # each tier's bearers' x: the top's four carry two children's coffins end to end


def coffin_rack():
    # Baked (#1474; model `coffin_rack`): planed pine, chamfered.
    L, D = 2.3, RACK_D
    ms = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            pid = "post%d%d" % (sx > 0, sz > 0)
            ms.append(drawn(member(pid, "post", [0.08, RACK_H, 0.08], [sx * (L * 0.5 - 0.04), RACK_H * 0.5, sz * (D * 0.5 - 0.04)]), "coffin_rack", "P" + pid[1:]))
    for sx in (-1, 1):  # (#1490) the middle posts, carrying the upper tiers' set-back front rails
        pid = "postm%d" % (sx > 0)
        ms.append(drawn(member(pid, "post", [0.08, RACK_MID_H, 0.08], [sx * (L * 0.5 - 0.04), RACK_MID_H * 0.5, 0.0]), "coffin_rack", "Pm%d" % (sx > 0)))
    for j, y in enumerate(RACK_TIERS):
        for s, n in ((-1, "b"), (1, "f")):
            z = s * (D * 0.5 - 0.04) if (j == 0 or s > 0) else 0.0
            ms.append(drawn(member("rail%d%s" % (j, n), "furniture_frame", [L - 0.16, 0.08, 0.05], [0, y - 0.04, z]), "coffin_rack", "Rail%d%s" % (j, n)))
        for k, x in enumerate(RACK_BEARERS[j]):
            ms.append(drawn(member("bearer%d%d" % (j, k), "furniture_top", [0.08, 0.04, D - 0.08], [x, y + 0.02, 0]), "coffin_rack", "Bearer%d%d" % (j, k)))
    return prop("coffin_rack", "A coffin rack (#1181, baked #1474): four 8 cm posts 2.1 m high, three tiers of side rails with bearers across each, its tiers' tops at 0.34, 0.94 and 1.54 m (#1490, #1503) for coffins lying along it, two side by side a tier (1.4 m deep, #1487), the top tier's four bearers carrying children's coffins end to end; planed pine, chamfered. Under the cellar's 2.41 m. 26 physics bodies (#1490: the upper front rails set back on middle posts). Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


def safety_coffin():
    ms, L, W = _coffin_members(RECT, RECT_H, WALNUT, WALNUT_TOP, True, True, 3, "safety", "coffin_rect")
    px = -1.2
    for s, n in ((-1, "a"), (1, "b")):
        ms.append(member("post_" + n, "post", [0.06, 1.3, 0.06], [px, 0.65, s * 0.38], look=RAW, wood="weathered_pine"))
    ms.append(member("beam", "furniture_top", [0.07, 0.07, 0.88], [px, 1.3 + 0.035, 0.0], look=RAW, wood="weathered_pine"))
    ms[-1]["dress"] = [lathe(BRASS, [[0.0, -0.0], [0.03, -0.005], [0.05, -0.04], [0.07, -0.14], [0.055, -0.14], [0.0, -0.07]], at=[0, 0, 0], seg=12),  # the bell hung under the beam
                       dress(IRON, [box([0, -0.15, 0], [0.012, 0.06, 0.012])])]
    ms[ms.index(next(m for m in ms if m["id"] == "lid"))]["dress"].append(dress(BLACK_CLOTH, [stick([-0.85, 0.5, 0.0], [px + 0.02, 1.15, 0.0], 0.008)]))  # the cord from the hand to the bell
    return prop("safety_coffin", "A safety coffin on its frame (#1181; Vester's patent 1868 and the many after: a cord from the dead man's hand up through the lid to a bell on a frame at the grave's head): a rectangular casket and, at its head (-x), a frame of two posts and a beam with a brass bell hung from it, a black cord from the lid to the clapper. The undertaker's sample (the period fear of being buried alive: plausible, not common). 15 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="walnut", splits_below=0.5)


def posing_stand():
    ms = []
    for k, a in enumerate((0, 120, 240)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        ms.append(member("foot%d" % k, "post", [0.04, 0.03, 0.3], [c * 0.14, 0.015, s * 0.14], look=IRON, wood="iron", rot=[0, -a + 90, 0]))
    ms.append(member("rod", "furniture_frame", [0.03, 1.4, 0.03], [0, 0.73, 0], look=IRON, wood="iron"))
    ms.append(member("clamp", "furniture_top", [0.18, 0.04, 0.05], [0.08, 1.35, 0.0], look=IRON, wood="iron"))
    ms.append(member("rest", "trim", [0.03, 0.1, 0.14], [0.17, 1.38, 0.0], look=IRON, wood="iron"))
    return prop("posing_stand", "The photographer's posing stand (#1181; the period note: iron stands held the living sitter still for a long exposure; never with a body): three splayed iron feet, a rod to 1.4 m, a clamp and a head rest at the back of the sitter's head. 6 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="iron")


def posing_chair():
    ms = []
    for sx, sz in ((1, -1), (1, 1)):
        ms.append(member("leg%d" % len(ms), "post", [0.045, 0.45, 0.045], [sx * 0.2, 0.225, sz * 0.2], look=WALNUT))
    for sz in (-1, 1):  # the back legs run up as the back posts
        ms.append(member("back_post%d" % (sz > 0), "post", [0.045, 1.05, 0.045], [-0.2, 0.525, sz * 0.2], look=WALNUT))
    ms.append(member("seat", "furniture_top", [0.5, 0.05, 0.5], [0, 0.475, 0], look=WALNUT_TOP))
    ms.append(member("back_rail", "furniture_frame", [0.04, 0.16, 0.36], [-0.2, 0.92, 0.0], look=WALNUT_TOP))
    drape = member("drape", "trim", [0.26, 0.46, 0.46], [-0.19, 0.84, 0.0], wood="canvas", look=BLACK_CLOTH)
    drape["draw"] = {"shape": "boxes", "boxes": [box([-0.0, 0.1, 0], [0.04, 0.46, 0.44]), box([0.06, -0.1, 0], [0.2, 0.025, 0.4])]}
    ms.append(drape)
    return prop("posing_chair", "The sitter's chair (#1181; the photographer's): a walnut parlour chair with a dark cloth thrown over its back, set before the posing stand. Empty. 9 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="walnut")


WREATH_W = 0.62   # the hair wreath's frame, square (#1190 r1: at 0.5 a flat brown tile from the room)


def hair_wreath():
    W = WREATH_W
    # (#1709, U17's critic: "a plain dark-red square panel": boxes and a lathe in `prop:hide` read as one red tile. Baked:
    # the walnut box and gilt slip, the cream ground, the horseshoe of brown hair loops and its fairer flowers.)
    frame = drawn(member("frame", "post", [W, W, 0.07], [0, 0, 0.035], look=WALNUT, wood="walnut"), "hair_wreath", "Frame")
    frame["dress"] = [baked("hair_wreath", p) for p in ("FrameSlip", "Ground")]
    wreath = drawn(member("wreath", "furniture_frame", [0.44, 0.44, 0.04], [0, 0, 0.04], wood="hay"), "hair_wreath", "Wreath")
    wreath["dress"] = [baked("hair_wreath", "Flowers")]
    glass = member("glass", "glass", [W - 0.1, W - 0.1, 0.006], [0, 0, 0.066], look="glass:flint", wood="glass")
    return prop("hair_wreath", "A hair wreath under glass (#1181; Victorian mourning work, a wreath of a family's hair woven over wire in loops and flowers, framed in a deep walnut shadow box; period-true): 62 cm square, a gilt slip, a cream silk ground, the wreath a horseshoe of brown loops with five flowers of fairer hair and a bow (#1709, baked: tools/blender/props/undertaker.py), a glass front. Hung on a nail. 3 physics bodies. Written by tools/props/undertaker.py.",
                [frame, wreath, glass], wood="walnut", hangs={"nails": [[0.0, 0.2, 0.0]]}, drawn_bounds=True)


MIRROR_W, MIRROR_H = 0.6, 0.78   # (#1709) the parlour's glass in crape: its frame


def crape_mirror():
    w, h = MIRROR_W, MIRROR_H
    frame = drawn(member("frame", "post", [w, h, 0.035], [0, 0, 0.0175], look=WALNUT, wood="walnut"), "crape_mirror", "Frame")
    frame["dress"] = [baked("crape_mirror", p) for p in ("FrameSlip", "Crape", "Rosettes")]
    glass = member("glass", "glass", [w - 0.14, h - 0.14, 0.006], [0, 0, 0.02], look="prop:mirror", wood="glass")
    return prop("crape_mirror", "A parlour looking glass draped in crape (#1709; the period's custom: the house's mirrors covered while the dead lay in it, Habenstein and Lamers): a walnut frame 60 by 78 cm with a gilt slip, the glass (`prop:mirror`), black crepe brought over its top, swagged across the glass and falling in two tails past its foot, gathered in rosettes at the corners (baked: tools/blender/props/undertaker.py). Hung on a nail. 2 physics bodies. Written by tools/props/undertaker.py.",
                [frame, glass], wood="walnut", hangs={"nails": [[0.0, 0.28, 0.0]]}, drawn_bounds=True)


LANTERN = {"drop": 0.52, "flame": 0.12}


def iron_lantern():
    # #1474: a hanging GlassProp, as the store's `hung_lantern` and saloon B's `hanging_lamp` (it swings, falls with its
    # beam, its globe breaks, its oil spills), lit by an OilLamp at its flame (the dressing's `light`, `lit`).
    d, f = LANTERN["drop"], LANTERN["flame"]
    return {"_doc": "A cellar lantern (#1181, a hanging lamp since #1474): a sheet-iron barn lantern, a tin oil font in its base, a glass globe in four guard wires, a pierced cone cap and a wire bail up to the ring it hangs by on a hook under the girder. A prop that hangs by a hook (GlassProp, as the hanging lamp: it swings when pushed, falls whole if the beam it hangs from goes, its globe breaks and its oil spills and burns); its light is the dressing's (an OilLamp at its flame, 0.12 up). Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
            "id": "iron_lantern", "kind": "shatters", "fixture": True, "in_game": True, "replaces": "",
            "model": "glb:iron_lantern", "looks": {"Frame": "pbr:iron_lantern", "Font": "pbr:iron_lantern", "Chimney": "prop:chimney_glass@%.3f" % f},
            "size": r([0.16, d, 0.16]), "mass": 1.6, "wall": 0.0015,
            "hangs": {"hook": r([0.0, d, 0.0])},
            "hit": {"at": r([0.0, 0.17, 0.0]), "size": r([0.15, 0.32, 0.15])},
            "swing": {"pivot": r([0.0, d, 0.0]), "length": round(d * 0.7, 3), "damping": 0.35},
            "light_height": f, "no_shadow": ["Frame", "Font"],
            "glass": ["Chimney"], "whole": [["Frame", "Font"]], "piece_mass": 1.2, "shards": 8,
            "breaks_at": 1.5, "shatters_kpa": 15, "heat_seconds": 30, "cut_area": 0.03,
            "contents": {"liquid": "lamp_oil", "litres": 0.3, "flammable": True, "colour": [0.85, 0.75, 0.45]}}


# --- The box hearse and the stall -------------------------------------------------------------------
def hearse():
    spec = {"axles": [-1.2, 1.2], "wheels": [0.56, 0.66], "track": 1.45, "bed_y": 0.95, "bed_width": 1.2, "bed_length": 3.4,
            "floor_boards": 6, "side_boards": 1, "side_height": 0.04, "stakes": 0, "tongue": 2.6}
    ms = wagons.wagon(spec)
    # What the wagon builder put on the deck: its sideboards and ends (kept as the deck's skirt) go; the body replaces them.
    ms = [m for m in ms if not (m["id"].startswith("side_") or m["id"].endswith("_board0"))]
    top = 0.95 + 0.025
    L, W = 2.7, 1.2
    bx = 0.35
    # Black panels along the foot of the body, then the glass between corner posts to the roof's rail.
    for s, n in ((-1, "l"), (1, "r")):
        ms.append(member("skirt_" + n, "trim", [L, 0.45, 0.03], [bx, top + 0.225, s * (W * 0.5 - 0.015)], look=EBONY, wood="weathered_pine"))
    ms.append(member("skirt_rear", "trim", [0.03, 0.45, W - 0.06], [bx + L * 0.5 - 0.015, top + 0.225, 0], look=EBONY, wood="weathered_pine"))
    ms.append(member("skirt_front", "trim", [0.03, 0.45, W - 0.06], [bx - L * 0.5 + 0.015, top + 0.225, 0], look=EBONY, wood="weathered_pine"))
    H = 1.45
    for sx in (-1, 1):
        for sz in (-1, 1):
            ms.append(member("post%d%d" % (sx > 0, sz > 0), "trim", [0.07, H, 0.07], [bx + sx * (L * 0.5 - 0.035), top + 0.45 + H * 0.5, sz * (W * 0.5 - 0.035)], look=EBONY, wood="weathered_pine"))
    for k, x in enumerate((-0.45, 0.55)):
        for s, n in ((-1, "l"), (1, "r")):
            ms.append(member("glass_%s%d" % (n, k), "glass", [0.95, 1.2, 0.008], [bx + x, top + 0.45 + 0.6, s * (W * 0.5 - 0.02)], look=GLASS, wood="glass"))
    ms.append(member("glass_rear", "glass", [0.008, 1.2, W - 0.2], [bx + L * 0.5 - 0.02, top + 0.45 + 0.6, 0], look=GLASS, wood="glass"))
    roof = member("roof", "trim", [L + 0.3, 0.06, W + 0.3], [bx, top + 0.45 + H + 0.03, 0], look=EBONY, wood="weathered_pine")
    roof["dress"] = [dress(EBONY, [box([bx * 0, 0.06, 0], [L - 0.2, 0.05, W - 0.2]), box([0, 0.1, 0], [L - 0.6, 0.04, W - 0.6])]),  # the roof's crown
                     dress(BRASS, [box([x, 0.0, s * (W * 0.5 + 0.15)], [0.02, 0.04, 0.012]) for x in (-1.1, -0.35, 0.35, 1.1) for s in (-1, 1)])]  # lamps' brass drops along the fringe
    ms.append(roof)
    for sx in (-1, 1):
        for sz in (-1, 1):
            ms.append(turned(member("plume%d%d" % (sx > 0, sz > 0), "trim", [0.14, 0.36, 0.14], [bx + sx * (L * 0.5), top + 0.45 + H + 0.06 + 0.18, sz * (W * 0.5 - 0.02)], look=BLACK_CLOTH, wood="canvas"),
                             [[0.0, -0.18], [0.04, -0.18], [0.05, -0.1], [0.02, -0.05], [0.07, 0.0], [0.08, 0.1], [0.03, 0.18], [0.0, 0.18]], 8))
    # The driver's box: a seat on two risers at the front with a dash before it.
    ms.append(member("seat", "trim", [0.45, 0.04, W - 0.1], [bx - L * 0.5 - 0.15, top + 0.52, 0], look=EBONY, wood="weathered_pine"))
    for s in (-1, 1):
        ms.append(member("riser%d" % (s > 0), "trim", [0.4, 0.5, 0.04], [bx - L * 0.5 - 0.15, top + 0.25, s * (W * 0.5 - 0.1)], look=EBONY, wood="weathered_pine"))
    ms.append(member("dash", "trim", [0.03, 0.5, W - 0.05], [bx - L * 0.5 - 0.35, top + 0.25, 0], look=EBONY, wood="weathered_pine", rot=[0, 0, -12]))
    return prop("hearse", "The box hearse (#1181; Habenstein and Lamers 1955: the glass-sided box hearse of the 1870s-80s, black, plumes at its corners, a driver's box before it; Concord and the Sayers & Scovill hearse catalogues): the buckboard's running gear stretched (12-spoke wheels with iron tyres, oak axles, bolsters, reach, tongue) under a deck of pine boards; on it a black body %.1f m by %.1f, black panels to knee height, four corner posts, glass in the sides and rear, a black roof with a crown and brass drops, a plume in a black cup at each corner, and the driver's box. Needs level ground (a kit prop's feet all sit at its origin's height: on the yard's 3.4 cm/m fall it tips loose), so it isn't placed yet. Written by tools/props/undertaker.py." % (L, W),
                ms, wood="oak", look=wagons.GEAR_LOOK, splits_below=0.4)


def harness_rack():
    back = member("board", "post", [0.9, 0.9, 0.04], [0, 0, 0.02], look=PINE, wood="weathered_pine")
    collar = member("collar", "furniture_frame", [0.46, 0.56, 0.1], [-0.18, 0.0, 0.09], look="prop:leather", wood="leather")
    collar["draw"] = {"shape": "lathe", "profile": [[0.15, 0.0], [0.2, 0.04], [0.23, 0.0], [0.2, -0.04]], "segments": 14, "rot": [90, 0, 0], "at": [0, 0, 0]}
    collar["dress"] = [dress(IRON, [stick([-0.12, 0.26, 0.0], [-0.12, 0.34, 0.0], 0.02), stick([0.12, 0.26, 0.0], [0.12, 0.34, 0.0], 0.02)])]  # the hames' tips
    bridle = member("bridle", "trim", [0.3, 0.55, 0.04], [0.25, 0.0, 0.07], look="prop:leather", wood="leather")
    bridle["draw"] = {"shape": "boxes", "boxes": [stick([0.0, 0.25, 0], [0.0, -0.1, 0], 0.025), stick([-0.1, 0.0, 0], [0.1, 0.0, 0], 0.02), stick([-0.1, 0.0, 0], [-0.1, -0.2, 0], 0.02),
                                                   stick([0.1, 0.0, 0], [0.1, -0.2, 0], 0.02), stick([-0.1, -0.2, 0], [0.1, -0.2, 0], 0.012)]}
    bridle["dress"] = [dress(IRON, [box([0, -0.2, 0], [0.2, 0.015, 0.015])])]  # the bit
    return prop("harness_rack", "The stall's harness (#1181; the horse's tack, Montgomery Ward 1880s): a pine board with a leather horse collar over its hames and a bridle with its bit hung on pegs; for the hearse shed's stall. 3 physics bodies. Written by tools/props/undertaker.py.",
                [back, collar, bridle], wood="weathered_pine", hangs={"nails": [[-0.4, 0.4, 0.004], [0.4, 0.4, 0.004]]}, drawn_bounds=True)


def sawdust(tag, size, part, wet):
    """A heap of sawdust on the cellar's flags: a low slumped heap (a member of kind post lies flat like a floor board),
    pale where swept into a corner, dark where fluids were soaked up. Small: the building's history (#1187) lays
    stains round the props, so the table's feet get a heap each and the floor between is left clear.
    (#1738, U19's critic: three stacked boxes read "flat brown stepped plaques, placeholder tiles": baked, model
    `sawdust_heaps`, ragged lobes and crumbs as melt_sawdust's.)"""
    w, d = size
    m = drawn(member("heap", "post", [w, 0.05, d], [0, 0.025, 0], wood="hay"), "sawdust_heaps", part)
    if wet:  # (#1757) the damp it left on the flags beside it (see-through, as melt_sawdust's): draws, no member
        m["dress"] = [{"look": "glass:damp", "draw": mesh("sawdust_heaps", "WetDamp")}]
    return prop(tag, "A heap of sawdust on the cellar floor (#1181, Sean's add-on; baked #1738): %s %.2f by %.2f m, %s. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % (
        "loose sawdust thrown down under the table, a damp patch on the flags beside it" if wet else "pale, swept into a corner", w, d,
        "heaped 4.5 cm, its edge broken into crumbs" if wet else "a low swept heap, a broom's fan of dust off one side"), [m], wood="hay")


def sawdust_wet():
    return sawdust("sawdust_wet", (0.42, 0.42), "Wet", True)


def sawdust_pale():
    return sawdust("sawdust_pale", (0.55, 0.4), "Pale", False)


def rags():
    m = member("rags", "post", [0.4, 0.05, 0.3], [0, 0.025, 0], wood="canvas", look=CLOTH)
    m["draw"] = {"shape": "boxes", "boxes": [box([0, 0.012, 0], [0.36, 0.024, 0.26], [0, 8, 0]), box([0.04, 0.034, 0.02], [0.26, 0.02, 0.2], [0, -22, 0]), box([-0.05, 0.048, -0.02], [0.16, 0.018, 0.12], [0, 35, 0])]}
    m["dress"] = [dress("prop:hide_dark", [box([0.06, 0.044, 0.03], [0.1, 0.003, 0.08], [0, -22, 0])]), dress("prop:hide_pale", [box([-0.09, 0.058, -0.02], [0.1, 0.003, 0.07], [0, 35, 0])])]
    return prop("rags", "Rags (#1181, Sean's add-on): three cotton cloths dropped in a heap by the embalming table's pail, one stained brown, one pink at the edge. 1 physics body. Written by tools/props/undertaker.py.", [m], wood="canvas")


def mop_pail():
    p = member("pail", "post", [0.34, 0.3, 0.34], [0, 0.15, 0], look="prop:dark_wood", wood="oak")
    p["draw"] = {"shape": "lathe", "profile": [[0.0, 0.0], [0.13, 0.0], [0.16, 0.3], [0.145, 0.3], [0.0, 0.015]], "segments": 12}
    p["dress"] = [lathe("prop:hide_pale", [[0.0, 0.2], [0.15, 0.2], [0.15, 0.205], [0.0, 0.205]], seg=12),  # the water, pinkish
                  dress(IRON, [box([0, 0.08, 0], [0.34, 0.012, 0.34]), box([0, 0.24, 0], [0.33, 0.012, 0.33])]),  # two hoops
                  dress("prop:dark_wood", [stick([0.02, 0.1, 0.0], [0.05, 1.3, 0.02], 0.026)]),  # the mop's handle, standing in it
                  dress(CLOTH, [box([0.015 + 0.02 * k, 0.17, 0.0 + 0.02 * k], [0.03, 0.22, 0.03], [0, 30 * k, 0]) for k in range(-2, 3)])]  # its head's strands in the water
    return prop("mop_pail", "A mop standing in a bucket of pinkish water (#1181, Sean's add-on): a hooped oak pail, the water pale rose-brown (the mop's been through the embalming room's floor), a mop's handle upright in it and its cloth strands under the surface. Stands by the embalming table. 1 physics body. Written by tools/props/undertaker.py.",
                [p], wood="oak")


# --- U6 (#1503): the rooms dressed dense ------------------------------------------------------------
# Sean (2026-12-03): "let's get this out of indie"; the blind placement critic (U5): "rooms hold one or two hero props and
# little else; nothing on the floors, few small objects, no wear clutter". Each of these is one or two bodies, the small
# things on it its `dress`; the doctor's instrument tray and bottles, the store's tin pail and the kit's chairs and table
# are placed as they are (make_spec.py, batch U6).
def ice_tools():
    # Baked (model `ice_tools`): a pine board on the ice room's wall with pegs, the ice-house's tools hung from them: a
    # pair of ice tongs, a one-man ice saw (its long blade and T handle), a scoop shovel for the sawdust, an ice pick.
    # Refs: the Gifford Wood and W. T. Wood ice tools catalogues (1870s-80s); the Hudson River ice harvests.
    board = drawn(member("board", "post", [1.1, 0.24, 0.03], [0, 0, 0.015], wood="weathered_pine"), "ice_tools", "Board")
    board["dress"] = [baked("ice_tools", p) for p in ("Pegs", "Tongs", "Saw", "SawGrip", "Shovel", "Handles", "Pick")]
    return prop("ice_tools", "The ice room's tools (#1503; refs: the Gifford Wood and W. T. Wood ice tools catalogues of the 1870s-80s): a pine board on pegs with an iron pair of ice tongs, a one-man ice saw (a 1 m blade under a T handle), a scoop shovel for the sawdust and an ice pick hung from it, drawn on (baked, tools/blender/props/undertaker.py). Hung on a nail at each end. 1 physics body. Written by tools/props/undertaker.py.",
                [board], wood="weathered_pine", hangs={"nails": [[-0.45, 0.0, 0.004], [0.45, 0.0, 0.004]]}, drawn_bounds=True)


def melt_sawdust():
    # Baked (model `melt_sawdust`): a low heap of sawdust gone dark with melt, and the water standing round it on the flags.
    # (#1511: an opaque pool read "a decal" (grey) or "a doormat" (near black): the water and its damp rim see-through,
    # `glass:meltwater` and `glass:damp`, so the flags show through them darker; the heap in loose clods.)
    # (#1517, U9: the clods read "flat brown cutouts with pebbles": one low soft heap, 6 cm, four round clods off its side.)
    # (#1520, U10: "turtle-shaped pads": no round clods, three slumped ragged lobes, crumbs into a wider pool.)
    m = drawn(member("heap", "post", [0.5, 0.05, 0.36], [0, 0.025, 0], wood="hay"), "melt_sawdust", "Heap")
    m["dress"] = [{"look": "glass:damp", "draw": mesh("melt_sawdust", "Damp")}, {"look": "glass:meltwater", "draw": mesh("melt_sawdust", "Water")}]
    return prop("melt_sawdust", "Wet sawdust and meltwater (#1503; #1511 the water see-through; #1517 a heap): sawdust shovelled out of the ice bin, dark with melt, slumped in ragged lobes (#1520), its crumbs strewn into a shallow pool of water standing round them on the flags, glossy, the flags darker through it, a damp rim round it. 1 physics body. Written by tools/props/undertaker.py.",
                [m], wood="hay")


SHAVINGS_SPREAD = (1.6, 1.1)   # (#1520) the carpet's extent (x, z); the member is its thick middle


def shavings():
    # Baked (model `shavings`): plane shavings (curls of pine) spread thin over the floor, a few offcuts. (#1520: a carpet
    # 1.6 by 1.1 m, not a heap: its one member the thick middle, the strays drawn round it.)
    m = drawn(member("heap", "post", [0.8, 0.03, 0.55], [0, 0.015, 0], wood="hay"), "shavings", "Curls")
    m["dress"] = [baked("shavings", "Offcuts")]   # (#1675: the fine layer of chips gone: "confetti")
    return prop("shavings", "Shavings (#1503; #1511 wide ribbons, no sheet under them; #1520 a carpet): pine plane shavings spread thin over the boards where the planing is done, 1.6 by 1.1 m, thickest in the middle and thinning to strays, honey-coloured curls with their grain, and a few offcuts of coffin board. 1 physics body. Written by tools/props/undertaker.py.",
                [m], wood="hay")


LIDS_BOX = (1.15, 1.98, 0.5)   # the leant lids' bounds (their back at -z: the wall); the bake stands them inside it
LIDS_LEAN = 6.0                 # degrees off upright


def lids_leaning():
    # Baked (model `lids_leaning`): three toe-pincher lids stood on their feet and leant against the wall on a batten,
    # staggered, faces to the room (the stock made ahead with the coffins). One member, their bounds (a fixture: it stands).
    m = drawn(member("lids", "post", list(LIDS_BOX), [0, LIDS_BOX[1] * 0.5, 0], wood="weathered_pine", solid=0.12), "lids_leaning", "Lids")
    m["dress"] = [baked("lids_leaning", p) for p in ("LidStained", "Batten")]
    return prop("lids_leaning", "Coffin lids leant against the wall (#1503): three toe-pincher lids made ahead, two in planed pine and one stained, stood on their feet on a floor batten, staggered, faces to the room. One body, their bounds. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [m], wood="weathered_pine")


BOARDS_BOX = (1.0, 2.0, 0.46)   # (#1517) the leant boards' bounds (their tops at -z: the wall); the bake stands them inside it
BOARDS_LEAN = 10.0              # degrees off upright


def boards_leaning():
    # Baked (model `boards_leaning`): coffin boards stood on end and leant on the wall (#1517: the target painting's
    # workroom has boards against every wall; U8's critic: "one bench, one trough and a coat"). One member, their bounds.
    W, H, D = BOARDS_BOX
    m = drawn(member("boards", "post", [W, H, D], [0, H * 0.5, 0], wood="weathered_pine", solid=0.1), "boards_leaning", "Boards")
    m["dress"] = [baked("boards_leaning", p) for p in ("Rough", "Heart", "Sap")]   # (#1547) each board its own stock
    return prop("boards_leaning", "Coffin boards leant against the wall (#1517): six planed and rough pine boards 1.7 to 2.05 m long, 7/8 in, 18 to 30 cm wide, stood on end and leant on the wall, staggered, the cabinetmaker's stock for the next coffins. One body, their bounds. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [m], wood="weathered_pine")


LINEN_W = 1.2   # the linen shelf's board
LINEN_STACKS = ((-0.36, 3, 0.34), (0.04, 2, 0.36), (0.42, 3, 0.3))   # each stack's middle x, folds, width (#1511: "stacked plates": fewer, thicker)
LINEN_FOLD = 0.05    # a folded sheet's thickness on the shelf (#1511: 0.028 read as plates)


def linen_shelf():
    # A plain wall shelf on two brackets over the cooling board, folded linen and toweling on it (the target's high shelf).
    # (#1506: boxes in `prop:canvas` read "planks": the folds baked soft and white, rounded at their folded edges.)
    sh = member("shelf", "post", [LINEN_W, 0.03, 0.3], [0, 0, 0.15], look=RAW, wood="weathered_pine")
    sh["dress"] = [baked("linens", "Folds"), baked("linens", "Stain"),
                   dress(RAW, [box([s * 0.45, -0.12, 0.13], [0.03, 0.22, 0.03]) for s in (-1, 1)] +
                         [stick([s * 0.45, -0.22, 0.02], [s * 0.45, -0.02, 0.26], 0.025) for s in (-1, 1)])]  # its brackets
    return prop("linen_shelf", "A linen shelf (#1503; #1506 its folds baked): a pine board 1.2 m on two brackets on the embalming room's wall, folded sheets, towels and shrouds' muslin in three soft white stacks on it, a towel hung over its front (#1511), one stained at its edge. Hung on a nail at each end. 1 physics body. Written by tools/props/undertaker.py.",
                [sh], wood="weathered_pine", hangs={"nails": [[-0.45, 0.0, 0.004], [0.45, 0.0, 0.004]]}, drawn_bounds=True)


def flower_stand():
    # A turned walnut pedestal (the parlour's: 1880s mourning parlours kept a stand of flowers by the coffin), an urn of
    # dried flowers and grasses on it: everlasting (strawflowers), wheat, the season's.
    stand = member("stand", "post", [0.36, 0.86, 0.36], [0, 0.43, 0], look="prop:dark_wood", wood="walnut")
    stand["draw"] = {"shape": "lathe", "segments": 12, "at": [0, 0.43, 0], "profile": [
        [0.0, -0.43], [0.17, -0.43], [0.17, -0.40], [0.1, -0.37], [0.05, -0.3], [0.04, -0.1], [0.055, 0.0], [0.04, 0.12],
        [0.045, 0.35], [0.14, 0.4], [0.16, 0.415], [0.16, 0.43], [0.0, 0.43]]}
    urn = member("urn", "trim", [0.2, 0.26, 0.2], [0, 0.99, 0], look="prop:ebony", wood="iron")
    urn["draw"] = {"shape": "lathe", "segments": 12, "at": [0, 0.99, 0], "profile": [
        [0.0, -0.13], [0.06, -0.13], [0.04, -0.09], [0.09, -0.02], [0.1, 0.05], [0.07, 0.1], [0.09, 0.13], [0.0, 0.13]]}
    stems, heads, wheat = [], [], []
    for k in range(13):
        a = k * 2.4
        rr = 0.03 + 0.02 * (k % 3)
        top = [math.cos(a) * (0.08 + 0.05 * (k % 4)), 1.12 + 0.16 + 0.05 * ((k * 5) % 4), math.sin(a) * (0.08 + 0.05 * (k % 4))]
        stems.append(stick([math.cos(a) * rr, 1.1, math.sin(a) * rr], top, 0.006))
        if k % 3 == 2:
            wheat.append(box([top[0], top[1] + 0.03, top[2]], [0.014, 0.07, 0.014]))
        else:
            heads.append(box(top, [0.045, 0.03, 0.045], [0, 15 * k, 0]))
    urn["dress"] = [dress("prop:dark_wood", stems), dress("prop:hide_pale", heads[::2]), dress("prop:ivory", heads[1::2]), dress("prop:straw", wheat)]
    return prop("flower_stand", "A flower stand (#1503): a turned walnut pedestal 0.86 m high by the parlour's coffin and a black urn of dried flowers on it, everlastings and wheat (what a Western town had in winter). 2 physics bodies. Written by tools/props/undertaker.py.",
                [stand, urn], wood="walnut")


def mourning_card():
    # A memorial card on a little easel (the printed card of the 1880s, black-bordered, the dead's name and dates; the
    # stationers sold them by the hundred): white card, a wide black border, lines of print, on a black wood easel.
    c = member("card", "post", [0.16, 0.22, 0.06], [0, 0.11, 0], look="prop:ebony", wood="weathered_pine")
    c["draw"] = {"shape": "boxes", "boxes": [box([0, 0.115, 0.0], [0.15, 0.2, 0.004], [-12, 0, 0]),  # the card's black border
                                             stick([-0.05, 0.0, -0.03], [-0.035, 0.2, 0.012], 0.01), stick([0.05, 0.0, -0.03], [0.035, 0.2, 0.012], 0.01),
                                             stick([0.0, 0.0, 0.05], [0.0, 0.19, 0.0], 0.01), box([0, 0.025, -0.012], [0.13, 0.012, 0.02], [-12, 0, 0])]}
    ink = [box([0, 0.165 - 0.022 * k, -0.0035 - 0.0047 * (k * 0.25)], [0.07 - 0.015 * (k % 2), 0.006, 0.001], [-12, 0, 0]) for k in range(5)]
    c["dress"] = [dress("prop:ivory", [box([0, 0.115, -0.003], [0.115, 0.165, 0.002], [-12, 0, 0])]),
                  dress("prop:ebony", [box([0, 0.19, -0.0045], [0.03, 0.03, 0.001], [-12, 0, 45])] + ink)]
    return prop("mourning_card", "A mourning card (#1503): the printed memorial card of the 1880s, white with a wide black border, a cross and lines of print, standing on a little black easel. 1 physics body. Written by tools/props/undertaker.py.",
                [c], wood="weathered_pine")


# --- U7 (#1506): the front rooms dressed dense ------------------------------------------------------
# The blind placement critic (U6): "the back rooms read as working spaces; the front of the house is nearly empty:
# spreading the back rooms' density to the front is the cheapest big win", and its list: a price board, linens, a sample
# board of handles and plates, sawdust; in the workroom planks, shavings, clamps, a half-built coffin on the bench. The
# kit's own first (counter, table, chair, ledger, ink, nail keg, plank stack, shavings, the store's tin pail); these four
# are new. Refs: the trade's catalogues (Crane, Breed & Co., Cincinnati, 1870s-80s: "coffin trimmings", handles, plates,
# screws and the price lists undertakers posted); Habenstein and Lamers (1955) on the cabinetmaker-undertaker's shop.
PRICE_BOARD = (0.62, 0.84, 0.03)   # the price list's board: width, height, thickness; its foot this far up the easel
PRICE_FOOT = 0.78
PRICE_LINES = (("head", 0.46), ("Pine coffin", 0.22), ("Stained coffin", 0.24), ("Walnut, plate and handles", 0.38),
               ("Rosewood casket", 0.3), ("Child's, white", 0.26), ("Shroud", 0.16), ("Ice and laying out", 0.34),
               ("Hearse, one horse", 0.32), ("Hearse, two", 0.24))   # each line's text width (m) on the board (the chalk's)
PRICE_FIGURES = ("$8.00", "$12.00", "$35.00", "$75.00", "$5.00", "$3.00", "$5.00", "$5.00", "$8.00")   # (#1757) the printed list's



def price_board():
    # Baked (model `price_board`): an easel of three pine legs, on it his printed price list in a black frame (#1757: the
    # chalked board read "a chalk menu").
    W, H, T = PRICE_BOARD
    # The easel's member is its legs up to the ledge (the board stands on its top); the legs over it are drawn on it.
    legs = drawn(member("easel", "post", [0.66, PRICE_FOOT, 0.5], [0, PRICE_FOOT * 0.5, -0.05], wood="weathered_pine", solid=0.06), "price_board", "Easel")
    board = drawn(member("board", "post", [W, H, T], [0, PRICE_FOOT + H * 0.5, 0.04], wood="weathered_pine"), "price_board", "Board")
    board["dress"] = [baked("price_board", "Sheet"), baked("price_board", "Print")]   # (#1757: printed, in a black frame)
    return prop("price_board", "The undertaker's price list (#1506; the trade's posted prices, Crane, Breed & Co.'s lists): his printed price list, a cream sheet in a black frame (#1757), (a pine coffin, stained, walnut with plate and handles, a rosewood casket, a child's, a shroud, ice and laying out, the hearse), stood on a pine easel of three legs by the door. 2 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [legs, board], wood="weathered_pine")


HANDLE_BOARD = (0.92, 0.62, 0.025)   # the sample board: width, height, thickness (hung by its top edge's nails)


def handle_board():
    # Baked (model `handle_board`): a moulded frame round a black cloth panel, the trimmings screwed to it in rows: bar
    # handles and swing handles in silver plate and brass, name plates (oblong, oval, a shield), lid screws and escutcheons.
    W, H, T = HANDLE_BOARD
    b = drawn(member("board", "post", [W, H, T], [0, -H * 0.5, T * 0.5], wood="walnut"), "handle_board", "Frame")
    b["dress"] = [baked("handle_board", p) for p in ("Panel", "Silver", "Brass", "Screws")]
    return prop("handle_board", "A sample board of coffin trimmings (#1506; Crane, Breed & Co.'s and the Cincinnati Coffin Co.'s catalogues of the 1870s-80s): a walnut frame round a black cloth panel with the handles (bar and swing, silver plate and brass), the name plates (oblong, oval, a shield) and the lid screws a buyer chose from, screwed on in rows. Hung on two nails. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [b], wood="walnut", hangs={"nails": [[-0.4, -0.03, 0.004], [0.4, -0.03, 0.004]]}, drawn_bounds=True)


def linen_pile():
    # Baked (model `linens`): on the showroom's table, folded shrouds and sheets in two stacks, a pleated sample of lining
    # satin and a ruffle laid over them: what the bereaved chose the laying out from.
    m = drawn(member("pile", "post", [0.62, 0.16, 0.4], [0, 0.08, 0], wood="canvas", solid=0.7), "linens", "Pile")
    m["dress"] = [baked("linens", "Satin")]
    return prop("linen_pile", "Linens for the laying out (#1506; #1511 fewer, thicker, soft folds, one sheet sagging over the table's edge, the satin draped down the stack's front): two stacks of folded white shrouds and sheets on the showroom's table and a pleated sample of lining satin with its ruffle laid over them, what the bereaved chose from. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [m], wood="canvas")


HALF_WALLS = (0, 1, 2, 5)   # the walls glued up so far (the outline's: 0, 1 the -z side, 2 the foot, 5 the head); the +z side open


def coffin_half():
    # A toe-pincher on its trestles half made, in planed pine: its bottom, the head, the foot and one side glued and nailed
    # up, the other side's boards not yet on (open to the room); two handscrews hold the corners while the glue sets, a
    # bar clamp across from head to foot, shavings in the box. Its box and clamps baked (`coffin_half`, #1517: its own fresh-planed pine).
    ms, L, W = _coffin_members(HEX, HEX_H, PINE, PINE_TOP, True, False, 0, "half", "coffin_half")  # (#1517: its own bake, fresh pine)
    keep = [ms[0]] + [ms[1 + i] for i in HALF_WALLS]
    keep[0]["dress"] = [baked("coffin_half", p) for p in ("Clamps", "Screws", "Curls")]
    return prop("coffin_half", "A coffin half made (#1506; the cabinetmaker-undertaker built each to order, Habenstein and Lamers): a toe-pincher in planed pine on the workroom's trestles, its bottom, head, foot and one side glued and nailed up, the other side not yet on; two handscrews on its corners, a bar clamp from head to foot, shavings in it. %.2f m long. 5 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                keep, wood="weathered_pine", splits_below=0.5)


CLAMP_RACK = (1.3, 0.16, 0.03)   # the rack's board: length, height, thickness (its nails at its middle's height)


def clamp_rack():
    # Baked (model `clamp_rack`): a pine board on the workroom's wall with six pegs, three wooden handscrews hung by their
    # screws and two iron bar clamps across two pegs each (a coffin is glued up in clamps: the trade's).
    L, H, T = CLAMP_RACK
    b = drawn(member("board", "post", [L, H, T], [0, 0, T * 0.5], wood="weathered_pine"), "clamp_rack", "Board")
    b["dress"] = [baked("clamp_rack", p) for p in ("Pegs", "Jaws", "Screws", "Bars")]
    return prop("clamp_rack", "The workroom's clamps (#1506; the joiner's handscrew and the iron bar clamp, Disston's and Sargent's lists of the 1880s): a pine board with six pegs on the wall over the boards, three maple handscrews hung by their screws and two iron bar clamps laid across. Hung on two nails. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [b], wood="weathered_pine", hangs={"nails": [[-0.55, 0.0, 0.004], [0.55, 0.0, 0.004]]}, drawn_bounds=True)


CARCASS_WALLS = (0, 1, 3, 4, 5)   # (#1520) the carcass's walls: both sides with their shoulders; (#1552) its head (5) on, no foot (2) yet


def coffin_carcass():
    # (#1520, U9's critic: the workroom "a large mostly empty hall"; the target's bench stands in the floor with a carcass
    # on it.) A toe-pincher's carcass on trestles in the room's middle, a stage before `coffin_half`: its bottom and the two
    # sides bent round the shoulders (kerfed), no head or foot yet; a handscrew pulling the sides' foot ends in, a bar
    # clamp across the shoulders, a panel saw across the head, shavings in it. Baked (`coffin_carcass`).
    # (#1552, U12's critic: its open head read "a crate frame" from the room: the head board is on, the foot still off.)
    ms, L, W = _coffin_members(HEX, HEX_H, PINE, PINE_TOP, True, False, 0, "carcass", "coffin_carcass")
    keep = [ms[0]] + [ms[1 + i] for i in CARCASS_WALLS]
    keep[0]["dress"] = [baked("coffin_carcass", p) for p in ("Clamps", "Iron", "Blade", "SawGrip", "Nuts", "Curls")]
    return prop("coffin_carcass", "A coffin's carcass being fitted (#1520; the cabinetmaker-undertaker's toe-pincher, Habenstein and Lamers): its pine bottom and the two sides kerfed and bent round the shoulders, its head board on (#1552), no foot yet; a handscrew pulls the sides' foot ends in, a bar clamp holds the shoulders, a panel saw laid across its head, shavings in it. %.2f m long. 5 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                keep, wood="weathered_pine", splits_below=0.5)


# --- U11 (#1540, U10's critic: shavings "confetti", not "curled shavings piled in drifts under the bench and against the
# legs"; the workroom's "walls bare between props, the floor between them clean") ---------------------------------------
DRIFT = (0.42, 0.26, 0.085)   # a drift's half-length (x), half-depth (z), its crest's height; banked to its back (-z)


def shavings_drift():
    # Baked (model `shavings_drift`): plane shavings swept into a heap against a wall or the legs of what's being made.
    rx, rz, h = DRIFT
    m = drawn(member("heap", "post", [1.2 * rx, 0.06, 0.9 * rz], [0, 0.03, -0.3 * rz], wood="hay"), "shavings_drift", "Curls")
    m["dress"] = [baked("shavings_drift", p) for p in ("Core", "Strays")]   # (#1675: no "Fine": "confetti")
    return prop("shavings_drift", "Shavings in a drift (#1540): pine plane shavings swept or kicked into a heap 8 cm high against a wall or the legs of the work, %.2f by %.2f m, banked to its back; curls of every size piled loose, the long springs a jack plane takes off over its crest, strays round it on the boards. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % (2 * rx, 2 * rz),
                [m], wood="hay")


SAW_HORSE = (0.9, 0.6, 0.5)      # the horse's beam (x), its height, its feet's spread across (z)
RIP_BOARD = (1.8, 0.28, 0.022)   # the board on it: length (along the beam), width, thickness


def saw_horse():
    # Baked (model `saw_horse`): a joiner's saw horse, a coffin board being ripped on it, the saw standing in the kerf.
    L, H, Wd = SAW_HORSE
    bL, bW, bT = RIP_BOARD
    horse = drawn(member("horse", "post", [L + 0.1, H, Wd], [0, H * 0.5, 0], wood="weathered_pine", solid=0.12), "saw_horse", "Legs")
    horse["dress"] = [baked("saw_horse", p) for p in ("Beam", "Dust", "Strip")]
    board = drawn(member("board", "furniture_top", [bL, bT, bW], [0, H + bT * 0.5, 0], wood="weathered_pine"), "saw_horse", "Board")
    board["dress"] = [baked("saw_horse", p) for p in ("Blade", "Grip", "Nuts")]
    return prop("saw_horse", "A saw horse with a board being ripped (#1540; the joiner's horse of the period's manuals): a pine beam on four legs splayed both ways, a coffin board laid along it, a rip kerf run half a metre in from its end and the rip saw standing in it, the sawdust under the cut, the strip ripped off before on the floor. 2 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [horse, board], wood="weathered_pine")


BROOM = (1.05, 14.0)              # the handle's length over the head, the lean off upright (degrees)
BROOM_BOX = (0.32, 1.44, 0.4)     # its bounds, the handle's top at its back (-z: the wall)


def broom():
    # Baked (model `broom`): a sewn broom leant on the wall.
    W, H, D = BROOM_BOX
    m = drawn(member("broom", "post", [W, H, D], [0, H * 0.5, 0], wood="weathered_pine", solid=0.04), "broom", "Straws")
    m["dress"] = [baked("broom", p) for p in ("Twine", "Wire", "Handle")]
    return prop("broom", "A broom leant on the wall (#1540; the factory broom of the 1880s): broomcorn sewn flat in rows of twine, a wire wrap at its neck, on a turned handle, its foot worn on the slant. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [m], wood="weathered_pine")


LITTER = (2.2, 0.5)            # (#1547) the floor's litter between two works: its trail's length (x) and spread
LITTER_BOARD = (1.25, 0.22)    # the board dropped across it: length, width (22 mm)


def floor_litter():
    # Baked (model `floor_litter`): a trail of shavings, offcuts and a dropped board between two of the room's works.
    L, Wd = LITTER
    bL, bW = LITTER_BOARD
    m = drawn(member("board", "furniture_top", [bL, 0.022, bW], [0.12, 0.011, Wd * 0.36], rot=[0, 7.0, 0], wood="weathered_pine"), "floor_litter", "Board")
    m["dress"] = [baked("floor_litter", p) for p in ("Curls", "Offcuts", "Ends", "Nails")]   # (#1675: no "Fine")
    return prop("floor_litter", "The workroom's floor between two works (#1547): a trail of pine shavings %.1f m long carried and kicked from one to the next, thick in its middle and thinning to strays, a coffin board dropped across it, the long wedge offcuts a toe-pincher's tapered sides leave, short ends and a few nails. 1 physics body (the board). Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                [m], wood="weathered_pine")


BENCH_SHELL = (0.64, -0.04, 3.0)   # (#1552) the child's coffin on the bench: its middle (x, z) on the bench's top, its yaw (the bake's)


def coffin_bench():
    # (#1552, Sean's A on U12: "a coffin or its parts ON the bench, as in the target") baked (model `coffin_bench`): a
    # child's toe-pincher glued up on the bench. One body (the bench's work, not a coffin to lift: its walls are its draw).
    xs = [p[0] for p in CHILD_HEX]
    zs = [p[1] for p in CHILD_HEX]
    L, W = max(xs) - min(xs), max(zs) - min(zs)
    m = drawn(member("shell", "post", [L, WALL + CHILD_HEX_H, W], [0, (WALL + CHILD_HEX_H) * 0.5, 0], wood="weathered_pine", solid=0.2),
              "coffin_bench", "Base")
    m["dress"] = [baked("coffin_bench", p) for p in ["Wall%d" % i for i in range(len(CHILD_HEX))] + ["Clamps", "Curls"]]
    return prop("coffin_bench", "A child's coffin glued up on the bench (#1552; the cabinetmaker-undertaker made each to order, Habenstein and Lamers): a toe-pincher %.2f m long in planed pine, its bottom and all six walls on, no lid yet, a handscrew on its head's corner, shavings in it. Placed on the workbench's top (0.86) at its east end. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                [m], wood="weathered_pine", splits_below=0.5)


# --- U22 (#1794, Sean 2026-12-09): each room dressed for what it is ---------------------------------------------------
# The showroom sells: a range from a plain pine box to a fine casket shown open, the catalogue on its stand, his cards on
# the counter, a settee with a side table and its lamp for the families, drapes tied back and the blinds half down. The
# viewing room grieves: the drapes drawn, black crepe over its door, a standing wreath, candles at the coffin's head.
# Refs: Habenstein and Lamers (1955) on the front parlour and the trade's "funeral furnishings" (drapes, candelabra,
# crepe, folding chairs hired out); Crane, Breed & Co.'s and the Cincinnati Coffin Co.'s catalogues (rosewood-finish
# caskets, "extension" bar handles in brass, the trimmings); Godey's and Peterson's on mourning drapery and crepe.
# Soft goods (drapes, crepe, the wreath, the cards) hang on nails, one body each: the cloth is drawn, not a member, so a
# ball goes through it (#1741: every body in the valley counts).
DRAPES = {   # id: (width, drop from the pole to the hem, tied back, its window's width and height); the pole DRAPE_OVER over the
    # window's head, its middle the prop's origin, its back (the wall) on z 0
    "drapes_drawn_wide": (1.8, 2.77, False, 1.52, 2.13),    # the viewing room's street window: to the floor
    "drapes_drawn_short": (1.2, 2.18, False, 0.91, 1.83),   # its yard window, over the mourners' bench: to the bench's seat
    "drapes_tied_wide": (1.8, 2.77, True, 1.52, 2.13),      # the showroom's street window: tied back, the blind a third down
    "drapes_tied_narrow": (1.05, 2.46, True, 0.76, 1.52),   # its alley window, over the settee
}
DRAPE_OVER = 0.2  # the pole over the window opening's head (its casing's head under it)
DRAPE_OFF = 0.1   # the pole's middle this far off the wall (its brackets clear the window's casing, 3 cm proud)
BLIND_DOWN = 0.36   # the showroom's blinds: how far down the window (a share of the drop to the sill)


def _drapes(id_):
    W, drop, tied = DRAPES[id_][:3]
    pole = drawn(member("pole", "trim", [W + 0.08, 0.05, 0.05], [0, 0, DRAPE_OFF], wood="walnut"), "drapes", id_ + "_Pole")
    pole["dress"] = [baked("drapes", id_ + "_Cloth")] + ([baked("drapes", id_ + "_Blind"), baked("drapes", id_ + "_Ties")] if tied else [baked("drapes", id_ + "_Crepe")])
    what = ("tied back to either side with cords and tassels, a black holland roller blind a third down the glass (the shop's 'black blinds half drawn'), so the street sees in"
            if tied else "drawn closed but for a hand's gap, a valance of black crepe along the pole (the house of grief keeps its blinds down while the dead lie in it)")
    look = "dark green wool rep" if tied else "black wool"
    return prop(id_, "Window drapes (#1794; Godey's and Peterson's on parlour drapery, the period's mourning customs): %s on a walnut pole %.2f m wide on two brackets 10 cm off the wall, falling %.2f m, %s. The cloth is drawn, not a member (a ball goes through it). Hung on two nails (at the pole: its brackets carry it to the wall). 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % (look, W, drop, what),
                [pole], wood="walnut", hangs={"nails": [[-W * 0.5 + 0.06, 0.0, DRAPE_OFF], [W * 0.5 - 0.06, 0.0, DRAPE_OFF]]}, drawn_bounds=True)


def drapes_drawn_wide():
    return _drapes("drapes_drawn_wide")


def drapes_drawn_short():
    return _drapes("drapes_drawn_short")


def drapes_tied_wide():
    return _drapes("drapes_tied_wide")


def drapes_tied_narrow():
    return _drapes("drapes_tied_narrow")


SWAG_W = 1.25   # the crepe over the viewing room's door: across the casing's head (0.91 + its casing)


def crepe_swag():
    b = drawn(member("batten", "trim", [SWAG_W, 0.04, 0.02], [0, 0, 0.01], wood="weathered_pine"), "crepe_swag", "Batten")
    b["dress"] = [baked("crepe_swag", p) for p in ("Crepe", "Rosettes")]
    return prop("crepe_swag", "Black crepe over a door (#1794; the house of grief hung crepe on its door and the room the dead lay in, Habenstein and Lamers): mourning crepe swagged across the viewing room's door head on a batten, %.2f m, gathered in a rosette at each corner, two tails falling down the casing's sides. Hung on two nails. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % SWAG_W,
                [b], wood="weathered_pine", hangs={"nails": [[-SWAG_W * 0.5 + 0.08, 0.0, 0.004], [SWAG_W * 0.5 - 0.08, 0.0, 0.004]]}, drawn_bounds=True)


FUNERAL_WREATH = 0.52   # its outer diameter


def funeral_wreath():
    R = FUNERAL_WREATH
    m = drawn(member("wreath", "trim", [R, R, 0.1], [0, -R * 0.5, 0.05], wood="hay"), "funeral_wreath", "Leaves")
    m["dress"] = [baked("funeral_wreath", p) for p in ("Flowers", "Bow")]
    return prop("funeral_wreath", "A funeral wreath (#1794; the florists' 'set pieces' of the 1880s, in a dry town evergreens and immortelles): a ring of cedar and ivy %.2f m across, white everlastings and lilies worked into it, a black crepe bow at its foot with long tails, hung by a cord on a nail. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % R,
                [m], wood="hay", hangs={"nails": [[0.0, 0.0, 0.004]]}, drawn_bounds=True)


CANDLE_STAND = {"h": 1.22, "foot": 0.34, "candle": 0.3}   # the stand to its drip pan, its foot across, the candle's length


def candle_stand():
    h, f, c = CANDLE_STAND["h"], CANDLE_STAND["foot"], CANDLE_STAND["candle"]
    st = drawn(member("stand", "post", [f, h, f], [0, h * 0.5, 0], wood="walnut", solid=0.12), "candle_stand", "Stand")
    st["dress"] = [baked("candle_stand", p) for p in ("Pan", "Candle")]
    return prop("candle_stand", "A floor candlestick (#1794; the undertaker's 'funeral candelabra' hired out with the chairs and drapes, one at each side of the coffin's head): an ebonised turned column %.2f m high on a three-footed base, a brass drip pan and pricket at its top, a white wax candle %.0f cm long burnt down a little, wax run down one side. Its flame and light are the dressing's (`light`, `flame`). 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % (h, c * 100),
                [st], wood="walnut")


SETTEE = (1.36, 0.62, 0.42, 0.98)   # length, depth, the seat's top, the back's top


def settee():
    L, D, sy, by = SETTEE
    frame = drawn(member("frame", "post", [L - 0.06, sy - 0.12, D - 0.08], [0, (sy - 0.12) * 0.5, 0.02], wood="walnut", solid=0.15), "settee", "Frame")
    frame["dress"] = [baked("settee", "Legs")]
    seat = drawn(member("seat", "furniture_top", [L - 0.16, 0.12, D - 0.14], [0, sy - 0.06, 0.04], wood="canvas", solid=0.6), "settee", "Seat")
    seat["dress"] = [baked("settee", "Pads")]   # the arms' padded tops
    fy = sy - 0.12   # the frame's top: the back and the arms stand on it (the seat's top only touched their edges: they fell)
    back = drawn(member("back", "post", [L - 0.1, by - fy, 0.08], [0, (fy + by) * 0.5, -D * 0.5 + 0.06], wood="walnut", solid=0.4), "settee", "Back")
    back["dress"] = [baked("settee", "Crest"), baked("settee", "Buttons")]
    arms = [drawn(member("arm_%s" % n, "post", [0.08, sy + 0.26 - fy, D - 0.1], [s * (L * 0.5 - 0.06), (fy + sy + 0.26) * 0.5, 0.02], wood="walnut", solid=0.4), "settee", "Arm_" + n)
            for s, n in ((-1, "w"), (1, "e"))]
    return prop("settee", "A parlour settee (#1794; the 1870s-80s 'Renaissance Revival' walnut settee of the furniture catalogues, the undertaker's own trade): a walnut frame %.2f m long on turned legs and casters, a seat and a buttoned back in black horsehair cloth, scrolled arms, a carved crest rail; where the families sit to choose. 4 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                [frame, seat, back] + arms, wood="walnut")


CATALOGUE_STAND = (0.52, 1.06, 0.42)   # its desk's width, its top's (high edge's) height, its foot across


def catalogue_stand():
    W, H, F = CATALOGUE_STAND
    m = drawn(member("stand", "post", [W, H, F], [0, H * 0.5, 0], wood="walnut", solid=0.1), "catalogue_stand", "Stand")
    m["dress"] = [baked("catalogue_stand", p) for p in ("Book", "Pages", "Print")]
    return prop("catalogue_stand", "The coffin catalogue on its stand (#1794; Crane, Breed & Co.'s and the Cincinnati Coffin Co.'s illustrated catalogues, from which a family chose what the shop didn't hold): a walnut reading stand %.2f m high on a turned pedestal and three feet, a sloped desk with a ledge, the catalogue open on it, its pages engraved with caskets and their prices. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % H,
                [m], wood="walnut")


def card_case():
    m = drawn(member("case", "post", [0.11, 0.06, 0.075], [0, 0.03, 0], wood="iron", solid=0.4), "card_case", "Case")
    m["dress"] = [baked("card_case", "Cards")]
    return prop("card_case", "His calling cards (#1794): a silver-plated card stand on the order counter, a stack of his black-edged cards in it and a few fanned on the counter before it. 1 physics body. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py.",
                [m], wood="iron")


def casket_open():
    ms, L, W = _coffin_members(RECT, RECT_H, WALNUT, WALNUT_TOP, False, False, 0, "casket_open", "casket_open")
    ms[1]["dress"] = [baked("casket_open", "Handles")]
    return prop("casket_open", "A fine casket shown open (#1794; the catalogues' best, 'rosewood finish, extension bar handles'): the rectangular casket, %.2f m, in polished rosewood (French-polished: a deep red-brown with a soft shine), raised mouldings, three brass bar handles a side, lined in white satin, tufted, the sides shirred and a ruffle over the rim, a frilled pillow; its lid stood off. Nobody in it. 7 physics bodies. Baked (tools/blender/props/undertaker.py). Written by tools/props/undertaker.py." % L,
                ms, wood="walnut", splits_below=0.5)


# --- The cellar's services and the hoist (#1897, Sean: "the drain, vent, water pipe, cellar light, the hoist over the
# trap"; the cellar light is the iron lantern, hung over the table). Period refs: the Renouard manual (1878) on the
# preparing room's water and drainage; hatchway vents and cast floor gratings from the builders' hardware lists of the
# 1880s (Russell and Erwin 1865); the wall jib with its tackle from the warehouse and livery trade.
def floor_drain():
    # A cast-iron grating let into the flags over a dry well (a sump of rubble under the cellar), where the pail is
    # emptied and the floor sluiced to: flush with the flags, its bars across a dark hole.
    S, T = 0.36, 0.014
    g = member("grate", "post", [S, T, S], [0, T * 0.5, 0], wood="iron", look=IRON)
    hole = [box([0, T + 0.0005, 0], [S - 0.06, 0.001, S - 0.06])]
    bars = [box([x, T + 0.002, 0], [0.018, 0.004, S - 0.05]) for x in (-0.11, -0.055, 0.0, 0.055, 0.11)]
    rim = [box([0, T + 0.002, s * (S * 0.5 - 0.02)], [S - 0.02, 0.004, 0.03]) for s in (-1, 1)]
    g["dress"] = [dress(EBONY, hole), dress(IRON, bars + rim)]
    return prop("floor_drain", "The cellar's drain (#1897, Sean): a cast-iron grating 14 in square let into the flags over a dry well of rubble under the floor, by the embalming table's drain end: the pail emptied down it and the floor sluiced to it after each one; its bars across a dark hole, rusted. Flush with the flags (1.4 cm). 1 physics body. Written by tools/props/undertaker.py.",
                [g], wood="iron")


def cellar_vent():
    # A barred opening through the foundation's top course to the yard, a plank frame round it inside and a board
    # shutter hung open on its top edge (shut in a frost): the cellar's air, as the hatchway cellars had.
    W, H, T = 0.56, 0.34, 0.07
    f = member("frame", "trim", [W, H, T], [0, 0, T * 0.5], wood="weathered_pine", look=RAW)
    f["dress"] = [dress(EBONY, [box([0, 0, T + 0.001], [W - 0.12, H - 0.1, 0.002])]),
                  dress(IRON, [box([x, 0, T + 0.006], [0.016, H - 0.1, 0.016]) for x in (-0.15, -0.075, 0.0, 0.075, 0.15)]),
                  dress(RAW, [box([0, H * 0.5 + 0.02, T + 0.09], [W - 0.04, 0.022, 0.2], rot=[-55, 0, 0])]),
                  dress(IRON, [box([s * (W * 0.5 - 0.06), H * 0.5 + 0.015, T + 0.01], [0.04, 0.012, 0.03]) for s in (-1, 1)])]
    return prop("cellar_vent", "The cellar's vent (#1897, Sean): a barred opening through the foundation's top course to the yard, under the sill: a rough plank frame round it on the stone inside, five iron bars across the dark, and a board shutter hung on its top edge on two strap hinges, propped open (shut in a frost). The cellar's air: the period's hatchway cellars had one or two. Hung on two nails into the stone's plugs. 1 physics body. Written by tools/props/undertaker.py.",
                [f], wood="weathered_pine", hangs={"nails": [[-0.22, 0.0, 0.004], [0.22, 0.0, 0.004]]}, drawn_bounds=True)


def water_pipe():
    # A lead service pipe in from the yard's cistern barrel through the foundation, down the stone in iron straps to a
    # brass bib-cock over the flags, a pail's height up: the cellar's water (Renouard: "plenty of water at hand").
    L, R = 1.5, 0.026
    # (its member the pine board the straps are nailed through, flat on the stone: a nail holds only what it goes
    # through, #1794; the pipe drawn on it)
    p = member("board", "trim", [0.1, L, 0.022], [0, 0, 0.011], wood="weathered_pine", look=RAW)
    top = L * 0.5
    p["dress"] = [dress(TIN, [box([0, 0, 0.05], [R, L, R]), box([-0.3, top - 0.013, 0.05], [0.6, R, R]), box([-0.6, top - 0.013, 0.025], [0.04, 0.05, 0.05])]),
                  dress(IRON, [box([0, y, 0.04], [0.05, 0.02, 0.03]) for y in (-0.45, 0.0, 0.45)] + [box([-0.35, top - 0.013, 0.04], [0.02, 0.05, 0.03])]),
                  dress(BRASS, [box([0, -top - 0.01, 0.08], [0.035, 0.035, 0.07]), box([0, -top - 0.04, 0.115], [0.022, 0.05, 0.022]),
                                box([0, -top + 0.03, 0.09], [0.07, 0.014, 0.014])])]
    return prop("water_pipe", "The cellar's water (#1897, Sean; Renouard 1878: water at hand in the preparing room): a lead service pipe in through the foundation from the cistern barrel in the yard, run along under the joists and down the stone in three iron straps to a brass bib-cock with a cross handle, a pail's height over the flags; the straps nailed through a pine board on the stone. Hung on its straps' nails. 1 physics body. Written by tools/props/undertaker.py.",
                [p], wood="weathered_pine", hangs={"nails": [[0, -0.45, 0.004], [0, 0.45, 0.004]]}, drawn_bounds=True)


HOIST = {"reach": 1.42, "post": 1.0, "arm_y": 0.42}


def trap_hoist():
    # A wall jib over the cellar trap: an oak post bolted to the partition's studs, an arm out over the trap's middle on a
    # knee brace, an iron sheave block at its end; the fall rope run back along the arm and made off on a cleat on the post,
    # coiled there (nothing hangs in the way until it is let down through the trap to the coffin's slings).
    R, P, Y = HOIST["reach"], HOIST["post"], HOIST["arm_y"]
    post = member("post", "post", [0.12, P, 0.1], [0, 0, 0.05], wood="oak", look=OAK)
    arm = member("arm", "trim", [0.1, 0.14, R], [0, Y, 0.1 + R * 0.5], wood="oak", look=OAK)
    arm["dress"] = [dress(OAK, [stick([0, -P * 0.5 + 0.08, 0.1], [0, Y - 0.07, 0.1 + R * 0.55], 0.08)]),
                    dress(IRON, [box([0, Y - 0.07 - 0.09, R + 0.03], [0.06, 0.18, 0.12]),       # the block's cheeks
                                 box([0, Y - 0.07 - 0.21, R + 0.03], [0.02, 0.07, 0.04]),      # its hook
                                 box([0, Y + 0.075, R + 0.03], [0.12, 0.01, 0.06]),            # the strap over the arm
                                 box([0, -0.15, 0.13], [0.03, 0.12, 0.05])]),                   # the cleat
                    dress("prop:burlap", [stick([0, Y - 0.2, R + 0.06], [0, Y - 0.09, 0.2], 0.02),    # the fall run back under the arm
                                          stick([0, Y - 0.09, 0.2], [0, -0.15, 0.17], 0.02),
                                          box([0, -0.3, 0.16], [0.2, 0.22, 0.06])])]               # coiled on the cleat
    return prop("trap_hoist", "The hoist over the cellar trap (#1897, Sean): a wall jib, as the livery's and the store's: an oak post bolted to the partition's studs, its arm 1.4 m out over the trap's middle on a knee brace, an iron sheave block hung from a strap at its end, the fall made off on a cleat on the post and coiled there: let down through the trap to a coffin's slings and hauled up hand over hand. 2 physics bodies. Hung on its bolts (two nails). Written by tools/props/undertaker.py.",
                [post, arm], wood="oak", hangs={"nails": [[0, -0.35, 0.004], [0, 0.35, 0.004]]}, drawn_bounds=True)


def plank_slide():
    # Two 12 ft planks cleated a board's width apart: laid down the bulkhead's steps for a body on its board to be slid
    # down to the cellar (#1897, Sean's B2), stowed flat in the yard by the areaway between times.
    L, Wd, T, gap = 3.0, 0.25, 0.045, 0.3
    ms = []
    # (the cleats under, on the ground: the planks rest on them)
    for k, x in enumerate((-1.3, 0.0, 1.3)):
        ms.append(member("cleat%d" % k, "post", [0.08, 0.03, gap + 2 * Wd], [x, 0.015, 0], wood="weathered_pine", look=RAW))
    for s, n in ((-1, "a"), (1, "b")):
        ms.append(member("plank_" + n, "furniture_top", [L, T, Wd], [0, 0.03 + T * 0.5, s * (gap * 0.5 + Wd * 0.5)], wood="weathered_pine", look=RAW))
    return prop("plank_slide", "The plank slide (#1897, Sean's B2: the body from the hearse straight down the bulkhead to the embalming table): two 12 ft pine planks, 10 in by 2, cleated a board's width apart on three cross cleats under them, worn smooth on top where the boards run; laid down the areaway's steps when a body comes, and stowed flat in the yard beside it between times. 5 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="weathered_pine")


# --- Coffins stood up (#1897): the window's three (Sean, #1864: "the upright coffins") built standing on their feet, so
# their footing is their foot end: a closed coffin tilted up by its dressing kept its feet on its bottom board, its weight
# off them, and went over as the building settled. The same members and baked parts turned as one (+x, the foot, down).
def _rot_yxz(deg):
    """Godot's Basis.from_euler (YXZ: Ry * Rx * Rz), degrees."""
    x, y, z = (math.radians(v) for v in deg)
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    Ry = [[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]
    Rx = [[1, 0, 0], [0, cx, -sx], [0, sx, cx]]
    Rz = [[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]
    return _mm(_mm(Ry, Rx), Rz)


def _mm(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]


def _mv(a, v):
    return [sum(a[i][k] * v[k] for k in range(3)) for i in range(3)]


def _euler_yxz(m):
    """The YXZ Euler angles (degrees) of rotation `m`, as Godot's Basis.get_euler (checked by recomposing)."""
    sx = max(-1.0, min(1.0, -m[1][2]))
    x = math.asin(sx)
    if abs(sx) < 0.9999:
        y = math.atan2(m[0][2], m[2][2])
        z = math.atan2(m[1][0], m[1][1])
    else:
        y = math.atan2(-m[2][0], m[0][0])
        z = 0.0
    e = [math.degrees(x), math.degrees(y), math.degrees(z)]
    back = _rot_yxz(e)
    assert all(abs(back[i][j] - m[i][j]) < 1e-6 for i in range(3) for j in range(3)), (m, e)
    return e


def stood_up(make, new_id, doc):
    """`make`'s prop turned about its z so its +x end (the foot) is down, lifted to stand on it."""
    d = make()
    R = [[0, 1, 0], [-1, 0, 0], [0, 0, 1]]   # +x -> -y, +y -> +x: the foot down, the lid to +x
    lo = INF = float("inf")
    for m in d["members"]:
        B = _mm(R, _rot_yxz(m.get("rot", [0, 0, 0])))
        h = [v * 0.5 for v in m["size"]]
        c = _mv(R, m["at"])
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    lo = min(lo, c[1] + _mv(B, [h[0] * sx, h[1] * sy, h[2] * sz])[1])
    lift = -lo + 0.002
    for m in d["members"]:
        B = _mm(R, _rot_yxz(m.get("rot", [0, 0, 0])))
        c = _mv(R, m["at"])
        m["at"] = r([c[0], c[1] + lift, c[2]])
        m["rot"] = r(_euler_yxz(B))
        for dr in [m.get("draw")] + [x.get("draw") for x in m.get("dress", [])]:
            if not dr or dr.get("shape") not in ("mesh", "lathe", "sweep"):
                assert not dr or dr.get("shape") in ("profile", "panel", "cut", "disc"), dr
                continue
            D = _mm(R, _rot_yxz(dr.get("rot", [0, 0, 0])))
            a = _mv(R, dr.get("at", [0, 0, 0]))
            dr["rot"] = r(_euler_yxz(D))
            dr["at"] = r([a[0], a[1] + lift, a[2]])
    # Its footing (#1897): what now stands on the floor (the foot board, the edges of the bottom, sides and lid) is a post,
    # the ground's; the rest (the head board, the head's sides) frame resting on them. As made, the bottom was the post
    # and the walls stood on it: turned, nothing held the bottom up and the walls had nothing beneath them.
    for m in d["members"]:
        B = _rot_yxz(m["rot"])
        h = [v * 0.5 for v in m["size"]]
        bottom = min(m["at"][1] + _mv(B, [h[0] * sx, h[1] * sy, h[2] * sz])[1] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1))
        m["kind"] = "post" if bottom < 0.015 else "furniture_frame"
    d["id"] = new_id
    d["_doc"] = doc + " " + d["_doc"]
    return d


def coffin_hex_upright():
    return stood_up(coffin_hex, "coffin_hex_upright", "Stood up on its foot for the window (#1897; Sean, #1864), its lid to the street:")


def coffin_rect_upright():
    return stood_up(coffin_rect, "coffin_rect_upright", "Stood up on its foot for the window (#1897; Sean, #1864), its lid to the street:")


def coffin_pine_upright():
    return stood_up(coffin_pine, "coffin_pine_upright", "Stood up on its foot for the window (#1897; Sean, #1864), its lid to the street:")


def trap_irons():
    # The trap's ironwork (#1897; the first blind walk read the shut trap as a gap in the floor): two strap hinges from its
    # hinged side across each leaf, and a drop ring in a plate at the other: laid on the leaves, flush.
    L, Wd = 2.3, 0.84   # the trap: 2.3 along its leaves' joint (x here), 0.84 across (z)
    T = 0.006
    plate = member("plate", "post", [0.1, T, 0.1], [0, T * 0.5, -Wd * 0.5 + 0.11], wood="iron", look=IRON)
    plate["dress"] = [dress(IRON, [stick([-0.045, T + 0.006, -Wd * 0.5 + 0.075], [0.045, T + 0.006, -Wd * 0.5 + 0.075], 0.012),
                                   stick([-0.045, T + 0.006, -Wd * 0.5 + 0.075], [0, T + 0.006, -Wd * 0.5 + 0.02], 0.012),
                                   stick([0.045, T + 0.006, -Wd * 0.5 + 0.075], [0, T + 0.006, -Wd * 0.5 + 0.02], 0.012)])]
    ms = [plate]
    for k, x in enumerate((-L * 0.5 + 0.2, -0.2, 0.2, L * 0.5 - 0.2)):
        ms.append(member("strap%d" % k, "post", [0.045, T, 0.4], [x, T * 0.5, Wd * 0.5 - 0.2], wood="iron", look=IRON))
    return prop("trap_irons", "The body room's trap's irons (#1897): four strap hinges, a pair a leaf, from its hinged side 0.4 m across the leaves, and a drop ring in a plate at the other side where the leaves meet, black iron, worn bright where hands and boots go. Laid flush on the shut leaves (6 mm). 5 physics bodies. Written by tools/props/undertaker.py.",
                ms, wood="iron")


BATCH_U23 = [trap_irons, floor_drain, cellar_vent, water_pipe, trap_hoist, plank_slide, coffin_hex_upright, coffin_rect_upright, coffin_pine_upright]


BATCH_U22 = [drapes_drawn_wide, drapes_drawn_short, drapes_tied_wide, drapes_tied_narrow, crepe_swag, funeral_wreath, candle_stand,
             settee, catalogue_stand, card_case, casket_open]


BATCH_U13 = [coffin_bench]


BATCH_U18 = [crape_mirror]


BATCH_U12 = [floor_litter]


BATCH_U11 = [shavings_drift, saw_horse, broom]


BATCH_U10 = [coffin_carcass]


BATCH_U7 = [price_board, handle_board, linen_pile, coffin_half, clamp_rack, boards_leaning]


BATCH_U6 = [ice_tools, melt_sawdust, shavings, lids_leaning, linen_shelf, flower_stand, mourning_card]


BATCH_U1 = [trestles_short, sawdust_wet, sawdust_pale, rags, mop_pail, coffin_hex, coffin_hex_open, coffin_lid, coffin_rect, coffin_child, coffin_pine, trestles, bier, workbench, tool_rack, glue_pot,
            plank_stack, embalming_table, zinc_pail, cooling_board, sheeted_board, embalming_pump, carboy, fluids_shelf,
            shroud_shelf, ice_bin, corpse_cooler, coffin_rack, safety_coffin, posing_stand, posing_chair, hair_wreath,
            iron_lantern, hearse, harness_rack]


def main():
    only = None
    for a in sys.argv[1:]:
        if a.startswith("--only="):
            only = a.split("=", 1)[1].split(",")
    for make in BATCH_U1 + BATCH_U6 + BATCH_U7 + BATCH_U10 + BATCH_U11 + BATCH_U12 + BATCH_U13 + BATCH_U18 + BATCH_U22 + BATCH_U23:
        if only and make.__name__ not in only:
            continue
        d = make()
        d["factory"] = "tools/props/undertaker.py"
        path = os.path.join(KIT, d["id"] + ".json")
        with open(path, "w") as f:
            json.dump(d, f, indent=2)
            f.write("\n")
        print("wrote", os.path.relpath(path, ROOT), "(%d members)" % len(d.get("members", [])))


if __name__ == "__main__":
    main()
