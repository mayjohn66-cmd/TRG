extends SceneTree
# File: tests/ui_beast_forest_test.gd
# Role: 수인 숲(1.5.0) 화면 - 잔칫상 게이지(네 칸 같은 값, 연출 차례에 맞춰 오름) · 광장 사도 등장이 돌진·사출보다 먼저 · 연출 비우기 · 승리 무대.
#       BEAST_CAPTURE=폴더 를 주면 화면을 PNG로 남긴다 (렌더러가 있을 때만).

var board: MainBoard = null
var failures: Array[String] = []
var checks: int = 0
var _started: bool = false
var _out: String = OS.get_environment("BEAST_CAPTURE")


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func expect(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		printerr("BEAST_FOREST_UI_FAIL: " + message)


func snap(shot: String) -> void:
	if _out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, shot])


func _run() -> void:
	ReleaseGate.preview = true
	GameSession.audio_muted = true
	L10n.install()
	if OS.get_environment("BEAST_LANG") != "":
		L10n.set_language(OS.get_environment("BEAST_LANG"))
	await _open()
	await _gauge()
	await _feast(1)
	await _feast(3)
	await _plaza(BeastForest.TIG)
	await _plaza(BeastForest.BENNY)
	await _plaza(BeastForest.LUPO)
	await _plaza(BeastForest.DIANA)
	await _reset()
	await _victory()
	BeastForest.forced_host = &""
	board.queue_free()
	await process_frame
	print("BEAST_FOREST_UI %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _open() -> void:
	GameSession.set_board(&"beast_forest")
	board = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await process_frame
	await process_frame
	board._bot.set_enabled(false)
	board.manager._draft_offers.clear()
	board.manager._draft_picks.clear()
	board.manager.review_enabled = false
	board.manager._begin_turn()
	board._close_draft_overlay()
	board._close_opening()
	board._intro_pending = false
	board._reset_presentation()
	var tip := board.get_node_or_null("FirstMatchTip") as CanvasLayer
	if tip != null:
		tip.hide()


func _gauges() -> Array:
	return board._feast_gauges.values().map(func(gauge: Node2D) -> int: return int(gauge.get("stack")))


## 말 배치를 비우고 연출을 멈춘 상태에서 시작한다.
func _prepare(stack: int = 0) -> void:
	board.instant_roll_for_test = true
	board._announcer.cancel()
	board._reset_presentation()
	board._announced_round = 5
	board._fx_until_msec = 0
	var state: GameState = board.state
	state.round_number = 5
	state.turn_serial += 1
	state.feast_stack = stack
	for pawn: PlayerPawn in state.pawns:
		pawn.current_tile_idx = 0
		pawn.has_left_start = false
		pawn.ward = false
		pawn.step_history.clear()
	for player_id: Variant in state.hands.keys():
		(state.hands[player_id] as Array).clear()


func _place(pawn_id: int, tile: int) -> PlayerPawn:
	var pawn: PlayerPawn = board.state.get_pawn(pawn_id)
	pawn.current_tile_idx = tile
	pawn.has_left_start = true
	pawn.step_history.assign([tile])
	return pawn


func _move(pawn: PlayerPawn, steps: int) -> void:
	board._refresh_all()
	for _frame: int in 3:
		await process_frame
	var ctx := RuleContext.new()
	ctx.state = board.state
	ctx.actor_id = 1
	ctx.raw_roll = steps
	ctx.dice_value = steps
	board.instant_roll_for_test = false
	var resolved: Dictionary = MoveExecutor.execute(board.state, pawn, ctx).to_dict()
	resolved["player_id"] = 1
	board._on_event(&"move_resolved", resolved)


func _settle(limit: float = 15.0) -> void:
	var deadline: int = Time.get_ticks_msec() + int(limit * 1000.0)
	while (board._presentation_active() or board._feast_pending > 0) and Time.get_ticks_msec() < deadline:
		await process_frame
	expect(not board._presentation_active(), "연출 큐가 끝까지 비워진다")


func _view_tile(pawn_id: int) -> int:
	var at: Vector2 = (board._pawn_views[pawn_id] as Node2D).position
	var best: int = 0
	for tile: int in BoardSpec.tile_count:
		if at.distance_to(board._tile_center(tile)) < at.distance_to(board._tile_center(best)):
			best = tile
	return best


func _gauge() -> void:
	_prepare(2)
	board._refresh_all()
	expect(board._feast_gauges.keys() == [3, 11, 19, 27], "잔칫상 네 칸마다 게이지가 있다")
	expect(_gauges() == [2, 2, 2, 2], "네 칸이 같은 값을 보인다 (%s)" % [_gauges()])
	var panel: Rect2 = Rect2(Vector2.ZERO, MainBoard.DESIGN_SIZE)
	for index: int in board._feast_gauges:
		var gauge: Node2D = board._feast_gauges[index]
		expect(panel.has_point(gauge.position), "%d번 게이지가 화면 안" % index)
		for tile: int in BoardSpec.tile_count:
			expect(gauge.position.distance_to(board._tile_center(tile)) > 22.0, "%d번 게이지가 %d번 칸 가운데를 가리지 않는다" % [index, tile])
	var mine: PlayerPawn = _place(11, 2)
	_place(21, 9)
	board.manager.move_queue.assign([1])
	expect(str(board._pawn_prediction(mine).get("text", "")) == "잔칫상!", "도착 예고: 잔칫상! (%s)" % [board._pawn_prediction(mine)])
	board.state.feast_stack = 3
	expect(str(board._pawn_prediction(mine).get("text", "")) == "막타!", "도착 예고: 막타!")
	mine.current_tile_idx = 11
	expect(str(board._pawn_prediction(mine).get("text", "")) == "광장!", "도착 예고: 광장!")
	board.manager.move_queue.clear()
	board._refresh_all()
	await _frames(20)
	await snap("01_board")


func _frames(count: int) -> void:
	for _frame: int in count:
		await process_frame


func _feast(stack: int) -> void:
	_prepare(stack)
	var mine: PlayerPawn = _place(11, 2)
	await _move(mine, 1)
	var final: bool = stack == 3
	expect(board.state.feast_stack == (0 if final else stack + 1), "엔진 게이지")
	expect(_gauges() == [stack, stack, stack, stack], "연출 전에는 이전 값 그대로 (%s)" % [_gauges()])
	var peak: int = 0
	var shot: bool = false
	var seen_drop: bool = false
	var deadline: int = Time.get_ticks_msec() + 15000
	while (board._presentation_active() or board._feast_pending > 0) and Time.get_ticks_msec() < deadline:
		await process_frame
		peak = maxi(peak, int(_gauges()[0]))
		var drop: Node = board.get_node_or_null("FeastMeatDrop")
		if drop != null:
			seen_drop = true
			if _view_tile(11) != 3 and float(drop.get("progress")) > 0.05:
				expect(false, "고기는 말이 잔칫상에 닿은 뒤에 떨어진다 (말 %d번)" % _view_tile(11))
			if not shot and float(drop.get("progress")) > (0.6 if final else 0.45):
				shot = true
				await snap("02_feast_%d" % (stack + 1))
	expect(seen_drop, "고기 떨어지는 연출")
	expect(peak == stack + 1, "게이지가 %d까지 찬다 (%d)" % [stack + 1, peak])
	expect(int(_gauges()[0]) == board.state.feast_stack, "끝나면 엔진 값과 같다")
	expect((board.state.hands[1] as Array).size() == (2 if final else 1), "카드 장수")
	await _settle()


func _plaza(host: StringName) -> void:
	_prepare()
	BeastForest.forced_host = host
	var mine: PlayerPawn = _place(11, 11)
	_place(21, 15)
	(board.state.hands[2] as Array).append(&"ACT_03")
	await _move(mine, 1)
	var seen: bool = false
	var shot: bool = false
	var early: bool = false
	var deadline: int = Time.get_ticks_msec() + 20000
	while board._presentation_active() and Time.get_ticks_msec() < deadline:
		await process_frame
		var call_fx: Node = board.get_node_or_null("PlazaHostCall")
		if call_fx == null:
			if not seen and (_view_tile(11) > 12 or _view_tile(21) != 15):
				early = true
			continue
		seen = true
		if _view_tile(11) != 12 or _view_tile(21) != 15:
			early = true
		if not shot and float(call_fx.get("progress")) > 0.42:
			shot = true
			expect((call_fx.find_child("HostName", true, false) as Label).text.contains(L10n.t(BeastForest.name_of(host))), "%s 이름이 뜬다" % host)
			await snap("03_plaza_%s" % host)
	expect(seen, "%s 등장 연출" % host)
	expect(not early, "%s: 등장이 끝나기 전에는 돌진·사출이 없다 (원인 → 이동 → 결과)" % host)
	match host:
		BeastForest.TIG:
			expect(mine.current_tile_idx == 15 and not board.state.get_pawn(21).has_left_start, "티그: 3칸 더 가서 잡는다")
		BeastForest.BENNY:
			expect((board.state.hands[1] as Array).size() == 2, "베니: 카드 2장")
		BeastForest.LUPO:
			expect((board.state.hands[1] as Array) == [&"ACT_03"] and (board.state.hands[2] as Array).is_empty(), "루포: 손패 1장 강탈")
		BeastForest.DIANA:
			expect(not board.state.get_pawn(21).has_left_start, "디아나: 가장 가까운 적을 출발선으로")
	await _settle()
	expect(_view_tile(11) == mine.current_tile_idx, "%s: 끝나면 말 그림이 제자리" % host)
	expect(board._steal_from == -1, "%s: 카드 출발지가 남지 않는다" % host)


## 되감기·판 초기화: 재생 중이던 연출이 남지 않고 게이지가 엔진 값으로 돌아온다.
func _reset() -> void:
	_prepare(1)
	await _move(_place(11, 2), 1)
	await _frames(4)
	board._reset_presentation()
	await _frames(3)
	expect(board._feast_pending == 0 and int(_gauges()[0]) == board.state.feast_stack, "초기화하면 게이지가 엔진 값으로 맞는다")
	expect(board.get_node_or_null("FeastMeatDrop") == null, "초기화하면 고기 연출이 사라진다")
	await _settle()


func _victory() -> void:
	board.instant_roll_for_test = true
	board._reset_presentation()
	board._announcer.cancel()
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	expect(preload("res://scenes/law_victory_prelude.gd").board_stage("LAW_02") == preload("res://scenes/beast_feast_stage.gd"), "수인 숲의 LAW_02는 대잔치 무대를 쓴다")
	var law: VictoryLaw = LawRegistry.create("LAW_02") as VictoryLaw
	var cut := VictoryCutscene.new()
	layer.add_child(cut)
	cut.setup(VictoryCutscene.MODE_LAW, Color("ffd43b"), AvatarCombatArt.texture(&"avatar_01", &"victory"), null, "특", "", law.description, "테스터")
	cut.set_law_context("LAW_02", Vector2(683, 335), &"avatar_01", "테스터", 1)
	cut.play()
	cut.set_process(false)
	cut._spot_view = -1.0
	for at: float in [0.8, 1.6, 2.35]:  # 도입 무대
		cut._intro_view = at
		cut.set_time(0.0)
		await _frames(2)
		await snap("04_victory_%03d" % int(at * 100))
	cut._intro_view = -1.0
	for at: float in [0.3, 2.1]:  # 승리 화면
		cut.set_time(at)
		await _frames(2)
		await snap("05_poster_%03d" % int(at * 100))
	expect(cut.headline_text() == "BEAST VILLAGE\nFEAST!", "승리 제목 (%s)" % cut.headline_text())
	expect(cut.title_screen_bounds().end.x < root.get_visible_rect().size.x, "승리 제목이 화면 안에 들어온다")
	cut.cancel()
	layer.queue_free()
	await process_frame
