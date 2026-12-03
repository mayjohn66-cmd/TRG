## Native visual proof: actual shared CardSkin and deterministic illustrated cutins.
extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var out := OS.get_environment("V140_ART_OUT")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1366, 768)
	var background := ColorRect.new()
	background.size = Vector2(1366, 768)
	background.color = Color("c9dfb0")
	root.add_child(background)
	var cutin := V140Cutin.new()
	root.add_child(cutin)
	cutin.set_deferred("size", Vector2(1366, 768))
	var sheet := Image.create(1368, 768, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("efe6d6"))
	var index := 0
	for kind: StringName in V140Cutin.CARD_ART:
		cutin.play(kind)
		cutin.set_process(false)
		cutin.seek(cutin.duration * 0.55)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(out.path_join("cutin-%s.png" % kind))
		img.resize(456, 256, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(img, Rect2i(0, 0, 456, 256), Vector2i((index % 3) * 456, floori(index / 3.0) * 256))
		index += 1
	cutin.cancel()
	cutin.queue_free()
	sheet.save_png(out.path_join("cutin-gallery.png"))
	background.color = Color("f6efda")
	var ids: Array[StringName] = [&"ACT_28", &"ACT_31", &"ACT_32", &"ACT_36", &"CNT_16", &"TRP_11", &"TRP_12", &"TRP_13", &"SUM_05"]
	for page: int in 3:
		var holder := Control.new()
		root.add_child(holder)
		for k: int in 3:
			var id := ids[page * 3 + k]
			var card := CardRegistry.get_card(id)
			var size := Vector2(280, 392)
			var frame := PanelContainer.new()
			frame.position = Vector2(150 + k * 390, 155)
			frame.custom_minimum_size = size
			frame.add_theme_stylebox_override("panel", CardSkin.frame(card.category, false, 12))
			frame.add_child(CardSkin.body(card, size, MainBoard.card_summary(id), "", true))
			holder.add_child(frame)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("cards-%d.png" % page))
		holder.queue_free()
		await process_frame
	background.hide()
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for k: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	board.ai_mode = true
	board.local_player_id = 1
	board.state.hands[1].assign([&"ACT_28", &"TRP_12", &"ACT_31"])
	board.state.place_attachment(5, TrapMimic.new(1))
	board.state.place_attachment(9, TrapMimic.new(2))
	board._refresh_all()
	for k: int in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("board-installed.png"))
	board.instant_roll_for_test = false
	board._play_mimic_trap(board._tile_center(5))
	await create_timer(0.65 * board._motion_pace()).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("board-mimic-cutin.png"))
	await create_timer(2.5 * board._motion_pace()).timeout
	board.queue_free()
	for k: int in 3: await process_frame
	print("V140_ART_CAPTURE_OK")
	quit()
