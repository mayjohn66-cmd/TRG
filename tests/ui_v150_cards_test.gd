extends SceneTree
# File: tests/ui_v150_cards_test.gd
# Role: 1.5.0 M4 화면 - 단체 이동 카드(배너 → 모든 말 동시 이동 → 정산), 트릭 대상 고르기·표시·복귀, 코너 고르기, 초증강 셔플·역주행, 연출 비우기, 승리 무대 2종.
#       V150_CAPTURE=폴더 를 주면 화면을 PNG로 남긴다 (렌더러가 있을 때만).

var board: MainBoard = null
var failures: Array[String] = []
var checks: int = 0
var _out: String = OS.get_environment("V150_CAPTURE")


func _initialize() -> void:
	_run.call_deferred()


func expect(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures.append(message)
		printerr("V150_CARDS_UI_FAIL: " + message)


func snap(shot: String) -> void:
	if _out == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_out, shot, L10n.current_lang])


func _frames(count: int) -> void:
	for _frame: int in count:
		await process_frame


func _run() -> void:
	ReleaseGate.preview = true
	GameSession.audio_muted = true
	L10n.install()
	if OS.get_environment("V150_LANG") != "":
		L10n.set_language(OS.get_environment("V150_LANG"))
	await _open()
	await _omr()
	await _rooftop()
	await _trick()
	await _reset_midway()
	await _shuffle()
	await _reverse()
	_balance()
	board.queue_free()
	await process_frame
	_law_stages()
	await process_frame
	print("V150_CARDS_UI %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _open() -> void:
	board = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await _frames(3)
	board._bot.set_enabled(false)
	board.manager.set_process(false)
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


## 1번 자리의 차례 시작(카드를 낼 수 있는 때)으로 되돌리고 말·손패를 비운다.
func _prepare() -> void:
	board.instant_roll_for_test = true
	board._announcer.cancel()
	board._reset_presentation()
	board._announced_round = 5
	board._fx_until_msec = 0
	var state: GameState = board.state
	state.round_number = 5
	board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
	board.manager.current_turn_index = board.manager.player_order.find(1)
	board.manager._card_played_this_turn = false
	state.match_rules["trap_reveal"] = false
	for pawn: PlayerPawn in state.pawns:
		pawn.current_tile_idx = 0
		pawn.has_left_start = false
		pawn.ward = false
		pawn.step_history.clear()
	for tile: TileNode in state.board.tiles:
		for attachment: TileAttachment in tile.attachments.duplicate():
			if attachment.attachment_id.begins_with("TRP"):
				tile.remove_attachment(attachment)
	for player_id: Variant in state.hands.keys():
		(state.hands[player_id] as Array).clear()
	board._refresh_all()
	await _frames(2)


func _place(pawn_id: int, tile: int) -> void:
	var pawn: PlayerPawn = board.state.get_pawn(pawn_id)
	pawn.current_tile_idx = tile
	pawn.has_left_start = true
	pawn.step_history.assign([tile])


func _view(pawn_id: int) -> Node2D:
	return board._pawn_views[pawn_id]


func _home(pawn_id: int) -> Vector2:
	return board._pawn_position(board.state.get_pawn(pawn_id))


func _stage() -> V150BoardFX:
	return board.get_node_or_null("V150BoardFX") as V150BoardFX


func _await_stage(limit: float = 8.0) -> V150BoardFX:
	var until: int = Time.get_ticks_msec() + int(limit * 1000.0)
	while _stage() == null and Time.get_ticks_msec() < until:
		await process_frame
	return _stage()


func _settle(limit: float = 15.0) -> void:
	var until: int = Time.get_ticks_msec() + int(limit * 1000.0)
	while board._presentation_active() and Time.get_ticks_msec() < until:
		await process_frame
	expect(not board._presentation_active(), "연출 큐가 끝까지 비워진다")
	await create_timer(0.6).timeout


func _give(card_id: StringName) -> void:
	(board.state.hands[1] as Array).append(card_id)
	board.ai_mode = true
	board.local_player_id = 1
	board._refresh_all()
	await _frames(2)
	board.instant_roll_for_test = false


## 모든 말이 배너 동안 제자리에 있고, 이동 단계에서 함께 움직이고, 끝나면 규칙이 정한 자리에 있는지 본다.
func _watch(stage: V150BoardFX, moving: Array[int], label: String) -> void:
	var before: Dictionary = {}
	for id: int in moving:
		before[id] = _view(id).position
	await snap(label + "_1_banner")
	while is_instance_valid(stage) and not stage.complete and stage.elapsed < stage.start_at() * 0.7:
		await process_frame
	if stage.start_at() > 0.5:
		for id: int in moving:
			expect(_view(id).position.distance_to(before[id]) < 6.0, "%s: 배너가 나오는 동안 %d번 말은 제자리다" % [label, id])
	await snap(label + "_2_banner")
	var middle: float = lerpf(stage.start_at(), stage.stop_at(), 0.5)
	while is_instance_valid(stage) and not stage.complete and stage.elapsed < middle:
		await process_frame
	if is_instance_valid(stage) and stage.elapsed < stage.stop_at() - 0.05:
		for id: int in moving:
			expect(_view(id).position.distance_to(before[id]) > 6.0, "%s: %d번 말도 같은 때에 움직인다" % [label, id])
	await snap(label + "_3_moving")
	while is_instance_valid(stage) and not stage.complete:
		await process_frame


func _omr() -> void:
	await _prepare()
	_place(11, 4)
	_place(12, 10)
	_place(21, 5)
	_place(22, 20)
	await _give(&"ACT_29")
	board._on_card_pressed(1, &"ACT_29")
	await _frames(2)
	expect(board._choice_overlay != null and (board._choice_overlay.options as Array).size() == 2, "OMR: 앞·뒤 방향을 고른다")
	await create_timer(0.3).timeout
	await snap("omr_0_choice")
	board._on_choice_picked(1, board._play_card_with.bind(1, &"ACT_29", "direction"))
	expect(board.state.get_pawn(11).current_tile_idx == 5 and board.state.get_pawn(12).current_tile_idx == 11, "OMR: 규칙은 바로 정해진다")
	var stage := await _await_stage()
	expect(stage != null and stage.kind == &"omr" and stage.arrow == 1, "OMR: 전용 연출이 나온다")
	if stage == null:
		return
	expect(stage._pawns.size() == 4, "OMR: 트랙 위 네 말이 함께 움직인다 (%d)" % stage._pawns.size())
	expect(not board._announcer.holding(), "OMR: 카드 알림이 끝난 뒤에 배너가 나온다")
	await _watch(stage, [11, 12, 21, 22], "omr")
	await _settle()
	for id: int in [11, 12, 21, 22]:
		expect(_view(id).position.distance_to(_home(id)) < 8.0, "OMR: %d번 말이 도착 자리에 있다" % id)
	expect(_stage() == null, "OMR: 연출 노드가 남지 않는다")


func _rooftop() -> void:
	await _prepare()
	_place(11, 9)
	_place(21, 6)
	_place(22, 10)
	_place(12, 20)
	await _give(&"ACT_34")
	board._on_card_pressed(1, &"ACT_34")
	await _frames(2)
	expect(board._tile_pick_active, "옥상: 코너 칸을 고른다")
	var open: Array[int] = []
	for index: int in BoardSpec.tile_count:
		if (board._pick_marks[index] as CanvasItem).visible:
			open.append(index)
	expect(open.has(8) and open.all(func(tile: int) -> bool: return tile in [8, 16, 24]), "옥상: 고를 수 있는 칸은 코너뿐 (%s)" % [open])
	await create_timer(0.3).timeout
	await snap("roof_0_pick")
	board._cancel_tile_pick()
	board._act(&"play_card", {"player_id": 1, "card_id": &"ACT_34", "tile": 8})
	var stage := await _await_stage()
	expect(stage != null and stage.kind == &"rooftop" and stage._pawns.size() == 3, "옥상: 앞뒤 3칸의 말 셋을 끌어온다")
	if stage == null:
		return
	await _watch(stage, [11, 21, 22], "roof")
	await _settle()
	var stayed: Array = [11, 21, 22].filter(func(id: int) -> bool: return board.state.get_pawn(id).has_left_start)
	expect(stayed.size() == 1, "옥상: 한 말만 남는다 (%s)" % [stayed])
	for id: int in [11, 21, 22, 12]:
		if board.state.get_pawn(id).has_left_start:
			expect(_view(id).position.distance_to(_home(id)) < 8.0, "옥상: %d번 말이 도착 자리에 있다" % id)


func _mark(player_id: int) -> TrickMark:
	var host: Control = board._pawn_bar if player_id == board.local_player_id else board._profiles[player_id]["avatar"]
	return host.get_node_or_null("TrickMark") as TrickMark


func _trick() -> void:
	await _prepare()
	_place(11, 9)
	await _give(&"ACT_30")
	board._on_card_pressed(1, &"ACT_30")
	await _frames(2)
	expect(board._choice_overlay != null and not (board._choice_overlay.options as Array).is_empty(), "트릭: 대상을 고른다")
	await create_timer(0.3).timeout
	await snap("trick_0_choice")
	board._on_choice_picked(2, board._play_card_with.bind(1, &"ACT_30", "target_player"))
	expect(board.state.tool_tricks.has(2), "트릭: 다음 차례에 바뀔 도구가 정해진다")
	expect(_mark(2) == null, "트릭: 카드 연출이 나오기 전에는 표시가 없다")
	var until: int = Time.get_ticks_msec() + 9000
	while board.get_node_or_null("TrickFlip") == null and Time.get_ticks_msec() < until:
		await process_frame
	expect(board.get_node_or_null("TrickFlip") != null, "트릭: 도구가 뒤집히는 연출이 나온다")
	await create_timer(1.1).timeout
	await snap("trick_1_flip")
	await _settle()
	expect(_mark(2) != null and _mark(2).tool_id == StringName(board.state.tool_tricks[2]), "트릭: 바뀔 도구가 프로필에 남는다")
	expect(board.get_node_or_null("TrickFlip") == null, "트릭: 날아간 동전은 사라진다")
	await snap("trick_2_mark")
	board.state.tool_tricks[1] = &"SLOT_777"
	board._refresh_all()
	await _frames(3)
	expect(_mark(1) != null, "트릭: 내가 걸리면 기물 독에 표시된다")
	await snap("trick_3_mine")
	board.state.tool_tricks.clear()
	board._refresh_all()
	await _frames(2)
	expect(_mark(2) == null and _mark(1) == null, "트릭: 풀리면 표시가 사라진다")


## 연출 도중 판을 비워도 말이 떠 있지 않고 함정이 숨은 채로 남지 않는다.
func _reset_midway() -> void:
	await _prepare()
	_place(11, 4)
	_place(21, 14)
	await _give(&"ACT_29")
	board._act(&"play_card", {"player_id": 1, "card_id": &"ACT_29", "direction": -1})
	var stage := await _await_stage()
	while is_instance_valid(stage) and stage.elapsed < stage.start_at() + 0.15:
		await process_frame
	await snap("omr_back")
	board._reset_presentation()
	await create_timer(0.8).timeout
	expect(_stage() == null, "비우기: 연출 노드가 사라진다")
	for id: int in [11, 21]:
		expect(_view(id).position.distance_to(_home(id)) < 8.0 and absf(_view(id).rotation) < 0.05, "비우기: %d번 말이 제자리에 선다" % id)


func _pick_super(effect: StringName) -> void:
	board.instant_roll_for_test = false
	board._draft_open = true
	board.manager.current_state = TurnManager.State.PHASE_ROUND_START
	board._pick_serial += 1
	board._draft_deferred.clear()
	board._super_changes.clear()
	SuperAugments.apply(effect, board.state, 1)
	for definition: AugmentDef in AugmentRegistry.all():
		if definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE and definition.payload == effect:
			board._on_super_picked(1, definition.augment_id)
	board._refresh_all()


func _release_draft() -> void:
	board._draft_open = false
	board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
	board._release_draft_deferred()


func _shuffle() -> void:
	await _prepare()
	for spot: Array in [[11, 4], [12, 10], [21, 15], [22, 20]]:
		_place(spot[0], spot[1])
	board.state.place_attachment(6, TrapMine.new(1))
	board.state.place_attachment(17, TrapMine.new(2))
	board._refresh_all()
	await _frames(3)
	_pick_super(SuperAugments.BOARD_SHUFFLE)
	var hidden: Array = board._trap_pending.keys()
	expect(hidden.size() == 2, "셔플: 옮겨 간 함정은 내려앉기 전까지 숨는다 (%s)" % [hidden])
	_release_draft()
	var stage := await _await_stage()
	expect(stage != null and stage.kind == &"shuffle" and stage._pawns.size() == 4 and stage._traps.size() == 2, "셔플: 말 4개와 함정 2개가 함께 돈다")
	if stage == null:
		return
	var known: int = stage._traps.filter(func(trap: Dictionary) -> bool: return trap["texture"] != null).size()
	expect(known == 1, "셔플: 상대의 숨은 함정은 정체를 보이지 않는다 (%d)" % known)
	await _watch(stage, [11, 12, 21, 22], "shuffle")
	await _settle()
	expect(board._trap_pending.is_empty(), "셔플: 함정이 새 자리에 나타난다")
	for id: int in [11, 12, 21, 22]:
		expect(_view(id).position.distance_to(_home(id)) < 8.0, "셔플: %d번 말이 새 자리에 있다" % id)
	await snap("shuffle_4_end")


func _reverse() -> void:
	await _prepare()
	_place(11, 9)
	_place(21, 15)
	_pick_super(SuperAugments.REVERSE_ROUND)
	expect(not board._reverse_round_visible(), "역주행: 연출이 나오기 전에는 배지가 그대로다")
	_release_draft()
	var stage := await _await_stage()
	expect(stage != null and stage.kind == &"reverse" and stage._track.size() == BoardSpec.tile_count - 1, "역주행: 길을 따라 물결이 지나간다")
	while is_instance_valid(stage) and not stage.complete and stage.elapsed < 0.55:
		await process_frame
	await snap("reverse_1_wave")
	await _settle()
	board._refresh_all()
	await _frames(2)
	expect(board._reverse_round_visible() and board._phase_badge._label.text.begins_with("◀◀"), "역주행: 단계 배지가 역주행을 알린다 (%s)" % board._phase_badge._label.text)
	await snap("reverse_2_badge")
	board.state.round_number += 1
	board._refresh_all()
	await _frames(2)
	expect(not board._phase_badge._label.text.begins_with("◀◀"), "역주행: 다음 라운드에는 배지가 돌아온다")


func _balance() -> void:
	board._on_event(&"law_balance", {"player_id": 1, "pawns": [11, 21], "value": 1, "goal": 2})
	expect(board._law_cause_tiles.get("1:LAW_12", []).size() == 2, "완벽한 균형: 두 말의 칸이 원인으로 남는다")


## 저울은 달성 순간에 정확히 수평이고, 두 무대 모두 정해진 시각에 끝난다.
func _law_stages() -> void:
	var scale_stage := preload("res://scenes/perfect_balance_stage.gd")
	expect(absf(scale_stage.tilt(0.9)) > 0.02, "저울: 처음에는 기울어 있다")
	expect(absf(scale_stage.tilt(scale_stage.IMPACT_AT)) < 0.002, "저울: 달성 순간 완벽한 수평 (%f)" % scale_stage.tilt(scale_stage.IMPACT_AT))
	expect(VictoryLaw.BALANCE_GAP == 16, "저울: 16칸 간격")
	var theme := preload("res://scenes/law_victory_theme.gd")
	for law_id: String in ["LAW_12", "LAW_13"]:
		expect(theme.THEMES.has(law_id) and theme.COMIC_TITLES.has(law_id), "%s 승리 화면 설정이 있다" % law_id)
