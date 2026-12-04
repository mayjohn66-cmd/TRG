extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var out := OS.get_environment("UI_THREE_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	board._close_opening()
	board._announcer.cancel()
	board.state.get_pawn(board.local_player_id*10+1).revenge_boost = true
	board._refresh_all()
	await capture(out.path_join("roll-and-badge.png"))
	board._open_menu()
	board._show_menu_page(&"settings")
	await capture(out.path_join("settings.png"))
	(board._menu_box.find_child("MasterMute",true,false) as Button).button_pressed = true
	await capture(out.path_join("settings-muted.png"))
	board.queue_free()
	await process_frame
	print("UI_THREE_CAPTURE_OK")
	quit()
func capture(path: String) -> void:
	for i: int in 5: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
