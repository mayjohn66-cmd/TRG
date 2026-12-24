# File: res://tests/ui_menu_test.gd
# Class: (SceneTree 스크립트, class_name 없음)
# Role: 시작 메뉴 흐름 검증 - 닉네임 설정(빈 값·길이 검사) -> [컴퓨터 대전]/[멀티플레이] 선택, 멀티플레이는 로비로 열려 있고, 닉네임이 게임 화면의 프로필 이름으로 이어지는지 확인한다
extends SceneTree

var _frames: int = 0
var _failures: Array[String] = []


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 2:
		_run()
	return false


func _run() -> void:
	GameSession.avatar_id = AvatarCatalog.DEFAULT_ID  # 이전 실행이 저장한 아바타가 남아 있어도 같은 조건에서 시작한다
	GameSession.save_settings()
	var menu: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
	menu.change_scene_enabled = false
	root.add_child(menu)
	_expect(menu.step == 1 and menu._name_page.visible and not menu._mode_page.visible and not menu._back_button.visible, "처음에는 타이틀(교주의 이름) 화면")
	# 2026-11 핫픽스: 빈칸(공백·"null")으로 입장하면 랜덤 닉네임이 붙어 바로 들어간다 (키패드가 안 뜨는 아이패드에서도 막히지 않게)
	for blank: String in ["   ", "null"]:
		menu._name_edit.text = blank
		_expect(menu.confirm_nickname() and menu.step == 2, "빈칸 '%s'도 랜덤 닉네임으로 입장" % blank)
		_expect(GameSession.nickname != "" and GameSession.nickname.to_lower() != "null" and GameSession.nickname.length() <= GameSession.MAX_NICKNAME_LENGTH, "랜덤 닉네임: %s" % GameSession.nickname)
		menu._show_step(1)
	_expect(menu._name_page.find_child("RandomNicknameButton", true, false) != null, "[랜덤 닉네임] 버튼")
	(menu._name_page.find_child("RandomNicknameButton", true, false) as Button).pressed.emit()
	_expect(GameSession.validate_nickname(menu._name_edit.text) == "", "[랜덤 닉네임]은 바로 쓸 수 있는 이름을 넣는다: %s" % menu._name_edit.text)
	menu._name_edit.text = "   "
	menu._name_edit.text = "열한글자닉네임이에요요"
	_expect(menu._name_edit.text.length() <= GameSession.MAX_NICKNAME_LENGTH, "입력창은 10자까지만 받는다")
	menu._name_edit.text = "  에르핀  "
	_expect(menu.confirm_nickname() and menu.step == 2, "정상 닉네임은 모드 선택으로 넘어간다")
	_expect(GameSession.nickname == "에르핀" and menu._hello_label.text.contains("에르핀"), "앞뒤 공백을 뺀 닉네임이 저장되고 아래 띠에 보인다")
	_expect(menu._mode_page.visible and not menu._name_page.visible and menu._back_button.visible, "모드 선택 화면만 보인다")
	var titles: Array[String] = []
	for card: Button in [menu._ai_button, menu._multi_button, menu._quick_button]:
		titles.append((card.find_child("CardTitle", true, false) as Label).text)
		_expect(card.custom_minimum_size.y >= 110 and card.custom_minimum_size.x >= 500, "모드 카드는 큼직하다")
	_expect(str(titles) == str(["놀이터", "친선 줘팸터", "익명 줘팸터"]), "모드 카드 세 장: %s" % str(titles))
	# 마을 허브(원본 로비 느낌): 프로필 띠 · 팁 띠 · 둥근 규칙/설정 버튼 · 캐릭터들
	for node_name: String in ["ProfileCapsule", "HubUpdates", "HubRules", "HubSettings", "RenameButton", "AvatarButton", "ModeColumn"]:
		_expect(menu.find_child(node_name, true, false) != null, "허브 요소: %s" % node_name)
	_expect((menu.find_child("ProfileName", true, false) as Label).text == "에르핀", "왼쪽에 아바타 아래 내 닉네임")
	_expect(not (menu._top["bar"] as Control).visible and not (menu._bottom["bar"] as Control).visible, "허브에서는 청록 띠를 숨긴다")
	_expect(menu.find_child("TipBar", true, false) == null and menu.find_child("TipText", true, false) == null and menu.find_child("TipTimer", true, false) == null, "허브에는 팁 띠가 없다")
	for _i: int in 3:
		await process_frame
	var top_buttons: Array[String] = []
	for node_name: String in ["HubUpdates", "HubRules", "HubSettings"]:
		var button_node: Control = menu.find_child(node_name, true, false)
		_expect(button_node != null and button_node.get_global_rect().position.y < 80.0, "%s는 위쪽 줄에 있다" % node_name)
		top_buttons.append("%s:%d" % [node_name, int(button_node.get_global_rect().position.x)])
	var xs: Array[float] = [menu.find_child("HubUpdates", true, false).get_global_rect().position.x, menu.find_child("HubRules", true, false).get_global_rect().position.x, menu.find_child("HubSettings", true, false).get_global_rect().position.x]
	_expect(xs[0] < xs[1] and xs[1] < xs[2], "위쪽 줄 순서: 공지사항 → 도감 → 설정 %s" % str(top_buttons))
	menu.find_child("HubSettings", true, false).pressed.emit()
	_expect(menu.find_child("Popup", true, false) != null, "둥근 설정 버튼이 설정 팝업을 연다")
	menu.find_child("Popup", true, false).free()
	menu.find_child("HubUpdates", true, false).pressed.emit()
	_expect(menu.find_child("UpdateNotesPopup", true, false) != null, "둥근 업데이트 소식 버튼이 소식 팝업을 연다")
	menu.find_child("UpdateNotesPopup", true, false).free()
	menu.find_child("HubRules", true, false).pressed.emit()
	_expect(menu.find_child("Popup", true, false) != null, "둥근 규칙 버튼(도감)이 규칙 책자를 연다")
	menu.find_child("Popup", true, false).free()
	var blinking: int = 0
	for node: Node in menu.find_children("*", "Control", true, false):
		if node is HubKit.Icon and (node as HubKit.Icon).is_processing():
			blinking += 1
	_expect(blinking == 0, "아이콘은 깜빡이지 않는다 (대기 모래시계만 예외): %d개가 매 프레임 돈다" % blinking)
	_expect(menu.find_child("QuickStartAi", true, false) == null, "허브에는 [바로 시작] 버튼이 없다")
	menu.start_ai_game()
	_expect(GameSession.mode == GameSession.MODE_AI and GameSession.ai_opponents == 3 and not GameSession.net_active, "AI 시작은 AI 3명과 대결")
	_expect(menu._top["bar"] != null and menu._bottom["bar"] != null and (menu._top["right"] as Button).text == "규칙" and (menu._bottom["center"] as Button).text == "설정", "위·아래 청록 띠: 규칙 / 설정")
	menu._back_button.pressed.emit()
	_expect(menu.step == 1 and menu._name_edit.text.strip_edges() == "에르핀", "뒤로가기로 이름 화면에 돌아오면 입력창에 남아 있다")
	menu.confirm_nickname()
	# 훈련: AI 인원 선택 후 시작
	menu._ai_button.pressed.emit()
	_expect(menu.step == 3 and menu._train_page.visible and menu.ai_count == 3, "훈련 화면: AI는 늘 3명")
	_expect(menu._train_page.find_child("AiPlus", true, false) == null and menu._train_page.find_child("AiMinus", true, false) == null, "인원 고르기(+/-)는 없앴다")
	var board_panel: Control = menu._train_page.find_child("BoardPanel", true, false)
	var right_panel: Control = menu._train_page.find_child("TrainRight", true, false)
	_expect(board_panel != null and right_panel != null and board_panel.get_parent() == menu._train_page and right_panel.get_parent() == menu._train_page, "2분할: 왼쪽 보드판 칸, 오른쪽 난이도·시작 칸")
	_expect(board_panel.get_index() < right_panel.get_index() and menu._train_page.find_child("FirePanel", true, false).get_parent() == right_panel and menu._train_start.get_parent() == right_panel, "오른쪽에 난이도와 [게임 시작]")
	_expect(menu._train_page.find_child("BoardPreview", true, false) != null and (menu._train_page.find_child("BoardPreview", true, false) as TextureRect).texture != null, "보드판 그림이 보인다")
	_expect(not (menu._train_page.find_child("BoardLawLine", true, false) as Label).text.is_empty(), "보드판 요약(전용 특수 승리)이 보인다")
	_expect(menu._train_page.find_child("OpenRules", true, false) == null, "AI 대전 화면에는 방 규칙 설정 버튼이 없다 (난이도가 규칙을 정한다)")
	GameSession.mode = GameSession.MODE_AI
	var saved_rules: Dictionary = GameSession.rule_overrides().duplicate()
	GameSession.rule_overrides()["laws"] = false
	_expect(GameSession.match_rules() == MatchRules.sanitize(GameSession.base_rules()), "AI 대전은 저장된 방 규칙을 무시하고 난이도 기본값만 쓴다")
	GameSession.rule_overrides().clear()
	GameSession.rule_overrides().merge(saved_rules)
	# 글 길이(언어)와 상관없이 상자 크기는 그대로, 상자보다 긴 글은 천천히 흘러간다
	L10n.install()
	var saved_lang: String = L10n.current_lang
	var sizes: Array[String] = []
	for lang: String in ["ko", "en", "ja"]:
		L10n.set_language(lang)
		await process_frame
		await process_frame
		var panel: Control = menu.find_child("BoardPanel", true, false)
		var fire_panel: Control = menu.find_child("FirePanel", true, false)
		sizes.append("%s %s %s %s" % [menu._train_page.size.x, panel.size, menu._train_start.size, fire_panel.size if fire_panel != null else Vector2.ZERO])
	_expect(sizes[0] == sizes[1] and sizes[1] == sizes[2], "놀이터 칸 크기가 언어마다 같다 %s" % str(sizes))
	L10n.set_language("en")
	await process_frame
	await process_frame
	# 짧은 칸(AI 인원·안내 문구)은 흐르지 않고 글자를 줄여 칸에 맞춘다
	var train_note: MarqueeLabel = menu.find_child("TrainNoteBox", true, false)
	_expect(train_note != null and not train_note.scrolling(), "영어 안내 문구도 줄여서 맞춘다")
	# 칸에 다 들어가지 않는 글은 전광판처럼 순환한다: 글 뒤에 같은 글이 간격을 두고 이어 붙고, 되감기 없이 처음 모습으로 이어진다
	# (놀이터 설명은 HANDOFF-097부터 줄여서 맞추므로, 흐름은 따로 만든 좁은 칸으로 본다)
	menu.set_difficulty(4)
	await process_frame
	await process_frame
	_expect(not (menu.find_child("DifficultyNoteBox", true, false) as MarqueeLabel).scrolling(), "영어 마라 설명도 줄여서 칸에 맞춘다")
	var marquee: MarqueeLabel = MarqueeLabel.create(str(FireLevelPicker.NOTES[4]), 17, Color.WHITE, Vector2(300, 26))
	menu.add_child(marquee)
	await process_frame
	await process_frame
	var note_label: Label = marquee.label()
	_expect(marquee.scrolling(), "칸보다 긴 글은 흐른다")
	var tail: Label = marquee.find_child("TailCopy", true, false)
	var start_x: float = note_label.position.x
	await create_timer(MarqueeLabel.HOLD + 0.8).timeout
	_expect(note_label.position.x < start_x, "멈췄다가 천천히 왼쪽으로 흐른다 (%.1f -> %.1f)" % [start_x, note_label.position.x])
	_expect(tail != null and tail.visible and tail.text == note_label.text, "흐르는 글 뒤에 같은 글이 이어 붙는다")
	_expect(tail != null and is_equal_approx(tail.position.x - note_label.position.x, note_label.get_minimum_size().x + MarqueeLabel.GAP), "이어 붙은 글은 글 폭 + 간격만큼 뒤에 있다")
	var wrapped: bool = false
	var rewound: bool = false
	var previous: float = note_label.position.x
	var deadline: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < deadline and not wrapped:
		await process_frame
		if note_label.position.x > previous + 1.0 and is_equal_approx(note_label.position.x, 0.0):
			wrapped = true  # 한 바퀴 돌아 단번에 처음 자리로 이어졌다
		elif note_label.position.x > previous + 0.01:
			rewound = true  # 조금씩 되돌아가는 되감기
			break
		previous = note_label.position.x
	_expect(wrapped and not rewound, "되감기 없이 순환한다")
	marquee.queue_free()
	menu.set_difficulty(2)
	L10n.set_language("ko")
	await process_frame
	await process_frame
	_expect(not (menu.find_child("TrainNoteBox", true, false) as MarqueeLabel).scrolling(), "들어가는 글은 흐르지 않는다")
	L10n.set_language(saved_lang)
	menu._back_button.pressed.emit()
	_expect(menu.step == 2, "훈련 화면의 뒤로가기는 모드 선택으로")
	menu._ai_button.pressed.emit()
	menu._train_start.pressed.emit()
	_expect(GameSession.mode == GameSession.MODE_AI and GameSession.ai_opponents == 3 and not GameSession.net_active, "훈련 시작: 컴퓨터 대전, AI 3명")
	# 비밀 결투 / 랜덤 결투는 로비 씬으로 (목적만 전달)
	menu._multi_button.pressed.emit()
	_expect(GameSession.mode == GameSession.MODE_MULTIPLAYER and GameSession.lobby_intent == &"secret", "비밀 결투 -> 로비(방 코드 입력)")
	menu._quick_button.pressed.emit()
	_expect(GameSession.lobby_intent == &"quick", "랜덤 결투 -> 로비(빠른 매칭)")
	# 아바타 설정
	menu._show_step(2)
	_expect(menu.find_child("AvatarButton", true, false) != null, "모드 선택 화면에 [아바타 설정] 버튼")
	menu._avatar_button.pressed.emit()
	_expect(menu.step == 4 and menu._avatar_page.visible and menu._avatar_tiles.size() == AvatarCatalog.ids().size(), "아바타 설정 화면: 선택 칸 %d개" % menu._avatar_tiles.size())
	_expect(GameSession.avatar_id == AvatarCatalog.DEFAULT_ID and menu._avatar_name.text == AvatarCatalog.name_of(AvatarCatalog.DEFAULT_ID), "기본 아바타가 미리보기에 보인다")
	(menu._avatar_tiles[&"avatar_03"] as Button).pressed.emit()
	_expect(GameSession.avatar_id == &"avatar_03" and menu._avatar_name.text == "엘레나" and menu._avatar_preview.character_id == &"avatar_03", "아바타를 고르면 저장되고 미리보기가 바뀐다")
	_expect(menu._avatar_preview.emotion == AvatarSlot.Emotion.HAPPY, "고르면 웃음 반응")
	menu._back_button.pressed.emit()
	_expect(menu.step == 2, "아바타 화면의 뒤로가기는 모드 선택으로")
	GameSession.avatar_id = &"not_a_real_avatar"
	_expect(AvatarCatalog.sanitize(GameSession.avatar_id) == AvatarCatalog.DEFAULT_ID, "알 수 없는 아바타 id는 기본으로 보정")
	GameSession.avatar_id = &"avatar_03"
	# 놀이터 난이도 = 불닭 Fire Level 1~5: 게이지 칸 5개, 누르면 저장되고 설명·표정·라면 그릇(소스 색·파티클·떨림)이 바뀐다
	var saved_level: int = GameSession.bot_difficulty()
	menu.open_training()
	var row: Node = menu.find_child("DifficultyRow", true, false)
	var picker: FireLevelPicker = menu.find_child("FireLevelPicker", true, false)
	var steps_shown: int = BotTemper.training_levels().size() if picker._carousel else 5  # 1.4.0: [<] [>] 캐러셀 + 미니 배지 (Lv.6 용암 포함)
	_expect(row != null and row.get_child_count() == steps_shown, "놀이터 난이도 칸 %d개" % steps_shown)
	(menu.find_child("Difficulty_5", true, false) as Button).pressed.emit()
	_expect(GameSession.bot_difficulty() == 5 and (menu.find_child("Difficulty_5", true, false) as Button).button_pressed and not (menu.find_child("Difficulty_2", true, false) as Button).button_pressed, "Lv.5를 누르면 Lv.5만 눌린다")
	_expect((menu.find_child("DifficultyNote", true, false) as Label).text.contains("억까"), "핵불닭 설명")
	var bowl: FireLevelPicker.RamenBowl = picker.find_child("RamenBowl", true, false)
	_expect(bowl.model_root != null and bowl.model_root.get_node("CeramicBody") is MeshInstance3D, "실제 3D 그릇의 깊이로 면발을 가린다")
	_expect(bowl.sauce == FireLevelPicker.SAUCE[5] and bowl.level == 5, "핵불닭 소스 색 (네온 용암)")
	await create_timer(0.7).timeout
	_expect(bowl.pour > 0.9, "핵불닭은 소스 폭포가 계속 쏟아진다 (%.2f)" % bowl.pour)
	_expect(bowl.source_node.visible, "3D 소스 줄기가 계속 흐른다")
	(menu.find_child("Difficulty_1", true, false) as Button).pressed.emit()
	_expect(GameSession.bot_difficulty() == 1 and bowl.sauce == FireLevelPicker.SAUCE[1] and bowl.shake_offset() == Vector2.ZERO, "크림: 크림 소스, 떨림 없음")
	await create_timer(1.2).timeout
	_expect(bowl.pour < 0.05, "크림는 소스를 붓고 줄기를 거둔다 (%.2f)" % bowl.pour)
	var lit: int = 0
	(menu.find_child("Difficulty_3", true, false) as Button).pressed.emit()
	if picker._carousel:
		_expect((menu.find_child("FirePlateText", true, false) as Label).text == BotTemper.label(3), "1.4.0 캐러셀: Lv.3이면 가운데 판에 Lv.3 이름")
	else:
		for step: int in 5:
			if (row.get_child(step).find_child("Flame", true, false) as FireLevelPicker.FlameIcon).lit:
				lit += 1
		_expect(lit == 3, "Lv.3이면 게이지 3칸이 찬다 (%d)" % lit)
	_expect((picker._face as FireLevelPicker.FireFace).level == 3, "사도 얼굴 표정이 단계를 따른다")
	# 소스가 끝날 때도 앞끝을 위로 되감지 않고 뒷끝이 아래로 떨어져야 한다.
	var stream_probe := FireLevelPicker.RamenBowl.new()
	stream_probe.level = 3
	var previous_span := Vector2.ZERO
	var only_falls: bool = true
	for sample: int in 101:
		stream_probe._reaction = float(sample) / 100.0
		var span: Vector2 = stream_probe.pour_span()
		only_falls = only_falls and span.x >= previous_span.x and span.y >= previous_span.y and span.x <= span.y
		previous_span = span
	_expect(only_falls and previous_span == Vector2.ONE, "소스의 앞끝·뒷끝이 모두 아래로만 이동하고 면에 닿아 사라진다")
	stream_probe._reaction = 0.63
	var cutoff_span: Vector2 = stream_probe.pour_span()
	_expect(cutoff_span.x > 0.0 and cutoff_span.y == 1.0, "소스 공급을 끊어도 아래 끝은 면에 남고 위 끝이 떨어진다")
	stream_probe.level = 5
	_expect(stream_probe.pour_span() == Vector2(0, 1), "핵불닭 소스는 공급을 유지한다")
	stream_probe.free()
	# 선택을 빠르게 되돌려도 마지막 단계로만 마무리되고, 화면을 숨기면 애니메이션을 멈춘다.
	for choice: int in [5, 1, 4, 2]:
		(menu.find_child("Difficulty_%d" % choice, true, false) as Button).pressed.emit()
	await create_timer(0.95).timeout
	_expect(GameSession.bot_difficulty() == 2 and bowl.pour < 0.01 and bowl._shown_sauce.is_equal_approx(FireLevelPicker.SAUCE[2]), "연속 선택 후 로제 면 색과 소스가 마지막 단계로 안정된다")
	var face: FireLevelPicker.FireFace = picker._face
	var before_face: float = face._time
	await create_timer(0.08).timeout
	_expect(face._time > before_face, "낮은 난이도 표정도 대기 모션이 진행된다")
	# Painted flame/face frame bounds and input states are checked in ui_difficulty_icons_test.
	menu._show_step(2)
	var paused_face: float = face._time
	var paused_bowl: float = bowl._time
	await create_timer(0.08).timeout
	_expect(face._time == paused_face and bowl._time == paused_bowl and bowl.render_view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "숨긴 난이도 선택기는 얼굴·그릇 렌더를 멈춘다")
	menu.open_training()
	await create_timer(0.08).timeout
	_expect(face._time > paused_face and bowl._time > paused_bowl, "다시 열면 표정·열기 모션을 재개한다")
	GameSession.set_bot_difficulty(saved_level)
	menu._refresh_difficulty()
	menu._show_step(2)
	# 규칙/설정 팝업
	menu._top["right"].pressed.emit()
	_expect(menu.find_child("Popup", true, false) != null, "규칙 팝업이 뜬다")
	var book: Rulebook = menu.find_child("Popup", true, false) as Rulebook
	_expect(book != null and book.spread == 0 and book.spread_count() == Rulebook.TAB_NAMES.size(), "규칙은 %d장짜리 규칙 도감의 첫 장으로 열린다" % Rulebook.TAB_NAMES.size())
	_expect(book.find_child("PrevPage", true, false) == null and book.find_child("NextPage", true, false) == null, "도감에 옛 이전·다음 쪽 화살표가 없다")
	_expect(book._arrow_prev.visible and book._arrow_next.visible and book.find_child("Ribbon", true, false) == null, "기본 규칙은 책 가장자리 [<][>]로 넘기고 아래 N/11 리본은 없다 (UI-26)")
	book._list_buttons[1].pressed.emit()
	_expect(book.spread == 1, "왼쪽 탭으로 장을 선택한다")
	for tab_index: int in book.spread_count():
		book.show_spread(tab_index)
		_expect((Rulebook.group_of(tab_index) == 1 or book._left_holder.get_child_count() >= 3) and book._right_holder.get_child_count() >= 1, "펼침면 %d에 내용이 있다" % tab_index)
	_expect(book._list_buttons[book.spread_count() - 1].visible and not book.in_detail(), "마지막 장(초증강)은 도감 목록으로 열린다")
	var all_text: String = ""
	book.show_spread(Rulebook.CARD_SPREAD)
	for node: Node in book.find_children("*", "Label", true, false):
		all_text += (node as Label).text
	for node: Node in book.find_children("*", "RichTextLabel", true, false):
		all_text += (node as RichTextLabel).text
	_expect((all_text.contains("일기토 데스매치") or all_text.contains("일기토 :")) and all_text.contains("운명의 수레바퀴"), "카드 쪽에 실제 카드 이름이 코드에서 읽혀 온다")
	book.show_spread(Rulebook.LAW_SPREAD)
	_expect(book.find_children("*", "Label", true, false).any(func(node: Node) -> bool: return (node as Label).text.contains("기물 슬레이어")), "법전 쪽에 실제 특수 승리 교칙 8종이 나온다")
	_expect(not book.find_children("*", "Label", true, false).any(func(node: Node) -> bool: return (node as Label).text == "?"), "제목 옆 ? 표시는 없다")
	_expect(not (book._content["entries"] as Array).any(func(data: Dictionary) -> bool: return str(data.get("augment", "")).begins_with("SUPER")), "초증강은 법전 장에서 빠졌다")
	var package_kinds: Array = [GameEnums.AugmentCategory.CARD_PACKAGE, GameEnums.AugmentCategory.UTILITY]
	_expect(not (book._content["entries"] as Array).any(func(data: Dictionary) -> bool: return data.has("augment") and package_kinds.has(AugmentRegistry.get_def(StringName(data["augment"])).category)), "카드 패키지·범용 보급은 법전 장에서 빠졌다")
	book.show_spread(Rulebook.LAW_SPREAD + 1)
	var general_count: int = AugmentRegistry.all().filter(func(d: AugmentDef) -> bool: return package_kinds.has(d.category)).size()
	_expect(book._notebook_title.text == "보급 증강 분류" and book.entry_count() == general_count and general_count > 0 and book._list_buttons[Rulebook.LAW_SPREAD + 1].visible, "보급 장: 카드 패키지·범용 보급 %d종" % general_count)
	book.show_spread(Rulebook.LAW_SPREAD + 2)
	_expect(book._notebook_title.text == "하이리스크 하이리턴" and book.entry_count() == SuperAugments.ALL_IDS.filter(func(id: StringName) -> bool: return ReleaseGate.is_open(str(ReleaseGate.AUGMENT_SINCE.get(id, "")))).size() and book._list_buttons[Rulebook.LAW_SPREAD + 2].visible and book._list_buttons[Rulebook.BOARD_SPREAD].visible, "초증강 장: 하이리스크 하이리턴 설명 + 초증강 %d종 (도감 묶음)" % SuperAugments.ALL_IDS.size())
	book.show_spread(Rulebook.BOARD_SPREAD + 1)
	var swappable: int = AugmentRegistry.all().filter(func(d: AugmentDef) -> bool: return d.category == GameEnums.AugmentCategory.TOOL_SWAP).size()
	_expect(book.entry == -1 and book._notebook_title.text == "굴리는 도구" and book._tiles.size() == book.entry_count() and book.entry_count() == swappable, "도구 장: 처음엔 전체 설명, 오른쪽엔 증강 카드 %d장 (전체 설명 타일 없음)" % swappable)
	_expect(book._tiles[0].get_child(0) is Button and book._tiles[0].custom_minimum_size == Rulebook.list_card_size(), "도감 타일은 그림 + 이름 목록 카드 (UI-25)")
	(book._tiles[2].get_child(0) as Button).pressed.emit()
	_expect(book.entry == 2 and book.in_detail() and not book._tiles[2].get_meta("marker").visible, "목록 카드를 누르면 그 도구 상세가 양면 스프레드로 나온다 (%s)" % book._title.text)
	_expect(book._page_column.find_children("*", "RichTextLabel", true, false).size() >= 2, "항목 화면: 오른쪽 박스에 요약 + 규칙표")
	var rounded: Control = book._sheet_column.find_child("RoundedArt", true, false)
	var mask: Panel = rounded.get_node("Mask") if rounded != null else null
	_expect(mask != null and mask.clip_children == CanvasItem.CLIP_CHILDREN_ONLY and mask.get_child(0) is TextureRect and rounded.get_node("Outline") != null, "도감 큰 그림은 둥근 네모로 잘리고 같은 둥글기의 외곽선이 그림에 맞춰 붙는다")
	book.free()
	menu._bottom["center"].pressed.emit()
	var popup: Node = menu.find_child("Popup", true, false)
	_expect(popup != null and popup.find_child("PacingCheck", true, false) == null and popup.find_child("FullscreenSwitch", true, false) != null and popup.find_child("BatterySwitch", true, false) != null and popup.find_child("MasterMute", true, false) != null and popup.find_child("LanguageOption", true, false) != null and popup.find_child("ViewMode", true, false) == null and popup.find_child("PaceOption", true, false) == null and popup.find_child("SfxMute", true, false) != null and popup.find_child("BgmMute", true, false) != null, "설정 팝업: 화면 스위치·전체/효과음/배경음 음소거·언어 (연출 멈춤·속도·시점은 없음)")
	_expect(popup.find_child("AspectSwitch", true, false) == null and popup.find_child("ResolutionOption", true, false) == null, "화면 비율·해상도 설정은 없다 (늘 16:9 고정)")
	GameSession.apply_screen_fit()
	_expect(root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP, "화면은 16:9 고정 (남는 칸은 연두색 띠)")
	popup.free()
	_expect(MobileSupport.is_portrait(Vector2i(390, 844)) and not MobileSupport.is_portrait(Vector2i(844, 390)), "세로/가로 판정")
	menu._mobile.refresh(Vector2i(390, 844))
	_expect(menu._mobile.overlay.visible, "세로 화면이면 가로 안내가 덮는다")
	menu._mobile.refresh(Vector2i(844, 390))
	_expect(not menu._mobile.overlay.visible, "가로 화면이면 안내가 사라진다")
	menu.queue_free()
	# 이미 이름을 정했다면 게임/로비에서 돌아왔을 때 모드 선택부터 보인다
	var again: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
	again.change_scene_enabled = false
	root.add_child(again)
	_expect(again.step == 2 and again._hello_label.text.contains("에르핀"), "이름을 정한 뒤 돌아오면 모드 선택 화면")
	again.queue_free()
	# 게임 화면: 내 프로필은 닉네임, 봇은 "컴퓨터 n"
	var board: MainBoard = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
	root.add_child(board)
	board._refresh_all()
	_expect((board._profiles[1]["name"] as Label).text == "에르핀", "내 프로필 이름은 닉네임 (%s)" % (board._profiles[1]["name"] as Label).text)
	_expect((board._profiles[2]["name"] as Label).text == "컴퓨터 2" and (board._profiles[3]["name"] as Label).text == "컴퓨터 3", "봇 이름은 컴퓨터 n")
	_expect(str(board._player_ids) == "[1, 2, 3, 4]" and (board._profiles[4]["panel"] as Control).visible, "훈련 AI 3명: 참가 4명")
	_expect(board._bot.is_bot(2) and board._bot.is_bot(3) and board._bot.is_bot(4), "봇은 P2·P3·P4")
	_expect((board._profiles[1]["avatar"] as AvatarSlot).character_id == &"avatar_03", "내 프로필 아바타는 설정에서 고른 것 (%s · 세션 %s)" % [(board._profiles[1]["avatar"] as AvatarSlot).character_id, GameSession.avatar_id])
	_expect((board._profiles[2]["avatar"] as AvatarSlot).character_id != &"avatar_03" and (board._profiles[2]["avatar"] as AvatarSlot).character_id != (board._profiles[3]["avatar"] as AvatarSlot).character_id, "컴퓨터 아바타는 내 것·서로와 다르다")
	board._mode_toggle.pressed.emit()
	_expect((board._profiles[1]["name"] as Label).text == "플레이어 1", "4P 수동 조작에서는 플레이어 n")
	if _failures.is_empty():
		print("UI_MENU_OK")
		quit(0)
	else:
		for message: String in _failures:
			printerr("UI_MENU_FAIL: " + message)
		quit(1)
