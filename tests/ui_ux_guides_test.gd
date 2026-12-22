extends SceneTree
# File: tests/ui_ux_guides_test.gd
# Role: HANDOFF-059 UX-01~08 화면 안내 시험. 이 파일에 항목별 시나리오를 모은다.
#       UX-01: 굴림 보정이 하나라도 붙으면 [기본 ± 보정 = 최종] 칩이 뜨고, 말 고르기 미리보기의 [기본]이 굴림 보정까지 풀린다.
#       UX-05: 보드연성진 경보 중이면 법전 배지가 [다음 내 차례 끝까지 유지!].
#       UX-06: 못 쓰는 카드는 가운데 한 줄 사유, 타일 고르기 바에 제외 조건 + [취소], 공용 손패 동안 손패 위 안내 줄.
#       UX-07: 다단계 도구를 쓰는 중 남은 3초 안이면 [시간이 끝나면 현재 N칸으로 자동 이동해요].
#       UX-08: 역주행 말 [재완주 필요] 칩 · Lv.6 용암 규칙 배너 · 온라인 [AI 대타] 이름.
#       겹침 조율: 용암 배너 아래로 첫 판 팁, 결과 배너 아래로 굴림 식 칩.
#       UX-02: 방어 카드를 쥐고도 팝업 없이 날아간 말 위에 이유 꼬리표(UndefendedTag)가 뜬다.

var board: MainBoard = null
var failures: Array[String] = []
var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func expect(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		printerr("UI_UX_GUIDES_FAIL: " + message)


func _run() -> void:
	board = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await process_frame
	await process_frame
	board._bot.set_enabled(false)
	board.manager._draft_offers.clear()
	board.manager._draft_picks.clear()
	board._close_draft_overlay()
	board._close_opening()
	board._intro_pending = false
	board._announcer.cancel()
	board._reset_presentation()
	await _ux01_formula()
	await _ux02_undefended()
	await _ux05_law_badges()
	await _ux06_guides()
	await _ux07_timeout_notice()
	await _ux08_hidden_states()
	await _overlap_coordination()
	board.queue_free()
	await process_frame
	if failures.is_empty():
		print("UI_UX_GUIDES_OK")
	quit(0 if failures.is_empty() else 1)


func _chip_text() -> String:
	var chip: Node = board.get_node_or_null("RollFormulaChip")
	if chip == null:
		return ""
	var text: String = ""
	for label: Node in chip.find_children("*", "Label", true, false):
		text += (label as Label).text
	return text


func _ux01_formula() -> void:
	board.instant_roll_for_test = false
	board._fx_until_msec = 0
	var player: int = board.manager.current_player_id()
	# 엔진이 보내는 순서 그대로: 굴림 요약 예약 → 같은 굴림의 보정 이벤트들 (메죵 -1 → 가속 보너스(코너 +2) → 템포 업 +2)
	board._enqueue_roll_summary({"player_id": player, "result": {"steps": 5}})
	board._on_event(&"roll_penalized", {"player_id": player, "from": 5, "to": 4, "amount": 1})
	board._on_event(&"roll_boosted", {"player_id": player, "from": 4, "to": 6, "corner": 2, "permanent": 0, "bonus": 0, "collect": 0, "gauge": 0})
	board._on_event(&"tempo_boosted", {"player_id": player, "from": 6, "to": 8, "level": 1})
	var seen: String = ""
	for _frame: int in 240:
		await process_frame
		seen = _chip_text()
		if seen != "":
			break
	expect(seen.contains("기본 5") and seen.contains("- 방해령 메죵 1") and seen.contains("+ 도착 칸 버프 2") and seen.contains("+ 템포 업 2") and seen.contains("총 8칸"), "UX-01: 합산 식 칩 [%s]" % seen)
	var formula: Dictionary = board._roll_formula_for(player, 8)
	expect(int(formula.get("raw", -1)) == 5 and (formula.get("terms", []) as Array).size() == 3, "UX-01: 말 고르기 미리보기가 쓸 식이 남는다 (%s)" % formula)
	var text: String = MainBoard.move_breakdown_text(int(formula["raw"]), ["퀸 +2칸"], 0, -1, false, formula["terms"])
	expect(text == "기본 5 - 방해령 메죵 1 + 도착 칸 버프 2 + 템포 업 2 + 퀸 2 = 총 10칸 이동", "UX-01: 미리보기 식 [%s]" % text)
	expect(board._roll_formula_for(player, 5).is_empty(), "UX-01: 다른 눈금에는 식을 붙이지 않는다")
	board.state.turn_serial += 1
	expect(board._roll_formula_for(player, 8).is_empty(), "UX-01: 지난 차례의 식은 쓰지 않는다")
	board.instant_roll_for_test = true


func _tags() -> Array:
	var out: Array = []
	for node: Node in board.find_children("UndefendedTag*", "", true, false):
		out.append(node)
	return out


func _ux02_undefended() -> void:
	board._reset_presentation()
	board.instant_roll_for_test = false
	board._fx_until_msec = 0
	var victim_owner: int = 2
	board.state.hands[victim_owner].append(&"CNT_09")
	var victim: PlayerPawn = null
	for pawn: PlayerPawn in board.state.pawns_of(victim_owner):
		victim = pawn
		break
	victim.current_tile_idx = 10
	victim.step_history = [9, 10] as Array[int]
	victim.has_left_start = true
	board.state.sync_stack_position(victim)
	board.state.send_unblockable(victim, 1, &"neutral")
	var found: Array = []
	for _frame: int in 240:
		await process_frame
		found = _tags()
		if not found.is_empty():
			break
	expect(not found.is_empty(), "UX-02: 막을 수 없는 사출에 이유 꼬리표가 뜬다")
	if not found.is_empty():
		expect(StringName((found[0] as Node).get_meta("reason", &"")) == &"neutral", "UX-02: 꼬리표 이유는 중립 (%s)" % (found[0] as Node).get_meta("reason", &""))
	board.state.hands[victim_owner].clear()
	board.instant_roll_for_test = true


func _ux05_law_badges() -> void:
	board.state.rulebook.enqueue_law(LawRegistry.create("LAW_05"))
	var viewer: int = board._law_view_player()
	var other: int = board.state.player_ids[1] if board.state.player_ids[0] == viewer else board.state.player_ids[0]
	board.state.siege_armed[viewer] = board.state.round_number
	board._refresh_laws()
	await process_frame
	var slot: int = board.state.rulebook.active_laws_queue.size() - 1
	expect(board._law_near[slot].text == "[다음 내 차례 끝까지 유지!]", "UX-05: 경보 중 유지 배지 [%s]" % board._law_near[slot].text)
	await process_frame
	var near: Label = board._law_near[slot]
	var name_label: Label = board._law_labels[slot]
	var badge_bottom: float = near.get_global_rect().end.y
	expect(badge_bottom <= name_label.get_global_rect().position.y + 2.0, "겹침 조율 ⓐ: 배지가 법전 이름 줄 위로 올라간다 (배지 끝 %.0f, 이름 시작 %.0f)" % [badge_bottom, name_label.get_global_rect().position.y])
	board.state.siege_armed.erase(viewer)
	board.state.siege_armed[other] = board.state.round_number
	board._refresh_laws()
	expect(board._law_near[slot].text != "[다음 내 차례 끝까지 유지!]" or not board._law_near[slot].visible, "UX-05: 남의 경보는 내 배지가 아니다")
	board.state.siege_armed.clear()
	board._set_law_near(slot, 2)
	expect(board._law_near[slot].text == "[차례 끝 달성 예정!]", "UX-05: 정산 대기 배지 [%s]" % board._law_near[slot].text)
	board._set_law_near(slot, 0)


func _ux06_guides() -> void:
	var player: int = board.manager.current_player_id()
	board._center_banner.visible = false
	board._on_card_pressed(player, &"CNT_09")
	expect(board._center_banner.visible and board._center_label.text.contains("방어 팝업"), "UX-06: 방어 카드를 밖에서 누르면 가운데 사유 [%s]" % board._center_label.text)
	board.state.hands[player].append(&"TRP_02")
	for _frame: int in 900:
		if not board._ui_busy():
			break
		await process_frame
	board._begin_tile_pick(player, &"TRP_02")
	expect(board._tile_pick_active, "UX-06: 함정 고르기가 열린다")
	if board._tile_pick_active:
		expect(board._pick_banner.text.contains("제외:") and board._pick_cancel.visible, "UX-06: 타일 고르기 바에 제외 조건과 취소 [%s]" % board._pick_banner.text)
		board._cancel_tile_pick()
	board.state.hands[player].clear()
	board.state.rulebook.enqueue_law(LawRegistry.create("LAW_09"))
	SharedHand.start(board.state, player)
	board._refresh_hands()
	var notice: Label = board.get_node_or_null("SharedHandNotice") as Label
	expect(notice != null and notice.visible and notice.text.contains("공용 손패") and notice.text.contains("보류"), "UX-06: 공용 손패 안내 줄 [%s]" % (notice.text if notice != null else "없음"))
	board.state.hands[player].append(&"ACT_04")
	board._hand_open = true
	board._refresh_hands()
	expect(notice != null and not notice.visible, "겹침 조율: 손패를 펼치면 공용 손패 안내 줄을 숨긴다")
	board._hand_open = false
	board.state.hands[player].clear()
	board.state.super_status.erase(SharedHand.KEY)
	board._refresh_hands()
	expect(notice == null or not notice.visible, "UX-06: 공용 손패가 풀리면 안내 줄을 숨긴다")


func _ux07_timeout_notice() -> void:
	var player: int = board.manager.current_player_id()
	var saved_tool: BaseJudgmentTool = board.state.tools[player]
	var tool: BaseJudgmentTool = null
	for seed_value: int in range(900, 960):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		tool = ToolRegistry.create(&"DICE_PIRATE")
		tool.on_turn_begin(rng)
		tool.roll(rng)
		if tool.has_pending_state():
			break
	board.state.tools[player] = tool
	var saved_phase: TurnManager.State = board.manager.current_state
	var saved_left: float = board.manager.phase_time_left
	board.manager.current_state = TurnManager.State.PHASE_ROLL_WAIT
	board._timer_check.button_pressed = true
	board.manager.phase_time_left = 6.0
	board._update_time_pressure(0.016)
	var notice: Label = board.get_node_or_null("TimeoutNotice") as Label
	expect(notice == null or not notice.visible, "UX-07: 3초 전에는 안내가 없다")
	board.manager.phase_time_left = 2.5
	board._update_time_pressure(0.016)
	notice = board.get_node_or_null("TimeoutNotice") as Label
	var want: String = "시간이 끝나면 현재 %d칸으로 자동 이동해요" % tool.pending_steps()
	expect(notice != null and notice.visible and notice.text == want, "UX-07: 남은 3초 안내 [%s] (기대 %s)" % [notice.text if notice != null else "없음", want])
	board.state.tools[player] = saved_tool
	board.manager.current_state = saved_phase
	board.manager.phase_time_left = saved_left
	board._timer_check.button_pressed = false
	board._update_time_pressure(0.016)
	expect(notice == null or not notice.visible, "UX-07: 단계가 바뀌면 안내를 숨긴다")


func _ux08_hidden_states() -> void:
	var pawn: PlayerPawn = board.state.pawns_of(board.state.player_ids[0])[0]
	pawn.current_tile_idx = 3
	pawn.step_history = [3] as Array[int]
	pawn.has_left_start = true
	pawn.retreated_run = true
	board.state.sync_stack_position(pawn)
	board._refresh_pawns()
	await process_frame
	await process_frame
	var view: Node = board._pawn_views.get(pawn.entity_id)
	var token: Node = null
	if view != null:
		for found: Node in view.find_children("*", "PawnToken", true, false):
			token = found
			break
	expect(token != null and str(token.get("_signature")).contains("retreat=true"), "UX-08: 재완주 칩 상태가 말 그림에 반영된다 (%s)" % (str(token.get("_signature")) if token != null else "없음"))
	pawn.retreated_run = false
	board._show_lava_rules()
	var banner: Node = board.get_node_or_null("LavaRulesBanner")
	var banner_text: String = ""
	if banner != null:
		for label: Node in banner.find_children("*", "Label", true, false):
			banner_text += (label as Label).text
	expect(banner_text.contains("Lv.6 용암") and banner_text.contains("함정 비공개"), "UX-08: 용암 규칙 배너 [%s]" % banner_text)
	expect(MainBoard.profile_sub_name("모모") == "[AI 대타] 모모", "UX-08: AI 대타 이름 [%s]" % MainBoard.profile_sub_name("모모"))


func _overlap_coordination() -> void:
	board.instant_roll_for_test = false
	board._show_lava_rules()
	var lava: Control = board.get_node_or_null("LavaRulesBanner") as Control
	board._show_first_match_tip()
	await process_frame
	var tip: CanvasLayer = board.get_node_or_null("FirstMatchTip") as CanvasLayer
	if lava != null and tip != null:
		var panel: Control = tip.get_child(0) as Control
		for _frame: int in 40:
			await process_frame
		expect(panel.position.y >= lava.position.y + lava.size.y, "겹침 조율: 첫 판 팁이 용암 배너 아래 (팁 %.0f, 배너 끝 %.0f)" % [panel.position.y, lava.position.y + lava.size.y])
		tip.queue_free()
	else:
		expect(false, "겹침 조율: 용암 배너·첫 판 팁이 만들어진다")
	board._show_center_banner("시험 결과\n6칸 확정", Color.WHITE)
	board._show_roll_formula_chip("기본 5 + 템포 업 2 = 총 7칸 이동")
	var chip: Control = board.get_node_or_null("RollFormulaChip") as Control
	var banner_bottom: float = board._center_banner.position.y + board._center_banner.size.y
	expect(chip != null and chip.position.y >= banner_bottom, "겹침 조율: 식 칩이 결과 배너 아래 (칩 %.0f, 배너 끝 %.0f)" % [chip.position.y if chip != null else -1.0, banner_bottom])
	board.instant_roll_for_test = true
	board._pick_banner.text = "시험 고르기 바\n둘째 줄"
	board._pick_banner.visible = true
	board._pick_banner.reset_size()
	var top: float = board.siren_top(52.0)
	expect(top >= board._pick_banner.position.y + board._pick_banner.size.y, "겹침 조율: 고르기 중 사이렌은 바 아래 (%.0f)" % top)
	board._pick_banner.visible = false
	expect(is_equal_approx(board.siren_top(52.0), 52.0), "겹침 조율: 고르기가 없으면 사이렌은 원래 높이")
