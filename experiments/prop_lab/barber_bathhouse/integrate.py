#!/usr/bin/env python3
"""ChatGPT's barber & bathhouse props brought into the kit, the ones the review passed (#2047).

    python3 experiments/prop_lab/barber_bathhouse/integrate.py [--ref=277e51d6] [--check]

Reads ChatGPT's hand-over straight from git (`--ref`: the one commit on `art/barber-bathhouse-1882`,
2026-12-18; its .blend sources, LODs, previews and picture inserts stay there, not in main) and writes,
for each prop in PROPS:
- `assets/props/models/<id>.glb`: ChatGPT's LOD0 GLB with its embedded maps taken out (the images point
  at `<id>_albedo.png` / `_orm.png` beside it, which `PropModels.pbr` reads; the GLB keeps only geometry),
  and the two maps copied as delivered. `<id>` is our kit id; `src` is ChatGPT's folder name.
- `assets/props/kit/<id>.json`: one member per named mesh in the GLB, its box the mesh's bounds (prop
  space), drawn from its own mesh (`"draw": {"shape": "mesh"}`), its grain the box's long axis (as
  WoodFracture reads it; the check below fails where ChatGPT's `Grain_` tag disagrees), and a `role`
  (#2036, mending: base, post, leg, seat, top, rail, panel, frame, stave, fitting, glass, sheet) for the
  make-do recipes; small metal or paper parts ride a member as `dress`.

`--check` writes nothing and fails if a kit file or model differs from what this would write.
The barber's clock (The Lark, `barber_clock`) came in already wired by ChatGPT; only its maps are
rewritten here (the GLB stripped like the rest); its kit file is kept as delivered plus its `_doc`.
"""
import argparse
import io
import json
import math
import pathlib
import struct
import subprocess
import sys

GAME = pathlib.Path(__file__).resolve().parents[3]
MODELS = GAME / "assets/props/models"
KIT = GAME / "assets/props/kit"
SRC_DIR = "experiments/prop_lab/barber_bathhouse"
MADE = "made by ChatGPT, 2026-12-18 (original work, no third-party assets; its README and sources on branch art/barber-bathhouse-1882), reviewed and brought in by #2047"

# Per prop: ChatGPT's folder, kit fields, and per mesh: (kind, role, extra). A mesh not listed is dress on
# the member named by DRESS_ON. "wood" on a member overrides the prop's.
PROPS = {
    "barber_pole": {
        "src": "barber_pole",
        "doc": "The barber's pole at the street edge (lot 13's walk, the barber's plan): a turned pine pole 6 in across in spiral red and white on a box base 18 in square, a gilt-ochre ball on top, 7 ft (Kochs 1884, 1888). Three seasons of sun: stripes chalky on the south side, the base chipped low, the ball crazed. Three members, each a turned or boxed pine piece splitting along its length (WoodFracture): a shot holes it, a kick cracks it, a wagon or a man thrown on it breaks the pole off its base. Stands free (period poles did). Its pine is paint over weathered pine.",
        "wood": "weathered_pine",
        "fixture": False,
        "members": {
            "base": ("post", "base", {"solid": 0.6}),
            "pole": ("post", "post", {"blow_span": 1.2}),
            "ball": ("post", "top", {}),
        },
    },
    "cold_water_tank": {
        "src": "cold_water_tank",
        "doc": "The bath-house's cold-water tank (the barber's plan, heater room; the water wagon fills it): 28 pine staves 1.2 m high in iron hoops, a board bottom and a loose board lid, a brass cock near its foot (Kochs 1884). The staves dark and swollen, lime at the waterline, rust under each hoop. Each stave its own member (as the kit barrel's), cracking along its length; holes leak by Torricelli (PropContents: straight sides, about 790 l to the lid's underside; filled to 600 l).",
        "wood": "weathered_pine",
        "fixture": False,
        "members": {**{f"stave_{i:02d}": ("post", "stave", {}) for i in range(1, 29)},
                    "bottom": ("furniture_top", "base", {}),
                    "lid": ("furniture_top", "top", {})},
        # Iron bands and the cock ride the bottom and a stave (a hollow member's box weighs a fifth as char).
        "dress_on": {"hoops": "bottom", "cock": "stave_18"},
        "extra": {"holds": {"_doc": "Its inside (PropContents): the staves' inner radius (0.47 m, straight) from the bottom board's top to the lid's underside.", "from": 0.047, "to": 1.199, "radius": [0.47, 0.47]},
                  "contents": {"liquid": "water", "litres": 600.0}},
    },
    "bath_tub": {
        "src": "bath_tub",
        "doc": "A bath-room tub (the barber's plan, bath rooms 1 and 2): a sheet-copper liner in a plain oiled pine case 168 x 61 x 48 cm, a nickel cock at its foot (Kochs 1884, 1888). The pine darkened and water-stained at the floor and rim, the copper dull brown with green at the seams. Its four sides and rim pine boards (cracking along their length); the copper liner drawn on the rim (a dress layer: copper doesn't crack). It holds water (PropContents reads a cask's round: the round whose area is the liner's 1.59 x 0.54 m, so it holds what the liner does, ~350 l to the rim; a bath's 150 l in it); a ball under the level leaks.",
        "wood": "framing",
        "fixture": False,
        "members": {
            "side_front": ("sill", "panel", {}),
            "side_back": ("sill", "panel", {}),
            "end_head": ("sill", "panel", {}),
            "end_foot": ("sill", "panel", {}),
            "rim": ("furniture_top", "rail", {}),
        },
        "dress_on": {"liner": "rim", "cock": "end_foot"},
        "extra": {"holds": {"_doc": "Its inside: from the liner's floor to the rim, the round whose area is the liner's (1.59 x 0.535 m).", "from": 0.03, "to": 0.45, "radius": [0.52, 0.52]},
                  "contents": {"liquid": "water", "litres": 150.0}},
    },
    "bath_heater": {
        "src": "bath_heater",
        "doc": "The bath-house heater (the barber's plan, heater room): a cast-iron firebox for two tubs under a galvanised hot-water tank 5 ft long on iron ring stands, its pipes and brass cocks (Kochs 1884, 1888). Soot and rust at the fire door and joints, the tank's spangle dulled with lime streaks. All iron: knocked, tipped and thrown, never cracked; three members (the firebox with its door and pipes, and the two ring stands, the tank drawn on the left one). Its tank holds no water in the game yet and its firebox is cold (a `stove` and `holds` for a lying tank are follow-ups).",
        "wood": "iron",
        "fixture": False,
        "members": {
            "heater": ("post", "base", {"solid": 0.1}),
            "stand_l": ("post", "leg", {"solid": 0.05}),
            "stand_r": ("post", "leg", {"solid": 0.05}),
        },
        # The fire door and pipes on the heater, the tank on its stands (iron never cracks; a hollow member's
        # box would weigh a fifth of solid iron as char).
        "dress_on": {"fire_door": "heater", "pipes": "heater", "tank": "stand_l"},
    },
    "barber_prices": {
        "src": "price_board",
        "doc": "The barber's price card on the shop's wall (the plan's `prices`: shave 10 cents, bath 25 cents): gilt letters on a green painted board in a thin walnut frame, 36 x 19 cm, hung by two nails. The kit's `price_board` (the undertaker's standing board) is another thing; this one is the barber's own. Its frame four walnut pieces and the board pine (each cracking along its length); it falls when a nail's board goes.",
        "wood": "walnut",
        "fixture": False,
        "hangs": [[0.176, 0.093, 0.004], [-0.176, 0.093, 0.004]],
        "members": {
            "board": ("board", "panel", {"wood": "sign"}),
            "top": ("furniture_frame", "frame", {}),
            "right": ("furniture_frame", "frame", {}),
            "bottom": ("furniture_frame", "frame", {}),
            "left": ("furniture_frame", "frame", {}),
        },
        "dress_on": {"pin_1": "top", "pin_2": "top", "pin_3": "bottom", "pin_4": "bottom"},
    },
}

PRINT_DOC = {
    "mountain_print": "A chromolithograph of the Colorado high country (a made-up scene) in a walnut frame, 95 x 62 cm",
    "mule_print": "A comic print of a mule eating a garden's flowers, a farmer behind (a made-up scene) in a walnut frame, 50 x 39 cm",
    "railway_photo": "A photograph of a narrow-gauge train on a trestle (a made-up crossing) in a walnut frame, 74 x 62 cm",
    "river_bather": "A sepia print of a woman bathing at a river's edge, seen from behind (a made-up picture, the barber-shop kind) in a walnut frame, 31 x 39 cm",
}
for _id, _what in PRINT_DOC.items():
    PROPS[_id] = {
        "src": _id,
        "doc": f"{_what}, for the barber's waiting wall (ChatGPT's own addition to the barber's plan). Four frame pieces, the backing board and the print, hung by two nails over its top corners; it falls when a nail's board goes or the frame's top is shot through, and burns, the print first (the kit's `framed_painting`'s rules).",
        "wood": "walnut",
        "fixture": False,
        "members": {
            "top": ("post", "frame", {}),
            "right": ("furniture_frame", "frame", {}),
            "bottom": ("furniture_top", "frame", {}),
            "left": ("furniture_frame", "frame", {}),
            "back": ("board", "panel", {"wood": "framing"}),
            "sheet": ("trim", "sheet", {"wood": "paper"}),
        },
        "dress_on": {"pin_1": "top", "pin_2": "top", "pin_3": "bottom", "pin_4": "bottom"},
        "hang_from": ("pin_1", "pin_2"),
    }

# Hand-held things: one rigid prop each (LooseProp or GlassProp, drawn from the GLB).
LOOSE = {
    "razor": {
        "src": "razor",
        "doc": "A straight razor (the barber's plan: four on the cases' marble), a hollow-ground steel blade 6/8 in in horn scales, 17 cm closed (Kochs 1884, Ward 1878). A loose rigid prop (LooseProp): knocked about, a ball nicks it; it doesn't break or burn. Shown closed (the blade's fold is a follow-up).",
        "kind": "loose", "size": [0.167, 0.023, 0.013], "mass": 0.06, "wall": 0.004, "breaks_at": 30.0,
        "shatters_kpa": 1e9, "dent": {"radius": 0.004, "shot": 0.0, "kick": 0.0, "fall": 0.0},
    },
    "hone": {
        "src": "hone",
        "doc": "A green water hone 8 1/4 in long in an oiled wooden box (the barber's plan, on the first case's marble; Kochs 1884), dished in the middle, the box stained dark. A loose rigid prop (LooseProp): knocked about and off the marble; stone doesn't dent.",
        "kind": "loose", "size": [0.21, 0.03, 0.05], "mass": 0.45, "wall": 0.02, "breaks_at": 30.0,
        "shatters_kpa": 1e9, "dent": {"radius": 0.004, "shot": 0.0, "kick": 0.0, "fall": 0.0},
    },
    "shaving_mug": {
        "src": "shaving_mug",
        "doc": "A regular's own shaving mug (the barber's plan: 16 in the mug case, 2 on the marble): white ironstone with a gilt band, a cake of soap inside (Kochs 1884). China that shatters (GlassProp): dropped from the marble or kicked (2.5 m/s), at ~25 kPa, or shot. One atlas for every copy (the names in gold per man are a follow-up).",
        "kind": "shatters", "size": [0.096, 0.09, 0.136], "mass": 0.35, "wall": 0.005, "glass": ["cup"],
        "whole": [["soap"]], "shards": 6, "piece_mass": 0.05, "breaks_at": 2.5, "shatters_kpa": 25,
        "heat_seconds": 1e9, "cut_area": 0.01,
    },
    "strop": {
        "src": "strop",
        "doc": "A swing strop (the barber's plan: one on each chair's back), Russia leather and canvas on a brass swivel with a leather handle, 69 cm (Kochs 1884, Ward 1878); the leather glassy and dark where the razor runs. A loose rigid prop (LooseProp) for now: it doesn't hang or swing (a cloth strop is a follow-up).",
        "kind": "loose", "size": [0.058, 0.69, 0.019], "mass": 0.25, "wall": 0.004, "breaks_at": 30.0,
        "shatters_kpa": 1e9, "dent": {"radius": 0.004, "shot": 0.0, "kick": 0.0, "fall": 0.0},
    },
}

LONG = "XYZ"


def git_bytes(ref: str, path: str) -> bytes:
    return subprocess.run(["git", "-C", str(GAME), "show", f"{ref}:{path}"], check=True, capture_output=True).stdout


def read_glb(b: bytes):
    assert b[:4] == b"glTF"
    jlen, jtype = struct.unpack("<II", b[12:20])
    j = json.loads(b[20:20 + jlen])
    blen = struct.unpack("<I", b[20 + jlen:24 + jlen])[0]
    return j, b[28 + jlen:28 + jlen + blen]


def strip_images(b: bytes, kid: str) -> bytes:
    """The GLB without its embedded images (they point at <kid>_albedo.png / _orm.png beside it)."""
    j, binbuf = read_glb(b)
    image_views = {img["bufferView"] for img in j.get("images", []) if "bufferView" in img}
    out = io.BytesIO()
    remap = {}
    for i, v in enumerate(j["bufferViews"]):
        if i in image_views:
            continue
        off = out.tell()
        out.write(binbuf[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])
        out.write(b"\0" * (-out.tell() % 4))
        nv = dict(v, byteOffset=off)
        remap[i] = len(remap)
        j.setdefault("_views", []).append(nv)
    j["bufferViews"] = j.pop("_views")
    for a in j["accessors"]:
        if "bufferView" in a:
            a["bufferView"] = remap[a["bufferView"]]
    for img in j.get("images", []):
        name = img.get("name", "")
        kind = "orm" if name.endswith("orm") else "albedo"
        img.pop("bufferView", None)
        img["uri"] = f"{kid}_{kind}.png"
        img["name"] = f"{kid}_{kind}"
    data = out.getvalue()
    j["buffers"] = [{"byteLength": len(data)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    total = 12 + 8 + len(js) + 8 + len(data)
    return (struct.pack("<III", 0x46546C67, 2, total) + struct.pack("<II", len(js), 0x4E4F534A) + js
            + struct.pack("<II", len(data), 0x004E4942) + data)


def mesh_boxes(j) -> dict:
    """Each named mesh node's box in prop space: {name: (size, centre, grain tag)}."""
    out = {}
    for n in j["nodes"]:
        if "mesh" not in n:
            continue
        assert "rotation" not in n and "scale" not in n, n.get("name")
        lo, hi = [1e9] * 3, [-1e9] * 3
        for pr in j["meshes"][n["mesh"]]["primitives"]:
            a = j["accessors"][pr["attributes"]["POSITION"]]
            lo = [min(lo[k], a["min"][k]) for k in range(3)]
            hi = [max(hi[k], a["max"][k]) for k in range(3)]
        t = n.get("translation", [0, 0, 0])
        size = [round(hi[k] - lo[k], 4) for k in range(3)]
        at = [round((hi[k] + lo[k]) / 2 + t[k], 4) for k in range(3)]
        out[n["name"]] = (size, at, n.get("extras", {}).get("grain_axis"))
    return out


def positions(j, binbuf, node) -> list:
    """A mesh node's vertices in prop space (float32 POSITION, no rotation or scale on the node)."""
    out = []
    t = node.get("translation", [0, 0, 0])
    for pr in j["meshes"][node["mesh"]]["primitives"]:
        a = j["accessors"][pr["attributes"]["POSITION"]]
        v = j["bufferViews"][a["bufferView"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = v.get("byteStride", 12)
        for i in range(a["count"]):
            x, y, z = struct.unpack_from("<fff", binbuf, off + i * stride)
            out.append((x + t[0], y + t[1], z + t[2]))
    return out


def stave_box(verts: list):
    """A curved stave's own box: turned about Y to face out from the middle (its width across, its
    thickness radial), so a ball meets its real 3-4 cm of pine, not the bounding box's 13 cm."""
    cx = sum(v[0] for v in verts) / len(verts)
    cz = sum(v[2] for v in verts) / len(verts)
    yaw = math.atan2(cx, cz)  # the member's +Z points out
    c, s_ = math.cos(yaw), math.sin(yaw)
    loc = [(c * v[0] - s_ * v[2], v[1], s_ * v[0] + c * v[2]) for v in verts]  # rotate by -yaw
    lo = [min(v[k] for v in loc) for k in range(3)]
    hi = [max(v[k] for v in loc) for k in range(3)]
    mid = [(lo[k] + hi[k]) / 2 for k in range(3)]
    at = [c * mid[0] + s_ * mid[2], mid[1], -s_ * mid[0] + c * mid[2]]
    return [round(hi[k] - lo[k], 4) for k in range(3)], [round(x, 4) for x in at], round(math.degrees(yaw), 3)


def draw(kid: str, part: str) -> dict:
    return {"shape": "mesh", "model": kid, "part": part}


def kit_members(kid: str, spec: dict, boxes: dict, faults: list) -> list:
    members, by_id = [], {}
    for part, (kind, role, extra) in spec["members"].items():
        size, at, grain = boxes[part]
        rot = None
        if role == "stave" and "verts" in spec:
            size, at, yaw = stave_box(spec["verts"][part])
            rot = [0, yaw, 0]
        long_axis = LONG[max(range(3), key=lambda k: size[k])]
        wood = extra.get("wood", spec["wood"])
        if grain and grain != long_axis and wood not in ("iron", "paper", "glass"):
            faults.append(f"{kid}/{part}: ChatGPT's grain {grain}, its box's long axis {long_axis}")
        m = {"id": part, "kind": kind, "role": role, "size": size, "at": at}
        if rot:
            m["rot"] = rot
        m["draw"] = draw(kid, part)
        m.update({k: v for k, v in extra.items()})
        members.append(m)
        by_id[part] = m
    for part, on in spec.get("dress_on", {}).items():
        by_id[on].setdefault("dress", []).append({"look": f"pbr:{kid}", "draw": draw(kid, part)})
    missing = set(boxes) - set(spec["members"]) - set(spec.get("dress_on", {}))
    if missing:
        faults.append(f"{kid}: meshes not placed {sorted(missing)}")
    return members


def kit_file(kid: str, spec: dict, boxes: dict, faults: list) -> dict:
    d = {"_doc": f"{spec['doc']} {MADE}; written by experiments/prop_lab/barber_bathhouse/integrate.py from ChatGPT's `{spec['src']}`. Each member drawn from its named mesh in assets/props/models/{kid}.glb (prop space, +Z front, origin on the floor at the base's middle, or a wall piece's back middle), on its own atlas (pbr:{kid}); each has a `role` for mending (#2036).",
         "id": kid, "kind": "members", "in_game": True,
         "fixture": True}  # new to the game: it replaces no drawn prop (PropKit)
    if spec.get("fixture"):
        d["fixture"] = True
    d.update({"wood": spec["wood"], "look": f"pbr:{kid}", "drawn_bounds": True, "splits_below": 0.4, "blow_wood_share": 0.5})
    if "hang_from" in spec:
        a, b = (boxes[p][1] for p in spec["hang_from"])
        d["hangs"] = {"nails": [[a[0], a[1], 0.004], [b[0], b[1], 0.004]]}
    elif "hangs" in spec:
        d["hangs"] = {"nails": spec["hangs"]}
    d.update(spec.get("extra", {}))
    d["members"] = kit_members(kid, spec, boxes, faults)
    return d


def loose_file(kid: str, spec: dict, boxes: dict) -> dict:
    d = {"_doc": f"{spec['doc']} {MADE}; written by experiments/prop_lab/barber_bathhouse/integrate.py. Drawn from assets/props/models/{kid}.glb on its own atlas (pbr:{kid}).",
         "id": kid, "kind": spec["kind"], "in_game": True, "model": f"glb:{kid}",
         "looks": {p: f"pbr:{kid}" for p in boxes}}
    d.update({k: v for k, v in spec.items() if k not in ("src", "doc", "kind")})
    return d


def outputs(ref: str):
    """Every file this writes: {path: bytes}, and the faults found."""
    files, faults = {}, []
    todo = [(k, s, kit_file) for k, s in PROPS.items()] + [(k, s, loose_file) for k, s in LOOSE.items()] + [("barber_clock", {"src": "barber_clock"}, None)]
    for kid, spec, make in todo:
        src = spec["src"]
        if kid == "barber_clock":
            glb = git_bytes(ref, "assets/props/models/barber_clock.glb")
        else:
            glb = git_bytes(ref, f"{SRC_DIR}/{src}/{src}.glb")
        j, binbuf = read_glb(glb)
        files[MODELS / f"{kid}.glb"] = strip_images(glb, kid)
        for m in ("albedo", "orm"):
            files[MODELS / f"{kid}_{m}.png"] = git_bytes(ref, f"{SRC_DIR}/{src}/{src}_{m}.png")
        if make is None:
            continue
        boxes = mesh_boxes(j)
        spec = dict(spec, verts={n["name"]: positions(j, binbuf, n) for n in j["nodes"] if "mesh" in n and n["name"].startswith("stave")})
        d = make(kid, spec, boxes, faults) if make is kit_file else make(kid, spec, boxes)
        files[KIT / f"{kid}.json"] = (json.dumps(d, indent=2) + "\n").encode()
    return files, faults


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", default="277e51d6")
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    files, faults = outputs(a.ref)
    for f in faults:
        print("grain note:", f)
    stale = [p for p, b in files.items() if not p.exists() or p.read_bytes() != b]
    if a.check:
        for p in stale:
            print("stale:", p.relative_to(GAME))
        return 1 if stale else 0
    for p in stale:
        p.write_bytes(files[p])
        print("wrote", p.relative_to(GAME))
    return 0


if __name__ == "__main__":
    sys.exit(main())
