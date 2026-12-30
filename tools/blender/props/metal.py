"""Props' metal (and their china, cloth and leather) the gun way (docs/briefs/prop-factory.md, #788).

The Colt's and the Winchester's surfaces (experiments/gun_lab/saa/saa_paint.py, win73_paint.py: their
node recipes adapted here) taught the factory how to make metal that reads as metal in the game's
light: each finish made from 3D noise in each part's own space (nothing stretches or repeats along a
long part), worn by its own shape (edges rubbed to what's under the finish: the Bevel node's
rounded normal parting from the face; hollows dark and duller: ambient occlusion within a few mm),
baked by Cycles as emission into one atlas a model, an albedo and an ORM (glTF's occlusion,
roughness, metal), which the game draws physically (`pbr:<model>`, PropModels.pbr): metallic 1, so
it mirrors the game's sky and lamps. No paid call.

A prop script builds its parts with common.py's shapes and calls

    export_baked(prop_id, [(part, finish), ...], size=1024)

which writes assets/props/models/<prop_id>.glb (the parts as objects, named as the kit file's
`"part"`s, on the atlas's UVs) and <prop_id>_albedo.png / _orm.png.

Each finish's evidence is its comment; a finish that isn't metal (china, oilcloth, ticking, wool) is
baked the same way, metal 0, so a prop is one atlas and one material.
"""
import math
import os

import common

# Each finish: how it's made (kind), its colour(s), roughness, metal, how much its edges wear.
# Bare metal is 0.8, not the guns' 1 (#788 round 2): the guns are judged outdoors and in the hand;
# indoors the game's rooms have no reflection probe yet (art's RoomReflections is the saloon's), and
# a full mirror there reflects the dark and reads black (the critic: "a black faceted font"). A
# fifth of diffuse keeps its colour; back to 1 when rooms take their own probe.
FINISHES = {
    # Black japan (asphaltum varnish stoved on): the finish of cast and wrought iron bedsteads and
    # hospital cots through the 1870s-80s (period trade catalogues' "japanned iron bedsteads"); a
    # varnish, so not metal, worn on its edges to the iron under it, a little rust in the wear.
    "japanned": {"kind": "coat", "color": (0.030, 0.027, 0.024), "under": (0.30, 0.29, 0.28), "rust": 0.35,
                 "rough": 0.32, "metal": 0.0, "metal_under": 1.0, "wear": 0.8},
    # Nickel plate on steel: surgical instruments from the late 1870s on were nickel-plated (cheaper
    # than silver, harder than bare polished steel); warm white-grey, a soft polish, rubbed through
    # to the steel only on the hardest-used edges.
    "nickel": {"kind": "plate", "color": (0.70, 0.68, 0.62), "under": (0.56, 0.56, 0.57), "rust": 0.0,
               "rough": 0.20, "metal": 0.8, "wear": 0.35},
    # Bright polished steel (a saw's blade, a probe's shaft): cool grey, fine polish lines, a faint
    # brown bloom in the hollows where it's been put away damp.
    "steel": {"kind": "plate", "color": (0.58, 0.58, 0.60), "under": (0.50, 0.50, 0.51), "rust": 0.25,
              "rough": 0.24, "metal": 0.8, "wear": 0.2},
    # Cast and sheet brass (a lamp's font and foot, a scale's pans): yellow, darkened to brown in
    # the hollows by tarnish, rubbed bright where hands go.
    "brass": {"kind": "plate", "color": (0.62, 0.46, 0.22), "under": (0.80, 0.64, 0.34), "rust": 0.0,
              "rough": 0.30, "metal": 0.8, "wear": 0.6, "tarnish": 0.55},
    # Tinplate (sheet iron dipped in tin): a lamp's reflector and a cheap tray; bright grey, mottled
    # dull, specks of rust where the tin's worn.
    "tin": {"kind": "plate", "color": (0.66, 0.66, 0.64), "under": (0.42, 0.33, 0.24), "rust": 0.5,
            "rough": 0.26, "metal": 0.8, "wear": 0.3, "mottle": 0.5},
    # Bright polished tin (a footlight's reflector, round 3 of #941): lighter and smoother than the
    # plain tinplate, so a curved reflector catches the lamp and reads as polished metal.
    "tin_bright": {"kind": "plate", "color": (0.86, 0.86, 0.84), "under": (0.60, 0.58, 0.54), "rust": 0.05,
                   "rough": 0.10, "metal": 0.8, "wear": 0.1, "mottle": 0.15},
    # White enamel on iron (enamelled hollow-ware, made in the US from the 1870s): a doctor's basin
    # and instrument tray; glossy, chipped black at its rims.
    "enamel": {"kind": "coat", "color": (0.83, 0.83, 0.80), "under": (0.05, 0.05, 0.06), "rust": 0.2,
               "rough": 0.12, "metal": 0.0, "metal_under": 1.0, "wear": 0.5},
    # White ironstone china (the common washstand set of the 1860s-80s, English and American
    # potteries): a creamy white glaze, faint crazing, no metal.
    "china": {"kind": "coat", "color": (0.87, 0.89, 0.91), "under": (0.70, 0.66, 0.58), "rust": 0.0,
              "rough": 0.08, "metal": 0.0, "wear": 0.05, "craze": 0.5},
    # Black glazed oilcloth ("American cloth") over horsehair: the covering of doctors' couches and
    # examining tables; a dull sheen, cracked and greyed where it's worn.
    "oilcloth": {"kind": "coat", "color": (0.040, 0.036, 0.034), "under": (0.20, 0.17, 0.14), "rust": 0.0,
                 "rough": 0.45, "metal": 0.0, "wear": 0.6, "craze": 0.8},
    # Dark olive-brown leather over horsehair, buttoned (the target's; round 3's red-brown merged with the walnut) (the 1880 Stohlmann catalogue's physician's table, the
    # Remick museum's): a dull sheen, darker in the buttons' pleats, rubbed paler where he leans.
    "leather": {"kind": "coat", "color": (0.10, 0.085, 0.05), "under": (0.24, 0.20, 0.13), "rust": 0.0,
                "rough": 0.62, "metal": 0.0, "wear": 0.6, "craze": 0.4},
    # Ebony (instrument handles until aseptic all-metal ones in the 1890s), and a knife's bone.
    "ebony": {"kind": "coat", "color": (0.045, 0.038, 0.033), "under": (0.10, 0.08, 0.06), "rust": 0.0,
              "rough": 0.35, "metal": 0.0, "wear": 0.3},
    # Blue-and-white striped ticking (a mattress's or pillow's cover, cotton twill) and a grey wool
    # blanket with a dark stripe at its ends (the army's and hospitals' issue): cloth, no metal.
    "ticking": {"kind": "stripes", "color": (0.74, 0.71, 0.62), "stripe": (0.13, 0.17, 0.30), "pitch": 0.03,
                "rough": 0.85, "metal": 0.0, "wear": 0.0},
    "wool": {"kind": "wool", "color": (0.36, 0.34, 0.31), "stripe": (0.16, 0.14, 0.13), "rough": 0.95,
             "metal": 0.0, "wear": 0.0},
    # Linen and cotton (a pillow's case, a towel, a dressing cloth): off-white, a fine weave, soiled
    # a little; no metal.
    "linen": {"kind": "coat", "color": (0.80, 0.78, 0.72), "under": (0.70, 0.66, 0.58), "rust": 0.0,
              "rough": 0.9, "metal": 0.0, "wear": 0.0},
    # The cobalt line printed under ironstone's rim (the Davenport set's band, refs/doctor/).
    "cobalt": {"kind": "coat", "color": (0.10, 0.16, 0.42), "under": (0.10, 0.16, 0.42), "rust": 0.0,
               "rough": 0.08, "metal": 0.0, "wear": 0.0},
    # Cork (a bottle's stopper, cut from cork oak bark): tan, open-pored, dull; darkened where it's
    # been handled and wet with what it stops.
    "cork": {"kind": "coat", "color": (0.52, 0.38, 0.24), "under": (0.34, 0.22, 0.12), "rust": 0.0,
             "rough": 0.9, "metal": 0.0, "wear": 0.4, "craze": 0.6},
    # What's in a bottle, seen through its glass (#805): a tincture's red-brown (laudanum, arnica, iron
    # chloride are all dark brown-red in alcohol), a syrup's darker amber, a powder's off-white (quinine
    # sulphate, potassium bromide and Epsom salts are white crystals; powdered rhubarb root
    # yellow-brown). Smooth liquids, a dull powder, glinting crystals.
    "tincture": {"kind": "coat", "color": (0.30, 0.09, 0.03), "under": (0.30, 0.09, 0.03), "rust": 0.0,
                 "rough": 0.1, "metal": 0.0, "wear": 0.0},
    "syrup": {"kind": "coat", "color": (0.22, 0.10, 0.03), "under": (0.22, 0.10, 0.03), "rust": 0.0,
              "rough": 0.1, "metal": 0.0, "wear": 0.0},
    "rhubarb": {"kind": "coat", "color": (0.52, 0.36, 0.14), "under": (0.52, 0.36, 0.14), "rust": 0.0,
                "rough": 0.95, "metal": 0.0, "wear": 0.0, "mottle": 0.4},
    "crystals": {"kind": "coat", "color": (0.86, 0.86, 0.84), "under": (0.86, 0.86, 0.84), "rust": 0.0,
                 "rough": 0.5, "metal": 0.0, "wear": 0.0, "mottle": 0.5},
    "powder": {"kind": "coat", "color": (0.80, 0.78, 0.72), "under": (0.80, 0.78, 0.72), "rust": 0.0,
               "rough": 0.95, "metal": 0.0, "wear": 0.0, "mottle": 0.3},
    # Wedgwood's white stoneware ("Wedgwood ware", the druggists' mortar from the 1770s on): a hard,
    # dense, unglazed buff-white body outside, a slight sheen where it's handled, its grinding bowl
    # inside rough and greyed by what's been ground in it.
    # (round 3's critic: speckled orange "clay" under the room's warm light: no mottle, a cooler white)
    "stoneware": {"kind": "coat", "color": (0.92, 0.92, 0.90), "under": (0.80, 0.79, 0.76), "rust": 0.0,
                  "rough": 0.62, "metal": 0.0, "wear": 0.12},
    # A turned hardwood handle (a pestle's: lignum vitae or boxwood): dark brown, oiled by the hand.
    # (the Met's Wedgwood pestle's is near black-brown: lignum vitae darkens with handling)
    "turned_wood": {"kind": "coat", "color": (0.16, 0.09, 0.05), "under": (0.30, 0.19, 0.10), "rust": 0.0,
                    "rough": 0.45, "metal": 0.0, "wear": 0.5},
    # Leather on a desk's writing bed (a roll-top's and a library table's: dyed skiver, often green or
    # red, tooled at its edge in gilt): green, rubbed through to brown where the arms rest.
    "desk_leather": {"kind": "coat", "color": (0.10, 0.17, 0.10), "under": (0.24, 0.20, 0.12), "rust": 0.0,
                     "rough": 0.55, "metal": 0.0, "wear": 0.7, "craze": 0.3},
    # Steam-bent beech stained to walnut (Thonet's chairs: "nussbaum" stain over beech, a thin shellac
    # polish): dark brown, rubbed through to the paler beech on the hoop and the seat's front.
    "bentwood": {"kind": "coat", "color": (0.17, 0.09, 0.05), "under": (0.42, 0.28, 0.15), "rust": 0.0,
                 "rough": 0.42, "metal": 0.0, "wear": 0.55},
    # Woven cane (split rattan, the No. 14's seat): honey-gold, its open weave's holes dark (the craze
    # lines here as the weave), darker where it's sat on.
    "cane": {"kind": "coat", "color": (0.60, 0.45, 0.22), "under": (0.30, 0.20, 0.09), "rust": 0.0,
             "rough": 0.6, "metal": 0.0, "wear": 0.2, "craze": 1.0},
    # Writing paper and an envelope gone cream with age, a ledger's marbled boards: paper, no metal.
    "paper": {"kind": "coat", "color": (0.80, 0.75, 0.62), "under": (0.66, 0.60, 0.48), "rust": 0.0,
              "rough": 0.9, "metal": 0.0, "wear": 0.2, "mottle": 0.4},
    # An inkwell's pressed glass with the ink in it: near black, glossy.
    "ink_glass": {"kind": "coat", "color": (0.05, 0.06, 0.08), "under": (0.2, 0.22, 0.24), "rust": 0.0,
                  "rough": 0.08, "metal": 0.0, "wear": 0.3},
    # --- D3 (#819) ---
    # Black wool broadcloth (a professional man's frock coat, 1870s-80s: fulled and napped so the weave
    # is hidden, a dull deep black that greys with dust and wear at the folds' crowns and the cuffs).
    "broadcloth": {"kind": "coat", "color": (0.040, 0.040, 0.046), "under": (0.15, 0.14, 0.13), "rust": 0.0,
                   "rough": 0.92, "metal": 0.0, "wear": 0.35, "mottle": 0.25},
    # Black fur felt (his hat): matte, dusty on the crown and the brim's edge.
    "felt": {"kind": "coat", "color": (0.050, 0.047, 0.045), "under": (0.20, 0.18, 0.15), "rust": 0.0,
             "rough": 0.96, "metal": 0.0, "wear": 0.3, "mottle": 0.3},
    # A hat's grosgrain silk band: black, a low sheen.
    "ribbon": {"kind": "coat", "color": (0.022, 0.022, 0.026), "under": (0.08, 0.08, 0.08), "rust": 0.0,
               "rough": 0.5, "metal": 0.0, "wear": 0.1},
    # Horn buttons (a coat's): near black, polished.
    "horn": {"kind": "coat", "color": (0.06, 0.045, 0.035), "under": (0.20, 0.15, 0.10), "rust": 0.0,
             "rough": 0.3, "metal": 0.0, "wear": 0.4},
    # Folded blankets (their `band`: where the end's stripe falls on the folded pile, the part's |x|):
    # the wards' grey with a dark band, a white with indigo bands (the hospitals' and the Hudson's Bay
    # pattern's kin), a brown.
    "wool_fold": {"kind": "wool", "color": (0.36, 0.34, 0.31), "stripe": (0.14, 0.12, 0.11), "rough": 0.95,
                  "metal": 0.0, "wear": 0.0, "band": (0.150, 0.158, 0.205, 0.197)},
    "wool_white": {"kind": "wool", "color": (0.74, 0.71, 0.63), "stripe": (0.12, 0.16, 0.34), "rough": 0.95,
                   "metal": 0.0, "wear": 0.0, "band": (0.165, 0.172, 0.200, 0.193)},
    "wool_brown": {"kind": "wool", "color": (0.27, 0.19, 0.12), "stripe": (0.10, 0.07, 0.05), "rough": 0.95,
                   "metal": 0.0, "wear": 0.0, "band": (0.140, 0.148, 0.215, 0.207)},
    # --- Saloon B, batch S1 (#866) ---
    # What's in the bar's glasses: whiskey (a deep amber) and lager under its head (pale gold, a
    # cream foam); drawn inside the see-through glass, glossy.
    "whiskey": {"kind": "coat", "color": (0.20, 0.075, 0.018), "under": (0.20, 0.075, 0.018), "rust": 0.0,
                "rough": 0.06, "metal": 0.0, "wear": 0.0},
    "beer": {"kind": "coat", "color": (0.42, 0.25, 0.05), "under": (0.42, 0.25, 0.05), "rust": 0.0,
             "rough": 0.06, "metal": 0.0, "wear": 0.0},
    "foam": {"kind": "coat", "color": (0.86, 0.82, 0.70), "under": (0.86, 0.82, 0.70), "rust": 0.0,
             "rough": 0.7, "metal": 0.0, "wear": 0.0},
    # Sheet zinc (a bar's work board, its sinks and drip board: the fixture catalogues' "zinc-lined"):
    # a dull blue-grey that whitens in blotches where water stands, rubbed brighter on its edges.
    "zinc": {"kind": "plate", "color": (0.50, 0.52, 0.53), "under": (0.66, 0.67, 0.67), "rust": 0.0,
             "rough": 0.48, "metal": 0.6, "wear": 0.35, "mottle": 0.7},
    # Cast iron black-leaded (stove polish, graphite rubbed on hot): near black with a dull sheen,
    # worn to grey iron on its edges and feet, rust where the mop's been.
    "cast_iron": {"kind": "coat", "color": (0.055, 0.054, 0.056), "under": (0.30, 0.29, 0.28), "rust": 0.45,
                  "rough": 0.55, "metal": 0.25, "metal_under": 0.8, "wear": 0.7},
    # Russia sheet iron (stovepipe): blue-black, mottled, rusting at its seams.
    "sheet_iron": {"kind": "plate", "color": (0.10, 0.10, 0.115), "under": (0.32, 0.27, 0.22), "rust": 0.6,
                   "rough": 0.5, "metal": 0.6, "wear": 0.3, "mottle": 0.4},
    # Sand in the stove's box, ash and grit trodden into it.
    # (#2132, the look audit: at 0.60 the box of sand read near paper-white under every lamp, "a light with no
    # source"; ash-grey stove sand at half; box_stove_albedo.png's sand halved in linear to match.)
    "sand": {"kind": "coat", "color": (0.30, 0.265, 0.20), "under": (0.21, 0.19, 0.16), "rust": 0.0,
             "rough": 0.95, "metal": 0.0, "wear": 0.0, "mottle": 0.6},
    # A hanging lamp's shade: green paint (chrome green) outside, chipped to the tin; white enamel inside.
    "shade_green": {"kind": "coat", "color": (0.05, 0.13, 0.07), "under": (0.45, 0.44, 0.40), "rust": 0.3,
                    "rough": 0.6, "metal": 0.0, "metal_under": 0.8, "wear": 0.45},
    # The shade's inside: white paint gone cream with the lamp's heat and smoke, dull.
    "enamel_dull": {"kind": "coat", "color": (0.70, 0.66, 0.55), "under": (0.30, 0.28, 0.25), "rust": 0.0,
                    "rough": 0.6, "metal": 0.0, "wear": 0.2},
    # Old brass (S1, round 1's critic: the bar's brass all one new gold): darker, tarnished brown in
    # its hollows and broadly, bright only where hands go.
    "brass_old": {"kind": "plate", "color": (0.42, 0.31, 0.14), "under": (0.70, 0.55, 0.28), "rust": 0.0,
                  "rough": 0.42, "metal": 0.8, "wear": 0.6, "tarnish": 0.8, "mottle": 0.5},
    # A duckboard's pine slats: grey-brown, slopped and trodden dark, rubbed pale on their edges.
    "slat_wood": {"kind": "coat", "color": (0.26, 0.20, 0.14), "under": (0.46, 0.38, 0.28), "rust": 0.0,
                  "rough": 0.85, "metal": 0.0, "wear": 0.7, "mottle": 0.6},
    # Red plush (a piano stool's seat), its nap rubbed bare and brown in the middle.
    "plush": {"kind": "coat", "color": (0.30, 0.045, 0.05), "under": (0.22, 0.13, 0.08), "rust": 0.0,
              "rough": 0.95, "metal": 0.0, "wear": 0.8},
    # Ivory-white (the case-keeper's beads), and the clay chips: white, red and blue.
    "ivory": {"kind": "coat", "color": (0.84, 0.80, 0.66), "under": (0.70, 0.64, 0.50), "rust": 0.0,
              "rough": 0.35, "metal": 0.0, "wear": 0.3},
    "clay_white": {"kind": "coat", "color": (0.80, 0.78, 0.72), "under": (0.62, 0.58, 0.50), "rust": 0.0,
                   "rough": 0.7, "metal": 0.0, "wear": 0.5},
    "clay_red": {"kind": "coat", "color": (0.50, 0.08, 0.06), "under": (0.62, 0.40, 0.32), "rust": 0.0,
                 "rough": 0.7, "metal": 0.0, "wear": 0.5},
    "clay_blue": {"kind": "coat", "color": (0.10, 0.15, 0.36), "under": (0.45, 0.45, 0.52), "rust": 0.0,
                  "rough": 0.7, "metal": 0.0, "wear": 0.5},
    # A card's patterned back (blue), its edges paper.
    "card_back": {"kind": "coat", "color": (0.36, 0.12, 0.09), "under": (0.74, 0.70, 0.60), "rust": 0.0,
                  "rough": 0.75, "metal": 0.0, "wear": 0.6, "mottle": 0.5},
    # A packing case's rough pine.
    "box_pine": {"kind": "coat", "color": (0.46, 0.34, 0.21), "under": (0.58, 0.46, 0.31), "rust": 0.0,
                 "rough": 0.88, "metal": 0.0, "wear": 0.5},
    # Batch S2 (#879). A handsaw's blade: steel gone dull grey with use, freckled and bloomed brown with
    # rust (a tool kept in a damp shed), bright only along its teeth and where it's wiped.
    "saw_steel": {"kind": "plate", "color": (0.26, 0.26, 0.27), "under": (0.55, 0.55, 0.56), "rust": 0.8,
                  "rough": 0.62, "metal": 0.5, "wear": 0.35, "mottle": 0.8},
    # (#1652, U13's critic: the wall saws in `steel` "pure black silhouettes": a bright plate at metal 0.8 mirrors the
    # dark wall boards it hangs on.) A hung saw's blade: grey steel dulled with handling and a light oil bloom, rough
    # enough to take the room's light as a grey of its own, freckled brown, bright along its teeth.
    # (#1675, U14's critic: "flat matte blue-grey, no shine of steel": a little more sheen, short of `steel`'s mirror.)
    # (#1692, U15's critic: "dark slate-blue, matte": at metal 0.45 it still mirrors the dark boards and the cold light: a
    # paler grey, metal 0.25, so most of what it shows is the room's light on grey steel, a warm freckle of rust.)
    "saw_hung": {"kind": "plate", "color": (0.56, 0.55, 0.53), "under": (0.70, 0.69, 0.67), "rust": 0.5,
                 "rough": 0.4, "metal": 0.25, "wear": 0.4, "mottle": 0.6},
    # (#1675, "no visible teeth") a saw's tooth line: filed bright, the steel's own grey-white, a narrow sheen.
    # (#1692: "toothless" still: the band 16 mm, near-white filed steel, metal 0.2 so it's lit, not a mirror of the wall.)
    "saw_teeth": {"kind": "plate", "color": (0.84, 0.84, 0.83), "under": (0.90, 0.90, 0.89), "rust": 0.05,
                  "rough": 0.3, "metal": 0.2, "wear": 0.3, "mottle": 0.2},
    # (#1652: the bar clamps in `cast_iron` read "thin black rails") a bar clamp's wrought bar and its jaws: dull grey
    # mill-scaled iron, rubbed brighter on its edges and the screw, rust in its hollows.
    "iron_grey": {"kind": "plate", "color": (0.24, 0.235, 0.23), "under": (0.46, 0.45, 0.44), "rust": 0.5,
                  "rough": 0.62, "metal": 0.4, "wear": 0.5, "mottle": 0.6},
    # Apple wood (the saw's handle): warm brown under an old varnish, worn pale and greasy where the hand goes.
    "apple_wood": {"kind": "coat", "color": (0.20, 0.10, 0.045), "under": (0.38, 0.24, 0.12), "rust": 0.0,
                   "rough": 0.55, "metal": 0.0, "wear": 0.5, "mottle": 0.4},
    # A fiddle's oil varnish: red-brown over golden spruce and maple, worn through to the pale wood
    # where the chin, the hand and the case go, darkened with rosin dust round the bridge.
    "fiddle_varnish": {"kind": "coat", "color": (0.19, 0.095, 0.04), "under": (0.50, 0.34, 0.15), "rust": 0.0,
                       "rough": 0.5, "metal": 0.0, "wear": 0.6, "mottle": 0.5},
    # Gut strings and a bow's white horse hair, greyed with rosin.
    "gut": {"kind": "coat", "color": (0.74, 0.70, 0.60), "under": (0.60, 0.55, 0.45), "rust": 0.0,
            "rough": 0.7, "metal": 0.0, "wear": 0.2},
    # --- The general store, batch G2 (#1172) ---
    # Boot leather (blacked calf, the stovepipe boot's: Ward's 1875 catalogue's "calf boots, pegged"):
    # near black with a dull wax sheen, creased and greyed at the ankle, rubbed brown at the toe.
    "boot_leather": {"kind": "coat", "color": (0.035, 0.028, 0.022), "under": (0.24, 0.15, 0.08), "rust": 0.0,
                     "rough": 0.5, "metal": 0.0, "wear": 0.55, "craze": 0.6},
    # Russet (undyed, oiled) leather: the cheaper work boot's, tan going brown where handled.
    "russet_leather": {"kind": "coat", "color": (0.30, 0.16, 0.07), "under": (0.45, 0.30, 0.16), "rust": 0.0,
                       "rough": 0.6, "metal": 0.0, "wear": 0.5, "craze": 0.4},
    # A buff wool felt (the wide-brimmed "plainsman" hats of the 1870s catalogues came in black, brown,
    # and a pale "silver belly" buff): matte, dust in the crease.
    "felt_buff": {"kind": "coat", "color": (0.50, 0.42, 0.30), "under": (0.36, 0.30, 0.22), "rust": 0.0,
                  "rough": 0.96, "metal": 0.0, "wear": 0.3, "mottle": 0.35},
    "felt_brown": {"kind": "coat", "color": (0.16, 0.10, 0.06), "under": (0.30, 0.22, 0.14), "rust": 0.0,
                   "rough": 0.96, "metal": 0.0, "wear": 0.3, "mottle": 0.35},
    # Manila hemp rope: straw-tan, darkened with handling and tar in its lay.
    "hemp": {"kind": "coat", "color": (0.50, 0.40, 0.24), "under": (0.32, 0.24, 0.14), "rust": 0.0,
             "rough": 0.92, "metal": 0.0, "wear": 0.4, "mottle": 0.6},
    # The coffee mill's paint (the Enterprise and Swift mills of the 1870s-90s: cast iron enamelled
    # vermilion, striped in gilt): a glossy red, chipped to the iron on the wheels' rims.
    "mill_red": {"kind": "coat", "color": (0.42, 0.05, 0.03), "under": (0.10, 0.10, 0.11), "rust": 0.2,
                 "rough": 0.32, "metal": 0.0, "metal_under": 0.8, "wear": 0.45},
    # A grocer's paper label pasted on a box's or a tin's end where no print shows: a plain brown kraft.
    "kraft": {"kind": "coat", "color": (0.48, 0.36, 0.22), "under": (0.40, 0.30, 0.18), "rust": 0.0,
              "rough": 0.85, "metal": 0.0, "wear": 0.2, "mottle": 0.4},
    # A cured ham in its muslin bag, as the grocers hung them (the general store, G3, #1182): a dull red-brown
    # with the cloth's weave greyed over it.
    "cured_ham": {"kind": "coat", "color": (0.20, 0.075, 0.045), "under": (0.50, 0.34, 0.24), "rust": 0.0,
                  "rough": 0.62, "metal": 0.0, "wear": 0.4, "mottle": 0.45},
    # --- The undertaker's, batch U2 (#1474) ---
    # His coffin stock: pine stained and varnished to pass for walnut (the plain coffin of an 1880s Western
    # undertaker: Habenstein and Lamers 1955; a stained softwood box, not the city's solid walnut). A warm mid
    # brown, not the near-black #1190 r1 drew: the grain shows through, worn paler on the mouldings' edges.
    # (#1477: at 0.30/0.15/0.07 the critic read every coffin black under the lamps: a lighter stained pine.)
    # (#1503: U5's critic "a flat tan-khaki with little grain; the target's warm, shiny orange-honey": the grain twice as
    # strong, the varnish glossier.)
    "coffin_wood": {"kind": "coat", "color": (0.50, 0.30, 0.15), "under": (0.66, 0.48, 0.30), "rust": 0.0,
                    "rough": 0.28, "metal": 0.0, "wear": 0.45, "grain": 0.85},
    # Planed pine left bare (trestles, the rack, the bins: shop furniture): pale yellow-tan, its grain and
    # knots plain, greyed with handling (#1190 r2: dark legs read as metal; these read as wood).
    # (#1487: at 0.56/0.42/0.26 the rack's top coffin read olive under the lantern: paler, the target's new pine boxes.)
    # (#1503: U5's critic read the rack's and the trestle coffin's pine "grey-beige, dull": warmer honey, its grain plain.)
    # (#1520, U10: the trestles still "pale, plastic, no grain": a little darker and more saturated (these are linear: 0.74/0.55/0.31
    # baked to a pale greyish 220/195/150), the grain full and a broad figure.)
    "pine_raw": {"kind": "coat", "color": (0.60, 0.39, 0.18), "under": (0.76, 0.57, 0.34), "rust": 0.0,
                 "rough": 0.7, "metal": 0.0, "wear": 0.4, "grain": 1.0, "grain_dark": 0.56, "grain_wide": 0.8},
    # (#1540, U11: the trestles still "near-white, grainless" after U10's darker `pine_raw`, baked 178/147/103: the target's
    # are dark and worn. Shop furniture handled for years: pine gone grey-brown with dirt and glue, the grain open and dark,
    # its edges rubbed paler. Its own finish (`pine_raw` is the stock's); `_y` and `_z` run its grain up and along z.)
    "pine_worn": {"kind": "coat", "color": (0.15, 0.092, 0.050), "under": (0.30, 0.20, 0.11), "rust": 0.0,
                  "rough": 0.75, "metal": 0.0, "wear": 0.55, "grain": 1.0, "grain_dark": 0.5, "grain_wide": 1.0,
                  "mottle": 0.7, "mottle_scale": 24.0},
    # The child's coffin's white lead paint over pine: a soft white, a little yellowed, chipped on the edges.
    "white_paint": {"kind": "coat", "color": (0.80, 0.79, 0.74), "under": (0.50, 0.38, 0.24), "rust": 0.0,
                    "rough": 0.5, "metal": 0.0, "wear": 0.4, "mottle": 0.25},
    # The casket's black broadcloth covering (the cloth-covered casket of the 1880s catalogues): a dull black
    # with a faint sheen and the nap's grey, so its shape still reads in a lamp's light.
    "casket_cloth": {"kind": "coat", "color": (0.055, 0.052, 0.056), "under": (0.16, 0.15, 0.15), "rust": 0.0,
                     "rough": 0.7, "metal": 0.0, "wear": 0.3, "mottle": 0.35},
    # Silver plate on britannia metal (coffin handles and plates, "silver-plated coffin trimmings" of the
    # trade catalogues): a cool white grey, tarnished dark in the hollows. (#1477: as a 0.8 mirror it reflected the
    # dark cellar and read black on the black cloth: brighter, a third metal, so the lamp's light shows its colour.)
    # (#1702, U17's critic: at 0.84 the handles read "bright white plastic bars": plate a year in a shop goes grey and
    # dull, bright only where it's handled: a greyer plate, more metal, tarnished.)
    "silver": {"kind": "plate", "color": (0.58, 0.57, 0.55), "under": (0.80, 0.80, 0.78), "rust": 0.0,
               "rough": 0.36, "metal": 0.6, "wear": 0.5, "tarnish": 0.55},
    # (#1702) The pall's fringe: silvered thread, dull, a grey that reads against the black crepe.
    "fringe": {"kind": "coat", "color": (0.50, 0.49, 0.47), "under": (0.62, 0.61, 0.59), "rust": 0.0,
               "rough": 0.6, "metal": 0.2, "wear": 0.2, "mottle": 0.5, "craze": 0.3},
    # The lining: white cotton sateen pleated (the "shirred" lining), a soft sheen, cream in the folds.
    # (#1487: at 0.86 with cream folds the critic read it grey in the parlour's light: whiter, the folds hardly darker.)
    "satin": {"kind": "coat", "color": (0.96, 0.95, 0.92), "under": (0.90, 0.88, 0.83), "rust": 0.0,
              "rough": 0.45, "metal": 0.0, "wear": 0.0, "mottle": 0.08},
    # The bier's cloth: black wool crepe (mourning crepe, its crimped dull surface), a little grey in the nap.
    "crepe": {"kind": "coat", "color": (0.050, 0.047, 0.050), "under": (0.14, 0.13, 0.13), "rust": 0.0,
              "rough": 0.95, "metal": 0.0, "wear": 0.25, "mottle": 0.5, "craze": 0.4},
    # Pond ice cut in winter: blue-white and glassy, milky where it froze fast, cracked through (bright lines).
    # (#1474's first render: at 0.64-0.84 it drew sugar-white under a lamp; #1477: at 0.36/0.52/0.64, its cracks
    # dark, the critic read grey stone: a clear pale blue between, its cracks and edges bright, `craze_light`.)
    # (Its first try at 0.50/0.71/0.88 drew white boxes under the warm lamps: bluer, so it stays blue in amber light.)
    # (#1487: 0.30/0.56/0.84 read as opaque blue cubes: a paler, greyer core under a `glass:ice_shell` dress, the
    # kit's bottle glass, a few mm proud: its edge thickens and catches the lamp, the way ice's faces do.)
    # (#1490: that paler core under the shell read "white opaque cubes, sugar or plaster": bluer and darker again, its worn faces
    # (`under`) no longer near white, the shell fainter, so the lamps' amber doesn't wash it white.)
    "ice": {"kind": "coat", "color": (0.30, 0.48, 0.66), "under": (0.62, 0.76, 0.86), "rust": 0.0,
            "rough": 0.05, "metal": 0.0, "wear": 1.0, "mottle": 0.45, "craze": 0.9, "craze_light": True},
    # (#1511, U8: four rounds of an opaque block, whatever its blue, read "opaque boxes": pond ice is clear at its rim and
    # milky only at its heart, where the last water froze round its air. The block is now a clear glass block
    # (`glass:ice_shell`, its edges melted round) round a smaller milky core, this: blue-white, bubbly, soft-edged, seen
    # through the glass; the sawdust shows through the clear rim.)
    "ice_core": {"kind": "coat", "color": (0.46, 0.60, 0.72), "under": (0.62, 0.74, 0.84), "rust": 0.0,
                 "rough": 0.45, "metal": 0.0, "wear": 0.6, "mottle": 0.8, "mottle_scale": 70.0, "craze": 0.5, "craze_light": True},
    # (#1503) Meltwater standing on the flags: dark and glassy, a little silt in it, so the lamps make it shine.
    # (#1506: near black, the critic read the heaps "flat brown squares, doormats": wet flags' grey, nearly mirror-smooth, so
    # the pool reads by its sheen and its lamp's highlight, not as a dark mat.)
    "meltwater": {"kind": "coat", "color": (0.20, 0.21, 0.22), "under": (0.24, 0.24, 0.23), "rust": 0.0,
                  "rough": 0.015, "metal": 0.0, "wear": 0.0, "mottle": 0.15},
    # (#1506) Galvanised sheet (a pail's): zinc over iron, its spangle a coarse pale mottle, dull enough that the cellar's
    # dark doesn't turn it black (the critic: "a dark bucket"; the target's bright galvanised).
    "galvanised": {"kind": "plate", "color": (0.74, 0.75, 0.74), "under": (0.60, 0.60, 0.59), "rust": 0.0,
                   "rough": 0.42, "metal": 0.45, "wear": 0.25, "mottle": 0.9, "mottle_scale": 90.0},
    # (#1506) Bleached linen and muslin, folded (the critic read U6's canvas boxes as "planks"): whiter than `linen`.
    "linen_white": {"kind": "coat", "color": (0.90, 0.89, 0.85), "under": (0.80, 0.78, 0.72), "rust": 0.0,
                    "rough": 0.92, "metal": 0.0, "wear": 0.2, "mottle": 0.25},
    # (#1506) A price board's black paint, rubbed grey where the chalk's been wiped; and the chalk.
    # (#1757) Printer's ink on a price list: a warm black, matte, a little worn where it was thumbed.
    "ink_print": {"kind": "coat", "color": (0.035, 0.03, 0.028), "under": (0.25, 0.22, 0.18), "rust": 0.0,
                  "rough": 0.9, "metal": 0.0, "wear": 0.15, "mottle": 0.4, "mottle_scale": 300.0},
    "chalkboard": {"kind": "coat", "color": (0.07, 0.075, 0.07), "under": (0.20, 0.20, 0.19), "rust": 0.0,
                   "rough": 0.85, "metal": 0.0, "wear": 0.5, "mottle": 0.7},
    "chalk": {"kind": "coat", "color": (0.86, 0.86, 0.82), "under": (0.70, 0.70, 0.68), "rust": 0.0,
              "rough": 0.95, "metal": 0.0, "wear": 0.3, "mottle": 0.8, "mottle_scale": 160.0},
    # (#1506) Hard maple (a handscrew's jaws and screws): pale, oiled and handled dark at the ends.
    # (#1517: U8's critic read the clamps "small grey stubs": paler, the honey of new maple.)
    # (#1540, U10's critic: the jaws "white plastic tabs" by the yard window: these are linear, 0.82 baked to ~233. A
    # handscrew is years old, oiled and handled to a mid brown, darkest at its ends (wear), its grain plain.)
    "maple": {"kind": "coat", "color": (0.36, 0.21, 0.09), "under": (0.17, 0.10, 0.045), "rust": 0.0,
              "rough": 0.5, "metal": 0.0, "wear": 0.7, "grain": 0.8, "grain_dark": 0.62},
    # (#1503) Sawdust shovelled out wet, dark with melt and soft-shiny.
    "sawdust_wet": {"kind": "coat", "color": (0.20, 0.11, 0.06), "under": (0.34, 0.21, 0.12), "rust": 0.0,
                    "rough": 0.6, "metal": 0.0, "wear": 0.6, "mottle": 1.0, "mottle_scale": 140.0, "flecks": 0.5},
    # (#1517) Pine just planed (the half-made coffin): paler and creamier than `pine_raw`'s handled stock, nearer the shavings.
    # (#1520, U10: "pale, almost plastic, no grain": a little darker and warmer, its grain full and broad.)
    # (#1547, U11's critic: the leant boards and coffin shells read "straw/thatch", "burlap/wicker": the fine streaks (~6 mm)
    # hash at room distance and the figure ran across boards stood on end (`common.grained` now). Planed pine reads by a
    # soft broad figure a few cm wide, long along the board, the fine grain faint: coarser, softer, fewer octaves.)
    "pine_fresh": {"kind": "coat", "color": (0.68, 0.45, 0.21), "under": (0.82, 0.63, 0.38), "rust": 0.0,
                   "rough": 0.7, "metal": 0.0, "wear": 0.3, "grain": 0.6, "grain_dark": 0.72, "grain_fine": 11.0,
                   "grain_detail": 2.0, "grain_wide": 0.65, "grain_wide_across": 2.6},
    # (#1547) The same stock board to board: one a shade redder and darker (heartwood), one paler (sapwood).
    "pine_heart": {"kind": "coat", "color": (0.56, 0.33, 0.14), "under": (0.74, 0.52, 0.30), "rust": 0.0,
                   "rough": 0.7, "metal": 0.0, "wear": 0.3, "grain": 0.6, "grain_dark": 0.7, "grain_fine": 11.0,
                   "grain_detail": 2.0, "grain_wide": 0.7, "grain_wide_across": 2.2},
    "pine_sap": {"kind": "coat", "color": (0.76, 0.55, 0.29), "under": (0.86, 0.69, 0.45), "rust": 0.0,
                 "rough": 0.7, "metal": 0.0, "wear": 0.3, "grain": 0.5, "grain_dark": 0.75, "grain_fine": 12.0,
                 "grain_detail": 2.0, "grain_wide": 0.55, "grain_wide_across": 3.0},
    # (#1547) Rough-sawn stock (not yet planed): greyer, duller, a coarse open figure.
    "pine_rough": {"kind": "coat", "color": (0.40, 0.27, 0.14), "under": (0.55, 0.42, 0.27), "rust": 0.0,
                   "rough": 0.9, "metal": 0.0, "wear": 0.4, "grain": 0.6, "grain_dark": 0.68, "grain_fine": 9.0,
                   "grain_detail": 2.0, "grain_wide": 0.7, "grain_wide_across": 2.4, "mottle": 0.4, "mottle_scale": 9.0},
    # (#1547, U11's critic: the bench "nearly bare, a smooth flat-brown painted top": the target's is oak worked for years,
    # dark with grime and glue, its front edge rubbed pale, dented and cut. Stains: broad dark blots (`stains`); the
    # knocks and cuts: a cell noise's small dark pits (`dents`).)
    # (#1552, U12's critic: still "flat, clean dark brown, no wear" at room light: the stains and dents are too fine and dark
    # on dark to carry. A shade lighter, broad paler wear along its front (`front_wear`), lighter amber glue drips (`glue`),
    # the stains fewer and softer. The surface's own layers (grime, oil, glue runs) are art's M3, #1631.)
    "bench_oak": {"kind": "coat", "color": (0.25, 0.16, 0.075), "under": (0.52, 0.38, 0.22), "rust": 0.0,
                  "rough": 0.6, "metal": 0.0, "wear": 0.9, "grain": 0.8, "grain_dark": 0.6, "grain_fine": 14.0,
                  "grain_detail": 2.0, "grain_wide": 0.6, "grain_wide_across": 3.5, "mottle": 0.6, "mottle_scale": 5.0,
                  "stains": 0.55, "dents": 0.8, "front_wear": 0.7, "front_band": (0.06, 0.34), "front_tone": (0.46, 0.33, 0.18),
                  "glue": 0.8},
    # (#1517) The bin's sawdust shovelled out with the melt: its red-brown, darker and soft-shiny with water (not
    # `sawdust_wet`'s near black, which read as flat brown cutouts on the flags).
    # (#1520, U10: "turtle-shaped pads": darker, coarser, its chips plainer.)
    "sawdust_melt": {"kind": "coat", "color": (0.21, 0.115, 0.06), "under": (0.42, 0.28, 0.16), "rust": 0.0,
                     "rough": 0.5, "metal": 0.0, "wear": 0.6, "mottle": 1.0, "mottle_scale": 90.0, "flecks": 0.85},
    # (#1503) Plane shavings: fresh pine curls, paler than the board, their grain along each curl.
    # (#1511: thin dark helices read "chain": wide ribbons, paler, the near-white of fresh-planed pine.)
    # (#1520, U10: near-white ribbons read "crumpled paper": pine's honey, the grain plain, its edges (wear) darker, not paler.)
    # (#1540) A drift's hollows, between the curls: the same pine in its own shade.
    # (#1692: with `shaving` paler, the core between the curls a shade under it, not brown-black: less hollow grime.)
    "shaving_deep": {"kind": "coat", "color": (0.56, 0.36, 0.15), "under": (0.46, 0.29, 0.11), "rust": 0.0,
                     "rough": 0.7, "metal": 0.0, "wear": 0.2, "grime": 0.4, "grain": 0.6, "mottle": 0.6, "mottle_scale": 120.0},
    # (#1540) Dry sawdust under a rip cut: fresh pine's, fine, a little paler than the board.
    "sawdust_dry": {"kind": "coat", "color": (0.62, 0.41, 0.19), "under": (0.74, 0.55, 0.32), "rust": 0.0,
                    "rough": 0.9, "metal": 0.0, "wear": 0.3, "mottle": 0.8, "mottle_scale": 150.0, "flecks": 0.6},
    # (#1738, U20's critic: the soaked heaps under the table in `sawdust_melt` "dark, glossy, loaf-shaped: croissants, dung or
    # clotted blood; sawdust would be pale, loose, lower than the floor's tone"): sawdust thrown down and soaked, still sawdust's
    # tan-brown, matte, coarse with chips. (#1757: darker; no longer drawn, the wet heaps are `sawdust_damp`.)
    "sawdust_soaked": {"kind": "coat", "color": (0.24, 0.14, 0.07), "under": (0.40, 0.27, 0.15), "rust": 0.0,
                       "rough": 0.93, "metal": 0.0, "wear": 0.3, "mottle": 0.9, "mottle_scale": 150.0, "flecks": 0.7, "grime": 0.4},
    # (#1757, U20's round 2: the soaked mound read "flat orange-brown stains"): a wet heap's top, sawdust only a little
    # darker than dry, gritty with flecks; the soak (`sawdust_soaked`) only at its foot.
    # (U21's round 1 "orange blobs": less orange, nearer pine sawdust's buff.)
    "sawdust_damp": {"kind": "coat", "color": (0.46, 0.37, 0.24), "under": (0.60, 0.51, 0.36), "rust": 0.0,
                     "rough": 0.92, "metal": 0.0, "wear": 0.35, "mottle": 0.9, "mottle_scale": 220.0, "flecks": 0.8},
    # (#1540) Broomcorn: the sewn broom's straws, straw-gold gone grey-brown at the worn foot.
    "broomcorn": {"kind": "coat", "color": (0.50, 0.38, 0.15), "under": (0.24, 0.18, 0.09), "rust": 0.0,
                  "rough": 0.8, "metal": 0.0, "wear": 0.6, "grain": 0.9, "grain_dark": 0.55, "grain_axis": "y"},
    # (#1675, U14's critic: "grey-white flakes" under the room's cold light: the target's blond, warmer and a shade deeper.)
    # (#1692, U15's critic: "chunky flakes in tan, brown and near-black": the dark was the bake's (empty texels, `fill`;
    # a 0.6 mm curl is all "edge" to a 2.5 mm bevel, worn to `under`; its inside a 1-2 cm hollow, grimed near-black).
    # Fresh pine's blond: paler, its edges barely darker, no grime in the curl, the grain faint.)
    "shaving": {"kind": "coat", "color": (0.74, 0.50, 0.22), "under": (0.66, 0.43, 0.17), "rust": 0.0,
                "rough": 0.6, "metal": 0.0, "wear": 0.2, "grime": 0.15, "grain": 0.5, "grain_dark": 0.8, "grain_wide": 0.5, "mottle": 0.2},
    # The embalming table's tray: sheet zinc scrubbed pale and dull (the plain `zinc` mirrors the dark cellar and read black).
    # (#1490: at 0.62 the tray and the cooler's case read cream-white "like paper" under the warm lamps: a mid grey,
    # streakier, its scrubbed patches only a little paler.)
    # (#1503: U5's critic read the tray "matte felt": its colour kept, a metal's sheen: more metal, smoother, less blotched,
    # so the lamp draws a highlight along it.)
    "zinc_scrubbed": {"kind": "plate", "color": (0.42, 0.44, 0.45), "under": (0.52, 0.53, 0.53), "rust": 0.0,
                      "rough": 0.26, "metal": 0.8, "wear": 0.3, "mottle": 0.55},
    # (#1709, U18's critic on U17: the table's tray "dark painted wood with decal stains, should be grey zinc": at 0.8 metal
    # the tray gives back the dark cellar and the warm lamp, so it read brown. The tray only (the cooler keeps `zinc_scrubbed`):
    # a paler grey, a third metal, so its own colour carries and the lamp still draws a sheen along it; whiter where it's scrubbed.
    # (#1738, U19's critic, under the lantern: the tray "warm brown wood, not a grey zinc tray, no metal sheen": at half metal
    # it still gave back the warm planks and lamp. Its own cool grey carries it: a sixth metal, a little paler and bluer,
    # less grime in its hollows, a soft sheen (rough 0.34) the lamp draws along it.)
    # (#1738, U20's critic: still "a pale tan board, the same warm beige as the flags": a grey under a warm lamp is beige. Its grey
    # cooler and a shade darker than the flags, more metal and smoother, so the lamp draws a sheen along it and it parts from them.)
    "zinc_tray": {"kind": "plate", "color": (0.44, 0.49, 0.54), "under": (0.62, 0.66, 0.70), "rust": 0.0,
                  "rough": 0.24, "metal": 0.4, "wear": 0.4, "mottle": 0.4, "grime": 0.3},   # (#1721, U18's: "matte grey, no sheen")
    # (#1709) The casket's broadcloth over the coffin_rect (U17's critic: "a flat matte slab, no sheen"): wool broadcloth is
    # fulled and its nap cropped and pressed, so it takes a soft sheen along a face and greys where it's rubbed (the edges).
    "broadcloth": {"kind": "coat", "color": (0.062, 0.060, 0.066), "under": (0.21, 0.20, 0.21), "rust": 0.0,
                   "rough": 0.46, "metal": 0.0, "wear": 0.55, "mottle": 0.3},
    # (#1721, U18's critic on `broadcloth`: "glossy, hard-edged, a lacquered trunk or piano finish"): the casket's own cloth, the
    # nap rougher so the lamp draws no gloss along it, greyer where it's rubbed at the edges and corners.
    "casket_broadcloth": {"kind": "coat", "color": (0.052, 0.050, 0.056), "under": (0.22, 0.21, 0.22), "rust": 0.0,
                          "rough": 0.68, "metal": 0.0, "wear": 0.6, "mottle": 0.35},
    # (#1738, U19's critic on `casket_broadcloth`: still "smooth black lacquer, a hard gloss sheen on the lid, no weave"): a
    # nap that scatters the lamp (rough 0.93, the bake's cavities rougher still), a charcoal black not a void, so the
    # casket's form shows, and a fine twill-like mottle (a nap's tufts) that reads as cloth from the showroom's door.
    # (#1738, Sean's showroom review: "a flat silhouette: a very dark charcoal, never pure black, with grain, dust and edge
    # wear so the panels and bevels catch light"): lifted to charcoal, the nap's grain a fine streak along each panel, the
    # edges rubbed to grey, a little dust on what faces up, and a soft sheen (0.84) the lamp draws along a bevel.
    "casket_nap": {"kind": "coat", "color": (0.092, 0.088, 0.090), "under": (0.30, 0.29, 0.285), "rust": 0.0,
                   "rough": 0.84, "metal": 0.0, "wear": 0.9, "mottle": 0.6, "mottle_scale": 420.0, "flecks": 0.2,
                   "grain": 0.35, "grain_dark": 0.7, "grain_fine": 90.0, "grain_detail": 2.0, "dust": 0.45},
    # (#1721, U18's critic: the casket's handles "small dark bars, invisible against the black"; the reference's "bright silver
    # bar handles, its most visible feature"): silver plate kept bright on a casket for sale, a little tarnish in the hollows.
    "silver_bright": {"kind": "plate", "color": (0.76, 0.75, 0.73), "under": (0.88, 0.88, 0.86), "rust": 0.0,
                      "rough": 0.26, "metal": 0.55, "wear": 0.3, "tarnish": 0.3},
    # (#1721) The casket's upholstery tacks: plated heads gone dull grey, so a row reads only close, not as white piping.
    "tack_dull": {"kind": "plate", "color": (0.30, 0.29, 0.28), "under": (0.46, 0.45, 0.43), "rust": 0.0,
                  "rough": 0.45, "metal": 0.5, "wear": 0.2, "tarnish": 0.6},
    # (#1721) The hair wreath's mourning frame, ebonised (pearwood stained black and polished), worn brown at its edges;
    # its ground black silk velvet, matte; the flowers of flaxen hair, paler than the loops (`hair_fair`).
    "ebonised": {"kind": "coat", "color": (0.035, 0.030, 0.028), "under": (0.24, 0.16, 0.10), "rust": 0.0,
                 "rough": 0.38, "metal": 0.0, "wear": 0.3, "mottle": 0.2},
    "velvet_black": {"kind": "coat", "color": (0.030, 0.028, 0.030), "under": (0.09, 0.085, 0.09), "rust": 0.0,
                     "rough": 0.9, "metal": 0.0, "wear": 0.1, "mottle": 0.3},
    "hair_flaxen": {"kind": "coat", "color": (0.80, 0.68, 0.46), "under": (0.90, 0.82, 0.62), "rust": 0.0,
                    "rough": 0.5, "metal": 0.0, "wear": 0.4, "mottle": 0.45, "mottle_scale": 120.0},
    # (#1709) Old India rubber tube (U17's critic: the pump's hose "a red wire"): a dull brown-red gone dark with use.
    "rubber_old": {"kind": "coat", "color": (0.27, 0.085, 0.055), "under": (0.38, 0.17, 0.11), "rust": 0.0,
                   "rough": 0.62, "metal": 0.0, "wear": 0.35, "mottle": 0.45},
    # (#1709) A hair wreath's hair (Victorian mourning work: a family's hair looped over wire): mid and light brown, a
    # little sheen, so it reads against its cream ground from across the parlour (U17's: "a red square").
    "hair_brown": {"kind": "coat", "color": (0.36, 0.22, 0.11), "under": (0.58, 0.42, 0.24), "rust": 0.0,
                   "rough": 0.5, "metal": 0.0, "wear": 0.6, "mottle": 0.6, "mottle_scale": 120.0},
    "hair_fair": {"kind": "coat", "color": (0.62, 0.48, 0.28), "under": (0.78, 0.66, 0.44), "rust": 0.0,
                  "rough": 0.5, "metal": 0.0, "wear": 0.5, "mottle": 0.5, "mottle_scale": 120.0},
    # Sawdust packing (pine and fir from the mill, gone red-brown wet with meltwater).
    # (#1487: 0.60/0.29/0.13 read as orange sand: darker red-brown, a coarse mottle of chips and clots.)
    "sawdust": {"kind": "coat", "color": (0.34, 0.19, 0.10), "under": (0.50, 0.34, 0.20), "rust": 0.0,
                "rough": 0.97, "metal": 0.0, "wear": 0.6, "mottle": 1.0, "mottle_scale": 140.0, "flecks": 0.6},
    # Red India rubber tubing (an embalmer's pump's hoses, #1477): a dull brick red, a little sheen.
    "rubber_red": {"kind": "coat", "color": (0.50, 0.12, 0.08), "under": (0.62, 0.22, 0.14), "rust": 0.0,
                   "rough": 0.5, "metal": 0.0, "wear": 0.2, "mottle": 0.3},
    # Willow wicker round a carboy (#1477): pale straw-tan, its weave the rings' geometry, darker in the gaps.
    "wicker": {"kind": "coat", "color": (0.66, 0.52, 0.32), "under": (0.76, 0.64, 0.44), "rust": 0.0,
               "rough": 0.85, "metal": 0.0, "wear": 0.3, "mottle": 0.4},
    # A lamp's chimney and a bottle are drawn by the game's glass, not baked: this is only their
    # place on the atlas (a dark neutral, if anything shows it).
    "glass": {"kind": "coat", "color": (0.20, 0.21, 0.20), "under": (0.20, 0.21, 0.20), "rust": 0.0,
              "rough": 0.05, "metal": 0.0, "wear": 0.0},
}
# (#1540) Wood whose grain runs up (a leg: `_y`) or along z (a beam across: `_z`), from its finish along x.
for _w in ("pine_worn", "pine_raw", "maple", "pine_fresh", "pine_heart", "pine_sap", "pine_rough"):
    FINISHES[_w + "_y"] = dict(FINISHES[_w], grain_axis="y")
    FINISHES[_w + "_z"] = dict(FINISHES[_w], grain_axis="z")
# (#1738, U20's critic: the trestles' feet "blurred grey-blue tips with a faint halo, hovering over the boards": the bake's edge
# wear rubbed each sole's rim to `under`, a pale line at the floor. A leg's foot is the darkest of it, scuffed with floor dirt:
# the lowest few cm darkened (`foot_dirt`: the part's own height band, from its sole up), over the wear.)
FINISHES["pine_worn_foot"] = dict(FINISHES["pine_worn_y"], foot_dirt=(-0.012, 0.035, 0.85))

# U22 (#1794): the front rooms' goods. Linear colours, as every finish here.
# The fine casket's rosewood finish (the catalogues' "rosewood": a red-brown French polish over a figured wood, often a
# stained hardwood): deep red-brown, its grain dark and wide, a soft shine; rubbed paler on the mouldings' edges.
FINISHES.update({
    "rosewood": {"kind": "coat", "color": (0.20, 0.068, 0.035), "under": (0.42, 0.20, 0.10), "rust": 0.0,
                 "rough": 0.24, "metal": 0.0, "wear": 0.25, "grain": 1.0, "grain_dark": 0.45, "grain_wide": 0.9},
    # Heavy black wool for the viewing room's drapes: a matte charcoal with the weave's grey, never pure black.
    "drape_black": {"kind": "coat", "color": (0.040, 0.037, 0.040), "under": (0.12, 0.11, 0.11), "rust": 0.0,
                    "rough": 0.92, "metal": 0.0, "wear": 0.2, "mottle": 0.45, "mottle_scale": 60.0},
    # The showroom's drapes: a dark bottle-green wool rep (the 1880s parlour's), a little faded on its folds' crowns.
    "drape_green": {"kind": "coat", "color": (0.030, 0.075, 0.045), "under": (0.09, 0.14, 0.09), "rust": 0.0,
                    "rough": 0.88, "metal": 0.0, "wear": 0.35, "mottle": 0.4, "mottle_scale": 80.0},
    # A black holland roller blind (linen stiffened and glazed): dull black, a faint sheen.
    "holland_black": {"kind": "coat", "color": (0.035, 0.034, 0.036), "under": (0.10, 0.10, 0.10), "rust": 0.0,
                      "rough": 0.6, "metal": 0.0, "wear": 0.15, "mottle": 0.3},
    # Tasselled cord, a dull old gold.
    "cord_gold": {"kind": "coat", "color": (0.34, 0.23, 0.09), "under": (0.50, 0.38, 0.18), "rust": 0.0,
                  "rough": 0.6, "metal": 0.15, "wear": 0.3, "mottle": 0.5},
    # Black horsehair upholstery (the period's commonest seat cover): woven black with a hard sheen, so a lamp picks out its
    # buttons and rolls.
    "horsehair": {"kind": "coat", "color": (0.032, 0.030, 0.030), "under": (0.12, 0.11, 0.10), "rust": 0.0,
                  "rough": 0.42, "metal": 0.0, "wear": 0.3, "mottle": 0.35, "mottle_scale": 140.0},
    # Wax candles: white tallow-free wax gone cream, soft and waxy.
    "wax": {"kind": "coat", "color": (0.86, 0.82, 0.70), "under": (0.92, 0.88, 0.78), "rust": 0.0,
            "rough": 0.4, "metal": 0.0, "wear": 0.1, "mottle": 0.15},
    # Evergreens for the wreath: cedar and ivy, dark blue-green, the leaves' undersides paler.
    "evergreen": {"kind": "coat", "color": (0.025, 0.065, 0.032), "under": (0.08, 0.14, 0.07), "rust": 0.0,
                  "rough": 0.55, "metal": 0.0, "wear": 0.4, "mottle": 0.6, "mottle_scale": 90.0},
    # White everlastings and lilies: a creamy white, the petals' bases a little green-yellow.
    "petal_white": {"kind": "coat", "color": (0.82, 0.80, 0.70), "under": (0.72, 0.74, 0.52), "rust": 0.0,
                    "rough": 0.6, "metal": 0.0, "wear": 0.3, "mottle": 0.3},
})


class G:
    """A small node-graph builder (the Colt's, saa_paint.py)."""

    def __init__(self, mat):
        self.nt = mat.node_tree
        self.nt.nodes.clear()
        self.N, self.L = self.nt.nodes, self.nt.links

    def node(self, kind, **inputs):
        n = self.N.new(kind)
        for k, v in inputs.items():
            if hasattr(v, "is_linked") or hasattr(v, "links"):
                self.L.new(v, n.inputs[k])
            else:
                n.inputs[k].default_value = v
        return n

    def math(self, op, a, b, clamp=False):
        n = self.N.new("ShaderNodeMath")
        n.operation = op
        n.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                self.L.new(v, n.inputs[i])
        return n.outputs[0]

    def mix(self, fac, a, b, blend="MIX"):
        n = self.N.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = blend
        for name, v in (("Factor", fac), ("A", a), ("B", b)):
            if isinstance(v, (int, float)):
                n.inputs[name].default_value = v
            elif isinstance(v, tuple):
                n.inputs[name].default_value = (*v, 1.0) if len(v) == 3 else v
            else:
                self.L.new(v, n.inputs[name])
        return n.outputs["Result"]

    def noise(self, vec, scale, detail=6.0, rough=0.55, distort=0.0):
        n = self.N.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        n.inputs["Roughness"].default_value = rough
        n.inputs["Distortion"].default_value = distort
        self.L.new(vec, n.inputs["Vector"])
        return n.outputs["Fac"]

    def maprange(self, v, a, b, c=0.0, d=1.0):
        n = self.N.new("ShaderNodeMapRange")
        n.inputs["From Min"].default_value = a
        n.inputs["From Max"].default_value = b
        n.inputs["To Min"].default_value = c
        n.inputs["To Max"].default_value = d
        self.L.new(v, n.inputs["Value"])
        return n.outputs["Result"]


def _node_tree(mat, look, img, mode):
    """mat's nodes for one bake: the albedo, or (occlusion, roughness, metal), into an Emission
    shader, the target image the active node (what Cycles bakes into)."""
    g = G(mat)
    out = g.node("ShaderNodeOutputMaterial")
    emit = g.node("ShaderNodeEmission")
    g.L.new(emit.outputs[0], out.inputs[0])
    obj = g.node("ShaderNodeTexCoord").outputs["Object"]  # metres, the part's own space
    # Wear: the edge (Bevel's rounded normal against the true one), broken up by noise.
    geo = g.node("ShaderNodeNewGeometry")
    bev = g.node("ShaderNodeBevel", Radius=0.0025)
    bev.samples = 8
    dot = g.N.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    g.L.new(geo.outputs["Normal"], dot.inputs[0])
    g.L.new(bev.outputs[0], dot.inputs[1])
    edge = g.maprange(dot.outputs["Value"], 0.998, 0.93)
    brk = g.maprange(g.noise(obj, 160.0, 6.0), 0.35, 0.65)
    wear = g.math("MULTIPLY", g.math("MULTIPLY", edge, brk, True), look["wear"])
    # Grime: the hollows.
    ao = g.N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.012
    ao.samples = 16
    cav = g.maprange(ao.outputs["AO"], 1.0, 0.35)
    tone = g.noise(obj, 18.0, 4.0)
    kind = look["kind"]
    r_var = g.math("MULTIPLY", g.noise(obj, 220.0, 3.0), 0.06)
    if kind in ("coat", "plate"):
        dark = tuple(c * 0.86 for c in look["color"])
        base = g.mix(tone, dark, look["color"])
        if look.get("grain"):
            # Wood's grain (#1474): noise stretched along the part's own X (its length: a board's, a coffin's wall),
            # fine dark streaks and broader lighter flitches.
            # (#1540, U11: the grain ran along the part's X only, so a trestle's legs (up) and beam (along z) took it across:
            # "grainless". `grain_axis` names the game axis the wood runs along: x, y (up: Blender's Z) or z (Blender's -Y).)
            ax = {"x": 0, "z": 1, "y": 2}[look.get("grain_axis", "x")]
            # (#1547: a part's own wood coordinates, `common.grained`, where it has them: a board on end, a slanted side.)
            gnode = g.N.new("ShaderNodeAttribute")
            gnode.attribute_name = "gco"
            wood = gnode.outputs["Vector"]

            def along(long_, short):
                return tuple(long_ if i == ax else short for i in range(3))
            # (#1547, U11's critic: planed boards read "straw", "burlap": the fine streaks, ~6 mm, fall to a hash at room
            # distance. `grain_fine` (across, per metre over 6) and `grain_wide_across` set the board's figure coarser.)
            mp = g.N.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = along(0.6, look.get("grain_fine", 26.0))
            g.L.new(wood, mp.inputs["Vector"])
            streak = g.maprange(g.noise(mp.outputs["Vector"], 6.0, look.get("grain_detail", 4.0), 0.5, 2.5), 0.42, 0.62, 0.0, look["grain"])
            base = g.mix(streak, base, tuple(c * look.get("grain_dark", 0.62) for c in look["color"]))
            if look.get("grain_wide"):
                # (#1520, U10: "pale, plastic, no grain" from 3-6 m: the fine streaks, ~6 mm, fall under a pixel there.)
                # Broad figure too: the growth rings' latewood a finger wide, darker, long along the board.
                mw = g.N.new("ShaderNodeMapping")
                mw.inputs["Scale"].default_value = along(0.35, look.get("grain_wide_across", 7.0))
                g.L.new(wood, mw.inputs["Vector"])
                band = g.maprange(g.noise(mw.outputs["Vector"], 4.0, 3.0, 0.55, 3.0), 0.5, 0.66, 0.0, look["grain_wide"])
                base = g.mix(band, base, tuple(c * 0.66 for c in look["color"]))
        if look.get("mottle"):
            m = g.maprange(g.noise(obj, look.get("mottle_scale", 40.0), 5.0), 0.45, 0.7, 0.0, look["mottle"])
            base = g.mix(m, base, tuple(c * 0.78 for c in look["color"]))
        if look.get("stains"):
            # (#1547) Glue and grime blots: a low noise's peaks, near black.
            st = g.maprange(g.noise(obj, 3.2, 3.0, 0.6, 0.6), 0.56, 0.68, 0.0, look["stains"])
            base = g.mix(st, base, look.get("stain_tone", (0.05, 0.03, 0.015)))
        if look.get("dents"):
            # (#1547) Knocks and cuts: small cells' middles darker, scattered (not every cell).
            vd = g.N.new("ShaderNodeTexVoronoi")
            vd.inputs["Scale"].default_value = 55.0
            g.L.new(obj, vd.inputs["Vector"])
            pick = g.maprange(vd.outputs["Color"], 0.78, 0.8)
            pit = g.math("MULTIPLY", g.maprange(vd.outputs["Distance"], 0.18, 0.08, 0.0, look["dents"]), pick, True)
            base = g.mix(pit, base, tuple(c * 0.35 for c in look["color"]))
        if look.get("front_wear"):
            # (#1552, U12's critic: the bench's top "flat, clean dark brown, no wear" at room light) a bench is rubbed paler
            # along its front by years of arms, boards and planes, broadly, thinning back to its middle: the game's z (its
            # front, +z) is Blender's -Y; broken by a low noise so it's patches, not a stripe.
            sep = g.N.new("ShaderNodeSeparateXYZ")
            g.L.new(obj, sep.inputs[0])
            fz = g.math("MULTIPLY", sep.outputs["Y"], -1.0)
            f0, f1 = look.get("front_band", (0.05, 0.33))
            band = g.math("MULTIPLY", g.maprange(fz, f0, f1, 0.0, look["front_wear"]), g.maprange(g.noise(obj, 6.0, 3.0), 0.3, 0.7, 0.45, 1.0), True)
            base = g.mix(band, base, look.get("front_tone", look["under"]))
        if look.get("glue"):
            # (#1552) hide glue dried in drips and runs: amber-tan drops, lighter than the oak (not U12's near-black blots).
            vg = g.N.new("ShaderNodeTexVoronoi")
            vg.inputs["Scale"].default_value = 14.0
            g.L.new(obj, vg.inputs["Vector"])
            gp = g.maprange(vg.outputs["Color"], 0.86, 0.88)
            drop = g.math("MULTIPLY", g.maprange(vg.outputs["Distance"], 0.2, 0.1, 0.0, look["glue"]), gp, True)
            base = g.mix(drop, base, (0.40, 0.24, 0.085))
        if look.get("flecks"):
            # Coarse chips (#1487, the sawdust): a cell noise's cells, some lighter (fresh pine), some darker (soaked).
            vf = g.N.new("ShaderNodeTexVoronoi")
            vf.inputs["Scale"].default_value = 260.0
            g.L.new(obj, vf.inputs["Vector"])
            lit = g.maprange(vf.outputs["Color"], 0.72, 0.9, 0.0, look["flecks"])
            base = g.mix(lit, base, look["under"])
            drk = g.maprange(vf.outputs["Color"], 0.3, 0.12, 0.0, look["flecks"])
            base = g.mix(drk, base, tuple(c * 0.55 for c in look["color"]))
        if look.get("dust"):
            # (#1738) Dust settled on what faces up (Blender's +Z, the game's up), in soft drifts: a pale grey over the colour.
            nz = g.N.new("ShaderNodeSeparateXYZ")
            g.L.new(geo.outputs["Normal"], nz.inputs[0])
            up = g.maprange(nz.outputs["Z"], 0.55, 0.95)
            dd = g.math("MULTIPLY", up, g.maprange(g.noise(obj, 9.0, 4.0), 0.35, 0.7, 0.2, look["dust"]), True)
            base = g.mix(dd, base, look.get("dust_tone", (0.26, 0.25, 0.23)))
        if look.get("tarnish"):
            base = g.mix(g.math("MULTIPLY", cav, look["tarnish"]), base, (0.22, 0.15, 0.07))
        if look.get("craze"):
            # Fine crazing: thin dark lines of a cell noise's edges.
            vor = g.N.new("ShaderNodeTexVoronoi")
            vor.feature = "DISTANCE_TO_EDGE"
            vor.inputs["Scale"].default_value = 70.0
            g.L.new(obj, vor.inputs["Vector"])
            line = g.maprange(vor.outputs["Distance"], 0.03, 0.0, 0.0, look["craze"] * 0.35)
            # (ice's cracks catch the light: bright lines, `craze_light`, #1477; crazed varnish and crepe dark ones)
            base = g.mix(line, base, look["under"] if look.get("craze_light") else tuple(c * 0.55 for c in look["color"]))
        worn = g.mix(wear, base, look["under"])
        if look.get("foot_dirt"):
            f0, f1, k = look["foot_dirt"]
            fz = g.N.new("ShaderNodeSeparateXYZ")
            g.L.new(obj, fz.inputs[0])
            worn = g.mix(g.maprange(fz.outputs["Z"], f1, f0, 0.0, k), worn, (0.035, 0.026, 0.018))
        if look.get("rust"):
            spots = g.maprange(g.noise(obj, 260.0, 5.0, 0.6), 0.62, 0.78, 0.0, look["rust"])
            worn = g.mix(g.math("MULTIPLY", spots, g.math("ADD", wear, g.math("MULTIPLY", cav, 0.5))), worn, (0.24, 0.12, 0.05))
        mu = look.get("metal_under", look["metal"])  # a coat worn through to metal: metal there
        metal = look["metal"] if mu == look["metal"] else g.math("ADD", look["metal"], g.math("MULTIPLY", wear, mu - look["metal"]))
    elif kind == "stripes":
        sep = g.N.new("ShaderNodeSeparateXYZ")
        g.L.new(obj, sep.inputs[0])
        # Stripes along the mattress's length (the game's z, Blender's -Y): their pitch across it, on
        # Blender's X (Z is up there: round 2's stripes went round the tick in layers).
        wave = g.math("SINE", g.math("MULTIPLY", sep.outputs["X"], 2 * math.pi / look["pitch"]), 0.0)
        stripe = g.maprange(wave, 0.35, 0.55)
        base = g.mix(stripe, look["color"], look["stripe"])
        base = g.mix(g.math("MULTIPLY", g.noise(obj, 30.0, 5.0), 0.35), base, (0.45, 0.40, 0.32))  # soil
        worn = base
        metal = 0.0
    else:  # wool
        sep = g.N.new("ShaderNodeSeparateXYZ")
        g.L.new(obj, sep.inputs[0])
        nap = g.noise(obj, 900.0, 3.0, 0.6)
        base = g.mix(g.math("MULTIPLY", nap, 0.5), look["color"], tuple(c * 0.75 for c in look["color"]))
        # A dark band a hand from each end (|x| near the blanket's ends: the part's own X).
        ax = g.math("ABSOLUTE", sep.outputs["X"], 0.0)
        b0, b1, b2, b3 = look.get("band", (0.66, 0.68, 0.78, 0.76))
        band = g.math("MULTIPLY", g.maprange(ax, b0, b1), g.maprange(ax, b2, b3), True)
        worn = g.mix(band, base, look["stripe"])
        metal = 0.0
    if mode == "albedo":
        # (#1692: `grime` scales the hollows' dark: a curl's inside is a hollow 1-2 cm across, and baked near-black.)
        col = g.mix(g.math("MULTIPLY", cav, 0.55 * look.get("grime", 1.0)), worn, (0.03, 0.026, 0.022))
        g.L.new(col, emit.inputs["Color"])
    else:
        r = g.math("ADD", g.math("ADD", look["rough"], r_var), g.math("MULTIPLY", wear, 0.10))
        r = g.math("ADD", r, g.math("MULTIPLY", cav, 0.30), True)
        occ = g.maprange(ao.outputs["AO"], 0.3, 1.0, 1.0 - 0.45 * look.get("grime", 1.0), 1.0)
        comb = g.node("ShaderNodeCombineColor")
        g.L.new(occ, comb.inputs["Red"])
        g.L.new(r, comb.inputs["Green"])
        if isinstance(metal, float):
            comb.inputs["Blue"].default_value = metal
        else:
            g.L.new(metal, comb.inputs["Blue"])
        g.L.new(comb.outputs[0], emit.inputs["Color"])
    target = g.N.new("ShaderNodeTexImage")
    target.image = img
    uvb = g.N.new("ShaderNodeUVMap")
    uvb.uv_map = "bake"
    g.L.new(uvb.outputs["UV"], target.inputs["Vector"])
    g.N.active = target
    target.select = True


def _fill_empty(img):
    """(#1692) Spread the baked texels into the empty ones (the bake clears to alpha 0), nearest first, till none is left."""
    import numpy as np
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    have = px[..., 3] > 0.5
    if not have.any():
        return
    rgb = px[..., :3] * have[..., None]
    n = have.astype(np.float32)
    while not have.all():
        acc = np.zeros_like(rgb)
        cnt = np.zeros_like(n)
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                acc += np.roll(np.roll(rgb * have[..., None], dy, 0), dx, 1)
                cnt += np.roll(np.roll(have, dy, 0), dx, 1)
        new = (~have) & (cnt > 0)
        rgb[new] = acc[new] / cnt[new][:, None]
        have = have | new
    px[..., :3] = rgb
    px[..., 3] = 1.0
    img.pixels.foreach_set(px.ravel())


def export_baked(prop_id, parts, size=1024, recalc_normals=False, fill=False):
    """Write assets/props/models/<prop_id>.glb with its baked albedo and ORM: `parts` a list of
    (common.Part, finish name). One object a part (the kit file's `"part"`), on one atlas.
    `fill`: every texel the bake left empty takes its nearest baked neighbour's value (#1692: a pile of ~35k
    curl triangles packs into islands smaller than a texel, which bake nothing and read the atlas's black,
    occlusion 0 in the ORM: "near-black flakes")."""
    import bpy

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 16
    scene.render.bake.margin = 6
    objs = []
    mats = {}
    # Parts with no finish (None) aren't baked: their own UVs (`part.uvs`, a (u, v) a vertex: a
    # printed label on its own sheet) or none (a bottle's glass: the game's glass look); added after.
    plain = [(p, f) for p, f in parts if f is None]
    parts = [(p, f) for p, f in parts if f is not None]
    for part, finish in parts:
        verts = [(x, -z, y) for x, y, z in part.verts]  # game space -> Blender's (the exporter turns back)
        mesh = bpy.data.meshes.new(part.name)
        mesh.from_pydata(verts, [], part.faces)
        mesh.validate()
        if recalc_normals:
            # (a closed skin whose faces were wound by a winding path: outward by Blender's own test)
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(mesh)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(mesh)
            bm.free()
        for poly in mesh.polygons:
            poly.use_smooth = part.smooth
        # (#1547) The wood's own coordinates (`common.grained`), Blender's axes; the vertices' places where none.
        gco = mesh.attributes.new("gco", "FLOAT_VECTOR", "POINT")
        for k, (x, y, z) in enumerate(part.gco or part.verts):
            gco.data[k].vector = (x, -z, y)
        obj = bpy.data.objects.new(part.name, mesh)
        scene.collection.objects.link(obj)
        if finish not in mats:
            m = bpy.data.materials.new(finish)
            m.use_nodes = True
            mats[finish] = m
        obj.data.materials.append(mats[finish])
        objs.append(obj)
    # One atlas for every part.
    for ob in objs:
        lay = ob.data.uv_layers.new(name="bake")
        ob.data.uv_layers.active = lay
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objs:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=0.006, area_weight=0.0, correct_aspect=True)
    bpy.ops.uv.pack_islands(margin=0.006, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    os.makedirs(common.MODELS, exist_ok=True)
    out = {}
    for mode in ("albedo", "orm"):
        img = bpy.data.images.new("%s_%s" % (prop_id, mode), size, size, alpha=fill)
        img.colorspace_settings.name = "sRGB" if mode == "albedo" else "Non-Color"
        for finish, m in mats.items():
            _node_tree(m, FINISHES[finish], img, mode)
        bpy.ops.object.select_all(action="DESELECT")
        for ob in objs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.bake(type="EMIT", margin=6, use_clear=True)
        if fill:
            _fill_empty(img)
        path = os.path.join(common.MODELS, "%s_%s.png" % (prop_id, mode))
        img.filepath_raw = path
        img.file_format = "PNG"
        img.save()
        out[mode] = path
    # The atlas the only UVs the game reads (its UV1), the materials left out (PropModels.pbr is the
    # one material).
    for ob in objs:
        ob.data.uv_layers.remove(ob.data.uv_layers["UVMap"]) if "UVMap" in ob.data.uv_layers else None
        ob.data.uv_layers["bake"].name = "UVMap"
        ob.data.materials.clear()
    for part, _ in plain:
        mesh = bpy.data.meshes.new(part.name)
        mesh.from_pydata([(x, -z, y) for x, y, z in part.verts], [], part.faces)
        lay = mesh.uv_layers.new(name="UVMap")
        uvs = getattr(part, "uvs", None)
        if uvs:
            for poly in mesh.polygons:
                for li, vi in zip(poly.loop_indices, poly.vertices):
                    lay.data[li].uv = uvs[vi]
        mesh.validate()
        for poly in mesh.polygons:
            poly.use_smooth = part.smooth
        obj = bpy.data.objects.new(part.name, mesh)
        scene.collection.objects.link(obj)
    parts = parts + plain
    path = os.path.join(common.MODELS, prop_id + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_materials="NONE", export_yup=True,
                              export_apply=True, export_animations=False, export_normals=True)
    tris = sum(len(f) - 2 for p, _ in parts for f in p.faces)
    print("%s: %d parts, %d triangles, %d atlas -> %s" % (prop_id, len(parts), tris, size, os.path.relpath(path, common.ROOT)))
    return path
