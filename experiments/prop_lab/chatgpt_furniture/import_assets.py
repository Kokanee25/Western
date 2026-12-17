#!/usr/bin/env python3
"""ChatGPT's saloon chair v2 and card table (v3, variant 04, with the 2K pine atlas) brought into the
game's model folder for the in-game test (#1940; docs/briefs/chatgpt-assets.md). The zips are in the
private Character Studio, branch claude/studio-chatgpt-coats, inputs/chatgpt_furniture_2026-12-14/.

    python3 experiments/prop_lab/chatgpt_furniture/import_assets.py CHAIR_DIR TABLES_DIR

CHAIR_DIR: saloon_chair_v2.zip unpacked; TABLES_DIR: saloon_tables_v3.zip unpacked. Copies only their
own GLBs and maps (ChatGPT's original work, their READMEs): the chair as it is (its GLB already names
saloon_chair_v2_*.png), the table's GLB renamed saloon_table_v3_04.glb with its image URIs pointed at
saloon_table_v3_{albedo,orm,normal}.png (the 2K atlas from the chair zip, same UV layout as v3's 1K).
"""
import json
import pathlib
import shutil
import struct
import sys

GAME = pathlib.Path(__file__).resolve().parents[3]
MODELS = GAME / "assets/props/models"


def retarget_glb(src: pathlib.Path, dst: pathlib.Path, rename: dict) -> None:
    """Copy a GLB with its external image URIs renamed (the JSON chunk rewritten, padded to 4)."""
    b = src.read_bytes()
    assert b[:4] == b"glTF"
    jlen, jtype = struct.unpack("<II", b[12:20])
    assert jtype == 0x4E4F534A
    j = json.loads(b[20:20 + jlen])
    for img in j.get("images", []):
        if img.get("uri") in rename:
            img["uri"] = rename[img["uri"]]
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    rest = b[20 + jlen:]
    out = struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + len(rest)) + struct.pack("<II", len(js), 0x4E4F534A) + js + rest
    dst.write_bytes(out)


def main() -> None:
    chair = pathlib.Path(sys.argv[1]) / "Godot/assets/props/models"
    tables = pathlib.Path(sys.argv[2])
    tables = next(tables.rglob("models/table_04.glb")).parent
    atlas2k = pathlib.Path(sys.argv[1]) / "Godot/models"
    for n in ["saloon_chair_v2.glb", "saloon_chair_v2_albedo.png", "saloon_chair_v2_orm.png", "saloon_chair_v2_normal.png"]:
        shutil.copyfile(chair / n, MODELS / n)
    maps = {f"pine_{k}.png": f"saloon_table_v3_{k}.png" for k in ("albedo", "orm", "normal")}
    retarget_glb(tables / "table_04.glb", MODELS / "saloon_table_v3_04.glb", maps)
    for a, b in maps.items():
        shutil.copyfile(atlas2k / a, MODELS / b)
    print("copied to", MODELS)


if __name__ == "__main__":
    main()
