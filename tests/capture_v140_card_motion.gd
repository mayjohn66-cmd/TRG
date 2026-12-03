## Silent native preview of the real board's action layer at deterministic times.
extends SceneTree
func _initialize() -> void: run.call_deferred()

func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var out := OS.get_environment("V140_MOTION_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for k: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	board.state.get_pawn(11).place_at(4)
	board.state.get_pawn(11).has_left_start = true
	board.state.get_pawn(12).place_at(7)
	board.state.get_pawn(12).has_left_start = true
	board._refresh_all()
	var index := 0
	for kind: StringName in V140CardMotion.TIMES:
		var fx := V140CardMotion.new()
		board.add_child(fx)
		fx.size = Vector2(1366, 768)
		fx.focus = board._board_center() - Vector2(0, 24)
		fx.other = board._v140_tile_point(7) - Vector2(0, 20)
		var start := board._v140_profile_point(2)
		var end := board._v140_tile_point(5)
		match kind:
			&"copy":
				fx.add_card(&"ACT_31", true)
				fx.add_card(&"ACT_31", true)
				end = board._v140_profile_point(1)
			&"rollback":
				fx.add_card(&"TRP_12", true)
				end = board._draw_fx.deck_position
			&"shadow":
				fx.add_pawn(board.state.get_pawn(11), Color("ff4b4b"))
				fx.add_pawn(board.state.get_pawn(11), Color("ff4b4b"))
				start = board._v140_tile_point(4)
				end = start - Vector2(35, 20)
			&"reverse", &"place": fx.prop = TextureCache.fetch("res://assets/board/traps/TRP_11.png")
			&"emp": fx.prop = TextureCache.fetch("res://assets/board/traps/TRP_13.png")
			&"truck":
				fx.add_truck()
				end = board._v140_tile_point(16)
				start = end + Vector2(280, -110)
		fx.play(kind, start, end)
		fx.set_process(false)
		for frame: int in 18:
			fx.seek(fx.duration * frame / 17.0)
			await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if frame == 9: img.save_png(out.path_join("%s.png" % kind))
			img.resize(854, 480, Image.INTERPOLATE_LANCZOS)
			img.save_png(out.path_join("frame-%04d.png" % index))
			index += 1
		fx.cancel()
		fx.queue_free()
		await process_frame
	board.queue_free()
	for k: int in 3: await process_frame
	print("CARD_MOTION_CAPTURE_OK: ", index, " frames")
	quit()
