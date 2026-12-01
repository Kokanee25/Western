class_name ShotMatch
## The painting's shot, staged for real: docs/concept/saloon-night.png. You're sat at a round card
## table in the saloon at night; a man sits at the table's left side, leaning in on his forearms
## with a tin cup in his hand, turned to you; the lamp burns between you, a bottle stands to the
## right, your own cup is in front of you. Every change to how people look is judged against the
## painting from here, in lamplight (tools/screenshots.gd view `shot_match_saloon`, and
## tools/side_by_side.py puts the two together). F5 in the game can jump here too (debug place).

## The card table at the back of the saloon we take over (world space, test street), and how far
## the whole set (table, props, him, your seat) is turned about it from the way it was fitted
## (degrees about Y): the set turns as one, so his fit to the painting holds, and only the room
## behind him changes. Turned (2026-10-01) so you look up the room toward the street as the
## painting does: the doors on your left, the stairs and balcony ahead, the bar on your right; and
## moved (2026-10-02) up the room beside the bar, so the tall front door is on your left with the
## moon in it, the back bar and its mirror fill the right and the balcony stands over the middle.
const TABLE := Vector3(5.36, 0.0, -23.61)
const ROOM_YAW := -72.8
## The same in the saloon's own space (gameplay, 2026-10-05: the saloon moved to Sean's map).
const TABLE_IN_SALOON := Vector3(6.64, 0.0, 6.81)
const ROOM_YAW_IN_SALOON := 107.2
const TABLE_HEIGHT := 0.76
const TABLE_RADIUS := 0.7
## Degrees the table top is turned about its axis (the grain across the eye's view).
const TOP_TURN := 53.0
## Where your eyes are, sat down, relative to the table's centre on the floor: a little right of
## it and back from its edge; and where you look. Fitted to the painting (2026-09-29): his eyes land
## where the painting has them (0.39 across, 0.40 down) at the painting's size (eye to chin 106 of
## its 941 px), and the props below are where the painting's pixels fall on the table top.
const EYE := Vector3(-0.504, 1.15, -1.034)
const LOOK := Vector3(0.385, 1.093, -0.362)
## The painting's lens is longer than the game's: about 48° top to bottom (77° across).
const FOV := 48.0
## Where he sits relative to the table: its left side (+X is your left, looking +Z). Fitted with his
## pose below (2026-10-01): his outline from your seat onto the painting's man's, his eyes onto its
## eyes and the cup in his hand onto its cup.
const SEAT := Vector3(0.778, 0.0, -0.467)
## Turned this far to his left from square to you (degrees), fitted with SEAT.
const TURN := 6.75
## His head as the painting has it: looking you in the eye, chin up a touch, turned a little and
## tipped toward his left shoulder; his chest turned a touch to his left; his right arm and wrist
## set so the mug in his palm sits where the painting's does with the back of his hand towards
## you (fitted with SEAT and TURN: his outline on the painting's man's, both his eyes on its eyes,
## the cup on its cup, his palm in front of the mug).
const POSE_OFFSETS := {&"head": Vector3(8.5, -8.5, 13.75), &"neck": Vector3(0.0, -5.5, 0.0),
		&"chest": Vector3(0.0, 4.5, 0.0), &"upper_arm_r": Vector3(1.5, 6.5, 0.0),
		&"forearm_r": Vector3(8.0, -6.5, 0.0), &"hand_r": Vector3(10.0, -12.5, -12.5)}
## A man whose head, hat or build differs is fitted on his own (tools/fit_shot.gd): his model's
## name -> any of "seat", "turn", "pose_offsets"; what's left out is SEAT, TURN, POSE_OFFSETS.
## stranger2s (the characters session's Rodin man, his head on its hitbox, refitted 2026-10-06 on
## his drawn eyes): his eyes 2.8 px from the painting's in its 1672 px frame, outline overlap 0.674,
## sitting upright with his face out from under the brim. His head turned 13° toward the bold
## painting's three-quarter view and rolled less (2026-10-12, the characters session's ask):
## outline overlap 0.683, his eyes 10 px off the night painting's, the cup as it was.
const FITS := {
	&"stranger2s": {"seat": Vector3(0.742, 0.0, -0.478), "pose_offsets": {
			&"head": Vector3(6.0, 0.0, 3.0), &"neck": Vector3(0.0, -0.5, 3.0),
			&"chest": Vector3(0.0, -2.25, 0.0), &"upper_arm_r": Vector3(1.5, 10.5, 0.0),
			&"forearm_r": Vector3(4.0, -10.5, 0.0), &"hand_r": Vector3(22.5, 8.125, -15.0)}},
	# The Studio's bold cowboy (2026-10-24, Sean: the new men in the pictures), tools/fit_shot.gd
	# --model= from sit_back: outline overlap 0.40, his eyes ~11 px off the painting's.
	&"bold_cowboy_s3_talking": {"pose": &"sit_back", "seat": Vector3(0.84, 0.0, -0.54), "pose_offsets": {
			&"head": Vector3(2.25, -13.25, 26.0), &"chest": Vector3(0.0, 6.0, 0.0),
			&"upper_arm_r": Vector3(0.0, 8.0, 0.0), &"forearm_r": Vector3(0.0, 8.0, 0.0),
			&"neck": Vector3(-32.5, 0.0, -3.5), &"abdomen": Vector3(0.0, 0.0, 0.0), &"hand_r": Vector3(-30.625, -20.0, -20.0)}},
}
## The background people in the pictures and on the street (the shot-match extras, the street's
## folk): the Studio's men, in turn (Sean, 2026-10-24: no more of the old MakeHuman body). Not the
## gang's or the town cast's own (TownLife), so a man isn't there twice.
const STUDIO_FOLK: Array[StringName] = [&"barkeep_s1", &"doctor_s1", &"colter_rider_s1", &"old_rancher_s1",
		&"young_drifter_s1", &"hothead_lyle_s1", &"bold_cowboy_s0", &"widow_s1"]
## Where the cup sits in his right hand (the hand's own space: its palm faces -X, the fingers run
## down -Y and curl towards the palm, the thumb is -Z).
const CUP_IN_HAND := Vector3(-0.05, -0.045, 0.02)
## Which generated body the seated man wears (assets/people/<model>.glb): the stylised Rodin man
## (`stranger2s`, the characters session's, the default since 2026-10-06), the Tripo man
## (`stranger`), or the MakeHuman `outlaw`; tools/screenshots.gd --model=. Each has his own seat
## and pose in FITS (else SEAT, TURN, POSE_OFFSETS, fitted to `stranger`).
## Since 2026-10-24 (Sean: "we need the new character for the pictures") the Studio's bold cowboy,
## with the talking face; his own fit in FITS (tools/fit_shot.gd).
static var model: StringName = &"bold_cowboy_s3_talking"


## The seated man's fit for the model he wears: "seat", "turn" or "pose_offsets" (FITS, else the
## old stranger's).
static func fit(key: StringName) -> Variant:
	var own: Dictionary = FITS.get(model, {})
	if own.has(key):
		return own[key]
	match key:
		&"seat":
			return SEAT
		&"turn":
			return TURN
	return POSE_OFFSETS


## Build the scene in the test street (clearing that table's own props) and seat the man.
## Returns him. `man` may be passed (a HumanBody not yet in the tree) to seat someone else.
static func stage(street: Node3D, man: HumanBody = null) -> HumanBody:
	var set := rig(street)
	var t := set.origin
	_clear_props(street, t)
	var root := Node3D.new()
	root.name = "ShotMatch"
	street.add_child(root)
	root.global_transform = set
	_table(root)
	_chair(root, fit(&"seat") + Vector3(0.1, 0.0, 0.07), 53.0)
	# On the table: the lamp beside him, the bottle nearer you on the right, your cup, his ashtray.
	# (The painting's lamp is about twice ours for a seated eye; ours stays the game's lamp.)
	var lamp := OilLamp.new()
	lamp.name = "TableLamp"
	lamp.set_meta(&"lamp_group", &"table")
	lamp.lit_from_hour = 0
	lamp.lit_until_hour = 24
	# The game's lamp (the painted man's light, paint_look, was tuned under it; mosaic-tiles' 2.6
	# was tried for the key on his face).
	lamp.energy = lamp_energy
	lamp.light_range = 7.0
	# Less of the room's smoke lit by it: a light a few centimetres inside the chimney lit the air
	# round the glass white, where the painting's chimney glows amber.
	lamp.haze = 0.4
	# His head is the side key's (KEY_FROM): the lamp low in front of him lit it flat and hot.
	lamp.cull_out = FACE_LAYER
	root.add_child(lamp)
	lamp.position = Vector3(0.183, TABLE_HEIGHT, -0.011)
	_bottle(root, Vector3(-0.152, TABLE_HEIGHT, -0.006))
	_cup(root, Vector3(0.027, TABLE_HEIGHT, -0.434))
	_ashtray(root, Vector3(0.239, TABLE_HEIGHT, -0.523))
	if man == null:
		man = HumanBody.new()
		man.name = "SeatedMan"
		man.person_id = &"stranger"  # his own clothes (materials are cached per person)
		man.body_model = model
		man.rng_seed = 7
		man.coat_color = Color(0.36, 0.25, 0.16, 1.0)
		man.vest_color = Color(0.2, 0.15, 0.11)
		man.shirt_color = Color(0.82, 0.77, 0.66)
		man.hat_color = Color(0.27, 0.19, 0.13)
		man.bandana_color = Color(0.1, 0.08, 0.07)
		# His dark hair to the collar, as the painting has it.
		var look: Dictionary = man.look.duplicate()
		look["hair_long"] = true
		man.look = look
	street.add_child(man)
	man.global_position = set * fit(&"seat")
	# Nearly square to you, as the painting's man sits.
	man.face(set * Vector3(EYE.x, 1.0, EYE.z))
	man.global_rotation.y += deg_to_rad(fit(&"turn"))
	man.set_pose(fit(&"pose") if FITS.get(model, {}).has("pose") else &"sit_lean")
	man.pose_offsets = (fit(&"pose_offsets") as Dictionary).duplicate()
	_chair_under(root, man)
	_cup_in_hand(man)
	for key: String in man.skin_meshes:
		if key.begins_with("head/"):
			(man.skin_meshes[key] as MeshInstance3D).layers |= FACE_LAYER
	_fill(root)
	_extras(street)
	_doorway(street)
	# The voxel trial (VoxelTrial, behind its flags): cube-built props and hat, smooth eyes.
	if VoxelTrial.props:
		VoxelTrial.replace_props(root, lamp.get_node_or_null(^"Model"), man)
	if VoxelTrial.hat:
		VoxelTrial.replace_hat(man)
	if VoxelTrial.eyes:
		VoxelTrial.add_eyes(man, root.to_global(EYE))
	return man


## A kit chair under the seated man (Sean, 2026-10-24: "he should be sitting on a chair"), turned
## as he is, its seat point where he sits, his weight on it (KitProp.sit), as a man sits in town.
static func _chair_under(root: Node3D, man: HumanBody) -> void:
	var old := root.get_node_or_null(^"HisChair")
	if old:
		FreeLog.note(old, "shot_match.gd:175")
		old.free()
	# Untyped and loaded by path: tools/screenshots.gd compiles this before the autoloads exist,
	# and the prop kit's classes name them.
	var chair: Node3D = load("res://src/props/prop_library.gd").spawn(&"chair")
	if chair == null:
		return
	chair.name = "HisChair"
	root.add_child(chair)
	chair.global_transform = Transform3D(Basis(Vector3.UP, man.global_rotation.y), man.global_position)
	if chair.has_method(&"seat_position"):
		var miss: Vector3 = man.global_position - chair.call(&"seat_position")
		miss.y = 0.0
		chair.global_position += miss
		chair.call(&"sit", man)


## The painting lights its man softly from your side as well as from the lamp: both cheeks warm
## (L* ~50) and his coat a readable mid brown (~20), where the lamp alone left his far cheek and
## the coat on your left near black. A warm spot from just right of your seat, aimed at him and
## no wider; no shadows, glints or haze (a fill, not a second key). Tuned against
## docs/concept/saloon-blocks.png. 2026-10-10 (merge 3b, with the characters session's judge of the
## man, tools/characters/judge_man.py): the fill was the key on his face (lit top tenth L* 80 to the
## painting's 55, median 43 to 29; the table lamp at a third of its light barely moved it) and his
## colour ran hot (chroma 30 to 22), so the fill is under a third as strong and nearer white; the
## whole frame needs the table lamp (at 0.5 the reference judge went 0.348 -> 0.612), so it's up.
## The man 0.722 -> 0.501, the whole frame 0.348 -> 0.331.
const FILL_FROM := Vector3(-0.15, 1.35, -1.25)
const FILL_AT := Vector3(0.6, 0.92, -0.55)
static var fill_energy := 0.04
## Trials (tools/screenshots.gd --shot-light=): the fill's aim height, cone and colour's warmth.
static var fill_at_y := FILL_AT.y
static var fill_from_y := FILL_FROM.y
static var fill_angle := 34.0
static var fill_warm := 0.4
## The side key (2026-10-13, Sean: the painting's man is side-lit with a deep shadow side, eyes
## in shadow under his brows; ours was lit from the front by the lamp and the fill, a pale mask):
## a warm spot on his right (your left), a little above his eyes so it gets under the brim (higher,
## the brim took all of it), aimed at his face, with shadows, so the cheek away from it falls into
## shadow. The fill
## above is down to a third so that side stays dark.
const KEY_FROM := Vector3(1.15, 1.28, -1.38)
const KEY_AT := Vector3(0.74, 1.08, -0.47)
static var key_energy := 4.0
## The render layer his head is on, which the table lamp leaves alone (OilLamp.cull_out).
const FACE_LAYER := 1 << 10
static var key_angle := 13.0
## The table lamp's energy (the key on his face).
static var lamp_energy := 2.2

static func _fill(root: Node3D) -> void:
	var fill := SpotLight3D.new()
	fill.name = "ViewerFill"
	root.add_child(fill)
	fill.position = Vector3(FILL_FROM.x, fill_from_y, FILL_FROM.z)
	fill.look_at(root.to_global(Vector3(FILL_AT.x, fill_at_y, FILL_AT.z)))
	fill.light_color = Color(1.0, 1.0, 1.0).lerp(Color(1.0, 0.87, 0.72), fill_warm)
	fill.light_energy = fill_energy
	fill.spot_range = 3.0
	fill.spot_angle = fill_angle
	fill.spot_angle_attenuation = 1.2
	fill.shadow_enabled = false
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	var key := SpotLight3D.new()
	key.name = "SideKey"
	root.add_child(key)
	key.position = KEY_FROM
	key.look_at(root.to_global(KEY_AT))
	key.light_color = Color(1.0, 0.8, 0.56)
	key.light_energy = key_energy
	key.spot_range = 3.0
	key.spot_angle = key_angle
	key.spot_angle_attenuation = 1.5
	key.shadow_enabled = true
	key.light_specular = 0.2
	key.light_volumetric_fog_energy = 0.0


## The painting's room has people in it: three men at cards in front of the door, one at the
## piano, two drinking at the bar with a barman behind it, one up on the balcony and one on the stair (the town's own
## barkeep stands further down the bar). Staged for the picture only (no brains): who's in the
## saloon in play is TownLife's business.
const EXTRAS := [
	# [name, saloon-space position, saloon-space point he faces, pose, shirt, vest, coat, hat, look]
	["CardPlayerA", Vector3(4.53, 0.0, 2.93), Vector3(4.75, 1.0, 3.7), &"sit", Color(0.78, 0.74, 0.64), Color(0.2, 0.16, 0.12), Color(0, 0, 0, 0), Color(0.16, 0.12, 0.1),
			{"hair": Color(0.15, 0.1, 0.07), "moustache": &"walrus", "beard": &"stubble", "age": 0.5, "brows": 0.7}],
	["CardPlayerB", Vector3(5.52, 0.0, 3.49), Vector3(4.75, 1.0, 3.7), &"sit", Color(0.62, 0.5, 0.36), Color(0.3, 0.2, 0.12), Color(0, 0, 0, 0), Color(0.24, 0.18, 0.12),
			{"hair": Color(0.3, 0.2, 0.1), "moustache": &"handlebar", "beard": &"none", "age": 0.6, "brows": 0.6}],
	["CardPlayerC", Vector3(3.98, 0.0, 3.91), Vector3(4.75, 1.0, 3.7), &"sit", Color(0.84, 0.82, 0.76), Color(0.12, 0.1, 0.09), Color(0, 0, 0, 0), Color(0.1, 0.09, 0.08),
			{"hair": Color(0.1, 0.08, 0.06), "moustache": &"walrus", "beard": &"full", "age": 0.45, "brows": 0.8}],
	["PianoPlayer", Vector3(2.95, 0.0, 1.25), Vector3(2.95, 1.2, 0.0), &"sit", Color(0.86, 0.84, 0.78), Color(0.22, 0.14, 0.1), Color(0, 0, 0, 0), Color(0, 0, 0, 0),
			{"hair": Color(0.2, 0.14, 0.09), "moustache": &"trim", "beard": &"none", "age": 0.35, "brows": 0.5}],
	["ManAtTheBar", Vector3(7.12, 0.0, 4.35), Vector3(8.5, 1.4, 4.0), &"stand", Color(0.55, 0.5, 0.42), Color(0.18, 0.14, 0.1), Color(0.3, 0.25, 0.18, 1.0), Color(0.2, 0.15, 0.1),
			{"hair": Color(0.18, 0.12, 0.08), "moustache": &"walrus", "beard": &"stubble", "age": 0.5, "brows": 0.7}],
	["SecondAtTheBar", Vector3(7.1, 0.0, 3.35), Vector3(8.5, 1.4, 3.6), &"stand", Color(0.74, 0.7, 0.6), Color(0.24, 0.16, 0.1), Color(0, 0, 0, 0), Color(0.12, 0.1, 0.08),
			{"hair": Color(0.12, 0.09, 0.07), "moustache": &"handlebar", "beard": &"none", "age": 0.4, "brows": 0.6}],
	["Barman", Vector3(8.85, 0.0, 4.1), Vector3(7.0, 1.4, 4.6), &"stand", Color(0.88, 0.86, 0.8), Color(0.14, 0.12, 0.1), Color(0, 0, 0, 0), Color(0, 0, 0, 0),
			{"hair": Color(0.1, 0.08, 0.06), "moustache": &"handlebar", "beard": &"none", "age": 0.45, "brows": 0.7}],
	["ManOnTheBalcony", Vector3(8.9, 2.3, 1.25), Vector3(5.0, 3.3, 3.5), &"stand", Color(0.7, 0.64, 0.52), Color(0.16, 0.13, 0.1), Color(0, 0, 0, 0), Color(0.14, 0.11, 0.09),
			{"hair": Color(0.12, 0.09, 0.07), "moustache": &"walrus", "beard": &"stubble", "age": 0.4, "brows": 0.8}],
	# 2026-10-13 (Sean: "the scenes are empty"; the painting has men along the bar and standing
	# about): a third at the bar in his shirt and a red vest (in a dark coat he made a wall of dark
	# backs with the others, the blind critic), and one on his feet watching the cards.
	["ThirdAtTheBar", Vector3(7.12, 0.0, 5.25), Vector3(8.5, 1.4, 5.1), &"stand", Color(0.86, 0.82, 0.72), Color(0.42, 0.13, 0.09), Color(0, 0, 0, 0), Color(0.3, 0.22, 0.14),
			{"hair": Color(0.14, 0.1, 0.07), "moustache": &"walrus", "beard": &"stubble", "age": 0.55, "brows": 0.7}],
	["CardWatcher", Vector3(5.9, 0.0, 2.35), Vector3(4.75, 1.0, 3.7), &"stand", Color(0.66, 0.6, 0.5), Color(0.18, 0.14, 0.11), Color(0, 0, 0, 0), Color(0.26, 0.19, 0.12),
			{"hair": Color(0.22, 0.15, 0.09), "moustache": &"handlebar", "beard": &"none", "age": 0.4, "brows": 0.6}],
	["ManOnTheStair", Vector3(7.0, 1.16, 0.55), Vector3(9.0, 2.4, 0.55), &"stand", Color(0.6, 0.22, 0.18), Color(0.2, 0.12, 0.1), Color(0, 0, 0, 0), Color(0.18, 0.13, 0.1),
			{"hair": Color(0.22, 0.12, 0.06), "moustache": &"trim", "beard": &"stubble", "age": 0.3, "brows": 0.6}],
]
## The card game's table in front of the door (saloon space), with its own lamp.
const CARD_TABLE := Vector3(4.75, 0.0, 3.7)


static func _extras(street: Node3D) -> void:
	var saloon := street.find_child("Saloon", true, false) as FalseFrontBuilding
	if saloon == null:
		return
	var f := saloon.floor_top
	var props := saloon.get_node_or_null(^"Props")
	if props and saloon.has_method(&"_place"):
		var at := CARD_TABLE + Vector3(0, f, 0)
		saloon.call(&"_place", props, &"card_table", at, 15.0)
		var lamp := saloon.call(&"_place", props, &"oil_lamp", at + Vector3(0.1, PropLibrary.size_of(&"card_table").y, -0.05), 0.0) as Node3D
		var light := lamp.get_node_or_null(^"Light") as OilLamp if lamp else null
		if light:
			light.energy = 0.6
			light.light_range = 3.5
		saloon.call(&"_place", props, &"whiskey_bottle", at + Vector3(-0.2, PropLibrary.size_of(&"card_table").y, 0.15), 0.0)
	for i in EXTRAS.size():
		var e: Array = EXTRAS[i]
		var man := HumanBody.new()
		man.name = e[0]
		man.person_id = StringName(String(e[0]).to_snake_case())
		man.rng_seed = 31 + i
		man.has_gun = false
		man.body_model = STUDIO_FOLK[i % STUDIO_FOLK.size()]  # a Studio man in his own clothes
		man.shirt_color = e[4]
		man.vest_color = e[5]
		man.coat_color = e[6]
		man.hat_color = e[7]
		man.bandana_color = Color(0, 0, 0, 0)
		man.look = e[8]
		street.add_child(man)
		man.global_position = saloon.to_global((e[1] as Vector3) + Vector3(0, f, 0))
		man.face(saloon.to_global((e[2] as Vector3) + Vector3(0, f, 0)))
		man.set_pose(e[3])


## Put the player's eye at the painting's viewpoint with its lens. Every gun goes out of his hands
## first: the gun in hand drives the camera (kick and aim zoom, `WeaponViewmodel._animate_camera`),
## and left selected it pulls the lens back to 75° and levels the view within a second.
static func frame_camera(player: Player, street: Node3D) -> void:
	hands_off_camera(player)
	player.camera.global_transform = camera_transform(street)
	player.camera.fov = FOV
	aim_key(street)


## The side key on his head where it has settled (he leans in over the table, so his head is
## nearer you than KEY_AT): KEY_FROM's offset from KEY_AT kept, aimed at the head.
static func aim_key(street: Node3D) -> void:
	var key := street.find_child("SideKey", true, false) as SpotLight3D
	var man := street.find_child("SeatedMan", true, false) as HumanBody
	if key == null or man == null or not man.parts.has(&"head"):
		return
	var head: Vector3 = (man.parts[&"head"] as Node3D).global_position
	key.global_position = head + rig(street).basis * (KEY_FROM - KEY_AT)
	key.look_at(head)
	# Every lamp in the room leaves his head to the key, as the table lamp does: the room's lamps
	# behind you lit his face flat from the front.
	for lamp in street.find_children("*", "OilLamp", true, false):
		(lamp as OilLamp).cull_out |= FACE_LAYER


## Take every gun out of the player's hands so a staged camera keeps its lens and aim.
static func hands_off_camera(player: Player) -> void:
	for w: WeaponViewmodel in player.weapons:
		w.selected = false
		w.drawn = false
		w.visible = false


## Your eye and the point you look at, in the world.
static func camera_transform(street: Node3D) -> Transform3D:
	var set := rig(street)
	var eye := set * EYE
	return Transform3D(Basis.looking_at(set * LOOK - eye, Vector3.UP), eye)


## The set's place: the table's centre on the floor, turned by ROOM_YAW. EYE, LOOK, SEAT and the
## props are in this space.
## In the street it's in the saloon's own space (TABLE_IN_SALOON, ROOM_YAW_IN_SALOON: where TABLE
## and ROOM_YAW put it when the saloon stood on the old street), so it goes where the saloon does
## (config/town.json); TABLE and ROOM_YAW stay for the character lab's empty world.
static func rig(street: Node3D) -> Transform3D:
	var saloon := street.find_child("Saloon", true, false) as Node3D if street else null
	if saloon == null:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(ROOM_YAW)), Vector3(TABLE.x, _floor_at(street, TABLE), TABLE.z))
	var t := saloon.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(ROOM_YAW_IN_SALOON)), TABLE_IN_SALOON)
	t.origin.y = _floor_at(street, t.origin)
	return t


## The painting's batwings stand open at the jambs, the moonlit street between them; shut, they
## filled the lower doorway with lamplit slats. Swung in this far for the shot (the leaves are
## FacadeArt's drawn ones; nobody's coming through).
const BATWINGS_OPEN := 70.0

static func _doorway(street: Node3D) -> void:
	var saloon := street.find_child("Saloon", true, false) as FalseFrontBuilding
	if saloon == null:
		return
	var o := saloon.door_rect
	for i in 2:
		var leaf := saloon.get_node_or_null(NodePath("Batwing%d" % i)) as Node3D
		if leaf == null:
			continue
		# Each on its own jamb, swinging into the room (+Z in the building's space).
		var hinge := Vector3(o.position.x if i == 0 else o.end.x, 0.0, leaf.position.z)
		var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(-BATWINGS_OPEN if i == 0 else BATWINGS_OPEN)), Vector3.ZERO)
		leaf.transform = Transform3D(Basis(), hinge) * turn * Transform3D(Basis(), -hinge) * leaf.transform


static func _floor_at(street: Node3D, at: Vector3) -> float:
	var space := World.space(street)
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 1.0, Layers.WORLD)
	var hit := space.intersect_ray(q)
	# The saloon's floor (up its steps), not the top of a table or chair over it.
	var saloon := street.find_child("Saloon", true, false) as FalseFrontBuilding
	var f := saloon.floor_top if saloon else 0.38
	return (hit.position as Vector3).y if not hit.is_empty() and (hit.position as Vector3).y < f + 0.4 else f


static func _clear_props(street: Node3D, t: Vector3) -> void:
	var saloon := street.find_child("Saloon", true, false)
	var props := saloon.get_node_or_null(^"Props") if saloon else null
	if props == null:
		return
	for p in props.get_children():
		var d := Vector2((p as Node3D).global_position.x - t.x, (p as Node3D).global_position.z - t.z).length()
		if d < 2.4:
			FreeLog.note(p, "shot_match.gd:417")
			p.free()


## Props on the texel grid (PixelArt.material: lit tile by tile), textured by position in their own space.
static func _mat(key: String, tex: Texture2D, tint := Color.WHITE, rough := 0.9, metal := 0.0) -> ShaderMaterial:
	var m := PixelArt.material(tex, tint, PixelArt.Mapping.TRIPLANAR, Vector3.ZERO, rough, metal, 0.5)
	m.resource_name = key
	return m


static func _mesh(parent: Node3D, n: String, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


## The table top's tint and polish (light pass round 5). Green held up against the lamps' orange:
## the painting's lit top is honey (G/R ~0.62), the lamp and the room's gold fill drew ours red (0.40
## at (0.81, 0.7, 0.55)). A glossier top (0.5/0.5) blew its pool out.
const TABLE_TINT := Color(0.62, 0.74, 0.46)
const TABLE_ROUGHNESS := 0.65
const TABLE_SPECULAR := 0.25


## A round card table: a thick top of dark boards on a turned pedestal and four splayed feet.
static func _table(root: Node3D) -> void:
	# Its painted top a little darker than painted (2026-10-17): untinted, its lit half came out at
	# L* ~54 to the painting's ~45; the old tint (0.46, 0.38, 0.33), for the drawn squares, ~39.
	# Light pass round 5: drawn smooth (draw_table.py's painted style; the blocks' squares read as
	# static), amber, and polished, a soft pool of the lamp's light on it as the painting has.
	var wood := _mat("table", PixelArt.wood("shot_table", Color(0.36, 0.22, 0.12), 61, 2, 4, 0.9), TABLE_TINT, TABLE_ROUGHNESS)
	wood.set_shader_parameter(&"specular", TABLE_SPECULAR)
	var body := StaticBody3D.new()
	body.name = "Table"
	root.add_child(body)
	var top := CylinderMesh.new()
	top.top_radius = TABLE_RADIUS
	top.bottom_radius = TABLE_RADIUS - 0.02
	top.height = 0.045
	top.radial_segments = 20
	# Turned so its planks run across your view, as the painting's do (its texture's grain runs
	# along the top's own x; the eye looks 37° off the set's x).
	_mesh(body, "Top", top, Vector3(0, TABLE_HEIGHT - 0.022, 0), wood).rotation.y = deg_to_rad(TOP_TURN)
	var skirt := CylinderMesh.new()
	skirt.top_radius = TABLE_RADIUS - 0.05
	skirt.bottom_radius = TABLE_RADIUS - 0.05
	skirt.height = 0.08
	skirt.radial_segments = 20
	_mesh(body, "Skirt", skirt, Vector3(0, TABLE_HEIGHT - 0.085, 0), wood)
	var post := CylinderMesh.new()
	post.top_radius = 0.07
	post.bottom_radius = 0.1
	post.height = TABLE_HEIGHT - 0.12
	post.radial_segments = 8
	_mesh(body, "Pedestal", post, Vector3(0, (TABLE_HEIGHT - 0.12) * 0.5, 0), wood)
	for k in 4:
		var foot := BoxMesh.new()
		foot.size = Vector3(0.07, 0.06, 0.42)
		var mi := _mesh(body, "Foot%d" % k, foot, Vector3.ZERO, wood)
		mi.transform = Transform3D(Basis(Vector3.UP, k * PI * 0.5 + PI * 0.25), Vector3(0, 0.03, 0)) \
				* Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.2))
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = TABLE_RADIUS
	cyl.height = 0.05
	shape.shape = cyl
	shape.position = Vector3(0, TABLE_HEIGHT - 0.025, 0)
	body.add_child(shape)


## A plain spindle-back chair, seat 0.45 m up, facing `yaw` degrees.
static func _chair(root: Node3D, at: Vector3, yaw: float) -> void:
	var wood := _mat("chair", PixelArt.wood("prop_wood", Color(0.38, 0.25, 0.15), 211, 1, 2, 0.9))
	var chair := Node3D.new()
	chair.name = "Chair"
	root.add_child(chair)
	chair.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var seat := BoxMesh.new()
	seat.size = Vector3(0.44, 0.04, 0.42)
	_mesh(chair, "Seat", seat, Vector3(0, 0.45, 0), wood)
	for x in [-0.19, 0.19]:
		for z in [-0.18, 0.18]:
			var leg := BoxMesh.new()
			leg.size = Vector3(0.04, 0.45, 0.04)
			_mesh(chair, "Leg", leg, Vector3(x, 0.225, z), wood)
		var upright := BoxMesh.new()
		upright.size = Vector3(0.04, 0.5, 0.04)
		_mesh(chair, "Back", upright, Vector3(x, 0.72, 0.19), wood)
	var rail := BoxMesh.new()
	rail.size = Vector3(0.42, 0.07, 0.03)
	_mesh(chair, "Rail", rail, Vector3(0, 0.93, 0.19), wood)


## Your tin mug (PropModels.cup).
static func _cup(root: Node3D, at: Vector3) -> Node3D:
	var cup := Node3D.new()
	cup.name = "Cup"
	PropModels.cup(cup)
	root.add_child(cup)
	cup.position = at
	return cup


## A labelled whiskey bottle in dark glass (PropModels.bottle).
static func _bottle(root: Node3D, at: Vector3) -> void:
	var bottle := Node3D.new()
	bottle.name = "Bottle"
	PropModels.bottle(bottle, 0)
	root.add_child(bottle)
	bottle.position = at


static func _ashtray(root: Node3D, at: Vector3) -> void:
	var t := CylinderMesh.new()
	t.top_radius = 0.06
	t.bottom_radius = 0.055
	t.height = 0.025
	t.radial_segments = 10
	# Brass, as the painting's gear token (in iron it was a dull dark blob: light pass round 5).
	_mesh(root, "Ashtray", t, at + Vector3(0, 0.012, 0), PropModels.brass())


## Once he's settled into the pose, stand the cup up (a man holds his whiskey level).
static func _upright(cup: Node3D) -> void:
	if not is_instance_valid(cup):
		return
	await cup.get_tree().create_timer(0.6).timeout
	if is_instance_valid(cup):
		cup.global_basis = Basis.IDENTITY


## His tin cup, in his right hand (that arm lies across the table in front of him). CUP_IN_HAND is
## the cup's middle; the model stands on its bottom, half its height below.
static func _cup_in_hand(man: HumanBody) -> void:
	var hand := man.parts.get(&"hand_r") as Node3D
	if hand == null:
		return
	var held := Node3D.new()
	held.name = "HeldCup"
	hand.add_child(held)
	held.position = CUP_IN_HAND
	var model := Node3D.new()
	PropModels.cup(model)
	model.position = Vector3(0, -0.05, 0)
	held.add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.layers = Layers.VIS_BODY
	_upright.call_deferred(held)
	man.curl_hand("r", 0.7)
