extends SceneTree
## Synthesised sounds as SynthSounds makes them, written as WAVs: what a recording is levelled to
## (experiments/train_lab/recordings.py's "synth_dir" and a cut's "level_like"; the guns, #1350).
##   godot --headless -s res://tools/synth_dump.gd -- --ids=report,rolling [--out=build/gun_rec/synth]


func _init() -> void:
	var out := "build/gun_rec/synth"
	var ids: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--ids="):
			ids = a.trim_prefix("--ids=").split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	FileAccess.open(out.path_join(".gdignore"), FileAccess.WRITE)  # not the game's: no imports
	for id in ids:
		var wav: AudioStreamWAV = SynthSounds.get_sound(StringName(id))
		wav.save_to_wav("%s/%s.wav" % [out, id])
	print("synth_dump: %d sounds in %s" % [ids.size(), out])
	quit()
