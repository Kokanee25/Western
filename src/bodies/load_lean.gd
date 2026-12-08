class_name LoadLean
extends RefCounted
## What a man carries, leaned into, live (#1697; dials config/load_lean.json): a procedural layer like
## recoil and breathing, beside HumanBody (its `burden`), driven by the carried body's mass. A barrel
## held in front leans him back, a man over his shoulder leans him off that side, a man dragged by
## the collar leans him back into the pull: so far that his and its centre of mass stay over his
## feet (the load held `fwd` ahead shifts the pair's centre by load*fwd/(him+load); his upper body,
## `upper_share` of him, moves it back by leaning `upper_height` up, his hips taking `hips_take` of
## the shift). His steps shorten and his pace
## drops with the load over his own mass (his build's, BodyBuilds); his knees give a little. Tired
## (worn by carrying) and hurt (pain, shock) feel heavier. A captured clip that already carries
## (its `load_kg`) has that much of the lean in it already.
## Written for this project; no code copied.

const PATH := "res://config/load_lean.json"
static var _dials := {}

var kg := 0.0  ## what he's carrying (kg; 0 nothing)
var how := &""  ## front, shoulder, back, drag (config's holds)
var felt := 0.0  ## the load he feels, over his own mass, eased
var tired := 0.0  ## 0..1, worn by carrying
var leans := {}  ## segment -> degrees (x: + back, z: + to his left), on top of his pose


static func dials() -> Dictionary:
	if _dials.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_dials = d if d is Dictionary else {"holds": {}}
	return _dials


static func dial(key: String, fallback := 0.0) -> float:
	return float(dials().get(key, fallback))


## He takes up `mass` kg, held `hold` way (front, shoulder, back, drag).
func carry(mass: float, hold: StringName) -> void:
	dials()  # (read here, on the main thread: the step may run on a PeopleTick worker)
	BodyBuilds.average()
	kg = maxf(mass, 0.0)
	how = hold


func drop() -> void:
	kg = 0.0


func idle() -> bool:
	return kg <= 0.0 and felt <= 0.002 and tired <= 0.002


## This tick: `own` his mass (kg), `hurt` 0..1 (pain, shock), `clip_kg` what a played clip already
## carries; `legs` false while a clip has his legs (its feet are where it put them: the trunk only).
func step(delta: float, own: float, hurt := 0.0, clip_kg := 0.0, legs := true) -> void:
	var share := kg / maxf(own, 1.0)
	if kg > 0.0:
		tired = minf(tired + dial("tire_rate") * share * delta, 1.0)
	else:
		tired = maxf(tired - dial("rest_rate") * delta, 0.0)
	var want := share * (1.0 + dial("tired_k") * tired + dial("hurt_k") * clampf(hurt, 0.0, 1.0)) if kg > 0.0 else 0.0
	felt = move_toward(felt, want, maxf(absf(want - felt), 0.05) * delta / maxf(dial("ease_s", 0.35), 0.01))
	leans = lean_for(maxf(felt - clip_kg / maxf(own, 1.0), 0.0), legs)


## The lean (segment -> degrees) for a load `share` of his mass, held his way.
func lean_for(share: float, legs := true) -> Dictionary:
	if share <= 0.0:
		return {}
	var h: Dictionary = (dials().get("holds", {}) as Dictionary).get(String(how), {})
	var fwd := float(h.get("fwd", 0.0))
	var side := float(h.get("side", 0.0))
	if how == &"drag":
		fwd += float(h.get("friction", 0.5)) * float(h.get("hands_up", 0.5))
	# The pair's centre shifted by the load; his upper body moves it back.
	var up := dial("upper_height", 0.32)
	var u := dial("upper_share", 0.6) / maxf(1.0 - dial("hips_take"), 0.1)
	var most := dial("max_lean_deg", 28.0)
	var back := clampf(rad_to_deg(atan2(share * fwd / u, up)), -most, most)  # + leans him back
	var left := clampf(rad_to_deg(atan2(share * side / u, up)), -most, most)  # + leans him to his left
	var out := {}
	var shares: Dictionary = dials().get("lean_shares", {})
	for sid: String in shares:
		out[StringName(sid)] = Vector3(back, 0.0, left) * float(shares[sid])
	var knee := dial("knee_deg") * minf(share, 1.5)
	if knee > 0.0 and legs:
		for s in ["l", "r"]:
			out[StringName("thigh_" + s)] = Vector3(knee, 0.0, 0.0)
			out[StringName("shin_" + s)] = Vector3(-knee * 2.0, 0.0, 0.0)
			out[StringName("foot_" + s)] = Vector3(knee, 0.0, 0.0)
	return out


## His steps' length under the load (1 = his own).
func step_scale() -> float:
	return maxf(1.0 / (1.0 + dial("step_k") * felt), dial("min_step", 0.5))


## His pace under the load (1 = his own).
func pace() -> float:
	return 1.0 / (1.0 + dial("pace_k") * felt)
