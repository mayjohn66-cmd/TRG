class_name ToolStatusPill
extends Label
# HANDOFF-091 ToolStatusPill: 판정 도구 3D 소품 아래 반투명 캡션 알약 (H 30~34px).
#   평소 #2C221A α0.82 + 크림 테두리 · 실패 #8E1A2C α0.90 · 대박 #3A2A10 α0.88.
#   숫자(누적 N칸)는 HeroStepCounter가 맡으므로 알약에는 2~4어절 상태만 적는다.

enum Kind {NORMAL, FAIL, JACKPOT}

const HEIGHT: float = 32.0
const FONT_SIZE: int = 17
const BG: Array[Color] = [Color("2c221a", 0.82), Color("8e1a2c", 0.90), Color("3a2a10", 0.88)]
const BORDER: Array[Color] = [Color("f4e4bc"), Color("ffb3c0"), Color("f2b632")]
const TEXT: Color = Color("fff6d4")

var kind: int = Kind.NORMAL


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", TEXT)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	add_theme_constant_override("outline_size", 3)
	set_kind(Kind.NORMAL)


## 결과 사전으로 알약 색을 고른다 (실패·대박·평소).
static func kind_for(result: Dictionary) -> int:
	var details: Dictionary = result.get("details", {})
	for key: String in ["bitten", "burst", "popped", "fired", "bust", "nak", "busted"]:
		if bool(details.get(key, false)):
			return Kind.FAIL
	if bool(result.get("ends_turn", false)) and int(result.get("steps", 0)) <= 0 and not bool(result.get("reroll", false)):
		return Kind.FAIL
	for key: String in ["full", "jackpot", "perfect", "overload", "blackjack", "again", "gold_doll"]:
		if bool(details.get(key, false)):
			return Kind.JACKPOT
	if bool(result.get("reroll", false)):
		return Kind.JACKPOT
	return Kind.NORMAL


static func style_for(pill_kind: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = BG[pill_kind]
	box.border_color = BORDER[pill_kind]
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(HEIGHT / 2.0))
	box.content_margin_left = 16.0
	box.content_margin_right = 16.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 4.0
	return box


func set_kind(pill_kind: int) -> void:
	kind = pill_kind
	add_theme_stylebox_override("normal", style_for(pill_kind))


## 문구와 색을 바꾸고 글자 폭에 맞춰 알약 크기를 다시 잡는다 (가운데 기준 유지).
func show_status(status: String, pill_kind: int, max_width: float = 0.0) -> void:
	set_kind(pill_kind)
	text = status
	var center_x: float = position.x + size.x * 0.5
	var width: float = pill_width(max_width)
	custom_minimum_size = Vector2(width, HEIGHT)
	size = Vector2(width, HEIGHT)
	position.x = center_x - width * 0.5
	visible = status != ""


func pill_width(max_width: float = 0.0) -> float:
	var font: Font = get_theme_font("font")
	var width: float = font.get_string_size(L10n.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x + 36.0
	var size_px: int = FONT_SIZE
	while max_width > 0.0 and width > max_width and size_px > 12:
		size_px -= 1
		add_theme_font_size_override("font_size", size_px)
		width = font.get_string_size(L10n.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 36.0
	return minf(width, max_width) if max_width > 0.0 else width
