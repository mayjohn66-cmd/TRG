extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var out := OS.get_environment("V140_AUGMENT_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for k: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	var fixtures := {
		&"shared": {"counts": {1: 3, 2: 3, 3: 3, 4: 3}, "pool": [&"ACT_31", &"TRP_12", &"CNT_16", &"ACT_28", &"ACT_32", &"ACT_36", &"TRP_11", &"TRP_13", &"SUM_05", &"ACT_31"], "order": [1, 2, 3, 4]},
		&"snap": {"burned": {1: [&"ACT_31", &"ACT_32"], 2: [&"TRP_12", &"CNT_16"], 3: [&"ACT_36"], 4: [&"TRP_11"]}, "public": false},
		&"reload": {"player": 1, "count": 4, "returned": [&"ACT_31", &"JNK_CUKE", &"TRP_12", &"ACT_32"]},
		&"mobilize": {"player": 1, "count": 2}}
	var index := 0
	for kind: StringName in fixtures:
		var fx := board._build_v140_augment_motion(kind, fixtures[kind])
		fx.set_process(false)
		for frame: int in 30:
			fx.seek(fx.duration * frame / 29.0)
			await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			if frame in [10, 21]: img.save_png(out.path_join("%s-%d.png" % [kind, frame]))
			img.resize(854, 480, Image.INTERPOLATE_LANCZOS)
			img.save_png(out.path_join("frame-%04d.png" % index))
			index += 1
		fx.cancel()
		fx.queue_free()
		await process_frame
	board.queue_free()
	await process_frame
	print("AUGMENT_CAPTURE_OK ", index)
	quit()
