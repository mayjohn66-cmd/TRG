# File: res://scenes/achievement_overlay.gd
# Class: class_name AchievementOverlay
# Role: 도전과제 오버레이 (HANDOFF-073, V1_4 11.1 · UI_INTERACTION_SPEC 8.1 · achievements_v140_layout.png).
#       1366×768 크림·민트: 위 헤더([←] · 도전과제 · 달성률 바 N/30 (P%) · [기록 백업/복구]) + 카테고리 필터 6종 + 2열 업적 카드 + 아래 인정 범위·자동 저장 안내 한 줄. [←]·Esc·바깥 누르기로 닫는다.
#       카드: 달성 완료(금테 · "달성 완료") / 누적 진행 바 / 미달성 / 히든(???). 진입은 허브 [도전과제 N/30]과 도감 [기록 백업/복구] 팝업.
class_name AchievementOverlay
extends Control

const PANEL_SIZE: Vector2 = Vector2(1300, 720)
const CARD_SIZE: Vector2 = Vector2(600, 112)
const TEAL_DEEP: Color = Color("1d7d7a")
const GOLD: Color = Color("f4b81c")
const GOLD_EDGE: Color = Color("e9a90f")
const PAPER: Color = Color("fff8e6")
const SKIN = preload("res://scenes/achievement_skin.gd")
const NAV = preload("res://scenes/rulebook_navigation_art.gd")
const SETTINGS_ART = preload("res://scenes/settings_control_art.gd")
const SCOPE_NOTE: String = "인정 범위: 놀이터 · 온라인(친선/익명) (핫시트 제외)  |  달성 기록은 백업 코드에 자동 저장"

## [기록 백업/복구]를 누르면 부른다 (오버레이는 닫힌다). 비어 있으면 버튼을 숨긴다.
var on_backup: Callable = Callable()
var filter: StringName = &"all"
var _grid: GridContainer = null
var _filter_buttons: Dictionary = {}
var _rate_label: Label = null
var _rate_bar: ProgressBar = null


static func open(parent: Node, backup: Callable = Callable()) -> AchievementOverlay:
	var overlay := AchievementOverlay.new()
	overlay.on_backup = backup
	parent.add_child(overlay)
	return overlay


## "N/30 (P%)"
static func rate_text() -> String:
	var got: int = PlayerSave.achievement_count()
	var total: int = AchievementCatalog.count()
	return "%d / %d (%d%%)" % [got, total, roundi(100.0 * float(got) / float(total))]


func _init() -> void:
	name = "AchievementOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 60
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Board"
	panel.custom_minimum_size = PANEL_SIZE
	SKIN.panel(panel,TEAL_DEEP,16)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	column.add_child(_build_header())
	column.add_child(_build_filters())
	var scroll := ScrollContainer.new()
	scroll.name = "CardScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	SETTINGS_ART.scrollbar(scroll)
	column.add_child(scroll)
	_grid = GridContainer.new()
	_grid.name = "Cards"
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 20)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid)
	var note := Label.new()
	note.name = "ScopeNote"
	note.text = SCOPE_NOTE
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.clip_text = true
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	note.add_theme_font_size_override("font_size", 15)
	note.add_theme_color_override("font_color", Color("6b5a3a"))
	var note_box := PanelContainer.new()
	note_box.add_theme_stylebox_override("panel",UiSkin.surface(Color("edf0e1"),Color("a8b39c"),1,8,0,6))
	note_box.add_child(note)
	column.add_child(note_box)
	refresh()


func _build_header() -> Control:
	var bar := PanelContainer.new()
	bar.name = "Header"
	SKIN.panel(bar,Color("7da48c"),10)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	bar.add_child(row)
	var back := Button.new()
	back.name = "Back"
	NAV.button(back,&"back")
	back.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	back.custom_minimum_size = Vector2(56, 56)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 28)
	back.add_theme_color_override("font_color", Color("1f2a3a"))
	back.add_theme_color_override("font_hover_color", Color("1f2a3a"))
	back.pressed.connect(close)
	row.add_child(back)
	var title := Label.new()
	title.name = "Title"
	title.text = "도전과제"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", LobbyTheme.INK)
	title.custom_minimum_size = Vector2(170, 0)  # 더 긴 번역(Achievements)은 오른쪽 여백을 쓴다
	row.add_child(title)
	var meter := Control.new()
	meter.name = "Rate"
	meter.custom_minimum_size = Vector2(380, 40)
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(meter)
	_rate_bar = ProgressBar.new()
	_rate_bar.name = "RateBar"
	_rate_bar.show_percentage = false
	_rate_bar.max_value = AchievementCatalog.count()
	_rate_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rate_bar.anchor_top=1.0
	_rate_bar.offset_top=-12
	SKIN.progress(_rate_bar)
	meter.add_child(_rate_bar)
	_rate_label = Label.new()
	_rate_label.name = "RateText"
	_rate_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_rate_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rate_label.offset_bottom=-14
	_rate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rate_label.add_theme_font_size_override("font_size", 18)
	_rate_label.add_theme_color_override("font_color", LobbyTheme.INK)
	_rate_label.add_theme_color_override("font_outline_color", PAPER)
	_rate_label.add_theme_constant_override("outline_size", 2)
	meter.add_child(_rate_label)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	var backup: Button = LobbyTheme.cream_button("기록 백업/복구", _on_backup, 20)
	backup.name = "Backup"
	UiSkin.button(backup,false,12,8)
	backup.custom_minimum_size = Vector2(280, 56)
	backup.clip_text = true
	backup.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	backup.visible = on_backup.is_valid()
	row.add_child(backup)
	return bar


func _build_filters() -> Control:
	var row := HBoxContainer.new()
	row.name = "Filters"
	row.add_theme_constant_override("separation", 10)
	for key: StringName in AchievementCatalog.FILTERS:
		var button := Button.new()
		button.name = "Filter_%s" % key
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode=true
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(150, 44)
		button.clip_text = true
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(set_filter.bind(key))
		row.add_child(button)
		_filter_buttons[key] = button
	return row


func set_filter(key: StringName) -> void:
	filter = key
	refresh()


## 달성률·필터·카드를 지금 기록으로 다시 그린다.
func refresh() -> void:
	if _grid == null:
		return
	_rate_bar.value = PlayerSave.achievement_count()
	_rate_label.text = rate_text()
	for key: StringName in _filter_buttons:
		var button: Button = _filter_buttons[key]
		var on: bool = key == filter
		button.text = L10n.tf("%s (%d/%d)", [L10n.t(str(AchievementCatalog.FILTER_NAMES[key])), AchievementCatalog.filter_unlocked(key), AchievementCatalog.filter_count(key)])
		SETTINGS_ART.selection_button(button,6)
		button.button_pressed=on
	for child: Node in _grid.get_children():
		child.queue_free()
		_grid.remove_child(child)
	for def: Dictionary in AchievementCatalog.open_defs():
		if AchievementCatalog.in_filter(def["id"], filter):
			_grid.add_child(build_card(def["id"]))


## 업적 카드 한 장.
static func build_card(id: StringName) -> Control:
	var unlocked: bool = PlayerSave.has_achievement(id)
	var hidden: bool = AchievementCatalog.is_hidden(id) and not unlocked
	var progress: Dictionary = AchievementCatalog.progress_of(id)
	var card := PanelContainer.new()
	card.name = "Card_%s" % id
	card.custom_minimum_size = CARD_SIZE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SKIN.panel(card,Color("c8a451") if unlocked else (Color("789e89") if not progress.is_empty() else Color("aeb5a1")),12)
	card.set_meta("state", &"unlocked" if unlocked else (&"hidden" if hidden else (&"progress" if not progress.is_empty() else &"locked")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	row.add_child(AchievementToast.icon(id, unlocked, 72))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	column.add_child(head)
	var name_label := Label.new()
	name_label.name = "Name"
	name_label.text = AchievementCatalog.display_name(id, unlocked)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", 21)
	name_label.add_theme_color_override("font_color", Color("2b2b2b"))
	head.add_child(name_label)
	var badge_text: String = "달성 완료" if unlocked else ("히든" if hidden else "미달성")
	var badge := Label.new()
	badge.name = "Badge"
	badge.text = badge_text
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color("5a4a30"))
	var badge_box := PanelContainer.new()
	badge_box.add_theme_stylebox_override("panel", LobbyTheme.style(Color("ffd65c") if unlocked else Color("e9eddf"), Color("b98512") if unlocked else Color("aeb5a1"), 2 if unlocked else 1, 7, 0, 4))
	badge_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	badge_box.add_child(badge)
	if progress.is_empty() or unlocked:
		head.add_child(badge_box)
	var desc := Label.new()
	desc.name = "Desc"
	desc.text = AchievementCatalog.display_desc(id, unlocked)
	desc.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	desc.clip_text = true
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.add_theme_font_size_override("font_size", 14)
	desc.add_theme_color_override("font_color", Color("5f5a4f"))
	column.add_child(desc)
	if not progress.is_empty() and not unlocked:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		column.add_child(line)
		var bar := ProgressBar.new()
		bar.name = "Progress"
		bar.show_percentage = false
		bar.max_value = maxi(int(progress["goal"]), 1)
		bar.value = int(progress["value"])
		bar.custom_minimum_size = Vector2(0, 16)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		SKIN.progress(bar)
		line.add_child(bar)
		var count := Label.new()
		count.name = "ProgressText"
		count.text = "%d / %d" % [int(progress["value"]), int(progress["goal"])]
		count.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		count.add_theme_font_size_override("font_size", 15)
		count.add_theme_color_override("font_color", TEAL_DEEP)
		line.add_child(count)
	return card


func _on_backup() -> void:
	var callback: Callable = on_backup
	close()
	if callback.is_valid():
		callback.call()


func close() -> void:
	if is_queued_for_deletion():
		return
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
