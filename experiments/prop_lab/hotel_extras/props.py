"""The table integrate.py writes the hotel's extras from (#2178): one entry a prop ChatGPT made for the hotel on
chatgpt/hotel-day11 to -day61 that the review passed (and, from day 30, Sean: #2223). The verdicts, and the ones left out, are in README.md.

Each prop is the cheapest kind that still breaks as it should (Sean, 2026-12-23; docs/briefs/chatgpt-assets.md, "Three kinds of prop"):
- `members`, a structure: a thing whose parts matter. Its members as (pattern of part names, role[, extras]); every other part rides
  the member it touches most (or the one `on` names), in one mesh with it. `one` fuses parts into a member first ({name: pattern}).
- `whole`, a simple body or dressing of wood, stone or cloth: one member, one box, one mesh, so it's carved, burns, tips and falls as
  one thing (KitProp).
- `loose` (metal, leather) and `glass`: one rigid piece (LooseProp, GlassProp): knocked, dented and holed, or shattered whole.
Kinds of member aren't written here: integrate.py finds each one's place on the support ladder from what it touches.
"""

SEAT = {"share": 0.8, "hold": 0.05, "sway": 0.03}
GLASS = {"wood": "glass", "look": "glass:pane"}
IRON = {"wood": "iron"}
STONE = {"wood": "stone"}
CLOTH = {"wood": "canvas"}
LEATHER = {"wood": "leather"}
PAPER = {"wood": "paper"}

PROPS = {}


def members(kid, day, doc, wood, parts, src=None, **kw):
    PROPS[kid] = {"as": "structure", **dict(kind="members", day=day, src=src or kid, doc=doc, wood=wood, parts=parts, **kw)}


def whole(kid, day, doc, wood, role, src=None, solid=None, dressing=False, apart=(), **kw):
    """One member of every part but the clock's works and the panes (`apart`): `solid` the share of its box that's wood."""
    but = "|".join([*apart, "Hour", "Minute", "Collet", "PendulumBob", "Glass", "window"])
    PROPS[kid] = dict({"as": "dressing" if dressing else "simple body"}, kind="members", day=day, src=src or kid, doc=doc, wood=wood,
                      one={"body": f"(?!(?:{but})$).*"}, parts=[("body", role, {} if solid is None else {"solid": solid})], dress_to="body", **kw)


def loose(kid, day, doc, mass, src=None, **kw):
    """Metal, leather or cloth: knocked about and dented, never broken."""
    PROPS[kid] = {"as": "simple body", **dict(kind="loose", day=day, src=src or kid, doc=doc, mass=mass, **kw)}


def glass(kid, day, doc, mass, breaks, src=None, **kw):
    """Glass or china: `breaks` the meshes that go to shards, the rest kept `whole`."""
    PROPS[kid] = {"as": "simple body", **dict(kind="shatters", day=day, src=src or kid, doc=doc, mass=mass, breaks=breaks, **kw)}


# --- the office and the lobby ---------------------------------------------------------------------------------
whole("hotel_safe", 11, "The office's iron safe, 26 1/2 in wide and 38 in high on casters, painted black with a gilt line: the money and the guests' valuables. Shut (its door doesn't open yet). Iron: knocked and thrown, not cracked.", "iron", "base", solid=0.05)
whole("hotel_tariff", 11, "The house's rates, gilded on the back of black glass in a walnut frame on the lobby's wall: room and board by the day, hot baths.", "walnut", "panel", dressing=True, nails=[[-0.2, 0.2, None], [0.2, 0.2, None]])
whole("service_annunciator", 19, "The bell annunciator behind the desk, worked by pull wires (Ostrander 1882): fifteen numbered pointers, one a room, each turned when that room's cord is pulled, a 6 in gong over them; a walnut case, glazed. Its bell and pointers don't work yet.", "walnut", "panel", dressing=True, apart=["glass"], nails=[[-0.2, 0.15, None], [0.2, 0.15, None]])
members("ore_cabinet", 22, "The lobby's eight-sided glass case of ore from the district's mines, three samples on stands with written cards: the Baron's advertisement to guests with money.", "walnut",
        [("foot", "base", {"solid": 0.25}), ("floor", "panel", {"solid": 0.3}), ("crown_top", "top", {"solid": 0.3}), ("post_.", "post"), ("window_.", "glass", GLASS)],
        one={"foot": "base|plinth|apron_.", "crown_top": "top|cornice|cap|crown|frieze_."},
        on_re=[("(?:stand|sample|card)_.", "floor"), ("(?:pilaster|fillet)_(.)", r"post_\1")])
loose("gladstone_bag", 29, "A guest's leather travelling bag, 49 cm, with a brass lock and two clasps, scuffed at the corners.", 4.0)
loose("hat_case", 29, "A guest's leather hat case, 36 cm, a strap and a brass latch.", 1.6)
loose("brass_spittoon", 28, "A brass spittoon, 21 cm across, its funnel lifting out: beside the lobby's and the bar's seats.", 1.4,
      contents={"liquid": "spit", "litres": 0.25, "level": 0.4, "colour": [0.22, 0.15, 0.07]}, spills_below=0.3)

# --- the parlour ----------------------------------------------------------------------------------------------
members("parlour_mantel", 13, "The parlour's mantelpiece, 5 ft 6 in wide and 47 in high: a carved walnut surround with paired columns, a pale marble shelf, arch and slips (Charles Williams Sons, about 1880). The opening is shut for the summer by an iron plate and stands on an iron hearth plate (both ours), as a coal grate's was: the hotel has no chimney drawn there.", "walnut",
        [("side_1", "post", {"solid": 0.5}), ("side_2", "post", {"solid": 0.5}), ("head", "top", {"solid": 0.4})], shift=[0, 0.5965, 0], **{"as": "dressing"},
        one={"side_1": "(jamb|plinth|corbel|slip)_1|column_1_.|filet_0", "side_2": "(jamb|plinth|corbel|slip)_2|column_2_.|filet_1", "head": ".*"},
        add=[{"id": "summer_front", "kind": "post", "role": "panel", "wood": "iron", "look": "prop:plate_iron", "size": [0.77, 0.93, 0.006], "at": [0, 0.465, 0.075]},
             {"id": "hearth", "kind": "post", "role": "base", "wood": "iron", "look": "prop:plate_iron", "size": [1.4, 0.02, 0.4], "at": [0, 0.01, 0.475]},
             {"id": "hearth_back", "kind": "post", "role": "base", "wood": "iron", "look": "prop:plate_iron", "size": [0.75, 0.02, 0.2], "at": [0, 0.01, 0.175]}])
whole("mantel_clock", 14, "A black marble mantel clock with gilt mounts, 30 cm wide (Ingraham 1881), keeping the town's time.", "stone", "base", solid=0.5,
      clock={"centre": "Dial", "works": "body", "members": ["body"], "period": 0.5, "swing": 0.0})
loose("fire_irons", 13, "Shovel, tongs and poker on a brass stand, 58 cm high.", 4.2)
loose("fire_screen", 14, "A brass fan fire screen of thirteen leaves, open: it hides the empty grate in summer.", 2.6)
loose("bronze_ornaments", 14, "A bronze cup on a marble pedestal, 24 cm: one of the pair on the parlour's mantel.", 2.4, **{"as": "dressing"})
loose("coal_scuttle", 29, "A helmet coal scuttle in japanned iron and brass, half full of coal.", 5.5)
whole("parlour_rug", 23, "A hearth rug, 42 x 59 in of pile, a bordered pattern, fringed at both ends.", "canvas", "sheet", dressing=True)
members("square_piano", 21, "The parlour's square piano, 7 ft 4 in of rosewood on four turned legs, the keys open (an 1850s instrument, twenty-five years old and freighted in second-hand). Its case is boards that crack along their grain; the keys, strings and hinges ride it. It isn't played yet.", "walnut",
        [("leg_.", "leg", {"solid": 0.4}), ("bed", "base"), ("back", "panel"), ("end_.", "panel"), ("cheek_.", "panel", {"solid": 0.7}), ("fallboard", "panel"), ("keybed", "rail"), ("lid", "top")], feet=0.045, box={"bed": [[2.207, 0.087, 1.152], [0, 0.6785, 0]]},
        on_re=[("sabot_(.)", r"leg_\1"), ("natural_.*|sharp_.*|felt|keyblock_.", "keybed"), ("moulding|soundboard|rail|lyre_.|brace_.|pedal_.*", "bed"), ("ledge|score_.", "fallboard"), ("lid_hinge_.", "back")])
whole("hotel_piano_stool", 21, "The piano's stool: a turned column on three carved legs, a round seat in oxblood plush, on a screw.", "walnut", "seat", src="piano_stool", seat=dict(SEAT, member="body", at=[0, 0.54, 0]))
loose("silver_tea_service", 16, "A silver-plated tea service on its tray: pot, sugar, cream, and a china cup and saucer.", 3.4)
whole("parlour_palm", 22, "A parlour palm in a green-glazed jardiniere on an iron pedestal, 2 m to the tips.", "stone", "base", solid=0.05, box={"body": [[0.36, 1.06, 0.36], [0, 0.53, 0]]})

# --- the dining room ------------------------------------------------------------------------------------------
members("dining_chair", 12, "The dining room's chair: walnut, turned front legs, an oxblood leather back and seat with brass tacks (Wanamaker 1887).", "walnut",
        [("foreleg_.*", "leg", {"blow_span": 0.4}), ("standard_.*", "post", {"blow_span": 0.4}), ("seat_rail_.*", "rail"), ("apron", "rail"), ("rear_rail", "rail"), ("brace_.*", "rail"), ("back_rail", "rail"), ("crest", "top"), ("seat", "seat", dict(CLOTH, solid=0.8)), ("back_pad", "panel", CLOTH)],
        on={"tacks": "seat"}, seat=dict(SEAT, member="seat", at=[0, 0.465, 0.02]))
loose("covered_dish", 12, "A silver-plated covered dish on its platter, 37 cm long.", 1.9)
glass("silver_castor", 12, "A silver-plated castor of five cut-glass bottles (vinegar, oil, mustard, pepper, cayenne), 42 cm to the ring: one to each dining table.", 1.6,
      ["bottle_."], looks={"bottle_.": "glass:flint"}, breaks_at=2.5)
loose("cake_stand", 16, "A silver-plated cake basket with a swing handle.", 0.9)
loose("silver_soup_tureen", 26, "A silver-plated soup tureen with its cover, 42 cm across the handles.", 2.8, src="soup_tureen")
loose("wine_cooler", 25, "A silver-plated wine cooler, a bottle on its ice.", 3.6)
loose("napkin_ring", 26, "A rolled linen napkin in its silver-plated ring.", 0.08)
glass("wine_goblet", 25, "A pressed-glass wine goblet, 16 cm.", 0.22, ["glass"], looks={"glass": "glass:flint"}, breaks_at=2.5, shards=8)
glass("fruit_compote", 26, "A pressed-glass compote of apples and pears, 27 cm.", 1.5, ["dish"], looks={"dish": "glass:flint"}, breaks_at=2.5)
members("china_cabinet", 15, "The dining room's china cabinet, 7 ft 3 in high: two glazed doors over a drawer, five shelves.", "walnut",
        [("foot", "base", {"solid": 0.35}), ("back", "panel"), ("case_.", "panel", {"solid": 0.4}), ("inner_stile_.", "frame"), ("door_.", "frame"), ("shelf_.", "rail"), ("cornice", "top"), ("panes_.", "glass", GLASS)],
        one={"foot": "base|drawer|pull_.", "case_1": "(side|pier)_1", "case_2": "(side|pier)_2", "panes_1": "pane_0_.", "panes_2": "pane_1_."},
        on_re=[("(?:bar|hinges)_0.*", "door_1"), ("(?:bar|hinges)_1.*", "door_2"), ("(?:knob|escutcheon)_0", "inner_stile_1"), ("(?:knob|escutcheon)_1", "inner_stile_2"),
               ("rosette_0.*", "case_1"), ("rosette_1.*", "case_2"), ("finial_.", "cornice")])
glass("porcelain_group", 15, "A painted porcelain charger on its stand with two cups and saucers: the china cabinet's stock.", 1.7,
      ["charger", "saucer_.", "cup_."], breaks_at=2.0)

# --- the grand hall and the halls -----------------------------------------------------------------------------
whole("tall_clock", 22, "The stair hall's tall clock, 7 ft 3 in of old walnut, an heirloom, its pendulum behind glass, keeping the town's time.", "walnut", "panel",
      clock={"centre": "Dial", "works": "dial_board", "members": ["body"], "period": 1.8, "swing": 2.2, "pendulum": "pendulum"})
members("stair_runner_step", 23, "One step of the grand stair's red runner: the carpet over a riser and tread and the brass rod in its eyes that holds it. Laid a step at a time (`row`), so each goes with its tread.", "canvas",
        [("carpet_2", "sheet")], src="stair_runner", keep="carpet_2|rod_pair_2|socket_2_.", shift=[0, -0.3745, -1.1295], box={"carpet_2": [[1.18, 0.012, 0.25], [0, 0.006, 0]]}, dress_to="carpet_2", **{"as": "dressing"})
glass("bracket_lamp", 23, "A brass kerosene bracket lamp, an opal fount and a silvered reflector, for the hotel's walls: hung on a nail, it falls when its boards go.", 1.3,
      ["chimney"], looks={"chimney": "prop:chimney_glass"}, lamp=True, shift=[0, 0.2095, -0.12], nail=[0.0, 0.20, -0.11], **{"as": "dressing"})
whole("polish_box", 29, "The boot-boy's oak box: brushes and blacking on a shelf behind a drop front, a leather pad on top for the foot.", "oak", "base")
loose("door_furniture", 28, "A guest door's lock plate and knob in ornamental bronze. For the doors' own hardware: placed by nothing yet.", 0.6)

# --- the suite and the bedrooms -------------------------------------------------------------------------------
members("velvet_curtains", 23, "The suite's window: a walnut pole and pelmet, two wine-red velvet curtains tied back, a swag across, 2.18 x 2.97 m. The cloth doesn't move (as the kit's tied drapes).", "walnut", [("pole", "rail")], nails=[[-0.975, 1.4128, 0.101], [0.975, 1.4128, 0.101]], dress_to="pole", **{"as": "dressing"})
whole("bed_linen", 18, "The carved bed's linen: a white coverlet, the sheet turned back, two pillows and a folded throw. Laid on the mattress (142 cm wide).", "canvas", "sheet", solid=0.3, dressing=True, shift=[0, -0.174, 0], box={"body": [[1.33, 0.12, 1.75], [0, 0.06, 0]]})
whole("bedside_cabinet", 18, "The suite's bedside cabinet, 41 cm square, a drawer over a cupboard, a marble top.", "walnut", "base")
glass("hotel_bedside_lamp", 27, "A small kerosene lamp, a green fount on a brass stem and a marble foot, 48 cm: the suite's bedside.", 1.1,
      ["chimney", "font"], looks={"chimney": "prop:chimney_glass"}, lamp=True, src="bedside_lamp")
glass("inkstand", 27, "A bronze inkstand with two glass wells, a pen in its rest.", 0.9, ["well_."], looks={"well_.": "glass:flint"}, breaks_at=2.5, shards=5)
glass("cut_decanter", 25, "A cut-glass decanter of claret, 31 cm.", 1.6, ["body", "Liquid"], looks={"body": "glass:flint", "stopper": "glass:flint"}, rename={"claret": "Liquid"},
      contents={"liquid": "whiskey", "litres": 0.6, "colour": [0.42, 0.08, 0.1]}, breaks_at=3.5)
glass("scent_bottle", 27, "A cut-glass scent bottle with a gilt mount, 11 cm.", 0.2, ["flask"], looks={"flask": "glass:flint"}, breaks_at=3.0, shards=5)
loose("dressing_pair", 27, "A silver-backed hand mirror and hairbrush.", 0.5)
glass("toilette_boxes", 24, "A china soap box and brush box with their lids.", 0.7, ["soap_.*", "brush_.*"], breaks_at=2.0, shards=6)
glass("wash_set", 24, "The suite's painted china basin and ewer.", 2.9, ["basin", "ewer", "handle"], breaks_at=2.0, contents={"liquid": "water", "litres": 2.5})
glass("hotel_chamber_pot", 24, "A painted china chamber pot with its lid.", 1.6, ["bowl", "ear", "lid"], src="chamber_pot", breaks_at=2.0)
whole("hotel_screen", 17, "The suite's three-leaf dressing screen, 1.87 m high, embroidered silk in walnut frames.", "canvas", "sheet", solid=0.1, src="dressing_screen")
whole("hotel_trunk", 17, "A guest's dome-topped trunk, 83 cm, russet hide over boards, brass bands, corners and a lock.", "framing", "base", src="travelling_trunk")
loose("warming_pan", 24, "A brass warming pan on a turned handle, 1.1 m: hung or leant by the linen.", 1.9)
members("copper_bath", 24, "The bath room's bath: a copper liner in a panelled pine case stained dark, 1.68 m, with its waste and stopper. It holds water (as the kit's bath_tub).", "framing",
        [("side_.", "panel", {"solid": 0.8}), ("end_.", "panel", {"solid": 0.8})],
        one={"side_0": "(rail|field)_0_.|corner_[03]|capping_3", "side_2": "(rail|field)_2_.|corner_[12]|capping_1", "end_1": "(rail|field)_1_.|end_cap_3", "end_3": "(rail|field)_3_.|end_cap_1"},
        on_re=[("lining|waste|stopper", "side_2")],
        extra={"holds": {"from": 0.06, "to": 0.45, "radius": [0.52, 0.52]}, "contents": {"liquid": "water", "litres": 150.0}})
loose("ice_pitcher", 25, "A silver-plated tilting ice-water pitcher on its stand, 46 cm.", 3.0)
loose("sewing_case", 20, "A small leather sewing case, open: four bobbins, a pincushion, a thimble, buttons.", 0.35)


# === days 30 to 61: the 58 that passed and the 77 Sean said yes to (#2223), less the one kept out (README.md) ===
def hung(kid, day, doc, wood, wide, high, solid=None, dressing=True, src=None, **kw):
    """A thing on a wall: one piece on two nails near its top (`wide`, `high`: how far from its middle they are)."""
    whole(kid, day, doc, wood, "panel", src=src, solid=solid, dressing=dressing, nails=[[-wide, high, None], [wide, high, None]], **kw)


def paper(kid, day, doc, src=None, **kw):
    """A letter, a receipt, a page: it burns, a ball goes through it, it comes down with its desk."""
    whole(kid, day, doc, "paper", "sheet", src=src, solid=0.6, dressing=True, **kw)


def book(kid, day, doc, src=None):
    whole(kid, day, doc, "paper", "sheet", src=src, solid=0.8)


# --- the kitchen, the pantry and the scullery -------------------------------------------------------------------
loose("copper_pots", 31, "Two tinned copper saucepans, nested handles, 77 cm across the pair.", 3.4)
loose("roasting_pan", 31, "A copper roasting tray with two bail handles, 62 cm.", 2.6)
whole("box_mill", 43, "The kitchen's box coffee mill: an iron hopper and crank on an oak box, a drawer for the grounds.", "oak", "base")
loose("kitchen_scales", 48, "Cast iron provision scales, two pans on a beam, 60 cm.", 6.5)
whole("icebox", 48, "The kitchen's icebox, 102 cm high: oak, zinc lined, ice above and the cold shelves below. Shut (its doors don't open yet).", "oak", "base", solid=0.3)
whole("meat_safe", 48, "A pine meat safe with a pitched top, 133 cm: pierced tin in its doors, to keep the flies off.", "framing", "base", solid=0.15)
glass("preserving_jars", 48, "Two jars of the hotel's own: plums and pickles, 23 cm.", 2.2, ["jar_.", "contents_."], looks={"jar_.": "glass:clear"}, breaks_at=2.5)
whole("mouse_trap", 51, "A drop-door mouse trap: a pine sill, wire sides.", "framing", "base")

# --- the back hall, the laundry and the maids' work -------------------------------------------------------------
whole("carpet_beater", 30, "A plaited willow carpet beater, 75 cm.", "straw", "sheet")
whole("cleaning_pail", 30, "A coopered scrub pail, 30 cm, two iron hoops and a bail.", "oak", "base", solid=0.2)
whole("laundry_hamper", 30, "A willow laundry hamper, 95 cm, for the week's sheets.", "straw", "base")
loose("clothes_wringer", 44, "A hand-cranked wringer that clamps to a tub's edge, 68 cm.", 9.0)
loose("flat_iron", 44, "A one-piece flatiron, 18 cm: two or three stand on the range on wash day.", 2.8)
whole("linen_cart", 44, "The hotel's linen cart: a willow basket on a wheeled ash frame, 152 cm. It doesn't roll yet.", "framing", "base", solid=0.12)
whole("washboard", 44, "A zinc washboard in a pine frame, 61 cm.", "framing", "panel")
whole("snow_shovel", 47, "A plank snow shovel shod with iron, 126 cm: there since the winter.", "framing", "panel")
whole("linen_trolley", 51, "The maids' flat trolley: four planks on small iron wheels, a basket roped on, 80 cm.", "framing", "base", solid=0.3)
loose("mud_boots", 51, "Muddy boots and the jack that pulls them off.", 2.4)

# --- the cellar and the bar -------------------------------------------------------------------------------------
whole("cellar_rack", 33, "A wrought iron wine rack for seven rows, 113 cm high.", "iron", "base", solid=0.05)
loose("corkscrew", 33, "A straight-pull corkscrew, a turned crossbar on a steel worm.", 0.12)
glass("champagne", 40, "The Baron's champagne, a Reims vintage of 1876, foil and wire on the cork.", 1.6, ["glass"], looks={"glass": "glass:green"}, breaks_at=3.0, contents={"liquid": "whiskey", "litres": 0.75, "colour": [0.85, 0.72, 0.38]})
glass("match_safe", 45, "A porcelain match holder, ten matches in it.", 0.2, ["cup"], breaks_at=2.5, shards=5)
loose("loaded_dice", 53, "A pair of bone dice, each with a plug of lead you'd see if you looked.", 0.02)
paper("marked_deck", 53, "A deck of cards fanned on the table, their backs marked.")
paper("card_shim", 51, "A folded card that stops a table rocking.")

# --- the dining room -------------------------------------------------------------------------------------------
members("dinner_wagon", 32, "The dining room's dinner wagon: three mahogany shelves on four turned posts and brass casters, 97 cm.", "walnut",
        [("post_.", "leg", {"solid": 0.5}), ("deck_.", "top", {"solid": 0.35})], one={**{f"post_{i}": f"(post|foot|fork|wheel)_{i}" for i in range(4)}, "deck_0": "(shelf_0|end_0|apron_0|stop_0).*", "deck_1": "(shelf_1|end_1|apron_1|stop_1).*", "deck_2": "(shelf_2|end_2|apron_2|stop_2).*"})
loose("silver_tray", 32, "A silver salver with two loop handles, 78 cm.", 2.3)
glass("breakfast_egg_cup", 43, "A blue fluted egg cup.", 0.1, ["cup", "rim"], breaks_at=2.0, shards=5)
whole("breakfast_tray", 43, "A folding tray on short legs, for breakfast in bed.", "oak", "sheet")
glass("butter_dome", 43, "A pressed glass butter dish under its dome, 20 cm.", 1.3, ["saucer", "dome", "finial"], looks={"saucer|dome|finial": "glass:flint"}, breaks_at=2.0)

# --- the office and the front desk ----------------------------------------------------------------------------
whole("mail_pigeonholes", 42, "The desk's thirty pigeonholes, a number under each and the uncollected letters in them, 107 cm high. The numbers are the desk's own, not the rooms'.", "oak", "base", solid=0.2)
loose("postal_scale", 34, "A brass letter balance on a walnut base, its weights beside it.", 0.9)
loose("sealing_wax", 34, "A seal, a stick of red wax and a wafer.", 0.15)
loose("letter_opener", 42, "A rosewood paper knife with a silver ferrule.", 0.08)
loose("hidden_tin", 49, "A japanned cash tin, locked, kept where nobody looks.", 0.8)
hung("key_cupboard", 49, "The staff's key cupboard, open: a row of hooks, some of them empty.", "oak", 0.12, 0.2)
loose("master_keys", 49, "The housekeeper's ring: three keys that open everything.", 0.2)
whole("found_drawer", 51, "The lost and found: a drawer with a glove, spectacles, a wedding band and three keys.", "oak", "base", solid=0.35)
loose("tuttle_checks", 51, "Two brass luggage checks on a strap, both number 417.", 0.08, lay=True, shift=[0, -0.0445, 0.003])

# --- the porch, the lobby and the parlour ----------------------------------------------------------------------
whole("boot_scraper", 41, "A cast iron boot scraper in its tray, 35 cm.", "iron", "base", solid=0.15, dressing=True)
whole("west_scraper", 51, "The west door's boot scraper, mud still on it.", "iron", "base", solid=0.4, dressing=True)
whole("closed_umbrella", 41, "A silk umbrella, rolled, 102 cm.", "framing", "panel", solid=0.4)
glass("coach_lantern", 41, "A brougham's carriage lamp on its bracket, eight panes, 56 cm.", 2.2, ["pane_.", "chimney"], looks={"pane_.|chimney": "glass:pane"}, breaks_at=2.0, nail=[0.0, 0.1, 0.01], **{"as": "dressing"})
whole("entrance_mat", 41, "A coir mat bound in canvas, 76 cm.", "canvas", "sheet", dressing=True)
hung("bell_pull", 40, "A tapestry bell pull, 180 cm, its brass clasp and grip. It rings nothing yet.", "canvas", 0.03, 0.88)
whole("backgammon", 45, "A folding backgammon board, a game left on it.", "walnut", "sheet")
whole("chess_endgame", 45, "A chess board, seven pieces left on it.", "walnut", "sheet", box={"body": [[0.4, 0.024, 0.4], [0, 0.012, 0]]}, solid=0.8)
whole("folding_fan", 46, "A gilt and silk fan, open, laid down.", "canvas", "sheet", lay=True, shift=[0, -0.1275, 0.008])
loose("hatpins", 46, "Three hatpins stuck in a velvet pad.", 0.06)
whole("silk_parasol", 46, "A ruffled silk parasol, tied, 55 cm.", "canvas", "panel", solid=0.3)
members("field_camera", 51, "A travelling photographer's plate camera on its tripod, 151 cm: three ash legs, a bellows, a brass lens.", "walnut",
        [("leg_.", "leg", {"solid": 0.12}), ("camera", "top", {"solid": 0.25})], one={"leg_0": "(leg|fork|shoe|brace)_0.*", "leg_1": "(leg|fork|shoe|brace)_1.*", "leg_2": "(leg|fork|shoe|brace)_2.*", "camera": "head|swivel|bed|runner_.|track_.|post_.*|rail_.*|corner_.*|knob_.*|lensboard|plate_holder|dark_slide|slide_grip|bellows|barrel|lens|cap|rack_wheel"},
        feet=0.08)
whole("plate_case", 51, "The photographer's case of glass plates, its lid up.", "framing", "base", solid=0.25)

# --- the guests' rooms ----------------------------------------------------------------------------------------
whole("staff_chest", 35, "A strapped pine trunk, 73 cm: all a maid owns.", "framing", "base", solid=0.25)
hung("damaged_fastener", 37, "A sash catch prised off its screws, one hole empty.", "iron", 0.02, 0.015)
whole("sample_case", 38, "A draper's case, open, its swatches in bundles.", "framing", "base", solid=0.2)
glass("bedside_teeth", 51, "Somebody's teeth in a tumbler of water.", 0.35, ["tumbler", "lip", "water"], looks={"tumbler|lip": "glass:flint", "water": "glass:aqua"}, breaks_at=2.5, shards=6)
whole("flask_book", 51, "A hollow book open on the flask inside it.", "paper", "sheet", solid=0.5)
loose("smoking_cap", 52, "A velvet smoking cap with a tassel.", 0.12)

# --- Sean's group a: the mine fraud ----------------------------------------------------------------------------
hung("claim_map", 36, "The surveyor's plan of the claims round Salt Creek, on rollers.", "paper", 0.3, 0.31, solid=0.3)
paper("private_memo", 36, "The office copy of a memorandum that should have gone back.")
paper("share_certificate", 36, "Fifty shares in the mine, signed and sealed.")
whole("silver_sample", 36, "The North Cut specimen, wire silver on a walnut mount, its ticket under it.", "stone", "base", solid=0.6)
paper("salt_creek_gazette", 43, "The Salt Creek Gazette, folded to its front page.")
paper("bribery_envelope", 50, "An envelope for the inspector, three gold pieces showing.")
paper("hidden_letters", 50, "Letters tied up together: a warning from the mine on top.")
paper("private_accounts", 50, "The second wage book, the one that isn't shown.")

# --- group b: the woman who is held -----------------------------------------------------------------------------
whole("room_slate", 20, "Her folding slate: a house by a river, and the note that asks for Nell from the laundry (Sean's yes, #2191).", "framing", "panel", solid=0.2)
paper("double_charge", 37, "A fare charged twice: the paid receipt on the bill for it.")
paper("unfinished_letter", 37, "A letter home, not finished, a pencil on it.")
paper("debt_ledger", 57, "The charges set against her wages.")
paper("intercepted_mail", 57, "Her letters, opened and never given her.")
paper("laundry_contract", 57, "The promise of fair wages she came for.")
paper("prayer_book_map", 57, "A prayer book, the route she drew folded in it.")

# --- group c: the mayor, and what's kept on people ---------------------------------------------------------------
paper("mayors_linen", "51-scandal", "A folded handkerchief with the mayor's monogram, where it shouldn't be.")
paper("mayors_portrait", "51-scandal", "A card photograph of the mayor and his wife.")
paper("sheriffs_iou", 53, "The sheriff's note of hand, unpaid.")
paper("balcony_prints", 55, "Three photographs taken from a balcony, tied and sealed.")
paper("cipher_register", 55, "The guests who are written down in cipher.")
hung("landscape_eye", 55, "The Pass Above Town, in a frame: one of its trees is a hole with a shutter.", "walnut", 0.15, 0.17)
hung("observation_panel", 55, "A wall panel on hinges that gives way when it's pressed.", "walnut", 0.12, 0.19)
paper("ransom_demand", 55, "A demand for two hundred dollars.")
paper("sealed_packets", 55, "The judge's private mail, still sealed.")
paper("true_register", 56, "The guests' names as they gave them, and as they are.")

# --- group d: Orrin Tuttle, the guest who never came back ----------------------------------------------------------
paper("saloon_tab", 51, "His account at the bar, open.")
loose("shaving_roll", 51, "His razor, brush and strop in a canvas roll, the mug beside it.", 0.9)
whole("telegram_rack", 51, "The desk's rack of telegrams nobody has called for.", "oak", "base", solid=0.35)
whole("tuttle_case", 51, "Orrin Tuttle's travelling case, O.T. on the lid.", "leather", "base", solid=0.15)
loose("tuttle_watch", 51, "His silver watch, engraved, stopped.", 0.15, lay=True, shift=[0, -0.0425, 0.008])

# --- group e: the house and its jokes ------------------------------------------------------------------------------
paper("correspondence", 34, "Private correspondence tied with cord.")
whole("secret_writing_box", 40, "A walnut writing box, open: a false rail, and the drawer behind it.", "walnut", "base", solid=0.35)
hung("house_rules", 41, "Rules of the house, in a frame.", "walnut", 0.05, 0.2)
paper("rail_timetable", 42, "A folded timetable of connections.")
paper("telegrams", 42, "Two wires from Denver.")
loose("calling_case", 46, "A pearl shell card case, a visitor's card out of it.", 0.12)
whole("book_safe", 50, "Sermons on Honesty, volume II: hollow, with money in it.", "paper", "sheet", solid=0.6)
loose("portrait_miniature", 50, "A miniature of a lady in a blue dress.", 0.06)
hung("crooked_landscape", 51, "Evening on the Creek: it won't hang straight.", "walnut", 0.2, 0.24)
whole("fiddler_drawer", 51, "A desk drawer turned over: a name cut under it.", "oak", "base", solid=0.35)
hung("growth_jamb", 51, "A door casing with M's height scored on it, year by year.", "framing", 0.03, 0.62)
whole("newspaper_stand", 51, "The lobby's papers on their hoops.", "oak", "base", solid=0.2)
hung("parlour_rules", 51, "The parlour's rules, framed: even if they have paid.", "walnut", 0.07, 0.12)
glass("staff_meal", 51, "Yesterday's paper, cold coffee and crusts: a meal somebody left.", 0.5, ["saucer", "cup"], breaks_at=2.0, shards=6)
whole("confiscated_rings", 56, "The landlady's collection: seven rings in a lined box.", "walnut", "base", solid=0.35)
glass("discretion_jar", 56, "The discretion fund: a jar of silver dollars, labelled.", 1.2, ["glass_jar"], looks={"glass_jar": "glass:clear"}, breaks_at=2.5)
paper("maids_journal", 56, "What the maid found, written down.")
hung("notice_gentlemen", 56, "A notice to gentlemen, framed.", "walnut", 0.07, 0.17)

# --- group f: the private books --------------------------------------------------------------------------------------
book("hymnal_manual", 52, "A marriage guide cut into a hymnal.")
paper("paris_stereographs", 52, "Five stereograph cards of Paris after hours, banded: street scenes.")
glass("vigour_tonic", 52, "Manly Vigour, a patent tonic.", 0.12, ["bottle"], looks={"bottle": "glass:cobalt"}, breaks_at=2.5, shards=5)
book("aristotles_masterpiece", 58, "Aristotle's Masterpiece.")
book("fruits_of_philosophy", 58, "Fruits of Philosophy.")
book("kama_sutra", 58, "The Kama Sutra of Vatsyayana, in its seven paper parts. Its cover's date made 1882 (Sean, #2223): the first English printing is 1883.")
book("perfumed_garden", 58, "Le Jardin parfumé.")
book("social_freedom", 58, "A Speech on the Principles of Social Freedom.")
book("art_of_seduction", 59, "The Complete Art of Seduction.")
book("bachelors_companion", 59, "The Bachelor's Companion After Midnight.")
book("conjugal_happiness", 59, "The Gentleman's Guide to Conjugal Happiness.")
book("marriage_chamber", 59, "The Mysteries of the Marriage Chamber.")
book("secret_paris", 59, "The Secret Amusements of Paris.")
book("denver_directory", 60, "The Sporting Gentleman's Directory of Denver.")
book("every_husband", 60, "What Every Husband Ought to Know.")
book("madame_florence", 60, "The Private Memoirs of Madame Florence.")
book("matrimonial_exercises", 60, "The Illustrated Handbook of Matrimonial Exercises.")
book("salesman_confessions", 60, "Confessions of a Travelling Salesman.")

# --- group g: the private cases ------------------------------------------------------------------------------------
loose("crank_massager", 61, "A hand-cranked percussion massager, 28 cm.", 0.9)
paper("french_leaflet", 61, "A folded notice in French: keep the key apart from the case.")
whole("mahogany_travel_case", 61, "A brass-bound mahogany case, locked.", "walnut", "base", solid=0.35)
paper("plain_wrap_receipt", 61, "A receipt: the reverend asks for plain paper.")
paper("private_catalogue", 61, "Private Articles for Married Persons: a mail-order catalogue, shut.")
whole("scarlet_case", 61, "A scarlet leather case lined in satin, open and empty.", "leather", "base", solid=0.2)

# --- group h: the opium and the doctor's case ------------------------------------------------------------------------
loose("lacquer_pipe", 54, "A lacquer pipe, 56 cm.", 0.4)
whole("lacquer_tray", 54, "A black lacquer tray, brass at the corners.", "framing", "sheet")
glass("laudanum_script", 54, "A bottle of laudanum on its prescription.", 0.15, ["bottle"], looks={"bottle": "glass:amber"}, breaks_at=2.5, shards=5)
glass("opium_lamp", 54, "A small lamp with a jade font under a glass shade. It isn't lit.", 0.4, ["shade"], looks={"shade": "glass:clear"}, breaks_at=2.0, shards=6)
whole("physicians_case", 54, "A doctor's medicine case, open: three vials and an empty place.", "leather", "base", solid=0.25)

# --- the fixes: days 30 to 57's that went back to ChatGPT and passed the second time (branches chatgpt/hotel-fix-<id>) -----------
FLINT = {"Glass": "glass:flint"}
loose("boot_jack", "47-fix", "A cast iron boot jack, 30 cm: a ribbed footplate on a low block, a V for the heel.", 1.8)
loose("fur_boots", "47-fix", "A pair of brown winter boots, fur at the tops, put by till November.", 1.6)
whole("repair_basket", "51-fix", "The handyman's basket: two spare lamp chimneys on a cloth, burners and a screwdriver.", "straw", "base", solid=0.15)
loose("watch_lantern", "49-fix", "The night watch's bull's-eye lantern, 20 cm. It doesn't light yet.", 1.1, looks=FLINT)
whole("butcher_block", "31-fix", "The kitchen's chopping block, 76 cm high: a round of oak in two iron hoops on three legs, dished by the cleaver.", "oak", "base")
loose("meat_cleaver", "31-fix", "The cook's cleaver, 49 cm, its tang riveted through the handle.", 1.1)
hung("hanging_mallard", "48-fix", "A mallard drake hung by the feet for Sunday.", "leather", 0.005, 0.28, solid=0.3)
hung("work_apron", "35-fix", "A ticking work apron on its peg.", "canvas", 0.005, 0.44, solid=0.1)
whole("mouse_hole", "51-fix", "A gnawed mouse hole in the skirting and the tin patch over the last one.", "framing", "panel", dressing=True, nails=[[-0.15, 0.0, 0.005], [0.15, 0.0, 0.005]])
whole("folded_sheets", "30-fix", "Six linen sheets, folded.", "canvas", "sheet", solid=0.6)
whole("feather_duster", "30-fix", "A turkey-feather duster, 40 cm.", "straw", "sheet", solid=0.1, extra={"look": "cut:feather_duster"})
loose("laundry_soap", "44-fix", "Three cakes of yellow laundry soap, one still wrapped: 3 cents.", 0.6)
whole("patched_quilt", "35-fix", "A patched quilt, for a staff cot: it lies over the mattress and hangs down its sides.", "canvas", "sheet", solid=0.3, dressing=True, shift=[0, -0.33, 0], box={"body": [[1.0, 0.05, 1.6], [0, 0.025, 0]]})
loose("tucked_savings", "37-fix", "A maid's purse and three silver dollars.", 0.2)
whole("escape_savings", "57-fix", "Five silver dollars sewn into a hem: her fare out.", "canvas", "sheet", solid=0.5, dressing=True)
loose("bread_basket", "32-fix", "A silver-plated bread basket of rolls, 37 cm.", 1.3)
glass("cruet_pair", "32-fix", "Oil and vinegar in two flint-glass cruets, 18 cm.", 0.9, ["Glass", "Body"], looks=FLINT, breaks_at=2.0)
paper("dinner_menus", "32-fix", "A stack of the hotel's dinner cards: oyster soup, roast beef, trout, 75 cents.")
whole("champagne_crate", "33-fix", "A dozen of champagne in its crate, 60 cm, the maker's name stencilled on.", "framing", "base")
paper("shipping_labels", "33-fix", "Five tied tags: hotel stores, Salt Creek via Denver.")
hung("hotel_sign", "41-fix", "SALT CREEK HOTEL in gilt on green, 2 m: over the main doors.", "framing", 0.9, 0.05)
hung("door_chain", "49-fix", "A brass door chain and its slotted plate, 24 cm. For the doors' own hardware: it holds nothing yet.", "iron", 0.1, 0.0, solid=0.2)
hung("torn_portiere", "39-fix", "A wine-red velvet portiere on its rod, 3.3 m, torn from the hem up. The cloth doesn't move.", "canvas", 0.5, 1.6, solid=0.1)
whole("cigar_box", "36-fix", "A cedar box of Habana cigars, one out beside it.", "framing", "base")
loose("cigar_cutter", "45-fix", "A brass pocket cigar cutter.", 0.04)
glass("rouged_coupes", "51-fix", "Two champagne coupes, a lip print on one.", 0.4, ["Coupe_.*", "Rouge"], looks={"Coupe_.*": "glass:flint", "Rouge": "cut:rouged_coupes"}, breaks_at=2.0, shards=7,
      decal=("Rouge", (0.40, 0.61, 0.47, 0.66)))
paper("playing_cards", "45-fix", "A deck and three cards dealt face up.")
loose("crooked_faro", "53-fix", "A nickel-silver faro box with a raised lip: the dealer's cheat.", 0.5)
loose("sleeve_holdout", "53-fix", "A card sharp's sleeve holdout: two buckled cuffs, a slide, a card.", 0.35)
loose("under_table_revolver", "53-fix", "A revolver clipped under a card table by its barrel. Dressing only: it can't be taken or fired yet.", 0.9)
loose("opera_glasses", "46-fix", "Opera glasses in ivory and brass, 11 cm.", 0.3)
whole("brass_stereoscope", "52-fix", "A hand stereoscope, a leather hood on a walnut bar, for the Paris views.", "walnut", "sheet", solid=0.15)
whole("draped_corset", "51-fix", "A green coutil corset laid over a chair's back.", "canvas", "sheet", solid=0.1)
whole("dressing_robe", "52-fix", "A green dressing robe, folded, its sash tied.", "canvas", "sheet", solid=0.5)
book("drummers_catalogue", "38-fix", "A drummer's dry goods price list, spring 1882, his card in it.")
loose("railway_tickets", "38-fix", "A leather wallet and three stage-line tickets to Denver.", 0.15)
whole("unpacked_shirt", "38-fix", "A guest's linen shirt, folded, its band open.", "canvas", "sheet", solid=0.5, dressing=True)
whole("agricultural_front", "55-fix", "Eight false spines, The Farm I to VIII: they hide the books behind.", "framing", "panel", dressing=True, shift=[0, 0.123, 0])
paper("withheld_ticket", "57-fix", "A one-way stage ticket to Denver, kept from the woman who paid for it.")
