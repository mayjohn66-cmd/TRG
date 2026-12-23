# File: res://tests/ui_ux_laws_test.gd
# Role: HANDOFF-096 (UX 심리학 법칙 2차, UX-10~15) 수용 시험 7항.
#       godot --headless --path . -s res://tests/ui_ux_laws_test.gd → UI_UX_LAWS_OK
extends SceneTree

const LANGS: Array[String] = ["ko", "en", "ja"]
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
		printerr("UI_UX_LAWS_FAIL: " + message)


func settle(count: int = 3) -> void:
	for _i: int in count:
		await process_frame


func _run() -> void:
	_codes()
	_loading()
	_augment_chips()
	await _hub()
	await _lobby()
	for touch: bool in [false, true]:
		MobileSupport.force_touch = touch
		root.size = Vector2i(844, 390) if touch else Vector2i(1366, 768)
		await _open_board()
		await _speed_button(touch)
		await _stop_spot(touch)
		await _reaction(touch)
		await _turn_focus()
		await _ai_hint()
		await _select_preview()
		await _aim_over_tool()  # 돌을 실제로 쏴 판을 바꾸므로 마지막에
		board.queue_free()
		await settle()
	MobileSupport.force_touch = false
	GameSession.game_speed = 1
	Engine.time_scale = 1.0
	L10n.set_language("ko")
	if failures.is_empty():
		print("UI_UX_LAWS_OK")
	quit(0 if failures.is_empty() else 1)


func _open_board() -> void:
	L10n.set_language("ko")
	GameSession.game_speed = 1
	board = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await settle()
	board._bot.set_enabled(false)
	board.manager._draft_offers.clear()
	board.manager._draft_picks.clear()
	board._close_draft_overlay()
	board._close_opening()
	board._intro_pending = false
	_quiet()
	board.manager.change_state(TurnManager.State.PHASE_TURN_BEGIN)
	_quiet()
	board._refresh_all()
	await settle()


func _quiet() -> void:
	board._announcer.cancel()
	board._reset_presentation()


## 화면에 보이는 것끼리 겹치지 않는다.
func _apart(a: Control, b: Control, what: String, gap: float = 0.0) -> void:
	expect(not a.get_global_rect().grow(gap).intersects(b.get_global_rect()), "%s 겹침 %s / %s" % [what, a.get_global_rect(), b.get_global_rect()])


# ① SpeedQuickButton -----------------------------------------------------------------------------------------------
func _speed_button(touch: bool) -> void:
	var quick: Button = board._speed_quick
	expect(quick.name == "SpeedQuickButton" and quick.is_visible_in_tree(), "혼자 하는 판에는 원탭 배속이 보인다")
	expect(quick.size.is_equal_approx(Vector2(96, 48) if touch else Vector2(68, 32)), "원탭 배속 크기 %s" % quick.size)
	expect(is_equal_approx(board._menu_button.position.x - quick.get_rect().end.x, 8.0), "[메뉴]와 간격 8px")
	for speed: int in [2, 3, 1]:
		board._last_tap_msec.clear()
		quick.pressed.emit()
		expect(GameSession.game_speed == speed and quick.text == "%dx ▶" % speed and is_equal_approx(Engine.time_scale, speed), "원탭 배속 %dx (%s)" % [speed, quick.text])
	board._last_tap_msec.clear()
	quick.pressed.emit()
	quick.pressed.emit()
	expect(GameSession.game_speed == 2, "300ms 안의 두 번째 누름은 무시한다 (%d)" % GameSession.game_speed)
	board._menu_button.pressed.emit()
	expect(board._speed_button.text == "배속 2x", "메뉴의 배속과 같은 값 (%s)" % board._speed_button.text)
	board._last_tap_msec.clear()
	board._speed_button.pressed.emit()
	expect(quick.text == "3x ▶", "메뉴에서 바꾸면 원탭 배속도 바뀐다 (%s)" % quick.text)
	board._toggle_menu()
	GameSession.net_active = true
	board._refresh_speed_button()
	expect(not quick.visible, "온라인 대전에서는 숨긴다")
	GameSession.net_active = false
	GameSession.game_speed = 1
	board._apply_game_speed()
	expect(quick.visible, "혼자 하는 판이면 다시 보인다")
	await settle()
	for player_id: Variant in board._profiles:
		var panel: Control = board._profiles[player_id].get("panel")
		if panel != null and panel.is_visible_in_tree():
			_apart(quick, panel, "원탭 배속과 프로필")
	for name_text: String in ["PhaseBadge", "RoundBar"]:
		var node: Control = board.find_child(name_text, true, false) as Control
		if node != null and node.is_visible_in_tree():
			_apart(quick, node, "원탭 배속과 " + name_text)


# ② 치킨게임 확정 버튼 ----------------------------------------------------------------------------------------------
func _stop_spot(touch: bool) -> void:
	var player: int = board.manager.current_player_id()
	var saved: BaseJudgmentTool = board.state.tools[player]
	var spots: Array[Rect2] = []
	for id: StringName in [&"REVOLVER", &"DICE_PIRATE", &"DICE_CROC", &"DICE_SODA"]:
		var tool: BaseJudgmentTool = ToolRegistry.create(id)
		board.state.tools[player] = tool
		var button: Button = null
		if tool is ToolCrocRoulette or tool is ToolSodaShake:
			board._open_v140_control(tool)
			button = (board._choice_overlay as V140DirectControl)._stop
		else:
			tool.set("_loaded" if id == &"REVOLVER" else "_armed", true)
			tool.set("accumulated", 12)  # 실제 진행 상태로 만들어 화면이 스스로 놓게 한다
			board.manager.current_state = TurnManager.State.PHASE_ROLL_WAIT
			button = board._stop_button
		for lang: String in LANGS:
			L10n.set_language(lang)
			if not board._choice_overlay is V140DirectControl:  # 직접 조작 창은 갱신하면 닫힌다
				_quiet()
				board._refresh_all()
			await settle()
			var rect: Rect2 = button.get_global_rect()
			expect(button.is_visible_in_tree(), "%s %s: 확정 버튼이 보인다" % [id, lang])
			var what: String = "%s %s %s" % [id, lang, "터치" if touch else "PC"]
			expect(absf(rect.get_center().x - board._board_center().x) <= 2.0, "%s: 확정 버튼은 가운데 (%s)" % [what, rect])
			expect(rect.size.y >= 48.0, "%s: 확정 버튼 높이 %s" % [what, rect.size])
			_apart(button, board._pawn_bar, what + " 확정 버튼과 기물 독", 9.0)
			_apart(button, board._hero_counter, what + " 확정 버튼과 칸수 카운터")
			if board._choice_overlay is V140DirectControl:
				var control: V140DirectControl = board._choice_overlay
				_apart(button, control._caption, what + " 확정 버튼과 안내", 9.0)
				_apart(button, control._cancel, what + " 확정 버튼과 취소")
				if control._turn.visible:
					_apart(button, control._turn, what + " 확정 버튼과 흔들기")
				expect(control.view.get_global_rect().end.y <= rect.position.y - 10.0, what + ": 소품은 확정 버튼보다 10px 이상 위")
				expect(control._cancel.get_global_rect().end.x <= board.get_viewport_rect().size.x, what + ": 취소가 화면 안")
			elif id == &"REVOLVER":
				_apart(button, board._fire_button, what + " 확정 버튼과 발사", 9.0)
			spots.append(rect)
		L10n.set_language("ko")
		board._close_choice()
		board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
	for rect: Rect2 in spots:
		expect(rect.position.distance_to(spots[0].position) <= 2.0, "네 도구의 확정 버튼은 모두 같은 자리 (%s / %s)" % [rect, spots[0]])
	board.state.tools[player] = saved
	board._refresh_all()
	await settle()


# ③ 방어 팝업 -------------------------------------------------------------------------------------------------------
func _reaction(touch: bool) -> void:
	var player: int = board.local_player_id
	for lang: String in LANGS:
		L10n.set_language(lang)
		board.manager._counter_offer = {"victim": player, "attack": -1, "cards": [&"CNT_02", &"CNT_16"], "resume": &"roll"}
		board._build_reaction_popup(player, "laws-%s" % lang)
		await process_frame
		var popup: Control = board._reaction_popup
		var use: Button = board._reaction_use_button
		var pass_button: Button = board._reaction_pass_button
		if popup == null or use == null or pass_button == null:
			expect(false, "방어 팝업이 바로 닫혔다 (%s)" % lang)
			continue
		expect(use.size.x >= 156.0 and is_equal_approx(use.size.y, 52.0 if touch else 44.0), "%s [발동!] 크기 %s" % [lang, use.size])
		expect(pass_button.size.x >= 116.0 and is_equal_approx(pass_button.size.y, 48.0 if touch else 40.0), "%s [그냥 맞기] 크기 %s" % [lang, pass_button.size])
		expect(pass_button.size.x < use.size.x and pass_button.size.y < use.size.y, "%s: 막는 버튼이 더 크다" % lang)
		var primary: StyleBoxFlat = use.get_theme_stylebox("normal") as StyleBoxFlat
		var ghost: StyleBoxFlat = pass_button.get_theme_stylebox("normal") as StyleBoxFlat
		expect(primary.border_width_left > ghost.border_width_left and primary.bg_color.s > 0.6 and ghost.bg_color.a < 0.3, "%s: Primary / Ghost 스타일" % lang)
		expect(board.get_viewport_rect().encloses(popup.get_rect()), "%s 방어 팝업이 화면 안 %s" % [lang, popup.get_rect()])
		board.manager._counter_offer = {}
		board._close_reaction_popup()
		await settle()
	L10n.set_language("ko")


# ④ 시작 화면 배지 --------------------------------------------------------------------------------------------------
func _hub() -> void:
	expect(str(PlayerSave.blank()["last_mode"]) == "" and str(PlayerSave.merge({"nickname": "옛 저장"}, PlayerSave.blank())["last_mode"]) == "", "옛 저장에는 마지막 모드가 없다 → 놀이터")
	expect(str(PlayerSave.merge({"last_mode": "해킹"}, {"last_mode": "quick"})["last_mode"]) == "quick", "모르는 모드 값은 버린다")
	GameSession.nickname = "TESTER"
	var before: String = str(PlayerSave.get_value("last_mode", ""))
	for entry: Array in [["", "TrainingCard", "추천"], ["train", "TrainingCard", "최근 플레이"], ["friend", "SecretCard", "최근 플레이"], ["quick", "QuickCard", "최근 플레이"]]:
		PlayerSave.set_value("last_mode", entry[0])
		var menu: Control = load("res://scenes/start_menu.tscn").instantiate()
		menu.change_scene_enabled = false
		root.add_child(menu)
		await settle()
		for lang: String in LANGS:
			L10n.set_language(lang)
			await settle(2)
			for card_name: String in ["TrainingCard", "SecretCard", "QuickCard"]:
				var card: Control = menu.find_child(card_name, true, false)
				var badge: Label = card.get_node("ModeBadge")
				var chosen: bool = card_name == entry[1]
				expect(badge.visible == chosen and (card.get_node("FocusRing") as Control).visible == chosen, "%s: %s 강조" % [entry, card_name])
				if chosen:
					expect(badge.text == entry[2], "배지 글자 %s" % badge.text)
					expect(not badge.get_global_rect().intersects((card.find_child("CardTitle", true, false) as Control).get_global_rect()), "%s 배지가 제목을 가리지 않는다" % lang)
					expect(lang == "ko" or L10n.t(entry[2]) != entry[2], "배지 번역 %s" % lang)
		L10n.set_language("ko")
		if entry[0] == "":
			menu.start_ai_game()
			expect(str(PlayerSave.get_value("last_mode", "")) == "train", "놀이터를 시작하면 기억한다")
		menu.queue_free()
		await settle()
	PlayerSave.set_value("last_mode", before)


# ⑤ 내 차례 초점 + 증강 칩 -------------------------------------------------------------------------------------------
func _turn_focus() -> void:
	var player: int = board.local_player_id
	board.manager._card_played_this_turn = false
	board.state.hands[player] = [&"ACT_24", &"CNT_02"] as Array[StringName]
	_quiet()
	board._refresh_all()
	expect(board._card_usable_now(player, CardRegistry.get_card(&"ACT_24")), "시험 카드는 지금 낼 수 있다")
	var ready: Control = board._hand_stack.get_child(0) as Control
	var waiting: Control = board._hand_stack.get_child(1) as Control
	expect(ready.has_node("UsableGlow") and not waiting.has_node("UsableGlow"), "쓸 수 있는 카드만 금테")
	expect(is_equal_approx(waiting.position.y - ready.position.y, 8.0), "쓸 수 있는 카드만 8px 위 (%s / %s)" % [ready.position, waiting.position])
	expect(is_equal_approx(board._hand_stack.modulate.a, 1.0), "쓸 것이 있으면 흐리지 않는다")
	board.state.hands[player] = [&"CNT_02"] as Array[StringName]
	board._refresh_all()
	expect(is_equal_approx(board._hand_stack.modulate.a, 0.72), "쓸 카드·필살기가 없으면 72%% (%s)" % board._hand_stack.modulate.a)
	expect(board._hand_stack.mouse_filter != Control.MOUSE_FILTER_IGNORE, "흐려도 눌러서 펼칠 수 있다")
	board.manager.current_state = TurnManager.State.PHASE_ROLL_WAIT
	board._refresh_all()
	expect(is_equal_approx(board._hand_stack.modulate.a, 1.0), "굴리기 단계에서는 되돌린다")
	board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
	board.state.hands[player] = [] as Array[StringName]
	board._refresh_all()
	await settle()


func _augment_chips() -> void:
	var state: GameState = GameState.new()
	var allowed: Array[String] = ["즉발", "파워 게이지", "특수 승리", "전원 영향", "패시브", "기물 진화", "도구 교체", "범용 보급", "카드 보급"]
	for definition: AugmentDef in AugmentRegistry.all():
		var chips: Array[String] = MainBoard.augment_chips(definition)
		expect(chips.size() <= 2 and chips.all(func(chip: String) -> bool: return allowed.has(chip)), "%s 칩 %s" % [definition.augment_id, chips])
		expect(not chips.is_empty(), "%s: 칩이 하나는 있다" % definition.augment_id)
		var gauge_tool: bool = definition.category == GameEnums.AugmentCategory.TOOL_SWAP and UtilityAugments.POWER_GAUGE_TOOLS.has(StringName(str(definition.payload)))
		var full_power: bool = str(definition.payload) == String(UtilityAugments.FULL_POWER)
		state.full_power_players = {}
		state.tools[1] = ToolRegistry.create(&"D6")
		expect(MainBoard.augment_synergy(definition, state, 1) == full_power, "%s: 게이지 도구를 쓰는 중이면 풀 파워만 시너지" % definition.augment_id)
		state.full_power_players = {1: true}
		state.tools[1] = ToolRegistry.create(&"REVOLVER")
		expect(MainBoard.augment_synergy(definition, state, 1) == gauge_tool, "%s: 풀 파워가 있으면 게이지 도구만 시너지" % definition.augment_id)
		expect(not MainBoard.augment_synergy(definition, null, 1), "도감(판 밖)에는 시너지 칩이 없다")
		if not (gauge_tool or full_power or chips.has("전원 영향")):
			continue
		for lang: String in LANGS:
			L10n.set_language(lang)
			var info: Dictionary = MainBoard.augment_card_info(definition, null, 1)
			info["synergy"] = true
			var card: Button = MainBoard.make_augment_card(info, Callable(), 1.0, true)
			var row: Array[Node] = card.find_children("Augment*", "Panel", false, false).filter(func(node: Node) -> bool: return str(node.name).begins_with("AugmentChip") or node.name == &"AugmentSynergy")
			expect(row.size() == chips.size() + 1, "%s %s: 칩 줄 %d개" % [definition.augment_id, lang, row.size()])
			var last: float = 8.0
			for chip: Panel in row:
				var width: float = chip.size.x * chip.scale.x
				expect(chip.position.x >= last - 0.5 and chip.position.x + width <= card.size.x - 8.0, "%s %s: 칩이 카드 안에서 겹치지 않는다" % [definition.augment_id, lang])
				expect(chip.scale.x > 0.7 and is_equal_approx(chip.size.y, 22.0), "%s %s: 칩 크기 %s ×%.2f" % [definition.augment_id, lang, chip.size, chip.scale.x])
				last = chip.position.x + width
			var desc: Control = card.get_node_or_null("AugmentDesc") as Control
			expect(desc == null or desc.position.y >= 247.0, "%s: 본문은 칩 아래" % definition.augment_id)
			card.free()
	L10n.set_language("ko")


# ⑥ 코드 보정 · 말 1개 미리보기 ---------------------------------------------------------------------------------------
func _codes() -> void:
	for pair: Array in [[" k7m-2p ", "K7M2P"], ["Ｋ７　Ｍ２Ｐ", "K7M2P"], ["k7 m2\tp\n", "K7M2P"]]:
		expect(RoomCode.normalize(pair[0]) == pair[1], "방 코드 [%s] → %s" % [pair[0], RoomCode.normalize(pair[0])])
	for pair: Array in [["4bgca51f", "4BGC-A51F"], [" 4bgc - a51f ", "4BGC-A51F"], ["4BGC--A51F", "4BGC-A51F"], ["4bgca51f01", "4BGC-A51F01"],
			["닉 네임#4bgc a51f", "닉 네임#4BGC-A51F"], ["4bgca51f0abcdefghj", "4BGC-A51F-0ABCDEFGHJ"], ["TRG1.aBcD ef-", "TRG1.aBcD ef-"], ["4bg", "4BG"], ["4bgc-", "4BGC-"]]:
		expect(PlayerSave.tidy_short(pair[0]) == pair[1], "기록 코드 [%s] → [%s]" % [pair[0], PlayerSave.tidy_short(pair[0])])
	var code: String = PlayerSave.short_code()
	expect(PlayerSave.tidy_short(code) == code, "표준 코드는 그대로 (%s)" % code)
	var messy: String = " " + code.to_lower().replace("-", " ") + " "
	expect(PlayerSave.parse_short(PlayerSave.tidy_short(messy)) == PlayerSave.parse_short(code), "소문자·공백·하이픈 빠짐도 같은 기록 (%s)" % messy)


func _lobby() -> void:
	GameSession.lobby_intent = &"secret"
	var lobby: Control = load("res://scenes/lobby.tscn").instantiate()
	root.add_child(lobby)
	await settle(5)
	var ring: Control = lobby._join_button.get_node("ReadyRing")
	expect(not ring.visible, "코드가 비면 [입장하기]를 강조하지 않는다")
	MobileSupport.apply_text(lobby._join_input, "  k7m - 2p  ")
	expect(lobby._join_input.text == "K7M2P" and ring.visible, "공백이 섞인 붙여넣기도 잘리지 않고 5자리 완성 즉시 강조 (%s)" % lobby._join_input.text)
	MobileSupport.apply_text(lobby._join_input, "K7M2")
	expect(not ring.visible, "한 글자를 지우면 강조를 끈다")
	for lang: String in LANGS:
		L10n.set_language(lang)
		await settle()
		var relief: Label = lobby.find_child("PasteRelief", true, false)
		expect(relief != null and root.get_visible_rect().encloses(relief.get_global_rect()), "%s 붙여넣기 안내가 화면 안" % lang)
		expect(root.get_visible_rect().encloses((lobby.find_child("HostCard", true, false) as Control).get_global_rect()), "%s 새 방 만들기까지 화면 안" % lang)
	L10n.set_language("ko")
	lobby.queue_free()
	await settle()


func _select_preview() -> void:
	var player: int = board.manager.current_player_id()
	for slot: int in 4:
		board.state.get_pawn(player * 10 + slot + 1).is_finished = slot > 0
	var pawn: PlayerPawn = board.state.get_pawn(player * 10 + 1)
	pawn.has_left_start = true
	pawn.current_tile_idx = 7
	var foe: PlayerPawn = board.state.get_pawn((player % 4 + 1) * 10 + 1)
	foe.has_left_start = true
	foe.current_tile_idx = 9
	board.state.round_number = 5
	board.manager.move_queue = [2] as Array[int]
	board.manager.current_state = TurnManager.State.PHASE_SELECT_PAWN
	var began: int = Time.get_ticks_msec()
	while not board._select_active and Time.get_ticks_msec() - began < 6000:  # 라운드 띠·연출이 끝나면 고르기가 열린다
		_quiet()
		board._refresh_all()
		await settle()
	expect(board._select_active and board._auto_preview_pawn == pawn.entity_id, "움직일 말이 하나면 저절로 미리보기 (%d)" % board._auto_preview_pawn)
	expect((board._highlights[9] as CanvasItem).visible, "도착 칸이 커서 없이 켜진다")
	expect(board.destination_chips(pawn, board._pawn_move_plan(pawn)) == [&"kill"], "처치 칩")
	for lang: String in LANGS:
		L10n.set_language(lang)
		board._refresh_all()
		await settle()
		var label: Label = board._pawn_slot_parts[0]["result"]
		expect(label.get_theme_font("font").get_string_size(L10n.t(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x <= MainBoard.SLOT_SIZE.x, "%s 칩이 말 칸 안" % lang)
		for kind: StringName in MainBoard.DEST_CHIPS:
			expect(lang == "ko" or L10n.t(str(MainBoard.DEST_CHIPS[kind][0])) != str(MainBoard.DEST_CHIPS[kind][0]), "%s 칩 번역 %s" % [kind, lang])
	L10n.set_language("ko")
	# 비밀은 지킨다: 숨은 함정 / 위장한 미믹 / 눈먼 자의 도시에 가려진 말
	foe.current_tile_idx = 20
	var tile: TileNode = board.state.board.get_tile(9)
	for hidden: bool in [true, false]:
		board.state.match_rules["trap_reveal"] = not hidden
		var spike: TileAttachment = AttachmentRegistry.create("TRP_02")
		spike.owner_id = foe.owner_id
		tile.add_attachment(spike)
		expect(board.destination_chips(pawn, board._pawn_move_plan(pawn)).has(&"trap") != hidden, "함정 공개 규칙 %s" % [not hidden])
		tile.remove_attachment(spike)
		var mimic: TileAttachment = AttachmentRegistry.create(TrapMimic.ID)
		mimic.owner_id = foe.owner_id
		tile.add_attachment(mimic)
		expect(not board.destination_chips(pawn, board._pawn_move_plan(pawn)).has(&"trap"), "위장한 미믹은 알려 주지 않는다")
		tile.remove_attachment(mimic)
	foe.current_tile_idx = 9
	board.state.super_status["blind"] = board.state.round_number
	expect(board.destination_chips(pawn, board._pawn_move_plan(pawn)).is_empty(), "눈먼 자의 도시: 가려진 말을 알려 주지 않는다")
	expect(str(board._pawn_prediction(pawn)["text"]) == "", "눈먼 자의 도시: 말 칸 예고도 비운다 (%s)" % board._pawn_prediction(pawn)["text"])
	board.state.super_status.erase("blind")
	board.manager.current_state = TurnManager.State.PHASE_ROLL_WAIT
	board._refresh_all()
	expect(board._auto_preview_pawn == -1 and not (board._highlights[9] as CanvasItem).visible, "고르기가 끝나면 미리보기를 걷는다")


# ⑦ 로딩 · AI 안내 · 문구 ---------------------------------------------------------------------------------------------
func _loading() -> void:
	expect(LoadingTips.TIPS.size() >= 6 and LoadingTips.TIPS.size() <= 8, "팁 6~8개")
	expect([LoadingTips.stage(-1.0), LoadingTips.stage(0.1), LoadingTips.stage(0.5), LoadingTips.stage(1.0)] == [LoadingTips.STAGES[0], LoadingTips.STAGES[0], LoadingTips.STAGES[1], LoadingTips.STAGES[2]], "단계 문구")
	var shell: String = FileAccess.get_file_as_string("res://web/shell.html")
	var texts: Array[String] = []
	texts.assign(LoadingTips.STAGES + LoadingTips.TIPS)
	texts.append_array(["지금 나가면 이번 판 기록이 사라져요", "나가도 컴퓨터가 끝까지 대신 플레이해요", "시간이 끝나면 현재 %d칸으로 자동 이동해요", "주사위를 굴리면 여기에 기록이 쌓여요"])
	for lang: String in LANGS:
		L10n.set_language(lang)
		for text: String in texts:
			expect(lang == "ko" or L10n.t(text) != text, "%s 번역이 없다: %s" % [lang, text])
			if LoadingTips.STAGES.has(text) or LoadingTips.TIPS.has(text):
				expect(shell.contains(JSON.stringify(L10n.t(text))), "첫 화면(shell.html)에도 같은 문구 %s: %s" % [lang, L10n.t(text)])
	L10n.set_language("ko")
	var csv: String = FileAccess.get_file_as_string("res://content_trickcal/data/translations.csv") + FileAccess.get_file_as_string("res://content_trickcal/data/ui_strings.csv")
	for old: String in ["아직 기록이 없습니다", "진행 중인 판은 저장되지", "내 자리는 컴퓨터가 이어받습니다", "시간 초과 시 현재"]:
		expect(csv == "" or not csv.contains(old), "옛 문구가 남았다: %s" % old)


func _ai_hint() -> void:
	var turn: int = board.manager.current_turn_index
	board.manager.current_turn_index = (turn + 1) % 4
	for speed: int in [1, 2, 3]:
		GameSession.game_speed = speed
		for lang: String in LANGS:
			L10n.set_language(lang)
			_quiet()
			board._refresh_all()
			await settle(2)
			var hint: Label = board.get_node_or_null("AiTurnHint") as Label
			if hint == null or not hint.visible:
				expect(false, "컴퓨터 차례 안내가 없다 (%s %dx)" % [lang, speed])
				continue
			expect(hint.text.contains("[1x ▶]") == (speed == 1), "%s %dx 안내 [%s]" % [lang, speed, hint.text])
			_apart(hint, board._pawn_bar, "컴퓨터 차례 안내와 기물 독 " + lang)
			expect(board.get_viewport_rect().encloses(hint.get_rect()) and hint.size.x < 620.0, "%s 안내가 화면 안 %s" % [lang, hint.get_rect()])
	L10n.set_language("ko")
	GameSession.game_speed = 1
	board.manager.current_turn_index = turn
	_quiet()
	board._refresh_all()
	expect(not (board.get_node("AiTurnHint") as Label).visible, "내 차례에는 안내를 숨긴다")
	await settle()


# 배포 검사에서 판이 멈춘 두 원인의 재발 방지 ------------------------------------------------------------------------
## 악어·탄산캔 창이 열려 있어도 알까기 필살기를 쏠 수 있다 (창이 입력을 가로채 조준이 영영 안 풀렸다).
func _aim_over_tool() -> void:
	var player: int = board.manager.current_player_id()
	var saved: BaseJudgmentTool = board.state.tools[player]
	var pawn: PlayerPawn = board.state.get_pawn(player * 10 + 4)
	pawn.is_finished = false
	var shots: Array[float] = []
	board._alkkagi.shot_requested.connect(func(_angle: float, power: float) -> void: shots.append(power))
	for id: StringName in [&"DICE_CROC", &"DICE_SODA"]:
		board.state.tools[player] = ToolRegistry.create(id)
		board.state.give_unit(pawn, GameEnums.PawnKind.GO, [1] as Array[int])
		pawn.has_left_start = true
		pawn.current_tile_idx = 5
		pawn.skill_used = false
		board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
		_quiet()
		board._refresh_all()
		board._open_v140_control(board.state.tools[player])
		await settle(1)
		expect(board._choice_overlay is V140DirectControl, "%s 창이 열려 있다" % id)
		board._start_skill(pawn)
		var origin: Vector2 = board._alkkagi.to_screen(board._alkkagi.origin)
		var pulled: Vector2 = origin + Vector2(-80, 10) * board._alkkagi.layout_scale()
		for press: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = press
			event.position = origin if press else pulled
			board._input(event)
		expect(board._aim_pawn == -1 and shots.size() == 1, "%s 창이 열려 있어도 알까기를 쏜다 (aim=%d, 발사 %d)" % [id, board._aim_pawn, shots.size()])
		shots.clear()
		board._cancel_aim()
		board._close_choice()
		await settle()
	await _pick_over_tool(player)
	# 보급 상자로 위장한 미믹의 설명도 끝까지 채워진다 (두 줄뿐이라 셋째 줄을 읽다 멈췄다)
	var mimic: TileAttachment = AttachmentRegistry.create(TrapMimic.ID)
	mimic.owner_id = player % 4 + 1
	board.state.match_rules["trap_reveal"] = false
	board.state.board.get_tile(9).add_attachment(mimic)
	board._tip_title.text = ""
	board._fill_attachment_tip(9)
	expect(board._tip_title.text == "[보급 상자]", "위장한 미믹 설명 (%s)" % board._tip_title.text)
	board.state.board.get_tile(9).remove_attachment(mimic)
	board.state.tools[player] = saved
	pawn.reset_to_start()
	board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
	_quiet()
	board._refresh_all()
	await settle()


func _click(at: Vector2, press: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = press
	event.position = at
	event.global_position = at
	root.push_input(event, true)


## 도구 창이 열려 있어도 손패 카드를 누르고, BANG! 대상·함정 칸을 실제 클릭으로 고를 수 있다.
func _pick_over_tool(player: int) -> void:
	for id: StringName in [&"DICE_CROC", &"DICE_SODA"]:
		for card: StringName in [&"ACT_02", &"TRP_05"]:
			board.state.tools[player] = ToolRegistry.create(id)
			board.manager.current_state = TurnManager.State.PHASE_TURN_BEGIN
			board.manager._card_played_this_turn = false
			for owner_id: int in board.state.hands.keys():
				var pawn: PlayerPawn = board.state.get_pawn(owner_id * 10 + 1)
				pawn.is_finished = false
				pawn.has_left_start = true
				pawn.current_tile_idx = 3 + owner_id * 2
			board.state.hands[player] = [card] as Array[StringName]
			_quiet()
			board._refresh_all()
			board._open_v140_control(board.state.tools[player])
			await settle(1)
			# 손패: 누르고 떼면 확대되고, 눌림이 남지 않는다
			board._card_press(player, card, Vector2(640, 690), Vector2(600, 650))
			_click(Vector2(640, 690), false)
			expect(board._drag_press.is_empty() and board._zoom_view != null, "%s 창이 열려 있어도 손패 %s를 누를 수 있다" % [id, card])
			board._close_zoom()
			await settle(1)
			board._on_card_pressed(player, card)
			await settle(1)
			expect(board._tile_pick_active and not board._choice_overlay is V140DirectControl, "%s 고르기를 시작하면 도구 창이 닫힌다 (%s)" % [card, id])
			var at := Vector2.ZERO
			if card == &"ACT_02":
				at = (board._snipe_marks.values()[0] as Control).get_global_rect().get_center()
			else:
				for index: int in BoardSpec.tile_count:
					if (board._pick_marks[index] as BoardSkin.Ring).visible:
						at = (board._pick_marks[index] as BoardSkin.Ring).get_global_rect().get_center()
			_click(at, true)
			_click(at, false)
			await settle(1)
			expect(not board._tile_pick_active and not board.state.hands[player].has(card), "%s 창에서 시작해도 %s 대상을 고를 수 있다" % [id, card])
			board._cancel_tile_pick()
			board._close_choice()
			_quiet()
			await settle()
