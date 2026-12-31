class_name Burial
extends Funeral
## A dead townsman's burial (#1747; data config/moments/burial.json): the sheriff's funeral (Funeral)
## made general. A day or two after the undertaker took him in (BodyStages: `burial.days_after`), from
## `burial.hours`, his coffin is fetched from the shop by the undertaker and his help and carried up to
## his plot in the cemetery; the mourners his card gives (`docs/story/people.json`: his family and friends,
## who liked him, whoever has a word for him) walk up with the preacher; the old words, the box lowered,
## the lines his card has for him (`if_dies.lines`, each by the man who says it, if he's there), Amen, and
## the town goes back to work. A stranger or an outlaw gets the shared card's lines (`nobody_knew`): nobody
## knew him. It plays whether you're there or not: burial.<dead> = attended, distance or missed, and once
## the grave's filled (you off the hill) BodyStages has him buried, his marker at its head.
##
## What's the sheriff's alone (the widow, the Baron's offer, the words to you) isn't here: only the
## gathering, the carry, the lowering, the leaving and the filling are Funeral's.

var dead := ""
var stages: BodyStages


func begin() -> void:
	folk = street.get_tree().get_first_node_in_group(&"valley_folk") as ValleyFolk if street else null
	dead = String(opts.get("dead", ""))
	stages = folk.stages if folk else null
	if folk == null or stages == null or dead == "":
		_note("no folk or nobody to bury")
		_finish(&"no_town")
		return
	grave = stages._grave_at(dead)
	_cast()
	_add_ways()
	_make_place()
	if filled != null:
		for c: Node in filled.get_children():
			c.queue_free()  # (his mound and marker are BodyStages': `_mound`)
	if opts.get("over", false):
		_buried_unseen()
		return
	stages.to_carried(dead)
	Events.shot_fired.connect(_on_shot)
	_gather()
	_go(&"gather")


## (The grave dug before the town's up is the sheriff's, #1879.)
func _digs_ahead() -> bool:
	return false


## Past its hours (the clock jumped on): he's in the ground, nobody there to see it.
func _buried_unseen() -> void:
	if carry:
		carry.put_down(street, _day(), _hour())
		coffin = carry.coffin
	outcome = MISSED
	fact("burial.%s" % dead, MISSED)
	stages.to_buried(dead)
	_fill()
	_finish(&"done")


# --- Who comes, and what's said: from his card -------------------------------------------------

## Alive and in the folk's book with a day of his own (not an act's man), and not the dead man.
func _can_come(id: String) -> bool:
	if id == dead or id == "":
		return false
	var p := folk._person(StringName(id))
	if p.is_empty() or p.has("act") or not p.has("day"):
		return false
	return not folk.state.get(StringName(id), &"out") in [&"dead", &"buried"]


## The mourners, speakers and lines, made from his card into this burial's data.
func _cast() -> void:
	var c := BodyStages.card(dead)
	var id_card := c.get("if_dies", {}) as Dictionary
	var mourners: Array = []
	var spots: Array = (data.get("spots", []) as Array).duplicate()
	var want: Array = []
	var preacher := String(data.get("preacher", "churchman"))
	var und := String(data.get("undertaker", "undertaker"))
	# The card's lines: his own, else the shared card's for one nobody knew (a stranger, a rider, an outlaw).
	var lines_in: Array = id_card.get("lines", [])
	var shared := String(id_card.get("card", ""))
	var nobody := lines_in.is_empty() or shared != ""
	if nobody:
		var nk: Dictionary = BodyStages.cards().get("nobody_knew", {})
		lines_in = nk.get(shared if nk.has(shared) else "stranger", [])
	for l: Variant in lines_in:
		if l is Dictionary:
			want.append(String(l.get("by", "")))
	# Then those who were his: family, friends, who liked him (not for one nobody knew).
	if not nobody:
		for e: Variant in c.get("ties", []):
			if e is Dictionary and String(e.get("kind", "")) in ["family", "friend"]:
				want.append(String(e.id))
		for e: Variant in c.get("likes", []):
			if e is Dictionary:
				want.append(String(e.id))
		for pid: String in BodyStages.cards().get("people", {}):
			if BodyStages.regard_of(StringName(pid), dead) == "fond":
				want.append(pid)
	var bearer2 := ""
	for b: Variant in data.get("bearers_from", ["townsman"]):
		if _can_come(String(b)) and String(b) != und:
			bearer2 = String(b)
			break
	data["bearers"] = [und, bearer2]
	var taken := {}
	mourners.append({"id": preacher, "how": "day", "spot": data.get("preacher_spot", [2.3, 0.0]), "stays": true, "pose": "stand"})
	taken[preacher] = true
	mourners.append({"id": und, "how": "day", "spot": data.get("undertaker_spot", [-3.4, 0.5])})
	taken[und] = true
	if bearer2 != "":
		mourners.append({"id": bearer2, "how": "day", "spot": spots.pop_front() if not spots.is_empty() else [1.7, 2.5]})
		taken[bearer2] = true
	var most := int(data.get("most", 7))
	var kin := 0
	for id: String in want:
		if taken.has(id) or not _can_come(id) or spots.is_empty() or mourners.size() >= most:
			continue
		if not stages.knows(StringName(id), dead):
			continue  # (#1991: a mourner only mourns a death he knows of)
		taken[id] = true
		var m := {"id": id, "how": "day", "spot": spots.pop_front()}
		if kin == 0 and not nobody:
			m["stays"] = true  # (the first of his own stays by him a while)
		kin += 1
		mourners.append(m)
	data["mourners"] = mourners
	# The beats: the old words, the box down, then his card's lines from those here, Amen.
	var speakers: Dictionary = {"prayer": preacher, "commit": preacher, "amen": preacher}
	var lines: Dictionary = data.get("lines", {})
	var beats: Array = [["say", "prayer"], ["do", "lower"], ["say", "commit"], ["do", "lowered"]]
	var k := 0
	var nm := stages.name_of(dead)
	for l: Variant in lines_in:
		if not l is Dictionary:
			continue
		var by := String(l.get("by", ""))
		if not taken.has(by):
			continue
		var key := "card_%d" % k
		k += 1
		speakers[key] = by
		lines[key] = {"any": [String(l.get("words", "")).replace("{name}", nm)]}
		beats.append(["say", key])
	beats.append_array([["say", "amen"], ["do", "tally"], ["do", "to_grave"], ["do", "end"]])
	data["speakers"] = speakers
	data["lines"] = lines
	# (#2078) Every word over him is said only by a man who knows he's dead: the preacher, the undertaker and his
	# help (it's their work: told), each mourner by the town's news (BodyStages.knows), checked again as he says it.
	var needs: Dictionary = (data.get("needs", {}) as Dictionary).duplicate()
	for beat: Variant in speakers:
		needs[String(beat)] = {"knows": "dead." + dead}
	data["needs"] = needs
	Speech.tell([preacher, und] + ([bearer2] if bearer2 != "" else []), ["dead." + dead])
	_beats_of = beats
	_note("mourners: %s" % [mourners.map(func(m: Dictionary) -> String: return String(m.id))])


var _beats_of: Array = []


## (#1994) His bearers first off any call: the undertaker held `called` by his stage work in the shop on
## the burial's day never came (a called man isn't gathered), and nobody carried the box. The burial
## outranks the work (it waits for him after, an act having him). Not off the shop's own carry.
func _gather() -> void:
	for id: String in data.get("bearers", []):
		var sid := StringName(id)
		if id == "" or folk.state.get(sid) != &"called":
			continue
		var m := folk.folk_man(sid)
		if stages.carry != null and m != null and (stages.carry.lead == m or stages.carry.help == m):
			continue
		if not stages.work.is_empty() and stages.work.get("man") == m:
			stages._work_over()
		folk.roster.call_over(sid)
	super._gather()


func _service_beats() -> Array:
	return _beats_of


## His coffin from the shop (CoffinStock's claim for him, a made one if the showroom's gone): the bearers
## fetch it at the shop's door. Null where there's no shop (a plain box stands by the grave).
func _carry_for() -> CoffinCarry:
	var shop := CoffinStock.shop(street.get_tree())
	if shop == null or CoffinStock.claim(dead, _day(), _hour()) == "":
		return null
	if CoffinStock.prop(shop, CoffinStock.coffin_of(dead)) == null:
		return null
	var c := CoffinCarry.new()
	c.folk = folk
	c.shop = shop
	c.dead = dead
	var b: Array = data.get("bearers", ["undertaker", ""])
	c.door = _door_of(StringName(b[0]), grave)
	c.near = spot(data.get("carry_to", [2.0, 1.0]), 0.05)
	c.rest = Transform3D(Basis.IDENTITY, spot([0.0, 0.0], 0.06))
	return c


## The fact, once: by where you stood; and who came, in his grave's record.
func _tally() -> void:
	if outcome != "":
		return
	_counting = false
	var need := float(data.get("attend_s", 5.0)) * _pace()
	outcome = ATTENDED if near_s >= need else (DISTANCE if near_s + far_s >= need else MISSED)
	fact("burial.%s" % dead, outcome)
	var g := BodyStages.grave(dead)
	g["mourners"] = men.keys().map(func(id: StringName) -> String: return String(id))
	StoryState.set_fact("grave.%s" % dead, g, _day(), _hour())
	if broken:
		fact("burial_broken.%s" % dead, true)


## Filled: he's buried (his mound and marker, BodyStages').
func _fill() -> void:
	super._fill()
	if stages != null:
		stages.to_buried(dead)


func result() -> Dictionary:
	var r := super.result()
	r["dead"] = dead
	return r


func reset() -> void:
	if folk and is_instance_valid(folk) and folk.burial == self:
		folk.burial = null
	super.reset()
