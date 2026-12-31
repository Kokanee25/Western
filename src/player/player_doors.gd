class_name PlayerDoors
extends Node
## Your hand on a door (#1883, Doors). E with a door's leaf under the crosshair, within reach, opens it
## or shuts it (it swings with weight: Doors' spring). Locked against you: "Locked." and a bang on it
## (PlayerKnock: whoever's in may answer); its key held (Harlan's own cabin), it's unlocked and opened.
## Barred: only from inside. A walk into a leaf that's ajar (or unlatched) pushes it on.
## Leaves E alone with a man by the collar or down by you (PlayerCarry), or anything else's E
## (a seat, a bed, a glass: the `claims_use` group's own).

var player: Player
## The leaf under the crosshair (looked for a few times a second, and on E).
var aimed: DoorLeaf
## The last E's outcome: &"open", &"shut", &"locked", &"barred", &"unlocked", &"tried" (the deputy's round)
## (the tests read it).
var last := &""
var _look_t := 0.0
const LOOK_EVERY := 0.2
var _push_t := 0.0
## A walk into a shut door opens it as a hand would (the dev bridge's `walk`, the playtest and the
## critic's walks through doorways, #1849): off in play, where E does.
var walk_opens := false


func _ready() -> void:
	add_to_group(&"claims_use")


func doors() -> Doors:
	return Doors.find(get_tree()) if is_inside_tree() else null


## E is the door's: a leaf under the crosshair, and nothing nearer at hand wants E.
func takes_e() -> bool:
	return _aim() != null and not _other_e()


func claims_use(p: Player) -> bool:
	return p == player and takes_e()


func _other_e() -> bool:
	if player.carry != null and (player.carry.carrying() or player.carry.man_here() != null):
		return true
	for n: Node in get_tree().get_nodes_in_group(&"claims_use"):
		if n == self or n == player.knock or not n.has_method(&"claims_use") or n.get_method_argument_count(&"claims_use") != 1:
			continue
		if bool(n.call(&"claims_use", player)):
			return true
	return false


## The leaf under the crosshair within reach (Doors' `reach_m`), or null.
func _aim() -> DoorLeaf:
	var ds := doors()
	if ds == null or player == null or not player.is_inside_tree() or player.camera == null:
		return null
	if player.seat != null and player.seat.seated():
		return null
	var cam := player.camera
	var from := cam.global_position
	var reach := float(ds.cfg.get("reach_m", 2.3))
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * reach, Layers.WORLD)
	q.exclude = [player.get_rid()]
	var hit := World.space(player).intersect_ray(q)
	if hit.is_empty():
		return null
	var d := ds.leaf_of(hit.collider as Node)
	return d if d != null and not d.broken() else null


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var ds := doors()
	if ds == null:
		return
	_pushes(ds, delta)
	var pressed := player.input_enabled and Input.is_action_just_pressed(&"interact")
	_look_t -= delta
	if _look_t > 0.0 and not pressed:
		return
	_look_t = LOOK_EVERY
	aimed = _aim()
	# Up while you look at it (#1985: the store's glass door "has no prompt": told once, 1.2 s, and
	# never again while you stood at it); the hint's own line says it once a showing (#1975).
	if aimed != null and player.wounds and not _other_e():
		var todo := "" if not aimed.is_shut() or _job() == null else _job().hint_at(aimed.place)
		player.wounds.hint(todo if todo != "" else "E: %s the door" % ("open" if ds.ajar(aimed) else "shut"), 1.2)
	elif aimed != null and player.wounds and player.input_enabled and shoulders(aimed):
		player.wounds.hint(SHOULDER, 0.6)
	if pressed and aimed != null and not _other_e():
		use(aimed)


## With a man over your shoulder E lets him down, so a shut door that would open to your hand opens as you walk
## into it (#1879: Doc called him in with Earl, the door swung to, and nothing said how to open it but "E: put him
## down"). Not one that's locked to you, or that E would bang on (PlayerKnock).
const SHOULDER := "Walk into the door: it opens"
const SHOULDER_M := 0.95


func shoulders(d: DoorLeaf) -> bool:
	var ds := doors()
	return ds != null and d != null and player.carry != null and player.carry.carrying() and not d.broken() and ds.ajar(d) \
			and not d.refuses(d.side_of(player.global_position), ds.may_unlock(d, player)) \
			and (player.knock == null or player.knock.door_here().is_empty())


## Walking on, by the keys: held against a door you've stopped, and your speed says nothing.
func _walking_on() -> bool:
	return player.input_enabled and Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back").length() > 0.3


## E on `d`: open it or shut it, or say why not (and bang on it).
func use(d: DoorLeaf) -> StringName:
	var ds := doors()
	if ds == null or d == null:
		return &""
	if not ds.ajar(d):
		ds.shut(d, player)
		last = &"shut"
		return last
	if not d.is_shut():
		ds.open(d, player)  # (#2016: ajar, across the doorway: the rest of the way)
		last = &"open"
		return last
	var side := d.side_of(player.global_position)
	var key := ds.may_unlock(d, player)
	if d.refuses(side, key):
		if _job() != null and _job().try_door(d.place, player):
			last = &"tried"  # (the deputy's round, #2259: tried, not banged on)
			return last
		last = &"barred" if d.lock == &"barred" else &"locked"
		_say("Barred." if last == &"barred" else "Locked.")
		_bang(d)
		return last
	var was := d.lock
	ds.open(d, player)
	last = &"unlocked" if was == &"locked" else &"open"
	if last == &"unlocked":
		_say("You unlock it.")
	return last


## The deputy's job in the valley's town (#2259), null elsewhere.
func _job() -> TownDeputy:
	var folk := get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk
	return folk.badge.job if folk != null and folk.badge != null else null


func _say(text: String) -> void:
	if player.wounds:
		player.wounds.say(text, 2.0)


## A bang on a locked door of the town's book (PlayerKnock: whoever's in hears it).
func _bang(d: DoorLeaf) -> void:
	if player.knock == null or d.place == &"":
		return
	var at := player.knock.door_here(true)
	if at.is_empty() or StringName(at.get("place", &"")) != d.place:
		var folk := get_tree().get_first_node_in_group(&"valley_folk")
		at = {"place": d.place, "at": d.middle()}
		if folk:
			at["by"] = folk
	player.knock.bang(at)


## A walk into a leaf: it swings on (Doors.pushed), at most a few times a second.
func _pushes(ds: Doors, delta: float) -> void:
	_push_t -= delta
	if _push_t > 0.0:
		return
	var v := player.velocity
	v.y = 0.0
	var laden := player.carry != null and player.carry.carrying() and _walking_on()
	if laden and aimed != null and shoulders(aimed):
		# (By how near you are, not by touching it: with him on your shoulder it's his boots that may reach it first.)
		var off := aimed.middle() - player.global_position
		if Vector2(off.x, off.z).length() < SHOULDER_M:
			ds.open(aimed, player)
			last = &"open"
			_push_t = 0.15
			return
	if v.length() < 0.3:
		return
	for i in player.get_slide_collision_count():
		var c := player.get_slide_collision(i)
		var d := ds.leaf_of(c.get_collider() as Node)
		if d != null:
			if walk_opens and d.is_shut():
				use(d)
			else:
				ds.pushed(d, player, v)
			_push_t = 0.15
			return


func report() -> Dictionary:
	return {"aimed": String(aimed.id) if aimed else "", "last": String(last)}
