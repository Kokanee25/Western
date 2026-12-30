#!/usr/bin/env python3
"""Where each of the hotel's extras stands (#2178), kept in one table: this writes them into the hotel's plan
(tools/props/building_plans/hotel.json: room, count, place, source) and into its dressing
(experiments/building_lab/hotel/dressing.json: `batches` are built, `waiting` are kept for when the valley's memory has
room, and drawn by render.gd). Then run `python3 tools/props/building_plan.py hotel` and the hotel's make_spec.py.

    python3 experiments/prop_lab/hotel_extras/places.py

Building metres from the front's east corner: x west along the front, z back from it, y over the ground floor (the upper
floor's 4.115); facing in degrees, 0 its front to +z, 90 to +x.
"""
import json
import pathlib

from places_30_61 import B, PILES, PLACES
from props import PROPS

HERE = pathlib.Path(__file__).resolve().parent
GAME = pathlib.Path(__file__).resolve().parents[3]
PLAN = GAME / "tools/props/building_plans/hotel.json"
DRESSING = GAME / "experiments/building_lab/hotel/dressing.json"
UP = 4.115
FACE = 0.02  # a hung thing's back off the room's line

# Every source ChatGPT cites for the period and the size, by our short name.
SOURCES = {
    "butler1886": ("W. H. Butler, Absolute Protection (safes)", "1886", "https://archive.org/details/absoluteprotecti00whbu", "a small iron safe's proportions, casters and door"),
    "palmer1873": ("Palmer House, Chicago, printed notice (auction lot 392)", "c. 1873", "https://jamesdjulia.com/item/lot-392-rare-palmer-house-chicago-hotel-sign-27880/", "a hotel's framed notice, 36 x 27 in"),
    "ostrander1882": ("W. R. Ostrander & Co., catalogue (speaking tubes, annunciators)", "1882", "https://archive.org/details/w.-r.-ostrander-co-1882", "pp. 19, 21: a mechanical annunciator and its gongs"),
    "mappin1881": ("Mappin & Webb, catalogue", "1881", "https://archive.org/details/MappinAndWebbCatalogue1881", "dish covers, side dishes, cake baskets in silver plate"),
    "meriden1883": ("Meriden Britannia Co., illustrated catalogue", "1883", "https://archive.org/details/illustradedcata00meriuoft", "p. 6 a tea service on a 24 in tray; p. 21 a five-bottle castor"),
    "chaswilliams1880": ("Charles Williams Sons, mantels", "c. 1880", "https://archive.org/details/illustratedcatal00chas_0", "no. 4: a 5-6 ft shelf, 47 in high, a 30 x 32 in opening"),
    "ingraham1881": ("E. Ingraham & Co., illustrated catalogue of clocks", "1881", "https://archive.org/details/illustratedcatalogueingrahamclocks00bris", "p. 28 a 10 in mantel clock; p. 30 a pair of 9 1/2 in coupes"),
    "lassetter1879": ("F. Lassetter & Co., catalogue", "1879", "https://archive.org/details/Lassetter57478", "fire irons on a stand"),
    "folding_guard": ("Victorian folding brass fire guard (dealer's SW294)", "19th c.", "https://www.1stdibs.com/furniture/more-furniture-collectibles/home-accents/screens-room-dividers/victorian-folding-brass-fire-screen-peacocks-tail-fire-guard/id-f_36208172/", "24 x 33 in open; no exact year given"),
    "si_chair": ("Smithsonian, walnut side chair SI.1965.098", "1880-1900", "https://www.si.edu/es/object/chair-side%3Aahhpcc_SI.1965.098", "86.7 x 42.9 x 48.3 cm"),
    "met_piano1853": ("Metropolitan Museum, square piano 06.1312", "1853", "https://www.metmuseum.org/art/collection/search/503678", "2233 x 1180 x 959 mm, rosewood, 85 keys"),
    "stool1880": ("Richmond Hill Antiques, piano stool CP2116", "c. 1880", "https://www.richmondhillantiques.co.uk/product/cp2116/", "32 cm seat, 47-56 cm high"),
    "met_stand1880": ("Metropolitan Museum, pedestal 5558", "c. 1880", "https://www.metmuseum.org/art/collection/search/5558", "a jardiniere's pedestal 1029 mm high"),
    "case1880": ("Regent Antiques, octagonal display cabinet 04107", "c. 1880", "https://www.regentantiques.com/itemDetails/04107-Antique-Victorian-Chippendale-Display-Cabinet-c.1880", "1830 x 1100 x 1100 mm"),
    "met_clock": ("Metropolitan Museum, tall clock 8145", "early 19th c.", "https://www.metmuseum.org/art/collection/search/8145", "2210 x 524 x 289 mm: an heirloom by 1882"),
    "bracketlamp": ("Kerosene bracket lamp with reflector (collector's site)", "19th c.", "https://www.oldlampsandthings.com/product/glass-kerosene-lamp-and-rare-bracket/", "16 1/2 in high, 7 in reflector"),
    "met_rug": ("Metropolitan Museum, carpet 452277", "19th c.", "https://www.metmuseum.org/art/collection/search/452277", "160 x 106.7 cm"),
    "rods": ("Christie's, brass stair rods", "late 19th c.", "https://www.christies.com/en/lot/lot-4252193", "25 in rods"),
    "portieres": ("Victorian velvet portieres (auction)", "19th c.", "https://www.onesourceauctions.com/auction-lot/rare-antique-19th-century-victorian-pair-of-porti_A224FB3B4F", "117 x 23 in each"),
    "trunk1875": ("Victorian travelling trunk (dealer's 1070871)", "c. 1875", "https://www.sellingantiques.co.uk/1070871/victorian-travelling-trunk-circa-1875/", "83 x 57 x 44 cm"),
    "belvoir1870": ("Pair of walnut bedside cupboards, marble tops", "c. 1870", "https://belvoir.co/antique/antique-pair-walnut-marble-bedside-nightstand-cupboards-c-1870/", "86 x 41 x 41 cm"),
    "screen_vict": ("Victorian mahogany three-panel screen (dealer's 965114)", "19th c.", "https://www.sellingantiques.co.uk/965114/victorian-mahogany-three-panel-decoupage-screen/", "187 x 206 cm open"),
    "kochs1888": ("T. Kochs, Illustrated catalogue of barbers' supplies", "1888", "https://upload.wikimedia.org/wikipedia/commons/b/bf/Illustrated_catalogue_of_barbers%27_supplies_..._Spring_1888_%28IA_illustratedcatal03koch%29.pdf#page=109", "the cased copper bath, 5 1/2 ft x 24 in x 19 in"),
    "met_wash": ("Metropolitan Museum, washstand service 208132", "1880-90", "https://www.metmuseum.org/art/collection/search/208132", "basin, ewer, soap and brush boxes"),
    "met_pot": ("Metropolitan Museum, chamber pot 4480", "c. 1865", "https://www.metmuseum.org/art/collection/search/4480", "its size and lid"),
    "met_warmer": ("Metropolitan Museum, bed warmer 9727", "19th c.", "https://www.metmuseum.org/art/collection/search/9727", "a brass pan on a turned handle"),
    "met_decanter": ("Metropolitan Museum, American decanter 684353", "1855", "https://www.metmuseum.org/art/collection/search/684353", "cut glass, a quart"),
    "si_icepitcher": ("Smithsonian, ice pitcher and stand NMAH 300808", "c. 1876", "https://collections.si.edu/search/detail/edanmdm%3Anmah_300808?print=yes", "a tilting silver-plated pitcher"),
    "met_cooler": ("Metropolitan Museum, wine cooler 9872", "c. 1830", "https://www.metmuseum.org/art/collection/search/9872", "its size; an old piece by 1882"),
    "met_goblet": ("Metropolitan Museum, American goblet 4107", "1830-70", "https://www.metmuseum.org/art/collection/search/4107", "pressed glass"),
    "met_compote": ("Metropolitan Museum, American compote 2224", "1870-90", "https://www.metmuseum.org/art/collection/search/2224", "pressed glass"),
    "rings1880": ("Silver napkin rings (dealer's L7950)", "1880", "https://www.ifranks.com/silverware/l7950-silver-napkin-rings", "a ring's size"),
    "met_tureen": ("Metropolitan Museum, tureen 7703", "c. 1865", "https://www.metmuseum.org/art/collection/search/7703", "made for the American market"),
    "standlamp": ("Jeffrey S. Evans, kerosene stand lamp (auction)", "1870-80", "https://live.jeffreysevans.com/online-auctions/jeffrey-evans/latticinio-stripe-font-kerosene-stand-lamp-6383782", "9 in to the collar, a 3 1/2 in foot"),
    "met_brush": ("Metropolitan Museum, hand glass 210682 and hairbrush 210047", "late 19th c.", "https://www.metmuseum.org/art/collection/search/210682", "a silver-backed pair"),
    "met_ink": ("Metropolitan Museum, American inkstand 4432", "1830-40", "https://www.metmuseum.org/art/collection/search/4432", "108 x 175 mm; an old piece by 1882"),
    "met_scent": ("Metropolitan Museum, scent bottle 487945", "c. 1880-90", "https://www.metmuseum.org/art/collection/search/487945", "its size and mount"),
    "si_spittoon": ("Smithsonian, brass spittoon NMAH 868612", "19th c.", "https://americanhistory.si.edu/collections/object/nmah_868612", "a two-piece spittoon"),
    "russell1870": ("Russell & Erwin door plate; Hopkins & Dickinson knob", "1870; 1879", "https://www.antiquedoorhardware.com/product/victorian-back-plate-by-russell-erwin/", "cast bronze door furniture"),
    "scuttle1880": ("Victorian brass helmet coal scuttle (dealer's AS526)", "c. 1880", "https://www.antiques-atlas.com/antique/victorian_brass_helmet_coal_scuttle_-_coal_bucket_a1948/as526a1948", "its size"),
    "gladstone1880": ("Victorian leather Gladstone bag (dealer)", "c. 1880", "https://www.antiques.co.uk/antique/victorian-leather-gladstone-bag", "its size and frame"),
    "hatcase": ("Leather top-hat case (auction)", "late 19th c.", "https://www.ebth.com/items/10467984-victorian-felted-beaver-top-hat-in-leather-case-late-19th-century", "its size"),
    "bootbox": ("Oak bootblack's box (dealer)", "later 19th c.", "https://www.inanutshellantiquesandinteriors.co.uk/stock/Antique-Shoe-Shine-Box-p583575281", "41 x 30 x 32 cm"),
    "vic_sewing": ("Museums Victoria, sewing case ST 25474", "c. 1850-1910", "https://collections.museumsvictoria.com.au/items/414849", "a leather sewing case"),
}

SOURCES.update({
    "met_portrait": ("Metropolitan Museum, Faces of a New Nation (Bulletin, summer 2003), plate 15", "18th to early 19th c.", "https://resources.metmuseum.org/resources/metpublications/pdf/Faces_of_a_New_Nation_American_Portraits_of_the_18th_and_Early_19th_Centuries_The_Metropolitan_Museum_of_Art_Bulletin_v_61_no1_Summer_2003.pdf#page=26", "a 1251 x 1003 mm canvas"),
    "met_candelabrum": ("Metropolitan Museum, French candelabrum 238631", "19th c.", "https://www.metmuseum.org/art/collection/search/238631", "559 mm high"),
    "doornumber": ("Porcelain door number (dealer)", "date uncertain", "https://www.ebay.com/itm/226077331087", "3 x 2 1/4 in"),
    "hotelkey": ("Victorian hotel key and tag (dealer)", "1800s", "https://www.etsy.com/listing/4465000920/rare-vintage-1800s-victorian-era-hotel", "a 3 1/4 x 2 in tag, a 3 1/2 in key"),
})
# Days 30 to 61: the first source each prop's README on ChatGPT's branch cites, as it gives it.
SOURCES.update({f"gpt_{k}": tuple(v) for k, v in json.loads((HERE / "sources_30_61.json").read_text()).items()})
# Reviewed and sent back (README.md "The verdicts"): on the plan as jobs still to make, each with what its fix asks.
FIXES = [
    ("lobby", {"id": "baron_portrait", "kit": "baron_portrait", "job": "the Baron himself over the desk (H6), in place of the kit's painting", "size_cm": [124, 10, 149], "material": "oil on canvas, a gilt frame", "finish": "varnished oil, water gilding",
               "wear": "varnish a little yellowed, the gilt rubbed at the corners", "qty": 1, "place": "over the key board, when it's remade", "facing": 0, "source": ["met_portrait"], "seen_from": "1.5 to 8 m", "class": "wall-hung",
               "members": [{"id": "frame", "grain": "none", "material": "gilt wood"}, {"id": "canvas", "grain": "none", "material": "canvas"}],
               "note": "Sean, 2026-12-30 (#2191): remake it to match his face on the casting sheet (docs/casting/sheet.md). The sheet's face is still a suggestion: his own isn't picked yet.",
               "chatgpt": "Your day 21 portrait's frame and size are right: keep them. Repaint the man to the casting sheet's Baron: about sixty, a white man weathered at the cheeks and soft at the hands, a long composed face, a high forehead, heavy-lidded grey or pale eyes that watch you, short grey-white combed hair, a neat short grey beard; upright, well fed, not fat. Painted as a good provincial portrait of about 1880 in oils, not a photograph."}),
    ("parlour", {"id": "flowers", "kit": "floral_centrepiece", "job": "the house's one vase of flowers", "size_cm": [25, 25, 49], "material": "a silver-plated vase, late-June garden flowers",
                 "finish": "chased plate; petals and leaves matt, thin", "wear": "plate rubbed at the foot; a petal or two dropped", "qty": 1, "place": "on the piano", "facing": 180,
                 "source": ["mappin1881"], "seen_from": "0.5 to 6 m", "class": "counter-top", "members": [{"id": "vase", "grain": "none", "material": "plated metal"}, {"id": "sprigs", "grain": "none", "material": "stems, leaves, petals"}],
                 "note": "Reviewed 2026-12-22: the tulips are faceted and papery, and tulips are over by late June.",
                 "chatgpt": "Your day 16 vase is right: keep it. Redo the flowers: it is late June in Colorado, so roses, larkspur and sweet peas from a garden instead of tulips; curved petals with thickness at the edge, no flat facets at 1 m."}),
    ("dining", {"id": "candelabra", "kit": "candelabrum", "job": "candlelight for the Baron's table", "size_cm": [37, 16, 56], "material": "silver plate; three wax tapers", "finish": "bright plate gone soft; ivory wax",
                "wear": "wax runs on the drip pans, tarnish in the scrolls", "qty": 2, "place": "on the first sideboard's ends", "facing": 90, "source": ["met_candelabrum"], "seen_from": "0.5 to 6 m", "class": "counter-top",
                "members": [{"id": "stem", "grain": "none", "material": "plated metal"}, {"id": "tapers", "grain": "none", "material": "wax, a burnt wick each"}],
                "note": "Reviewed 2026-12-22: three empty sockets, so it can't be lit or read as in use.",
                "chatgpt": "Your day 26 candelabrum is right: keep it. Add three wax tapers as separate pieces (taper_1, taper_2, taper_3; about 2.2 cm across, burnt to 15, 17 and 16 cm) each with a short black wick, and wax runs on the pans. No flame. Give each wick tip's height in the README."}),
    ("hall", {"id": "door_numbers", "kit": "door_number", "job": "each guest room's number", "size_cm": [8, 1, 6], "material": "white enamel oval in a brass bezel", "finish": "black numeral, gloss enamel",
              "wear": "a chip at a screw, brass dulled", "qty": 10, "place": "on each guest door at eye height", "facing": 0, "source": ["doornumber"], "seen_from": "0.4 to 4 m", "class": "hand-held",
              "members": [{"id": "plate", "grain": "none", "material": "enamelled iron, brass"}], "note": "Reviewed 2026-12-22: made as 7; the hotel has rooms 1-6 and 9-12, no 7 or 8.",
              "chatgpt": "Your day 28 door number is right but for its 7: the hotel has no room 7. Make ten: 1, 2, 3, 4, 5, 6, 9, 10, 11, 12, one shared cartouche and one atlas for all, the numerals as separate meshes numeral_1 to numeral_12."}),
    ("lobby", {"id": "room_keys", "kit": "room_key", "job": "the rooms' keys on their hooks", "size_cm": [5, 1, 18], "material": "iron key, brass tag", "finish": "stamped number", "wear": "bright where thumbs rub",
               "qty": 10, "place": "on the key board behind the desk", "facing": 90, "source": ["hotelkey"], "seen_from": "0.3 to 3 m", "class": "hand-held",
               "members": [{"id": "key", "grain": "none", "material": "iron"}, {"id": "tag", "grain": "none", "material": "brass"}], "note": "Reviewed 2026-12-22: made as 7; the hotel has rooms 1-6 and 9-12, no 7 or 8.",
               "chatgpt": "Your day 28 key is right but for its 7: the hotel has no room 7. Make the tag in ten numbers: 1, 2, 3, 4, 5, 6, 9, 10, 11, 12, one shared key and link, tags as separate meshes tag_1 to tag_12, one atlas."}),
]

T = [(x, z) for z in (10.5, 13.3) for x in (2.3, 4.95, 7.6)]  # the six tables' middles (long way along x)
CHAIRS = [(-0.46, -0.72, 0), (0.46, -0.72, 0), (-0.46, 0.72, 180), (0.46, 0.72, 180), (-1.08, 0.0, 90), (1.08, 0.0, 270)]
SHUT = 0.5  # a cover past this at the end next to another table is left off: two chairs won't go back to back between them
TABLE, SIDE, CENTRE = 0.74, 0.93, 0.71  # part A's tables, sideboard slab and centre table, their tops


def at_tables(name, kit, y, spots, face=0):
    return [(f"{name}_{i}_{k}", kit, (round(tx + s[0], 3), y, round(tz + s[1], 3)), s[2] if len(s) > 2 else face)
            for i, (tx, tz) in enumerate(T) for k, s in enumerate(spots) if not (tx < 7.0 and k == 5 and s[0] > SHUT)]


# room: [(plan id, kit, what it does there, sources, where in words, [(entry id, kit, (x, y, z), facing[, more])])]. `swap`: the plan's
# entry of that id was a stand-in from the kit; it takes the new one.
ROOMS = {
    "office": [
        ("iron_safe", "hotel_safe", "the house's money and the guests' valuables", ["butler1886"], "in the front corner behind the desk", [("iron_safe", "hotel_safe", (15.15, 0, 0.52), 0)]),
    ],
    "lobby": [
        ("tariff", "hotel_tariff", "the rates and rules every guest reads", ["palmer1873", "rice1879"], "on the bar's wall by the desk", [("tariff", "hotel_tariff", (17.63 - FACE, 1.7, 5.3), 270)]),
        ("annunciator", "service_annunciator", "the rooms' bell pulls: which room wants the maid", ["ostrander1882"], "on the office's partition behind the desk", [("annunciator", "service_annunciator", (17.2, 1.7, 3.08), 0)]),
        ("ore_case", "ore_cabinet", "the Baron's advertisement: ore from the district's mines", ["case1880"], "in the open floor off the doors' way to the stair", [("ore_case", "ore_cabinet", (11.5, 0, 6.4), 0)]),
        ("bag", "gladstone_bag", "a guest's luggage waiting for the boy", ["gladstone1880"], "by the settee", [("bag", "gladstone_bag", (9.5, 0, 5.4), 90)]),
        ("hat_case", "hat_case", "with the bag", ["hatcase"], "by the settee", [("hat_case", "hat_case", (9.5, 0, 7.42), 90)]),
        ("spittoons", "brass_spittoon", "for the chewers", ["si_spittoon"], "by the desk and the settees", [("spittoon_0", "brass_spittoon", (10.2, 0, 7.3), 0), ("spittoon_1", "brass_spittoon", (14.4, 0, 5.75), 0), ("spittoon_2", "brass_spittoon", (10.2, 0, 1.2), 0)]),
    ],
    "bar": [
        ("spittoons", "brass_spittoon", "for the bar's men", ["si_spittoon"], "along the bar's foot", []),
    ],
    "parlour": [
        ("mantel", "parlour_mantel", "the room's centre: shut for the summer behind its iron front", ["chaswilliams1880"], "on the alley wall between its windows", [("mantel", "parlour_mantel", (0.1, 0, 5.6), 90)]),
        ("mantel_clock", "mantel_clock", "the time, for the ladies", ["ingraham1881"], "on the mantel's middle", [("mantel_clock", "mantel_clock", (0.27, 1.193, 5.6), 90)]),
        ("bronzes", "bronze_ornaments", "the pair on the mantel", ["ingraham1881"], "either end of the mantel", [("bronze_0", "bronze_ornaments", (0.26, 1.193, 5.0), 90), ("bronze_1", "bronze_ornaments", (0.26, 1.193, 6.2), 90)]),
        ("fire_screen", "fire_screen", "hides the summer front", ["folding_guard"], "before the mantel", [("fire_screen", "fire_screen", (0.62, 0.02, 5.6), 90)]),
        ("fire_irons", "fire_irons", "for the winter's fire", ["lassetter1879"], "at the mantel's side", [("fire_irons", "fire_irons", (0.42, 0, 6.6), 90)]),
        ("scuttle", "coal_scuttle", "the coal, half full since April", ["scuttle1880"], "at the mantel's other side", [("scuttle", "coal_scuttle", (0.5, 0, 4.5), 90)]),
        ("hearth_rug", "parlour_rug", "before the mantel", ["met_rug"], "before the mantel", [("hearth_rug", "parlour_rug", (1.4, 0, 5.6), 0)]),
        ("piano", "square_piano", "the parlour's piano: a big old square one, freighted in second-hand", ["met_piano1853"], "against the back wall", [("piano", "square_piano", (2.0, 0, 7.91), 180)]),
        ("stool", "hotel_piano_stool", "its stool", ["stool1880"], "at the piano", [("stool", "hotel_piano_stool", (2.0, 0, 6.99), 0)]),
        ("tea", "silver_tea_service", "tea for the ladies and for whoever the Baron wants charmed", ["meriden1883"], "on the centre table", [("tea", "silver_tea_service", (4.59, CENTRE, 4.31), 0)]),
        ("fern", "parlour_palm", "the parlour's palm", ["met_stand1880"], "in the corner by the window", [("palm", "parlour_palm", (8.35, 0, 0.85), 0)]),
    ],
    "dining": [
        ("chairs", "dining_chair", "a chair to each place", ["wanamaker1887", "si_chair"], "six round the end tables, five round the rest", at_tables("chair", "dining_chair", 0, CHAIRS)),
        ("castors", "silver_castor", "vinegar, oil, mustard, pepper, cayenne", ["meriden1883"], "in the middle of each table", at_tables("castor", "silver_castor", TABLE, [(0.0, 0.0)])),
        ("compotes", "fruit_compote", "apples and pears", ["met_compote"], "on every other table", [e for e in at_tables("compote", "fruit_compote", TABLE, [(0.32, 0.0)]) if e[0][8] in "024"]),
        ("napkins", "napkin_ring", "the regulars' napkins in their rings", ["rings1880"], "by each cover", at_tables("napkin", "napkin_ring", TABLE, [(-0.7, -0.38, 0), (0.22, -0.38, 0), (-0.22, 0.38, 180), (0.7, 0.38, 180), (-0.62, 0.02, 90), (0.62, 0.12, 270)])),
        ("goblets", "wine_goblet", "for the wine and the ice water", ["met_goblet"], "by each cover", at_tables("goblet", "wine_goblet", TABLE, [(-0.28, -0.3), (0.64, -0.3), (-0.64, 0.3), (0.28, 0.3), (-0.58, -0.2), (0.58, -0.12)])),
        ("tureen", "silver_soup_tureen", "the soup", ["met_tureen"], "on the first sideboard", [("tureen", "silver_soup_tureen", (0.42, SIDE, 11.65), 90)]),
        ("dish", "covered_dish", "the roast, covered", ["mappin1881"], "on the first sideboard", [("dish", "covered_dish", (0.42, SIDE, 12.2), 90)]),
        ("ice_water", "ice_pitcher", "ice water: the hotel's boast in July", ["si_icepitcher"], "on the second sideboard", [("ice_water", "ice_pitcher", (9.4, SIDE, 12.0), 270)]),
        ("cake", "cake_stand", "the day's cake", ["mappin1881"], "on the second sideboard", [("cake", "cake_stand", (9.4, SIDE, 11.55), 270)]),
        ("cooler", "wine_cooler", "the Baron's champagne on the cellar's ice", ["met_cooler"], "on the second sideboard", [("cooler", "wine_cooler", (9.4, SIDE, 12.4), 270)]),
        ("china", "china_cabinet", "the good china, locked", ["dbhpower", "wanamaker1887"], "against the stair hall's wall", [("china", "china_cabinet", (9.48, 0, 13.9), 270)]),
        ("china_stock", "porcelain_group", "the good china itself", ["wanamaker1887"], "on the china cabinet's shelves", [(f"china_{i}_{k}", "porcelain_group", (9.5, y, 13.9 + dz), 270) for i, y in enumerate((0.8385, 1.1165, 1.3945)) for k, dz in enumerate((-0.21, 0.21))]),
    ],
    "grand_hall": [
        ("tall_clock", "tall_clock", "strikes the hours for the whole house", ["met_clock"], "against the dining room's wall under the stair's return", [("tall_clock", "tall_clock", (9.96, 0, 11.1), 90)]),
        ("runner", "stair_runner_step", "the grand stair's red runner (CANON H13), a step at a time so each goes with its tread", ["rods"], "up the centre flight", [("runner", "stair_runner_step", (13.41, 0.187, 8.91), 180, {"row": {"kits": ["stair_runner_step"], "count": 12, "step": [0, 0.187, 0.25]}})]),
        ("brackets", "bracket_lamp", "the public rooms' wall lamps, in place of the plain reflector lamps: here, the lobby, the parlour, the dining room, the hall upstairs, the gallery and the suite", ["bracketlamp"], "at the spec's own lamp places (make_spec.py `lamps.kit`)", []),
    ],
    "suite_parlour": [
        ("drapes", "velvet_curtains", "the Baron's window onto the gallery", ["portieres"], "at the French doors", [("curtains", "velvet_curtains", (13.41, UP + 1.51, 0.1), 0)]),
        ("decanter", "cut_decanter", "the Baron's claret", ["met_decanter"], "on the centre table", [("decanter", "cut_decanter", (13.3, UP + CENTRE, 3.0), 0)]),
        ("ink", "inkstand", "for the letters he writes (Rourke's, S7)", ["met_ink"], "on the writing table", [("ink", "inkstand", (14.85, UP + 0.76, 3.0), 270)]),
    ],
    "suite_bed": [
        ("linen", "bed_linen", "the only linen like it in town", ["cooperhall1873"], "on the carved bed's mattress", [("linen", "bed_linen", (9.7, UP + 0.588, 4.93), 180)]),
        ("bedside", "bedside_cabinet", "one each side of the bed", ["belvoir1870", "dbhpower"], "either side of the bed", [("bedside_0", "bedside_cabinet", (8.7, UP, 5.8), 180), ("bedside_1", "bedside_cabinet", (10.7, UP, 5.8), 180)]),
        ("lamp", "hotel_bedside_lamp", "the bedside light (its flame the room's own source, #2132)", ["standlamp"], "on the bedside cabinets", [("bed_lamp_0", "hotel_bedside_lamp", (8.7, UP + 0.86, 5.8), 180, {"light": 0.285, "lit": [19, 23], "energy": 0.8, "reach": 4.0, "shadows": False}), ("bed_lamp_1", "hotel_bedside_lamp", (10.7, UP + 0.86, 5.8), 180)]),
        ("screen", "hotel_screen", "to dress behind", ["screen_vict"], "before the wash corner", [("screen", "hotel_screen", (8.95, UP, 1.25), 0)]),
        ("brushes", "dressing_pair", "his mirror and brush", ["met_brush"], "on the dresser", [("brushes", "dressing_pair", (8.25, UP + 0.8515, 2.8), 90)]),
        ("scent", "scent_bottle", "bay rum in a better bottle", ["met_scent"], "on the dresser", [("scent", "scent_bottle", (8.2, UP + 0.8515, 3.35), 90)]),
        ("basin", "wash_set", "the suite's painted basin and ewer", ["met_wash"], "on the marble washstand", [("wash_set", "wash_set", (10.0, UP + 0.746, 0.36), 0)]),
        ("toilette", "toilette_boxes", "soap and brushes", ["met_wash"], "on the marble washstand", [("toilette", "toilette_boxes", (10.36, UP + 0.746, 0.36), 0)]),
        ("pot", "hotel_chamber_pot", "under the bed", ["met_pot"], "under the bed", [("suite_pot", "hotel_chamber_pot", (9.2, UP, 4.6), 180)]),
    ],
    "room_4": [
        ("pot", "hotel_chamber_pot", "under the bed", ["met_pot"], "under the bed", []),
        ("trunk", "hotel_trunk", "a rich guest's trunk", ["trunk1875"], "at the bed's foot", [("trunk_4", "hotel_trunk", (5.2, UP, 3.0), 180)]),
    ],
    "corridor": [
        ("sewing", "sewing_case", "the held woman's sewing (CANON H9): the mending she does against her 'debt'", ["vic_sewing"], "in her locked room (which room is Sean's: the plan has none marked)", []),
    ],
    "bath": [
        ("tub", "copper_bath", "the hot baths", ["kochs1888"], "along the wall, clear of the door", [("tub", "copper_bath", (11.75, UP, 19.28), 0)]),
        ("warming_pan", "warming_pan", "with the linen till winter", ["met_warmer"], "hung by its handle beside the linen press, when the press is up", []),
    ],
    "back_hall": [
        ("polish", "polish_box", "the boots are blacked here before breakfast", ["bootbox"], "by the boots at the yard door", [("polish", "polish_box", (12.45, 0, 21.5), 270)]),
    ],
    "hall": [
        ("door_plates", "door_furniture", "the guest doors' plates and knobs", ["russell1870"], "on each guest door (the doors' own hardware: placed when a door takes it)", []),
    ],
}
SWAPPED = {("bar", "spittoons"), ("lobby", "spittoons"), ("parlour", "piano"), ("parlour", "stool"), ("parlour", "fern"), ("dining", "chairs"), ("suite_parlour", "drapes"), ("suite_parlour", "decanter"),
           ("suite_parlour", "ink"), ("suite_bed", "lamp"), ("suite_bed", "basin"), ("suite_bed", "pot"), ("room_4", "pot"), ("room_4", "trunk"), ("bath", "tub")}
QTY = {("grand_hall", "runner"): 12, ("grand_hall", "brackets"): 9, ("bar", "spittoons"): 3,
       ("hall", "door_plates"): 10, ("corridor", "sewing"): 1, ("room_4", "pot"): 1}
LATER = [(room, kit, (kit, at, facing), where, now) for room, kit, at, facing, where, now in PLACES]
for (room, at, where, now), kits in PILES.items():
    y = at[1]
    for i, kit in enumerate(kits):  # each on the one under it, not squared up
        LATER.append((room, kit, (kit, (at[0], round(y, 4), at[2]), 270 + (i * 7) % 17 - 8), where, now))
        y += json.loads((GAME / f"assets/props/kit/{kit}.json").read_text())["members"][0]["size"][1]
for room, kit, (_, at, facing), where, now in LATER:
    ROOMS.setdefault(room, []).append((kit, kit, PROPS[kit]["doc"].split(": ")[0].rstrip("."), [f"gpt_{kit}"], where, [(kit, kit, at, facing)]))
assert len({k[1] for k in LATER}) == len(LATER) and {k[1] for k in LATER} | {"ivory_companion"} >= {k for k, v in PROPS.items() if int(str(v["day"])[:2]) >= 30}  # (and day 20's slate)
# What's built now (the rest wait for the valley's memory: README.md "The cost").
LIVE = set(json.loads((pathlib.Path(__file__).parent / "live.json").read_text())) | {k[1] for k in LATER if k[4] == B}


def main():
    plan = json.loads(PLAN.read_text())
    for k, (title, date, url, what) in SOURCES.items():
        plan["sources"][k] = {"title": title, "date": date, "url": url, "what": what}
    rooms = {r["id"]: r for r in plan["rooms"]}
    built, waiting = {}, {}
    for room, things in ROOMS.items():
        props = rooms[room]["props"]
        for pid, kit, job, src, where, places in things:
            e = {"id": pid, "kit": kit, "job": job, "qty": QTY.get((room, pid), len(places)), "place": where, "source": src}
            if len(places) == 1 and "row" not in (places[0][4] if len(places[0]) > 4 else {}):
                e["at"], e["facing"] = [places[0][2][0], places[0][2][2]], places[0][3]
            old = next((i for i, p in enumerate(props) if p["id"] == pid), None)
            if old is None:
                props.append(e)
            else:
                assert (room, pid) in SWAPPED or props[old]["kit"] == kit, (room, pid)
                props[old] = e
            for p in places:
                d = {"id": p[0], "kit": p[1], "at": [p[2][0], round(p[2][1], 4), round(p[2][2], 3)], "facing": p[3], "use": job, **(p[4] if len(p) > 4 else {})}
                (built if p[0] in LIVE else waiting).setdefault(room, []).append(d)
    for room, e in FIXES:
        props = rooms[room]["props"]
        props[:] = [p for p in props if p["id"] != e["id"]] + [dict(e, fix=True)]
    # The suite's painted ewer comes with its basin.
    rooms["suite_bed"]["props"] = [p for p in rooms["suite_bed"]["props"] if p["id"] != "pitcher"]
    PLAN.write_text(json.dumps(plan, indent=1, ensure_ascii=False))
    dress = json.loads(DRESSING.read_text())
    dress["batches"].pop("extras", None)
    if built:
        dress["batches"]["extras"] = [e for r in built.values() for e in r]
    dress["waiting"] = {"_doc": "#2178: ChatGPT's extras at their plan's places, not built: the valley has no memory to spare for them (experiments/prop_lab/hotel_extras/README.md \"The cost\"), and the things on part A's furniture (#2178) stand at its tops' heights. Written by places.py there; its render.gd draws them. Move one into `batches` by its id in live.json.", **waiting}
    DRESSING.write_text(json.dumps(dress, indent="\t", ensure_ascii=False) + "\n")
    print("plan: %d props; built %d, waiting %d" % (sum(len(t) for t in ROOMS.values()), sum(map(len, built.values())), sum(map(len, waiting.values()))))


if __name__ == "__main__":
    main()
