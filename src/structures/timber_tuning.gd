class_name TimberTuning
extends Resource
## What the timber can take (config/timber.tres): weight and strength per wood, and how members
## joined with nails behave. These are failure strengths (what breaks it), not the cautious design
## values a carpenter would size by. Rough-sawn, air-dried, 1880s western softwood.
## Reference: the USDA Wood Handbook (clear-wood strengths, cut down for rough, knotty, weathered
## stock) and period carpentry practice for how members were nailed.

## wood id -> {density kg/m³, bending Pa (modulus of rupture), compression Pa (along the grain),
## stiffness Pa (modulus of elasticity)}
@export var woods := {
	&"framing": {"density": 500.0, "bending": 45e6, "compression": 34e6, "stiffness": 11e9},
	&"floor": {"density": 520.0, "bending": 45e6, "compression": 34e6, "stiffness": 11e9},
	&"weathered_pine": {"density": 420.0, "bending": 32e6, "compression": 26e6, "stiffness": 8.5e9},
	&"painted_ochre": {"density": 450.0, "bending": 38e6, "compression": 30e6, "stiffness": 9.5e9},
	&"painted_white": {"density": 450.0, "bending": 38e6, "compression": 30e6, "stiffness": 9.5e9},
	&"painted_red": {"density": 450.0, "bending": 38e6, "compression": 30e6, "stiffness": 9.5e9},
	&"painted_green": {"density": 450.0, "bending": 38e6, "compression": 30e6, "stiffness": 9.5e9},
	&"painted_rust": {"density": 450.0, "bending": 38e6, "compression": 30e6, "stiffness": 9.5e9},
	&"dark_trim": {"density": 520.0, "bending": 42e6, "compression": 32e6, "stiffness": 10e9},
	&"sign": {"density": 450.0, "bending": 38e6, "compression": 30e6, "stiffness": 9.5e9},
	&"glass": {"density": 2500.0, "bending": 40e6, "compression": 100e6, "stiffness": 70e9},
	# Rubble-stone laid in lime mortar: heavy and strong in compression, weak in bending.
	&"stone": {"density": 2300.0, "bending": 1.5e6, "compression": 12e6, "stiffness": 15e9},
	# Wrought and cast iron (a safe, a stove, a windpump's wheel): far past anything a ball, a
	# charge or a fall here could break (USDA Wood Handbook's figures for the woods; iron's from
	# period engineering tables, rounded).
	&"iron": {"density": 7600.0, "bending": 250e6, "compression": 250e6, "stiffness": 190e9},
	# Clear white oak, dressed (the prop kit's chairs and tables): the Wood Handbook's clear-wood
	# figures at 12% moisture, not cut down (furniture stock is picked clear); `toughness`, its work
	# to maximum load in bending (J/m³), is what a blow must put into it to break it (KitProp).
	# Black walnut, dressed (the prop kit's doctor's furniture, #788: its look is the material
	# library's walnut): the Wood Handbook's clear figures at 12% moisture (specific gravity 0.55,
	# MOR 101 MPa, compression 52.3 MPa, MOE 11.6 GPa, work to maximum load 74 kJ/m³).
	&"walnut": {"density": 610.0, "bending": 101e6, "compression": 52e6, "stiffness": 11.6e9, "toughness": 74e3},
	&"oak": {"density": 750.0, "bending": 105e6, "compression": 51e6, "stiffness": 12.3e9, "toughness": 101e3},
	# Cotton duck, a covered wagon's cover (the prop factory's): as a member a centimetre thick, the
	# weight of heavy duck (~0.5 kg/m²); nothing it carries, so its strengths are nominal.
	&"canvas": {"density": 50.0, "bending": 2e6, "compression": 0.5e6, "stiffness": 0.2e9, "toughness": 20e3},
	# Pressed hay, loose straw, a sack of grain, dry horse dung (the prop factory's, as one member
	# each): their weights in their boxes (a two-string bale ~27 kg, a 100 lb sack); soft.
	&"hay": {"density": 140.0, "bending": 0.3e6, "compression": 0.2e6, "stiffness": 0.01e9, "toughness": 5e3},
	&"straw": {"density": 40.0, "bending": 0.1e6, "compression": 0.05e6, "stiffness": 0.005e9, "toughness": 2e3},
	&"grain_sack": {"density": 560.0, "bending": 0.5e6, "compression": 1.0e6, "stiffness": 0.02e9, "toughness": 10e3},
	&"dung": {"density": 300.0, "bending": 0.1e6, "compression": 0.1e6, "stiffness": 0.005e9, "toughness": 2e3},
	# Dry, weathered bone (a steer's skull and horns, the prop lab's, 2026-10-24): as a member's box
	# its weight spread through the box (a skull and horns ~5 kg, mostly air inside); brittle: a
	# ball or a fall cracks it (fresh cortical bone ~100 MPa, weathered far less). Doesn't burn
	# (FireTuning.fireproof).
	# A green ponderosa pine log, cut this season (the coach heist's, #770/#784): the Wood Handbook's
	# green weight (~740 kg/m³ with its sap) and green clear-wood strengths (MOR 35 MPa, compression
	# along the grain 16.9 MPa, MOE 6.9 GPa). RollingLog's mass comes from it.
	&"green_pine": {"density": 740.0, "bending": 35e6, "compression": 16.9e6, "stiffness": 6.9e9, "toughness": 40e3},
	&"bone": {"density": 450.0, "bending": 30e6, "compression": 60e6, "stiffness": 10e9, "toughness": 8e3},
	# Harness and sole leather (the prop lab, 2026-11-10: the Baron's coach's thoroughbraces and
	# boot): ~950 kg/m³; tough in tension (~25 MPa), a strap carries nothing in bending.
	&"leather": {"density": 950.0, "bending": 5e6, "compression": 2e6, "stiffness": 0.2e9, "toughness": 60e3},
	# Paper and card, a bundle of documents (the strongbox's): it burns, a ball goes through.
	&"paper": {"density": 700.0, "bending": 5e6, "compression": 3e6, "stiffness": 3e9, "toughness": 5e3},
}
@export var default_wood := {"density": 480.0, "bending": 40e6, "compression": 30e6, "stiffness": 10e9}

## A member hanging off a single support is held only by its nails: this is the bending moment
## (N·m) a nailed joint takes before it tears out.
@export var joint_moment := 120.0
## And the pull (N) a nailed joint holds before the nails draw out: what stops an overhang tipping
## a member up off its next support.
@export var joint_uplift := 600.0
## Each bullet hole weakens the section by this many hole-widths of timber (the splintering
## round a hole takes more than the hole itself).
@export var hole_weakening := 1.6
## Effective length factor for buckling: sheathed studs are braced by the boards nailed to them,
## free posts aren't.
@export var braced_buckling_factor := 0.5
@export var free_buckling_factor := 1.0

## Falling timber: joules per cubic metre of a member it lands on before that member breaks.
@export var impact_toughness := 30000.0
## A falling piece of building (several members still nailed together) breaks up into separate
## members when it lands faster than this (m/s).
@export var break_up_speed := 2.5
## Falls slower than this don't damage what they land on.
@export var harmless_speed := 1.5
## A body landing on boards from above (issue #759, BodyImpacts): the work a board takes before it
## breaks is its breaking load at that spot (its bending strength over its span between rafters or
## joists) times this (m: his flesh's and the board's give together), set in the falls lab
## (experiments/falls_lab/, `--body-stop`) so a man landing flat breaks roof boards from ~3-3.5 m, a
## porch roof's from ~2.5-3, floors from ~6 feet first (Sean's #762). A man lying or walking on it
## puts in nothing like it.
## Landing on his feet, a foot or shin with his middle over it carries this share of his weight
## (his ragdoll's knees fold at once where a man's take some of it).
@export var body_feet_share := 0.25
@export var body_stop := 0.4
## ... and only a part coming down this fast (m/s) counts (a fall of ~0.5 m; a man slumping or
## rolling on it, nothing).
@export var body_above_speed := 3.0
## A body landing on a kit prop, a chair or a table (#1962, KitProp.take_landing): the share of the
## work of stopping him that goes into its wood (a boot's, a hard knock, is the kit file's
## `blow_wood_share`, ~0.5: landing on it flat, his flesh gives far more and takes the rest). PROPOSED:
## set so a man falling flat onto a kit chair or a card table breaks nothing at a slump and breaks it
## by ~4 m/s (tests/test_fall_on_furniture.gd).
@export var body_land_wood_share := 0.25
## A board lying flat that he lands on (a tabletop's, a seat) splits along its grain at this share of
## the work that breaks it across: wood is ~1/20 as strong across its grain as in bending (Wood
## Handbook, clear white oak: tension perpendicular to the grain 5.5 MPa, modulus of rupture 105).
## PROPOSED 0.04, a little under, so a man landing flat at ~3 m/s splits a card table's top board
## every time, not only most (at 0.05 one fall in eight only cracked it).
@export var board_cleave := 0.04


func wood(id: StringName) -> Dictionary:
	return woods.get(id, default_wood)
