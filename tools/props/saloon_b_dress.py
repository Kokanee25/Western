"""Saloon B's props placed (#950): batches S1, S2 and S3 (#866, #879, #892) written into saloon B's spec
as its `dressing` (config/buildings/saloon_b.json), the route the doctor's office uses
(#844: SpecBuilding._dressing -> PropDressing, so the valley and every lab read one placement). Where each
goes: experiments/prop_lab/README.md "Saloon B, batch S1", "S2", "S3"; docs/briefs/saloon-design.md "The
props B needs". The stage's props (#903) are #941's, room_6 (the dressing room) and the stage #902's.

    python3 tools/props/saloon_b_dress.py      # rewrites the spec's dressing, the bar's line and the use points it moves

Spec space (#1644: 42 ft wide, experiments/building_lab/saloon_b/narrow.py): x from the yard (east) wall, z back from Main Street, the dressing's y over the ground floor
(0.95 over the walk's edge); a prop faces +Z at facing 0 (facing 90: +Z turned to +X). The bar moves 0.5 m
off the back bar (x 1.75 -> 2.25) so the bartender's work board (0.56 deep) leaves him a 0.72 m aisle; the
drinkers, the bar's lamps and the use points that stood on a prop move with it (all here).
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import booze  # noqa: E402  (the game's own brands, #1222)

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SPEC = os.path.join(ROOT, "config/buildings/saloon_b.json")

STAGE = 0.76     # the stage's boards over the ground floor (#1917: down from the dance hall, #902's 4.72)
UP = 3.96        # the upper floor over the ground floor (4.91 - 0.95)
CELLAR = -2.87   # the cellar's flags (-1.92) over the ground floor
JOIST_UNDER = 3.635   # the dance floor's and rooms' joists' underside over the ground floor (4.585)
TIE_UNDER = 7.31      # the trusses' ties' underside (8.26)
LAMP_FOOT = 1.01      # a hanging lamp's hook is 1.0 over its foot: 1 cm under what it hangs from
BAR_X = 2.45     # #1917: 0.2 m west, the aisle behind it 0.93 m (it was 0.73: one man, the barkeep, filled it)
BAR_Z = [5.65, 8.65]   # #1917: two sections, 20 ft, z 4.15-10.15: under the whole of Payday Night's panel (6.71-10.06), the stage's steps past its end
BACK_BAR_Z = [3.15, 5.65, 8.15, 10.65]
COUNTER = 0.99   # the back bar's counter top
SHELF0 = 1.465   # its lower shelves' top
BAR_TOP = 1.095
CARD_TOP = 0.77


def joist_z(z):
    """The nearest joist's z: they run along x at 0.305, the dance floor's from z 0.157, the upper hall's
    from 13.417, the rooms' from 15.297 (measured off the built frame)."""
    z0 = 15.297 if z > 15.24 else 13.417 if z > 13.36 else 0.157
    k = round((z - z0) / 0.305)
    return round(z0 + 0.305 * k, 3)


def e(id_, kit, at, facing=0, **kw):
    d = {"id": id_, "kit": kit, "at": [round(v, 3) for v in at], "facing": facing}
    d.update(kw)
    return d


# --- The booze on it (#1222, docs/briefs/booze.md): the saloon's own brands (grade S), Ashby's on the top
# shelf (its bottles refilled from the barrel: the label warns about it), bitters by the glass, a few
# bottled lagers, Riedl's kegs and a Burnt Hollow barrel. Each bottle a shape's kit and its brand's label.
Q, F, BIT, GIN, BEER, STONE = "quart", "quart_flint", "square", "gin", "beer", "stone"
FL = "flask"
LOWER = [  # the back bar's lower shelves, a row of five a bay (S1's left bays, then S5's right ones); round 1's
    # critic: "every bottle is the same bottle": quarts mixed with pints, bitters, gin, beer and clear glass
    [(Q, "burnt_hollow"), (FL, "burnt_hollow"), (Q, "belle_of_larue"), (BIT, "quill"), (F, "ashby")],
    [(Q, "cuthbert"), (BEER, "zeitler"), (GIN, "van_oorst"), (Q, "carriere"), (FL, "burnt_hollow")],
    [(BIT, "quill"), (Q, "pettibone"), (BIT, "corlew"), (F, "ashby"), (Q, "tinderbox")],
    [(BEER, "zeitler"), (BEER, "riedl"), (STONE, "holcombe"), (Q, "burnt_hollow"), (FL, "burnt_hollow")],
    [(Q, "pettibone"), (FL, "burnt_hollow"), (GIN, "van_oorst"), (Q, "carriere"), (BIT, "quill")],
    [(Q, "belle_of_larue"), (BEER, "riedl"), (Q, "stoner_blunt"), (STONE, "holcombe"), (Q, "cuthbert")],
    [(F, "ashby"), (Q, "burnt_hollow"), (BIT, "corlew"), (FL, "burnt_hollow"), (Q, "tinderbox")],
    [(BEER, "riedl"), (Q, "carriere"), (GIN, "van_oorst"), (Q, "pettibone"), (BIT, "quill")],
]
UPPER = [(F, "ashby"), (F, "ashby"), (Q, "burnt_hollow"), (F, "ashby"), (Q, "pettibone"), (F, "ashby"),
         (Q, "belle_of_larue"), (F, "ashby")]   # the top shelves, two at a time round each decanter


def booze_row(pairs):
    """A row's `kits` and `variants` from (shape, brand) pairs."""
    return {"kits": [booze.kit_of(sh) for sh, _ in pairs], "variants": [booze.variant_of(sh, b) for sh, b in pairs]}


def bottle(id_, shape, brand, at, facing=0, **kw):
    return e(id_, booze.kit_of(shape), at, facing, variant=booze.variant_of(shape, brand), **kw)


def s1():
    out = []
    for i, z in enumerate(BAR_Z):
        # No arm rail on the bar's top (Sean, #1041: the brass rail is for the feet; the bar's own
        # foot rail is drawn with the arm rail's tube).
        out.append(e("work_board_%d" % i, "work_board", [BAR_X - 0.585, 0.0, z], 270,
                     use="the bartender's work board, its back on the bar's back boards (x 2.16)"))
    for i, z in enumerate([4.7, 6.6, 8.5]):
        out.append(e("slat_mat_%d" % i, "slat_mat", [1.12, 0.0, z], 90))
    # The back bar: the till and scales by it, a decanter each end, rows of glasses at the counter's
    # front (clear of its columns' bases, x < 0.36), a row of bottles on one shelf a section.
    out.append(e("till", "till_drawer", [0.47, COUNTER, 6.2], 90, use="the till on the back bar (no cash register in 1882 Colorado)"))
    out.append(e("gold_scales", "gold_scales", [0.5, COUNTER, 7.4], 90))
    out.append(e("decanter_0", "decanter", [0.52, COUNTER, 4.6], 0))
    out.append(e("decanter_1", "decanter", [0.52, COUNTER, 9.9], 0))
    out.append({"id": "shots_back", "row": {"kits": ["shot_glass"], "count": 6, "step": [0, 0, 0.09], "jitter": [0.008, 0.008, 0]},
                "at": [0.55, COUNTER, 7.85], "facing": 0})
    out.append({"id": "schooners_back", "row": {"kits": ["schooner"], "count": 6, "step": [0, 0, 0.11], "jitter": [0.008, 0.008, 0]},
                "at": [0.55, COUNTER, 10.2], "facing": 0})
    for i, c in enumerate(BACK_BAR_Z):
        out.append({"id": "bottles_%d" % i, "row": dict(booze_row(LOWER[i]), count=5, step=[0, 0, 0.17], jitter=[0.01, 0.02, 30]),
                    "at": [0.3, SHELF0, c - 0.95], "facing": 90})
    # On the bar's top, where the drinkers stand (glasses on the bar for Payday Night's dust).
    for i, (kit, z) in enumerate([("shot_glass", 4.6), ("schooner", 5.8), ("schooner", 7.0), ("shot_glass", 8.2), ("shot_glass", 9.4)]):
        out.append(e("bar_glass_%d" % i, kit, [BAR_X + 0.25, BAR_TOP, z], 0))
    out.append(bottle("bar_bottle", Q, "burnt_hollow", [BAR_X + 0.15, BAR_TOP, 8.8], 0))
    # The hanging lamps: two rows of three under the dance floor's joists (they swing when it works and
    # fall with it: the sawn girder's panel is z 6.7-10.1), lit by the clock, no shadows (the room's
    # reflector lamps cast them). #1644: the second row over the card tables between the girders.
    for i, (x, z) in enumerate([(3.4, 3.6), (3.4, 6.9), (3.4, 10.2), (5.9, 2.8), (5.9, 5.7), (5.9, 8.6)]):
        out.append(e("hanging_lamp_%d" % i, "hanging_lamp", [x, JOIST_UNDER - LAMP_FOOT, joist_z(z)], 0,
                     light=0.33, shadows=False, energy=1.0))
    # The dance hall's two, hung from a truss's tie (z 6.1) over the dancers.
    for i, x in enumerate([2.5, 5.0]):
        out.append(e("dance_lamp_%d" % i, "hanging_lamp", [x, TIE_UNDER - LAMP_FOOT, 6.1], 0,
                     light=0.33, shadows=False, energy=1.0))
    out.append(e("box_stove", "box_stove", [7.31, 0.0, 4.1], 0, use="between the west girder's posts (#1644: the cross aisle kept clear), its door toward the card tables, its pipe short of the joists"))
    # #1917: faro and the wheel up in the card room over the corner (the old office): the bank by the dance hall's
    # wall, the dealer into the room (-z), the lookout high at his elbow; the wheel on the dance hall's wall.
    out.append(e("faro_bar", "faro_table", [8.6, UP, 2.0], 0, use="faro_bank: the card room's bank"))
    out.append(e("faro_bar_chair", "chair", [8.6, UP, 1.3], 0))
    out.append(e("lookout_bar", "lookout_stool", [9.35, UP, 1.2], 330))
    out.append(e("wheel", "wheel_of_fortune", [7.375, UP + 1.9, 4.1], 90, use="wheel: on the card room's wall to the dance hall, its middle at 1.9 m"))
    for i, (x, z) in enumerate([(8.38, 17.4), (6.99, 17.1)]):
        out.append(e("shaded_lamp_%d" % i, "hanging_lamp_shaded", [x, JOIST_UNDER - LAMP_FOOT, joist_z(z)], 0,
                     light=0.33, shadows=False, energy=1.2))
    # The piano on the back wall between the arch and the stair hall's door, its stool before it.
    out.append(e("piano", "upright_piano", [9.8, 0.0, 12.98], 180, use="the bar room's upright, its back to the back wall"))
    out.append(e("piano_stool", "piano_stool", [9.8, 0.0, 12.3], 0, use="piano"))
    # Cards and chips on the tables in play; No Law's (8.2, 6.4; #1917) set for the game: glasses and a bottle.
    # (#1644: the two new tables, O2's, are bare till O2 dresses them.)
    for i, (x, z) in enumerate([(8.2, 6.4), (9.1, 10.55), (6.0, 2.9), (5.95, 5.9)]):
        out.append(e("deck_%d" % i, "card_deck", [x - 0.12, CARD_TOP, z - 0.1], 20 + 35 * i))
        out.append(e("chips_%d" % i, "chip_stacks", [x + 0.18, CARD_TOP, z + 0.14], 10 * i))
    out.append(e("no_law_glass_0", "shot_glass", [7.92, CARD_TOP, 6.6], 0))
    out.append(e("no_law_glass_1", "shot_glass", [8.48, CARD_TOP, 6.15], 0))
    out.append(bottle("no_law_bottle", Q, "pettibone", [8.22, CARD_TOP, 6.48], 0))
    return out


# --- S5 (#1030): the walls -------------------------------------------------------------------------

SHELF1 = 1.965   # the back bar's upper shelves' top
# The bar-room nude's place (#1030 step 8, from #1032's pictures): beside the back bar, on the yard wall's
# front corner (z 0.1 to 1.9: no window, the room's whole width to see it across), its middle 2.3 m up.
# Over the back bar there's 0.56 m to the joists: no room above it.
NUDE_PLACE = [0.11, 2.3, 1.0]


def s5_back_bar():
    """The back bar stocked as a bar's was: every bay's two shelves (S1 filled one shelf a section),
    a row of whiskey on the lower, and on the upper the house's decanter among more bottles."""
    out = []
    for i, c in enumerate(BACK_BAR_Z):
        # The right bay's lower shelf (S1's row is the left's).
        out.append({"id": "bottles_r%d" % i, "row": dict(booze_row(LOWER[4 + i]), count=5, step=[0, 0, 0.17], jitter=[0.012, 0.02, 40]),
                    "at": [0.3, SHELF0, c + 0.24], "facing": 90})
        for side, z0 in (("l", c - 0.95), ("r", c + 0.24)):
            k = (2 * i + (side == "r")) * 2
            out.append({"id": "bottles_up%s%d" % (side, i), "row": dict(booze_row(UPPER[k % 8:k % 8 + 2]), count=2, step=[0, 0, 0.15], jitter=[0.012, 0.02, 40]),
                        "at": [0.29, SHELF1, z0], "facing": 90})
            out.append(e("decanter_up%s%d" % (side, i), "decanter", [0.3, SHELF1, z0 + 0.36], 0))
            out.append({"id": "bottles_up%s%d_b" % (side, i), "row": dict(booze_row(UPPER[(k + 2) % 8:(k + 2) % 8 + 2]), count=2, step=[0, 0, 0.15], jitter=[0.012, 0.02, 40]),
                        "at": [0.29, SHELF1, z0 + 0.53], "facing": 90})
    return out


def s5():
    """S5 (#1030): what hangs on saloon B's walls, and the stage's and dressing room's props (#903)."""
    out = s5_back_bar()
    # The regulator on the bar room's back wall by the bar's end, its dial ~1.87 m up, where the bartender
    # and the drinkers read it (between the store room's door, x 0.82-1.73, and the lamp at 4.5).
    out.append(e("clock", "wall_clock", [2.9, 1.2, 13.36], 180, use="the bar room's clock: the town's time (#789)"))
    # Trophies: a deer's head over the store room's door, a longhorn's skull over the arch to the gaming
    # room (the Studio's of 2026-10-24, the porch's twin; #1917: over the stage's proscenium now the arch is walled), another head on the front wall's pier between
    # the second and third windows (x 7.02-8.09, its lamp under it at 7.6; #1644).
    out.append(e("deer_head_door", "deer_head", [1.27, 2.72, 13.36], 180))
    out.append(e("steer_skull_arch", "steer_skull", [9.0, 3.0, 13.36], 180))
    out.append(e("deer_head_front", "deer_head", [7.55, 2.6, 0.1], 0))
    # The house's Winchester on pegs over the back bar, between two sections' crests.
    out.append(e("rifle", "rifle_pegs", [0.1, 3.27, 6.9], 90, use="the bartender's gun, over the back bar"))
    # Spittoons along the bar's front between the drinkers' places (#1917: 4.6, 5.8, 7.0, 8.2, 9.4), clear
    # of the two before the barkeep's posts (5.2, 8.8: where you stand to be served), one past each end.
    for i, z in enumerate([4.0, 6.4, 7.6, 10.05]):
        out.append(e("spittoon_%d" % i, "spittoon", [BAR_X + 0.57, 0.0, z], 37 * i))
    # Hat and coat pegs by the way in (the cut corner): on the side street's wall's pier past its void
    # (z 0-2.44) and before the first window (3.54).
    out.append(e("coat_pegs", "coat_pegs", [12.7, 1.7, 3.0], -90))
    # The change room's props (#903, #1917: the acts dress downstairs behind the stage): the mirror on the stair
    # hall's wall over the dressing table, the costume pegs on the store room's wall with the trunk at their
    # foot (open for the night), the screen in the back corner by the kitchen.
    out.append(e("dressing_mirror", "dressing_mirror", [9.61, 0.0, 17.9], -90))
    out.append(e("costume_pegs", "costume_pegs", [6.15, 1.72, 17.0], 90))
    out.append(e("trunk_room_6", "travelling_trunk", [6.58, 0.0, 17.0], 90, open="lid"))
    out.append(e("dressing_screen", "dressing_screen", [7.0, 0.0, 19.1], 0))
    for d in out:
        if d.get("use") is None:
            d.pop("use", None)
    return out


def s2():
    out = []
    # The dance hall's benches round its walls, clear of its doors to the balcony (front at x 2.74 and
    # 5.95), its windows (yard at z 3.66 and 9.14) and the stage's end (z > 10.9, #902). #1644: two, the
    # 24 ft hall's front has room for no more.
    for i, x in enumerate([1.15, 4.3]):
        out.append(e("bench_front_%d" % i, "wall_bench", [x, UP, 0.29], 0))
    for i, z in enumerate([1.7, 6.4]):
        out.append(e("bench_yard_%d" % i, "wall_bench", [0.29, UP, z], 90))
    out.append(e("bench_balcony", "wall_bench", [4.35, UP, -0.25], 180, use="the balcony over Main Street (Balcony Ambush's men)"))
    # The fiddler plays standing on the stage (his use point 5.06, 12.56; #1917: the bar room's): his fiddle and
    # bow laid on a chair at the stage's back, behind him (on the floor at his place they'd stand in it).
    out.append(e("fiddle_rest", "chair", [3.2, STAGE, 13.0], 180))
    out.append(e("fiddle", "fiddle", [3.25, 0.0, 13.0], 110, on="fiddle_rest"))
    out.append(e("fiddle_bow", "fiddle_bow", [3.25, 0.0, 13.0], 105, on="fiddle_rest", lift=0.09))
    out.append(e("handsaw", "handsaw", [3.6, 0.02, 20.9], 15, use="Payday Night's saw, in the store room till it's carried up the outside stair"))
    out.append(e("cookstove", "cookstove", [6.93, 0.0, 21.38], 180, use="the kitchen's range, its back to the back wall"))
    for i, (x, z) in enumerate([(4.6, 17.0), (5.0, 17.4), (4.6, 17.8)]):
        out.append(e("keg_%d" % i, "beer_keg_riedl", [x, 0.0, z], 20 * i, use="full kegs up from the cellar" if i == 0 else None))
    for d in out:
        if d.get("use") is None:
            d.pop("use", None)
    return out


def s3():
    out = []
    rack_slots = [[-0.865, 0.16], [-0.325, 0.16], [0.325, 0.16], [0.865, 0.16]]
    for name, x, y, z in [("store", 0.4, 0.0, 17.5), ("cellar", 0.76, CELLAR, 10.2)]:
        rid = "rack_%s" % name
        out.append(e(rid, "keg_rack", [x, y, z], 90, use="against the yard wall, tap ends out (+x)"))
        # The lower tier real kegs (12 bodies each), the rack's slots turned with it (facing 90:
        # its x along -z).
        for k, (sx, sy) in enumerate(rack_slots):
            out.append(e("%s_keg_%d" % (rid, k), "beer_keg_side_riedl", [x, y + sy, z - sx], 90))
    out.append(e("keg_floor_0", "beer_keg_side", [1.0, CELLAR, 13.0], 85))
    out.append(e("keg_floor_1", "beer_keg_side", [1.0, CELLAR, 13.7], 95))
    # The rented rooms (#1917: room 6 let again, room 3 the owner's office): a bed each, its head to the back wall.
    for i, (room, x, kit) in enumerate([("room_6", 1.48, "plank_bed"), ("room_4", 6.48, "plank_bed"), ("room_5", 3.7, "iron_cot")]):
        bz = 21.85 - 1.01 - 0.02 if kit == "plank_bed" else 21.85 - 0.96 - 0.02
        out.append(e("bed_%s" % room[-1], kit, [x, UP, bz], 180, use="%s_bed" % room))
        out.append(e("pot_%s" % room[-1], "chamber_pot", [x + 0.75, UP, 21.4], 30 * i))
    out.append(e("wash_room_3", "washstand", [0.4, UP, 17.5], 90, use="room 6's washstand on its yard wall (#1917: room 3's is the office's)"))
    out.append(e("basin_room_3", "wash_basin", [0.42, 0.0, 17.5], 0, on="wash_room_3"))
    out.append(e("pitcher_room_3", "wash_pitcher", [0.42, 0.0, 17.5], 200, on="basin_room_3", lift=0.014))
    # The owner's office (#1917: room 3, by the stair's head; the room over the corner is the card room): the
    # desk's back to the back wall under its window, his chair, the strongbox, a washstand on the east wall.
    out.append(e("owner_desk", "owner_desk", [10.1, UP, 21.39], 180, use="owner_desk: his flat-top, its back to the back wall"))
    out.append(e("owner_chair", "chair", [10.1, UP, 20.65], 0))
    out.append(e("strongbox", "strongbox", [11.2, UP, 18.5], -90))
    out.append(e("wash_office", "washstand", [8.98, UP, 17.5], 90))
    out.append(e("basin_office", "wash_basin", [9.0, 0.0, 17.5], 0, on="wash_office"))
    out.append(e("pitcher_office", "wash_pitcher", [9.0, 0.0, 17.5], 160, on="basin_office", lift=0.014))
    # Storage filled (#821): barrels and crates in the store room.
    out.append(e("whiskey_barrel_0", "whiskey_barrel_burnt_hollow", [5.5, 0.0, 14.2], 0))
    out.append(e("whiskey_barrel_1", "whiskey_barrel", [5.5, 0.0, 14.9], 40))
    out.append(e("water_barrel", "water_barrel", [5.5, 0.0, 21.2], 0))
    out.append(e("crate_0", "crate", [1.0, 0.0, 20.9], 5))
    out.append(e("crate_1", "crate", [1.0, 0.6, 20.9], 80, on="crate_0"))
    return out


# Use points that now stand on a prop or by one that moved (Checks.people_fit leaves a use point's
# `prop` out of its room).
USE = {
    # #1917: between the drinkers' places, so the man he serves stands between them; his reach as before
    # the bar moved (0.32 m off the work boards' front, x 1.57: test_drink's glass within 1.6 m of him).
    "barman_a": {"at": [1.25, 0.95, 5.2]},
    "barman_b": {"at": [1.25, 0.95, 8.8]},
    # The drinkers a metre or more either side of those posts (#1917, PR #1930's CI: at 0.6 m the man served
    # stood shoulder to shoulder with two, and the barkeep coming round to wipe his boots' mud found no way
    # in to it; test_manners_valley). The last stays at 9.4, off the stage steps' foot (z 10.17, x 2.5-3.5)
    # and the saloon woman's `room_bar_end` (test_valley_folk's fullest room).
    "drinker_1": {"at": [3.39, 0.95, 4.2]},
    "drinker_2": {"at": [3.39, 0.95, 6.2]},
    "drinker_3": {"at": [3.39, 0.95, 7.0]},
    "drinker_4": {"at": [3.39, 0.95, 7.8]},
    "drinker_5": {"at": [3.39, 0.95, 9.4]},
    "piano": {"at": [9.8, 0.95, 12.3], "facing": 0, "prop": "piano_stool"},
    "faro_bank": {"at": [8.6, 4.91, 1.3], "facing": 0, "prop": "faro_bar_chair"},
    "wheel": {"at": [8.2, 4.91, 4.1], "facing": -90},
    "stores": {"at": [1.6, 0.95, 17.5], "facing": -90},
    "cellar_kegs": {"at": [1.9, -1.92, 10.2], "facing": -90},
    "owner_desk": {"at": [10.1, 4.91, 20.65], "facing": 0, "prop": "owner_chair"},
    "room_6_bed": {"at": [1.48, 4.91, 20.82], "prop": "bed_6"},
    "room_4_bed": {"at": [6.48, 4.91, 20.82], "prop": "bed_4"},
    "room_5_bed": {"at": [3.7, 4.91, 20.87], "prop": "bed_5"},
}


def main():
    spec = json.load(open(SPEC))
    for f in spec["fixtures"]:
        if f["kit"] == "bar":
            f["at"][0] = BAR_X
            f["at"][1] = BAR_Z[0]
            f["repeat"]["count"] = len(BAR_Z)
    spec["lamps"]["on_bar"] = [[BAR_X + 0.05, 5.25], [BAR_X + 0.05, 9.65]]
    for u in spec["use_points"]:
        u.update(USE.get(u["id"], {}))
    dressing = spec.get("dressing", {})
    batches = dressing.get("batches", {})
    # (`stage` and `walks`, the lamps hung outside over the door and the walks, #2313, are kept by hand: left as they are)
    batches.update({"S1": s1(), "S2": s2(), "S3": s3(), "S5": s5()})
    spec["dressing"] = {
        "_doc": "#902: the stage's footlights and the dressing room's table, chair and lamp (`stage`). "
                "#950: saloon B's props, batches S1-S3 (#866, #879, #892), placed by the building's own build "
                "(SpecBuilding._dressing, PropDressing: the valley and every lab read this one placement). "
                "Written by tools/props/saloon_b_dress.py (edit it there and re-run). Each entry a kit prop at "
                "[x, y over the ground floor, z], turned `facing` degrees (a prop faces +Z); `on`, `lift`, `light`, "
                "`row`: PropDressing's doc. The upper floor is 3.96 over the ground floor, the stage 0.76 (#1917). "
                "#1030: batch S5, the walls (the back bar stocked, the wall clock, trophies, the rifle, spittoons, "
                "pegs) and the stage's and dressing room's props (#903).",
        "batches": batches,
    }
    open(SPEC, "w").write(json.dumps(spec, indent="\t", ensure_ascii=False))
    n = sum(len(v) for v in spec["dressing"]["batches"].values())
    print("saloon B dressed: %d entries" % n)


if __name__ == "__main__":
    main()
