#!/usr/bin/env python3
"""ChatGPT's barber & bathhouse props brought into the kit, the ones the review passed (#2047).

    python3 experiments/prop_lab/barber_bathhouse/integrate.py [--ref=277e51d6] [--check]

Reads ChatGPT's hand-over straight from git (`--ref`: the one commit on `art/barber-bathhouse-1882`,
2026-12-18; its .blend sources, LODs, previews and picture inserts stay there, not in main; the fix batch's
four, #2055, from FIX_REF on `chatgpt/barber-fix-1`: `git fetch origin art/barber-bathhouse-1882
chatgpt/barber-fix-1 chatgpt/barber-fix-2 chatgpt/barber-fix-3 chatgpt/barber-fix-4 chatgpt/barber-fix-5 chatgpt/barber-fix-6` first; the look fix's six, #2062, take only their maps
from LOOK_REF, three of them, #2066, from BOILER_REF, two, #2071, from PLUSH_REF; the chair's model and maps, #2077, from CHAIR_REF)
and writes,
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
# The fix batch (#2055): the four pieces sent back by #2047, split board by board, on ChatGPT's branch
# chatgpt/barber-fix-1 (one commit; its .blend sources, LODs and previews stay there).
FIX_REF = "a62914c9"
FIX_DIR = "experiments/prop_lab/barber_fix_1"
FIX_MADE = "made by ChatGPT, 2026-12-18 (original work, no third-party assets; its README and sources on branch chatgpt/barber-fix-1), its fix batch reviewed and brought in by #2055"
# The look fix (#2062): new albedo and ORM maps only for six props, on ChatGPT's chatgpt/barber-fix-2 (one
# commit). Their geometry stays from the commit above it; only the two maps are read from here.
LOOK_REF = "8db490e1"
LOOK_DIR = "experiments/prop_lab/barber_fix_2"
LOOK_PROPS = ("barber_chair", "mug_case", "dressing_case", "barber_washstand", "bath_heater", "shaving_mug")
# The boiler fix (#2066): the heater's, chair's and dressing case's maps again, on chatgpt/barber-fix-3 (one
# commit): the boiler aged and sooted, the plush's wear, the marble's rings varied. Maps only, over LOOK_REF's.
BOILER_REF = "bbf4e84c"
BOILER_DIR = "experiments/prop_lab/barber_fix_3"
BOILER_PROPS = ("bath_heater", "barber_chair", "dressing_case")
# The last pass (#2071): the chair's plush (a deep, worn crimson) and the boiler's soot, on chatgpt/barber-fix-4
# (one commit). Maps only, over BOILER_REF's.
PLUSH_REF = "9b12e920"
PLUSH_DIR = "experiments/prop_lab/barber_fix_4"
PLUSH_PROPS = ("barber_chair", "bath_heater")
# The brass footstool (#2077): the chair's model and maps on chatgpt/barber-fix-5 (its `footstool` mesh remade: a
# walnut box with a tacked brass-sheet top, its bounds and grain tag as before; every other mesh unchanged).
CHAIR_REF = "62bc82cc"
CHAIR_DIR = "experiments/prop_lab/barber_fix_5"
# Its wear reworked (#2077, the critic found it fake): the chair's maps on chatgpt/barber-fix-6; the model stays
# CHAIR_REF's.
CHAIR_MAPS_REF = "e232030d"
CHAIR_MAPS_DIR = "experiments/prop_lab/barber_fix_6"
# The footstool's brass top went black in the building, on software and GPU alike (#2077): fully metallic,
# a flat face looking up has only the dark ceiling to mirror. Like the tin (PropModels.tin), it is drawn
# half as paint: inside the footstool's own UV island (it shares no texels with another part) its metal is
# halved and it is a little rougher. ChatGPT's map is kept as delivered on its branch; only ours changes.
FOOTSTOOL_METAL = 0.5
FOOTSTOOL_ROUGH_ADD = 0.1
# Lit, its painted plate showed streaky yellow "wear" drawn one way (critic r3: FAIL); blurred, cloudy blotches
# everywhere (r4: FAIL). So the plate's look is made here, on the top plate only (its UV box, from the top face):
# ChatGPT's tacks kept, the rest a flat dull brass with a little fine grain; dark tarnish in the corners, along the
# edges and round each tack; and the boots' wear: two rubbed tracks where the feet rest (front to back, brightest
# towards the front) and the front edge, where boots step on and off, paler and smoother with fine scratches
# mostly along the feet's slide (seeded). v 1 is the front (+z, away from the chair).
PLATE_BRASS = (142.0, 108.0, 50.0)       # the dull brass, plate-wide
PLATE_GRAIN = 5.0                        # fine noise, in albedo levels
PLATE_TARNISH = (62.0, 56.0, 36.0)       # the dark at corners, edges and tacks
PLATE_RUBBED = (192.0, 162.0, 96.0)      # bright rubbed brass
FEET = ((0.33, 0.58, 0.1, 0.4), (0.67, 0.58, 0.1, 0.4))   # each foot's track: centre (u, v), half-size, in the box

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

# The fix batch (#2055). Support (StructureMember.TIERS): what stands on the floor `sill`, the uprights on it
# `post`, the carcass's boards `furniture_frame`, what lies on those `furniture_top`, what's on top of
# that `trim` (never `board`: a wall's boards fall). Marble is `stone` (TimberTuning: heavy, weak across:
# a slab breaks across); a mirror is a `glass` member drawn in the game's mirror (`prop:mirror`).
STONE = {"wood": "stone"}
MIRROR = {"wood": "glass", "look": "prop:mirror"}
PROPS.update({
    "barber_chair": {
        "src": "barber_chair", "ref": FIX_REF, "dir": FIX_DIR, "made": FIX_MADE,
        "doc": "The customer's chair (the barber's plan: two, facing their dressing cases): a black walnut frame on four shaped legs, its seat, back and arms in crimson mohair plush, a sliding head-rest, a footstool covered in brass sheet; 65 x 105 x 91 cm, measured from the Smithsonian's walnut barber chair (1981.0740.07, ca. 1888-93; Kochs 1884 for the kind). The plush rubbed bald at the arms and the seat's edge, the brass worn bright on top. Every board its own member cracking along its length (WoodFracture): the legs, the four side and end rails and stretchers under the seat board, the seat, back and arms, the footstool apart on the floor; the head-rest's iron slide carrying its walnut backing and plush. A man sits in it; stands free (period chairs did): a man thrown into it tips it.",
        "wood": "walnut",
        "members": {
            **{f"leg_{a}_{s}": ("sill", "leg", {}) for a in ("back", "front") for s in ("l", "r")},
            **{f"base_{s}": ("post", "rail", {}) for s in ("l", "r", "front", "back")},
            **{f"stretcher_{s}": ("post", "rail", {}) for s in ("l", "r", "front", "back")},
            "base_top": ("furniture_frame", "top", {}),
            "seat": ("furniture_frame", "seat", {}),
            "back": ("furniture_top", "frame", {}),
            "arm_l": ("furniture_top", "rail", {}),
            "arm_r": ("furniture_top", "rail", {}),
            "footstool": ("sill", "base", {}),
            "headrest": ("trim", "fitting", {"wood": "iron", "solid": 0.3}),
        },
        # The head-rest's walnut backing and plush ride its iron slide (they'd float 1.5 cm over the back's
        # top as a member of their own: the slide is what holds them).
        "dress_on": {"cross_pin": "base_l", "headrest_frame": "headrest", "headrest_plush": "headrest"},
        "extra": {"seat": {"member": "seat", "at": [0.0, 0.47, -0.07], "share": 0.75, "hold": 0.05, "sway": 0.03}},
    },
    "dressing_case": {
        "src": "dressing_case", "ref": FIX_REF, "dir": FIX_DIR, "made": FIX_MADE,
        "doc": "The back-bar behind each chair (the barber's plan: two, on the west wall): a walnut dressing case No. 4, the cheapest of Kochs 1884's ($40), 123 x 38 x 217 cm: twin pedestals with a drawer and a door each under an arched apron, three Italian marble slabs (the counter and two raised side slabs on their compartments), a mirror 18 x 40 in in a walnut frame and a moulded cornice. Black walnut veneer rubbed through at the pulls, the marble ringed by bottles and chipped at its front corners, the silvering foxed at the edges. Every board its own member cracking along its length (WoodFracture); the slabs break across as stone; the mirror two panes of glass that shatter. Kicked, its door or drawer splits; a man thrown into it breaks the marble.",
        "wood": "walnut",
        "members": {
            "foot_l": ("sill", "base", {}), "foot_r": ("sill", "base", {}),
            **{p: ("post", "panel", {}) for p in ("side_l", "side_r", "divider", "divider_r")},
            "bottom": ("furniture_frame", "base", {}), "bottom_r": ("furniture_frame", "base", {}),
            **{f"shelf_{s}_{i}": ("furniture_frame", "rail", {}) for s in "lr" for i in (1, 2, 3)},
            "runner_l": ("furniture_frame", "rail", {}), "runner_r": ("furniture_frame", "rail", {}),
            "back": ("furniture_frame", "panel", {}),
            "plinth": ("furniture_frame", "rail", {}),
            "rail_top": ("furniture_frame", "rail", {}),
            "drawer_l": ("furniture_frame", "panel", {}), "drawer_r": ("furniture_frame", "panel", {}),
            "door_l": ("furniture_frame", "panel", {}), "door_r": ("furniture_frame", "panel", {}),
            "slab_c": ("furniture_frame", "top", STONE),
            "frame_back": ("furniture_top", "panel", {}),
            "post_l": ("furniture_top", "post", {}), "post_r": ("furniture_top", "post", {}),
            "rail_bottom": ("furniture_top", "rail", {}),
            **{f"compartment_{s}_{p}": ("furniture_top", r, {}) for s in "lr" for p, r in (("inner", "post"), ("outer", "post"), ("back", "panel"), ("bottom", "base"))},
            **{f"compartment_{s}_{p}": ("trim", "rail", {}) for s in "lr" for p in ("rail", "trim")},
            "slab_l": ("trim", "top", STONE), "slab_r": ("trim", "top", STONE),
            "frame_rail_top": ("trim", "rail", {}),
            "cornice": ("trim", "top", {}),
            "mirror_l": ("glass", "glass", MIRROR), "mirror_r": ("glass", "glass", MIRROR),
        },
    },
    "mug_case": {
        "src": "mug_case", "ref": FIX_REF, "dir": FIX_DIR, "made": FIX_MADE,
        "doc": "The regulars' mug case (the barber's plan: on the wall by the washstand, a man's place in the town): a walnut strip case of 20 pigeon-holes, 58 x 18 x 107 cm, four wide and five high, a carved crest with turned finials (Kochs 1884 p. 31, 1888 p. 60). Dusty on top, the holes' edges worn pale. Hung on two nails through its back: every board its own member cracking along its length (WoodFracture): sides, top, bottom and four shelves, thirty thin strips (front and back) between the holes, the bead and the crest. A ball through it splinters a strip; with its back's nails' board gone it comes down.",
        "wood": "walnut",
        "hangs": [[-0.2, 0.25, 0.007], [0.2, 0.25, 0.007]],
        "members": {
            "back": ("sill", "panel", {}),
            "side_l": ("post", "panel", {}), "side_r": ("post", "panel", {}),
            "bottom": ("furniture_top", "base", {}),
            **{f"shelf_{i}": ("furniture_top", "rail", {}) for i in range(1, 5)},
            "top": ("furniture_top", "top", {}),
            **{f"divider_{i}": ("trim", "post", {}) for i in range(1, 31)},
            "bottom_bead": ("trim", "rail", {}),
            "crest": ("trim", "frame", {}),
        },
    },
    "barber_washstand": {
        "src": "barber_washstand", "ref": FIX_REF, "dir": FIX_DIR, "made": FIX_MADE,
        "doc": "The shop's washstand (the barber's plan: hot and cold water for the shave and the head-wash): a walnut cabinet under an Italian marble slab 1 1/4 in thick with a 14 in ironstone basin and an 8 in splashback, a tinned water tank inside behind its door, a nickel cock; 76 x 52 x 102 cm (Kochs 1884 pp. 43, 56; the height Kochs 1888's work-stand's). The marble stained grey round the basin, the lower panels water-marked. Every board its own member cracking along its length (WoodFracture): the bottom, sides, posts, back, rails, shelf, door and the four rails round the basin; the slab and splash break across as stone; the basin and tank ride the slab and shelf (a basin that shatters and a tank that holds water are follow-ups).",
        "wood": "walnut",
        "members": {
            "bottom": ("sill", "base", {}),
            "side_l": ("post", "panel", {}), "side_r": ("post", "panel", {}),
            "post_l": ("post", "post", {}), "post_r": ("post", "post", {}),
            "back": ("furniture_frame", "panel", {}),
            "apron": ("furniture_frame", "rail", {}),
            "rail_top": ("furniture_frame", "rail", {}), "rail_bottom": ("furniture_frame", "rail", {}),
            "door": ("furniture_frame", "panel", {}),
            "shelf_1": ("furniture_top", "rail", {}),
            **{f"top_frame{s}": ("furniture_top", "frame", {}) for s in ("", "_l", "_r", "_back")},
            "slab_top": ("trim", "top", STONE),
            "splash": ("trim", "panel", STONE),
        },
        "dress_on": {"basin": "slab_top", "tank": "shelf_1"},
    },
})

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
        if grain and grain != long_axis and wood not in ("iron", "paper", "glass", "stone"):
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
    d = {"_doc": f"{spec['doc']} {spec.get('made', MADE)}; written by experiments/prop_lab/barber_bathhouse/integrate.py from ChatGPT's `{spec['src']}`. Each member drawn from its named mesh in assets/props/models/{kid}.glb (prop space, +Z front, origin on the floor at the base's middle, or a wall piece's back middle), on its own atlas (pbr:{kid}); each has a `role` for mending (#2036).",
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
    d = {"_doc": f"{spec['doc']} {spec.get('made', MADE)}; written by experiments/prop_lab/barber_bathhouse/integrate.py. Drawn from assets/props/models/{kid}.glb on its own atlas (pbr:{kid}).",
         "id": kid, "kind": spec["kind"], "in_game": True, "model": f"glb:{kid}",
         "looks": {p: f"pbr:{kid}" for p in boxes}}
    d.update({k: v for k, v in spec.items() if k not in ("src", "doc", "kind")})
    return d


def uv_mask(j, binbuf, names, size):
    """Texels covered by the named meshes' UV triangles (glTF UVs, origin top-left), as a bool array."""
    import numpy as np
    from PIL import Image, ImageDraw
    w, h = size
    im = Image.new("L", (w, h))
    d = ImageDraw.Draw(im)

    def acc(i, fmt):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        st = v.get("byteStride", struct.calcsize(fmt))
        return [struct.unpack_from(fmt, binbuf, off + k * st) for k in range(a["count"])]
    for n in j["nodes"]:
        if "mesh" not in n or n["name"] not in names:
            continue
        for pr in j["meshes"][n["mesh"]]["primitives"]:
            uv = acc(pr["attributes"]["TEXCOORD_0"], "<ff")
            ct = {5121: "<B", 5123: "<H", 5125: "<I"}[j["accessors"][pr["indices"]]["componentType"]]
            idx = [x[0] for x in acc(pr["indices"], ct)]
            for t in range(0, len(idx), 3):
                d.polygon([(uv[k][0] * w, uv[k][1] * h) for k in idx[t:t + 3]], fill=255)
    return np.array(im) > 0


def footstool_plate(j, binbuf, size):
    """The footstool's top plate in texels: (u0, v0, u1, v1), from its upward faces' UVs."""
    import numpy as np
    n = next(n for n in j["nodes"] if n.get("name") == "footstool")
    t = n.get("translation", [0, 0, 0])

    def acc(i, fmt):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        st = v.get("byteStride", struct.calcsize(fmt))
        return np.array([struct.unpack_from(fmt, binbuf, off + k * st) for k in range(a["count"])])
    pr = j["meshes"][n["mesh"]]["primitives"][0]
    pos = acc(pr["attributes"]["POSITION"], "<fff") + t
    nor = acc(pr["attributes"]["NORMAL"], "<fff")
    uv = acc(pr["attributes"]["TEXCOORD_0"], "<ff") * np.array(size)
    up = (nor[:, 1] > 0.9) & (pos[:, 1] > pos[:, 1].max() - 0.01)
    # The upward faces hold the plate and the tacks' heads: the plate is the shell spanning most of the top.
    ia = j["accessors"][pr["indices"]]
    idx = acc(pr["indices"], {5121: "<B", 5123: "<H", 5125: "<I"}[ia["componentType"]])[:, 0].reshape(-1, 3)
    root = list(range(len(pos)))

    def find(i):
        while root[i] != i:
            root[i] = root[root[i]]
            i = root[i]
        return i
    for tri in idx:
        if up[tri].all():
            for k in tri[1:]:
                root[find(int(k))] = find(int(tri[0]))
    shells = {}
    for i in np.nonzero(up)[0]:
        shells.setdefault(find(int(i)), []).append(int(i))
    top = max(shells.values(), key=lambda vs: np.ptp(pos[vs][:, 0]) * np.ptp(pos[vs][:, 2]))
    front = top[int(pos[top][:, 2].argmax())]
    u0, v0 = uv[top].min(0)
    u1, v1 = uv[top].max(0)
    assert uv[front][1] - v0 > v1 - uv[front][1], "the plate's front is not towards its v max"
    return int(u0), int(v0), int(math.ceil(u1)), int(math.ceil(v1))


def plate_wear(box):
    """Over the plate's box, (h, w) each: the boots' rub (0..1), its scratches (0..1), and the edges' tarnish (0..1)."""
    import numpy as np
    u0, v0, u1, v1 = box
    w, h = u1 - u0, v1 - v0
    yy, xx = np.mgrid[0:h, 0:w]
    fu, fv = xx / w, yy / h
    rub = np.zeros((h, w))
    for cu, cv, ru, rv in FEET:
        d2 = ((fu - cu) / ru) ** 2 + ((fv - cv) / rv) ** 2
        rub = np.maximum(rub, np.clip(1.0 - d2, 0.0, 1.0) ** 0.8 * (0.55 + 0.45 * fv))
    front = np.clip((fv - 0.8) / 0.1, 0.0, 1.0) * np.clip(1.0 - np.abs(fu - 0.5) / 0.42, 0.0, 1.0)
    rub = np.maximum(rub, 0.85 * front)
    edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)).astype(float)
    tarnish = np.exp(-edge / 22.0) * (1.0 - rub)
    cx = np.minimum(xx, w - 1 - xx).astype(float)
    cy = np.minimum(yy, h - 1 - yy).astype(float)
    tarnish = np.maximum(tarnish, np.exp(-np.hypot(cx, cy) / 45.0))
    rng = np.random.default_rng(2077)
    scratch = np.zeros((h, w))
    for _ in range(700):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        ang = math.pi / 2 + rng.normal(0.0, 0.35)     # mostly along v, the feet's slide
        ln, k = rng.uniform(3, 14), rng.uniform(0.2, 1.0)
        for s_ in np.linspace(-ln / 2, ln / 2, int(ln) * 2):
            px, py = int(x + s_ * math.cos(ang)), int(y + s_ * math.sin(ang))
            if 0 <= px < w and 0 <= py < h:
                scratch[py, px] = max(scratch[py, px], k)
    return rub, scratch * rub, tarnish


def footstool_albedo(albedo_png: bytes, j, binbuf) -> bytes:
    """The chair's albedo with the footstool's plate made here: dull brass, tarnish, the boots' wear (PLATE_*)."""
    import numpy as np
    from PIL import Image, ImageFilter
    im = Image.open(io.BytesIO(albedo_png)).convert("RGB")
    box = footstool_plate(j, binbuf, im.size)
    plate = im.crop(box)
    a = np.array(plate).astype(np.float32)
    pad = 36      # mirrored at its edge, so the wood round the plate doesn't darken the blur
    big = Image.fromarray(np.pad(a, ((pad, pad), (pad, pad), (0, 0)), mode="reflect").astype(np.uint8), "RGB")
    blur = np.array(big.filter(ImageFilter.GaussianBlur(12))).astype(np.float32)[pad:-pad, pad:-pad]
    tack = a.mean(2) < blur.mean(2) - 25.0       # ChatGPT's tacks: much darker than round them
    halo = np.array(Image.fromarray(tack.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(5))) / 255.0
    rub, scratch, tarnish = plate_wear(box)
    tarnish = np.maximum(tarnish, np.clip(halo * 2.5, 0.0, 1.0) * (1.0 - rub))
    rng = np.random.default_rng(2078)
    grain = np.array(Image.fromarray(np.uint8(np.clip(128 + 40 * rng.standard_normal(a.shape[:2]), 0, 255))).filter(ImageFilter.GaussianBlur(0.8)))
    out = np.broadcast_to(np.array(PLATE_BRASS), a.shape).copy() + ((grain - 128.0) / 40.0 * PLATE_GRAIN)[..., None]
    out += (np.array(PLATE_TARNISH) - out) * (0.85 * tarnish)[..., None]
    out += (np.array(PLATE_RUBBED) - out) * (0.7 * rub)[..., None]
    out += 16.0 * scratch[..., None]
    out = np.where(tack[..., None], a * 0.8, out)
    plate = Image.fromarray(np.clip(np.rint(out), 0, 255).astype(np.uint8), "RGB")
    im.paste(plate, box[:2])
    buf = io.BytesIO()
    im.save(buf, format="PNG", optimize=False)
    return buf.getvalue()


def footstool_orm(orm_png: bytes, j, binbuf) -> bytes:
    """The chair's ORM with the footstool's brass half metal and a little rougher (FOOTSTOOL_METAL)."""
    import numpy as np
    from PIL import Image, ImageFilter
    im = Image.open(io.BytesIO(orm_png)).convert("RGB")
    a = np.array(im).astype(np.float32)
    fs = uv_mask(j, binbuf, {"footstool"}, im.size)
    rest = uv_mask(j, binbuf, {n["name"] for n in j["nodes"] if "mesh" in n} - {"footstool"}, im.size)
    # The island's padding too (mip bleed), never another part's texels.
    grown = np.array(Image.fromarray(fs.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(9))) > 0
    sel = grown & ~rest
    met = a[..., 2] / 255.0
    a[..., 1] = np.where(sel, np.minimum(255.0, a[..., 1] + 255.0 * FOOTSTOOL_ROUGH_ADD * met), a[..., 1])
    a[..., 2] = np.where(sel, a[..., 2] * FOOTSTOOL_METAL, a[..., 2])
    box = footstool_plate(j, binbuf, im.size)
    rub, _, tarnish = plate_wear(box)
    u0, v0, u1, v1 = box
    a[v0:v1, u0:u1, 1] += 255.0 * (0.12 * tarnish - 0.15 * rub)     # rubbed smoother, tarnish duller
    a[v0:v1, u0:u1, 2] *= 1.0 + 0.3 * rub - 0.4 * tarnish           # rubbed brass a little more metal
    out = io.BytesIO()
    Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGB").save(out, format="PNG", optimize=False)
    return out.getvalue()


def outputs(ref: str):
    """Every file this writes: {path: bytes}, and the faults found."""
    files, faults = {}, []
    todo = [(k, s, kit_file) for k, s in PROPS.items()] + [(k, s, loose_file) for k, s in LOOSE.items()] + [("barber_clock", {"src": "barber_clock"}, None)]
    for kid, spec, make in todo:
        src = spec["src"]
        if kid == "barber_clock":
            glb = git_bytes(ref, "assets/props/models/barber_clock.glb")
        else:
            glb_ref, glb_dir = (CHAIR_REF, CHAIR_DIR) if kid == "barber_chair" else (spec.get("ref", ref), spec.get("dir", SRC_DIR))
            glb = git_bytes(glb_ref, f"{glb_dir}/{src}/{src}.glb")
        j, binbuf = read_glb(glb)
        files[MODELS / f"{kid}.glb"] = strip_images(glb, kid)
        maps_ref, maps_dir = (LOOK_REF, LOOK_DIR) if kid in LOOK_PROPS else (spec.get("ref", ref), spec.get("dir", SRC_DIR))
        if kid in BOILER_PROPS:
            maps_ref, maps_dir = BOILER_REF, BOILER_DIR
        if kid in PLUSH_PROPS:
            maps_ref, maps_dir = PLUSH_REF, PLUSH_DIR
        if kid == "barber_chair":
            maps_ref, maps_dir = CHAIR_MAPS_REF, CHAIR_MAPS_DIR
        for m in ("albedo", "orm"):
            files[MODELS / f"{kid}_{m}.png"] = git_bytes(maps_ref, f"{maps_dir}/{src}/{src}_{m}.png")
        if kid == "barber_chair":
            files[MODELS / f"{kid}_orm.png"] = footstool_orm(files[MODELS / f"{kid}_orm.png"], j, binbuf)
            files[MODELS / f"{kid}_albedo.png"] = footstool_albedo(files[MODELS / f"{kid}_albedo.png"], j, binbuf)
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
