extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var out := OS.get_environment("NAV_UI_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var book := Rulebook.new()
	root.add_child(book)
	for i: int in 5: await process_frame
	book.show_spread(Rulebook.BOARD_SPREAD)
	book.show_entry(0)
	for i: int in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("rulebook.png"))
	book.queue_free()
	await process_frame
	var bg := ColorRect.new()
	bg.color = Color("fbf4df")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	for i: int in 4:
		var role: StringName = [&"back", &"page_next", &"page_next", &"close"][i]
		var actual: Vector2 = [Vector2(72,72),Vector2(44,64),Vector2(44,64),Vector2(36,36)][i]
		for row: int in 2:
			var button := Button.new()
			button.size = actual * (3 if row == 0 else 1)
			button.position = Vector2(140 + i * 300, 130 + row * 310)
			Rulebook.NAV_ART.button(button, role, i == 1)
			root.add_child(button)
	for i: int in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("navigation.png"))
	print("NAVIGATION_CAPTURE_OK")
	quit()
