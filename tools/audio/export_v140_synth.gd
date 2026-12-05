## Export the exact deterministic project-authored fallbacks for curated OGG mastering.
extends SceneTree
func _initialize() -> void:
	var folder := OS.get_environment("V140_SYNTH_OUT")
	DirAccess.make_dir_recursive_absolute(folder)
	var events: Array = ["augment_snap", "mobilize_call", "stopwatch_hide", "paper_unfold", "cover_rip", "trpg_slash", "trpg_fireball", "trpg_arrow", "trpg_stealth", "icecream_snap", "rashomon_slam", "rashomon_deflect", "giga_drill_charge", "giga_drill_rise", "giga_drill_break"]
	if OS.get_environment("V140_AUDIO_POLISH") == "1":
		events = JSON.parse_string(FileAccess.get_file_as_string("res://tools/audio/v140_polish_events.json"))
	for name: String in events:
		var event := StringName(name)
		var wave := Sfx.synth(event)
		if wave == null or wave.save_to_wav(folder.path_join(String(event) + ".wav")) != OK:
			push_error("Cannot export " + String(event))
			quit(1)
			return
	print("V140_SYNTH_EXPORT_OK")
	quit()
