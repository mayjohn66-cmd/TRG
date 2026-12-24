# File: res://scenes/start_menu.gd
# Class: class_name StartMenu
# Role: 게임 시작 전 메뉴(밝은 민트/청록 테마). 1단계 타이틀 + 교주의 이름 -> 2단계 큼직한 모드 카드 3장([놀이터] AI 대결 / [친선 줘팸터] 방 코드 친선전 / [익명 줘팸터] 빠른 랜덤 매칭) -> 훈련은 AI 인원 선택 후 메인 보드로, 나머지는 로비 씬으로 넘어간다
class_name StartMenu
extends Control

const BOARD_SCENE: String = "res://scenes/main_board.tscn"
const LOBBY_SCENE: String = "res://scenes/lobby.tscn"
const MIN_AI: int = 1
const MAX_AI: int = 3

## 테스트에서 씬 전환을 막기 위한 스위치.
var change_scene_enabled: bool = true
## 1 타이틀(이름) / 2 모드 선택 / 3 훈련 설정 / 4 아바타 설정
var step: int = 1
var ai_count: int = MAX_AI

var _top: Dictionary = {}
var _bottom: Dictionary = {}
var _name_page: VBoxContainer = null
var _mode_page: Control = null
var _hub_profile: Dictionary = {}
## 맨 아래 한 줄 면책 문구 (허브에서는 아래 띠가 숨으므로 화면 맨 아래로 내린다).
var _fan_notice: Label = null
var _train_page: HBoxContainer = null
var _avatar_page: VBoxContainer = null
var _avatar_button: Button = null
var _avatar_preview: AvatarSlot = null
var _avatar_name: Label = null
var _avatar_tiles: Dictionary = {}
const HUB_AVATAR_HEIGHT: float = 520.0
## 허브 위쪽 줄·프로필 버튼의 고정 크기 (언어를 바꿔도 자리가 그대로다).
const HUB_LANGUAGE_WIDTH: float = 160.0
const HUB_BUTTON_GAP: int = 22
const HUB_ACHIEVEMENT_WIDTH: float = 210.0
const HUB_AVATAR_BUTTON: Vector2 = Vector2(210, 50)
const HUB_RENAME_BUTTON: Vector2 = Vector2(112, 40)
## 허브 아래 가운데 타이틀 로고 너비 (230px의 120%).
const HUB_LOGO_WIDTH: float = 276.0
var _name_edit: LineEdit = null
var _error_label: Label = null
var _confirm_button: Button = null
var _hello_label: Label = null
var _ai_button: Button = null
var _multi_button: Button = null
var _quick_button: Button = null
var _back_button: Button = null
var _train_start: Button = null
## 놀이터 난이도 = 불닭 Fire Level 1~5 (게이지·라면 그릇).
var _fire_picker: FireLevelPicker = null
## 이어하기 링크 주소(?s=)는 접속 후 첫 메뉴에서 한 번만 읽는다.
static var _url_checked: bool = false
## 웹 로딩 스플래시는 첫 메뉴에서 한 번만 걷는다 (게임에서 돌아와 메뉴를 다시 만들 때는 이미 걷혀 있다).
static var _splash_released: bool = false
var _mobile: MobileSupport = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	LobbyTheme.add_background(self, true)
	_top = LobbyTheme.add_top_bar(self, "", _on_back_pressed, "규칙", _show_rules)
	_back_button = _top["back"]
	_bottom = LobbyTheme.add_bottom_bar(self, "", "설정", _show_settings)
	_hello_label = _bottom["name"]
	var fan_notice := Label.new()
	_fan_notice = fan_notice
	fan_notice.name = "FanNotice"
	fan_notice.text = "v%s · 비공식 팬게임 (원작사와 무관한 비영리 무료 배포물)" % GameSession.version()
	fan_notice.add_theme_font_size_override("font_size", 12)
	fan_notice.add_theme_color_override("font_color", Color(0.17, 0.35, 0.12, 0.85))
	fan_notice.modulate.a = 0.75  # 한 줄 면책 문구: 작고 옅게
	fan_notice.add_theme_color_override("font_outline_color", Color("fff6df"))
	fan_notice.add_theme_constant_override("outline_size", 3)
	fan_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fan_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fan_notice.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	fan_notice.offset_top = -LobbyTheme.bar_height() - 26.0
	fan_notice.offset_bottom = -LobbyTheme.bar_height() - 4.0
	add_child(fan_notice)
	var area := CenterContainer.new()
	area.set_anchors_preset(Control.PRESET_FULL_RECT)
	area.offset_top = LobbyTheme.bar_height()
	area.offset_bottom = -LobbyTheme.bar_height()
	add_child(area)
	var stack := VBoxContainer.new()
	area.add_child(stack)
	_build_name_page(stack)
	_build_mode_page()
	_build_train_page(stack)
	_build_avatar_page(stack)
	GameSession.load_settings()
	RoomCode.capture_invite_from_url()  # 친선 초대 링크(?room=코드): 아래에서 주소창을 이어하기 링크로 바꾸기 전에 읽는다
	# 웹: 이어하기 링크(?s=코드&n=닉네임)로 들어왔으면 그 기록을 이 브라우저에 합치고 바로 그 계정으로 시작한다 (한 번만)
	if not _url_checked:
		_url_checked = true
		if PlayerSave.consume_url_applied():
			GameSession.reload_from_save()
		PlayerSave.save()  # 처음 접속(기록 없음)도 저장하고 주소창을 이 브라우저의 이어하기 링크로
	Sfx.unlock()  # 저장된 음량을 적용하고 첫 버튼 클릭 전에 플레이어 풀을 준비한다.
	Sfx.bgm_play.call_deferred(Sfx.LOBBY_TRACK)
	var saved: String = GameSession.load_saved()
	if saved != "":
		_name_edit.text = saved
	# 게임이나 로비에서 돌아온 경우(이미 이름을 정했다)에는 모드 선택부터 보여 준다.
	if GameSession.nickname != "":
		_name_edit.text = GameSession.nickname
		_hello_label.text = "%s 교주님" % GameSession.nickname
		_show_step(2)
		_follow_invite.call_deferred()
	else:
		_show_step(1)  # 모바일에서 키보드가 불쑥 뜨지 않도록 입력칸은 눌러야 입력된다
	_mobile = MobileSupport.new()
	add_child(_mobile)
	# 놀이터 라면 그릇의 3D 셰이더를 첫 화면과 함께 미리 컴파일한다: 놀이터를 처음 열 때 2~3초 멈추던 것을 메뉴 로딩에 묻는다.
	_prewarm_and_reveal.call_deferred()
	GamePack.prefetch()  # 웹: 메뉴가 뜨면 게임 묶음(보드·연출·그림)을 뒤에서 받기 시작한다
	AchievementToast.flush_deferred.call_deferred(get_tree())  # 결과 화면을 못 보고 나온 판의 결과 업적: 허브 우하단 (HANDOFF-073 Q8)


## 그릇을 한 번 몰래 그려 셰이더를 컴파일하고, 그 프레임이 지나면 웹 로딩 스플래시를 걷는다 (멈춘 첫 프레임을 스플래시가 가린다).
func _prewarm_and_reveal() -> void:
	if _fire_picker != null:
		_fire_picker.prewarm()
	for i: int in 2:
		await get_tree().process_frame
	if OS.has_feature("web") and not _splash_released:
		_splash_released = true
		JavaScriptBridge.eval("window.trgBootReady && window.trgBootReady()", true)


func _build_name_page(parent: VBoxContainer) -> void:
	_name_page = VBoxContainer.new()
	_name_page.custom_minimum_size = Vector2(520, 0)
	_name_page.add_theme_constant_override("separation", 10)
	parent.add_child(_name_page)
	_name_page.add_child(HubKit.logo("초증강", "엘리아스 마블", "HYPER ELIAS MARBLE"))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	_name_page.add_child(gap)
	_name_page.add_child(LobbyTheme.label("교주의 이름", 24, LobbyTheme.TEAL))
	_name_edit = LobbyTheme.input_field("닉네임 (최대 %d자)" % GameSession.MAX_NICKNAME_LENGTH, 26, GameSession.MAX_NICKNAME_LENGTH)
	_name_edit.custom_minimum_size = Vector2(0, 52)
	_name_edit.text_submitted.connect(func(_text: String) -> void: confirm_nickname())
	_name_edit.text_changed.connect(func(_text: String) -> void: _error_label.text = "")
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 아이패드·폰: 칸을 누르면 기본 입력 창으로 받는다 (캔버스 위에서는 키패드가 안 올라오는 기기가 있다)
	MobileSupport.attach_native_text_input(_name_edit, "교주의 이름 (최대 %d자)" % GameSession.MAX_NICKNAME_LENGTH)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.add_child(_name_edit)
	# 키패드가 안 뜨거나 입력을 건너뛰고 싶으면 [랜덤 닉네임] 한 번으로 바로 입장할 수 있다
	var random_button: Button = LobbyTheme.big_button("랜덤 닉네임", func() -> void:
		MobileSupport.apply_text(_name_edit, GameSession.random_nickname()), 22)
	random_button.name = "RandomNicknameButton"
	random_button.custom_minimum_size = Vector2(150, 52)
	name_row.add_child(random_button)
	_name_page.add_child(name_row)
	_error_label = LobbyTheme.label("", 15, Color("d6336c"))
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_page.add_child(_error_label)
	_confirm_button = LobbyTheme.big_button("입장하기", confirm_nickname, 44)
	_confirm_button.name = "ConfirmButton"
	_name_page.add_child(_confirm_button)


## 모드 선택 화면 = 마을 허브: 왼쪽에 내 아바타 + 닉네임 + [아바타 설정], 오른쪽에서 어디로 대결할지 고른다 (놀이터 / 친선 줘팸터 / 익명 줘팸터).
func _build_mode_page() -> void:
	_mode_page = Control.new()
	_mode_page.name = "Hub"
	_mode_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mode_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mode_page)
	# 위쪽 줄(오른쪽): 언어 변경 · 공지사항 · 도감(규칙 책자) · 설정 (팁 띠는 없앴다)
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = 14
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_page.add_child(top)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fill)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", HUB_BUTTON_GAP)  # 오른쪽 위 버튼들은 몰아넣지 않고 간격을 띄운다
	buttons.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(buttons)
	if AchievementCatalog.is_open():
		buttons.add_child(_build_achievement_button())  # 1.4.0 도전과제 N/30 (HANDOFF-073)
	var language := LobbyTheme.language_toggle()  # [🌐 KR / EN]: 규칙·설정 버튼 옆
	_style_hub_utility(language)
	language.icon = LanguageToggle.translation_icon(24)
	language.trailing_caret = true
	language.add_theme_constant_override("h_separation", 10)
	buttons.add_child(language)
	var notes_button: Button = HubKit.round_button("HubUpdates", &"notes", _show_updates, 56.0)
	Sfx.bind_button(notes_button, &"notice_open")
	notes_button.tooltip_text = "공지사항"
	_add_new_badge(notes_button)
	buttons.add_child(notes_button)
	var rules_button: Button = HubKit.round_button("HubRules", &"book", _show_rules, 56.0)
	rules_button.tooltip_text = "규칙 책자"
	buttons.add_child(rules_button)
	var settings_button: Button = HubKit.round_button("HubSettings", &"gear", _show_settings, 56.0)
	buttons.add_child(settings_button)
	for quiet: Button in [notes_button, rules_button, settings_button]:
		HubKit.soften(quiet)
	# 왼쪽: 큼직한 전신 아바타 + 닉네임 + 아바타 설정 (타이틀은 오른쪽 아래)
	var left := VBoxContainer.new()
	left.name = "ProfileCapsule"
	left.set_anchors_preset(Control.PRESET_TOP_LEFT)
	left.offset_left = 40
	left.offset_top = 64
	left.offset_right = 600
	left.add_theme_constant_override("separation", 8)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_page.add_child(left)
	var avatar_holder := CenterContainer.new()
	avatar_holder.name = "AvatarHolder"
	avatar_holder.custom_minimum_size = Vector2(0, HUB_AVATAR_HEIGHT)
	left.add_child(avatar_holder)
	var id: StringName = AvatarCatalog.sanitize(GameSession.avatar_id)
	var avatar: Control = HubKit.avatar_full(id, AvatarCatalog.color_of(id), HUB_AVATAR_HEIGHT)
	avatar_holder.add_child(avatar)
	var plate_row := CenterContainer.new()
	left.add_child(plate_row)
	var plate := PanelContainer.new()
	plate.custom_minimum_size = Vector2(300, 56)  # 높이 고정: 글꼴이 다른 언어에서도 아래 버튼이 흔들리지 않는다
	plate.add_theme_stylebox_override("panel", HubArt.skin(&"mode_green", 42, 4.0))
	plate_row.add_child(plate)
	var name_label := HubKit.outlined(GameSession.display_nickname(), 28, Color.WHITE, Color("17591f"), 6)
	name_label.name = "ProfileName"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(name_label)
	var buttons_row := HBoxContainer.new()
	buttons_row.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_row.add_theme_constant_override("separation", 10)
	left.add_child(buttons_row)
	_avatar_button = LobbyTheme.cream_button("아바타 설정", open_avatar, 22)
	_avatar_button.name = "AvatarButton"
	_avatar_button.custom_minimum_size = HUB_AVATAR_BUTTON
	_avatar_button.add_theme_font_size_override("font_size", 20)
	_fix_hub_button(_avatar_button)
	buttons_row.add_child(_avatar_button)
	var rename := LobbyTheme.small_button("이름 바꾸기", func() -> void: _on_back_pressed(), &"teal", 14)
	rename.name = "RenameButton"
	rename.custom_minimum_size = HUB_RENAME_BUTTON
	rename.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fix_hub_button(rename)
	buttons_row.add_child(rename)
	# 이 브라우저의 고유 #태그 (영구 기록: 다음 접속에도 같다)
	var tag_label := HubKit.outlined("#%s" % GameSession.player_tag(), 18, Color("fff6df"), Color("17591f"), 5)
	tag_label.name = "ProfileTag"
	tag_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tag_label.custom_minimum_size = Vector2(0, 30)
	left.add_child(tag_label)
	left.move_child(tag_label, plate_row.get_index() + 1)
	_hub_profile = {"name": name_label, "avatar": avatar, "holder": avatar_holder, "tag": tag_label}
	# 웹: 내 아바타의 대기 애니메이션 묶음을 먼저 받고, 도착하면 허브의 전신 아바타를 움직이는 그림으로 바꾼다
	AvatarPacks.request(id, true)
	AvatarPacks.when_ready(self, func(ready_id: StringName) -> void:
		if ready_id == AvatarCatalog.sanitize(GameSession.avatar_id):
			_refresh_hub())
	# 오른쪽: 대결 장소 고르기
	var right := VBoxContainer.new()
	right.name = "ModeColumn"
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -690
	right.offset_right = -28
	right.offset_top = 96
	right.add_theme_constant_override("separation", 16)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_page.add_child(right)
	# Japanese has taller font metrics. Keep the heading's layout slot fixed;
	# its line can grow around the center without pushing the mode cards down.
	var heading_slot := Control.new()
	heading_slot.name = "ModeHeadingSlot"
	heading_slot.custom_minimum_size.y = 31.0
	heading_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(heading_slot)
	var heading := HubKit.outlined("어디로 대결하러 갈까요?", 28, Color.WHITE, Color("2c7a1f"), 8)
	heading_slot.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.grow_vertical = Control.GROW_DIRECTION_BOTH
	_ai_button = HubKit.mode_card("TrainingCard", &"sword", "놀이터", "컴퓨터 1~3명 · 혼자서 연습", open_training, &"green")
	right.add_child(_ai_button)
	_multi_button = HubKit.mode_card("SecretCard", &"key", "친선 줘팸터", "방 코드 5자리 · 친구와 친선 대결", open_lobby, &"blue")
	right.add_child(_multi_button)
	_quick_button = HubKit.mode_card("QuickCard", &"dice", "익명 줘팸터", "15초 자동 매칭 · 모르는 상대와 바로 대결", open_quick_match, &"pink")
	right.add_child(_quick_button)
	_refresh_mode_badge()
	# 타이틀은 하단 중앙에 작게 두고, 영문 부제 자리에는 비영리 무료 배포물이라고 적는다 (안내 문구 바로 위)
	# 비영리 문구는 맨 아래 한 줄 면책 문구로 합쳐서 로고 밑 부제는 비운다 (로고는 예전 230px보다 20% 크게)
	var logo := HubKit.logo("초증강", "엘리아스 마블", "", HUB_LOGO_WIDTH)
	logo.name = "HubLogoCorner"
	(logo.get_node("LogoSubtitle") as Label).visible = false
	logo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	logo.anchor_left = 0.5
	logo.anchor_right = 0.5
	logo.offset_left = -HUB_LOGO_WIDTH / 2.0
	logo.offset_right = HUB_LOGO_WIDTH / 2.0
	logo.offset_top = -LobbyTheme.bar_height() - 24.0 - HUB_LOGO_WIDTH / 2.0
	logo.offset_bottom = -LobbyTheme.bar_height() - 24.0
	_mode_page.add_child(logo)
	_refresh_hub()


## 크기가 고정된 허브 버튼: 언어를 바꿔도 버튼 크기·위치가 그대로다 (긴 번역은 말줄임).
func _fix_hub_button(button: Button) -> void:
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


## 허브의 작은 보조 버튼은 같은 높이·모서리·선 굵기를 쓴다. 너비는 고정이라 언어를 바꿔도 위쪽 줄이 흔들리지 않는다.
func _style_hub_utility(button: Button) -> void:
	button.custom_minimum_size = Vector2(HUB_LANGUAGE_WIDTH, 56)  # 색은 UX-11에 맞춰 한 톤 낮췄다 (모드 카드가 주연)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 17)
	var ink := Color("5f6355")
	var edge := Color("a7aa98")
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var fill := Color("f2ecdc")
		if state == "hover":
			fill = Color("faf7ee")
		elif state == "pressed":
			fill = Color("e2dac6")
		var box: StyleBoxFlat = LobbyTheme.style(fill, edge, 2, 22)
		box.content_margin_left = 16
		box.content_margin_right = 32
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		button.add_theme_stylebox_override(state, box)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		button.add_theme_color_override(state, ink)


## 허브 위쪽 [★ 도전과제 N/30] 버튼: 누르면 도전과제 오버레이 (그 안의 [기록 백업/복구]는 도감의 백업 팝업을 연다).
var _achievement_button: Button = null


func _build_achievement_button() -> Button:
	_achievement_button = Button.new()
	_achievement_button.name = "HubAchievements"
	_achievement_button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_achievement_button.focus_mode = Control.FOCUS_NONE
	_achievement_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_style_hub_utility(_achievement_button)
	_achievement_button.custom_minimum_size = Vector2(HUB_ACHIEVEMENT_WIDTH, 56)
	_achievement_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_achievement_button.pressed.connect(open_achievements)
	Sfx.bind_button(_achievement_button, &"ui_click")
	_refresh_achievement_button()
	return _achievement_button


func _refresh_achievement_button() -> void:
	if _achievement_button != null:
		_achievement_button.text = "★ " + L10n.tf("도전과제 %d/%d", [PlayerSave.achievement_count(), AchievementCatalog.count()])


func open_achievements() -> AchievementOverlay:
	return AchievementOverlay.open(self, _open_backup_from_achievements)


func _open_backup_from_achievements() -> void:
	var book: Control = _open_rulebook(0)
	if book != null and book.has_method("show_save_popup"):
		book.call("show_save_popup")


## UX-11 (HANDOFF-096): 모드 카드 3장 중 하나만 강조한다. 처음 온 사람은 [놀이터]에 [추천], 다시 온 사람은 마지막에 한 모드에 [최근 플레이].
func _refresh_mode_badge() -> void:
	var last: String = str(PlayerSave.get_value("last_mode", ""))
	var target: Button = {"friend": _multi_button, "quick": _quick_button}.get(last, _ai_button)
	for card: Button in [_ai_button, _multi_button, _quick_button]:
		if card != null:
			HubKit.set_mode_badge(card, ("추천" if last == "" else "최근 플레이") if card == target else "")


## 허브의 이름·아바타를 현재 값으로 맞춘다.
func _refresh_hub() -> void:
	_refresh_achievement_button()
	_refresh_mode_badge()
	if _hub_profile.is_empty():
		return
	(_hub_profile["name"] as Label).text = GameSession.display_nickname()
	(_hub_profile["tag"] as Label).text = "#%s" % GameSession.player_tag()
	var id: StringName = AvatarCatalog.sanitize(GameSession.avatar_id)
	var holder: Control = _hub_profile["holder"]
	(_hub_profile["avatar"] as Control).queue_free()
	var fresh: Control = HubKit.avatar_full(id, AvatarCatalog.color_of(id), HUB_AVATAR_HEIGHT)
	holder.add_child(fresh)
	_hub_profile["avatar"] = fresh


func _build_train_page(parent: VBoxContainer) -> void:
	# 놀이터는 늘 컴퓨터 3명과 겨룬다 (인원 고르기는 없앴다). 화면은 2분할: 왼쪽 보드판 고르기(그림·설명), 오른쪽 난이도 + 게임 시작.
	_train_page = HBoxContainer.new()
	_train_page.custom_minimum_size = Vector2(1100, 0)
	_train_page.add_theme_constant_override("separation", 28)
	parent.add_child(_train_page)
	_train_page.add_child(_build_board_picker())
	var right := VBoxContainer.new()
	right.name = "TrainRight"
	right.custom_minimum_size = Vector2(520, 0)
	right.add_theme_constant_override("separation", 18)
	_train_page.add_child(right)
	var note: MarqueeLabel = MarqueeLabel.create("컴퓨터 3명과 겨룹니다. 제한 시간 없이 천천히 연습하세요.", 18, LobbyTheme.BLUE, Vector2(488, 28), HORIZONTAL_ALIGNMENT_CENTER, "TrainNote").shrink_to_fit(13)
	var note_pill := PanelContainer.new()
	note_pill.name = "TrainNotePill"
	note_pill.add_theme_stylebox_override("panel", LobbyTheme.style(Color(1, 1, 1, 0.78), LobbyTheme.BLUE, 2, 18, 0, 8))
	note_pill.add_child(note)
	right.add_child(note_pill)
	# 난이도: 불닭 매운맛 지표 Fire Level 1~5 (기본 Lv.2 로제, 고른 값은 다음 접속에도 남는다)
	_fire_picker = FireLevelPicker.create(GameSession.bot_difficulty())
	_fire_picker.level_chosen.connect(set_difficulty)
	var fire_panel := PanelContainer.new()
	fire_panel.name = "FirePanel"
	fire_panel.add_theme_stylebox_override("panel", LobbyTheme.style(Color(1, 1, 1, 0.82), LobbyTheme.BLUE, 3, 26, 0, 10))
	fire_panel.add_child(_fire_picker)
	fire_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL  # 오른쪽 칸이 왼쪽 보드판 칸과 같은 높이로 늘어나 아래가 맞는다
	right.add_child(fire_panel)
	# AI 대전은 난이도(불꽃)가 규칙을 정한다 — 방 규칙 설정은 친선전 방장 전용
	_train_start = LobbyTheme.cream_button("게임 시작", start_ai_game, 40)
	_train_start.name = "StartTraining"
	_train_start.clip_text = true
	_train_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_train_start.custom_minimum_size = Vector2(0, 78)  # 글꼴(언어)에 따라 줄 높이가 달라도 버튼 높이는 그대로
	right.add_child(_train_start)
	_refresh_train_label()
	_refresh_difficulty()


## 보드판 고르기 (컴퓨터 대전 시작 화면, 왼쪽 칸): [보드판] 제목 + 보드마다 토글 버튼 + 고른 보드의 그림과 설명.
## 고른 보드는 프로필에 남아 다음 판에도 쓴다 (GameSession.set_board).
var _board_buttons: Array = []  # [[보드 id, 버튼], ...]
var _board_preview: TextureRect = null
var _board_chips: HBoxContainer = null
var _board_law: MarqueeLabel = null
const BOARD_PREVIEW_DIR: String = "res://assets/ui/trickcal/board_preview/"


func _build_board_picker() -> Control:
	var panel := PanelContainer.new()
	panel.name = "BoardPanel"
	panel.custom_minimum_size = Vector2(552, 0)
	panel.add_theme_stylebox_override("panel", LobbyTheme.style(Color(1, 1, 1, 0.82), LobbyTheme.BLUE, 4, 30, 6, 18))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var head := LobbyTheme.label("보드판", 26, LobbyTheme.BLUE)
	head.name = "BoardHead"
	head.custom_minimum_size = Vector2(0, 46)  # 글꼴(언어)마다 줄 높이가 달라도 칸 높이는 그대로
	column.add_child(head)
	if ReleaseGate.is_open("1.4.0"):
		_build_board_carousel(column)  # 1.4.0 M6: [<] 보드명 [>] + 미니 점 (보드가 늘어도 그대로)
	else:
		_build_board_grid(column)
	# 고른 보드의 그림 (둥근 모서리로 잘라 보여 준다)
	var frame := PanelContainer.new()
	frame.name = "BoardPreviewFrame"
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	frame.add_theme_stylebox_override("panel", LobbyTheme.style(Color("dfeef2"), LobbyTheme.BLUE, 0, 22))
	column.add_child(frame)
	_board_preview = TextureRect.new()
	_board_preview.name = "BoardPreview"
	_board_preview.custom_minimum_size = Vector2(516, 326)
	_board_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_board_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(_board_preview)
	# 요약 카드 (HANDOFF-097): 핵심 기믹 칩 2개 + 전용 특수 승리 한 줄
	var card: PanelContainer = LobbyTheme.summary_card("BoardSummary", Vector2(516, 96))
	column.add_child(card)
	var summary := VBoxContainer.new()
	summary.alignment = BoxContainer.ALIGNMENT_CENTER
	summary.add_theme_constant_override("separation", 8)
	card.add_child(summary)
	_board_chips = HBoxContainer.new()
	_board_chips.name = "BoardGimmicks"
	_board_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	_board_chips.add_theme_constant_override("separation", 10)
	summary.add_child(_board_chips)
	_board_law = MarqueeLabel.create("", MobileSupport.text_px(16), LobbyTheme.INK, Vector2(490, 26), HORIZONTAL_ALIGNMENT_CENTER, "BoardLawLine").shrink_to_fit(11)
	summary.add_child(_board_law)
	_refresh_board_picker()
	return panel



var _board_plate: Label = null
var _board_plate_box: PanelContainer = null
## 기믹 칩 색: 첫째 칸(상점 자리)은 주황, 둘째 칸(장치 자리)은 파랑.
const GIMMICK_TONES: Array = [[Color("fff6e4"), Color("d9942b"), Color("6b3d05")], [Color("e6f3ff"), Color("3b78bd"), Color("1c4a80")]]


## 1.4.0 놀이터 보드판 캐러셀 (V1_4 9.7 · 10.8 O2): 화살표 54×52 + 보드 테마 색 이름판 H 52 + 클릭 가능한 미니 점 (버튼 이름 Board_<id>는 그대로).
func _build_board_carousel(column: VBoxContainer) -> void:
	var stepper := HBoxContainer.new()
	stepper.name = "BoardStepper"
	stepper.add_theme_constant_override("separation", 8)
	column.add_child(stepper)
	var prev := LobbyTheme.small_button("<", _step_board.bind(-1), &"blue", 24)
	prev.name = "BoardPrev"
	prev.custom_minimum_size = Vector2(54, 52)
	stepper.add_child(prev)
	var plate := PanelContainer.new()
	plate.name = "BoardPlate"
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	plate.custom_minimum_size = Vector2(0, 52)
	stepper.add_child(plate)
	_board_plate_box = plate  # 색은 고른 보드의 테마를 따른다 (_refresh_board_picker)
	_board_plate = LobbyTheme.label("", 22)
	_board_plate.name = "BoardPlateText"
	_board_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_board_plate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_board_plate.clip_text = true
	plate.add_child(_board_plate)
	var next := LobbyTheme.small_button(">", _step_board.bind(1), &"blue", 24)
	next.name = "BoardNext"
	next.custom_minimum_size = Vector2(54, 52)
	stepper.add_child(next)
	var dots := HBoxContainer.new()
	dots.name = "BoardButtons"
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 10)
	column.add_child(dots)
	_board_buttons.clear()
	for board: Dictionary in BoardCatalog.available():
		var dot := Button.new()
		dot.name = "Board_%s" % board["id"]
		dot.toggle_mode = true
		dot.focus_mode = Control.FOCUS_NONE
		dot.tooltip_text = str(board["name"])
		dot.custom_minimum_size = Vector2(16, 16)
		dot.pressed.connect(_on_board_picked.bind(board["id"]))
		dots.add_child(dot)
		_board_buttons.append([board["id"], dot])


func _step_board(delta: int) -> void:
	var boards: Array = BoardCatalog.available()
	var at: int = 0
	for index: int in boards.size():
		if boards[index]["id"] == GameSession.board_id():
			at = index
	_on_board_picked(boards[posmod(at + delta, boards.size())]["id"])


## 1.4.0 전 빌드의 보드 버튼 격자.
func _build_board_grid(column: VBoxContainer) -> void:
	# 보드가 많으면 두 줄 격자 (한 줄에 다 넣으면 "모나티엄 도시"처럼 긴 이름이 잘린다)
	var row := GridContainer.new()
	row.name = "BoardButtons"
	row.columns = mini(3, ceili(BoardCatalog.available().size() / 2.0)) if BoardCatalog.available().size() > 3 else BoardCatalog.available().size()
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	column.add_child(row)
	_board_buttons.clear()
	for board: Dictionary in BoardCatalog.available():
		var button := LobbyTheme.small_button(str(board["name"]), _on_board_picked.bind(board["id"]), &"blue", 20)
		button.name = "Board_%s" % board["id"]
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0, 50)  # 일본어 글꼴 줄 높이에도 같은 높이
		button.clip_text = true
		row.add_child(button)
		_board_buttons.append([board["id"], button])


func _on_board_picked(id: StringName) -> void:
	GameSession.set_board(id)
	_refresh_board_picker()


func _refresh_board_picker() -> void:
	var theme_colors: Dictionary = BoardCatalog.plate_of(GameSession.board_id())
	for pair: Array in _board_buttons:
		var chosen: bool = pair[0] == GameSession.board_id()
		var button: Button = pair[1]
		button.set_pressed_no_signal(chosen)
		if _board_plate != null:  # 1.4.0 캐러셀의 미니 점: 고른 보드는 길쭉한 테마 색 점
			button.custom_minimum_size = Vector2(34 if chosen else 16, 16)
			for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
				button.add_theme_stylebox_override(state_name, LobbyTheme.style(theme_colors["edge"] if chosen else Color("ced4da"), theme_colors["ink"] if chosen else Color("adb5bd"), 1, 8))
		else:
			button.modulate = Color.WHITE if chosen else Color(1, 1, 1, 0.6)
	var chosen_id: StringName = GameSession.board_id()
	if _board_plate != null:
		_board_plate.text = str(BoardCatalog.def_of(chosen_id)["name"])  # 몇 번째인지는 아래 점이 보여 준다
		_board_plate.add_theme_color_override("font_color", theme_colors["ink"])
		_board_plate_box.add_theme_stylebox_override("panel", LobbyTheme.style(theme_colors["fill"], theme_colors["edge"], 3, 18))
	if _board_preview != null:
		var path: String = "%s%s.webp" % [BOARD_PREVIEW_DIR, chosen_id]
		_board_preview.texture = load(path) as Texture2D if ResourceLoader.exists(path) else null
	if _board_chips != null:
		for old: Node in _board_chips.get_children():
			_board_chips.remove_child(old)
			old.queue_free()
		var gimmicks: Array = BoardCatalog.def_of(chosen_id).get("gimmicks", [])
		for index: int in gimmicks.size():
			var tone: Array = GIMMICK_TONES[index % GIMMICK_TONES.size()]
			_board_chips.add_child(LobbyTheme.info_chip(str(gimmicks[index]), tone[0], tone[1], tone[2], Vector2(240, 36), "Gimmick%d" % index, 16))
		_board_law.text = str(BoardCatalog.def_of(chosen_id).get("law_line", ""))


func _show_step(value: int) -> void:
	step = value
	_name_page.visible = value == 1
	_mode_page.visible = value == 2
	# 허브(2단계)는 자기 화면에 규칙·설정 버튼이 있어 청록 띠를 숨긴다 (뒤로가기·규칙·설정 버튼 자체는 그대로 살아 있다).
	(_top["bar"] as Control).visible = value != 2
	(_bottom["bar"] as Control).visible = value != 2
	var bar_gap: float = 0.0 if value == 2 else LobbyTheme.bar_height()
	_fan_notice.offset_top = -bar_gap - 22.0
	_fan_notice.offset_bottom = -bar_gap - 4.0
	if value == 2:
		_refresh_hub()
	_train_page.visible = value == 3
	_avatar_page.visible = value == 4
	_back_button.visible = value > 1
	(_top["title"] as Label).text = {3: "놀이터", 4: "아바타"}.get(value, "")


func _on_back_pressed() -> void:
	_show_step(2 if step == 4 else maxi(step - 1, 1))
	if step == 1:
		_name_edit.text = GameSession.nickname if GameSession.nickname != "" else _name_edit.text


func _show_rules() -> void:
	_open_rulebook(0)


## 둥근 [업데이트 소식] 버튼: 아직 열어 보지 않은 새 소식이 있으면 모서리에 빨간 [N] 표시가 뜬다.
func _show_updates() -> void:
	UpdateNotes.open(self)  # 연 순간 본 것으로 저장된다
	_refresh_new_badge()


func _add_new_badge(button: Button) -> void:
	var badge := Label.new()
	badge.name = "NewBadge"
	badge.text = "N"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color.WHITE)
	badge.add_theme_color_override("font_outline_color", Color("7a0000"))
	badge.add_theme_constant_override("outline_size", 3)
	badge.add_theme_stylebox_override("normal", LobbyTheme.style(Color("e03131"), Color.WHITE, 2, 11, 0, 0))
	badge.size = Vector2(22, 22)
	badge.position = Vector2(34, -4)  # 버튼(56px) 오른쪽 위 모서리
	badge.visible = UpdateNotes.has_unseen()
	button.add_child(badge)


func _refresh_new_badge() -> void:
	var badge: Node = find_child("NewBadge", true, false)
	if badge != null:
		(badge as Control).visible = UpdateNotes.has_unseen()


## 규칙 도감을 연다: 기록 코드를 불러오면 허브의 #태그·닉네임을 다시 그린다.
## 도감은 게임 묶음(그림·보드·3D)을 쓴다: 웹에서 아직 받는 중이면 다 받을 때까지 기다렸다가 연다 (그때는 null을 돌려준다).
## Rulebook을 이름으로 직접 쓰지 않고 열 때 load한다: 이름으로 쓰면 메뉴를 여는 순간 도감 -> 게임 보드 스크립트가 컴파일되며
## 그 preload(3D 모델·연출 그림 수 MB)까지 본체에서 읽게 되어 첫 로딩이 무거워진다.
const RULEBOOK_SCRIPT: String = "res://scenes/rulebook.gd"
func _open_rulebook(spread: int) -> Control:
	if not GamePack.is_ready():
		GamePack.run_when_ready(self, func() -> void: _open_rulebook(spread))
		return null
	var book: Control = (load(RULEBOOK_SCRIPT) as GDScript).call("open", self, spread)
	book.records_imported.connect(_on_records_imported)
	return book


func _on_records_imported() -> void:
	if GameSession.nickname != "":
		_name_edit.text = GameSession.nickname
		_hello_label.text = "%s 교주님" % GameSession.nickname
	_refresh_hub()


func _show_settings() -> void:
	LobbyTheme.show_settings(self)


## 닉네임을 검사해 저장하고 모드 선택 화면으로 넘어간다. 통과했으면 true.
func confirm_nickname() -> bool:
	# 빈칸(또는 "null")으로 입장하면 랜덤 닉네임을 붙여 바로 들어간다 (키패드가 안 뜨는 기기에서도 막히지 않게)
	if GameSession.clean_nickname(_name_edit.text).is_empty():
		MobileSupport.apply_text(_name_edit, GameSession.random_nickname())
	var problem: String = GameSession.validate_nickname(_name_edit.text)
	if problem != "":
		_error_label.text = problem
		return false
	GameSession.set_nickname(_name_edit.text)
	_hello_label.text = "%s 교주님" % GameSession.nickname
	_show_step(2)
	MatchTelemetry.report_lobby_entry(self)  # 통계: 게임을 켜서 실제로 들어온 사람 (이번 접속에 한 번)
	_follow_invite()
	return true


## 초대 링크로 들어왔으면(닉네임을 정한 뒤) 친선 줘팸터로 가서 그 방에 바로 입장한다.
func _follow_invite() -> void:
	if RoomCode.pending_invite == "":
		return
	GameSession.mode = GameSession.MODE_MULTIPLAYER
	GameSession.lobby_intent = &"invite"
	if change_scene_enabled:
		get_tree().change_scene_to_file(LOBBY_SCENE)


## 아바타 설정 화면: 큰 미리보기 + 고를 수 있는 아바타 격자.
func _build_avatar_page(parent: VBoxContainer) -> void:
	_avatar_page = VBoxContainer.new()
	_avatar_page.custom_minimum_size = Vector2(900, 0)
	_avatar_page.add_theme_constant_override("separation", 20)
	parent.add_child(_avatar_page)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 32)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	_avatar_page.add_child(body)
	# 왼쪽: 미리보기 + 감정 시험 버튼
	# 배경 그림 위에서도 이름·안내 문구가 읽히도록 오른쪽 격자와 같은 민트 카드 위에 올린다
	var left_panel := PanelContainer.new()
	left_panel.name = "AvatarPreviewPanel"
	left_panel.add_theme_stylebox_override("panel", LobbyTheme.style(Color(LobbyTheme.MINT, 0.9), LobbyTheme.MINT_EDGE, 3, 26, 8, 16))
	left_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(left_panel)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.custom_minimum_size = Vector2(280, 0)
	left_panel.add_child(left)
	_avatar_preview = AvatarSlot.new()
	_avatar_preview.name = "AvatarPreview"
	_avatar_preview.catalog_tint = true
	_avatar_preview.hq_idle = true
	_avatar_preview.setup(1, Color("e8590c"), Vector2(240, 240))
	_avatar_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(_avatar_preview)
	_avatar_name = LobbyTheme.label("", 26, LobbyTheme.TEAL_DARK)
	_avatar_name.name = "AvatarName"
	_avatar_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_avatar_name)
	var emotions := HBoxContainer.new()
	emotions.add_theme_constant_override("separation", 6)
	emotions.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(emotions)
	for entry: Array in [["웃음", AvatarSlot.Emotion.HAPPY], ["분노", AvatarSlot.Emotion.ANGRY], ["놀람", AvatarSlot.Emotion.SURPRISED], ["환호", AvatarSlot.Emotion.CHEER]]:
		var emotion_button := LobbyTheme.small_button(entry[0], func() -> void: _avatar_preview.react(entry[1], 1.2), &"blue", 14)
		emotions.add_child(emotion_button)
	var hint := LobbyTheme.label("게임 중 말이 잡히거나 완주하면 이렇게 반응합니다.", 13, LobbyTheme.INK_SOFT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(hint)
	# 오른쪽: 고를 수 있는 아바타 격자
	var grid_panel := PanelContainer.new()
	grid_panel.add_theme_stylebox_override("panel", LobbyTheme.style(Color(LobbyTheme.MINT, 0.9), LobbyTheme.MINT_EDGE, 3, 26, 8, 16))
	body.add_child(grid_panel)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid_panel.add_child(grid)
	for id: StringName in AvatarCatalog.ids():
		var tile := Button.new()
		tile.name = "Tile_%s" % String(id)
		tile.custom_minimum_size = Vector2(104, 104)
		tile.focus_mode = Control.FOCUS_NONE
		tile.pressed.connect(select_avatar.bind(id))
		var thumb := AvatarSlot.new()
		thumb.catalog_tint = true
		thumb.prefer_icon = true
		thumb.icon_border = false
		thumb.outline = false  # 칸(버튼) 테두리 하나만: 그림에 테두리를 또 두르면 두 겹 틈처럼 보인다
		thumb.placeholder_text = AvatarCatalog.name_of(id).trim_prefix("아바타 ")
		thumb.setup(1, AvatarCatalog.color_of(id), Vector2(88, 88))
		thumb.set_character(id)
		thumb.position = Vector2(8, 8)
		tile.add_child(thumb)
		grid.add_child(tile)
		_avatar_tiles[id] = tile
	var done := LobbyTheme.cream_button("선택 완료", func() -> void: _show_step(2), 34)
	done.name = "AvatarDone"
	done.custom_minimum_size = Vector2(0, 66)
	_avatar_page.add_child(done)
	_refresh_avatar_page()


func _refresh_avatar_page() -> void:
	var current: StringName = AvatarCatalog.sanitize(GameSession.avatar_id)
	_avatar_preview.placeholder_text = AvatarCatalog.name_of(current).trim_prefix("아바타 ")
	_avatar_preview.set_character(current)
	_avatar_name.text = AvatarCatalog.name_of(current)
	for id: StringName in _avatar_tiles.keys():
		var tile: Button = _avatar_tiles[id]
		var selected: bool = id == current
		# 고른 칸은 금빛 테두리와 은은한 빛, 나머지는 흰 바탕에 옅은 테두리 (아이콘 자체에는 테두리가 없다).
		var gold: Color = Color("f2b01e")
		tile.add_theme_stylebox_override("normal", LobbyTheme.style(Color("fff6d6") if selected else Color.WHITE, gold if selected else LobbyTheme.MINT_EDGE, 5 if selected else 2, 22, 12 if selected else 0, 0, Color(gold, 0.55)))
		tile.add_theme_stylebox_override("hover", LobbyTheme.style(Color("fff6d6") if selected else Color("f4fffa"), gold if selected else LobbyTheme.TEAL, 5 if selected else 3, 22, 12 if selected else 4, 0, Color(gold, 0.55) if selected else Color(0, 0, 0, 0.15)))
		tile.add_theme_stylebox_override("pressed", LobbyTheme.style(Color("fff6d6"), gold, 5, 22, 6, 0, Color(gold, 0.55)))
		tile.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## 아바타를 고른다 (저장되어 훈련·방·게임에서 내 아바타로 쓰인다).
func select_avatar(id: StringName) -> void:
	GameSession.avatar_id = AvatarCatalog.sanitize(id)
	AvatarPacks.request(GameSession.avatar_id, true)
	GameSession.save_settings()
	_refresh_avatar_page()
	_avatar_preview.react(AvatarSlot.Emotion.HAPPY, 1.0)
	Sfx.play_voice(AvatarCatalog.select_voice_path(GameSession.avatar_id))  # 고른 캐릭터의 선택 대사


## [아바타 설정]: 아바타 선택 화면으로 간다.
func open_avatar() -> void:
	_refresh_avatar_page()
	_show_step(4)


## [놀이터]: AI 인원을 고르는 화면으로 간다.
func open_training() -> void:
	_show_step(3)


## 놀이터 난이도를 고른다 (Fire Level 1~5).
func set_difficulty(level: int) -> void:
	GameSession.set_bot_difficulty(level)
	_refresh_difficulty()


func _refresh_difficulty() -> void:
	if _fire_picker != null and _fire_picker.level != GameSession.bot_difficulty():
		_fire_picker.set_level(GameSession.bot_difficulty())
	if _train_start != null and _fire_picker != null:
		_train_start.disabled = not _fire_picker.can_start()  # Lv.6 용암: Lv.5 정복 전에는 열람만 (O1)


func _refresh_train_label() -> void:
	_refresh_hub()


## [게임 시작](훈련): 나(P1) vs 컴퓨터 3명으로 메인 보드를 연다.
func start_ai_game() -> void:
	if _fire_picker != null and not _fire_picker.can_start():
		return  # Lv.6 용암은 Lv.5 핵불닭을 정복해야 열린다
	GameSession.clear_net()
	GameSession.mode = GameSession.MODE_AI
	GameSession.ai_opponents = ai_count
	PlayerSave.set_value("last_mode", "train")
	if change_scene_enabled:
		GamePack.run_when_ready(self, func() -> void: get_tree().change_scene_to_file(BOARD_SCENE))  # 웹: 게임 묶음을 다 받은 뒤에 보드를 연다


## [친선 줘팸터]: 로비 씬에서 방 코드 입력 / 방 만들기.
func open_lobby() -> void:
	GameSession.mode = GameSession.MODE_MULTIPLAYER
	GameSession.lobby_intent = &"secret"
	if change_scene_enabled:
		get_tree().change_scene_to_file(LOBBY_SCENE)


## [익명 줘팸터]: 로비 씬에서 곧바로 빠른 랜덤 매칭을 시작한다.
func open_quick_match() -> void:
	GameSession.mode = GameSession.MODE_MULTIPLAYER
	GameSession.lobby_intent = &"quick"
	if change_scene_enabled:
		get_tree().change_scene_to_file(LOBBY_SCENE)
