# File: res://tests/ui_lobby_popup_polish_test.gd
# Class: (SceneTree 스크립트, class_name 없음)
# Role: HANDOFF-099·100 회귀 시험 - 대기방(안내 한 줄·코드 배지·복사 표시·규칙 칩·나가기), 도전과제(바깥 누르기·필터 달성/전체·자동 저장 안내),
#       설정/공지 Esc 닫기(소리 한 번), 방 규칙 바깥 누르기, 보조 버튼 위계를 한·영·일 × PC·폰 크기로 확인한다.
extends SceneTree

const PATH: String = "user://ui_lobby_popup_polish_save.json"
const DEV_WORDS: Array[String] = ["브라우저 창을 두 개", "탭 전환", "two browser windows", "ブラウザ"]

var failures: Array[String] = []
var checks: int = 0
var host: Control = null


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func frames(count: int = 3) -> void:
	for _i: int in count:
		await process_frame


func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	PlayerSave.storage_path = PATH
	PlayerSave.use_browser = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	PlayerSave.unlock_achievement(&"ACH_01")
	GameSession.nickname = "테스터"
	GameSession.reset_rules()
	root.content_scale_size = Vector2i(1366, 768)
	for touch: bool in [false, true]:
		MobileSupport.force_touch = touch
		root.size = Vector2i(844, 390) if touch else Vector2i(1366, 768)
		for lang: String in ["ko", "en", "ja"]:
			L10n.set_language(lang)
			var tag: String = "%s %s" % [lang, "폰" if touch else "PC"]
			await _check_lobby(tag)
			await _check_achievements(tag)
			await _check_popups(tag)
	MobileSupport.force_touch = false
	L10n.set_language("ko")
	GameSession.reset_rules()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	for failure: String in failures:
		printerr("LOBBY_POPUP_FAIL ", failure)
	print("UI_LOBBY_POPUP_POLISH: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _click(node: Control) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	node.gui_input.emit(event)


func _escape() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	root.push_input(event)


func _texts(node: Node) -> String:
	var out: PackedStringArray = []
	for child: Node in node.find_children("*", "", true, false):
		if (child is Label or child is Button) and (child as Control).is_visible_in_tree():
			out.append(child.atr(child.text))
	return "\n".join(out)


## 보이는 글자가 제 칸 밖으로 잘리지 않는다.
func _check_fit(node: Node, tag: String) -> void:
	for child: Node in node.find_children("*", "", true, false):
		if not (child is Control and (child as Control).is_visible_in_tree()):
			continue
		if child is MarqueeLabel:
			expect(not (child as MarqueeLabel).scrolling(), "%s 한 줄 글이 칸에 들어간다: %s" % [tag, (child as MarqueeLabel).text])
		elif (child is Button or child is Label) and child.text != "" and child.clip_text and not child.get_parent() is MarqueeLabel:
			var width: float = child.get_theme_font("font").get_string_size(child.atr(child.text), HORIZONTAL_ALIGNMENT_LEFT, -1, child.get_theme_font_size("font_size")).x
			expect(width <= child.size.x + 1.0, "%s 글이 잘리지 않는다: %s" % [tag, child.atr(child.text)])


func _chips(lobby: Lobby) -> Array:
	return lobby.find_child("RuleChips", true, false).get_children().map(func(chip: Node) -> String: return (chip as Label).text)


func _check_lobby(tag: String) -> void:
	var lobby: Lobby = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	lobby.change_scene_enabled = false
	root.add_child(lobby)
	lobby.service.offline_for_test = true
	await frames()
	lobby.start_hosting()
	lobby.service.set_bot(3, true)
	await frames()
	var words: String = _texts(lobby)
	for word: String in DEV_WORDS:
		expect(not words.contains(word), "%s 개발자용 안내가 없다 (%s)" % [tag, word])
	var code: Label = lobby.find_child("RoomCode", true, false) as Label
	expect(code.text == lobby.service.room_code and code.get_theme_font_size("font_size") == 40, tag + " 방 코드는 괄호 없이 40px")
	expect((lobby.find_child("HostHelp", true, false) as Label).text == Lobby.HOST_HELP, tag + " 안내는 한 줄")
	expect(not lobby.find_children("*", "Button", true, false).any(func(button: Node) -> bool: return (button as Button).text == "방 닫고 나가기"), tag + " [방 닫고 나가기]가 없다")
	var view: Rect2 = lobby.get_viewport_rect()
	expect(view.encloses((lobby._panel_box.get_parent() as Control).get_global_rect()), tag + " 대기방 판이 화면 안")
	_check_fit(lobby._panel_box, tag + " 대기방")
	# 복사 표시: 두 버튼 모두 잠깐 [복사했어요!]였다가 돌아온다
	lobby.copy_room_code()
	lobby.copy_invite_link()
	var copy: Button = lobby.find_child("CopyRoomCode", true, false) as Button
	var invite: Button = lobby.find_child("CopyInviteLink", true, false) as Button
	expect(copy.text == "복사했어요!" and invite.text == "복사했어요!", tag + " 복사하면 버튼이 [복사했어요!]")
	for pair: Array in [[copy, "코드 복사"], [invite, "초대 링크 복사"]]:
		var tween: Tween = (pair[0] as Button).get_meta("copied_tween") as Tween
		tween.custom_step(Lobby.COPIED_SECONDS - 0.3)
		expect((pair[0] as Button).text == "복사했어요!", tag + " 1.8초 전에는 그대로")
		tween.custom_step(0.4)
		expect((pair[0] as Button).text == pair[1], "%s 1.8초 뒤 [%s]로 돌아온다" % [tag, pair[1]])
	# 규칙 칩: 기본 4개 → 방장이 바꾸면 바로 따라간다
	expect(_chips(lobby).size() == 4, "%s 기본 규칙 칩 4개 (%s)" % [tag, _chips(lobby)])
	var ban: String = String(CardRegistry.all_ids()[0])
	for rule: Array in [["trap_reveal", false], ["laws", false], ["super_freq", 3], ["speed", "speed"], ["random_start_tool", true], ["card_bans", [ban]]]:
		GameSession.set_rule(rule[0], rule[1])
	lobby.service.broadcast_rules()
	await frames()
	var host_chips: Array = _chips(lobby)
	for word: String in ["함정 비공개", "법전 끄기", "초증강 대축제", "스피드전", "랜덤 도구", "밴 1개"]:
		expect(host_chips.has(word), "%s 방장 칩에 %s (%s)" % [tag, word, host_chips])
	expect(view.encloses((lobby._panel_box.get_parent() as Control).get_global_rect()), tag + " 규칙 칩이 늘어도 판이 화면 안")
	_check_fit(lobby._panel_box, tag + " 대기방(칩 전부)")
	# 참가자: 방장이 보낸 규칙으로 같은 칩
	var sent: Dictionary = GameSession.room_rules()
	GameSession.reset_rules()
	lobby.leave_room()
	lobby.service.guest_rules = sent
	lobby.mode = Lobby.Mode.GUEST
	lobby._guest_connected = true
	lobby._rebuild()
	await frames()
	expect(_chips(lobby) == host_chips, "%s 참가자 칩이 방장과 같다 (%s)" % [tag, _chips(lobby)])
	# 상단 [←]로 방을 정상 종료한다
	lobby.leave_room()
	lobby.start_hosting()
	await frames()
	expect(lobby.service.in_room(), tag + " 다시 방을 만들었다")
	(lobby._top["back"] as Button).pressed.emit()
	await frames()
	expect(not lobby.service.in_room() and lobby.mode != Lobby.Mode.HOST, tag + " 상단 [←]가 방을 닫는다")
	lobby.queue_free()
	await frames()


func _open_host() -> Control:
	host = Control.new()
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	return host


func _check_achievements(tag: String) -> void:
	_open_host()
	var overlay: AchievementOverlay = AchievementOverlay.open(host, func() -> void: pass)
	await frames()
	var intro: Button = overlay.find_child("Filter_%s" % AchievementCatalog.INTRO, true, false) as Button
	expect(intro.text.ends_with("(%d/%d)" % [AchievementCatalog.filter_unlocked(AchievementCatalog.INTRO), AchievementCatalog.filter_count(AchievementCatalog.INTRO)]) and intro.text.contains("(1/"), "%s 필터에 달성/전체 (%s)" % [tag, intro.text])
	PlayerSave.unlock_achievement(&"ACH_02")
	overlay.refresh()
	await frames()
	expect(intro.text.contains("(2/"), "%s 새로 고치면 필터 수가 따라온다 (%s)" % [tag, intro.text])
	expect(overlay.find_child("Saved", true, false) == null and not _texts(overlay).contains("★"), tag + " 카드마다 자동 저장 글·별표가 없다")
	var note: Label = overlay.find_child("ScopeNote", true, false) as Label
	expect(note.text.contains("백업 코드에 자동 저장") and (L10n.current_lang == "ko" or note.atr(note.text) != note.text), "%s 아래 한 줄에 자동 저장 안내 (%s)" % [tag, note.atr(note.text)])
	_check_fit(overlay, tag + " 도전과제")
	_click(overlay.find_child("Dim", true, false) as Control)
	await frames()
	expect(not is_instance_valid(overlay), tag + " 바깥을 누르면 도전과제가 닫힌다")
	PlayerSave.reset_cache()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.unlock_achievement(&"ACH_01")
	host.queue_free()
	await frames()


func _check_popups(tag: String) -> void:
	_open_host()
	# 설정: 보조 [기본값으로]는 저대비 크림, Esc로 닫힘
	LobbyTheme.show_settings(host)
	await frames()
	var settings: Control = host.get_child(0) as Control
	var reset: Button = null
	for button: Node in settings.find_children("*", "Button", true, false):
		if (button as Button).text == "기본값으로":
			reset = button as Button
	expect(reset != null and (reset.get_theme_stylebox("normal") as StyleBoxFlat).bg_color == Color("f7f1df") and (reset.get_theme_stylebox("normal") as StyleBoxFlat).shadow_size == 0, tag + " [기본값으로]는 저대비 보조 버튼")
	var note: String = "번역이 아직 없는 문구는 한국어로 나와요"
	expect(settings.find_children("*", "Label", true, false).any(func(label: Node) -> bool: return (label as Label).text == note), tag + " 설정 안내 해요체")
	for text: String in [note, "게임 중 말이 잡히거나 완주하면 이렇게 반응해요"]:
		expect(L10n.current_lang == "ko" or L10n.t(text) != text, "%s 번역이 있다: %s" % [tag, text])
	_escape()
	await frames()
	expect(not is_instance_valid(settings), tag + " Esc로 설정이 닫힌다")
	# 공지: 괄호·네모 기호 없음, Esc로 닫히며 닫기 소리 한 번
	UpdateNotes.open(host)
	await frames()
	var notes: Control = host.find_child("UpdateNotesPopup", true, false) as Control
	for label: Node in notes.find_children("*", "Label", true, false):
		var text: String = (label as Label).text
		expect(not text.begins_with("■") and not text.contains("▼ [") and not text.contains("▲ ["), "%s 공지 표기 (%s)" % [tag, text.left(20)])
	var closed: Array[int] = [0]
	(notes as LobbyTheme.PopupOverlay).dismissed.connect(func() -> void: closed[0] += 1)
	Sfx._last_play_ms.erase(&"notice_close")
	_escape()
	_escape()
	expect(closed[0] == 1, "%s Esc를 두 번 눌러도 닫힘(소리)은 한 번 (%d)" % [tag, closed[0]])
	await frames()
	expect(not is_instance_valid(notes), tag + " Esc로 공지가 닫힌다")
	# 방 규칙: 바깥을 누르면 고른 값을 지킨 채 닫힌다
	var panel: RoomRulesPanel = RoomRulesPanel.open(host, true)
	await frames()
	var signals: Array[int] = [0]
	panel.closed.connect(func() -> void: signals[0] += 1)
	panel._on_pick(true, "random_start_tool")
	expect(bool(GameSession.room_rules()["random_start_tool"]), tag + " [랜덤 시작]을 켜면 방 규칙에 저장된다")
	_click(panel.find_child("Dim", true, false) as Control)
	await frames()
	expect(not is_instance_valid(panel) and signals[0] == 1 and bool(GameSession.room_rules()["random_start_tool"]), "%s 바깥을 누르면 방 규칙이 닫히고 값은 남는다 (%d)" % [tag, signals[0]])
	GameSession.reset_rules()
	host.queue_free()
	await frames()
