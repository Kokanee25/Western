"""The table integrate.py writes the hotel's extras from (#2178): one entry a prop ChatGPT made for the hotel on
chatgpt/hotel-day11 to -day29 that the review passed. The verdicts, and the ones left out, are in README.md.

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
