extends SceneTree
# File: tests/ui_cause_order_test.gd
# Role: HANDOFF-058 원인 선행 · 결과 후행 (EDGE_CASE_SPEC 2.1 #7). 도착 칸 효과가 말을 더 움직여 적을 잡는 경우,
#       화면은 반드시 [① 원인 창/배지 (말은 효과 칸, 적은 그대로)] → [② 추가 이동] → [③ 처치] 순서로 보여 준다.
#       예전에는 자판기·가마솥·정령 연출이 이동이 다 끝난 뒤(move_resolved)에 떠서, 말이 먼저 +2칸 가서 적을 잡은 뒤 "+2칸 전진"이 떴다.

var board: MainBoard = null
var failures: Array[String] = []
var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		MatchPhase.early_peace_enabled = false  # 잡기 연출 검사: HANDOFF-087 1~3R 초반 보호는 test_match_phase가 본다
		_run()
	return false


func expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		printerr("UI_CAUSE_ORDER_FAIL: " + message)


func _run() -> void:
	# [보드, 효과 칸, 원인 표시를 찾는 방법, 추가 이동 칸수]
	await _scenario(&"monatium", 12, "vending", 2)
	await _scenario(&"belatien", 12, "cauldron", 2)
	await _scenario(&"spirit_mountain", 5, "spirit", 1)
	await _mobilize_scenario()
	VendingDrinks.forced = &""
	WitchPotions.forced = &""
	if board != null:
		board.queue_free()
		await process_frame
	if failures.is_empty():
		print("UI_CAUSE_ORDER_OK: cause -> follow-up move -> capture (vending soda, swift potion, wind spirit, mobilize)")
	quit(0 if failures.is_empty() else 1)


## 원인 연출이 화면에 떠 있는가.
func _cause_visible(kind: String) -> bool:
	match kind:
		"vending":
			return board.get_node_or_null("VendingPullModal") != null
		"cauldron":
			return board.get_node_or_null("CauldronBrewModal") != null
	var marker: String = L10n.t(MountainSpirits.name_of(MountainSpirits.WIND))
	for node: Node in board.get_tree().get_nodes_in_group(MainBoard.ONESHOT_FX_GROUP):
		if node.is_queued_for_deletion() or not (node is CanvasItem) or not (node as CanvasItem).is_visible_in_tree():
			continue
		for label: Node in [node] + node.find_children("*", "Label", true, false):
			if label is Label and (label as Label).text.contains(marker):
				return true
	return false


## 말 그림이 가장 가까이 있는 칸.
func _view_tile(pawn_id: int) -> int:
	var view: Node2D = board._pawn_views.get(pawn_id)
	var best: int = -1
	var best_distance: float = INF
	for tile: int in BoardSpec.tile_count:
		var distance: float = view.position.distance_to(board._tile_center(tile))
		if distance < best_distance:
			best_distance = distance
			best = tile
	return best


func _scenario(board_id: StringName, tile: int, kind: String, extra: int) -> void:
	if board != null:
		board.queue_free()
		await process_frame
	var saved_board: StringName = GameSession.board_id()
	GameSession.set_board(board_id)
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
	board._announcer.cancel()
	board._announced_round = board.state.round_number
	board._reset_presentation()
	board._fx_until_msec = 0
	var state: GameState = board.state
	VendingDrinks.forced = &"soda"
	WitchPotions.forced = &"swift"
	if board_id == &"spirit_mountain":
		state.spirits.clear()
		state.spirits[tile] = MountainSpirits.WIND
	var mine: PlayerPawn = state.get_pawn(11)
	var enemy: PlayerPawn = state.get_pawn(21)
	mine.current_tile_idx = tile - 2
	mine.has_left_start = true
	mine.step_history.assign([tile - 2])
	var target: int = tile + extra
	enemy.current_tile_idx = target
	enemy.has_left_start = true
	enemy.step_history.assign([target])
	for player_id: Variant in state.hands.keys():
		(state.hands[player_id] as Array).clear()  # 방어 카드 팝업 없이 바로 잡힌다
	board._refresh_all()
	board._announcer.cancel()
	for _frame: int in 3:
		await process_frame
	var enemy_home: Vector2 = (board._pawn_views[21] as Node2D).position
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = 1
	ctx.raw_roll = 2
	ctx.dice_value = 2
	board.instant_roll_for_test = false
	var report: MoveReport = MoveExecutor.execute(state, mine, ctx)
	var label: String = "%s %d번 칸" % [kind, tile]
	expect(tile in report.path and mine.current_tile_idx == target, "%s: 엔진은 효과 칸을 거쳐 %d번까지 간다 (%s → %d)" % [label, target, report.path, mine.current_tile_idx])
	expect(not enemy.has_left_start, "%s: 엔진에서는 적이 잡혔다" % label)
	var resolved: Dictionary = report.to_dict()
	resolved["player_id"] = 1
	board._on_event(&"move_resolved", resolved)
	var clock: int = 0
	var cause_at: int = -1
	var cause_mine_tile: int = -1
	var cause_enemy_still: bool = false
	var mine_past_at: int = -1
	var enemy_hit_at: int = -1
	var deadline: int = Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		clock += 1
		var enemy_view: Node2D = board._pawn_views[21]
		var enemy_moved: bool = not enemy_view.visible or enemy_view.position.distance_to(enemy_home) > 4.0
		if cause_at == -1 and _cause_visible(kind):
			cause_at = clock
			cause_mine_tile = _view_tile(11)
			cause_enemy_still = not enemy_moved
		if mine_past_at == -1 and _view_tile(11) > tile:
			mine_past_at = clock
		if enemy_hit_at == -1 and enemy_moved:
			enemy_hit_at = clock
		if cause_at != -1 and enemy_hit_at != -1 and not board._presentation_active():
			break
	expect(cause_at != -1, "%s: 원인 연출이 나온다" % label)
	expect(cause_mine_tile == tile, "%s: 원인이 뜰 때 말은 효과 칸(%d)에 있다 (화면 %d번)" % [label, tile, cause_mine_tile])
	expect(cause_enemy_still, "%s: 원인이 뜰 때 적 말은 아직 제자리 (처치 스포일러 없음)" % label)
	expect(mine_past_at != -1 and mine_past_at > cause_at, "%s: 추가 이동은 원인 연출 뒤에 시작한다 (원인 %d, 이동 %d프레임)" % [label, cause_at, mine_past_at])
	expect(enemy_hit_at != -1 and enemy_hit_at >= mine_past_at, "%s: 처치는 추가 이동 뒤 (이동 %d, 처치 %d프레임)" % [label, mine_past_at, enemy_hit_at])
	board.instant_roll_for_test = true
	GameSession.set_board(saved_board)


## 총동원령 (UX-04): 확인 창이 닫힌 뒤 원인 신호(나팔 동작 연출 또는 [총동원령!] 콜아웃)가 먼저 뜨고, 그 뒤에 대기 말이 2·3번 칸으로 출격한다.
func _mobilize_scenario() -> void:
	if board != null:
		board.queue_free()
		await process_frame
	var saved_start: int = GameEnums.draft_start
	var saved_preview: bool = ReleaseGate.preview
	ReleaseGate.preview = true  # 총동원령은 1.4.0 증강
	GameEnums.draft_start = 1
	board = load("res://scenes/main_board.tscn").instantiate()
	root.add_child(board)
	var manager: TurnManager = board.manager
	var marker: String = L10n.t(str(UtilityAugments.CALLOUTS[UtilityAugments.MOBILIZE]))
	var clock: int = 0
	var picked: bool = false
	var callout_at: int = -1
	var launch_at: int = -1
	var launched: Array[int] = []
	var review_seen: bool = false
	var review_closed_at: int = -1
	var deadline: int = Time.get_ticks_msec() + 40000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		clock += 1
		if board._review_overlay != null and is_instance_valid(board._review_overlay):
			review_seen = true
			board._on_review_confirm()
		elif review_seen and review_closed_at == -1:
			review_closed_at = clock
		if not picked and manager.current_state == TurnManager.State.PHASE_ROUND_START and manager.draft_pending_players().has(1) and not board._intro_blocks():
			for pawn: PlayerPawn in board.state.pawns:
				if pawn.owner_id == 1 and not pawn.has_left_start:
					launched.append(pawn.entity_id)
			(manager._draft_offers[1] as Array)[0] = UtilityAugments.MOBILIZE
			board._act(&"pick_augment", {"player_id": 1, "index": 0})
			picked = true
			launched = launched.slice(0, 2)
		if not picked:
			continue
		if callout_at == -1:
			# 원인 신호: 증강 동작 연출(나팔, 1.4.0 캡션 제거 뒤) 또는 콜아웃 글자
			var motion := board.get_node_or_null("AugmentActionMotion") as V140AugmentMotion
			if motion != null and motion.kind == &"mobilize" and motion.is_visible_in_tree() and not motion.is_queued_for_deletion():
				callout_at = clock
		if callout_at == -1:
			for node: Node in board.get_tree().get_nodes_in_group(MainBoard.ONESHOT_FX_GROUP):
				if node.is_queued_for_deletion() or not (node is CanvasItem) or not (node as CanvasItem).is_visible_in_tree():
					continue
				for label: Node in [node] + node.find_children("*", "Label", true, false):
					if label is Label and (label as Label).text.contains(marker):
						callout_at = clock
		if launch_at == -1:
			for id: int in launched:
				var view: Node2D = board._pawn_views.get(id)
				if view != null and view.visible and _view_tile(id) in UtilityAugments.MOBILIZE_TILES:
					launch_at = clock
		if callout_at != -1 and launch_at != -1:
			break
	GameEnums.draft_start = saved_start
	ReleaseGate.preview = saved_preview
	expect(picked, "총동원령: 증강을 골랐다")
	expect(callout_at != -1, "총동원령: 콜아웃이 뜬다")
	expect(launch_at != -1, "총동원령: 대기 말이 출격한다")
	expect(review_closed_at != -1 and callout_at >= review_closed_at, "총동원령: 콜아웃은 확인 창이 닫힌 뒤 (닫힘 %d, 콜아웃 %d프레임)" % [review_closed_at, callout_at])
	expect(callout_at != -1 and launch_at != -1 and callout_at <= launch_at, "총동원령: 콜아웃(%d프레임)이 출격(%d프레임)보다 먼저" % [callout_at, launch_at])
