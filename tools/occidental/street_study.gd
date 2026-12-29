extends ValleyStreetDressing
## Use the game's actual street entries for the four lots in the study.
## Avoid adding cargo to sidewalks and buildings outside the shot.
func _entry(e: Dictionary, lot_id: String) -> void:
	if lot_id == "street":
		if float(e.x) < 0.0 or float(e.x) > 60.0:
			return
	elif lot_id not in ["saloon", "saloon_annex", "hotel", "jail"]:
		return
	super._entry(e, lot_id)


func complete() -> bool:
	if not "--occidental-street" in OS.get_cmdline_user_args():
		preload("res://src/art/occidental_street.gd").dress(self)
	var report := summary()
	print("Street study ", report)
	var by: Dictionary = report.by
	if not skipped.is_empty() or horses.size() < 3 or not by.has("rail") or not by.has("trough") \
			or not by.has("whiskey_barrel") or not by.has("tin_pail"):
		push_error("Street study incomplete. Check the horse import and the street props.")
		return false
	return true
