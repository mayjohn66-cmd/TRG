# File: res://tests/ui_tool_card_fit_test.gd
# Class: (SceneTree 스크립트, class_name 없음)
# Role: HANDOFF-098 회귀 시험 - 상세 족보를 펼친 판정 도구 카드(전 도구 × 한·영·일 × PC/터치)가 안전 구역(172 ~ 656, 터치 616) 안에 머물고,
#       프로필·손패·[감정 표현]과 겹치지 않으며, [▲ 접기]가 카드 안에 보이고, 접으면 [감정 표현]이 돌아온다.
extends SceneTree

var failures: Array[String] = []
var checks: int = 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func frames(count: int) -> void:
	for _i: int in count:
		await process_frame


func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	root.size = Vector2i(1366, 768)
	for touch: bool in [false, true]:
		MobileSupport.force_touch = touch
		await _check_board(touch)
	MobileSupport.force_touch = false
	L10n.set_language("ko")
	for failure: String in failures:
		printerr("TOOL_CARD_FIT_FAIL ", failure)
	print("UI_TOOL_CARD_FIT: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _check_board(touch: bool) -> void:
	var board: MainBoard = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await frames(4)
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board._close_opening()
	var me: int = board.local_player_id
	var bottom: float = MainBoard.TOOL_CARD_BOTTOM_TOUCH if touch else MainBoard.TOOL_CARD_BOTTOM
	var scrolled: int = 0
	for lang: String in ["ko", "en", "ja"]:
		L10n.set_language(lang)
		for tool_id: StringName in ToolRegistry.ALL_IDS:
			var tag: String = "%s %s %s" % [tool_id, lang, "터치" if touch else "PC"]
			board.state.tools[me] = ToolRegistry.create(tool_id)
			board._tool_expanded = false
			board._refresh_all()
			board._emote_ready_msec = 0
			board._toggle_emote_picker()
			board._on_tool_toggle_pressed()
			await frames(3)
			var card: Rect2 = board._tool_board.get_global_rect()
			expect(card.position.y >= MainBoard.TOOL_CARD_TOP - 0.5 and card.end.y <= bottom + 0.5, "%s 카드가 안전 구역 안 (%s)" % [tag, card])
			expect(not board._emote_row.visible and not board._emote_picker.visible, tag + " 펼친 동안 감정 표현 숨김")
			var toggle: Rect2 = board._tool_toggle.get_global_rect()
			expect(card.grow(0.5).encloses(toggle) and toggle.size.y >= (44.0 if touch else 20.0), "%s [접기]가 카드 안에 온전히 보인다 (%s)" % [tag, toggle])
			expect(card.grow(0.5).encloses(board._tool_title.get_global_rect()), tag + " 도구 이름이 카드 안")
			if board._tool_body.size.y > board._tool_scroll.size.y + 1.0:
				scrolled += 1
				expect(board._tool_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and board._tool_scroll.size.y >= 40.0, tag + " 넘치는 본문은 스크롤로 볼 수 있다")
			for player_id: int in board._profiles:
				var root_node: Control = board._profiles[player_id]["panel"] as Control
				if root_node.visible:  # (내 프로필은 숨겨져 있다) 상대 차례에 커진 크기로 잰다
					root_node.scale = Vector2.ONE * MainBoard.PROFILE_TURN_SCALE
					expect(not card.intersects(root_node.get_global_rect()), "%s 프로필 P%d와 안 겹침 %s %s" % [tag, player_id, card, root_node.get_global_rect()])
			if board._hand_stack != null and board._hand_stack.visible:
				expect(not card.intersects(board._hand_stack.get_global_rect()), tag + " 손패와 안 겹침")
			board._on_tool_toggle_pressed()
			await frames(1)
			expect(board._emote_row.visible, tag + " 접으면 감정 표현이 돌아온다")
	print("UI_TOOL_CARD_FIT: %s 스크롤된 카드 %d" % ["터치" if touch else "PC", scrolled])
	# 본문 스크롤: 자리가 모자라면 이름 줄과 [접기]는 그대로 두고 본문만 줄어든다
	board.state.tools[me] = ToolRegistry.create(&"DICE_OMIKUJI")
	board._tool_expanded = true
	board._refresh_all()
	board._fit_tool_rules(300.0)  # (다음 프레임에 원래 한도로 되돌아가므로 바로 잰다)
	expect(board._tool_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO and board._tool_board.get_combined_minimum_size().y <= 301.0 and board._tool_toggle.visible, "낮은 한도에서는 본문만 스크롤 (%s)" % board._tool_board.size)
	# 도구가 바뀌어 접히면 감정 표현도 돌아온다
	board._tool_expanded = false
	board._refresh_all()
	expect(board._emote_row.visible, "카드가 접히면 감정 표현 복구")
	board.queue_free()
	await frames(2)
