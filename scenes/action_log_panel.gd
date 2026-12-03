# File: res://scenes/action_log_panel.gd
# Class: class_name ActionLogPanel
# Role: 인게임 액션 히스토리 로그. 누가 무엇을 했는지(굴림·카드·방어·함정·처치·필살기·증강·법전) 한 줄씩 쌓는다.
#       평소(미니)에는 최근 MINI_LINES줄만 작게, 펼치면([로그] 버튼·L 키) 전체 내역을 스크롤로 본다.
#       메모리 보호: 최대 MAX_LOG_LINES줄만 보관하고 넘치면 가장 오래된 줄부터 버린다 (링 버퍼)
class_name ActionLogPanel
extends PanelContainer

## 기록 속 링크를 눌렀다 (예: "card:ACT_02" → 그 카드의 효과를 크게 본다, 1.3.1).
signal link_clicked(meta: String)

signal expanded_changed(expanded: bool)

const MAX_LOG_LINES: int = 100
const MINI_LINES: int = 4
const MINI_SIZE: Vector2 = Vector2(300.0, 150.0)
const EXPANDED_SIZE: Vector2 = Vector2(460.0, 470.0)

const SMALL_FONT: Font = preload("res://assets/fonts/game_small_font.tres")
var expanded: bool = false
## 미니 모드에서 패널이 놓일 왼쪽 위 (확장하면 위로 커져 보드 쪽을 가리지 않는다).
var mini_position: Vector2 = Vector2.ZERO

var _lines: Array[String] = []
## 화면 글자에 들어 있는 줄 수와 줄마다의 문단 수 (새 줄은 덧붙이고 넘친 줄은 문단째 지운다: 줄마다 전체를 다시 파싱하지 않는다).
var _shown: Array[int] = []
var _scroll_pending: bool = false
var _title: Label = null
var _toggle: Button = null
var _header: HBoxContainer = null
var _text: RichTextLabel = null
var _scroll: ScrollContainer = null
var _mini_style: StyleBoxFlat = null
var _expanded_style: StyleBoxFlat = null

## HUD-01 (2026-12 크림 톤): 메모지 같은 크림 카드 + 베이지 머리띠. 기록 줄의 밝은 글자색(어두운 패널용)은 화면에 그릴 때만 진하게 바꾼다.
const CARD_BG: Color = Color("f8f0da")
const CARD_EDGE: Color = Color("c9a56b")
const HEADER_BG: Color = Color("ead9b0")
const INK_TEXT: Color = Color("3b2f1e")
const INK_TITLE: Color = Color("6b4210")
## 이보다 밝은 [color] 글자는 크림 바탕에서 안 읽히므로 진하게 그린다.
const INK_MAX_LUMINANCE: float = 0.42
static var _color_tag: RegEx = null


func _init() -> void:
	name = "ActionLogPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_mini_style = _panel_style(0.94)
	_expanded_style = _panel_style(1.0)
	add_theme_stylebox_override("panel", _mini_style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	add_child(column)
	var header := HBoxContainer.new()
	_header = header
	column.add_child(header)
	_title = Label.new()
	_title.text = L10n.tr_ui("log.title")
	_title.add_theme_font_size_override("font_size", MobileSupport.text_px(13))
	_title.add_theme_color_override("font_color", INK_TITLE)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	header.resized.connect(queue_redraw)  # HUD-01 (2026-12): 베이지 머리띠는 _draw로 패널 맨 위에 그린다
	_toggle = Button.new()
	_toggle.text = L10n.tr_ui("log.expand")
	_toggle.tooltip_text = L10n.tr_ui("log.expand_tip")
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.add_theme_font_size_override("font_size", MobileSupport.text_px(12))
	_toggle.pressed.connect(toggle)
	header.add_child(_toggle)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.mouse_filter = Control.MOUSE_FILTER_PASS
	_text.add_theme_color_override("default_color", INK_TEXT)
	_text.add_theme_font_size_override("normal_font_size", 18 if MobileSupport.touch_mode() else 13)
	_text.add_theme_font_size_override("bold_font_size", 18 if MobileSupport.touch_mode() else 13)
	# 로그처럼 작은 글자가 빽빽한 곳은 또렷한 고딕으로 쓴다 (ONE Mobile POP은 작으면 뭉개진다)
	_text.meta_underlined = true
	_text.meta_clicked.connect(func(meta: Variant) -> void: link_clicked.emit(str(meta)))  # [url=card:ACT_02] 같은 링크 (1.3.1)
	_text.add_theme_font_override("normal_font", SMALL_FONT)
	_text.add_theme_font_override("bold_font", SMALL_FONT)
	_scroll.add_child(_text)
	_apply_mode()


## 머리줄([로그 펼치기] 왼쪽)에 버튼을 하나 더 붙인다 (예: 내 증강 보기).
func add_header_button(button: Button) -> void:
	button.add_theme_font_size_override("font_size", MobileSupport.text_px(12))
	_header.add_child(button)
	_header.move_child(button, _toggle.get_index())


func _panel_style(alpha: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(CARD_BG, alpha)
	style.border_color = CARD_EDGE
	style.shadow_color = Color(0.25, 0.16, 0.05, 0.22)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	return style


## 한 줄을 기록한다 (BBCode 가능). 100줄을 넘으면 가장 오래된 줄을 버린다.
func add_entry(bbcode: String) -> void:
	if bbcode.strip_edges().is_empty():
		return
	_lines.append(bbcode)
	while _lines.size() > MAX_LOG_LINES:
		_lines.pop_front()
	_append_shown(bbcode)


## 새 줄만 덧붙인다 (append_text). 보이는 줄 수를 넘으면 가장 오래된 줄의 문단을 지운다.
func _append_shown(bbcode: String) -> void:
	if _text == null:
		return
	if _shown.is_empty():
		_render()  # [기록 없음] 안내를 지우고 처음부터 그린다
		return
	_text.append_text("\n" + ink(bbcode))
	_shown.append(bbcode.count("\n") + 1)
	while _shown.size() > visible_line_count():
		var paragraphs: int = int(_shown.pop_front())
		for i: int in paragraphs:
			_text.remove_paragraph(0)
	_queue_scroll()


func clear_entries() -> void:
	_lines.clear()
	_render()


func line_count() -> int:
	return _lines.size()


func lines() -> Array[String]:
	return _lines.duplicate()


## 미니 화면에 보이는 줄 수 (펼치면 전부).
func visible_line_count() -> int:
	return _lines.size() if expanded else mini(_lines.size(), MINI_LINES)


func toggle() -> void:
	set_expanded(not expanded)


func set_expanded(value: bool) -> void:
	if expanded == value:
		return
	expanded = value
	_apply_mode()
	expanded_changed.emit(expanded)


func place(at: Vector2) -> void:
	mini_position = at
	_apply_mode()


func _apply_mode() -> void:
	add_theme_stylebox_override("panel", _expanded_style if expanded else _mini_style)
	_toggle.text = L10n.tr_ui("log.collapse") if expanded else L10n.tr_ui("log.expand")
	_title.text = L10n.tr_ui("log.title_full", [MAX_LOG_LINES]) if expanded else L10n.tr_ui("log.title")
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if expanded else ScrollContainer.SCROLL_MODE_SHOW_NEVER
	z_index = 70 if expanded else 0
	queue_redraw()
	var panel_size: Vector2 = EXPANDED_SIZE if expanded else MINI_SIZE
	custom_minimum_size = panel_size
	size = panel_size
	# 펼치면 아래쪽 끝은 그대로 두고 위로 커진다 (아래쪽 프로필 카드를 가리지 않게)
	position = Vector2(mini_position.x, maxf(mini_position.y + MINI_SIZE.y - panel_size.y, 8.0)) if expanded else mini_position
	_render()


## 줄 배열에서 화면 글자를 다시 만든다: 미니는 최근 몇 줄만, 펼치면 전부 (줄 수가 100줄로 묶여 있어 다시 그려도 가볍다).
func _render() -> void:
	if _text == null:
		return
	_shown.clear()
	if _lines.is_empty():
		_text.text = "[color=#8a7550]%s[/color]" % L10n.tr_ui("log.empty")
	else:
		var shown: Array[String] = _lines.slice(_lines.size() - visible_line_count())
		_text.text = ink("\n".join(PackedStringArray(shown)))
		for line: String in shown:
			_shown.append(line.count("\n") + 1)
	_queue_scroll()


## 미니든 펼침이든 가장 최근 줄이 보이게 (한 프레임에 줄이 여러 개 들어와도 한 번만).
func _queue_scroll() -> void:
	if _scroll_pending or not is_inside_tree():
		return
	_scroll_pending = true
	_scroll_to_bottom.call_deferred()


func _scroll_to_bottom() -> void:
	if _scroll == null or not is_inside_tree():
		_scroll_pending = false
		return
	await get_tree().process_frame  # 글자 높이가 정해진 다음 프레임에 맨 아래로
	_scroll_pending = false
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _draw() -> void:
	if _header == null:
		return
	var style: StyleBoxFlat = get_theme_stylebox("panel") as StyleBoxFlat
	var border: float = float(style.border_width_top) if style != null else 0.0
	var band := StyleBoxFlat.new()
	band.bg_color = HEADER_BG
	band.corner_radius_top_left = 10
	band.corner_radius_top_right = 10
	band.draw(get_canvas_item(), Rect2(border, border, size.x - border * 2.0, _header.position.y + _header.size.y + 3.0 - border))


## 어두운 패널을 기준으로 고른 밝은 [color=#rrggbb] 글자를 크림 바탕에서 읽히게 진하게 바꾼다 (보관하는 줄은 그대로).
static func ink(bbcode: String) -> String:
	if _color_tag == null:
		_color_tag = RegEx.create_from_string("\\[color=#([0-9a-fA-F]{6})\\]")
	var out: String = ""
	var last: int = 0
	for match: RegExMatch in _color_tag.search_all(bbcode):
		out += bbcode.substr(last, match.get_start() - last)
		var color := Color(match.get_string(1))
		var guard: int = 0
		while color.get_luminance() > INK_MAX_LUMINANCE and guard < 12:
			color = color.darkened(0.15)
			guard += 1
		out += "[color=#%s]" % color.to_html(false)
		last = match.get_end()
	return out + bbcode.substr(last)
