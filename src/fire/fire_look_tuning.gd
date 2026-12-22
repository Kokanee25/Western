class_name FireLookTuning
extends Resource
## How fire looks (config/fire_look.tres; FireLook, docs/briefs/flames.md). How it burns is FireTuning's.

## How bright a flame's brightest is (the scene's own light units: the sun's about 1 to 3).
@export var flame_energy := 1.7
## How much of what's behind it the flame itself hides (its soot).
@export var flame_body := 0.85
## How much of the fire's own light its smoke gives back.
@export var smoke_glow := 0.5
## By fuel (dry pine, painted wood, kerosene, cloth): the smoke's colour, how much it covers against the
## sheet's, and how much cooler the flame burns (of the ramp, 1,000 to 2,100 K).
@export var smoke_colours: Array[Color] = [Color(0.46, 0.44, 0.42), Color(0.2, 0.185, 0.175), Color(0.07, 0.065, 0.062), Color(0.4, 0.38, 0.36)]
@export var smoke_cover: Array[float] = [0.85, 1.15, 1.3, 0.8]
@export var cooler: Array[float] = [0.0, 0.04, 0.09, 0.03]
## The sun's and the sky's light on smoke, against what the scene's surfaces get.
@export var sun_on_smoke := 0.9
@export var sky_on_smoke := 1.0
## How fast smoke climbs (m/s) and the most billows in one column.
@export var smoke_climbs := 2.6
@export var puffs_most := 26
## Burning members within a cell this big (m) send up one column between them, at most this high (m).
@export var smoke_cell := 7.0
@export var smoke_highest := 26.0
## How fast a fire comes up to its heat, and dies down (a share a second).
@export var catches := 1.2
@export var dies := 1.8

@export_group("Near and far")
## Near you a fire is drawn in full, past `far_m` as one card to a lump; the lumps' cells by distance (m).
@export var near_m := 22.0
@export var far_m := 60.0
@export var lump_near := 1.5
@export var lump_mid := 2.6
@export var lump_far := 5.0
## Each doubling of a lump's burning members makes it this much taller; no lump is taller than `tallest` (m).
@export var lump_grows := 0.22
@export var tallest := 6.5
## Licks this tall are drawn as a building's fire (m).
@export var roof_from := 2.6
## Cards stand this far apart along a fire, of their width; at most this many.
@export var card_step := 0.6
@export var cards_near := 5
@export var cards_mid := 3

@export_group("Embers and shimmer")
@export var embers_a_metre := 9.0
@export var embers_most := 420
@export var ember_size := 0.006
@export var ember_energy := 9.0
@export var ember_m := 90.0
@export var shimmers := 4
@export var shimmer_m := 16.0

@export_group("Light")
## The lights of fires FireSystem didn't light (FireLook.lights): at most this many, this many shadowed.
@export var lights_most := 4
@export var lights_shadowed := 2
@export var light_colour := Color(1.0, 0.56, 0.24)
@export var light_energy := 1.6
@export var light_reach := 26.0
@export var light_joins := 4.5
