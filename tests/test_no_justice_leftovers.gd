extends TestCase
## No Justice's leftovers from the 2026-12-15 playtest (#1957, docs/playtests/2026-12-15-no-justice-after.md):
## the hideout's "quiet out here" only once no man's still fighting; "Joe's down" only when he's down
## for your aid; Kett's wounds run on over the ride, and the screen says so (and E binds him) if he'd
## bleed out on it; the jail's back yard has a way out.

var holder: Node
var valley: ValleyWorld
var shown: Array = []


func _on_shown(text: String) -> void:
	shown.append(text)


func _shown_has(part: String) -> bool:
	return shown.any(func(x: String) -> bool: return x.contains(part))


func before_each() -> void:
	StoryState.clear()
	shown.clear()


func after_each() -> void:
	StoryState.clear()
	var p := _player()
	if p:
		p.input_enabled = true
	if p and p.wounds and p.wounds.shown.is_connected(_on_shown):
		p.wounds.shown.disconnect(_on_shown)
	if holder != null and is_instance_valid(holder):
		holder.queue_free()
		holder = null
		await physics_frames(3)


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func _put(at: Vector3) -> void:
	var p := _player()
	p.global_position = at + Vector3.UP * 0.1
	p.velocity = Vector3.ZERO


func _valley() -> void:
	holder = Node.new()
	holder.name = "Main"
	add_child(holder)
	valley = load("res://scenes/valley.tscn").instantiate()
	holder.add_child(valley)
	await physics_frames(5)
	var pl := _player()
	if pl and pl.wounds and not pl.wounds.shown.is_connected(_on_shown):
		pl.wounds.shown.connect(_on_shown)


func _start(act: StringName, opts := {}) -> Act:
	await _valley()
	var o := {"set_up": true, "pace": 0.25, "no_next": true}
	o.merge(opts, true)
	var m := Moment.start_named(act, valley, null, o) as Act
	check(m != null and not m.done, "it starts (%s)" % (m.result() if m else {}))
	return m


## #1957 2: a man who fired lately with a gun in his hand isn't out of it, though he's down (knocked
## off his feet: limp, his brain's DOWN); nor one getting back up. Past `fought_s` without a shot, the
## old rules (down with no fight in him: out).
func test_a_man_still_shooting_isnt_out() -> void:
	var m := await _start(&"no_justice_hideout", {"arrive": true}) as NoJusticeHideout
	if m == null:
		return
	await physics_frames(10)
	var g: Dictionary = m.crew[0]
	var man := g.man as HumanBody
	if man.held_gun == null:
		man.draw_gun()
		await physics_frames(2)
	check(man.held_gun != null, "he's a gun")
	m._on_shot(man.global_position, Vector3.FORWARD, man)
	man.go_limp()
	await physics_frames(3)
	check(man.limp, "down off his feet")
	check(not m.is_out(g), "fired %.1f s ago with his gun: still in it" % (m.t - float(m._shot_at[man.get_instance_id()])))
	m._shot_at[man.get_instance_id()] = m.t - float(m.data.get("fought_s", 12.0)) - 1.0
	check(m.is_out(g), "no shot for over fought_s, down: out of it (mood %s)" % (g.brain as OutlawBrain).mood)
	man.rising = true
	check(not m.is_out(g), "getting back up: in it")
	man.rising = false


## #1957 3: "Joe's down" only when he's down for your aid: down `aid_told_after_s` running, and not
## knocked off his feet unhurt (rise_ok: he's getting up).
func test_joe_down_only_when_down_for_aid() -> void:
	var m := await _start(&"no_justice_cabin") as NoJusticeCabin
	if m == null:
		return
	check(not m.joe_down_for_aid(), "Joe up: not down")
	m.joe.go_limp()
	m.joe.rise_ok = true
	await physics_frames(2)
	m._joe_down_s = 5.0
	check(m.joe_down() and not m.joe_down_for_aid(), "knocked off his feet, unhurt: not down for aid")
	m.joe.rise_ok = false
	m.joe.physiology.break_bone(&"femur_r")
	m._joe_down_s = 0.5
	check(not m.joe_down_for_aid(), "half a second down: not yet")
	m._joe_down_s = float(m.data.get("aid_told_after_s", 2.5)) + 0.1
	check(m.joe_down_for_aid(), "down for good, a moment on: down for aid")


## #1957 5: Kett bleeding his life away at the horses: the screen says so and holds the ride; E held
## by his wound binds him and he lasts to town. Unbound, the ride's seconds run on him and he dies on it.
func test_kett_bleeding_holds_the_ride_till_bound() -> void:
	var m := await _start(&"no_justice_cabin") as NoJusticeCabin
	if m == null:
		return
	var p := _player()
	check(m._ride_seconds() > 60.0, "a ride of minutes (%.0f s)" % m._ride_seconds())
	check(not m.kett_wont_last(), "unhurt, he lasts")
	m.kett.physiology._add_bleed(&"femoral_artery_r", &"thigh_r", 8.0, &"artery")
	check(m.kett_wont_last(), "a cut femoral at 8 ml/s: he'd bleed out on the ride")
	check(m.kett.physiology.alive, "the check ran on a copy, not him")
	check(m._kett_holds_the_ride(p, 1.0 / 60.0), "the ride's held")
	check(_shown_has("He'll not live to town"), "the screen says so (%s)" % [shown.slice(-3)])
	check(m.state != &"horses" or m.claims_use(p) == m._by_kett_wound(p), "E's his aid by his wound")
	m.bind_kett()
	check(m.kett_aided and not m.kett_wont_last(), "bound: he lasts (%.2f ml/s)" % m.kett.physiology.total_bleed_rate())
	check(not m._kett_holds_the_ride(p, 1.0 / 60.0), "the ride goes")
	check(_shown_has("He'll last to town"), "and the screen says so")


func test_the_ride_runs_his_wounds_on() -> void:
	var m := await _start(&"no_justice_cabin") as NoJusticeCabin
	if m == null:
		return
	m.kett.physiology._add_bleed(&"femoral_artery_r", &"thigh_r", 8.0, &"artery")
	var before := m.kett.physiology.blood_ml
	m._run_the_ride(m._ride_seconds())
	check(not m.kett.physiology.alive, "unbound, he died on the ride (%.0f -> %.0f ml)" % [before, m.kett.physiology.blood_ml])
	check(m.joe.physiology.alive, "Joe, unhurt, lives")


## #1957 4: the doctor's word follows the worst wound: a holed lung is said, not only the splint.
func test_the_doctor_says_the_worst() -> void:
	await _valley()
	var w := _player().wounds
	w.physiology.lung_damage[&"lung_r"] = 0.0
	w.physiology.break_bone(&"femur_r")
	check(w._worst_for_doctor().contains("lung"), "the lung's the worst (%s)" % w._worst_for_doctor())


## #1957 1: the jail's walled yard has its gates in the places: from the corner the playtest was caught
## in (19.5, 11.2), the way to the street goes out by a gate, and walked it gets there.
func test_the_jail_yard_has_a_way_out() -> void:
	await _valley()
	var places := valley.markers.places
	check(places.has(&"jail_yard") and places.has(&"jail_gate0_out") and places.has(&"jail_gate0_in"), "the yard and its gates are places")
	var p := _player()
	_put(Vector3(19.5, NoJusticeHideout._ground(19.5, 11.2), 11.2))
	await physics_frames(5)
	var to := Vector3(26.7, p.global_position.y, 8.1)
	var way := places.route_to_point(World.space(p), p.global_position, to, [p.get_rid()])
	check(way.size() >= 2, "a way out (%s)" % [way])
	var by_gate := way.any(func(v: Vector3) -> bool: return v.distance_to(places.at(&"jail_gate0_out")) < 0.5 \
			or places.has(&"jail_gate1_out") and v.distance_to(places.at(&"jail_gate1_out")) < 0.5)
	check(by_gate, "by a gate (%s)" % [way])


## Taken and dead before the cell (the leftovers' playtest: he bled out at the horses, nothing said):
## the screen says so and it ends as `outside`.
func test_kett_dead_after_the_bind_ends_and_is_said() -> void:
	var m := await _start(&"no_justice_cabin") as NoJusticeCabin
	if m == null:
		return
	m.ending = NoJusticeCabin.ARREST
	m.state = &"horses"
	m.kett.physiology._die(&"blood_loss")
	await physics_frames(5)
	check(_shown_has("bled out before you got him to a cell"), "said (%s)" % [shown.slice(-3)])
	check_eq(StoryState.get_fact("nojustice.ending"), NoJusticeCabin.OUTSIDE, "the ending")
