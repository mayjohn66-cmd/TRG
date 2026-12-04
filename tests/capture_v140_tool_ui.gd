## Silent native inspection of the four actual on-board input panels.
extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	var language := OS.get_environment("V140_UI_LANGUAGE")
	if language != "": L10n.set_language(language)
	ReleaseGate.preview = true
	var out := OS.get_environment("V140_TOOL_UI_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	board._roll_button.hide()
	for kind: StringName in V140ToolView.KINDS:
		var control := V140DirectControl.new()
		control.on_board = true
		control.board_center = board._board_center()
		control.setup(kind, [0, 2] if kind == &"DICE_CROC" else [], 5, {"shakes": 1})
		board.add_child(control)
		board._priority_modal(control)
		for i: int in 5: await process_frame
		control.set_process(false)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("%s.png" % kind))
		control.queue_free()
		await process_frame
	board.queue_free()
	await process_frame
	print("TOOL_UI_CAPTURE_OK")
	quit()
