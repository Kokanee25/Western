extends TestCase
## Body builds and carried loads (#1697): one walk baked per build (tools/mocap/mocap_build.gd) comes
## out with a heavy man's stance wider and his double support longer than a thin man's, his feet still
## held, on the floor and in balance; each card picks its build and a man plays his build's version of
## a clip; a carried load (LoadLean) leans him the way physics says and shortens his steps.

const MocapClean := preload("res://tools/mocap/mocap_clean.gd")
const MocapBuild := preload("res://tools/mocap/mocap_build.gd")


func test_heavy_walk_wider_and_longer_on_both_feet() -> void:
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/animations/walk_old.json"))
	var mb = MocapBuild.new()
	var clean: Dictionary = mb.mc.clean(raw).clip
	var c0: Dictionary = mb.mc.read(clean)
	var base: Dictionary = mb.mc.measure(c0, mb.mc.contacts(c0, mb.mc.poses(c0)))
	var g := {}
	for b: String in ["thin", "heavy"]:
		var res: Dictionary = mb.bake(clean, b)
		g[b] = res.gait
		var a: Dictionary = res.report.after
		check(a.slide_m < 0.05, "%s: his standing feet hold (%.3f m of slide)" % [b, a.slide_m])
		check(a.under_floor_m < 0.003, "%s: no sole under the floor (%.3f m)" % [b, a.under_floor_m])
		check(int(a.off_balance_frames) <= int(base.off_balance_frames),
			"%s: in balance as the clean take (%d frames off, %d)" % [b, a.off_balance_frames, base.off_balance_frames])
		check((res.clip as Dictionary).get("build", "") == b, "%s: the clip says its build" % b)
	check(g.heavy.stance_width_m > g.thin.stance_width_m + 0.03,
		"the heavy man stands wider (%.3f m against %.3f)" % [g.heavy.stance_width_m, g.thin.stance_width_m])
	check(g.heavy.double_support > g.thin.double_support + 0.02,
		"the heavy man is longer on both feet (%.2f against %.2f)" % [g.heavy.double_support, g.thin.double_support])
	check(g.heavy.length_s > g.thin.length_s, "the heavy man is slower through it (%.2f s against %.2f)" % [g.heavy.length_s, g.thin.length_s])
	check(g.heavy.sway_m > g.thin.sway_m, "the heavy man sways more (%.3f m against %.3f)" % [g.heavy.sway_m, g.thin.sway_m])


## Each card's `body` picks his build (the map in config/body_builds.json, written by
## tools/mocap/builds_from_cards.py, agrees with the cards); a man plays his build's version of a
## clip when there is one, answering to the clip's own name, else the clip itself.
func test_cards_pick_builds_and_clips() -> void:
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://config/body_builds.json"))
	var cards: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://docs/story/people.json")) as Dictionary).people
	var wrong := []
	for pid: String in cards:
		var body: Variant = (cards[pid] as Dictionary).get("body")
		var text := (body as String).to_lower() if body is String else ""
		var want: String = cfg.average
		for w: String in cfg.words:
			if w in text:
				want = cfg.words[w]
				break
		want = String((cfg.overrides as Dictionary).get(pid, want))
		if String(BodyBuilds.of(StringName(pid))) != want:
			wrong.append(pid)
	check(wrong.is_empty(), "every card's build is in the map (run tools/mocap/builds_from_cards.py): %s" % [wrong])
	check(BodyBuilds.of(&"smith") == &"heavy" and BodyBuilds.of(&"barkeep") == &"thin", "the smith is heavy, the barkeep thin")
	check(BodyBuilds.clip_build(&"nobody_at_all") == &"", "a man with no card plays the clip itself")
	check(BodyBuilds.mass(&"heavy") > BodyBuilds.mass(&"average") and BodyBuilds.mass(&"average") > BodyBuilds.mass(&"thin"), "the builds' masses in order")
	# A clip's build version, answering to the clip's name; none: the clip itself.
	var dir := "res://build/test_builds"
	DirAccess.make_dir_recursive_absolute(dir)
	var d := {"fps": 30, "frames": [{"pelvis": [0, 0, 0, 1]}, {"pelvis": [0, 0, 0, 1]}], "root": [[0, 0, 0], [0, 0, 0]]}
	for f: String in ["step", "step@heavy"]:
		var fo := FileAccess.open("%s/%s.json" % [dir, f], FileAccess.WRITE)
		var dd := d.duplicate(true)
		if "@" in f:
			dd["build"] = "heavy"
			dd["frames"].append({"pelvis": [0, 0, 0, 1]})
		fo.store_string(JSON.stringify(dd))
		fo.close()
	var heavy := MotionClip.load_clip(&"../../build/test_builds/step", &"heavy")
	var thin := MotionClip.load_clip(&"../../build/test_builds/step", &"thin")
	check(heavy != null and heavy.build == &"heavy" and heavy.frames.size() == 3, "the heavy man plays the heavy version")
	check(heavy != null and heavy.name == &"../../build/test_builds/step", "it answers to the clip's name")
	check(thin != null and thin.build == &"" and thin.frames.size() == 2, "a thin man with no thin version plays the clip")
	for k: StringName in MotionClip._cache.keys():
		if String(k).contains("test_builds"):
			MotionClip._cache.erase(k)


func _settled(l: LoadLean, own: float, hurt := 0.0) -> LoadLean:
	for i in 120:
		l.step(1.0 / 60.0, own, hurt)
	return l


## A load leans him so his and its centre of mass stay over his feet, more for more of it and for a
## lighter man, and shortens his steps and his pace; hurt, it feels heavier.
func test_load_leans_and_shortens_steps() -> void:
	var front := LoadLean.new()
	front.carry(40.0, &"front")
	_settled(front, 75.0)
	check(float(front.leans[&"chest"].x) > 2.0, "a barrel in front leans him back (%.1f deg)" % front.leans[&"chest"].x)
	var shoulder := LoadLean.new()
	shoulder.carry(75.0, &"shoulder")
	_settled(shoulder, 75.0)
	check(float(shoulder.leans[&"chest"].z) > 2.0, "a man on his right shoulder leans him to his left (%.1f deg)" % shoulder.leans[&"chest"].z)
	var drag := LoadLean.new()
	drag.carry(75.0, &"drag")
	_settled(drag, 75.0)
	check(float(drag.leans[&"chest"].x) > 2.0, "dragging a man he leans back into the pull (%.1f deg)" % drag.leans[&"chest"].x)
	var light := LoadLean.new()
	light.carry(20.0, &"front")
	_settled(light, 75.0)
	check(float(front.leans[&"chest"].x) > float(light.leans[&"chest"].x), "more load, more lean")
	var thin := LoadLean.new()
	thin.carry(40.0, &"front")
	_settled(thin, BodyBuilds.mass(&"thin"))
	var heavy := LoadLean.new()
	heavy.carry(40.0, &"front")
	_settled(heavy, BodyBuilds.mass(&"heavy"))
	check(float(thin.leans[&"chest"].x) > float(heavy.leans[&"chest"].x), "the same barrel leans a thin man more than a heavy one")
	check(front.step_scale() < 0.85 and front.pace() < 0.85, "the load shortens his steps (%.2f) and slows him (%.2f)" % [front.step_scale(), front.pace()])
	var hurt := LoadLean.new()
	hurt.carry(40.0, &"front")
	_settled(hurt, 75.0, 1.0)
	check(hurt.felt > front.felt and hurt.step_scale() < front.step_scale(), "hurt, it feels heavier (%.2f against %.2f)" % [hurt.felt, front.felt])
	# His gait: the stride he walks with a load on is shorter.
	var m := HumanBody.new()
	m.gait = &"walk"
	var own := m.gait_stride()
	m.burden.carry(60.0, &"shoulder")
	for i in 60:
		m.burden.step(1.0 / 60.0, 75.0)
	check(m.gait_stride() < own * 0.85, "carrying, his stride is shorter (%.2f m against %.2f)" % [m.gait_stride(), own])
	m.burden.drop()
	for i in 120:
		m.burden.step(1.0 / 60.0, 75.0)
	check(m.burden.leans.is_empty() and m.gait_stride() > own * 0.98, "put down, he walks as he did")
	m.free()


## Heels down and soles flat (#1728: a walk on tiptoe on every build; then on the outside edges of
## the feet, Sean on #1739): every clip the mocap week is judged by (the two
## Uthana walks and the four mission stand-ins), cleaned and baked for every build, stands each stance
## with its sole flat along and across somewhere between heel strike and heel rise, but for a foot its
## capture doesn't stand flat (named in tests/mocap/notes.json, "tiptoe"). The retarget keeps them so
## (the source's foot line levelled; its roll read where the capture stands it flat), not play time.
func test_heels_down_every_clip_every_build() -> void:
	var notes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/mocap/notes.json"))
	var clips := {"walk_old": "res://assets/animations/walk_old.json", "walk_angry": "res://assets/animations/walk_angry.json"}
	for nm: String in ["carry_shoulder", "deal_cards", "kick_chair", "knock_door"]:
		clips[nm] = "res://tests/mocap/%s.json" % nm
	for nm: String in clips:
		var note: Dictionary = notes.get(nm, {})
		var mb = MocapBuild.new()
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(clips[nm]))
		var res: Dictionary = mb.mc.clean(raw, note)
		var a: Dictionary = res.report.after
		check(int(a.stance_runs) > 0, "%s: it has stances to judge" % nm)
		check_eq(MocapClean.tiptoe_runs(a, note), 0, "%s %s: heels down (flattest %.1f deg, worst %.1f, of %d stances)" % [
			nm, mb.average(), a.sole_flattest_deg, a.sole_worst_deg, a.stance_runs])
		for b: String in mb.builds():
			if b == mb.average():
				continue
			var ba: Dictionary = mb.bake(res.clip, b, note).report.after
			check_eq(MocapClean.tiptoe_runs(ba, note), 0, "%s %s: heels down (flattest %.1f deg, worst %.1f, of %d stances)" % [
				nm, b, ba.sole_flattest_deg, ba.sole_worst_deg, ba.stance_runs])
	# The check sees the fault: the walk as it was retargeted before #1728 (the foot line unlevelled)
	# is the source's foot turned ~27 degrees toes down about its ankle: on tiptoe in most stances.
	var mc = MocapClean.new()
	var walk: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(clips.walk_old))
	var c: Dictionary = mc.read(walk)
	var down := Quaternion(Vector3.RIGHT, deg_to_rad(-27.0))
	for q: Dictionary in c.frames:
		for f: StringName in [&"foot_l", &"foot_r"]:
			q[f] = (q[f] as Quaternion) * down
	var m: Dictionary = mc.measure(c, mc.contacts(c, mc.poses(c)))
	check(MocapClean.tiptoe_runs(m) * 2 > int(m.stance_runs), "the old tiptoe walk fails it (%d of %d stances on tiptoe)" % [MocapClean.tiptoe_runs(m), m.stance_runs])
	# And across (Sean on #1739): the walk on its outside edges, as CMU's rest frame put every CMU take
	# (each sole turned ~20 degrees about its length, the left one way, the right the other).
	c = mc.read(walk)
	for q: Dictionary in c.frames:
		q[&"foot_l"] = (q[&"foot_l"] as Quaternion) * Quaternion(Vector3.FORWARD, deg_to_rad(-20.0))
		q[&"foot_r"] = (q[&"foot_r"] as Quaternion) * Quaternion(Vector3.FORWARD, deg_to_rad(20.0))
	var p0 := mc.poses(c)
	var lean := 0.0
	for side: StringName in [&"l", &"r"]:
		lean += mc.sole_roll(p0[0], side) * 0.5
	m = mc.measure(c, mc.contacts(c, p0))
	check(lean > 10.0 and MocapClean.tiptoe_runs(m) * 2 > int(m.stance_runs), "the walk on its outside edges fails it (rolled %.0f deg out; %d of %d stances)" % [lean, MocapClean.tiptoe_runs(m), m.stance_runs])
