class_name Stalls
extends RefCounted
## Said again on a stall (the direction pass, #1874; docs/scripts/direction.md): every instruction a
## person gives is said once more, in other words, if the player hasn't done it after the beat's stall
## time. One timer a beat: its wait starts the first tick `waiting` holds; once `waiting` stops holding
## (the act's done) the beat's closed for good. Due once a beat. Used by Act (`again`), NoLawMurder,
## TownDirection and CompanionBrain.

## The beats said (in order), for the tests and the runs.
var said: Array = []
var _st := {}  # beat -> the time its wait began, or "said" / "done"


## True the tick the beat's stall (`after_s`) has passed with `waiting` still holding, once.
func due(beat: String, waiting: bool, now: float, after_s: float) -> bool:
	var st: Variant = _st.get(beat, null)
	if st is String:
		return false
	if not waiting:
		if st != null:
			_st[beat] = "done"
		return false
	if st == null:
		_st[beat] = now
		return after_s <= 0.0 and _say(beat)
	if now - float(st) < after_s:
		return false
	return _say(beat)


func _say(beat: String) -> bool:
	_st[beat] = "said"
	said.append(beat)
	return true


## The beat's closed (done before its stall): never due.
func close(beat: String) -> void:
	if not (_st.get(beat, null) is String):
		_st[beat] = "done"


## Whether the beat's again-line was said.
func was_said(beat: String) -> bool:
	var st: Variant = _st.get(beat, null)
	return st is String and st == "said"


## The beat's wait forgotten (a scene started again).
func clear() -> void:
	said.clear()
	_st.clear()
