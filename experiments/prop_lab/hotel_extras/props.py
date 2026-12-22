"""The table integrate.py writes the hotel's extras from (#2178): one entry a prop ChatGPT made for the hotel on
chatgpt/hotel-day11 to -day29 that the review passed. The verdicts, and the ones left out, are in README.md.

A `members` prop lists its members as (pattern of mesh names, role[, extras]); every other mesh rides the member it
touches most as `dress` (or the one `on` names). Kinds aren't written here: integrate.py finds each member's place on
the support ladder from what it touches. `loose` and `glass` props are one rigid piece each (LooseProp, GlassProp).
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
    PROPS[kid] = dict(kind="members", day=day, src=src or kid, doc=doc, wood=wood, parts=parts, **kw)


def loose(kid, day, doc, mass, src=None, **kw):
    """Metal, leather or cloth: knocked about and dented, never broken."""
    PROPS[kid] = dict(kind="loose", day=day, src=src or kid, doc=doc, mass=mass, **kw)


def glass(kid, day, doc, mass, breaks, src=None, **kw):
    """Glass or china: `breaks` the meshes that go to shards, the rest kept `whole`."""
    PROPS[kid] = dict(kind="shatters", day=day, src=src or kid, doc=doc, mass=mass, breaks=breaks, **kw)


# --- the office and the lobby ---------------------------------------------------------------------------------
members("hotel_safe", 11, "The office's iron safe, 26 1/2 in wide and 38 in high on casters, painted black with a gilt line: the money and the guests' valuables. A shell of iron plate, its door on outside pins with a dial and a lever, two shelves and a drawer inside. Iron: it's knocked and thrown, not cracked. Shut (its door doesn't open yet).", "iron",
        [("casters", "leg", {"solid": 0.05}), ("shell", "base", {"solid": 0.05}), ("cap", "top"), ("door", "panel", {"solid": 0.45})],
        on={"dial": "door", "lever": "door", "hinge_leaves": "door", "hinge_pins": "door"})
members("hotel_tariff", 11, "The house's rates, gilded on the back of black glass in a walnut frame on the lobby's wall: room and board by the day, hot baths.", "walnut",
        [("backing", "panel", {"wood": "framing"}), ("stile_.", "frame"), ("rail_.", "frame"), ("glass", "glass", {"wood": "glass"})],
        nails=[[-0.2, 0.2, None], [0.2, 0.2, None]])
members("service_annunciator", 19, "The bell annunciator behind the desk, worked by pull wires (Ostrander 1882): fifteen numbered pointers, one a room, each turned when that room's cord is pulled, a 6 in gong over them; a walnut case, glazed. Its bell and pointers don't work yet.", "walnut",
        [("back", "panel"), ("face", "panel"), ("stile_.", "frame"), ("rail_.", "frame"), ("head", "top"), ("glass", "glass", GLASS)],
        nails=[[-0.2, 0.15, None], [0.2, 0.15, None]])
members("ore_cabinet", 22, "The lobby's eight-sided glass case of ore from the district's mines, three samples on stands with written cards: the Baron's advertisement to guests with money.", "walnut",
        [("base|plinth", "base", {"solid": 0.3}), ("floor", "panel", {"solid": 0.3}), ("top|cornice|cap|crown", "top", {"solid": 0.3}), ("post_.", "post"), ("apron_.", "panel"), ("window_.", "glass", GLASS), ("frieze_.", "rail")],
        on={**{f"{p}_{i}": "floor" for p in ("stand", "sample", "card") for i in range(3)}})
members("gladstone_bag", 29, "A guest's leather travelling bag, 49 cm, with a brass lock and two clasps, scuffed at the corners.", "leather",
        [("body", "base", {"wood": "hay"})], dress_to="body")
members("hat_case", 29, "A guest's leather hat case, 36 cm, a strap and a brass latch.", "leather",
        [("case", "base", {"solid": 0.2}), ("lid", "top", {"solid": 0.4})])
loose("brass_spittoon", 28, "A brass spittoon, 21 cm across, its funnel lifting out: beside the lobby's and the bar's seats.", 1.4,
      contents={"liquid": "spit", "litres": 0.25, "level": 0.4, "colour": [0.22, 0.15, 0.07]}, spills_below=0.3)

# --- the parlour ----------------------------------------------------------------------------------------------
members("parlour_mantel", 13, "The parlour's mantelpiece, 5 ft 6 in wide and 47 in high: a carved walnut surround with paired columns, a pale marble shelf, arch and slips (Charles Williams Sons, about 1880). The opening is shut for the summer by an iron plate and stands on an iron hearth plate (both ours), as a coal grate's was: the hotel has no chimney drawn there.", "walnut",
        [("shelf", "top", STONE), ("bed_mould", "rail"), ("frieze", "panel"), ("jamb_.", "post"), ("plinth_.", "base"), ("slip_.", "post", STONE), ("spandrel_.", "panel"), ("arch", "panel", STONE)],
        shift=[0, 0.5965, 0],
        add=[{"id": "summer_front", "kind": "post", "role": "panel", "wood": "iron", "look": "prop:plate_iron", "size": [0.77, 0.93, 0.006], "at": [0, 0.465, 0.075]},
             {"id": "hearth_back", "kind": "post", "role": "base", "wood": "iron", "look": "prop:plate_iron", "size": [0.75, 0.02, 0.2], "at": [0, 0.01, 0.175]},
             {"id": "hearth", "kind": "post", "role": "base", "wood": "iron", "look": "prop:plate_iron", "size": [1.4, 0.02, 0.4], "at": [0, 0.01, 0.475]}])
members("mantel_clock", 14, "A black marble mantel clock with gilt mounts, 30 cm wide (Ingraham 1881), keeping the town's time.", "stone",
        [("foot", "base"), ("step", "base"), ("body", "panel", {"solid": 0.5}), ("cap", "top"), ("cornice", "top")],
        clock={"centre": "Dial", "works": "body", "members": ["body"], "period": 0.5, "swing": 0.0}, on={"Glass": "body", "Dial": "body", "mounts": "body"})
loose("fire_irons", 13, "Shovel, tongs and poker on a brass stand, 58 cm high.", 4.2)
loose("fire_screen", 14, "A brass fan fire screen of thirteen leaves, open: it hides the empty grate in summer.", 2.6)
loose("bronze_ornaments", 14, "A bronze cup on a marble pedestal, 24 cm: one of the pair on the parlour's mantel.", 2.4)
loose("coal_scuttle", 29, "A helmet coal scuttle in japanned iron and brass, half full of coal.", 5.5)
members("parlour_rug", 23, "A hearth rug, 42 x 59 in of pile, a bordered pattern, fringed at both ends.", "canvas",
        [("pile", "sheet")], dress_to="pile")
members("square_piano", 21, "The parlour's square piano, 7 ft 4 in of rosewood on four turned legs, the keys open (an 1850s instrument, twenty-five years old and freighted in second-hand). Its case is boards that crack along their grain; the keys, strings and hinges ride it. It isn't played yet.", "walnut",
        [("leg_.", "leg", {"solid": 0.4}), ("bed", "base"), ("back", "panel"), ("end_.", "panel"), ("cheek_.", "panel", {"solid": 0.7}), ("fallboard", "panel"), ("keybed", "rail"), ("lid", "top")], feet=0.045, box={"bed": [[2.207, 0.087, 1.152], [0, 0.6785, 0]]},
        on_re=[("sabot_(.)", r"leg_\1"), ("natural_.*|sharp_.*|felt|keyblock_.", "keybed"), ("moulding|soundboard|rail|lyre_.|brace_.|pedal_.*", "bed"), ("ledge|score_.", "fallboard"), ("lid_hinge_.", "back")])
members("hotel_piano_stool", 21, "The piano's stool: a turned column on three carved legs, a round seat in oxblood plush, on a screw.", "walnut",
        [("leg_.", "leg", {"solid": 0.35}), ("column", "post"), ("seat", "seat"), ("cushion", "seat", CLOTH)], src="piano_stool", box={"column": [[0.112, 0.337, 0.112], [0, 0.2525, 0]]},
        seat=dict(SEAT, member="seat", at=[0, 0.54, 0]))
loose("silver_tea_service", 16, "A silver-plated tea service on its tray: pot, sugar, cream, and a china cup and saucer.", 3.4)
members("parlour_palm", 22, "A parlour palm in a green-glazed jardiniere on an iron pedestal, 2 m to the tips.", "stone",
        [("foot", "base", {"wood": "iron", "solid": 0.1}), ("stem", "post", {"wood": "iron", "solid": 0.6}), ("jardiniere", "top", {"solid": 0.05})], box={"foot": [[0.3, 0.2927, 0.3], [0, 0.1464, 0]], "stem": [[0.09, 0.91, 0.09], [0, 0.574, 0]]}, on_re=[("frond_.*", "jardiniere"), ("bands", "stem")])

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
        [("base", "base"), ("back", "panel"), ("side_.", "panel"), ("pier_.", "post"), ("inner_stile_.", "frame"), ("door_.", "frame", {"solid": 0.4}), ("shelf_.", "rail"), ("drawer", "panel"), ("cornice", "top"), ("pane_._.", "glass", GLASS)],
        on_re=[("(bar|knob|hinges|escutcheon|rosette|finial)_(.).*", r"door_\2"), ("pull_.", "drawer")], fix_on={"door_0": "door_1", "door_1": "door_2"})
glass("porcelain_group", 15, "A painted porcelain charger on its stand with two cups and saucers: the china cabinet's stock.", 1.7,
      ["charger", "saucer_.", "cup_."], breaks_at=2.0)

# --- the grand hall and the halls -----------------------------------------------------------------------------
members("tall_clock", 22, "The stair hall's tall clock, 7 ft 3 in of old walnut, an heirloom, its pendulum behind glass, keeping the town's time.", "walnut",
        [("plinth", "base", {"solid": 0.35}), ("back", "panel"), ("side_.", "panel"), ("jamb_.", "post"), ("hood_side_.", "panel"), ("rail_1", "rail"), ("rail_5", "rail"), ("pediment", "top"), ("door", "frame", {"solid": 0.5}), ("dial_board", "panel")], box={"rail_5": [[0.524, 0.08, 0.289], [0, 2.09, 0]]},
        clock={"centre": "Dial", "works": "dial_board", "members": ["dial_board"], "period": 1.8, "swing": 2.2, "pendulum": "pendulum"},
        on_re=[("rail_[02]", "rail_1"), ("rail_[3467]", "rail_5"), ("crest|pediment_button", "pediment"), ("door_rail_.|window|knob", "door"), ("spandrel_.|bezel|Dial|Glass", "dial_board"), ("weight_.", "back"), ("base", "plinth"), ("(?:column|hood_trim)_(.)", r"hood_side_\1"), ("turned_bead_(.)", r"jamb_\1")])
members("stair_runner_step", 23, "One step of the grand stair's red runner: the carpet over a riser and tread and the brass rod in its eyes that holds it. Laid a step at a time (`row`), so each goes with its tread.", "canvas",
        [("carpet_2", "sheet")], src="stair_runner", keep="carpet_2|rod_pair_2|socket_2_.", shift=[0, -0.3745, -1.1295], box={"carpet_2": [[1.18, 0.012, 0.25], [0, 0.006, 0]]}, dress_to="carpet_2")
glass("bracket_lamp", 23, "A brass kerosene bracket lamp, an opal fount and a silvered reflector, for the hotel's walls: hung on a nail, it falls when its boards go.", 1.3,
      ["chimney"], looks={"chimney": "prop:chimney_glass"}, lamp=True, shift=[0, 0.2095, -0.12], nail=[0.0, 0.20, -0.11])
members("polish_box", 29, "The boot-boy's oak box: brushes and blacking on a shelf behind a drop front, a leather pad on top for the foot.", "oak",
        [("bottom", "base"), ("end_.", "panel"), ("back", "panel"), ("divider", "panel"), ("shelf", "rail"), ("top", "top"), ("flap", "panel"), ("pad", "seat", LEATHER)])
loose("door_furniture", 28, "A guest door's lock plate and knob in ornamental bronze. For the doors' own hardware: placed by nothing yet.", 0.6)

# --- the suite and the bedrooms -------------------------------------------------------------------------------
members("velvet_curtains", 23, "The suite's window: a walnut pole and pelmet, two wine-red velvet curtains tied back, a swag across, 2.18 x 2.97 m. The cloth doesn't move (as the kit's tied drapes).", "walnut",
        [("pole", "rail")], nails=[[-0.975, 1.4128, 0.101], [0.975, 1.4128, 0.101]], dress_to="pole")
members("bed_linen", 18, "The carved bed's linen: a white coverlet, the sheet turned back, two pillows and a folded throw. Laid on the mattress (142 cm wide).", "canvas",
        [("coverlet", "sheet", {"solid": 0.3}), ("pillow_.", "top", {"solid": 0.5}), ("throw", "top", {"solid": 0.3})], on={"turnback": "coverlet"}, shift=[0, -0.174, 0], box={"coverlet": [[1.33, 0.03, 1.37], [0, 0.015, 0.2135]]})
members("bedside_cabinet", 18, "The suite's bedside cabinet, 41 cm square, a drawer over a cupboard, a marble top.", "walnut",
        [("leg_..", "leg"), ("side_.", "panel"), ("back", "panel"), ("shelf_.", "rail"), ("door", "panel"), ("drawer", "panel", {"solid": 0.4}), ("frieze", "rail"), ("marble", "top", STONE)],
        on_re=[("pilaster_(.)", r"side_\1"), ("pull_735", "drawer"), ("pull_498|hinges", "door")])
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
members("hotel_screen", 17, "The suite's three-leaf dressing screen, 1.87 m high, embroidered silk in walnut frames.", "walnut",
        [("post_..", "post"), ("crossbar_._406", "rail"), ("crossbar_._1619", "rail"), ("crest_.", "top"), ("silk_.", "sheet", CLOTH)], src="dressing_screen",
        on_re=[("(?:shoe|rail|bead)_(..)", r"post_\1"), ("hinges_1", "post_13"), ("hinges_3", "post_31")])
members("hotel_trunk", 17, "A guest's dome-topped trunk, 83 cm, russet hide over boards, brass bands, corners and a lock.", "framing",
        [("bottom", "base"), ("end_.", "panel"), ("board_.", "panel"), ("lid", "top", {"solid": 0.3})], src="travelling_trunk",
        on_re=[("(?:grip|angle)_(.).*", r"end_\1"), ("foot_.", "bottom"), ("rim_.|cap_.|band_.|strap_.*|buckle_.|hinge_rail|hinge_.|hasp", "lid"), ("lock", "board_1")])
loose("warming_pan", 24, "A brass warming pan on a turned handle, 1.1 m: hung or leant by the linen.", 1.9)
members("copper_bath", 24, "The bath room's bath: a copper liner in a panelled pine case stained dark, 1.68 m, with its waste and stopper. It holds water (as the kit's bath_tub).", "framing",
        [("rail_._0", "base"), ("corner_.", "post"), ("field_._.", "panel"), ("rail_._2", "rail"), ("capping_.", "top"), ("end_cap_.", "top")],
        on_re=[("rail_(.)_1", r"rail_\1_0"), ("rail_(.)_3", r"rail_\1_2"), ("lining|waste|stopper", "capping_1")],
        extra={"holds": {"from": 0.06, "to": 0.45, "radius": [0.52, 0.52]}, "contents": {"liquid": "water", "litres": 150.0}})
loose("ice_pitcher", 25, "A silver-plated tilting ice-water pitcher on its stand, 46 cm.", 3.0)
loose("sewing_case", 20, "A small leather sewing case, open: four bobbins, a pincushion, a thimble, buttons.", 0.35)
