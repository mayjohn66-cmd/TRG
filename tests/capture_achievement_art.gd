extends SceneTree
var out: String
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	out = OS.get_environment("ACHIEVEMENT_ART_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper := ColorRect.new()
	paper.color = Color("fff8e6")
	host.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gallery := Control.new()
	host.add_child(gallery)
	for i: int in 41:
		var id := StringName("ACH_%02d" % (i + 1) if i < 40 else "ACH_HIDDEN_LOCK")
		var icon := AchievementArt.icon(id, true, 112)
		gallery.add_child(icon)
		icon.position = Vector2(16 + (i % 11) * 122, 30 + (i / 11) * 160)
		var label := Label.new()
		label.text = String(id)
		label.add_theme_font_override("font", CardSkin.FONT)
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color("3b2a1e"))
		label.position = icon.position + Vector2(0, 110)
		label.size.x = 112
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gallery.add_child(label)
	await capture("badges-all.png")
	gallery.queue_free()
	await process_frame
	PlayerSave.storage_path = "user://achievement_art_capture.json"
	PlayerSave.use_browser = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerSave.storage_path))
	PlayerSave.reset_cache()
	for id: StringName in [&"ACH_01", &"ACH_03", &"ACH_07", &"ACH_14", &"ACH_28"]: PlayerSave.unlock_achievement(id)
	var overlay := AchievementOverlay.open(host)
	await capture("achievements-states.png")
	overlay.queue_free()
	await process_frame
	var states := Control.new()
	host.add_child(states)
	for i: int in 4:
		var id: StringName = [&"ACH_01", &"ACH_01", &"ACH_28", &"ACH_28"][i]
		var unlocked: bool = [true, false, false, true][i]
		var icon := AchievementArt.icon(id, unlocked, 240)
		states.add_child(icon)
		icon.position = Vector2(150 + i * 260, 240)
	await capture("badge-state-comparison.png")
	host.queue_free()
	await process_frame
	print("ACHIEVEMENT_ART_CAPTURE_OK")
	quit()
func capture(file: String) -> void:
	for i: int in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(file))
