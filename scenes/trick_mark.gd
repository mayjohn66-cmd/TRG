# File: res://scenes/trick_mark.gd
# Class: class_name TrickMark
# Role: 트릭 (ACT_30, 1.5.0 M4) 표시 - 걸린 사람의 프로필에 붙는 보라 동전. 바뀔 판정 도구 그림을 담고, 처음 걸릴 때는 원래 도구 그림에서 뒤집혀 바뀐다.
class_name TrickMark
extends Control

const EDGE := 44.0
const FLIP_SECONDS := 0.9
const VIOLET := Color("7b3fc9")
const GOLD := Color("ffd76a")

var tool_id: StringName = &""
var _from: Texture2D = null
var _to: Texture2D = null
## 0 = 원래 도구 … 1 = 바뀐 도구
var flip := 1.0:
	set(value):
		flip = value
		queue_redraw()


func _init() -> void:
	name = "TrickMark"
	size = Vector2(EDGE, EDGE)
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_PASS
	z_index = 4


func configure(swapped: StringName, original: StringName = &"") -> void:
	if tool_id == swapped:
		return
	tool_id = swapped
	_to = AugmentArt.load_first(AugmentArt.tool_candidates(swapped))
	_from = AugmentArt.load_first(AugmentArt.tool_candidates(original)) if original != &"" else null
	tooltip_text = L10n.tf("트릭! 다음 차례의 판정 도구가 [%s](으)로 바뀝니다", [L10n.t(ToolRegistry.create(swapped).display_name)])
	flip = 1.0


func play_flip(pace: float) -> Tween:
	flip = 0.0
	var tween := create_tween()
	tween.tween_property(self, "flip", 1.0, FLIP_SECONDS * pace)
	return tween


func _draw() -> void:
	var turn := smoothstep(0.0, 1.0, flip)
	var squeeze := absf(cos(turn * PI * 3.0)) if flip < 1.0 else 1.0
	var pop := 1.0 + 0.35 * sin(clampf(flip, 0.0, 1.0) * PI)
	draw_set_transform(size * 0.5, 0.0, Vector2(maxf(squeeze, 0.06), 1.0) * pop)
	draw_circle(Vector2.ZERO, EDGE * 0.5, Color("1b1230"))
	draw_circle(Vector2.ZERO, EDGE * 0.5 - 2.0, VIOLET)
	draw_arc(Vector2.ZERO, EDGE * 0.5 - 3.0, 0.0, TAU, 36, GOLD, 2.5, true)
	var picture := _to if turn >= 0.5 or _from == null else _from
	if picture != null:
		var box := EDGE * 0.66
		var ratio := float(picture.get_width()) / float(picture.get_height())
		var drawn := Vector2(box, box / ratio) if ratio >= 1.0 else Vector2(box * ratio, box)
		draw_texture_rect(picture, Rect2(-drawn * 0.5, drawn), false)
	draw_set_transform(Vector2.ZERO)
