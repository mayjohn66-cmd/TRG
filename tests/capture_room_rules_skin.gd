extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var language := OS.get_environment("ROOM_SKIN_LANGUAGE")
	if language != "": L10n.set_language(language)
	if OS.get_environment("ROOM_SKIN_NARROW") == "1":
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.content_scale_size = Vector2i.ZERO
		root.size = Vector2i(720,502)
	var out := OS.get_environment("ROOM_SKIN_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	GameSession.reset_rules()
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := RoomRulesPanel.open(host,true)
	await capture(out.path_join("rules.png"))
	var bans := panel._ban_panel
	for id: String in bans._actions.keys().slice(0,2): bans._toggle(id)
	if panel._layout_tabs.visible: panel._select_page(1)
	await capture(out.path_join("bans.png"))
	bans._only_banned.button_pressed = true
	bans._only_banned.pressed.emit()
	await capture(out.path_join("filtered.png"))
	panel.close()
	host.queue_free()
	await process_frame
	GameSession.reset_rules()
	print("ROOM_SKIN_CAPTURE_OK")
	quit()
func capture(path: String) -> void:
	for i: int in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
