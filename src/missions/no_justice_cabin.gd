class_name NoJusticeCabin
extends Act
## No Justice, step 4 (#843's plan, #966; data config/moments/no_justice_cabin.json, its _doc has the
## whole scene; lines from docs/scripts/no_justice.json's cabin). From the hideout's end (step 3,
## NoJusticeHideout, handed over as `opts.hideout`): Kett barred in the line shack. You force the
## door (kicks that add up against the bar, a ball through it, or a way in through the wall's
## members); he gives himself up in the corner; Joe comes in behind you, draws his knife and asks
## "Are you going to stop me?". Your head answers (HeadGesture): a nod, the arrest; a shake, the
## revenge, on the wound system (HumanBody.take_knife), the camera never moving in; a small or slow
## nod, "Is that yes?". Doing answers too: stepping between them or drawing on either of them
## stops him, walking out lets him. Shooting the man who's given up is the murder. Endings in
## StoryState `nojustice.ending`: arrest / revenge / murder / outside (killed in the fight).
##
## Kett is the hideout's: a HumanBody with no gun, run by this act till he's to be taken in, when
## he gets an OutlawBrain that's given up (so G arrests him and he walks bound behind you). Joe is
## the hideout's CompanionBrain, held while the scene walks him (SceneHold, #1050: `hold`, breaking on
## nothing: everything you do in here is an answer, so the cabin lets him go itself).

const ARREST := "arrest"
const REVENGE := "revenge"
const MURDER := "murder"
const OUTSIDE := "outside"

var hideout: NoJusticeHideout
var joe: HumanBody
var joe_brain: CompanionBrain
## Joe held by the scene from Kett's surrender to the answer's end (SceneHold; no breaks of its own).
var hold: SceneHold
var kett: HumanBody
var kett_brain: OutlawBrain
var shack: FalseFrontBuilding
var knife: Node3D
var ending := ""
var answer := ""
var forced_by := ""  # "kick", "shot", "wall", "down" (he lay outside: no door)
var kicked_j := 0.0
var kicked := 0.0  # sound standing kicks' worth (kick_share)
var kicks := 0
var door_tells := 0  # the door's where told you (#1865): at the start, then while you're lost
var _door_told_t := -INF
var shot_him := false  # your ball in him after he gave up
## A shot at him (a ball past his head, his hat off) since he gave up: a warning, never thanked
## ("Bless you" is for Joe's yield, not your gun: #1531).
var warned := false
var _warned_t := -INF
var _shot_t := -1.0
var joe_saw := false
var stabs := 0
var state_t := 0.0
var gesture := HeadGesture.new()
var loose := HeadGesture.new()
var _made: Array[Node] = []
var _spoken := {}
var _next_t := 0.0
var _loose_t := -1.0
var _between_t := 0.0
var _drawn_on := ""
var _drawn_t := 0.0
var _stab_t := 0.0
var _done_t := -1.0
var _ride_s := 0.0
var _jail: Node3D
var _surrendered := false
var _was_clear := false
var _clear_at := Vector2.INF
## Joe down at the hideout (#1116, Sean's): your first aid gets him up, a held E by his wound
## (`aid_s` of it, as the sheriff's on the road); he limps in himself, and the knife and the ask
## wait till he's there. No carry, no arm round him.
var aided := false
var aid_s := 0.0
## Dressed and still down (#1876): `t` he gets himself up at (Physiology.brace), else -1.
var joe_up_at := -1.0
var _aid_told_t := -INF
var _joe_way_t := 0.0
var _quiet_t := 0.0  # (#1953) nothing on the screen this long, Kett bound and Joe coming


## Joe's dropped the cowboy's hat (cabin.knife); where you stood at Kett's bargain, and whether he's
## had his second try.
var hat_dropped := false
var _p_at_bargain := Vector3.INF
var _bargain_looked := false
## The ending's close (#1848: shooting Kett got "It's over." for six seconds and nothing else): Joe's
## lines at the shack (`endings`' `before`), the ride home's card, and in town what's next.
var _closing: Array = []
var closed := false

func begin() -> void:
	again_pace = _pace()
	if opts.get("set_up", false):
		_set_up()
	hideout = opts.get("hideout") as NoJusticeHideout if opts.get("hideout") is NoJusticeHideout else hideout
	if hideout == null or not is_instance_valid(hideout) or hideout.kett == null:
		_finish(&"no_hideout")
		return
	joe = hideout.joe
	joe_brain = hideout.joe_brain
	if joe != null and is_instance_valid(joe) and joe_brain != null:
		JoeLost.watch(self, joe, joe_brain)
	kett = hideout.kett
	Speech.source(&"crew_dead", speech_crew_dead)
	shack = hideout.shack
	Events.deed.connect(_on_deed)
	add_to_group(&"takes_kicks")
	TryDoorKick.watch(self)  # `try doorkick on` (#2091): ChatGPT's door kick on this door; idle with it off
	add_to_group(&"claims_use")  # (E held by Joe down is your hands on his wound, not a kick)
	var p := player()
	if p == null or joe == null or not is_instance_valid(joe):
		_finish(&"no_player")
		return
	if p.shove:
		p.shove.landed.connect(_on_kick)
	var ks := String(StoryState.get_fact("nojustice.kett")) if StoryState.has_fact("nojustice.kett") else hideout.kett_state
	_note("from the hideout: Kett %s" % ks)
	if not kett.physiology.alive or ks in [NoJusticeHideout.DEAD_OUTSIDE, NoJusticeHideout.DEAD_INSIDE]:
		_end(OUTSIDE, killer() == p)
		return
	if ks == NoJusticeHideout.DOWN_OUTSIDE or not hideout.in_shack(kett.global_position):
		forced_by = "down"
		prompt(String(_prompts().get("down", "")), 6.0)
		_go(&"down")
		return
	_go(&"barred")
	_tell_door(p, "door", 8.0)


func _go(s: StringName) -> void:
	state = s
	state_t = 0.0
	_joe_way_t = 0.0
	_note("-> %s" % s)


## `-- --mission=no_justice_cabin` / the bridge's set_up: steps 1-3 done, the hideout set up and over
## (its crew dead about their fire), Kett barred in the shack (`kett=down_outside`: alive in the dirt
## by it), you and Joe 9 m off its door.
func _set_up() -> void:
	var h := Moment.start_named(&"no_justice_hideout", street, null,
			{"set_up": true, "arrive": true, "no_next": true, "pace": _pace(), "hour": float(opts.get("hour", 12.6))}) as NoJusticeHideout
	if h == null or h.shack == null:
		return
	hideout = h
	_made.append(h)
	h.alarm_t = 0.0  # (no alarm called: it's over)
	h.quiet_deaths = true  # (dead before you came: not said; no other of them is left to die)
	for g: Dictionary in h.crew:
		var man := g.man as HumanBody
		if is_instance_valid(man) and man.physiology.alive:
			man.physiology._die(&"heart")  # (their `died` comes on a later tick: kept quiet, they're all dead)
	var down := String(opts.get("kett", "")) == NoJusticeHideout.DOWN_OUTSIDE or "--down" in OS.get_cmdline_user_args()
	if down:
		h.kett.global_position = h._shack_door(5.0) + Vector3(1.5, 0.05, 0.0)
		h.kett.take_push(h.kett.global_position + Vector3.UP * 1.0, Vector3.BACK, 120.0, 0.0, null)
		h.kett_state = NoJusticeHideout.DOWN_OUTSIDE
		fact("nojustice.kett", NoJusticeHideout.DOWN_OUTSIDE)
	else:
		var sd: Dictionary = h.data.get("shack", {})
		var inn: Array = sd.get("in", [0.0, 1.6])
		h.kett.global_position = h.shack.global_transform * Vector3(h.shack.width * 0.5 + float(inn[0]), h.shack.floor_top + 0.05, float(inn[1]) + 0.6)
		if not h.kett_corner().is_empty():
			h.kett.global_position = h.shack_point(h.kett_corner(), 0.05)  # (in the storeroom, #1250)
		h._holed_up()
	fact("nojustice.started", "opened")
	fact("nojustice.crew", {"dead": h.crew.size(), "down": 0, "quit": 0, "fled": 0})
	fact("nojustice.seen", false)
	fact("nojustice.joe", "up")
	fact("nojustice.hideout", "fought")
	h._finish(StringName(h.kett_state))
	var p := player()
	if p:
		var at := h._shack_door(9.0)
		at.y = NoJusticeHideout._ground(at.x, at.z) + 0.1
		p.global_position = at
		p.velocity = Vector3.ZERO
		var to := h._shack_door(0.0) - at
		p.rotation.y = atan2(-to.x, -to.z)
		var jat := h._shack_door(10.0) + h.shack.global_basis.x * 1.6
		jat.y = NoJusticeHideout._ground(jat.x, jat.z) + 0.05
		h.joe.global_position = jat
		h.joe.rotation.y = HumanBody.yaw_toward(jat, h._shack_door(0.0))


# --- Where --------------------------------------------------------------------------------------

## A point of the shack's floor [x, z] (its own space).
func _local(xz: Array, up := 0.0) -> Vector3:
	return shack.global_transform * Vector3(float(xz[0]), shack.floor_top + up, float(xz[1]))


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _prompts() -> Dictionary:
	return data.get("prompts", {})


func _door_member(which: String) -> StructureMember:
	if shack == null or not is_instance_valid(shack):
		return null
	var m := shack.get_member(StringName("%s/front/%s" % [shack.structure_id, which]))
	return m if m != null and not m.broken else null


## The shack's barred door as a leaf (#1882: a batten door, BattenDoor, kicked in by DoorKick): hung
## by the mission, not the town's Doors (its bar is the mission's), made on first asking.
var _leaf: DoorLeaf
var _gives_told := false


func door_leaf() -> DoorLeaf:
	if _leaf != null and _leaf.members.size() > 0 and is_instance_valid(_leaf.members[0]) and _leaf.building == shack:
		return _leaf
	_leaf = null
	var first := _door_member("door_shut")
	if first == null:
		return null
	_leaf = DoorKick.hung(shack, first, _door_member("door_bar"))
	return _leaf


## The way in's open: the door kicked in (it burst), its leaf gone (shot to pieces), or you're inside.
func door_open() -> bool:
	if _door_member("door_shut") == null:
		return true
	return _leaf != null and _leaf.kick != null and _leaf.kick.burst


func barred() -> bool:
	return _door_member("door_bar") != null


# --- The tick -----------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	t += delta
	state_t += delta
	card_step(delta)
	if done:
		return
	var p := player()
	if p == null or joe == null or not is_instance_valid(joe) or kett == null or not is_instance_valid(kett):
		return
	joe.wake()
	kett.wake()
	if _kett_died() or _kett_died_taken():
		return
	if answer == "" and state in [&"barred", &"down", &"in", &"knife"] or state == &"horses":
		_aid_step(p, delta)
	if state in TEND_STATES:
		_kett_tend_step(p, delta)
		_kett_dying_step(p)
	_kett_out_cold_step(p)
	_store_step(p)
	_bound_step()
	_warning_step()
	if state in [&"horses", &"after", &"closing"]:
		joe_clear_doorway(p, delta)
		if _joe_clearing <= 0.0:
			joe_out_step(p, delta)
	match state:
		&"barred":
			_barred_step(p)
			_door_clear_step(p, delta)
		&"down":
			if _flat(p.global_position, kett.global_position) < float(data.get("down_near_m", 4.0)):
				_surrender()
		&"in", &"knife", &"ask":
			_scene_step(p, delta)
		&"stop":
			_stop_step(p, delta)
		&"shot":
			_shot_step(p)
		&"revenge":
			_revenge_step(p, delta)
		&"horses":
			_horses_step(p, delta)
		&"ride":
			if not card_up():
				p.input_enabled = true
				_at_jail()
		&"jail":
			_jail_step(p)
		&"after":
			# A body on your shoulder (#2057, the #2051 playtest: "It's over" and then the ride's card with Kett dead in your
			# arms, "E: put him down" still up in town): nothing goes on till he's down.
			if _carry_hold(p, delta):
				return
			if _over_text != "":
				prompt(_over_text, 6.0)
				_over_text = ""
			# The script's jail.kett as the cell shuts (Joe has no word here in it), once the lock-up's card is down
			# (#2007: said under the card, it was gone before you could read it).
			if ending == ARREST and StoryState.has_fact("nojustice.jail") and not _spoken.has("jail_kett"):
				if card_up():
					return
				_say_once(kett, "jail_kett")
				state_t = 0.0  # (the end's wait from his word: read before Joe's)
			# The revenge's end once he's gone (he bleeds out from it: #966's playtest had "it's over"
			# up while he lived).
			if ending == REVENGE and kett.physiology.alive and state_t < float(data.get("dies_within_s", 120.0)):
				return
			if ending == REVENGE and not _spoken.has("over"):
				_spoken["over"] = t
				# His death named (#2057: he bled out after the ending, and only "It's over. The bodies are left..." came).
				var over := String(_prompts().get(REVENGE, ""))
				if _death_line == "" and not kett.physiology.alive:
					_death_line = kett_dead_words()
					over = _death_line + " " + over
				prompt(over, 6.0)
				state_t = 0.0
			if state_t > float(data.get("after_s", 8.0)) * _pace():
				_kett_saw_joe()  # (again at the end: cut down, he can die after the ending's called)
				_close()
		&"closing":
			_closing_step(p, delta)
		&"home":
			if not card_up():
				p.input_enabled = true
				_at_home()
		&"in_town":
			_in_town_step(p, delta)


## At the barred door: his bluff as you come up, the kicks adding up (`_on_kick`), in when it's open.
func _barred_step(p: Player) -> void:
	door_leaf()  # (hung as a door the boot finds: PlayerShove.door_leaf_of)
	_door_was_open = _door_was_open or door_open()
	# The way in open, however it came open (#2083, the #2065 playtest: kicked in, and "Go in" never said): said once.
	if door_open() and not _go_in_told:
		_go_in_told = true
		_open_told_t = t
		prompt(String(_prompts().get("door_open", "The door's open. Go in.")), 4.0)
	var off := _flat(p.global_position, hideout._shack_door(0.0))
	# (#1874, 6.9) Joe first, as it's gone quiet: what's to do.
	if not _spoken.has("joe_barred") and kicks == 0 and _flat(p.global_position, joe.global_position) < float(data.get("joe_says_m", 30.0)):
		_say_once(joe, "joe_barred")
	if not _spoken.has("barred") and off < float(data.get("barred_m", 7.0)):
		_say_once(kett, "barred")
	# Still not at it (#1865: the playtest walked all four sides for 2.5 min): where it is, again, and Joe says.
	if kicks == 0 and off > float(data.get("door_lost_m", 4.0)) and door_tells < int(data.get("door_again_most", 3)) \
			and t - _door_told_t > float(data.get("door_again_s", 20.0)) * _pace():
		_tell_door(p, "door_again", 6.0)
	# By the front wall but not looking at the door (#2113, the #2094 playtest: the hint vanished by the north wall, six
	# game-minutes to find the door): the door's where again, every `door_near_again_s`, while it's shut and no kick has
	# landed on it. Not capped like the lost-off one: you're right there, only not seeing it.
	if kicks == 0 and not door_open() and off <= float(data.get("door_lost_m", 4.0)) and off > float(data.get("door_here_m", 1.5)) \
			and not aimed_at_door(p) and t - _door_told_t > float(data.get("door_near_again_s", 15.0)) * _pace() \
			and live_text("door") == "":
		_tell_door(p, "door_again", 6.0)
	# The door under your crosshair, near enough to reach: what to do with it (#1953: the playtest found it
	# by scanning the front wall a step at a time).
	if not door_open() and p.wounds != null and aimed_at_door(p):
		# Only within a kick's reach it's F; further off, closer first (#1953's playtest: six kicks
		# missed from 1.4-1.6 m with "F" up).
		var reach := (p.shove.tuning.kick_reach if p.shove and p.shove.tuning else 1.0) + float(data.get("door_kick_slack_m", 0.1))
		var near := _flat(p.global_position, hideout._shack_door(0.0)) <= reach
		var key := "door_hint_closer"
		if near:
			# Only what the boot would meet (#2011: F up while the kicks broke the jamb, the door unmarked).
			key = "door_hint" if kick_lands_on_door(p) else "door_hint_square"
		p.wounds.hint(String(_prompts().get(key, "F: kick the door")), 1.0)
	# E at it before a kick's landed (#1630: the playtest never found that it wants a kick): told once.
	if kicks == 0 and not Cues.told("kick") and p.input_enabled and Input.is_action_just_pressed(&"interact") \
			and _flat(p.global_position, hideout._shack_door(0.0)) < float(Cues.data("kick").get("door_m", 1.8)):
		Cues.tell(p, "kick", "text", clock())
	var in_by_door := door_open() and _flat(p.global_position, hideout._shack_door(-0.3)) < float(data.get("in_m", 1.0))
	if hideout.in_shack(p.global_position) or in_by_door:
		if forced_by == "":
			forced_by = "wall" if not door_open() else "shot"
		_note("in (%s)" % forced_by)
		_surrender()


## Where the shack's door is from you, in words: in front of the shack, which way you'd turn and how
## far; off the front, that it's round the front and which way that is (#1865).
func door_where(p: Player) -> String:
	var way := way_words(p, hideout._shack_door(0.0), _door_dir)
	_door_dir = String(way.dir)
	var w: Dictionary = _prompts().get("door_where", {})
	var key := "front" if on_the_front(p.global_position) else "round"
	return String(w.get(key, "{dir}")).format(way)


var _door_dir := ""


## The door's line kept true while it's up (#2083, the #2065 playtest: "59 m off" at 19 m, "4 m off" in its jamb):
## its words as you are now, each `live_s`; down once you're at the door (its F hint's there) or it's open.
func _door_line_step(p: Player, delta: float) -> void:
	_door_live_t += delta
	if _door_live_t < float(data.get("live_s", 0.25)) or live_text("door") == "":
		return
	_door_live_t = 0.0
	if door_open() or _flat(p.global_position, hideout._shack_door(0.0)) < float(data.get("door_here_m", 1.5)):
		live_line("door", "")
		return
	live_line("door", _door_text)


var _door_live_t := 0.0
## The door line's words (`door`'s or `door_again`'s, {where} filled each time).
var _door_text: String:
	get:
		return String(_prompts().get(_door_key, "")).format({"where": door_where(player())})
var _door_key := "door"


## Which way `at` is from where you face: ahead of you, behind you, to your right or left.
static func dir_words(p: Player, at: Vector3) -> String:
	var to := at - p.global_position
	to.y = 0.0
	var basis := p.camera.global_basis if p.camera else p.global_basis
	var fwd := -basis.z
	fwd.y = 0.0
	var right := basis.x
	right.y = 0.0
	var ang := rad_to_deg(atan2(to.dot(right.normalized()), to.dot(fwd.normalized())))
	return dir_of_angle(ang)


static func dir_of_angle(ang: float, slack := 0.0, prev := "") -> String:
	var a := absf(ang)
	# (#2083: kept as it was said till it's `slack` degrees past the edge, so a look round doesn't flip it each frame.)
	match prev:
		"ahead of you":
			if a < 35.0 + slack:
				return prev
		"behind you":
			if a > 145.0 - slack:
				return prev
		"to your right":
			if ang > 0.0 and a >= 35.0 - slack and a <= 145.0 + slack:
				return prev
		"to your left":
			if ang < 0.0 and a >= 35.0 - slack and a <= 145.0 + slack:
				return prev
	return "ahead of you" if a < 35.0 else "behind you" if a > 145.0 else "to your right" if ang > 0.0 else "to your left"


## The way to `at` as a live line says it (#2083, the #2065 playtest: the picket line's 11, 7, 18, 5 m and its side
## flipping while you stood): {"m": metres, "dir": words}; the side kept as it was said (`prev`) till it's `steady_deg`
## past its edge, the metres whole under 10 and to the nearest 5 past it.
static func way_words(p: Player, at: Vector3, prev_dir := "", steady_deg := 12.0) -> Dictionary:
	var to := at - p.global_position
	to.y = 0.0
	var basis := p.camera.global_basis if p.camera else p.global_basis
	var fwd := -basis.z
	fwd.y = 0.0
	var right := basis.x
	right.y = 0.0
	var ang := rad_to_deg(atan2(to.dot(right.normalized()), to.dot(fwd.normalized())))
	return {"m": steady_m(to.length()), "dir": dir_of_angle(ang, steady_deg, prev_dir)}


## Metres as a hint says them: whole under 10 (at least 1), to the nearest 5 past it.
static func steady_m(m: float) -> int:
	return maxi(roundi(m), 1) if m < 10.0 else roundi(m / 5.0) * 5


## Your crosshair on the shack's door (its leaf, from the front), within `door_hint_m`.
func aimed_at_door(p: Player) -> bool:
	if shack == null or not is_instance_valid(shack) or p.camera == null or not on_the_front(p.global_position):
		return false
	var inv := shack.global_transform.affine_inverse()
	var o := inv * p.camera.global_position
	var d := inv.basis * -p.camera.global_basis.z
	if d.z <= 0.01:
		return false  # (looking away from the front wall)
	var k := -o.z / d.z
	if k > float(data.get("door_hint_m", 4.0)):
		return false
	var hit := o + d * k
	var r := shack.door_rect
	return absf(hit.x - r.get_center().x) <= r.size.x * 0.5 + 0.15 and hit.y >= r.position.y - 0.3 and hit.y <= r.end.y + 0.2


## A kick now would land on the door's own leaf (PlayerShove.kick_would_hit), not its jamb, trim or wall.
func kick_lands_on_door(p: Player) -> bool:
	if p.shove == null:
		return true
	var hit := p.shove.kick_would_hit()
	var m := hit.get("collider") as StructureMember if hit.get("collider") is StructureMember else null
	var leaf := door_leaf()
	return m != null and leaf != null and p.shove.door_leaf_of(m) == leaf


## Out in front of the shack's door wall (its own -z side), where the door can be seen.
func on_the_front(at: Vector3) -> bool:
	return (shack.global_transform.affine_inverse() * at).z < -0.3


## The door's where on the screen (`which`: the first prompt or the again), and Joe saying it.
func _tell_door(p: Player, which: String, seconds: float) -> void:
	door_tells += 1
	_door_told_t = t
	_door_key = which
	prompt_live("door", String(_prompts().get(which, "")).format({"where": door_where(p)}), seconds)
	_note("the door's where told (%d): %s" % [door_tells, door_where(p)])
	if joe_down() or joe_brain == null or joe_brain.turned:
		return
	if not on_the_front(p.global_position):
		_say_again(joe, "joe_door_round")
	elif door_tells > 1:
		_say_again(joe, "joe_door")


## A kick lands: on the door, the door takes it (#1882, DoorKick: the bar giving kick by kick, the
## planks buckling and splitting, then bursting in; config/doors.json `kick`: a barred door ~4-6 sound
## kicks, fewer on the run, a kick from the side or the hinge side less); his second bluff at the
## first. A kick on its jamb or trim drives the door too (the bridge's playtest kicked the jamb); a
## kick on the shack's wall instead says where the door is. `kicked` still counts sound kicks' worth.
func _on_kick(info: Dictionary) -> void:
	if done:
		return
	# Hands (or a boot) on Joe while he has the knife: you're stopping him.
	if String(info.get("what", "")) == "man" and StringName(info.get("who", &"")) == joe.person_id and answer == "" \
			and state in [&"in", &"knife", &"ask"]:
		_answered("shoved_joe")
		return
	if String(info.get("move", "")) == "kick" and info.has("at") and _by_store_door(info.at, 0.8):
		_open_store("kicked")
		return
	if state != &"barred" or String(info.get("move", "")) != "kick":
		return
	if not info.has("at") or not String(info.get("what", "")) in ["wall", "thing", "prop"]:
		return
	var at: Vector3 = info.at
	if not _in_doorway(at):
		_wrong_wall(at)
		return
	# (The kick that bursts it finds it open already: PlayerShove's door takes it before this is told.)
	var was_open := _door_was_open
	_door_was_open = _door_was_open or door_open()
	if was_open:
		# Already in (#2011: five kicks after it gave each said "The door gives." again, under PlayerShove's "It
		# doesn't give. Your foot does: bruised." off the jamb: the player couldn't tell it was open): said, once a while.
		if t - _open_told_t > float(data.get("open_told_s", 6.0)):
			_open_told_t = t
			prompt(String(_prompts().get("door_open", "The door's open. Go in.")), 3.0)
		return
	var e := 0.5 * float(info.get("mass", 0.0)) * pow(float(info.get("speed", 0.0)), 2.0)
	var share := kick_share(float(info.get("speed", 0.0)))
	var leaf := door_leaf()
	var r: Dictionary = info.get("door", {})
	# On the leaf itself, or beside it (#2057, the #2051 playtest: "The bar holds. Again." for a kick on the batten by it).
	var on_leaf := not r.is_empty()
	if r.is_empty() and leaf != null and leaf.kick != null and not leaf.kick.burst:
		# On the jamb, the trim, a piece by it: the boot drives the door all the same.
		var p0 := player()
		var into := (shack.global_basis * leaf.kick.normal()).normalized()
		r = leaf.kick.take(at, into, e, at.y, p0)
	kicked_j += e
	kicked += share
	kicks += 1
	var hold := float(r.get("hold", 0.0))
	_note("kick %d on the door: %.2f of a sound kick, %.0f J, the hold %.2f gone (%s)" % [kicks, share, e, hold, r.get("stage", "")])
	if kicks == 1:
		_say_again(kett, "barred")
	elif kicks == 3 and not door_open():
		_say_again(kett, "kicked")  # (#1882's playtest: he went quiet after the first kick)
	if not door_open():
		var going := hold > 0.7 and not _gives_told
		if going:
			_gives_told = true
			_say_again(kett, "going")
		if not on_leaf:
			prompt(String(_prompts().get("holds_off", "That's beside the door. Look square on it, then F.")), 2.5)
		elif kicks == 2 or going:
			prompt(String(_prompts().get("holds", "")), 2.5)
		return
	var p := player()
	forced_by = "kick"
	prompt(String(_prompts().get("gives", "")), 3.0)  # (over the kick's own "it holds"; it says "Go in": #2083)
	_go_in_told = true
	_door_was_open = true
	Events.noise.emit(hideout._shack_door(0.0), 30.0, &"crash", p)
	_note("the door gives: %s" % [leaf.kick.how if leaf and leaf.kick else {}])


var _open_told_t := -INF
var _go_in_told := false
## The door open as of the last kick or tick (a kick at the doorway after that isn't the one that gave it).
var _door_was_open := false


## A kick at `speed` m/s as a share of a sound standing kick (the shove's own kick_speed): its
## energy's share, squared speed, up to `kick_most` (a running kick).
func kick_share(speed: float) -> float:
	var p := player()
	var sound := p.shove.tuning.kick_speed if p and p.shove and p.shove.tuning else 7.0
	return clampf(pow(speed / maxf(sound, 0.1), 2.0), 0.0, float(data.get("kick_most", 1.5)))


## On the door, or anything in its doorway (its jamb, its trim, a broken piece lying against it: the
## bridge's playtest kicked the jamb, then the loose trim, and never the leaf).
func _in_doorway(at: Vector3) -> bool:
	if shack == null or not is_instance_valid(shack):
		return false
	var l := shack.global_transform.affine_inverse() * at
	var dc := shack.door_rect.get_center().x
	return absf(l.x - dc) <= shack.door_rect.size.x * 0.5 + float(data.get("doorway_m", 0.45)) and l.z <= 0.6 and l.z >= -1.2 \
			and l.y <= shack.door_rect.end.y + 0.3


## Joe stood in the shack's doorway with you in the shack (#2041, the #2027 playtest: after the bind he stood in it and
## pinned you in ~90 s): after `joe_door_s` he walks out and aside of it (`joe_door_out`: [aside, out] m from the
## door's middle, the side he's on), the act's feet on him till he's there or `joe_door_walk_s`.
func joe_clear_doorway(p: Player, delta: float) -> void:
	if _joe_clearing > 0.0:
		_joe_clearing -= delta
		if _walk(joe, _joe_clear_to, float(data.get("joe_walk", 1.1)) * 1.3, delta) or _joe_clearing <= 0.0 or joe_down():
			_joe_clearing = 0.0
			joe_brain.held = _joe_was_held
		return
	var you_in := hideout.in_shack(p.global_position) or _in_doorway(p.global_position)
	if not you_in or joe_down() or not joe.physiology.is_conscious() or not joe_in_the_way():
		_joe_door_t = 0.0
		return
	_joe_door_t += delta
	if _joe_door_t < float(data.get("joe_door_s", 1.5)):
		return
	_joe_door_t = 0.0
	var out: Array = data.get("joe_door_out", [1.6, 1.8])
	var dc := shack.door_rect.get_center().x
	var side := 1.0 if (shack.global_transform.affine_inverse() * joe.global_position).x >= dc else -1.0
	_joe_clear_to = shack.global_transform * Vector3(dc + side * float(out[0]), 0.0, -float(out[1]))
	_joe_clear_to.y = NoJusticeHideout._ground(_joe_clear_to.x, _joe_clear_to.z)
	_joe_was_held = joe_brain.held
	joe_brain.held = true
	_joe_clearing = float(data.get("joe_door_walk_s", 5.0))
	_note("Joe out of the doorway")


## Joe in the doorway, or just inside it (#2057, the #2051 playtest: walking out with Kett, ~60 s stuck behind Joe stood
## a step inside the door, past `_in_doorway`'s depth): within `joe_door_in_m` of the door's inside.
func joe_in_the_way() -> bool:
	if _in_doorway(joe.global_position):
		return true
	return hideout.in_shack(joe.global_position) and _flat(joe.global_position, hideout._shack_door(-0.5)) < float(data.get("joe_door_in_m", 1.3))


var _joe_door_t := 0.0
var _joe_clearing := 0.0
var _joe_clear_to := Vector3.ZERO
var _joe_was_held := false


## The shack's door takes a kick (PlayerShove's `takes_kicks`): it gives a little each time while
## it's barred and shut, so your foot isn't hurt on it (the hurt foot made the count luck, #1111).
func takes_kick(_p: Player, at: Vector3, _info: Dictionary) -> bool:
	door_leaf()
	return not done and state == &"barred" and not door_open() and _in_doorway(at)


## A kick on the shack that isn't the door (playtest run 3 kicked its side wall nine times, told
## nothing): which way the door is from you.
func _wrong_wall(at: Vector3) -> void:
	var l := shack.global_transform.affine_inverse() * at
	if l.x < -0.4 or l.x > shack.width + 0.4 or l.z < -0.6 or l.z > hideout.shack_depth + 0.4 or l.y > 3.5:
		return  # (not the shack)
	var p := player()
	var words := String(_prompts().get("wall_round", "That's the wall. The door's round the front."))
	if l.z <= 0.6 and p != null:
		var to := hideout._shack_door(0.0) - p.global_position
		var right := p.camera.global_basis.x if p.camera else p.global_basis.x
		words = String(_prompts().get("wall_right" if to.dot(right) > 0.0 else "wall_left", words))
	prompt(words, 2.5)
	_note("kick on the shack's wall, not the door: " + words)


## In: hands up, backing into the corner, begging (cabin.surrender); Joe held and brought in behind
## you; his gun put up.
func _surrender() -> void:
	_surrendered = true
	live_line("door", "")
	_say_once(kett, "surrender")
	kett.face(player().camera.global_position)
	_next_t = t + _gap(line_preview("surrender"))
	_hold_joe()
	if joe.held_gun != null and not joe.gun_holstered:
		joe.holster_gun()
	_give_up_kett()  # (given up from now: G by him binds him, and that answers Joe too: #966's playtest)
	gesture = HeadGesture.new()
	_go(&"in")


## In, the knife and the ask: Kett backs to the corner, Joe in behind you, the knife, the bargain,
## then the question; meanwhile anything you do may answer.
func _scene_step(p: Player, delta: float) -> void:
	_kett_cornered(p, delta)
	_bound_wait(p, delta)
	# The knife out and at Kett he stands his ground; coming in, he steps out of your way (#1848).
	joe_brain.give_way = state == &"in"
	if state in [&"in", &"knife"] and joe_down():
		# Kett bound and Joe can't come for good (out cold, or his minute's up and he still can't stand):
		# the binding's the answer, as it is once the knife's out (#1876: the arrest never waits forever).
		if kett_taken(p) and not joe_may_come():
			_answered("tied")
		return  # (Kett waits cornered; Joe's to be got up: `_aid_step`)
	if not joe.limp and not joe.prone and not joe.rising and (hideout.in_shack(joe.global_position) \
			or _flat(joe.global_position, kett.global_position) < float(data.get("joe_near_m", 7.0))):
		_joe_way_t += delta
	match state:
		&"in":
			var at := _joe_in_spot()
			# Kett bound already: Joe comes at a run (#1953: 50-75 s from his place in the fight).
			var joe_speed := float(data.get("joe_hurry", 2.4)) if _bound_early(p) and _flat(joe.global_position, at) > float(data.get("joe_near_m", 7.0)) \
					else float(data.get("joe_walk", 1.1)) * 1.3
			if _joe_go(at, joe_speed, delta) \
					or _flat(joe.global_position, at) < 0.6 or _joe_stuck(at, delta):
				joe.face(kett.global_position + Vector3.UP * 1.3)
				if t >= _next_t and not _spoken.has("not_only"):
					_say_once(kett, "not_only")
					_next_t = t + _gap(line_preview("not_only"))
				elif _spoken.has("not_only") and t >= _next_t:
					_draw_knife()
					_hat_off()
					_say_once(joe, "knife")
					_next_t = t + _gap(line_preview("knife"))
					_joe_best = INF
					_joe_still = 0.0
					_go(&"knife")
		&"knife":
			var to := _joe_at_kett()
			# Held up on his way (the door's wreck, a body: the tests' order put a piece in his way, #1050)
			# he asks from where he stands, as walking in does: the scene never waits on him for good.
			var there := _joe_go(to, float(data.get("joe_walk", 1.1)), delta) or _joe_stuck(to, delta)
			joe.face(kett.global_position + Vector3.UP * 1.3)
			if t >= _next_t and not _spoken.has("bargain"):
				_say_once(kett, "bargain")
				_next_t = t + _gap(line_preview("bargain"))
				_p_at_bargain = p.global_position
			elif _spoken.has("bargain") and t >= _next_t and not _bargain_looked:
				# You haven't moved: he tries again, louder (no_justice.json cabin.bargain_table).
				_bargain_looked = true
				if _flat(p.global_position, _p_at_bargain) < float(data.get("still_m", 0.6)):
					_say_once(kett, "bargain_table")
					_next_t = t + _gap(line_preview("bargain_table"))
			elif _spoken.has("bargain") and _bargain_looked and t >= _next_t and (_flat(joe.global_position, to) < 0.5 or there):
				_say_once(joe, "ask")
				prompt(String(_prompts().get("answer", "")), 10.0)
				gesture = HeadGesture.new()
				loose = _loose_gesture()
				_loose_t = -1.0
				_go(&"ask")
		&"ask":
			joe_brain.turn_toward(p.camera.global_position, delta)  # (to you, as a man turns: #1848)
			_read_head(p, delta)
			if ending == "" and answer == "" and state_t > float(data.get("answer_s", 25.0)) * _pace():
				_answered("none")
	if answer == "" and state in [&"in", &"knife", &"ask"]:
		_read_doing(p, delta)


## Kett bound by you before Joe's had his say (the binding answers him once he asks, #1848).
func _bound_early(p: Player) -> bool:
	return answer == "" and kett_brain != null and kett_brain.arrested_by == p


## Bound before Joe's asked (#1953: then 50-75 s with nothing on the screen while Joe came over, drew and
## asked): Kett's word and the screen's at once, and while Joe's still coming, never more than
## `quiet_s` with nothing up.
func _bound_wait(p: Player, delta: float) -> void:
	if not _bound_early(p) or not state in [&"in", &"knife"]:
		_quiet_t = 0.0
		return
	if not _spoken.has("bound_wait"):
		_say_once(kett, "bound_wait")
		_joe_was_m = INF
		prompt(bound_line(p, "bound"), 5.0)
		_note("Kett bound before Joe asked")
		_quiet_t = 0.0
		return
	if p.wounds == null or p.wounds.line_left_s() > 0.0:
		_quiet_t = 0.0
		return
	_quiet_t += delta
	if _quiet_t > float(data.get("quiet_s", 6.0)) * _pace():
		_quiet_t = 0.0
		prompt(bound_line(p, ""), 4.0)


## Joe from you when it was last said (m): coming is only said if he's closer since.
var _joe_was_m := INF


## What's true while Kett's bound and Joe's still to have his say (#2011, the screen-truth playtest: "Joe's coming"
## and "Joe's here. Kett waits, bound." with Joe 15 m off at the shack and Kett following you): Joe by YOU, here
## (within `joe_near_m`), coming (closer since it was last said), else where he is; Kett following you or waiting.
## `first`: the line's opening ("bound": "Kett's bound."), else just the rest.
func bound_line(p: Player, first: String) -> String:
	var pr := _prompts()
	var m := _flat(joe.global_position, p.global_position)
	var joe_part := ""
	if joe.physiology.alive and not joe.physiology.is_conscious():
		# (#2113: out cold, he can't have his say or come: the ride goes without him.)
		joe_part = String(pr.get("bound_joe_out_cold", "Joe's out cold, {m} m {dir}."))
	elif m <= float(data.get("joe_near_m", 7.0)):
		joe_part = String(pr.get("bound_joe_here", "Joe's here."))
	elif _joe_was_m != INF and m < _joe_was_m - float(data.get("joe_coming_m", 1.5)) and not joe_down():
		joe_part = String(pr.get("bound_joe_far", "Joe's on his way ({m} m)."))
	else:
		joe_part = String(pr.get("bound_joe_still", "Joe's {m} m off, {dir}: bring Kett to him."))
	_joe_was_m = m
	joe_part = joe_part.replace("{m}", str(roundi(m))).replace("{dir}", dir_words(p, joe.global_position))
	var follows := kett_brain != null and is_instance_valid(kett_brain) and kett_brain.follow and kett.physiology.can_stand()
	var kett_part := String(pr.get("bound_kett_follows" if follows else "bound_kett_waits", ""))
	var head := String(pr.get(first, "")) if first != "" else ""
	var parts: PackedStringArray = []
	for x: String in [head, joe_part, kett_part]:
		if x != "":
			parts.append(x)
	return " ".join(parts)


func _loose_gesture() -> HeadGesture:
	var g := HeadGesture.new()
	var ld: Dictionary = data.get("loose", {})
	g.swing_deg = float(ld.get("swing_deg", 2.5))
	g.window_s = float(ld.get("window_s", 3.0))
	return g


## Your head: a plain nod or shake answers; a nod read only loosely (small, or slow) waits a moment
## for the plain one, then "Is that yes?" and he waits again.
func _read_head(p: Player, delta: float) -> void:
	var yaw := rad_to_deg(p.rotation.y)
	var pitch := p.get_pitch_degrees()
	var g := gesture.feed(yaw, pitch, delta)
	var lg := loose.feed(yaw, pitch, delta)
	if g != &"":
		_answered(String(g))
		return
	if lg == &"nod" and _loose_t < 0.0:
		_loose_t = t
	if _loose_t >= 0.0 and t - _loose_t > float(data.get("unclear_wait_s", 0.5)):
		_loose_t = -1.0
		_say_again(joe, "unclear")
		state_t = 0.0  # (he waits again)
		gesture = HeadGesture.new()
		loose = _loose_gesture()


## What you do answers too: between them, or your gun on him or on Kett (a nod); out of the shack (a
## shake).
func _read_doing(p: Player, delta: float) -> void:
	# Between them: on the line from Joe to Kett, not off its ends.
	var me := Vector2(p.global_position.x, p.global_position.z)
	var between := _between(me)
	if not between and state != &"in":
		_was_clear = true  # (a step: standing there when the knife came out isn't one)
		_clear_at = me
	# You stepped into his way, not he round you: where you last stood clear of them must still be
	# clear of the line as it is now (run 3: Joe walked to Kett past a player standing still, and that
	# read as "between", a nod, #1111).
	if state != &"in" and between and _was_clear and not _between(_clear_at):
		_between_t += delta
		if _between_t > float(data.get("between_s", 0.5)):
			_answered("between")
			return
	else:
		_between_t = 0.0
	# Kett bound (G by him): you're taking him. (Once the knife's out: bound before it, Joe still draws
	# and asks, #1848.)
	if kett_taken(p) and state != &"in":
		_answered("tied")
		return
	# Your gun on one of them (anywhere on him, from his hips to his head: a man a metre off is a
	# big target, #966's playtest drew on Joe close and it didn't count). Only once he's asked, and
	# his question's had a moment (#1848, Sean: in with the revolver still out from the fight, it was on
	# Kett as he gave up, and that answered before Joe had drawn or asked: "Take him." from the
	# doorway). Covering a man before the question isn't an answer to it.
	var on := ""
	if CompanionBrain._gun_out(p) and state == &"ask" and state_t > float(data.get("drawn_after_ask_s", 1.2)) * _pace():
		# The nearer of them in your sights (Kett stands behind Joe: it's Joe you're pointing at).
		var near := INF
		for who: HumanBody in [joe, kett]:
			var d := who.global_position.distance_to(p.global_position)
			if d < near and _sights_on(p, who):
				near = d
				on = "drew_on_joe" if who == joe else "drew_on_kett"
	if on != "" and on == _drawn_on:
		_drawn_t += delta
		if _drawn_t > float(data.get("drawn_s", 0.6)):
			_answered(on)
			return
	else:
		_drawn_on = on
		_drawn_t = 0.0
	# Out of the shack and off from its door (from him where he lies outside).
	var gone := _flat(p.global_position, kett.global_position) > float(data.get("walked_off_m", 9.0)) if forced_by == "down" \
			else not hideout.in_shack(p.global_position) and _flat(p.global_position, hideout._shack_door(0.0)) > float(data.get("walked_out_m", 4.0))
	if gone and state != &"in":
		_answered("walked_out")


## `at` (flat) on the line from Joe to Kett, not off its ends.
func _between(at: Vector2) -> bool:
	var a := Vector2(joe.global_position.x, joe.global_position.z)
	var b := Vector2(kett.global_position.x, kett.global_position.z)
	var ab := b - a
	var k := (at - a).dot(ab) / maxf(ab.length_squared(), 0.01)
	var off := (a + ab * clampf(k, 0.0, 1.0)).distance_to(at)
	return k > 0.1 and k < 0.9 and off < float(data.get("between_off_m", 0.45)) and ab.length() > 0.6


## Your look's line passes within `drawn_m` of him between his hips and his head (and he's near).
func _sights_on(p: Player, who: HumanBody) -> bool:
	var from := p.camera.global_position
	var dir := -p.camera.global_transform.basis.z
	var a := who.global_position + Vector3.UP * 0.6
	var b := who.global_position + Vector3.UP * 1.8
	if who.limp or who.prone:
		a = who.global_position + Vector3.UP * 0.1
		b = a + Vector3.UP * 0.4
	if from.distance_to(a) > 15.0:
		return false
	var best := INF
	for i in 9:
		var q := a.lerp(b, i / 8.0)
		var along := (q - from).dot(dir)
		if along <= 0.0:
			continue
		best = minf(best, (from + dir * along).distance_to(q))
	return best < float(data.get("drawn_m", 0.3))


## Your answer: a nod (or stopping him) the arrest's way; a shake (walking out, saying nothing) the
## revenge's.
func _answered(how: String) -> void:
	if answer != "":
		return
	answer = how
	_note("answer: " + how)
	fact("nojustice.answer", how)
	if how in ["nod", "between", "drew_on_joe", "drew_on_kett", "shoved_joe", "tied"]:
		var nod := "nod" if TownBadge.worn() else "nod_no_badge"
		_say_once(joe, nod)
		_next_t = t + _gap(line_preview(nod))
		_put_knife_away()
		_go(&"stop")
	else:
		_stab_t = 0.4 * _pace()
		_down_at_knife = kett.limp or kett.prone or not kett.physiology.is_conscious()
		if how == "shake":
			# "Go outside, Harlan." in the shack (no_justice.json cabin.shake); outside already, `shake_open` (#2057, the
			# #2051 playtest: said by the fire in the open).
			var beat := "shake" if hideout.in_shack(kett.global_position) and forced_by != "down" else "shake_open"
			_say_once(joe, beat)
			_stab_t += _gap(line_preview(beat))
		_go(&"revenge")


## Stopped: he steps back to the door with the knife put away; Kett's relief; then you take him (G).
func _stop_step(p: Player, delta: float) -> void:
	joe_brain.give_way = true
	if forced_by != "down":
		_walk(joe, _joe_back_spot(), float(data.get("joe_walk", 1.1)), delta)
	_kett_cornered(p, delta)
	if not _spoken.has("thanks") and t >= _next_t:
		if warned:
			_spoken["thanks"] = t  # (shot at: no blessing for it, he's only frightened)
		else:
			_say_once(kett, "thanks")
		_next_t = t + _gap(line_preview("thanks"))
		if not kett_taken(p):
			prompt(String(_prompts().get("take_out_cold" if kett_out_cold() else "take", "")), 8.0)
	var taken := kett_taken(p)
	# Out cold and not yet taken up (#2041): what to do, again whenever the screen's been empty `quiet_s`.
	if not taken and kett_out_cold() and _spoken.has("thanks"):
		_out_cold_way(p, delta)
	# (#1874, 6.11) His thanks said and not taken: Kett waits on you; once more on a stall.
	if not taken and _spoken.has("thanks") and t >= _next_t and not _spoken.has("tie_me"):
		_say_once(kett, "tie_me")
		_next_t = t + _gap(line_preview("tie_me"))
	if _spoken.has("tie_me"):
		var again_text := again("tie_me", not taken)
		if again_text != "":
			_say_again(kett, "tie_me_again")
	if taken and _spoken.has("thanks") and t >= _next_t:
		_end(ARREST)
		_to_horses()


## Kett taken: bound by you (G), or given up and out cold on your shoulder (#2041, the #2027 playtest: out cold he
## can't be bound, G shouted "Hands where I can see 'em!", and carried to the horses nothing happened; he bled out
## five minutes on with nothing said): taking him up is taking him in. He's tied on his horse for the ride.
func kett_taken(p: Player) -> bool:
	if kett_brain == null or not is_instance_valid(kett_brain):
		return false
	if kett_brain.arrested_by == p:
		return true
	return kett_out_cold() and p.carry != null and p.carry.carrying(kett)


## Given up and out cold (alive): G can't bind him.
func kett_out_cold() -> bool:
	return kett_brain != null and is_instance_valid(kett_brain) and kett_brain.mood == OutlawBrain.Mood.SURRENDERED \
			and kett.physiology.alive and not kett.physiology.is_conscious()


var _out_cold_quiet := 0.0


func _out_cold_way(p: Player, delta: float) -> void:
	if p.wounds == null or p.wounds.line_left_s() > 0.0:
		_out_cold_quiet = 0.0
		return
	_out_cold_quiet += delta
	if _out_cold_quiet > float(data.get("quiet_s", 6.0)) * _pace():
		_out_cold_quiet = 0.0
		prompt(String(_prompts().get("take_out_cold", "")), 5.0)


## The states your hands may be on Kett's wound in (#2057, the #2051 playtest: E held on his thigh 10 s after the
## ending and nothing changed or was said): all but the knife's, the walk to the horses (its own, `_kett_watch`) and on.
const TEND_STATES: Array[StringName] = [&"barred", &"down", &"in", &"knife", &"ask", &"stop", &"after", &"closing"]
## Kett was down when Joe's knife came (`_revenge_step` cuts on to his neck).
var _down_at_knife := false
## "It's over" kept back while you carry a body (`_carry_hold`), said once he's down.
var _over_text := ""
var _carry_told_t := -INF
var _kett_awake_was := true


## A man on your shoulder at the ending's close (#2057): the act waits and says so (every `carry_told_s`) till you've
## put him down. True while it waits.
func _carry_hold(p: Player, _delta: float) -> bool:
	if p.carry == null or not p.carry.carrying():
		return false
	var dead := ""
	var who: HumanBody = p.carry.him
	if who != null and is_instance_valid(who) and not who.physiology.alive:
		dead = "carry_dead"
	if _carry_told_t < 0.0 or t - _carry_told_t > float(data.get("carry_told_s", 8.0)) * _pace() and (p.wounds == null or p.wounds.line_left_s() <= 0.0):
		_carry_told_t = t
		prompt(String(_prompts().get(dead if dead != "" else "carry_down", "Put him down first: tap E.")), 5.0)
	state_t = 0.0
	return true


## Kett going out cold, said as it happens (#2057, the #2051 playtest: out cold for a minute and nothing said, his own
## last line up 9 s after; Pete's "he'll not last long" was): that he's out, and if he's bleeding his life away, so,
## and what your hands can do. The hideout's "dying" line isn't said again after it.
func _kett_out_cold_step(_p: Player) -> void:
	var awake := kett.physiology.is_conscious() or not kett.physiology.alive
	if awake or not _kett_awake_was or state in [&"revenge", &"ride", &"jail", &"home", &"in_town"] or ending == REVENGE:
		_kett_awake_was = awake
		return
	_kett_awake_was = false
	var key := "kett_out_cold"
	if not kett_aided and (kett.physiology.total_bleed_rate() >= float(data.get("kett_bleeding_mls", 2.0)) \
			or NoJusticeHideout.dies_within(kett, float(data.get("kett_dying_s", 60.0)) * 3.0)):
		key = "kett_out_cold_inside" if _hands().only_inside() else "kett_out_cold_bleeding"
		kett.set_meta(&"dying_told", true)
	if key == "kett_out_cold" and kett.has_meta(&"out_cold_told"):
		return  # (said in the fight as he went under: #2083)
	prompt(String(_prompts().get(key, "Kett's out cold.")), 6.0)
	_note("Kett out cold: told (%s)" % key)


## The burst door's leaf lying across the way in (#2057, the #2051 playtest: "The door's open. Go in." and 50 s stuck
## on it): pushed back to its wall as you come into the doorway against it, as a shoulder would.
func _door_clear_step(p: Player, delta: float) -> void:
	var leaf := _leaf
	if leaf == null or leaf.kick == null or not leaf.kick.burst or not is_instance_valid(shack):
		_door_push_t = 0.0
		return
	if leaf.deg >= leaf.max_deg - 2.0 or _flat(p.global_position, hideout._shack_door(0.0)) > float(data.get("door_push_m", 1.4)):
		_door_push_t = 0.0
		return
	_door_push_t += delta
	if _door_push_t < float(data.get("door_push_s", 0.8)):
		return
	_door_push_t = 0.0
	leaf.pose(leaf.max_deg)
	leaf.target = leaf.max_deg
	for m in leaf.members:
		if is_instance_valid(m):
			Sight.changed(m, true)
	_note("the burst door pushed back to the wall")


var _door_push_t := 0.0


## Joe's spot stepped back from Kett (#1848: [1.6, 0.8] was the doorway's jamb, and he stood in it):
## inside the front wall, clear of the doorway, on the side he's already on.
func _joe_back_spot() -> Vector3:
	var xz: Array = data.get("joe_back", [0.7, 0.9])
	var a := _local(xz)
	var b := _local([shack.width - float(xz[0]), xz[1]])
	return a if _flat(a, joe.global_position) <= _flat(b, joe.global_position) else b


## Kett, given up: an OutlawBrain SURRENDERED (with nothing to say but the script's), so G binds him
## and he walks behind you.
func _give_up_kett() -> void:
	if kett_brain != null:
		return
	var b := OutlawBrain.new()
	b.name = "Brain"
	b.nerve = 0.1
	b.temper = 0.1
	for k: StringName in OutlawBrain.LINES:
		if k != &"shot_while_surrendered":  # (shot or shot at, he cries out as any given-up man: #1531)
			b.own_lines[k] = []
	if hideout.folk:
		b.places = hideout.folk.places
	kett.add_child(b)
	kett.move_child(b, 0)
	kett_brain = b
	kett.set_meta(&"no_let_go", true)  # (#1876: E by a door or Joe let him go twice; TownLaw never does here)
	(func() -> void:
		if is_instance_valid(b) and b.mood != OutlawBrain.Mood.SURRENDERED:
			b._surrender()).call_deferred()


## The shake: Joe's knife, on the wound system (stabs to the chest and belly, then across the neck),
## from where you are (nothing moves your view); then "Get the horses." and the long quiet.
func _revenge_step(p: Player, delta: float) -> void:
	joe_brain.give_way = _done_t >= 0.0
	var sd: Dictionary = data.get("stab", {})
	if _done_t >= 0.0:
		joe.set_pose(&"stand")
		if not _spoken.has("done") and t - _done_t > float(data.get("done_wait_s", 3.0)) * _pace():
			_put_knife_away()
			_say_once(joe, "done")
			_end(REVENGE)
		return
	var to := _joe_at_kett(0.6)
	_joe_go(to, float(data.get("joe_walk", 1.1)) * 1.2, delta)
	joe.face(kett.global_position + Vector3.UP * 1.2)
	if _flat(joe.global_position, kett.global_position) > 0.95:
		_over_the_pieces(to, delta)
		return
	_stab_t -= delta
	if _stab_t > float(sd.get("every_s", 0.9)) * 0.45 * _pace():
		joe.set_pose(&"aim")  # (the arm out with the blade: a stand-in for a stab's motion)
	else:
		joe.set_pose(&"stand")
	if _stab_t > 0.0:
		return
	var down := kett.limp or not kett.physiology.is_conscious() or not kett.physiology.alive
	# Down already when the knife came (#2057, the #2051 playtest: out cold, Joe made no cut, said "Get the horses." and
	# Kett lived on to bleed out on your shoulder): on to the slash across his neck.
	if _down_at_knife and kett.physiology.alive:
		down = false
	if down or stabs >= int(sd.get("most", 7)):
		_done_t = t
		_note("Kett down after %d cuts (%s)" % [stabs, kett.physiology.describe()])
		return
	_stab_t = float(sd.get("every_s", 0.9)) * _pace()
	_cut(sd)


func _cut(sd: Dictionary) -> void:
	var segs: Array = sd.get("segments", ["abdomen", "chest"])
	var slash := stabs >= int(sd.get("slash_after", 3)) and stabs % 2 == 1
	var seg := StringName("neck" if slash else String(segs[stabs % segs.size()]))
	if not kett.parts.has(seg):
		seg = &"chest"
	var part := kett.parts[seg] as Node3D
	var from := joe.global_position + Vector3.UP * 1.2
	var dir := part.global_position - from
	dir = dir.normalized() if dir.length() > 0.01 else -kett.global_basis.z
	var r := float((kett.anatomy.segments[seg] as Dictionary).get("radius", 0.1)) if kett.anatomy.segments.has(seg) else 0.1
	var skin := part.global_position - dir * (r + 0.01)
	kett.set_meta(&"last_hit_by", joe)
	kett.set_meta(&"wounded_by", joe)
	if slash:
		var across := dir.cross(Vector3.UP).normalized()
		# A man down has his throat cut where it lies (art's, #2313; Sean's A on #2322). The cut was laid from where
		# Joe stands by Kett's root, metres from where a limp man lies, across the line from there to his neck: by how
		# he lay it ran down the length of his neck or across the back of it, opened no vessel, and Joe said "Get the
		# horses." over a living man (#2057's fault again; one fall in eight on main). In his neck's own frame: in at
		# the front (the anatomy's -z), side to side.
		if kett.limp:
			dir = part.global_basis.z.normalized()
			skin = part.global_position - dir * (r + 0.01)
			across = part.global_basis.x.normalized()
		kett.take_knife(part, skin - across * float(sd.get("slash_m", 0.09)) * 0.5, dir, false, 0.03, across, float(sd.get("slash_m", 0.09)))
	else:
		kett.take_knife(part, skin, dir, true, float(sd.get("depth", 0.13)))
	stabs += 1
	_note("Joe's knife: %s %s" % ["slash" if slash else "stab", seg])
	GameAudio.play(joe, &"thump", skin, {"volume_db": -14.0})


## Kett till he's given up to the law: hands up, backing into the corner, facing you (on the floor
## where he lay, if he lay outside).
func _kett_cornered(p: Player, delta: float) -> void:
	if kett_brain != null and kett_brain.arrested_by != null:
		return  # (bound: he goes where he's taken)
	if forced_by == "down" or kett.rising or kett.prone or not kett.physiology.can_stand():
		return
	if kett.limp:
		if kett.physiology.is_conscious():
			kett.get_up()  # (knocked over in there: back up, hands up)
		return
	kett.set_pose(&"hands_up")
	var c := _local(data.get("corner", [0.65, 6.1]))
	if _flat(kett.global_position, c) > 0.25:
		kett.walk_to(c, float(data.get("kett_walk", 0.9)), delta, false)
	kett.face(p.camera.global_position)


## Joe's come in as far as he'll get: stopped short of you (or anything) for `stuck_s` once he's in
## the shack (or by Kett outside), or `in_most_s` on the way at all (he speaks from where he is).
func _joe_stuck(at: Vector3, delta: float) -> bool:
	var d := _flat(joe.global_position, at)
	if d < _joe_best - 0.05:
		_joe_best = d
		_joe_still = 0.0
	else:
		_joe_still += delta
	var in_it := hideout.in_shack(joe.global_position) or forced_by == "down" and _flat(joe.global_position, kett.global_position) < 3.0
	# (`in_most_s` counts only while he's up and near: limping in from far off on a splinted leg takes
	# as long as it takes, #1116; held up anywhere else, `far_stuck_s` without getting nearer.)
	return in_it and _joe_still > float(data.get("stuck_s", 1.5)) or _joe_way_t > float(data.get("in_most_s", 14.0)) \
			or _joe_still > float(data.get("far_stuck_s", 8.0))


var _joe_best := INF
var _joe_way: Array[Vector3] = []
var _joe_still := 0.0


## Joe's spot inside the door (or, Kett outside, by you toward him).
func _joe_in_spot() -> Vector3:
	if forced_by == "down":
		return _joe_at_kett(1.8)
	# Inside the door to one side, the side you're not.
	var xz: Array = data.get("joe_in", [3.3, 1.5])
	var a := _local(xz)
	var b := _local([shack.width - float(xz[0]), xz[1]])
	var p := player()
	return a if _flat(a, p.global_position) >= _flat(b, p.global_position) else b


## Joe's spot at Kett: `off_m` short of him, on the side he comes from.
func _joe_at_kett(off_m := -1.0) -> Vector3:
	var off := off_m if off_m > 0.0 else float(data.get("joe_off_kett_m", 0.8))
	var from := joe.global_position - kett.global_position
	from.y = 0.0
	from = from.normalized() if from.length() > 0.05 else -kett.global_basis.z
	return kett.global_position + from * off


## Joe toward `to`, by the doorway while he's outside and Kett's in (walk_to finds no doors): out
## front of it, through it, then on. True there.
func _joe_go(to: Vector3, speed: float, delta: float) -> bool:
	if forced_by != "down" and not hideout.in_shack(joe.global_position) and _joe_way.is_empty():
		_joe_way = [hideout._shack_door(1.2), hideout._shack_door(-0.5)]
	while not _joe_way.is_empty() and (_flat(joe.global_position, _joe_way[0]) < 0.35 \
			or _joe_way.size() == 2 and hideout.in_shack(joe.global_position)):
		_joe_way.pop_front()
	if not _joe_way.is_empty():
		_walk(joe, _joe_way[0], speed, delta)
		_over_the_wreck(delta)
		return false
	# In, and Kett in the storeroom (#1250): down the lane, its door opened on the way (his hand on the
	# latch), then on to him.
	if _lane_step(to, speed, delta):
		return false
	# Already over the sill (in, by in_shack) but held on the wreck's pieces: the same step over.
	var there := _walk(joe, to, speed, delta)
	if not there:
		_over_the_wreck(delta)
	return there


## Joe in the room and `to` in the storeroom (or the other way): along the spec's lane (its walk) from
## the point he's nearest on, through the storeroom's doorway. True while he's on it.
func _lane_step(to: Vector3, speed: float, delta: float) -> bool:
	if forced_by == "down" or not hideout.in_shack(joe.global_position):
		_lane.clear()
		return false
	var lj := shack.global_transform.affine_inverse() * joe.global_position
	var lt := shack.global_transform.affine_inverse() * to
	if (lj.z > shack.depth) == (lt.z > shack.depth):
		_lane.clear()
		return false
	if _lane.is_empty():
		var pts: Array = hideout.shack_lane()
		if lt.z < shack.depth:
			pts.reverse()
		# From the point he's nearest to that's on his way.
		var best := 0
		for i in pts.size():
			if _flat(_local(pts[i]), joe.global_position) < _flat(_local(pts[best]), joe.global_position):
				best = i
		for i in range(best, pts.size()):
			_lane.append(_local(pts[i]))
	while not _lane.is_empty() and _flat(joe.global_position, _lane[0]) < 0.3:
		_lane.pop_front()
	if _lane.is_empty():
		return false
	if store_shut() and _flat(joe.global_position, _store_door(0.4)) < 0.9:
		_open_store("lifted by Joe")
	_walk(joe, _lane[0], speed, delta)
	return true


var _lane: Array[Vector3] = []


## The broken door lies in the doorway in pieces, and a man's walk_to stops short of them (you push
## through; he won't): held up on the sill `wreck_s`, he steps over it.
func _over_the_wreck(delta: float) -> void:
	var l := shack.global_transform.affine_inverse() * joe.global_position
	var on_sill := absf(l.z) < 0.6 and absf(l.x - shack.width * 0.5) < 0.8
	var moved := joe.global_position.distance_to(_sill_at)
	# (on a knee getting up, or stumbling, he isn't held by the wreck: a plank going over took his legs,
	# #1326's run 8; he walks on once he's up)
	if not on_sill or moved > 0.08 or _joe_down_a_moment():
		_sill_at = joe.global_position
		_sill_t = 0.0
		return
	_sill_t += delta
	if _sill_t > float(data.get("wreck_s", 1.5)):
		_sill_t = 0.0
		var over := shack.global_transform * Vector3(shack.width * 0.5, shack.floor_top + 0.05, 0.7)
		joe.global_position = over
		_joe_way.clear()
		_note("Joe over the broken door")


## Joe getting up or stumbling (not the wreck holding him): the step-overs' clocks wait.
func _joe_down_a_moment() -> bool:
	return joe.rising or joe.stumbling > 0.0


var _sill_at := Vector3.INF
var _sill_t := 0.0


## Inside, the door's pieces (or a body) between him and Kett: his walk stops short of them as on the
## sill (#1092: on CI he stood 2.2 m off with the knife out and never reached him). No nearer for
## `wreck_s`, he steps over them to Kett.
func _over_the_pieces(to: Vector3, delta: float) -> void:
	var d := _flat(joe.global_position, to)
	if d < _over_best - 0.05 or not hideout.in_shack(joe.global_position) or _joe_down_a_moment():
		_over_best = d
		_over_t = 0.0
		return
	_over_t += delta
	if _over_t > float(data.get("wreck_s", 1.5)):
		_over_t = 0.0
		_over_best = INF
		joe.global_position = Vector3(to.x, joe.global_position.y, to.z)
		_joe_way.clear()
		_note("Joe over the pieces to Kett")


var _over_best := INF
var _over_t := 0.0


## Walk a man toward `to` (true there).
func _walk(man: HumanBody, to: Vector3, speed: float, delta: float) -> bool:
	if _flat(man.global_position, to) < 0.3 or man.limp:
		return true
	if man == joe and joe_brain.giving_way():
		return false  # (out of your way first: CompanionBrain)
	man.set_pose(&"stand")
	return man.walk_to(to, speed, delta)


# --- Joe down: your first aid (#1116) -------------------------------------------------------------

## Joe alive and off his feet (limp or on his belly, not getting up): the scene waits for him.
func joe_down() -> bool:
	return joe.physiology.alive and (joe.limp or joe.prone) and not joe.rising


## Down for your aid, as the game tells you (#1957's playtest: "Joe's down" said as he stood and fought):
## down `aid_told_after_s` running, and not knocked off his feet unhurt (`rise_ok`: he's getting up).
func joe_down_for_aid() -> bool:
	if not joe_down() or _joe_down_s < float(data.get("aid_told_after_s", 2.5)):
		return false
	return not (joe.limp and joe.rise_ok and joe.physiology.can_stand())


var _joe_down_s := 0.0


## E is your hands on Joe's wound while he's down and you're by it (PlayerShove: no kick on letting go),
## or your hand on the storeroom's latch by its shut door (#1250).
func claims_use(p: Player) -> bool:
	if not done and store_shut() and _by_store_door(p.global_position, 1.1):
		return true
	if not done and state == &"horses" and _kett_wont and _by_kett_wound(p) and (p.carry == null or not p.carry.carrying()):
		return true  # (#1957: your hands on Kett's wound before the ride)
	if not done and state in TEND_STATES and kett != null and is_instance_valid(kett) and (kett.limp or kett.prone) \
			and not kett_aided and _hands().by_him(p, float(data.get("aid_reach_m", 2.0))) and (p.carry == null or not p.carry.carrying()):
		return true  # (#1980: before it's ended, down and bleeding)
	return not done and answer == "" and joe != null and is_instance_valid(joe) and joe_down() and _by_joe(p)


# --- The storeroom's door (#1250: the line shack's back storeroom, Kett behind it) ---------------

## Its door shut (he pulled it to behind him: NoJusticeHideout._holed_up).
func store_shut() -> bool:
	return shack != null and is_instance_valid(shack) and shack.has_method(&"leaf_shut") and bool(shack.call(&"leaf_shut", "back"))


## The storeroom's doorway, on the room's side [x, z] of the shack's space; `out_m` back from it.
func _store_door(out_m := 0.0) -> Vector3:
	var r: Rect2 = shack.call(&"latched_door", "back") if shack.has_method(&"latched_door") else Rect2()
	return _local([r.get_center().x, shack.depth - out_m])


func _by_store_door(at: Vector3, reach: float) -> bool:
	if not store_shut():
		return false
	return _flat(at, _store_door(0.0)) <= reach and absf(at.y - _store_door(0.0).y - 0.9) < 1.6


## Opened: E on the latch, a kick (the latch gives) or Joe's hand on it.
func _open_store(how: String) -> void:
	if not store_shut():
		return
	shack.call(&"open_leaf", "back")
	if how == "kicked":
		GameAudio.play(player(), &"timber_crack", _store_door(0.0) + Vector3.UP * 1.0, {"volume_db": -6.0})
	_note("the storeroom's door %s open" % how)


var _e_was := false
var _led_out := false


## Bound in the storeroom (#1876: he stood at its shut door for 100 s, till a wall was kicked in): he
## backs the latch up with his tied hands, and walks out through its doorway before your steps.
func _bound_step() -> void:
	if _led_out or kett_brain == null or kett_brain.arrested_by == null or not kett_brain.follow:
		return
	if not hideout.in_storeroom(kett.global_position):
		_led_out = true
		return
	_led_out = true
	_open_store("backed open by Kett")
	# Round the open leaf (it lies against the storeroom's west wall, where he crouched behind it), then
	# the spec's lane (Joe's walk to him) back out to the doorstep.
	var way: Array[Vector3] = []
	var at := shack.global_transform.affine_inverse() * kett.global_position
	var bw: Array = data.get("store_way", [[0.45, 6.15], [1.35, 6.05]])
	if at.x < float(bw[1][0]) - 0.3:
		if at.x < float(bw[0][0]) + 0.4 and at.z < float(bw[0][1]) - 0.3:
			way.append(_local(bw[0]))
		way.append(_local(bw[1]))
	var lane := hideout.shack_lane()
	lane.reverse()
	for xz: Array in lane:
		way.append(_local(xz) if float(xz[1]) >= 0.0 else _ground_at(_local(xz)))
	kett_brain.lead_through(way)
	_note("Kett bound in the storeroom: led out by %d points" % way.size())


func _ground_at(at: Vector3) -> Vector3:
	return Vector3(at.x, NoJusticeHideout._ground(at.x, at.z), at.z)


## E pressed (not held) by its shut door: you lift the latch.
func _store_step(p: Player) -> void:
	var e := p.input_enabled and Input.is_action_pressed(&"interact")
	if e and not _e_was and _by_store_door(p.global_position, 1.1):
		_open_store("latched")
	_e_was = e


func _by_joe(p: Player) -> bool:
	var at := _joe_wound_at()
	return _flat(p.global_position, at) <= float(data.get("aid_reach_m", 2.0)) and absf(p.global_position.y - at.y) < 2.0


## Where he's hurt: his worst outside bleed's part, else a broken leg's thigh, else his middle.
func _joe_wound_at() -> Vector3:
	var seg := _joe_wound()
	var n := joe.parts.get(seg) as Node3D if seg != &"" else null
	return n.global_position if n != null else OutlawBrain._lying_at(joe)


func _joe_wound() -> StringName:
	var ph := joe.physiology
	var worst: Dictionary = {}
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal" and not b.get(&"bandaged", false) \
				and (worst.is_empty() or ph.bleed_rate(b) > ph.bleed_rate(worst)):
			worst = b
	if not worst.is_empty():
		return StringName(worst.segment)
	for side: String in ["r", "l"]:
		if not ph.leg_ok(side):
			return StringName("thigh_" + side)
	return &""


## Joe down: once you're near, the game says what to do; a held E by his wound (past a tap, which is
## the carry's) for `aid_s` packs and binds every wound and splints a leg that won't hold him
## (Physiology.bind_up). CompanionBrain gets him up then (`_get_back_up`: "I can walk").
func _aid_step(p: Player, delta: float) -> void:
	if not joe_down():
		aid_s = 0.0
		_joe_down_s = 0.0
		if _joe_down_said:
			live_line("joe_down", "")
		_joe_down_said = false
		return
	_joe_down_s += delta
	# His minute up (#1876): he gets himself up on it, CompanionBrain's `_get_back_up` ("I can walk").
	if joe_up_at >= 0.0 and t >= joe_up_at:
		joe_up_at = -1.0
		joe.physiology.brace()
		_note("Joe's minute: up on it (can stand: %s)" % joe.physiology.can_stand())
	var near := _flat(p.global_position, joe.global_position) < float(data.get("aid_told_m", 8.0))
	# Each time he goes down, said wherever you are (#2041).
	if not _joe_down_said and joe_down_for_aid():
		_joe_down_said = true
		_aid_told_t = t
		var w := NoJusticeHideout.joe_down_words(_prompts(), p, joe)
		_joe_down_dir = w[1]
		prompt_live("joe_down", w[0], 5.0)
	elif _joe_down_said:
		_joe_live_t += delta
		if _joe_live_t >= float(data.get("live_s", 0.25)) and live_text("joe_down") != "":
			_joe_live_t = 0.0
			var lw := NoJusticeHideout.joe_down_words(_prompts(), p, joe, _joe_down_dir)
			_joe_down_dir = lw[1]
			live_line("joe_down", lw[0])
	if near and not aided and joe_down_for_aid() and t - _aid_told_t > float(data.get("aid_told_every_s", 12.0)):
		_aid_told_t = t
		prompt_live("joe_down", NoJusticeHideout.joe_down_words(_prompts(), p, joe, _joe_down_dir)[0], 4.0)
	var tap_s := p.tuning.carry_tap_s if p.tuning else 0.35
	var holding := p.input_enabled and Input.is_action_pressed(&"interact") and _by_joe(p) \
			and (p.carry == null or not p.carry.carrying())
	_aid_e = _aid_e + delta if holding else 0.0
	if _aid_e <= tap_s:
		return
	var seg := _joe_wound()
	if seg != &"":
		joe.physiology.apply_pressure(seg)
	aid_s += delta
	if aid_s >= float(data.get("aid_s", 5.0)):
		aid_s = 0.0
		_bind_joe()


var _aid_e := 0.0
var _joe_down_said := false
var _joe_down_dir := ""
var _joe_live_t := 0.0


func _bind_joe() -> void:
	var ph := joe.physiology
	var segs := {}
	for b: Dictionary in ph.bleeds:
		if b.get("kind", &"ooze") != &"internal":
			segs[StringName(b.segment)] = true
	for side: String in ["r", "l"]:
		if not ph.leg_ok(side):
			segs[StringName("thigh_" + side)] = true
	for seg: StringName in segs:
		ph.bind_up(seg)
	aided = true
	_joe_still = 0.0
	_joe_best = INF
	_joe_way_t = 0.0
	live_line("joe_down", "")
	var words := NoJusticeHideout.joe_bound_words(_prompts(), joe, "", "joe_bound")
	if words != "":
		prompt(words, 3.5)  # (#2083: true to his bleeding and his wits)
	if not ph.can_stand():
		_say_once(joe, "joe_minute")  # (#1874, 6.12)
		joe_up_at = t + float(data.get("joe_up_s", 70.0)) * _pace()
	_note("Joe's wounds bound (%s); can stand: %s" % [", ".join(segs.keys().map(func(k: StringName) -> String: return String(k))), ph.can_stand()])


# --- The knife ----------------------------------------------------------------------------------

## Joe's knife: in his right hand only (his gun holstered). A stand-in: a blade and a grip.
## Kett saw Joe's face, the hat off, and lived to tell it (street.kett; the kin and the camp, S12).
func _kett_saw_joe() -> void:
	fact("nojustice.kett_saw_joe", hat_dropped and kett != null and is_instance_valid(kett) and kett.physiology.alive)


## The cowboy's hat dropped before "Look at me." (no_justice.json cabin.knife): Kett's to see who he is.
func _hat_off() -> void:
	if hat_dropped:
		return
	hat_dropped = true
	_note("Joe drops the hat")
	# Off by being hidden, as the funeral's hats are (no hat in the hand yet): a loose hat on the lane's
	# floor can lie where the storeroom's door swings (#1368's CI: one run in ten, Joe 5 m short, the door shut).
	Funeral._hat(joe, false)


func _draw_knife() -> void:
	if knife != null or not joe.visuals.has(&"hand_r"):
		return
	if joe.held_gun != null and not joe.gun_holstered:
		joe.holster_gun(true)
	var vis := joe.visuals[&"hand_r"] as Node3D
	knife = Node3D.new()
	knife.name = "Knife"
	vis.add_child(knife)
	knife.position = joe.anatomy.rest_point(&"hand_r", Vector3(0.232, 0.765, -0.05)) - joe.anatomy.segment_center(&"hand_r")
	knife.rotation_degrees = Vector3(-90, 0, 0)
	var blade := GunParts.box(knife, "Blade", Vector3(0.006, 0.03, 0.2), Vector3(0.0, 0.0, -0.15), GunParts.blued())
	var grip := GunParts.box(knife, "Grip", Vector3(0.022, 0.03, 0.11), Vector3(0.0, 0.0, -0.0), GunParts.walnut())
	for mi: MeshInstance3D in [blade, grip]:
		mi.layers = Layers.VIS_BODY
	joe.curl_hand("r", 0.85)
	_note("Joe's knife out")


func _put_knife_away() -> void:
	if knife != null and is_instance_valid(knife):
		knife.queue_free()
	knife = null
	if joe and is_instance_valid(joe):
		joe.curl_hand("r", 0.25)


# --- Shot, dead ---------------------------------------------------------------------------------

## A ball in him: yours, after he gave up, is the murder (Joe's line if he saw it). (Ballistics' hit
## deed carries the shooter; the body's hit signal doesn't.)
## Whatever was answered before (walking in between them, a nod, a shake and the knife out), a ball
## in him with his hands up is the murder: the scene stops for it (`_shot_step`). A shot that only
## goes past him (his hat) is a warning (`warned`).
func _on_deed(actor: Node, kind: StringName, deed_target: Node, _at: Vector3) -> void:
	if done or not _surrendered or ending != "" or deed_target != kett or actor != player():
		return
	if kind == &"shoot_at":
		if not shot_him:
			warned = true
			_warned_t = t
		return
	if kind != &"hit" or shot_him:
		return
	shot_him = true
	_shot_t = t
	joe_saw = joe.physiology.is_conscious() and _flat(joe.global_position, kett.global_position) < 12.0
	_note("you shot the man who'd given up (Joe %s; answer was %s)" % ["saw" if joe_saw else "didn't see", answer if answer != "" else "none yet"])
	_put_knife_away()
	if joe.is_inside_tree() and not joe.limp:
		joe.set_pose(&"stand")
	if joe_saw and not _spoken.has("murder"):
		_say_once(joe, "murder")
	_go(&"shot")


## Shot with his hands up: his body takes it as any man's (falls or stands to it, cries out: his
## OutlawBrain, given up); Joe's line, then the murder's ending, whether Kett's dead, dying, out
## cold or still on his feet (#1531: it waited for a death that didn't come, and the act kept him
## cornered with his hands up the while).
func _shot_step(p: Player) -> void:
	joe_brain.give_way = true
	if joe_saw and joe.physiology.is_conscious():
		joe_brain.turn_toward(p.camera.global_position, get_physics_process_delta_time())
	var wait := _gap(line_preview("murder")) if joe_saw else float(data.get("gap_min_s", 2.2)) * _pace()
	if t - _shot_t >= wait:
		_end(MURDER)


## Shot at and not hit (a ball past him, his hat off): he cries out, frightened, once a shot.
func _warning_step() -> void:
	if _warned_t < 0.0 or shot_him or t - _warned_t < 0.4:
		return
	_warned_t = -INF
	if kett_brain != null and is_instance_valid(kett_brain) and kett.physiology.is_conscious():
		kett_brain.say(&"shot_while_surrendered", "", true)


## Kett dead: the murder if your ball's in him since he gave up, Joe's revenge if it's his knife,
## else killed in the fight (outside). True once it's ended.
func _kett_died() -> bool:
	if ending != "" or kett.physiology.alive:
		return false
	# Said with his name and how, at once (#2041, the #2027 playtest: he bled out beside you and the screen said "It's
	# over. The bodies are left where they lie.", nobody named).
	# (Dead before this act began, the hideout said it: not again.)
	_death_line = kett_dead_words() if hideout == null or not hideout.kett_gone() else ""
	var by: Variant = killer()
	if shot_him and (by == player() or state == &"shot"):
		_end(MURDER)
	elif state == &"revenge" or by == joe:
		_put_knife_away()
		_say_once(joe, "done")
		_end(REVENGE)
	else:
		_end(OUTSIDE, by == player())
	return true


## His death as said when it comes in this act ("" till then).
var _death_line := ""


## "Kett's dead. He bled out." (the hideout's `kett_dead_how` by his cause of death).
func kett_dead_words() -> String:
	var pr: Dictionary = hideout.data.get("prompts", {}) if hideout else {}
	var how: Variant = pr.get("kett_dead_how", {})
	var why := String((how as Dictionary).get(String(kett.physiology.cause_of_death), "")) if how is Dictionary else ""
	var text := String(_prompts().get("kett_dead", "Kett's dead."))
	return (text + " " + why) if why != "" else text


## Who killed Kett, once, for every line and card after (#2011: the cabin read his `last_hit_by`, the card the
## hideout's `kett_killer`; game 2 had Joe's "That was mine to take." and his "I'll tell her I did." both): the
## hideout's, else whoever wounded him last (`NoJusticeHideout.wounded_by`), kept there.
func killer() -> Node:
	if hideout == null:
		return NoJusticeHideout.wounded_by(kett)
	if hideout.kett_killer == null or not is_instance_valid(hideout.kett_killer):
		hideout.kett_killer = NoJusticeHideout.wounded_by(kett)
	return hideout.kett_killer


## Taken and dead before the cell (#1957's playtest: he bled out at the horses, nothing said, no
## ending): said, and it ends as the red shirt dead (`outside`), of your ball if it was yours.
func _kett_died_taken() -> bool:
	if ending != ARREST or kett.physiology.alive or not state in [&"horses", &"ride", &"jail"]:
		return false
	var by: Variant = killer()
	_note("Kett died taken (%s, %s)" % [state, kett.physiology.cause_of_death])
	gang_horses_ours(false)
	ending = ""
	_end(OUTSIDE, by == player())
	prompt(String(_prompts().get("died_taken", "Kett's dead. He bled out before you got him to a cell.")), 6.0)
	return true


## The ending: its facts (and what it leaves Joe and the camp), then the quiet and the act's end.
func _end(how: String, yours := false) -> void:
	if ending != "":
		return
	ending = how
	fact("nojustice.ending", how)
	_kett_saw_joe()
	var tr: Dictionary = (data.get("trust", {}) as Dictionary).get("outside_yours" if how == OUTSIDE and yours else how, {})
	fact("nojustice.joe_trust", String(tr.get("joe", "")))
	fact("nojustice.camp_trust", String(tr.get("camp", "")))
	if how == MURDER:
		fact("nojustice.joe_saw", joe_saw)
	if how in [REVENGE, MURDER]:
		fact("nojustice.bodies", "left")
	if how == OUTSIDE and yours and joe.physiology.is_conscious() and not hideout._spoken.has("mine"):
		_say_once(joe, "mine")
	var carried := player() != null and player().carry != null and player().carry.carrying() and how != ARREST
	if how != REVENGE:
		var said := String(_prompts().get(how, ""))
		if _death_line != "" and how in [OUTSIDE, MURDER]:
			said = _death_line + " " + String(_prompts().get("over", "It's over."))
		if carried:
			# (#2057: "It's over" not said with a body on your shoulder; said once he's down.)
			_over_text = said if _death_line == "" else String(_prompts().get("over", "It's over."))
			said = _death_line
		prompt(said, 6.0)
	elif _death_line != "":
		prompt(_death_line, 6.0)
	if how != ARREST:
		_put_knife_away()
		_go(&"after")


func _release_joe() -> void:
	_put_knife_away()
	_let_joe_go()


## The shared hold (SceneHold, #1050) on Joe in the shack: its quiet zone the shack and the yard by its
## door. It breaks on nothing: a gun drawn, a shove, a ball, all are your answer here (`_answered`).
func _hold_joe() -> void:
	if hold != null and hold.on:
		return
	hold = SceneHold.claim(self, {"label": &"no_justice_cabin", "cast": [joe], "follow": shack,
			"radius": float(data.get("hold_m", 6.0)), "breaks": [], "make_way": false, "keep_armed": false})


func _let_joe_go() -> void:
	if hold != null and is_instance_valid(hold):
		hold.release()
	if joe_brain and is_instance_valid(joe_brain):
		joe_brain.held = false


# --- The arrest's way back ----------------------------------------------------------------------

## Joe down but still to come (#1876): awake, and either not yet dressed or dressed with his minute
## still to run.
func joe_may_come() -> bool:
	if not joe_down() or not joe.physiology.is_conscious():
		return false
	return not aided or joe_up_at >= 0.0


## The picket line's two ends (NoJusticeHideout's `horses.line`), on the ground; [] with none.
func horses_line() -> Array:
	var la: Array = (hideout.data.get("horses", {}) as Dictionary).get("line", [])
	if la.size() < 2:
		return []
	var a := hideout.spot(la[0])
	var b := hideout.spot(la[1])
	a.y = NoJusticeHideout._ground(a.x, a.z)
	b.y = NoJusticeHideout._ground(b.x, b.z)
	return [a, b]


## Where the horses are nearest `at` (#1966: the nearest horse, so "at the horses" is by one, not
## `near_m` short of the line they're tied to), else the nearest point of the picket line, INF with none.
func horses_near(at: Vector3) -> Vector3:
	var best := Vector3.INF
	for h: Node3D in hideout.horses:
		if is_instance_valid(h) and (best == Vector3.INF or _flat(h.global_position, at) < _flat(best, at)):
			best = h.global_position
	if best != Vector3.INF:
		return best
	var ln := horses_line()
	if ln.is_empty():
		return Vector3.INF
	var a: Vector3 = ln[0]
	var b: Vector3 = ln[1]
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var k := clampf(Vector2(at.x - a.x, at.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.01), 0.0, 1.0)
	return a.lerp(b, k)


## Taken (#1876, direction.md 6.13): Joe says where (the horses below), the prompt too; then the walk.
func _to_horses() -> void:
	if horses_near(player().global_position) == Vector3.INF:
		_ride_back()
		return
	_let_joe_go()  # (he comes along: CompanionBrain, hurt as he is)
	if joe.physiology.is_conscious():
		_say_once(joe, "joe_horses")
	_tell_horses(8.0)
	gang_horses_ours(true)
	_go(&"horses")


## The gang's horses are the walk's (the act's ride card takes you from them), not RideThere's (#2011: "E: ride
## somewhere" came up by them, and E did nothing: the ride had gone already). Theirs again once it's ridden.
func gang_horses_ours(on: bool) -> void:
	for h: Node3D in hideout.horses:
		if not is_instance_valid(h):
			continue
		if on:
			h.set_meta(&"not_to_ride", true)
		elif h.has_meta(&"not_to_ride"):
			h.remove_meta(&"not_to_ride")
	var p := player()
	if on and p != null and p.wounds != null:
		p.wounds.unsay("E: ride somewhere")


func _tell_horses(seconds: float, strayed := false) -> void:
	var p := player()
	_horses_told_m = _flat(p.global_position, horses_near(p.global_position))
	_horses_quiet_t = 0.0
	_horses_strayed = strayed
	prompt_live("horses", horses_text(p), seconds)


## The way to the horses as you are now (#2083: kept true while it's up, `horses_way_step`).
func horses_text(p: Player) -> String:
	var way := way_words(p, horses_near(p.global_position), _horses_dir, float((data.get("horses", {}) as Dictionary).get("steady_deg", 30.0)))
	# The side word changes at most every `dir_hold_s` (#2113, the #2094 playtest: left, ahead, right, behind a few
	# seconds apart while wedged in the doorway, the distance steady at 9-10 m).
	if _horses_dir != "" and String(way.dir) != _horses_dir \
			and t - _horses_dir_t < float((data.get("horses", {}) as Dictionary).get("dir_hold_s", 2.0)):
		way["dir"] = _horses_dir
	elif String(way.dir) != _horses_dir:
		_horses_dir_t = t
	_horses_dir = String(way.dir)
	# On your shoulder, or down and can't come, he's carried, not walked (#2007: "Walk Kett down" said over your shoulder).
	var carried := (p.carry != null and p.carry.carrying(kett)) or (kett.physiology.alive and _kett_cant_come())
	var said := String(_prompts().get("horses_strayed" if _horses_strayed else "horses_carry" if carried else "horses", ""))
	# Joe's part as he is (#2113: "Joe rides home with you" with Joe out cold, 36 m off).
	var how := joe_rides()
	var jl := String((_prompts().get("horses_joe_rides", {}) as Dictionary).get(how, ""))
	return said.replace("{joe}", jl.replace("{how}", "out cold" if not joe.physiology.is_conscious() else "his legs gone")) \
			.replace("{m}", str(way.m)).replace("{dir}", String(way.dir)).strip_edges()


var _horses_dir := ""
var _horses_dir_t := -INF
var _horses_strayed := false
var _horses_live_t := 0.0


## How far the horses were when the way to them was last said (m), and the screen's empty time since (s).
var _horses_told_m := INF
var _horses_quiet_t := 0.0


## #2011 (the screen-truth playtest, game 1: "east of the shack (69 m)" up 8 s, then "(139 m)" as you went the wrong
## way, then nothing for 3.5 minutes): on the walk down the way's said again, which way and how far, whenever
## the screen's been empty `horses.quiet_s` (x pace), and at once once you're `horses.strayed_m` further off.
func horses_way_step(p: Player, delta: float) -> void:
	var hd: Dictionary = data.get("horses", {})
	var m := _flat(p.global_position, horses_near(p.global_position))
	if m > _horses_told_m + float(hd.get("strayed_m", 15.0)):
		_tell_horses(5.0, true)
		return
	# Up: its words kept true as you go (#2083); back on the way again, no longer "Wrong way".
	_horses_live_t += delta
	if live_text("horses") != "" and _horses_live_t >= float(data.get("live_s", 0.25)):
		_horses_live_t = 0.0
		if _horses_strayed and m < _horses_told_m - 2.0:
			_horses_strayed = false
		_horses_told_m = minf(_horses_told_m, m)
		live_line("horses", horses_text(p))
	if p.wounds == null or p.wounds.line_left_s() > 0.0:
		_horses_quiet_t = 0.0
		return
	_horses_quiet_t += delta
	if _horses_quiet_t > float(hd.get("quiet_s", 10.0)) * _pace():
		_tell_horses(5.0)


## Walking Kett down: at the line with him by you (and Joe up, or down for good), the ride's card.
func _horses_step(p: Player, delta: float) -> void:
	var hd: Dictionary = data.get("horses", {})
	var at := horses_near(p.global_position)
	var there := _flat(p.global_position, at) < float(hd.get("near_m", 3.0))
	# (#1966: down, he's with you only on your shoulder or lying by you, not wherever he fell.)
	var kett_there := (p.carry != null and p.carry.carrying(kett)) \
			or _flat(kett.global_position, p.global_position) < float(hd.get("kett_m", 8.0))
	if again("joe_horses", not there) != "":
		_say_again(joe, "joe_horses_again")
		_tell_horses(6.0)
	if not there:
		horses_way_step(p, delta)
	if not there or not kett_there or joe_may_come():
		# His bleeding's watched on the walk too (#1966): E by his wound binds him wherever he is.
		_kett_watch(p, delta, not there and _kett_near_down(p))
		# (#1987, the #1980 playtest: both thighs shot, "wait till he comes up": down, whatever his legs might
		# do, he's not coming; `_kett_cant_come`.)
		var cant_come := _kett_cant_come()
		if there and not kett_there and kett.physiology.alive and cant_come \
				and t - _kett_left_t > float(data.get("aid_told_every_s", 12.0)):
			_kett_left_t = t
			prompt(String(_prompts().get("kett_left", "")), 5.0)
		# #1975 (the #1966 playtest: at the horses, no card, nothing said, till you walked back to him):
		# on his feet and behind you, the ride waits for him, and the screen says so.
		elif there and not kett_there and kett.physiology.alive and not cant_come \
				and t - _kett_left_t > float(data.get("aid_told_every_s", 12.0)):
			_kett_left_t = t
			prompt(String(_prompts().get("kett_behind", "")), 5.0)
	if not there or not kett_there:
		return
	if joe_may_come():
		if t - _joe_told_t > float(data.get("aid_told_every_s", 12.0)):
			_joe_told_t = t
			prompt(String(_prompts().get("horses_joe", "")), 5.0)
		return
	if _kett_holds_the_ride(p, delta):
		return
	if _joe_holds_the_ride(p, delta):
		return
	again_done("joe_horses")
	_ride_back()


## Joe up but not with you at the horses (#2083, the #2065 playtest: Joe stood in the shack's doorway 300 s, "Joe rides
## home with you" up, and nothing said why no ride came): the ride waits `joe_wait_s` (x pace) for him, the screen
## saying so and where he is; then it goes, the card saying he caught you up (`arrest_behind`). True while it waits.
func _joe_holds_the_ride(p: Player, delta: float) -> bool:
	if joe_rides() != "" or joe_brain == null or joe_brain.turned or joe_with_you(p):
		live_line("joe_wait", "")
		return false
	_joe_wait_s += delta
	if _joe_wait_s > float(data.get("joe_wait_s", 45.0)) * _pace():
		live_line("joe_wait", "")
		_note("the ride goes without Joe by you (%.0f m off)" % _flat(joe.global_position, p.global_position))
		return false
	var text := joe_wait_text(p)
	if not live_line("joe_wait", text):
		prompt_live("joe_wait", text, 6.0)
	return true


var _joe_wait_s := 0.0
var _joe_wait_dir := ""


## "Waiting on Joe: he's 24 m behind you." as you are now.
func joe_wait_text(p: Player) -> String:
	var way := way_words(p, joe.global_position, _joe_wait_dir)
	_joe_wait_dir = String(way.dir)
	return String(_prompts().get("joe_wait", "Waiting on Joe: he's {m} m {dir}. The ride goes when he's with you.")) \
			.replace("{m}", str(way.m)).replace("{dir}", String(way.dir))


## Joe with you for the ride: up, and within `joe_with_m`.
func joe_with_you(p: Player) -> bool:
	return joe != null and is_instance_valid(joe) and _flat(joe.global_position, p.global_position) <= float(data.get("joe_with_m", 10.0))


## Joe up in the shack (or its doorway) with you out of it (#2083, the #2065 playtest: after the arrest he stood just
## inside the door 300 s; his brain's follow walks straight at you, into the front wall, and the town's ways don't know
## the shack): the act walks him out, along the lane from the storeroom, to the doorway, over the sill and out
## `joe_out_m` before the door; then he's his own man again. True while it walks him.
func joe_out_step(p: Player, delta: float) -> bool:
	var inside := hideout.in_shack(joe.global_position) or _in_doorway(joe.global_position)
	# (Once you're clear of the door: not into you as you carry Kett out.)
	var you_clear := not hideout.in_shack(p.global_position) and not _in_doorway(p.global_position) \
			and _flat(p.global_position, hideout._shack_door(0.0)) > float(data.get("joe_out_after_m", 3.5))
	if joe_down() or not joe.physiology.is_conscious() or joe_brain == null or joe_brain.turned \
			or not you_clear and _joe_out.is_empty() or (not inside and _joe_out.is_empty()):
		if not _joe_out.is_empty():
			_joe_out.clear()
			joe_brain.held = _joe_out_held
		return false
	if _joe_out.is_empty():
		_joe_out = [hideout._shack_door(-0.6), hideout._shack_door(float(data.get("joe_out_m", 1.8))), _joe_out_aside(p)]
		_joe_out_held = joe_brain.held
		joe_brain.held = true
		_joe_out_t = 0.0
		_note("Joe walked out of the shack")
	_joe_out_t += delta
	var speed := float(data.get("joe_walk", 1.1)) * 1.3
	# From the storeroom, down its lane to the room first.
	if _lane_step(_joe_out[0], speed, delta):
		return true
	while not _joe_out.is_empty() and _flat(joe.global_position, _joe_out[0]) < 0.35:
		_joe_out.pop_front()
	if _joe_out.is_empty() or _joe_out_t > float(data.get("joe_out_most_s", 20.0)):
		_joe_out.clear()
		joe_brain.held = _joe_out_held
		return false
	_walk(joe, _joe_out[0], speed, delta)
	_out_over_the_sill(delta)
	return true


var _joe_out: Array[Vector3] = []
var _joe_out_held := false
var _joe_out_t := 0.0
var _out_sill_at := Vector3.INF
var _out_sill_t := 0.0


## Walking out, held on the sill (the broken door's pieces, the step down: his walk stops short of them as it does
## coming in, `_over_the_wreck`): no further for `wreck_s`, he steps down off it, before the door.
func _out_over_the_sill(delta: float) -> void:
	var l := shack.global_transform.affine_inverse() * joe.global_position
	var on_sill := l.z < 0.9 and l.z > -0.9 and absf(l.x - shack.width * 0.5) < 0.9
	if not on_sill or joe.global_position.distance_to(_out_sill_at) > 0.08 or _joe_down_a_moment():
		_out_sill_at = joe.global_position
		_out_sill_t = 0.0
		return
	_out_sill_t += delta
	if _out_sill_t > float(data.get("wreck_s", 1.5)):
		_out_sill_t = 0.0
		var out := hideout._shack_door(1.0)
		joe.global_position = Vector3(out.x, NoJusticeHideout._ground(out.x, out.z) + 0.05, out.z)
		_joe_out = [hideout._shack_door(float(data.get("joe_out_m", 1.8))), _joe_out_aside(player())]
		_note("Joe down off the sill")


## Out of the doorway, to the side of it nearer you (`joe_door_out`: [aside, out] m off the door's middle).
func _joe_out_aside(p: Player) -> Vector3:
	var out: Array = data.get("joe_door_out", [1.6, 1.8])
	var dc := shack.door_rect.get_center().x
	var side := 1.0 if (shack.global_transform.affine_inverse() * p.global_position).x >= dc else -1.0
	var at := shack.global_transform * Vector3(dc + side * float(out[0]), 0.0, -float(out[1]))
	at.y = NoJusticeHideout._ground(at.x, at.z)
	return at


var _joe_told_t := -INF
var _kett_left_t := -INF


## Kett won't walk to you: he can't stand, or he's lying down and not getting up (a splinted leg's
## `can_stand` still has him on the floor: he's carried, not waited for).
func _kett_cant_come() -> bool:
	return not kett.physiology.can_stand() or PlayerCarry.is_down(kett)


# --- Kett's wounds on the ride (#1957) ------------------------------------------------------------

## The ride's seconds: the shack to the jail at a walk (`jail.mps`).
func _ride_seconds() -> float:
	var jd: Dictionary = data.get("jail", {})
	var bs: Variant = street.get(&"buildings") if street else null
	var jail: Node3D = (bs as Dictionary).get(String(jd.get("building", "jail"))) if bs is Dictionary else null
	if jail == null:
		return 0.0
	return _flat(shack.global_position, jail.global_position) / float(jd.get("mps", 1.8))


## Would he bleed out over the ride as he is (a copy of his body run on the ride's seconds)?
func kett_wont_last() -> bool:
	if kett == null or not is_instance_valid(kett) or not kett.physiology.alive:
		return false
	var ph := kett.physiology
	var copy := Physiology.new(ph.tuning, ph.anatomy)
	copy.from_dict(ph.to_dict())
	copy.roll_rng.seed = 1957  # (the copy's packing rolls, not his: the real ride rolls its own)
	for b: Dictionary in copy.bleeds:
		if not b.get(&"bandaged", false):
			b.pressure = false  # (#1966: your hands come off him for the ride; only what's bound holds)
	copy.pass_time(_ride_seconds())
	return not copy.alive


var _kett_warned_t := -INF
var _kett_check_t := -INF
var _kett_wont := false
## His outside bleeds bound by you (E held by his wound for `aid_s`).
var kett_aided := false
## Your hands on him (#1980: WoundAid, what they do said on the screen).
var kett_hands: WoundAid
var _kett_aid_s: float:
	get:
		return kett_hands.pressed_s if kett_hands != null else 0.0


## At the horses with Kett bleeding his life away: the screen says so and holds the ride (from the
## first word, `kett_hold_s`; past it you ride, and he may die on the trail), while E held by his
## wound binds him. True while it holds.
func _kett_holds_the_ride(p: Player, delta: float) -> bool:
	if not _kett_watch(p, delta, true):
		return false
	_kett_held_s += delta
	return _kett_held_s < float(data.get("kett_hold_s", 25.0)) * _pace()


## Seconds the ride's been held at the horses with him (#1966: only there, not on the walk down).
var _kett_held_s := 0.0
var _kett_warned_carried := false


## A dying Kett said once before the ending (#2010: the hideout's, `NoJusticeHideout.kett_dying_key`); the walk
## down has its own (`_kett_watch`).
var _dying_check_t := -INF


func _kett_dying_step(p: Player) -> void:
	if t - _dying_check_t < 1.0:
		return
	_dying_check_t = t
	var key := NoJusticeHideout.kett_dying_key(hideout, kett, p, float(data.get("kett_dying_s", 60.0)))
	if key != "":
		kett.set_meta(&"dying_told", true)
		prompt(String(_prompts().get(key, _prompts().get("kett_dying", ""))), 5.0)
		_note("Kett dying: told (%s)" % key)


## His bleeding on the walk down and at the horses (#1966): whether he'd last is looked at each second;
## if not, the screen says so when `warn` (every `aid_told_every_s`: "set him down" while he's on your
## shoulder), and E held by his worst wound binds him, standing, down or just set down. True while he'd
## bleed out on the ride, unbound.
func _kett_watch(p: Player, delta: float, warn: bool) -> bool:
	if kett_aided or kett == null or not is_instance_valid(kett) or not kett.physiology.alive:
		return false
	if t - _kett_check_t >= 1.0:
		_kett_check_t = t
		_kett_wont = kett_wont_last()
	if not _kett_wont:
		return false
	var carried := p.carry != null and p.carry.carrying(kett)
	if warn and (t - _kett_warned_t > float(data.get("aid_told_every_s", 12.0)) or carried != _kett_warned_carried):
		_kett_warned_t = t
		_kett_warned_carried = carried
		var key := "kett_bleeding_carried" if carried else "kett_bleeding"
		prompt(String(_prompts().get(key, _prompts().get("kett_bleeding", ""))), 5.0)
	_kett_aid_step(p, delta)
	return not kett_aided


## Kett down (out cold, lying, or on your shoulder) and you within `aid_told_m` of him.
func _kett_near_down(p: Player) -> bool:
	if kett == null or not is_instance_valid(kett) or kett.physiology.can_stand():
		return false
	return (p.carry != null and p.carry.carrying(kett)) \
			or _flat(p.global_position, kett.global_position) < float(data.get("aid_told_m", 8.0))


func _kett_wound() -> StringName:
	return _hands().wound() if kett != null and is_instance_valid(kett) else &""


func _hands() -> WoundAid:
	if kett_hands == null or kett_hands.man != kett:
		kett_hands = WoundAid.new(kett)
	return kett_hands


func _by_kett_wound(p: Player) -> bool:
	if kett == null or not is_instance_valid(kett) or not kett.physiology.alive or kett_aided:
		return false
	return _hands().wound() != &"" and _hands().by_him(p, float(data.get("aid_reach_m", 2.0)))


## E held by his worst outside bleed (past a tap): pressure on it, and in `aid_s` every outside bleed
## bound (Physiology.bind_up), as Joe's. #1980: what your hands do is said ("Pressing on his wound...",
## the bind's line, or that it's inside him and your hands can't stop it).
func _kett_aid_step(p: Player, delta: float) -> void:
	if kett_aided or kett == null or not is_instance_valid(kett) or not kett.physiology.alive:
		return
	match _hands().step(p, delta, float(data.get("aid_reach_m", 2.0)), float(data.get("aid_s", 5.0))):
		&"pressing":
			prompt(String(_prompts().get("kett_pressing", "Pressing on his wound...")), 2.5)
		&"no_help":
			prompt(String(_prompts().get("kett_no_help", "It's still bleeding: your hands aren't stopping it.")), 3.5)
		&"inside":
			prompt(String(_prompts().get("kett_inside", "")), 4.0)
		&"bound":
			bind_kett()


## Before it's ended (#1980: tended at the shack, before the door, nothing on the screen): your hands on
## him whenever he's down and bleeding, not just on the walk to the horses.
func _kett_tend_step(p: Player, delta: float) -> void:
	var down := kett.physiology.alive and (kett.limp or kett.prone) and not kett.rising
	# (Not once he's bound: the bind's own line says "E: take him up", one E prompt at a time, #2010.)
	var by := down and not kett_aided and _hands().wound() != &"" and _hands().by_him(p, float(data.get("aid_reach_m", 2.0))) \
			and (p.carry == null or not p.carry.carrying()) and (kett_brain == null or kett_brain.arrested_by == null)
	# What E does by his wound (#2057, the #2051 playtest: only "E: take him up" was up, so holding E to press on it
	# wasn't to be guessed): both, in the key's hint; the carry's own hint held off while it's up.
	if by:
		kett.set_meta(&"carry_hint", false)
		if p.wounds and p.input_enabled:
			p.wounds.hint(String(_prompts().get("kett_e", "E: tap to take him up, hold to press on his wound")), 0.6)
	elif kett.has_meta(&"carry_hint"):
		kett.remove_meta(&"carry_hint")
	if kett_aided or not down:
		return
	_kett_aid_step(p, delta)


## Every outside bleed of his bound up; the screen says if that's not enough (#1980: he'd still not last
## the ride, bleeding inside).
func bind_kett() -> void:
	var segs := _hands().bind()
	kett_aided = true
	_kett_wont = false
	var enough := not kett_wont_last()
	# (#2083: still bleeding outside is said so, not "bound" as if it's stopped.)
	var still := WoundAid.outside_rate(kett.physiology) > WoundAid.STOPPED_MLS
	prompt(String(_prompts().get(("kett_bound_up_still" if still else "kett_bound_up") if enough else "kett_bound_not_enough", "")), 3.5)
	_note("Kett's wounds bound (%s; he'd last the ride: %s)" % [", ".join(segs.map(func(k: StringName) -> String: return String(k))), enough])


## The ride's seconds on each of you (RideThere does yours the same): bleeds clot or bleed on.
func _run_the_ride(seconds: float) -> void:
	for man: HumanBody in [kett, joe]:
		if man != null and is_instance_valid(man) and man.physiology.alive:
			man.physiology.pass_time(seconds)
	var p := player()
	if p and p.wounds and p.wounds.physiology and p.wounds.physiology.alive:
		p.wounds.physiology.pass_time(seconds)

## The ride back's a card (riding isn't built, #478): the shack to the jail at a walk, the clock on.
func _ride_back() -> void:
	gang_horses_ours(false)
	var jd: Dictionary = data.get("jail", {})
	var bs: Variant = street.get(&"buildings") if street else null
	_jail = (bs as Dictionary).get(String(jd.get("building", "jail"))) if bs is Dictionary else null
	if _jail == null:
		_note("no jail building: the arrest ends at the shack")
		_go(&"after")
		return
	var metres := _flat(shack.global_position, _jail.global_position)
	_ride_s = metres / float(jd.get("mps", 1.8))
	var back := String((data.get("cards", {}) as Dictionary).get("back", "You ride back to Salt Creek."))
	back = ride_card(back, true).replace("%d", str(roundi(_ride_s / 60.0)))
	# (#1874, 6.13) Joe says where he's to be taken, on the ride's card (#1876 makes the walk to the horses).
	if joe.physiology.is_conscious() and not _spoken.has("joe_horses"):
		_say_once(joe, "joe_horses")
		back = "\"%s\"\n\n%s" % [line_preview("joe_horses"), back]
	# (#1987, the #1980 playtest: off your shoulder and on his horse for the ride; you'd carried him 2 km into town.)
	var p := player()
	if p.carry != null and p.carry.carrying(kett):
		p.carry.drop(&"ride")
	# Taken out cold, not bound (#2041): tied on his horse for the ride, bound from here.
	if kett_brain != null and is_instance_valid(kett_brain) and kett_brain.arrested_by == null and kett.physiology.alive:
		kett_brain.arrested_by = p
		kett_brain.follow = kett.physiology.is_conscious() and kett.physiology.can_stand()
		_note("Kett tied on his horse (taken out cold)")
	_run_the_ride(_ride_s)
	if not kett.physiology.alive:
		back += "\n\n" + String(_prompts().get("ride_died", "Kett bled out on the trail."))
		_note("Kett died on the ride (%s)" % kett.physiology.cause_of_death)
	card(back, float(data.get("card_s", 8.0)) * _pace())
	var c := clock()
	if c:
		c.set_time(c.time_of_day + _ride_s / 3600.0)
	p.input_enabled = false
	_go(&"ride")


func _jail_local(xz: Array) -> Vector3:
	var at := _jail.global_transform * Vector3(float(xz[0]), 0.0, float(xz[1]))
	at.y = (hideout.folk.ground(at.x, at.z) if hideout.folk else NoJusticeHideout._ground(at.x, at.z))
	return at


## On Main Street before the jail: you, Kett bound behind you, Joe by you; walk him to its door.
func _at_jail() -> void:
	var jd: Dictionary = data.get("jail", {})
	var p := player()
	var door := _jail_local(jd.get("door", [5.49, -0.6]))
	var at := _jail_local(jd.get("you", [5.49, -7.0]))
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var to := door - at
	p.rotation.y = atan2(-to.x, -to.z)
	var ka := _jail_local(jd.get("kett", [6.6, -8.4]))
	if kett.limp:
		# Down (#1987: set down off your shoulder for the ride): lifted off his horse here, then up if he can
		# stand (his ragdoll moved first: a man getting up isn't moved by his position).
		var along := door - ka
		along.y = 0.0
		along = along.normalized() if along.length() > 0.01 else Vector3.FORWARD
		var rig := Basis(along.cross(Vector3.DOWN).normalized(), along, Vector3.DOWN)  # his head to the door, his front up
		kett.lay_straight(Transform3D(rig, ka + Vector3.UP * 0.15 - along * kett.anatomy.segment_center(&"pelvis").y))
		ValleyFolk.move_body(kett, ka)
		kett.get_up()
	else:
		kett.global_position = ka + Vector3.UP * 0.05
	_let_joe_go()
	if joe_rides() == "":
		var ja := _jail_local(jd.get("joe", [4.1, -8.2]))
		joe.global_position = ja + Vector3.UP * 0.05
		joe.rotation.y = HumanBody.yaw_toward(ja, door)
	elif joe_rides() == "down":
		_joe_to_doctor()  # (#2041: the card left him at the doctor's)
	var down := kett.limp and not kett.physiology.can_stand()
	prompt(String(_prompts().get("jail_carry" if down else "jail", "")), 6.0)
	_go(&"jail")


func _jail_step(p: Player) -> void:
	var jd: Dictionary = data.get("jail", {})
	# (#1874, 6.14) Kett as you come in; a townsman's word if you're slow to the door.
	if not _spoken.has("jail_where") and state_t > float(jd.get("kett_where_s", 1.5)) * _pace():
		_say_once(kett, "jail_where")
	var door_at := _jail_local(jd.get("door", [5.49, -0.6]))
	if again("jail", _flat(p.global_position, door_at) > float(jd.get("near_m", 3.0))) != "":
		var tm := _townsman_near(p)
		if tm != null:
			_say_again(tm, "jail_again")
	if not _spoken.has("back_kett") and state_t > float(jd.get("kett_says_s", 4.0)) * _pace():
		_say_once(kett, "back_kett")
	if not _spoken.has("back_joe_kett") and state_t > float(jd.get("joe_says_s", 11.0)) * _pace():
		_say_once(joe, "back_joe_kett")
	var door := _jail_local(jd.get("door", [5.49, -0.6]))
	var near := float(jd.get("near_m", 3.0))
	# He's locked up once he's at the door himself (#2000: locked in while he stood 1.8 m behind you, never walked
	# in): on his feet, you at the door, he's walked on to it (you hold it for him); down, you carry him to it.
	var at_door := _flat(p.global_position, door) < near
	var carried := p.carry != null and p.carry.carrying(kett)
	var walks := kett.physiology.can_stand() and not PlayerCarry.is_down(kett) and not carried
	if walks and at_door and kett_brain != null and kett_brain.arrested_by == p:
		kett_brain.follow = false  # (his own following stops short of you: he's walked in)
		_kett_walked_in = true
		kett.set_pose(&"hands_bound")
		kett.walk_to(door, float(jd.get("kett_in_mps", 1.0)), get_physics_process_delta_time())
	elif _kett_walked_in and not at_door and kett_brain != null:
		kett_brain.follow = true  # (you walked off from the door: he follows you again)
		_kett_walked_in = false
	var kett_at := PlayerCarry.collar(kett) if kett.limp else kett.global_position  # (a limp man's root stays where he fell)
	var kett_there := _flat(kett_at, door) < float(jd.get("kett_door_m", 1.0)) and (walks or carried)
	# Locked up on your E (#2113, the #2094 playtest: "You lock Kett in a cell." and "It's over" before any E, with
	# "E: open the door" up): at the door with him there, the hint says what E does; the cell's yours to close.
	var lock_e := bool(jd.get("lock_needs_e", true)) and walks  # (carried in, E puts him down: that locks him up as before)
	if at_door and kett_there and lock_e and not _lock_told:
		_lock_told = true
		prompt(String(_prompts().get("jail_lock", "E: take Kett in and lock him in a cell.")), 6.0)
	if at_door and kett_there and (not lock_e or Input.is_action_just_pressed(&"interact")):
		card(String((data.get("cards", {}) as Dictionary).get("jailed", "You lock Kett in a cell.")), 4.0 * _pace())
		fact("nojustice.jail", "in")
		prompt(String(_prompts().get("jailed", "")), 8.0)
		# (#2007: carried in, he was still on your shoulder as he was moved to his cell, his ragdoll yanked after its held
		# belly: his skull crushed and the ending turned to "outside". Off your shoulder first; down, his parts held
		# still for the move: he's out of sight, the stand-in.)
		if carried:
			p.carry.drop(&"jail")
		if kett.limp:
			for v: Variant in kett.parts.values():
				var rb := v as RigidBody3D
				if rb != null:
					rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
					rb.freeze = true
		kett.visible = false  # (in his cell: the stand-in)
		var cell := _jail_local([8.9, 16.0])
		kett.global_position = cell + Vector3.UP * 0.7
		if kett.limp:
			ValleyFolk.move_body(kett, cell)  # (his parts, moved with his root by its jump from where he fell: to it)
		if kett_brain != null:
			kett_brain.follow = false  # (#1876's playtest: locked up, he still walked after you outside its wall)
		_go(&"after")


var _lock_told := false


## Kett's being walked on to the jail's door by the mission (you at it), not following you (`_jail_step`).
var _kett_walked_in := false


## A townsman by you, up and able to talk (the folk's; not Joe or Kett), or null.
func _townsman_near(p: Player) -> HumanBody:
	var folk := hideout.folk if hideout else null
	if folk == null:
		return null
	var best: HumanBody = null
	var best_d := float(data.get("townsman_m", 14.0))
	for m: Variant in folk.people.values():
		if not m is HumanBody or not is_instance_valid(m) or m == joe or m == kett:
			continue
		var h := m as HumanBody
		if not h.physiology.alive or not h.physiology.can_speak() or h.limp:
			continue
		var d := _flat(h.global_position, p.global_position)
		if d < best_d:
			best = h
			best_d = d
	return best


# --- The close: every ending seen through (#1848) -----------------------------------------------

## The ending's entry in `endings` (outside split by whose ball: `outside_yours`).
func _ending_entry() -> Dictionary:
	var ed: Dictionary = data.get("endings", {})
	var key := ending
	if ending == OUTSIDE and killer() == player() and ed.has("outside_yours"):
		key = "outside_yours"
	return ed.get(key, {})


## After the ending's quiet: Joe's lines at the shack (each once; the murder's though he didn't see it
## fired: he sees the man now), then the ride home (the arrest's already in town).
func _close() -> void:
	_closing = (_ending_entry().get("before", []) as Array).duplicate()
	_next_t = t
	joe_brain.give_way = true
	_go(&"closing")


func _closing_step(p: Player, delta: float) -> void:
	if joe.physiology.is_conscious() and not joe.limp:
		joe_brain.turn_toward(p.camera.global_position, delta)
	if t < _next_t or _carry_hold(p, delta):
		return
	while not _closing.is_empty():
		var beat := String(_closing.pop_front())
		if _spoken.has(beat) or beat == "mine" and hideout and hideout._spoken.has("mine"):
			continue
		if not joe.physiology.is_conscious():
			continue
		_say_once(joe, beat)
		_next_t = t + _gap(line_preview(beat))
		return
	if ending == ARREST or _jail_building() == null:
		_closed()
		return
	# The ride home: a card (riding isn't built, #478), the clock on by it.
	var e := _ending_entry()
	var metres := _flat(shack.global_position, _jail.global_position)
	var secs := metres / float((data.get("jail", {}) as Dictionary).get("mps", 1.8))
	var c := clock()
	if c:
		c.set_time(c.time_of_day + secs / 3600.0)
	card(ride_card(String(e.get("card", "You ride back to Salt Creek. %d minutes.")), false).replace("%d", str(roundi(secs / 60.0))), float(data.get("card_s", 8.0)) * _pace())
	p.input_enabled = false
	_go(&"home")


## How Joe rides home: "" (on his horse, up), "down" (out cold, or he can't stand: across his saddle), "dead".
func joe_rides() -> String:
	if not joe.physiology.alive:
		return "dead"
	if not joe.physiology.is_conscious() or not joe.physiology.can_stand() or joe_down() and not joe_may_come():
		return "down"
	return ""


## The ride's card as it is for Joe (#2041, the #2027 playtest: "You ride back to Salt Creek, Joe behind you." with
## Joe out cold with nine wounds, then lying in the street at your feet): `card` as written while he rides; else
## `ride_joe`'s line for the arrest (Kett with you) or the rest.
func ride_card(card_text: String, arrest: bool) -> String:
	var how := joe_rides()
	var rj: Dictionary = data.get("ride_joe", {})
	if how == "" and arrest and player() != null and not joe_with_you(player()):
		# (#2083, the #2065 playtest: "between you and Joe" with Joe 24 m off in the shack.)
		return String(rj.get("arrest_behind", card_text))
	if how == "":
		return card_text
	var text := String(rj.get(("arrest_" if arrest else "") + how, card_text))
	return text.replace("{how}", "out cold" if not joe.physiology.is_conscious() else "his legs gone")


## Down on the ride home (`joe_rides`): on the doctor's cot (the sick room's, SheriffDies.room_cot), not in the street.
func _joe_to_doctor() -> bool:
	var bs: Variant = street.get(&"buildings") if street else null
	var doc: Node3D = (bs as Dictionary).get("doctor") if bs is Dictionary else null
	if doc == null:
		return false
	var sd: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://config/moments/sheriff_dies.json"))
	var cot := SheriffDies.room_cot(doc, street, sd if sd is Dictionary else {})
	if cot == null:
		return false
	if joe.limp:
		# His ragdoll laid straight along the mattress, his head at its pillow (-z), as Kett's at the jail.
		var top := float((((cot.definition.get("seat", {}) as Dictionary).get("at", [0, 0.55, 0])) as Array)[1])
		var b := PropKit.bounds(cot.definition)
		var head := cot.global_transform * Vector3(0.0, top, b.position.z)
		var foot := cot.global_transform * Vector3(0.0, top, b.end.z)
		var along := head - foot
		along.y = 0.0
		along = along.normalized()
		joe.lay_straight(Transform3D(Basis(along.cross(Vector3.DOWN).normalized(), along, Vector3.DOWN), foot))
		ValleyFolk.move_body(joe, (head + foot) * 0.5)
	else:
		SheriffDies.lay_on(joe, cot)
	_note("Joe on the doctor's cot")
	return true


func _jail_building() -> Node3D:
	if _jail == null:
		var bs: Variant = street.get(&"buildings") if street else null
		_jail = (bs as Dictionary).get(String((data.get("jail", {}) as Dictionary).get("building", "jail"))) if bs is Dictionary else null
	return _jail


## In town after the card: you on Main Street before the jail; Joe by you, or gone home (`joe_home`:
## the murder, back.murder_home).
func _at_home() -> void:
	var jd: Dictionary = data.get("jail", {})
	var p := player()
	if p.carry != null and p.carry.carrying():
		p.carry.drop(&"ride")  # (never into town with a man on you: `_carry_hold` keeps the card till he's down)
	var door := _jail_local(jd.get("door", [5.49, -0.6]))
	var at := _jail_local(jd.get("you", [5.49, -7.0]))
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO
	var to := door - at
	p.rotation.y = atan2(-to.x, -to.z) + PI  # (your back to the jail: the street before you)
	_let_joe_go()
	# Hurt, you ride in to the doctor's card too (#2113, the #2094 playtest: a pelvis wound, rode back, no card).
	if p.wounds != null and p.wounds.doctor_sees_you() != "":
		_note("the doctor saw to you on the ride in")
	if joe_rides() == "down" and _joe_to_doctor():
		pass
	elif joe_rides() == "dead":
		pass  # (left where he lies)
	elif bool(_ending_entry().get("joe_home", false)):
		_note("Joe gone home to the camp")
		joe.visible = false
		joe.process_mode = Node.PROCESS_MODE_DISABLED
		joe.global_position = _jail_local([-40.0, -60.0]) + Vector3.DOWN * 30.0
	elif joe.physiology.alive:
		if joe.limp:
			joe.get_up()
		var ja := _jail_local(jd.get("joe", [4.1, -8.2]))
		joe.global_position = ja + Vector3.UP * 0.05
		joe.rotation.y = HumanBody.yaw_toward(ja, p.global_position)
	_closing = (_ending_entry().get("in_town", []) as Array).duplicate()
	_next_t = t + float(data.get("gap_min_s", 2.2)) * _pace()
	_go(&"in_town")


func _in_town_step(p: Player, _delta: float) -> void:
	if t < _next_t:
		return
	while not _closing.is_empty():
		var beat := String(_closing.pop_front())
		if _spoken.has(beat) or not joe.visible or not joe.physiology.is_conscious():
			continue
		_say_once(joe, beat)
		_next_t = t + _gap(line_preview(beat))
		return
	_closed()


## The act's last word: what's next on the screen (the ending's `next`; #1847's notebook takes it from
## `nojustice.ending` too), Joe his own man, and the act done.
func _closed() -> void:
	if closed:
		return
	closed = true
	fact("nojustice.over", true)
	var nx := String(_ending_entry().get("next", _prompts().get("next", "")))
	var jw := String((data.get("ride_joe", {}) as Dictionary).get("next_" + joe_rides(), "")) if joe_rides() != "" else ""
	if nx != "" and jw != "":
		nx += " " + jw
	if nx != "":
		prompt(nx, 10.0)
	_release_joe()
	_part_with_joe()
	_finish(StringName(ending))


## It's over: Joe's his own man and no longer rides with you (#1953: the hideout's horse said "Not
## without Joe: he's not up with you yet." after he'd gone home, and you were stranded 2 km out).
func _part_with_joe() -> void:
	if joe_brain != null and is_instance_valid(joe_brain):
		joe_brain.leader = null
		joe_brain.wait_at = Vector3.INF


# --- Lines --------------------------------------------------------------------------------------

func line_preview(beat: String) -> String:
	var by: Variant = (data.get("lines", {}) as Dictionary).get(beat, {})
	var l: Variant = (by as Dictionary).get("any", "") if by is Dictionary else by
	return String(l[0]) if l is Array and not (l as Array).is_empty() else String(l)


func _say_once(man: HumanBody, beat: String) -> void:
	if _spoken.has(beat):
		return
	_say_again(man, beat)


## The lines a beat is said from for `man` (#2011, the screen-truth playtest: "Stay out! I got a gun! I'll use
## it!" from a Kett with no gun, then "I ain't heeled"): his barred bluff only with a gun in his hand, else
## `<beat>_unarmed`, the words true to him.
func line_beat(man: HumanBody, beat: String) -> String:
	# "Hell, they're dead, ain't they": only with his men dead; with any left, the words for that (#2080).
	if beat == "not_only" and not crew_dead() and (data.get("lines", {}) as Dictionary).has("not_only_alive"):
		return "not_only_alive"
	if man == kett and kett != null and is_instance_valid(kett) and kett.held_gun == null \
			and (data.get("lines", {}) as Dictionary).has(beat + "_unarmed"):
		return beat + "_unarmed"
	return beat


## Kett's men all dead (#2080, his "they're dead, ain't they"): the hideout's crew as they are now, else its
## tally (`nojustice.crew`: nobody down, quit or fled).
func crew_dead() -> bool:
	if hideout != null and is_instance_valid(hideout) and not hideout.crew.is_empty():
		for g: Dictionary in hideout.crew:
			var m: Variant = g.get("man")
			if m is HumanBody and is_instance_valid(m) and (m as HumanBody).physiology.alive:
				return false
		return true
	var c: Variant = StoryState.get_fact("nojustice.crew", {})
	return c is Dictionary and int((c as Dictionary).get("dead", 0)) > 0 \
			and int((c as Dictionary).get("down", 0)) + int((c as Dictionary).get("quit", 0)) + int((c as Dictionary).get("fled", 0)) == 0


## Speech's `crew_dead` (a line true only with the crew dead, or not).
func speech_crew_dead(want: Variant, _speaker: Node, _opts: Dictionary) -> bool:
	return crew_dead() == bool(want)


## Who a beat is said to, for its `to` need (#2080): Joe's "Look at me" is at Kett.
const TO_KETT := ["knife"]


## Said again (the beat's next line, the last kept).
func _say_again(man: HumanBody, beat: String) -> void:
	_spoken[beat] = t
	var text := line(line_beat(man, beat))
	if text == "" or man == null or not is_instance_valid(man) or not man.physiology.is_conscious():
		return
	if not speak(man, text, kett if beat in TO_KETT else null):
		_note("%s (not said: %s): %s" % [man.person_id, Speech.refused[-1].why if not Speech.refused.is_empty() else "?", text])
		return
	_note("%s: %s" % [man.person_id, text])


func _gap(text: String) -> float:
	return maxf(float(data.get("gap_min_s", 2.2)), float(text.length()) / float(data.get("cps", 13.0)) + 0.8) * _pace()


func _pace() -> float:
	return clampf(float(opts.get("pace", 1.0)), 0.05, 4.0)


func result() -> Dictionary:
	var r := {"moment": String(moment_name), "state": String(state), "t": snappedf(t, 0.01), "done": done,
			"ending": ending, "answer": answer, "forced_by": forced_by, "kicks": kicks, "kicked": snappedf(kicked, 0.01), "kicked_j": snappedf(kicked_j, 1.0),
			"door_open": door_open() if shack else false, "barred": barred() if shack else false, "stabs": stabs,
			"shot_him": shot_him, "joe_saw": joe_saw, "knife": knife != null}
	var p := player()
	if p and kett and is_instance_valid(kett):
		r["kett"] = {"alive": kett.physiology.alive, "conscious": kett.physiology.is_conscious(), "limp": kett.limp,
				"pose": String(kett.pose), "in_shack": hideout.in_shack(kett.global_position) if hideout else false,
				"brain": "" if kett_brain == null else String(OutlawBrain.Mood.keys()[kett_brain.mood]),
				"to_you_m": snappedf(_flat(kett.global_position, p.global_position), 0.1)}
	if p and joe and is_instance_valid(joe):
		r["joe"] = {"held": joe_brain.held, "to_kett_m": snappedf(_flat(joe.global_position, kett.global_position), 0.1) if kett else -1.0,
				"to_you_m": snappedf(_flat(joe.global_position, p.global_position), 0.1)}
		if shack:
			# Where he is in the shack's space (x along its front, z in from the door) and on his way (#1041).
			var l := shack.global_transform.affine_inverse() * joe.global_position
			r["joe"]["in_shack_at"] = [snappedf(l.x, 0.01), snappedf(l.z, 0.01)]
			r["joe"]["in_shack"] = hideout.in_shack(joe.global_position) if hideout else false
			r["joe"]["way"] = _joe_way.size()
			if kett:
				var k := shack.global_transform.affine_inverse() * kett.global_position
				r["kett"]["in_shack_at"] = [snappedf(k.x, 0.01), snappedf(k.z, 0.01)]
	r["story"] = StoryState.to_dict().facts
	r["timeline"] = timeline.slice(-16)
	return r


## Take back what it made, and the hideout it set up (the bridge, the tests).
func reset() -> void:
	_put_knife_away()
	if kett_brain and is_instance_valid(kett_brain):
		kett_brain.queue_free()
	if hideout and is_instance_valid(hideout) and (_made.has(hideout) or opts.get("hideout") == hideout):
		hideout.reset()
	for n: Node in _made:
		if is_instance_valid(n) and n != hideout:
			n.queue_free()
	var p := player()
	if p:
		p.input_enabled = true
	queue_free()
