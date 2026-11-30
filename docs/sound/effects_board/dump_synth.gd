extends SceneTree
## The Sound effects board's code-made sounds (#1381): every SynthSounds id the board's effects.json
## names, written as WAVs for build_effects.py. From the repo root:
##   godot --headless -s res://docs/sound/effects_board/dump_synth.gd -- --out=build/effects_board/synth


func _init() -> void:
	var out := "build/effects_board/synth"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	FileAccess.open(out.path_join(".gdignore"), FileAccess.WRITE)  # not the game's: no imports
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/sound/effects_board/effects.json"))
	var ids := {}
	for tab in spec["tabs"]:
		for s in tab["sounds"]:
			for id in s["synth"]:
				ids[id] = true
	for id in ids:
		var wav: AudioStreamWAV = SynthSounds.get_sound(StringName(id))
		wav.save_to_wav("%s/%s.wav" % [out, id])
	print("dump_synth: %d sounds in %s" % [ids.size(), out])
	quit()
