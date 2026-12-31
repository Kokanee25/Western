#!/usr/bin/env python3
"""ChatGPT's extras for the Salt Creek Hotel brought into the kit, the ones the review passed (#2178).

    git fetch origin 'refs/heads/chatgpt/hotel-day*:refs/remotes/origin/chatgpt/hotel-day*'
    python3 experiments/prop_lab/hotel_extras/integrate.py [--check]

Reads each prop straight from ChatGPT's branch (REFS: the commit reviewed; the .blend sources, LODs, normal maps and
previews stay there) and writes, for each prop in props.py:
- `assets/props/models/<id>.glb`: its LOD0 with the images and the Grain_ empties taken out (and, where the table says,
  its origin moved, a part renamed, or only some of its parts kept);
- `<id>_albedo.png` and `<id>_orm.png` at the size the game draws (1024 px; 512 for what's under 0.6 m), VRAM-compressed: 51 props'
  maps have to fit the valley's memory and the repo; the full-size ones stay on ChatGPT's branches;
- `assets/props/kit/<id>.json`: its kind (`breaks_as`: structure, simple body or dressing; docs/briefs/chatgpt-assets.md), its members
  with their roles (#2036), each drawn from one mesh with its small fittings in it, each member's kind found here on the support ladder (`ladder`), `solid` from the mesh's volume.

`--check` writes nothing and fails if a file differs from what this would write.
"""
import argparse
import io
import json
import pathlib
import re
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "barber_bathhouse")]
import importlib.util  # noqa: E402

import numpy as np
from PIL import Image  # noqa: E402

_s = importlib.util.spec_from_file_location("barber_integrate", HERE.parent / "barber_bathhouse" / "integrate.py")
barber = importlib.util.module_from_spec(_s)
_s.loader.exec_module(barber)
from props import PROPS  # noqa: E402

GAME = HERE.parents[2]
KIT, MODELS = GAME / "assets/props/kit", GAME / "assets/props/models"

# The commit reviewed on each day's branch (chatgpt/hotel-day<N>).
REFS = json.loads((HERE / "refs.json").read_text())  # ("fix:<id>": the second making, on chatgpt/hotel-fix-<id>)
MADE = ("Made by ChatGPT, 2026-12 (original work, no third-party assets; its README and sources on branch chatgpt/hotel-day%s), "
        "reviewed and brought in by #2178; written by experiments/prop_lab/hotel_extras/integrate.py.")
LADDER = ("sill", "post", "furniture_frame", "furniture_top", "trim")
TOUCH = 0.012  # a support's boxes meet within this (Structure.CONTACT_EPSILON)


def repack(b: bytes, kid: str, keep=None, shift=(0, 0, 0), rename=None, lay=False, fuse=None) -> bytes:
    """The GLB with only its mesh nodes (those `keep` matches), moved by `shift` (and laid on its back, its front up, by `lay`), its images beside it; those `fuse` gives one name are
    one mesh of that name."""
    j, buf = barber.read_glb(b)
    rename = rename or {}
    out, views, accs = bytearray(), [], []

    def accessor(i: int, move, turn=False) -> int:
        a = dict(j["accessors"][i])
        v = j["bufferViews"][a["bufferView"]]
        assert "byteStride" not in v and "sparse" not in a, kid
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]] * {5121: 1, 5123: 2, 5125: 4, 5126: 4}[a["componentType"]]
        off = v.get("byteOffset", 0) + a.pop("byteOffset", 0)
        data = buf[off:off + n * a["count"]]
        if move and any(move):
            f = [x + move[k % 3] for k, x in enumerate(struct.unpack("<%df" % (3 * a["count"]), data))]
            data = struct.pack("<%df" % len(f), *f)
            f = struct.unpack("<%df" % len(f), data)
            a["min"], a["max"] = [min(f[k::3]) for k in range(3)], [max(f[k::3]) for k in range(3)]
        if turn:  # y to -z, z to y
            f = np.frombuffer(data, "<f4").reshape(a["count"], -1).copy()
            f[:, 1], f[:, 2] = f[:, 2].copy(), -f[:, 1]
            data = f.tobytes()
            if "min" in a:
                a["min"], a["max"] = f[:, :3].min(0).tolist(), f[:, :3].max(0).tolist()
        out.extend(b"\0" * (-len(out) % 4))
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data), **({"target": v["target"]} if "target" in v else {})})
        out.extend(data)
        a["bufferView"] = len(views) - 1
        accs.append(a)
        return len(accs) - 1

    nodes, meshes = [], []
    for n in j["nodes"]:
        if "mesh" not in n or (keep and not re.fullmatch(keep, n["name"])):
            continue
        assert not {"rotation", "scale", "matrix"} & set(n), (kid, n["name"])
        by = [shift[k] + n.get("translation", (0, 0, 0))[k] for k in range(3)]  # (a door's own pivot, baked in)
        prims = []
        for p in j["meshes"][n["mesh"]]["primitives"]:
            q = {"attributes": {k: accessor(i, by if k == "POSITION" else None, lay and k in ("POSITION", "NORMAL", "TANGENT")) for k, i in p["attributes"].items()}, "material": 0}
            q["indices"] = accessor(p["indices"], None)
            prims.append(q)
        name = rename.get(n["name"], n["name"])
        name = (fuse or {}).get(name, name)
        same_name = next((m for m in meshes if m["name"] == name), None)
        if same_name:
            assert fuse, (kid, name)
            same_name["primitives"] += prims
            continue
        meshes.append({"name": name, "primitives": prims})
        nodes.append({"name": name, "mesh": len(meshes) - 1})
    mat = {"name": kid, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 1}}}
    g = {"asset": j["asset"], "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
         "materials": [mat], "textures": [{"source": 0}, {"source": 1}],
         "images": [{"uri": f"{kid}_{k}.png", "name": f"{kid}_{k}"} for k in ("albedo", "orm")],
         "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(out)}]}
    js = json.dumps(g, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    out.extend(b"\0" * (-len(out) % 4))
    g_len = 12 + 8 + len(js) + 8 + len(out)
    return (struct.pack("<III", 0x46546C67, 2, g_len) + struct.pack("<II", len(js), 0x4E4F534A) + js
            + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def decal(b: bytes, name: str, box: tuple) -> bytes:
    """A mesh `name` more, of the triangles whose paint (their UVs) meets `box`, a third of a millimetre proud of theirs: what's painted
    on a glass that's drawn by the game's own glass (a lip print), with the `cut:` look."""
    j, buf = barber.read_glb(b)
    got = []
    for m in j["meshes"]:
        for pr in m["primitives"]:
            def arr(i, kind, n):
                a = j["accessors"][i]
                v = j["bufferViews"][a["bufferView"]]
                return np.frombuffer(buf, kind, a["count"] * n, v["byteOffset"]).reshape(-1, n)
            at = pr["attributes"]
            pos, nor, uv = arr(at["POSITION"], "<f4", 3), arr(at["NORMAL"], "<f4", 3), arr(at["TEXCOORD_0"], "<f4", 2)
            ix = arr(pr["indices"], {5123: "<u2", 5125: "<u4"}[j["accessors"][pr["indices"]]["componentType"]], 1).reshape(-1, 3)
            t = uv[ix]
            meets = (t[..., 0].min(1) < box[2]) & (t[..., 0].max(1) > box[0]) & (t[..., 1].min(1) < box[3]) & (t[..., 1].max(1) > box[1])
            k = ix[meets].reshape(-1)
            got.append((pos[k] + nor[k] * 0.0003, nor[k], uv[k]))
    p, n, u = (np.concatenate(x) for x in zip(*got))
    assert len(p), name
    out = bytearray(buf)
    ids = []
    for data, kind, comp in ((p, "VEC3", 5126), (n, "VEC3", 5126), (u, "VEC2", 5126), (np.arange(len(p), dtype="<u2"), "SCALAR", 5123)):
        out.extend(b"\0" * (-len(out) % 4))
        raw = data.astype("<u2" if comp == 5123 else "<f4").tobytes()
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(out), "byteLength": len(raw)})
        out.extend(raw)
        a = {"bufferView": len(j["bufferViews"]) - 1, "componentType": comp, "count": len(p), "type": kind}
        if data is p:
            a.update(min=p.min(0).tolist(), max=p.max(0).tolist())
        j["accessors"].append(a)
        ids.append(len(j["accessors"]) - 1)
    j["meshes"].append({"name": name, "primitives": [{"attributes": {"POSITION": ids[0], "NORMAL": ids[1], "TEXCOORD_0": ids[2]}, "indices": ids[3], "material": 0}]})
    j["nodes"].append({"name": name, "mesh": len(j["meshes"]) - 1})
    j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
    out.extend(b"\0" * (-len(out) % 4))
    j["buffers"] = [{"byteLength": len(out)}]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    return (struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js
            + struct.pack("<II", len(out), 0x004E4942) + bytes(out))


def volume(j, buf, node) -> float:
    """What a closed mesh holds (the divergence theorem), m3."""
    v6 = 0.0
    for pr in j["meshes"][node["mesh"]]["primitives"]:
        a = j["accessors"][pr["attributes"]["POSITION"]]
        p = struct.unpack_from("<%df" % (3 * a["count"]), buf, j["bufferViews"][a["bufferView"]]["byteOffset"])
        i = j["accessors"][pr["indices"]]
        ix = struct.unpack_from("<%d%s" % (i["count"], {5123: "H", 5125: "I", 5121: "B"}[i["componentType"]]), buf, j["bufferViews"][i["bufferView"]]["byteOffset"])
        for t in range(0, len(ix), 3):
            (ax, ay, az), (bx, by, bz), (cx, cy, cz) = (p[3 * k:3 * k + 3] for k in ix[t:t + 3])
            v6 += ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)
    return abs(v6) / 6.0


def gap(a, b) -> float:
    """How far apart two boxes (size, at) are, 0 or less where they meet (the least overlap, negative)."""
    return max(abs(a[1][k] - b[1][k]) - (a[0][k] + b[0][k]) / 2 for k in range(3))


def overlap(a, b) -> float:
    v = 1.0
    for k in range(3):
        v *= max(0.0, min(a[1][k] + a[0][k] / 2, b[1][k] + b[0][k] / 2) - max(a[1][k] - a[0][k] / 2, b[1][k] - b[0][k] / 2) + 2 * TOUCH)
    return v


def ladder(kid: str, box: dict, nails: list, panes: set, faults: list) -> dict:
    """Each member's place on the support ladder: one above what it touches; where that runs past the top, a member lying
    wholly over what holds it takes the same place. The feet (or what the nails go through) start it. Panes are glass."""
    if nails:
        first = [m for m, (s, a) in box.items() if any(all(abs(n[k] - a[k]) <= s[k] / 2 + 0.01 for k in range(3)) for n in nails)]
    else:
        first = [m for m, (s, a) in box.items() if a[1] - s[1] / 2 <= 0.001]
    if not first:
        faults.append(f"{kid}: nothing stands on the floor or hangs")
    for stacked in (False, True):
        at = {m: 0 for m in first}
        for _ in range(12):
            for m, b in box.items():
                if m in first:
                    continue
                for s, i in list(at.items()):
                    if s == m or s in panes or gap(b, box[s]) > TOUCH - 0.002:
                        continue
                    under = stacked and box[s][1][1] + box[s][0][1] / 2 <= b[1][1] - b[0][1] / 2 + TOUCH - 0.001
                    at[m] = min(at.get(m, 99), i if under else i + 1)
        deep = max((i for m, i in at.items() if m not in panes), default=0)
        if deep <= 4:
            break
    lift = 1 if deep <= 3 else 0
    for m in box:
        if m not in at:
            faults.append(f"{kid}/{m}: rests on nothing")
        elif m not in panes and at[m] + lift > 4:
            faults.append(f"{kid}/{m}: {at[m]} deep")
    return {m: "glass" if m in panes else LADDER[min(at.get(m, 3) + lift, 4)] for m in box}


def bounds(boxes) -> tuple:
    lo = [min(b[1][k] - b[0][k] / 2 for b in boxes) for k in range(3)]
    hi = [max(b[1][k] + b[0][k] / 2 for b in boxes) for k in range(3)]
    return [round(h - a, 4) for a, h in zip(lo, hi)], [round((h + a) / 2, 4) for a, h in zip(lo, hi)]


def kit_members(kid: str, spec: dict, glb: bytes, faults: list) -> dict:
    """Its members' fields, and which of the model's parts are one mesh: each member is drawn from one mesh, whatever rides it in it
    (a second look, as a pane's, rides as its own dress). `one` parts are fused first: the prop's one box, or a side of it."""
    j, buf = barber.read_glb(glb)
    raw = {k: (v[0], v[1]) for k, v in barber.mesh_boxes(j).items()}
    boxes = dict(raw)
    vols = {n["name"]: volume(j, buf, n) for n in j["nodes"]}
    fuse = {}
    for name, pat in spec.get("one", {}).items():
        got = [p for p in raw if re.fullmatch(pat, p) and p not in fuse]
        if not got:
            faults.append(f"{kid}: no mesh matches {pat}")
            continue
        fuse.update({p: name for p in got})
        vols[name] = sum(vols[p] for p in got)
        for p in got:
            boxes.pop(p, None)
        boxes[name] = bounds([raw[p] for p in got])
    clock = spec.get("clock")
    moving = {"Hour", "Minute", "Collet", "PendulumBob"} if clock else set()
    chosen = {}
    for part in boxes:
        for pat, role, *extra in spec["parts"]:
            if re.fullmatch(pat, part):
                chosen[part] = (role, extra[0] if extra else {})
                break
    for pat, *_ in spec["parts"]:
        if not any(re.fullmatch(pat, p) for p in boxes):
            faults.append(f"{kid}: no mesh matches {pat}")
    box = {m: boxes[m] for m in chosen}
    box.update({m: tuple(b) for m, b in spec.get("box", {}).items()})
    for a in spec.get("add", []):
        box[a["id"]] = (a["size"], a["at"])
    nails = [[x if x is not None else box[spec["parts"][0][0]][1][2] for x in n] for n in spec.get("nails", [])]
    if not nails:  # a foot whose sole or caster is dress reaches the floor itself
        for m, (size, at) in box.items():
            low = at[1] - size[1] / 2
            if 0.0 < low <= spec.get("feet", 0.01):
                box[m] = ([size[0], round(size[1] + low, 4), size[2]], [at[0], round(at[1] - low / 2, 4), at[2]])
    panes = {m for m, (role, _) in chosen.items() if role == "glass"}
    kinds = ladder(kid, box, nails, panes, faults)
    members, by = [], {}
    for m, (role, extra) in chosen.items():
        size, at = box[m]
        e = {"id": m, "kind": kinds[m], "role": role, "size": list(size), "at": list(at)}
        if "wood" in extra:
            e["wood"] = extra["wood"]
        share = extra.get("solid", round(vols[m] / max(size[0] * size[1] * size[2], 1e-9), 2))
        if share < 0.8:
            e["solid"] = max(share, 0.05)
        e.update({k: v for k, v in extra.items() if k not in ("wood", "solid")})
        e["draw"] = barber.draw(kid, m)
        members.append(e)
        by[m] = e
    for a in spec.get("add", []):
        e = dict(a, kind=kinds[a["id"]])
        members.append(e)
        by[a["id"]] = e
    for part in boxes:
        if part in chosen or part in moving:
            continue
        host = spec.get("on", {}).get(part)
        for pat, to in spec.get("on_re", []):
            if host is None and (hit := re.fullmatch(pat, part)):
                host = hit.expand(to)
                host = spec.get("fix_on", {}).get(host, host) if host not in by or "fix_on" in spec else host
        host = host or spec.get("dress_to") or max(chosen, key=lambda m: overlap(boxes[part], boxes[m]))
        if host not in by:
            faults.append(f"{kid}: {part} rides {host}, which isn't a member")
            continue
        if part in ("Glass", "window", "glass"):
            by[host].setdefault("dress", []).append({"look": "glass:pane", "draw": barber.draw(kid, part)})
            continue
        fuse.update({p: host for p, to in list(fuse.items()) if to == part})
        fuse[part] = host
    d = {"wood": spec["wood"], "look": f"pbr:{kid}", "drawn_bounds": True, "splits_below": 0.4, "blow_wood_share": 0.5}
    if nails:
        d["hangs"] = {"nails": nails}
        d["anchor"] = "wall"
    if clock:
        c, w = raw[clock["centre"]][1], raw[clock["works"]]
        d["clock"] = {"model": kid, "look": f"pbr:{kid}", "centre": c, "pivot": [c[0], c[1], raw["PendulumBob"][1][2]] if "PendulumBob" in raw else c, "parts": sorted(moving & set(boxes)),
                      "swing": clock["swing"], "period": clock["period"], "works": {"at": list(w[1]), "size": list(w[0])}, "members": clock["members"],
                      "tick": {"unit_size": 0.28, "volume_db": -8, "hear_within": 6}, "near": 14}
    if "seat" in spec:
        d["seat"] = spec["seat"]
    d.update(spec.get("extra", {}))
    d["members"] = members
    return d, fuse


def one_piece(kid: str, spec: dict, glb: bytes, faults: list) -> dict:
    """A LooseProp's or GlassProp's fields, and which parts are one mesh (what stays whole in one look): the mesh's whole box, its body
    a box where it isn't round."""
    j, _ = barber.read_glb(glb)
    raw = barber.mesh_boxes(j)
    lo = [min(b[1][k] - b[0][k] / 2 for b in raw.values()) for k in range(3)]
    hi = [max(b[1][k] + b[0][k] / 2 for b in raw.values()) for k in range(3)]
    size = [round(hi[k] - lo[k], 4) for k in range(3)]
    looks, fuse, boxes = {}, {}, {}
    for p in raw:
        look = next((v for pat, v in spec.get("looks", {}).items() if re.fullmatch(pat, p)), f"pbr:{kid}")
        if look == f"pbr:{kid}" and not any(re.fullmatch(pat, p) for pat in spec.get("breaks", [])):
            fuse[p] = "body"
            p = "body"
        looks[p] = look
        boxes[p] = True
    d = {"model": f"glb:{kid}", "looks": looks, "size": size, "mass": spec["mass"]}
    if max(size[0], size[2]) > 1.2 * min(size[0], size[2]) or abs(lo[1]) > 0.003:
        d["hit"] = {"size": size, "at": [round((hi[k] + lo[k]) / 2, 4) for k in range(3)]}
    if spec["kind"] == "loose":
        d.update({"wall": 0.003, "breaks_at": 4.0, "shatters_kpa": 1e9, "dent": {"radius": 0.03, "shot": 0.004, "kick": 0.006, "fall": 0.003}})
    else:
        gone = [p for p in boxes if any(re.fullmatch(pat, p) for pat in spec["breaks"])]
        rest = [p for p in boxes if p not in gone]
        d.update({"wall": 0.004, "glass": gone, "whole": [rest] if rest else [], "shards": 9, "piece_mass": 0.1, "breaks_at": 2.5,
                  "shatters_kpa": 25, "heat_seconds": 1e9, "cut_area": 0.03})
    if spec.get("lamp"):
        wick = raw["wick"][1]
        d.update({"wall": 0.0015, "shards": 10, "piece_mass": 0.6, "breaks_at": 1.5, "shatters_kpa": 15, "heat_seconds": 30, "cut_area": 0.04,
                  "light_height": round(wick[1] + 0.015, 3),
                  "contents": {"liquid": "lamp_oil", "litres": 0.25, "flammable": True, "colour": [0.85, 0.75, 0.45]}})
    if "nail" in spec:
        d["hangs"] = {"nails": [spec["nail"]]}
    d.update({k: spec[k] for k in ("shards", "breaks_at", "contents", "spills_below") if k in spec})
    return d, fuse


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/props/models/{name}"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


METAL = 159  # the most a map's metal is (0.62, the kit's stoves and lanterns): the house shares one dim reflection probe, so a purer metal mirrors black
SILVER = 191  # silver's (0.75): at 0.62 its near-white paint read as plaster by day (the critic, #2178), so its paint goes down too:
SILVER_PAINT = 0.8
# Long but plain (a board, a basket, iron): 512 px does for them, a quarter of the memory.
SMALL = ("snow_shovel", "washboard", "carpet_beater", "laundry_hamper", "copper_pots", "roasting_pan", "breakfast_tray", "closed_umbrella", "growth_jamb",
         "butcher_block", "champagne_crate", "work_apron", "entrance_mat", "linen_trolley", "mud_boots", "clothes_wringer", "cellar_rack", "silver_tray")
ROSEWOOD = ("square_piano", "hotel_piano_stool")  # their red wood read as shingles on the lid and as cloth on the legs


def silver(albedo: Image.Image, orm: Image.Image):
    """Bright grey metal: more metal, less white."""
    a, o = np.asarray(albedo).astype(np.float32), np.asarray(orm).copy()
    pale = (o[..., 2] > 127) & (a.min(-1) > 95) & (a.max(-1) - a.min(-1) < 60)
    a[pale] *= SILVER_PAINT
    o[..., 2] = np.where(pale, np.minimum(o[..., 2], SILVER), np.minimum(o[..., 2], METAL))
    return Image.fromarray(a.round().astype(np.uint8)), Image.fromarray(o)


def rosewood(albedo: Image.Image, orm: Image.Image):
    """The red wood's wave combed out along its grain, less red, less glossy (its lid mirrored the sky blue)."""
    a, o = np.asarray(albedo).astype(np.float32), np.asarray(orm).copy()
    red = (a[..., 0] > 1.7 * a[..., 1]) & (o[..., 2] < 60) & (o[..., 1] < 150)
    reach = a.shape[1] // 16
    w = np.pad(red.astype(np.float32), ((0, 0), (reach + 1, reach)))
    c = np.pad(a * red[..., None], ((0, 0), (reach + 1, reach), (0, 0)))
    n = np.cumsum(w, 1)
    t = np.cumsum(c, 1)
    k = 2 * reach + 1
    near = (t[:, k:] - t[:, :-k]) / np.maximum(n[:, k:] - n[:, :-k], 1.0)[..., None]
    out = 0.8 * near + 0.2 * a
    grey = out.mean(-1, keepdims=True)
    out = grey + (out - grey) * 0.75
    out[..., 1] *= 1.06
    a[red] = out[red]
    o[..., 1] = np.where(red, np.maximum(o[..., 1], 135), o[..., 1])
    return Image.fromarray(a.clip(0, 255).round().astype(np.uint8)), Image.fromarray(o)


def dated(albedo: Image.Image) -> Image.Image:
    """The Kama Sutra's cover reads PART I, 1883 (its first English printing), a year late for the game: Sean's word (#2223) is 1882. Its
    last figure's lower half turned round makes the 3 a 2."""
    a = np.asarray(albedo).copy()
    ink = a[768:774, 89:91].mean((0, 1))
    a[759:778, 66:79] = a[759:778, 66:79][::-1]
    a[766:776, 79:81] = ink
    return Image.fromarray(a)


def maps(albedo: bytes, orm: bytes, side: int, kid: str):
    """Its two maps no wider than `side`, as RGB PNGs, their metals and woods as this game's light needs them; its ORM half as wide as
    its paint (its shine shows less than its colour, and it's a quarter of the memory)."""
    both = []
    cut = None
    if "cut:" + kid in json.dumps(PROPS[kid]):  # what's painted on nothing, for the `cut:` look
        cut = Image.open(io.BytesIO(albedo)).getchannel("A")
        cut = cut.point(lambda a: 0 if a < 90 else 255) if kid == "rouged_coupes" else cut
        cut = cut.resize((side, side), Image.LANCZOS) if cut.width > side else cut
    for png in (albedo, orm):
        im = Image.open(io.BytesIO(png)).convert("RGB")
        if kid == "kama_sutra" and not both:
            im = dated(im)
        both.append(im.resize((side, side), Image.LANCZOS) if im.width > side else im)
    both = silver(*both)
    if kid in ROSEWOOD:
        both = rosewood(*both)
    both = [both[0], both[1].resize((both[0].width // 2,) * 2, Image.BOX)]
    if cut:
        both[0].putalpha(cut)
    out = []
    for im in both:
        b = io.BytesIO()
        im.save(b, "PNG", compress_level=9)
        out.append(b.getvalue())
    return out


def same(path: pathlib.Path, b: bytes) -> bool:
    """Whether the file on disk is this one (a map by its pixels: PNG writers differ)."""
    if not path.exists():
        return False
    if path.suffix != ".png":
        return path.read_bytes() == b
    x, y = Image.open(path), Image.open(io.BytesIO(b))
    return x.size == y.size and x.convert(y.mode).tobytes() == y.tobytes()


def one(kid: str):
    """A prop's files and faults."""
    files, faults, spec = {}, [], PROPS[kid]
    day, src = spec["day"], spec["src"]
    fix = str(day).endswith("-fix")
    ref = REFS[f"fix:{src}" if fix else str(day)]
    at = f"hotel_fixes/{src}/{src}" if fix else f"hotel_day{str(day).split('-')[0]}/{src}/{src}"  # ("51-scandal", a second branch of day 51)
    src_glb, how = barber.git_bytes(ref, f"{at}.glb"), (kid, spec.get("keep"), spec.get("shift", (0, 0, 0)),
                 dict(spec.get("rename", {}), **({"pendulum": "PendulumBob"} if spec.get("clock") else {})), spec.get("lay", False))
    paint = (lambda b: decal(b, *spec["decal"])) if "decal" in spec else (lambda b: b)
    glb = paint(repack(src_glb, *how))
    boxes = barber.mesh_boxes(barber.read_glb(glb)[0]).values()
    long = max(max(b[1][k] + b[0][k] / 2 for b in boxes) - min(b[1][k] - b[0][k] / 2 for b in boxes) for k in range(3))
    raw = [barber.git_bytes(ref, f"{at}_{m}.png") for m in ("albedo", "orm")]
    for m, png in zip(("albedo", "orm"), maps(*raw, 512 if long < 0.6 or kid in SMALL else 1024, kid)):
        files[MODELS / f"{kid}_{m}.png"] = png
    d = {"_doc": f"{spec['doc']} {(MADE % day).replace(f'hotel-day{day}', f'hotel-fix-{src}') if fix else MADE % day}", "id": kid, "kind": spec["kind"], "in_game": True, "fixture": True,
         "factory": "experiments/prop_lab/hotel_extras/integrate.py", "breaks_as": spec["as"]}
    fields, fuse = (kit_members if spec["kind"] == "members" else one_piece)(kid, spec, glb, faults)
    d.update(fields)
    files[MODELS / f"{kid}.glb"] = paint(repack(src_glb, *how, fuse={k: v for k, v in fuse.items() if k != spec.get("decal", [""])[0]}))
    files[KIT / f"{kid}.json"] = (json.dumps(d, indent=2) + "\n").encode()
    return files, faults


def outputs():
    files, faults = {}, []
    with ProcessPoolExecutor() as pool:
        for f, x in pool.map(one, PROPS):
            files.update(f)
            faults += x
    return files, faults


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--check", action="store_true")
    a = ap.parse_args()
    files, faults = outputs()
    for f in faults:
        print("fault:", f)
    stale = [p for p, b in files.items() if not same(p, b)]
    # A map's .import: ours says how it's compressed; Godot adds its uid and paths.
    bare = [q for p in files if p.suffix == ".png" and not (q := p.with_name(p.name + ".import")).exists()]
    if a.check:
        for p in stale + bare:
            print("stale:", p.relative_to(GAME))
        return 1 if stale or bare or faults else 0
    for p in stale:
        p.write_bytes(files[p])
    for q in bare:
        q.write_text(IMPORT.format(name=q.name[:-len(".import")]))
    print(f"{len(PROPS)} props, {len(stale)} files written, {len(bare)} imports")
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main())
