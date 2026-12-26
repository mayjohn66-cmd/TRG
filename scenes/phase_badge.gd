# File: res://scenes/phase_badge.gd
# Class: class_name PhaseBadge
# Role: HANDOFF-087 상단 매치 단계 배지 (준비·개전·과열·광기·대붕괴). 화면 위 (320, 12)에 176×40 알약으로 지금 단계와 핵심 효과를
#       단계 색(연한 바탕 + 3px 테두리)으로 상시 보여 주고, 마우스를 올리거나 탭하면 5단계 전체 일정을 툴팁으로 보인다.
class_name PhaseBadge
extends Control

const POSITION: Vector2 = Vector2(320, 12)
const SIZE: Vector2 = Vector2(176, 40)
const FONT_SIZE: int = 17
const MIN_FONT_SIZE: int = 11

var stage: int = -1
var _label: Label
var _style: StyleBoxFlat
var _key: String = ""


func _init() -> void:
	name = "PhaseBadge"
	position = POSITION
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP  # 툴팁 (모바일은 길게 눌러 본다)
	_style = StyleBoxFlat.new()
	_style.set_corner_radius_all(int(SIZE.y * 0.5))
	_style.set_border_width_all(3)
	_style.shadow_color = Color(0.2, 0.12, 0.04, 0.22)
	_style.shadow_size = 3
	_style.shadow_offset = Vector2(0, 2)
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size = SIZE
	panel.add_theme_stylebox_override("panel", _style)
	add_child(panel)
	_label = Label.new()
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.size = SIZE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.clip_text = true
	add_child(_label)


## 라운드에 맞춰 단계를 바꾼다 (바뀐 게 없으면 다시 그리지 않는다).
## reverse: 역주행 라운드(SUPER_22, 1.5.0) 동안에는 단계 대신 역주행을 알린다 (단계 일정은 그대로 툴팁에).
func refresh(round_number: int, reverse: bool = false) -> void:
	var now: int = MatchPhase.phase(round_number)
	var key: String = "%d:%s:%s:%s" % [now, L10n.current_lang, str(TempoUp.stage_rounds), reverse]
	if key == _key:
		return
	_key = key
	stage = now
	var color: Color = MatchPhase.COLORS[now]
	_style.bg_color = MatchPhase.TINTS[now]
	_style.border_color = color
	if reverse:
		color = Color("d6336c")
		_style.bg_color = Color("ffe3ec")
		_style.border_color = color
	_label.text = "◀◀ " + L10n.t("역주행 라운드") if reverse else L10n.t(label_for(round_number))
	_label.add_theme_color_override("font_color", color.darkened(0.25))
	var font: Font = _label.get_theme_font("font")
	var font_size: int = FONT_SIZE
	while font_size > MIN_FONT_SIZE and font.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > SIZE.x - 20.0:
		font_size -= 1
	_label.add_theme_font_size_override("font_size", font_size)
	var lines: Array[String] = []
	for row: Array in MatchPhase.schedule():
		lines.append("%s %s" % [row[0], L10n.t(str(row[1]))])
	tooltip_text = L10n.t("매치 단계") + "\n" + "\n".join(PackedStringArray(lines))


## 배지 글자 (스피드전 4~7R은 개전과 과열이 함께라 과열 효과를 적는다).
static func label_for(round_number: int) -> String:
	return MatchPhase.LABELS[MatchPhase.phase(round_number)]
