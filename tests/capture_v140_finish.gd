extends SceneTree
const SWAMP := preload("res://scenes/swamp_fx.gd")
var out: String
func _initialize() -> void: run.call_deferred()
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	out = OS.get_environment("V140_FINISH_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	GameSession.set_board("ghost_swamp")
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 4: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	board._close_opening()
	board._announcer.cancel()
	board._reset_presentation()
	board._refresh_all()
	board._roll_button.hide()
	for side: StringName in [GhostSwamp.SHADY, GhostSwamp.RIM]:
		var portal := SWAMP.RiftPortal.new()
		portal.size = Vector2(1366, 768)
		portal.shady = side == GhostSwamp.SHADY
		portal.effect = GhostSwamp.HAND_SWAP if portal.shady else GhostSwamp.SHIELD
		portal.card_count = 4
		portal.source = board._v140_profile_point(1)
		portal.target = board._board_center() + Vector2(120, 100)
		portal.z_index = 82
		board.add_child(portal)
		portal.progress = 0.61
		await capture(String(side) + ".png")
		portal.queue_free()
		await process_frame
	var pop := SWAMP.SpikyPop.new()
	pop.position = board._board_center()
	pop.z_index = 82
	board.add_child(pop)
	pop.progress = 0.54
	await capture("speaki.png")
	pop.queue_free()
	await process_frame
	var data: Array[Dictionary] = []
	for i: int in 10: data.append({"id": &"ACT_28" if i % 2 == 0 else &"ACT_31", "player": i % 4 + 1})
	var distribute := board._build_v140_augment_motion(&"redistribute", {"deliveries": data})
	distribute.set_process(false)
	distribute.seek(0.43)
	await capture("redistribute.png")
	distribute.cancel()
	distribute.queue_free()
	await process_frame
	var arena := DuelArena.new()
	arena.setup(board, 1, 2, [1] as Array[int], DuelRules.Game.STOPWATCH)
	board.add_child(arena)
	arena.show()
	arena._begin_game()
	arena._game_label.text = DuelRules.game_name(DuelRules.Game.STOPWATCH)
	arena._stopwatch_stage.sync_clock(1.75)
	arena.set_process(false)
	arena._place()
	await capture("stopwatch.png")
	arena._stopwatch_stage.show_result({"picks": {1: 498, 2: 534}, "winner": 1})
	await capture("stopwatch-result.png")
	arena.close_now()
	board.queue_free()
	await process_frame
	print("V140_FINISH_CAPTURE_OK")
	quit()
func capture(file: String) -> void:
	for i: int in 4: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(file))
