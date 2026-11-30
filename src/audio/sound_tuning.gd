class_name SoundTuning
extends Resource
## How sounds are placed in the world (GameAudio; the sound lab, docs/briefs/sound-lab.md). The
## lab's runs measure these against its baseline; Sean's ears decide.

@export_group("Gunshots")
## The report (its blast, close): full within `report_unit_size` metres, then falling 6 dB a
## doubling (Godot's inverse distance: unit_size / distance, capped at max_db).
@export var report_unit_size := 3.0
@export var report_db := 6.0
## The roll (the boom that carries, the hills sending it back): far quieter close, falling slowly,
## so a far shot is mostly its roll.
@export var roll_unit_size := 100.0
@export var roll_db := -20.0
@export var roll_max_db := -14.0
## Each slap off a front: the share of the report a timber wall throws back.
@export var slap_db := -8.0

@export_group("Dynamite")
## The blast: full within this many metres for one stick (more for a bigger charge, by the cube
## root of the weight), then −6 dB a doubling; the roll falls slowly, so a far blast is its thunder.
@export var blast_unit_size := 8.0
@export var blast_roll_unit_size := 150.0
@export var blast_roll_db := -14.0
@export var blast_roll_max_db := -4.0
## Clods and splinters landing round it after (one stick's worth; more by the cube root).
@export var debris_count := 10
## The recorded blast (BlastSounds, #596): which set of recordings plays (0: the synthesised blast
## above, the fallback). Each layer's level and how far it's full (the blast_unit_size above is the
## boom's; the roll keeps blast_roll_unit_size).
@export var blast_set := 1
@export var rec_boom_db := 3.0
@export var rec_crack_unit_size := 6.0
@export var rec_crack_db := 6.0
@export var rec_sub_unit_size := 30.0
@export var rec_sub_db := -2.0
@export var rec_roll_db := -12.0
@export var rec_roll_max_db := -4.0
@export var rec_debris_db := -10.0
@export var rec_groan_db := -6.0
## Boards and glass come down when a building is this near the charge; its timbers groan within
## rec_groan_reach.
@export var rec_wood_reach := 8.0
@export var rec_groan_reach := 15.0
## Charges going off together (#647's bundles on one plunger): within volley_s of the first and
## volley_m of it they're one volley; each after the first grows its sub and roll by volley_db
## (up to volley_grow_max charges) instead of playing its own.
@export var volley_s := 0.25
@export var volley_m := 60.0
@export var volley_db := 2.5
@export var volley_grow_max := 3

@export_group("Passes and strikes")
## A ball going by snaps only if it's faster than sound (buckshot near the muzzle; a black-powder
## .45's ball, ~270 m/s, doesn't: it whirrs). True: every true pass snaps, as before the lab (Sean's
## earlier rule, from modern rounds).
@export var subsonic_snaps := false

@export_group("How many at once")
## Placed sounds at once (playing or on their way); past it the quietest at the ears gives way.
@export var max_voices := 32
## Of one breaking sound (a member's crack, rubble's crash, a pane) at once.
@export var breaking_limit := 4

@export_group("Air, walls and rooms")
## The air's loss of highs: the high shelf's corner at 20 kHz / (1 + distance / this).
@export var air_metres := 25.0
## Through a wall: a low-pass at this and this much quieter.
@export var wall_cutoff_hz := 700.0
@export var wall_db := -6.0
## A timber room (AudioEffectReverb): its size, damping and how much of it is heard.
@export var room_size := 0.6
@export var room_damping := 0.45
@export var room_wet := 0.5
## Two sizes of room (C6, #1375): a room whose floor (by the four rays out from the sound, wall to
## wall) is under `small_room_m2` square metres rings short and close (a cell, an office, a
## shack); a bigger one (saloon B's bar room, the store) rings as above. Outdoors: no room, the
## slaps off the fronts.
@export var small_room_m2 := 36.0
@export var small_room_size := 0.25
@export var small_room_damping := 0.65
@export var small_room_wet := 0.35

@export_group("Other men (C6)")
## What you hear of the men round you (MenSounds): their steps within `step_reach` metres, their
## guns (the hammer, the gate, a round going in, a case and a dropped gun landing) within
## `gun_reach`, a body going down within `fall_reach`. Levels in dB at the man; `*_unit_size`: full
## within that many metres.
@export var step_reach := 30.0
@export var step_unit_size := 2.0
@export var step_walk_db := -10.0
@export var step_run_db := -3.0
@export var step_limp_db := -12.0
@export var step_crawl_db := -18.0
@export var gun_reach := 25.0
@export var gun_unit_size := 1.2
@export var cock_db := -4.0
@export var gate_db := -8.0
@export var insert_db := -10.0
@export var case_db := -10.0
@export var gun_drop_db := -2.0
@export var fall_reach := 50.0
@export var fall_unit_size := 4.0
@export var fall_db := 0.0
## Glass underfoot: a shard within this of a foot crunches.
@export var glass_foot_m := 0.45
@export var glass_db := -8.0
