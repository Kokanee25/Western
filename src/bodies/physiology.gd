class_name Physiology
extends RefCounted

## A wound dressed (`how`: &"pressure" packed and bound, &"tourniquet" a belt above it) on
## `segment`, for the body to draw the bandage.
signal treated(how: StringName, segment: StringName)
## One person's body state, not hit points: blood, bleeds, broken bones, torn organs, lost fingers,
## breathing, pain, shock and adrenaline. Wounds come in from `Anatomy.trace()` results; `step()`
## runs it forward on a fixed timestep (real seconds at normal game speed). Pure rules, no nodes,
## so it's tested headless. Serialisable with to_dict()/from_dict().

var tuning: PhysiologyTuning
var anatomy: Anatomy

var blood_ml := 5000.0
## {id, source, kind, segment, rate (ml/s untreated), clots, clot (0..1 of the bleed left),
## pressure, tourniquet, lost (ml)}. `source` is the structure id, or &"flesh" / &"stump".
## `kind` is &"artery" (a pulsing jet), &"vein" (a dark steady flow), &"ooze" (the rest), or
## &"internal" (inside him, nothing shows: a burst spleen, a bleeding skull).
var bleeds: Array[Dictionary] = []
## Whether packing holds a bleed too fast to clot on its own (PhysiologyTuning.packing_holds) is
## rolled from this once a bleed is pressed; seeded by the body (HumanBody.rng_seed, the player's
## PlayerWounds), else a fixed seed: a new generator's own seed is random, and the player's packing
## held or slipped differently each run of the same fight (more-cores step 2's gate).
var roll_rng := RandomNumberGenerator.new()
## A .45 Colt ball's radius: the size flesh bleeding is reckoned against.
const BALL_RADIUS := 0.0057

var broken := {}  ## bone id -> true
var torn := {}  ## organ id -> true
var cut := {}  ## artery, vein or nerve id -> true
var muscle_damage := {}  ## muscle id -> 0..1 torn
## Legs bound up by someone's first aid ("r"/"l" -> true, `bind_up`; "pelvis" by `brace`): a broken bone splinted, the leg
## dressed. He can stand and limp on it (`leg_ok`); the wound and the weakness stay (#1116: Joe).
var splinted := {}
var blind := {}  ## eye id -> true
## The gore lab: a nosebleed after a blow to the face (seconds left), and a scalp wound's blood
## run into an eye ("r"/"l" -> seconds left; he can't see well out of it until it's wiped or dries).
var nose_bleed := 0.0
## An ear or the nose shot off (id -> true).
var lost_parts := {}
var blood_in_eye := {}
var airway_blood := false  ## windpipe holed: blood in the breath, can't talk
var jaw_broken := false
## The lower jaw blown away (a heavy ball or buckshot close: the Medical and Surgical History's
## "shot away" jaws): no speech, blood running into his throat.
var jaw_gone := false
var lost_fingers := {}  ## finger id -> true
var severed_segments := {}  ## segment id -> true (the whole part is gone)
var eardrums_burst := {}  ## &"r"/&"l" -> true
var wound_pain := 0.0  ## what the wounds deserve
var pain := 0.0  ## what's arrived so far (before adrenaline)
var adrenaline := 0.0
var oxygen := 1.0
var lung_damage := {}  ## lung id -> seconds since holed
var gut_seconds := -1.0  ## seconds since the gut was holed, -1 if not
var neck_seconds := -1.0
var brain_dead := false
## Seconds knocked out cold by a blow to the head.
var concussion := 0.0
## How badly burnt, summed over the body (1 = a bad burn on an arm; past burns_fatal he dies).
var burns := 0.0
var alive := true
var cause_of_death := &""
var wounds := 0
## Of `wounds`, the blows that only bruised (a fall off a kicked chair, a knock): no harm a man cries
## "I'm hit!" over, or makes for a door with (#1248: Earl's fall made him a hurt man).
var bruises := 0
## Of `wounds`, flying glass's slices (a few mm: a glass knocked off the card table as Earl went over
## nicked him, 0.02 ml/s, and he cried "I'm hit!" and ran, #1248). Bled and tended like any cut.
var scratches := 0
## Can't die of an ordinary wound (the companion, Joe: "the only full companion", DESIGN.md; #843).
## A wound that would kill him puts him down instead (`_spare`): out cold, the killing part of it
## made a wound a man lives through, his bleeding stopped short of the loss that kills. The rope
## turns it off (the one way he dies), and then he dies like anyone.
var spared := false
## How many times a wound that would have killed him was turned (`_spare`), and the last cause.
var spared_times := 0
var spared_cause := &""


func _init(t: PhysiologyTuning = null, a: Anatomy = null) -> void:
	tuning = t if t != null else load("res://config/physiology.tres")
	anatomy = a if a != null else Anatomy.shared()
	blood_ml = tuning.blood_ml
	roll_rng.seed = 1


## Take a bullet's path through one segment (an `Anatomy.trace()` result). Returns the ids of
## the bleeds it opened (so the wound can show its own blood).
func apply_trace(tr: Dictionary) -> Array:
	var first := bleeds.size()
	wounds += 1
	adrenaline = minf(adrenaline + tuning.adrenaline_per_wound, 1.0)
	var track: float = tr.track_cm
	var seg: StringName = tr.segment
	var shallow: bool = tr.get("graze", false) or tr.get("cut", false)
	if tr.get("glass", false):
		scratches += 1
	if shallow:
		# A furrow or a slice: bleeds from the length of it, stings, doesn't go deep.
		adrenaline = minf(adrenaline, maxf(adrenaline - tuning.adrenaline_per_wound * 0.6, 0.2))
		_add_bleed(&"flesh", seg, maxf(track, 1.0) * tuning.flesh_bleed_per_cm * tuning.graze_bleed)
		wound_pain += tuning.pain_graze + track * tuning.pain_per_cm
	elif track > 0.5:
		# A smaller hole bleeds less: by its cross-section against a .45 ball's (a buckshot pellet's
		# track bleeds about half as much).
		var bore := clampf(pow(float(tr.get("radius", BALL_RADIUS)) / BALL_RADIUS, 2.0), 0.2, 2.0)
		_add_bleed(&"flesh", seg, track * tuning.flesh_bleed_per_cm * bore)
		wound_pain += track * tuning.pain_per_cm
	for h: Dictionary in tr.hits:
		var st := anatomy.structure(h.id)
		match h.kind:
			&"bone":
				if h.effect == &"broken":
					broken[h.id] = true
					wound_pain += tuning.pain_bone
					_fracture_bleed(h.id, seg)
					if h.id == &"jaw":
						jaw_broken = true
				else:
					wound_pain += tuning.pain_bone * 0.4
			&"artery", &"vein":
				cut[h.id] = true
				_add_bleed(h.id, seg, float(st.get(&"bleed", 5.0)), &"internal" if st.get(&"inside", false) else h.kind)
			&"nerve":
				cut[h.id] = true
				wound_pain += tuning.pain_nerve
				if st.get(&"cord", "") == "cervical" and neck_seconds < 0.0:
					neck_seconds = 0.0
			&"muscle":
				muscle_damage[h.id] = minf(float(muscle_damage.get(h.id, 0.0)) + tuning.muscle_tear, 1.0)
				wound_pain += tuning.pain_muscle
			&"organ":
				torn[h.id] = true
				wound_pain += tuning.pain_organ
				# The heart, liver and spleen bleed into him (`inside` in the anatomy): no pressure
				# from outside reaches it.
				_add_bleed(h.id, seg, float(st.get(&"bleed", 0.5)), &"internal" if st.get(&"inside", false) else &"ooze")
				match StringName(st.get(&"organ", "")):
					&"brain":
						brain_dead = true
					&"lung":
						lung_damage[h.id] = 0.0
					&"airway":
						airway_blood = true
					&"eye":
						blind[h.id] = true
					&"gut", &"gullet":
						if gut_seconds < 0.0:
							gut_seconds = 0.0
							wound_pain += tuning.pain_gut
			&"finger":
				lost_fingers[h.id] = true
				wound_pain += tuning.pain_finger
				_add_bleed(h.id, seg, float(st.get(&"bleed", 0.4)))
			&"appendage":
				lost_parts[h.id] = true
				wound_pain += tuning.pain_finger * 1.5
				_add_bleed(h.id, seg, float(st.get(&"bleed", 0.8)))
	if brain_dead:
		_die(&"brain")
	return range(first, bleeds.size())


## A blast's pressure wave at the ears, the chest and the head (kPa): burst eardrums, bruised or
## torn lungs (blast lung: no wound to see, blood in the breath), knocked senseless.
func blast_injury(ear_kpa: float, lung_kpa: float, head_kpa: float, t: BlastTuning, rng: RandomNumberGenerator) -> PackedStringArray:
	var out: PackedStringArray = []
	if not alive:
		return out
	var burst_chance := clampf((ear_kpa - t.eardrum_kpa) / maxf(t.eardrum_all_kpa - t.eardrum_kpa, 1.0), 0.0, 1.0)
	for side in ["r", "l"]:
		var ear := StringName(side)
		if not eardrums_burst.has(ear) and ear_kpa > t.eardrum_kpa and rng.randf() < burst_chance:
			eardrums_burst[ear] = true
			wound_pain += 0.1
			out.append("%s eardrum burst" % ("right" if side == "r" else "left"))
	if lung_kpa > t.lung_kpa:
		var severe := lung_kpa > t.lung_severe_kpa
		for side in ["r", "l"]:
			var lung := StringName("lung_" + side)
			if severe:
				torn[lung] = true
				if not lung_damage.has(lung):
					lung_damage[lung] = 0.0
			_add_bleed(lung, &"chest", 1.5 if severe else 0.3, &"internal")
		if severe:
			airway_blood = true
			wound_pain += tuning.pain_organ
		wounds += 1
		out.append("lungs torn by the blast" if severe else "lungs bruised by the blast")
	if head_kpa > t.concussion_kpa:
		concussion = maxf(concussion, maxf(3.0, (head_kpa - t.concussion_kpa) / 10.0 * tuning.concussion_seconds_per_10j))
		out.append("knocked senseless")
	adrenaline = minf(adrenaline + 0.5, 1.0)
	return out


func deaf_ears() -> int:
	return eardrums_burst.size()


## Bleeding from where a part came off (a finger, a hand...).
func sever(segment: StringName) -> void:
	for s in anatomy.segments_below(segment):
		severed_segments[s] = true
	var parent: StringName = anatomy.segments[segment].parent
	_add_bleed(&"stump", parent, 6.0, &"artery")
	wound_pain += tuning.pain_bone


func _add_bleed(source: StringName, segment: StringName, rate: float, kind := &"ooze") -> void:
	# A burst organ inside doesn't clot off like a cut on the skin: nothing presses on it.
	bleeds.append({"id": bleeds.size(), "source": source, "kind": kind, "segment": segment, "rate": rate,
			"clots": rate <= tuning.clot_max_rate and kind != &"internal", "clot": 1.0, "pressure": false, "tourniquet": false, "lost": 0.0})


func step(dt: float) -> void:
	if not alive:
		return
	_fester(dt)
	if not alive:
		return
	nose_bleed = maxf(nose_bleed - dt, 0.0)
	for side: StringName in blood_in_eye.keys():
		blood_in_eye[side] = float(blood_in_eye[side]) - dt
		if float(blood_in_eye[side]) <= 0.0:
			blood_in_eye.erase(side)
	# Bleeding.
	var loss := 0.0
	for b in bleeds:
		var ml := bleed_rate(b) * dt
		b.lost += ml
		loss += ml
		if b.clots or (b.pressure and _packing_holds(b)):
			b.clot *= exp(-dt / tuning.clot_time)
	var bleeding := loss > 0.0001
	blood_ml = maxf(blood_ml - loss, 0.0)
	if not bleeding and blood_ml < tuning.blood_ml:
		blood_ml = minf(blood_ml + tuning.blood_regen * dt, tuning.blood_ml)
	# Breathing: holed lungs collapse, oxygen follows.
	for lung: StringName in lung_damage:
		lung_damage[lung] += dt
	var capacity := breath_capacity()
	if neck_seconds >= 0.0:
		neck_seconds += dt
		capacity = 0.0
	var circulating := clampf(1.0 - blood_loss() / tuning.death_at_loss, 0.0, 1.0)
	var target := clampf(capacity * 2.0 - tuning.oxygen_need * 2.0 + 1.0, 0.0, 1.0) * sqrt(circulating)
	oxygen = move_toward(oxygen, target, tuning.oxygen_rate * dt * (2.0 if target > oxygen else 1.0))
	# Pain arrives over a few seconds; adrenaline fades.
	pain = move_toward(pain, wound_pain, maxf(wound_pain - pain, 0.05) * dt / tuning.pain_onset * 3.0)
	adrenaline *= exp(-dt / tuning.adrenaline_fade)
	if gut_seconds >= 0.0:
		gut_seconds += dt
	concussion = maxf(concussion - dt, 0.0)
	# Death.
	if blood_loss() >= tuning.death_at_loss:
		_die(&"blood_loss")
	elif neck_seconds >= tuning.neck_death_time:
		_die(&"broken_neck")
	elif oxygen <= 0.0:
		_die(&"broken_neck" if neck_seconds >= 0.0 else &"suffocation")
	elif gut_seconds >= tuning.gut_death_game_hours * tuning.game_hour_seconds:
		_die(&"gut_wound")


## Time gone by in a moment (the clock jumped: a black-out, #1125): his body runs on through it at
## its own rate, a second a step (bleeds clot or bleed him out, blood comes back, a gut wound kills
## in its hours), to `seconds` or till he dies. Not the fast path: a few thousand steps at most.
func pass_time(seconds: float, dt := 1.0) -> void:
	var left := seconds
	while left > 0.0 and alive:
		var s := minf(dt, left)
		step(s)
		left -= s


## A broken bone that bleeds into the flesh round it (`fracture_bleed`, ml, in the anatomy: a femur
## ~1.2 L, Lieurance et al. 1992): inside him, at `fracture_bleed_rate`, until that much is lost.
func _fracture_bleed(bone: StringName, segment: StringName) -> void:
	var ml := float(anatomy.structure(bone).get(&"fracture_bleed", 0.0))
	if ml <= 0.0:
		return
	_add_bleed(bone, segment, tuning.fracture_bleed_rate, &"internal")
	bleeds[-1].limit = ml


## A bleed too fast to clot on its own, pressed or packed: whether the packing holds it (rolled
## once, the first time it's pressed). If it does it clots under the pressure, as a cut does.
func _packing_holds(b: Dictionary) -> bool:
	if not b.has("holds"):
		b.holds = roll_rng.randf() < tuning.packing_holds
	return b.holds


## Current ml/s from one bleed, with clotting, falling blood pressure and treatment.
func bleed_rate(b: Dictionary) -> float:
	if not alive:
		return 0.0
	if b.has("limit") and float(b.lost) >= float(b.limit):
		return 0.0
	var r: float = b.rate * b.clot * lerpf(tuning.bleed_at_no_pressure, 1.0, pressure())
	if b.tourniquet:
		r *= tuning.tourniquet_factor
	elif b.pressure or b.get("hand", false):
		# Pressed or packed; or a hand clamped over it (HumanBody._grab): held back only while it's
		# there, and a hand alone never seals it (`_packing_holds` is packing's).
		r *= tuning.pressure_factor
	return r


## Blood lost so far from some bleeds (by id), for how far a wound's stain has spread.
func blood_lost_from(ids: Array) -> float:
	var ml := 0.0
	for i: int in ids:
		if i < bleeds.size():
			ml += bleeds[i].lost
	return ml


func total_bleed_rate() -> float:
	var r := 0.0
	for b in bleeds:
		r += bleed_rate(b)
	return r


## Tighten a tourniquet on a limb segment: every bleed at or below it stops. Returns how many.
func apply_tourniquet(segment: StringName) -> int:
	var below := anatomy.segments_below(segment)
	var n := 0
	for b in bleeds:
		# (A broken bone's bleed into the limb is inside him, but a belt above it cuts its blood off too.)
		if below.has(b.segment) and (b.get("kind", &"ooze") != &"internal" or b.has("limit")):
			b.tourniquet = true
			n += 1
	treated.emit(&"tourniquet", segment)
	return n


## Hold pressure on (or pack) the bleeds in one segment.
func apply_pressure(segment: StringName, on := true) -> void:
	for b in bleeds:
		if b.segment == segment and b.get("kind", &"ooze") != &"internal":
			b.pressure = on
	if on:
		treated.emit(&"pressure", segment)


## First aid on a man (#1116): every outside bleed in `segment` packed and bound (as your own,
## PlayerWounds._tend), and a leg's broken bone or torn muscle splinted, so he can stand and limp on
## it. Nothing mends: the bone stays broken, the leg weak (`leg_strength`), the wound his.
func bind_up(segment: StringName) -> void:
	for b in bleeds:
		if b.segment == segment and b.get("kind", &"ooze") != &"internal":
			b.pressure = true
			b.bandaged = true
	var s := String(segment)
	if s.begins_with("thigh_") or s.begins_with("shin_") or s.begins_with("foot_"):
		splinted[s.right(1)] = true
	treated.emit(&"pressure", segment)


## Up on what's broken (#1876: Joe, dressed, a minute after): both legs and a broken pelvis held as
## splinted (`splinted` "r", "l", "pelvis"), so he stands and limps on them. A cut nerve or a foot gone
## still won't hold him (leg_ok).
func brace() -> void:
	splinted["r"] = true
	splinted["l"] = true
	if broken.has(&"pelvis_bone"):
		splinted["pelvis"] = true


## The player's mending (#1125; Sean on #1093: his wounds don't last, he's fully recovered within a
## day, nothing permanent; townsfolk keep theirs). Half way: the bones knit, the nerves and the cord
## join, the torn muscle mends: he walks and holds a gun as before.
func mend() -> void:
	broken.clear()
	splinted.clear()
	muscle_damage.clear()
	jaw_broken = false
	for k: StringName in cut.keys():
		# The cut arteries' bleeds are tied off already; what's left of `cut` is nerves and the cord.
		cut.erase(k)


## The end of the day's mending: as he was before any of it (blood, every wound, the parts lost).
func heal_all() -> void:
	mend()
	bleeds.clear()
	torn.clear()
	blind.clear()
	lost_parts.clear()
	blood_in_eye.clear()
	lost_fingers.clear()
	severed_segments.clear()
	eardrums_burst.clear()
	lung_damage.clear()
	jaw_gone = false
	airway_blood = false
	nose_bleed = 0.0
	gut_seconds = -1.0
	neck_seconds = -1.0
	concussion = 0.0
	burns = 0.0
	wound_pain = 0.0
	pain = 0.0
	oxygen = 1.0
	blood_ml = tuning.blood_ml
	wounds = 0
	bruises = 0
	scratches = 0


# --- Infection (the gore lab; the Medical and Surgical History of the War of the Rebellion) -----
## A wound with cloth carried in festers on its own; a clean one only sometimes, later. It shows
## (red, swollen, pus) from about the third day, fever with it; a limb's goes to gangrene, and
## gangrene kills in a few days more unless the limb comes off. The doctor cleaning it (the cloth
## out, the wound washed) stops it starting. Game hours (tuning.game_hour_seconds).
const FESTER_DIRTY_HOURS := 60.0
const FESTER_CLEAN_HOURS := 96.0
const FESTER_RAMP_HOURS := 48.0
const GANGRENE_DEATH_HOURS := 96.0
var infections := {}  ## segment -> {"hours": since the wound, "dirty": cloth in it}
var gangrene_hours := 0.0


func contaminate(segment: StringName, dirty: bool) -> void:
	var inf: Dictionary = infections.get_or_add(segment, {"hours": 0.0, "dirty": false})
	inf.dirty = inf.dirty or dirty


func clean(segment: StringName) -> void:
	infections.erase(segment)


## How far a segment's wound has gone bad, 0..1.
func infection(segment: StringName) -> float:
	var inf: Dictionary = infections.get(segment, {})
	if inf.is_empty():
		return 0.0
	var onset := FESTER_DIRTY_HOURS if inf.dirty else FESTER_CLEAN_HOURS
	return clampf((float(inf.hours) - onset) / FESTER_RAMP_HOURS, 0.0, 1.0)


## Fever, 0..1: the worst wound's.
func fever() -> float:
	var f := 0.0
	for seg: StringName in infections:
		if not severed_segments.has(seg):
			f = maxf(f, infection(seg))
	return f


func _fester(dt: float) -> void:
	if infections.is_empty():
		return
	var hours := dt / maxf(tuning.game_hour_seconds, 1e-3)
	var gone_bad := false
	for seg: StringName in infections:
		infections[seg].hours = float(infections[seg].hours) + hours
		var s := String(seg)
		if infection(seg) >= 1.0 and not severed_segments.has(seg) and not (s in ["chest", "abdomen", "pelvis", "head", "neck"]):
			gone_bad = true
	if gone_bad:
		gangrene_hours += hours
		if gangrene_hours >= GANGRENE_DEATH_HOURS:
			_die(&"gangrene")


## A blunt blow of `joules` on a segment (falling timber, a fall, a kick): bruising always, and
## past the thresholds concussion, cracked ribs, bruised lungs, a burst spleen or liver bleeding
## inside, broken bones. Returns what it did, for describing.
## A bone smashed outright (a region destroyed by point-blank buckshot or a blast). Ribs blown
## out open the chest wall: that lung collapses as if holed (a sucking wound).
func break_bone(id: StringName) -> void:
	if broken.has(id):
		return
	broken[id] = true
	wound_pain += tuning.pain_bone
	_fracture_bleed(id, anatomy.structure(id).get(&"segment", &""))
	if id == &"jaw":
		jaw_broken = true
	if String(id).begins_with("ribs_"):
		var lung := StringName("lung_" + String(id).get_slice("_", 1))
		if not lung_damage.has(lung):
			lung_damage[lung] = 0.0


const NOSE_BLOW_J := 25.0
const NOSE_BLEED_SECONDS := 150.0
## How long a scalp wound's blood keeps an eye shut (until it's wiped and the cut crusts).
const SCALP_BLIND_SECONDS := 180.0


## Wounds a man's hurt by (`wounds` less `bruises` and glass's `scratches`): a ball, a stab, a break, a
## nosebleed.
func injuries() -> int:
	return wounds - bruises - scratches


func blow(segment: StringName, joules: float, rng: RandomNumberGenerator) -> PackedStringArray:
	var out: PackedStringArray = []
	if not alive or joules <= 0.0:
		return out
	var b: Dictionary = tuning.blunt
	wounds += 1
	var s := String(segment)
	var side := s.right(1) if s.ends_with("_r") or s.ends_with("_l") else ("r" if rng.randf() < 0.5 else "l")
	var region := s.trim_suffix("_r").trim_suffix("_l")
	wound_pain += minf(joules / 400.0, 0.6)
	adrenaline = minf(adrenaline + 0.3, 1.0)
	var past := func(key: String) -> bool:
		var limit: float = b.get(key, INF)
		return joules > limit and rng.randf() < clampf((joules - limit) / limit + 0.4, 0.0, 1.0)
	match region:
		"head":
			# A blow to the face bleeds from the nose (a minute or two; Kucik & Clenney, Am Fam
			# Physician 2005: most anterior nosebleeds stop within minutes).
			if joules > NOSE_BLOW_J:
				nose_bleed = maxf(nose_bleed, NOSE_BLEED_SECONDS)
			if joules > float(b.concussion):
				concussion = maxf(concussion, maxf(3.0, (joules - float(b.concussion)) / 10.0 * tuning.concussion_seconds_per_10j))
				out.append("concussion")
			if past.call("skull_crush"):
				# Crushed (a fall onto his head from height): dead where he lands.
				broken[&"skull"] = true
				brain_dead = true
				_die(&"brain")
				out.append("skull crushed")
			elif past.call("skull"):
				broken[&"skull"] = true
				wound_pain += tuning.pain_bone
				_add_bleed(&"skull", segment, 0.4, &"internal")
				out.append("skull cracked")
		"neck":
			wound_pain += 0.2
		"chest":
			if past.call("ribs"):
				broken[StringName("ribs_" + side)] = true
				wound_pain += tuning.pain_bone
				out.append("ribs broken")
			if past.call("lung"):
				var lung := StringName("lung_" + side)
				lung_damage[lung] = 0.0
				torn[lung] = true
				_add_bleed(lung, segment, 1.2, &"internal")
				out.append("lung bruised")
		"abdomen":
			if past.call("belly_organ"):
				var organ := &"spleen" if side == "l" else &"liver"
				torn[organ] = true
				wound_pain += tuning.pain_organ
				_add_bleed(organ, segment, float(anatomy.structure(organ).get(&"bleed", 5.0)) * tuning.internal_bleed_share, &"internal")
				out.append("%s burst" % organ)
		"pelvis":
			if past.call("pelvis"):
				broken[&"pelvis_bone"] = true
				wound_pain += tuning.pain_bone
				_add_bleed(&"pelvis_bone", segment, 3.0, &"internal")
				out.append("pelvis broken")
		_:
			var bone: StringName = {"thigh": &"femur_", "shin": &"tibia_", "upper_arm": &"humerus_",
					"forearm": &"radius_", "hand": &"hand_bones_", "foot": &"foot_bones_"}.get(region, &"")
			if bone != &"" and past.call(region):
				broken[StringName(String(bone) + side)] = true
				wound_pain += tuning.pain_bone
				_fracture_bleed(StringName(String(bone) + side), segment)
				out.append("%s broken" % region.replace("_", " "))
	if out.is_empty():
		out.append("bruised")
		if not (region == "head" and joules > NOSE_BLOW_J):
			bruises += 1
	return out


## What a landing does deep inside (issue #759, HumanBody._step_fall), by `joules` against
## PhysiologyTuning.blunt's `<kind>` (where it starts) and `<kind>_all` (where it always does), the
## chance rising evenly between (the papers' death rates rise about evenly with height):
## &"neck" (head first: the neck broken, the cord cut, as a ball through it does), &"spine" (feet
## first: the low back broken, the cord cut there, his legs gone), &"aorta" (the whole body's sudden
## stop: torn where it's tethered, it bleeds inside at the artery's rate, dead in under a minute).
func axial(kind: StringName, joules: float, rng: RandomNumberGenerator) -> PackedStringArray:
	var out: PackedStringArray = []
	if not alive or joules <= 0.0:
		return out
	var from := float(tuning.blunt.get(String(kind), INF))
	var all := float(tuning.blunt.get(String(kind) + "_all", from * 2.0))
	if joules <= from or rng.randf() >= clampf((joules - from) / maxf(all - from, 1.0), 0.0, 1.0):
		return out
	match kind:
		&"neck":
			wound_pain += tuning.pain_bone
			broken[&"cervical_spine"] = true
			cut[&"cord_cervical"] = true
			if neck_seconds < 0.0:
				neck_seconds = 0.0
			out.append("neck broken")
		&"spine":
			wound_pain += tuning.pain_bone
			broken[&"lumbar_spine"] = true
			cut[&"cord_lumbar"] = true
			out.append("back broken")
		&"aorta":
			if not cut.has(&"aorta"):
				cut[&"aorta"] = true
				_add_bleed(&"aorta", &"chest", float(anatomy.structure(&"aorta").get(&"bleed", 90.0)), &"internal")
				out.append("aorta torn")
	return out


## Burnt by fire: pain now, and shock and death if it's bad enough.
func burn(amount: float) -> void:
	if not alive or amount <= 0.0:
		return
	burns += amount
	wound_pain += amount * tuning.pain_burn
	adrenaline = minf(adrenaline + amount * 0.3, 1.0)
	if burns >= tuning.burns_fatal:
		_die(&"burns")


func _die(cause: StringName) -> void:
	if alive and spared:
		_spare(cause)
		return
	if alive:
		alive = false
		cause_of_death = cause


## Out cold this long at least (s) after a wound that would have killed a spared man; whoever keeps
## him (CompanionBrain) holds him down longer while the fight's on.
const SPARED_OUT := 8.0


## A spared man's killing wound turned into one he lives through: the brain, the neck and the cord
## not gone (a near thing: a graze to the skull, a wrenched neck), the lungs holding, the gut not a
## death sentence, the bleeding clotting, his blood kept short of the loss that kills; and he's out
## cold for a while. The broken bones and the rest of the wound stay as they are.
func _spare(cause: StringName) -> void:
	spared_times += 1
	spared_cause = cause
	brain_dead = false
	neck_seconds = -1.0
	for c: StringName in [&"cord_cervical", &"cord_thoracic", &"cord_lumbar"]:
		cut.erase(c)
	lung_damage.clear()
	airway_blood = false
	if gut_seconds >= 0.0:
		gut_seconds = 0.0
	if burns >= tuning.burns_fatal:
		burns = tuning.burns_fatal * 0.8
	for b in bleeds:
		b.clots = true
		b.clot = minf(float(b.clot), 0.15)
	blood_ml = maxf(blood_ml, tuning.blood_ml * (1.0 - tuning.unconscious_at_loss * 0.95))
	oxygen = maxf(oxygen, 0.6)
	concussion = maxf(concussion, SPARED_OUT)


# --- What the body can do ---------------------------------------------------------------------

func blood_loss() -> float:
	return 1.0 - blood_ml / tuning.blood_ml


## Blood pressure, 1 = normal, 0 = none left to push (at the loss that kills).
func pressure() -> float:
	return clampf(1.0 - blood_loss() / tuning.death_at_loss, 0.0, 1.0) if alive else 0.0


## Beats per minute: fear and blood loss drive it up; 0 when dead.
func heart_rate() -> float:
	if not alive:
		return 0.0
	return tuning.resting_heart_rate + adrenaline * tuning.adrenaline_heart_rate + shock() * tuning.shock_heart_rate


## How much of one muscle group is still working on a side (1 = whole): "leg", "arm", "grip".
func muscle_strength(group: String, side: String) -> float:
	if quick_checks and muscle_damage.is_empty():
		return 1.0  # (every muscle whole: the average below is 1 whatever the group)
	var ids: Array = _muscles(group, side)
	var total := 0.0
	for id: StringName in ids:
		total += 1.0 - float(muscle_damage.get(id, 0.0))
	return total / ids.size() if ids.size() > 0 else 1.0


## The muscles of a group on one side, in the anatomy's order (asked every tick by standing,
## walking and aiming, so listed once per anatomy rather than searched for each time).
static var _muscle_lists := {}  # [anatomy id, group, side] -> Array[StringName]


## Every group's lists made now, on the main thread: `prepare` asks them from the workers
## (PeopleTick), which only read the shared Dictionary.
func warm() -> void:
	for group: String in ["leg", "arm", "grip"]:
		for side: String in ["r", "l"]:
			_muscles(group, side)


func _muscles(group: String, side: String) -> Array:
	var key := [anatomy.get_instance_id(), group, side]
	var ids: Variant = _muscle_lists.get(key)
	if ids == null:
		ids = []
		for st: Dictionary in anatomy.structures:
			if st.kind == &"muscle" and st.get(&"group", "") == group and String(st.id).ends_with("_" + side):
				(ids as Array).append(st.id)
		_muscle_lists[key] = ids
	return ids


## What one leg ("r"/"l") still gives him to walk on: its muscle, and a splinted leg (bind_up) little
## more than a crutch's worth (SPLINTED_LEG): he limps on it.
const SPLINTED_LEG := 0.3


func leg_power(side: String) -> float:
	var m := muscle_strength("leg", side)
	return minf(m, SPLINTED_LEG) if splinted.has(side) or splinted.has("pelvis") else m


## Walking pace left in the legs (1 = sound, lower = limping).
func leg_strength() -> float:
	return minf(muscle_strength("leg", "r"), muscle_strength("leg", "l"))


## How steady an arm holds a gun (1 = steady).
func arm_steadiness(side: String) -> float:
	if quick_checks and muscle_damage.is_empty() and lost_fingers.is_empty():
		return 1.0 - fever() * 0.4
	# Each finger gone loosens his grip on the gun (the trigger finger most).
	var fingers := 1.0
	for f in ["thumb_", "index_", "middle_", "ring_", "little_"]:
		if lost_fingers.has(StringName(f + side)):
			fingers -= 0.25 if f == "index_" else 0.1
	return (muscle_strength("arm", side) + muscle_strength("grip", side)) * 0.5 * maxf(fingers, 0.2) * (1.0 - fever() * 0.4)


func can_speak() -> bool:
	return is_conscious() and not jaw_broken and not airway_blood


## 0 = fine, 1 = deep shock (grey, cold, can't stand).
func shock() -> float:
	return clampf((blood_loss() - tuning.shock_at_loss * 0.5) / (tuning.unconscious_at_loss - tuning.shock_at_loss * 0.5), 0.0, 1.0)


func felt_pain() -> float:
	return pain * (1.0 - adrenaline * tuning.adrenaline_masks) + fever() * 0.3


func breath_capacity() -> float:
	var c := 1.0
	for lung: StringName in lung_damage:
		c -= tuning.lung_capacity_lost * clampf(lung_damage[lung] / tuning.lung_collapse_time, 0.0, 1.0)
	if airway_blood:
		c -= tuning.airway_capacity_lost
	return maxf(c, 0.0)


func is_conscious() -> bool:
	return alive and not brain_dead and neck_seconds < 0.0 and concussion <= 0.0 \
			and blood_loss() < tuning.unconscious_at_loss \
			and oxygen > tuning.faint_oxygen \
			and (pain <= 0.0 and infections.is_empty() or felt_pain() < tuning.pain_faint)  # (no pain, no fever: none felt)


## A cut spinal cord (not just a broken vertebra) takes the legs.
func legs_paralysed() -> bool:
	return cut.has(&"cord_cervical") or cut.has(&"cord_thoracic") or cut.has(&"cord_lumbar")


func arms_paralysed() -> bool:
	return cut.has(&"cord_cervical")


## The checks below asked of an unhurt man without building a name or a list (#1538, the sixty-people
## brief's step 7: `can_stand` was ~27 us a man a tick, every standing man's, for an answer that changes
## only when he's hurt). The same answers; false: as before (perf_bench --checks-ab's "off").
static var quick_checks := true
const _LEG_BONES_R := [&"femur_r", &"tibia_r", &"patella_r", &"sciatic_r"]
const _LEG_BONES_L := [&"femur_l", &"tibia_l", &"patella_l", &"sciatic_l"]


func leg_ok(side: String) -> bool:
	if quick_checks:
		# Nothing cut, broken, torn or gone: his legs hold, splinted or not.
		if cut.is_empty() and broken.is_empty() and muscle_damage.is_empty() and severed_segments.is_empty():
			return true
		var r := side == "r"
		var held_q := splinted.has(side)
		for part: StringName in (_LEG_BONES_R if r else _LEG_BONES_L):
			if cut.has(part) or broken.has(part) and not held_q:
				return false
		if muscle_strength("leg", side) < 0.3 and not held_q:
			return false
		return not severed_segments.has(&"shin_r" if r else &"shin_l") and not severed_segments.has(&"foot_r" if r else &"foot_l")
	# Splinted (bind_up), a broken bone or a torn muscle holds him up, limping; a cut nerve doesn't.
	var held := splinted.has(side)
	for part in [&"femur_", &"tibia_", &"patella_", &"sciatic_"]:
		if cut.has(StringName(part + side)) or broken.has(StringName(part + side)) and not held:
			return false
	if muscle_strength("leg", side) < 0.3 and not held:
		return false
	return not severed_segments.has(StringName("shin_" + side)) and not severed_segments.has(StringName("foot_" + side))


func can_stand() -> bool:
	return is_conscious() and not legs_paralysed() and not (broken.has(&"pelvis_bone") and not splinted.has("pelvis")) \
			and leg_ok("r") and leg_ok("l") and shock() < 0.85 and fever() < 0.9


func can_run() -> bool:
	return can_stand() and breath_capacity() >= tuning.run_breath and shock() < 0.4 \
			and felt_pain() < tuning.pain_disabling


## Can this hand ("r"/"l") hold a gun?
func can_hold(side: String) -> bool:
	if not is_conscious():
		return false
	if quick_checks and cut.is_empty() and broken.is_empty() and muscle_damage.is_empty() and severed_segments.is_empty() \
			and lost_fingers.is_empty():
		return true  # (nothing cut, broken, torn or gone, as `leg_ok`, #2145)
	if severed_segments.has(StringName("hand_" + side)):
		return false
	if arms_paralysed():
		return false
	for part in [&"humerus_", &"radius_", &"ulna_", &"hand_bones_", &"clavicle_", &"radial_nerve_", &"median_nerve_"]:
		if broken.has(StringName(part + side)) or cut.has(StringName(part + side)):
			return false
	if muscle_strength("grip", side) < 0.3:
		return false
	var fingers := 0
	for f in ["thumb_", "index_", "middle_", "ring_", "little_"]:
		if not lost_fingers.has(StringName(f + side)):
			fingers += 1
	return fingers >= 3


## Why this hand can't hold a gun, in plain words ("" when it can): what `can_hold` found.
func why_cant_hold(side: String) -> String:
	var arm := "right" if side == "r" else "left"
	if not is_conscious():
		return "you're out cold"
	if severed_segments.has(StringName("hand_" + side)):
		return "your %s hand is gone" % arm
	if arms_paralysed():
		return "your arms won't move"
	for part: Array in [["humerus_", "a broken upper arm"], ["radius_", "a broken forearm"], ["ulna_", "a broken forearm"],
			["hand_bones_", "a broken hand"], ["clavicle_", "a broken collarbone"],
			["radial_nerve_", "the nerve in your arm cut"], ["median_nerve_", "the nerve in your arm cut"]]:
		if broken.has(StringName(part[0] + side)) or cut.has(StringName(part[0] + side)):
			return part[1]
	if muscle_strength("grip", side) < 0.3:
		return "no grip left in your %s hand" % arm
	if not can_hold(side):
		return "too many fingers gone from your %s hand" % arm
	return ""


## Which finger works the trigger on this hand: index, else middle, else none.
func trigger_finger(side: String) -> StringName:
	for f in ["index_", "middle_"]:
		if not lost_fingers.has(StringName(f + side)):
			return StringName(f + side)
	return &""


## Whether the bullet is still inside anywhere is kept per wound by the caller; this just says
## how it looks from outside, for the doctor and the player.
func describe() -> String:
	if not alive:
		return "Dead (%s)." % String(cause_of_death).replace("_", " ")
	var parts: PackedStringArray = []
	if not is_conscious():
		parts.append("Out cold")
	var s := shock()
	if s > 0.7:
		parts.append("grey and cold, pulse thready")
	elif s > 0.3:
		parts.append("pale and sweating")
	var inside := 0.0
	for b in bleeds:
		if b.get("kind", &"ooze") == &"internal":
			inside += bleed_rate(b)
	var r := total_bleed_rate() - inside
	if inside > 0.5 and s > 0.2:
		# "No wound to show" only when there's none (#607: said of men with a hole in them).
		var shows := bleeds.any(func(b: Dictionary) -> bool: return b.get("kind", &"ooze") != &"internal")
		parts.append("going pale, bleeding inside" if shows else "going pale with no wound to show for it")
	if concussion > 0.0:
		parts.append("knocked senseless")
	if r > 6.0:
		parts.append("blood pumping out bright")
	elif r > 1.0:
		parts.append("bleeding steady")
	elif r > 0.1:
		parts.append("bleeding a little")
	if airway_blood:
		parts.append("blood in his throat, rattling breath")
	elif breath_capacity() < tuning.run_breath:
		parts.append("short of breath, bubbling cough")
	if legs_paralysed():
		parts.append("can't feel his legs")
	if jaw_broken:
		parts.append("jaw shot away" if jaw_gone else "jaw smashed")
	for id: StringName in lost_parts:
		parts.append("his nose shot off" if id == &"nose" else "an ear shot off")
	if not blind.is_empty():
		parts.append("an eye gone")
	if gut_seconds >= 0.0:
		parts.append("gut-shot")
	if fever() > 0.2:
		parts.append("a wound gone bad, feverish" if gangrene_hours <= 0.0 else "gangrene setting in, burning with fever")
	if burns > 0.5:
		parts.append("badly burnt" if burns > 2.0 else "burnt")
	if not broken.is_empty():
		parts.append("bone broken")
	if not lost_fingers.is_empty():
		parts.append("%d finger%s gone" % [lost_fingers.size(), "" if lost_fingers.size() == 1 else "s"])
	if parts.is_empty():
		return "Unhurt." if wounds == 0 else "Hurt, but steady."
	var text := ", ".join(parts)
	return text.substr(0, 1).to_upper() + text.substr(1) + "."


func to_dict() -> Dictionary:
	return {"blood_ml": blood_ml, "bleeds": bleeds.duplicate(true), "broken": broken.keys(),
			"torn": torn.keys(), "cut": cut.keys(), "lost_fingers": lost_fingers.keys(),
			"muscle_damage": muscle_damage.duplicate(), "blind": blind.keys(),
			"airway_blood": airway_blood, "jaw_broken": jaw_broken, "jaw_gone": jaw_gone,
			"severed": severed_segments.keys(), "eardrums": eardrums_burst.keys(), "wound_pain": wound_pain, "pain": pain,
			"adrenaline": adrenaline, "oxygen": oxygen, "lung_damage": lung_damage.duplicate(),
			"gut_seconds": gut_seconds, "neck_seconds": neck_seconds, "brain_dead": brain_dead,
			"alive": alive, "cause_of_death": cause_of_death, "wounds": wounds, "bruises": bruises, "scratches": scratches, "burns": burns,
			"concussion": concussion, "nose_bleed": nose_bleed, "blood_in_eye": blood_in_eye.duplicate(),
			"infections": infections.duplicate(true), "gangrene_hours": gangrene_hours, "lost_parts": lost_parts.keys(),
			"spared": spared, "spared_times": spared_times, "spared_cause": spared_cause, "splinted": splinted.keys()}


func from_dict(d: Dictionary) -> void:
	blood_ml = d.blood_ml
	bleeds.assign(d.bleeds.duplicate(true))
	broken = _set_of(d.broken)
	torn = _set_of(d.torn)
	cut = _set_of(d.cut)
	lost_fingers = _set_of(d.lost_fingers)
	splinted = {}
	for k in d.get("splinted", []):
		splinted[String(k)] = true
	muscle_damage = {}
	for k in d.get("muscle_damage", {}):
		muscle_damage[StringName(k)] = d.muscle_damage[k]
	blind = _set_of(d.get("blind", []))
	airway_blood = d.get("airway_blood", false)
	jaw_broken = d.get("jaw_broken", false)
	jaw_gone = d.get("jaw_gone", false)
	severed_segments = _set_of(d.severed)
	eardrums_burst = _set_of(d.get("eardrums", []))
	nose_bleed = d.get("nose_bleed", 0.0)
	infections = {}
	for k in d.get("infections", {}):
		infections[StringName(k)] = (d.infections[k] as Dictionary).duplicate()
	gangrene_hours = d.get("gangrene_hours", 0.0)
	lost_parts = _set_of(d.get("lost_parts", []))
	spared = d.get("spared", false)
	spared_times = d.get("spared_times", 0)
	spared_cause = d.get("spared_cause", &"")
	blood_in_eye = {}
	for k in d.get("blood_in_eye", {}):
		blood_in_eye[StringName(k)] = d.blood_in_eye[k]
	wound_pain = d.wound_pain
	pain = d.pain
	adrenaline = d.adrenaline
	oxygen = d.oxygen
	lung_damage = d.lung_damage.duplicate()
	gut_seconds = d.gut_seconds
	neck_seconds = d.neck_seconds
	brain_dead = d.brain_dead
	alive = d.alive
	cause_of_death = d.cause_of_death
	wounds = d.wounds
	bruises = int(d.get("bruises", 0))
	scratches = int(d.get("scratches", 0))
	burns = d.get("burns", 0.0)
	concussion = d.get("concussion", 0.0)


static func _set_of(keys: Array) -> Dictionary:
	var out := {}
	for k in keys:
		out[StringName(k)] = true
	return out
