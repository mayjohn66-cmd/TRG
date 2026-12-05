## 1.4.0 판정 도구 4종 결과 연출 (V140ToolView): 굴림 결과가 화면에 그대로 보이고, 확정 전에는 결과 글을 숨기며, 효과음 큐가 결과와 맞는다.
extends SceneTree

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var presenter := RollPresenter.new()
	root.add_child(presenter)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for tool_id: StringName in V140ToolView.KINDS:
		expect(RollPresenter.SUPPORTED.has(tool_id), "%s 연출 지원" % tool_id)
		for attempt: int in 12:
			var tool: BaseJudgmentTool = ToolRegistry.create(tool_id)
			var rolled: RollResult = tool.roll(rng)
			var result: Dictionary = rolled.to_dict() if rolled.has_method("to_dict") else {"steps": rolled.steps, "details": rolled.details, "can_continue": rolled.can_continue, "ends_turn": rolled.ends_turn, "reroll": rolled.reroll}
			presenter.play(tool_id, result)
			presenter.set_process(false)
			var settle: float = float(V140ToolView.SETTLE_AT[tool_id])
			presenter._update(settle - 0.05)
			expect(presenter._die_label.modulate.a < 0.5, "%s: 확정 전에는 결과 글을 숨긴다" % tool_id)
			presenter._update(settle + 0.01)
			var caption: String = V140ToolView.caption(tool_id, rolled.details, rolled.steps, rolled.can_continue)
			expect(caption != "" and presenter.last_display != "", "%s: 확정 뒤 결과가 보인다 (%s)" % [tool_id, caption])
			var cues: Array = V140ToolView.sound_cues(tool_id, result)
			var bad: bool = cues.any(func(cue: Array) -> bool: return cue[1] in [&"bad", &"croc_bite", &"soda_burst"])
			expect(bad == (rolled.ends_turn and rolled.steps == 0), "%s: 턴 종료 결과에만 실패음" % tool_id)
			presenter.cancel()
	presenter.queue_free()
	await process_frame
	await _board_checks()
	await _take_out_checks()
	for failure: String in failures:
		printerr("V140_TOOLS_FAIL ", failure)
	if failures.is_empty():
		print("V140_TOOLS_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)


## 실제 보드: 도구별 버튼 이름 · 탄산캔 [바로 따기 2칸].
func _board_checks() -> void:
	root.size = Vector2i(1366, 768)
	var board: MainBoard = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	for f: int in 3:
		await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	var player: int = board.manager.current_player_id()
	var labels: Dictionary = {&"DICE_CROC": "이빨\n누르기", &"DICE_SODA": "캔\n흔들기", &"DICE_FUKUBIKI": "손잡이\n돌리기", &"DICE_KARAOKE": "노래\n부르기"}
	for tool_id: StringName in labels:
		board.state.tools[player] = ToolRegistry.create(tool_id)
		expect(board._roll_button_label(board.state.tools[player]) == labels[tool_id], "%s 굴리기 버튼 이름" % tool_id)
	var rolls: Array = []
	board.manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		if kind == &"roll_resolved":
			rolls.append(data))
	# 악어 룰렛: 이빨 고르기 창에서 고른 이빨로 판정
	board.state.tools[player] = ToolRegistry.create(&"DICE_CROC")
	(board.state.tools[player] as ToolCrocRoulette).arm(7, [0, 1, 2, 3, 4, 5, 6, 7])
	board._refresh_all()
	board._on_roll_pressed()
	await process_frame
	var modal: Node = board.find_child("TargetChoiceOverlay", true, false)
	expect(modal != null, "악어 룰렛: 이빨 고르기 창이 열린다")
	if modal != null:
		board._close_choice()
	if board.manager.current_state == TurnManager.State.PHASE_TURN_BEGIN:
		board._act(&"proceed")
	board._act(&"roll", {"tooth": 4})
	await process_frame
	expect(rolls.size() == 1 and (rolls[0]["result"]["details"]["teeth"] as Array).has(4), "고른 4번(0부터) 이빨로 판정 (%s)" % str(rolls))
	board.queue_free()
	await process_frame
	board = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	for f: int in 3:
		await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	player = board.manager.current_player_id()
	rolls.clear()
	board.manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		if kind == &"roll_resolved":
			rolls.append(data))
	board.state.tools[player] = ToolRegistry.create(&"DICE_SODA")
	board._refresh_all()
	expect(board._stop_button.visible and board._stop_button.text == L10n.tf("바로 따기 %d칸", [2]), "탄산캔: 흔들기 전에도 [바로 따기 2칸] (%s, %s)" % [board._stop_button.visible, board._stop_button.text])
	board._on_stop_pressed()
	for f: int in 3:
		await process_frame
	expect(rolls.size() == 1 and int(rolls[0]["result"]["steps"]) == 2 and not bool(rolls[0]["result"]["can_continue"]), "바로 따기: 2칸으로 굴림 확정 (%s)" % str(rolls))
	board.queue_free()
	await process_frame


## [꺼내기]: 1.4.0 도구 4종도 먼저 판 위에 꺼내 놓고, 내려놓은 그 자리에서 이빨·손잡이·캔·마이크를 다룬다.
func _take_out_checks() -> void:
	root.size = Vector2i(1366, 768)
	for tool_id: StringName in MainBoard.V140_TAKE_OUT:
		var board: MainBoard = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
		board.instant_roll_for_test = true
		root.add_child(board)
		for f: int in 3:
			await process_frame
		board._bot.set_enabled(false)
		board.manager.set_process(false)
		board.instant_roll_for_test = false
		var player: int = board.manager.current_player_id()
		var tool: BaseJudgmentTool = ToolRegistry.create(tool_id)
		board.state.tools[player] = tool
		board._refresh_all()
		expect(MainBoard.GATED_TAKE_OUT.has(tool_id) and board._needs_take_out(tool), "%s: 꺼내기 전" % tool_id)
		expect(board._roll_button.text == "꺼내기", "%s: 버튼은 [꺼내기] (%s)" % [tool_id, board._roll_button.text.replace("\n", " ")])
		expect(board._choice_overlay == null, "%s: 꺼내기 전에는 아무것도 놓여 있지 않다" % tool_id)
		if tool_id == &"DICE_SODA":
			expect(not board._stop_button.visible, "탄산캔: 꺼내기 전에는 [바로 따기]도 없다")
		board._on_roll_pressed()
		await process_frame
		var control := board._choice_overlay as V140DirectControl
		expect(control != null and control.on_board and control.tool_id == tool_id, "%s: 꺼내면 판 위에 놓인다" % tool_id)
		expect(not board._needs_take_out(tool), "%s: 한 번 꺼내면 다시 꺼내지 않는다" % tool_id)
		if control != null:
			expect(control.mouse_filter == Control.MOUSE_FILTER_IGNORE and not control.get_children().any(func(n: Node) -> bool: return n is ColorRect), "%s: 화면을 어둡게 가리지 않는다" % tool_id)
			for f: int in 30:
				await process_frame
			var center: Vector2 = control._panel.position + control._panel.size * 0.5
			expect(center.distance_to(board._board_center()) < 80.0, "%s: 판 한가운데에 내려놓는다 (%s / %s)" % [tool_id, center, board._board_center()])
			board._close_choice()
			await process_frame
			board._on_roll_pressed()
			await process_frame
			expect(board._choice_overlay is V140DirectControl, "%s: 닫았다가 다시 누르면 그 자리에서 다시 다룬다" % tool_id)
		board.queue_free()
		await process_frame
