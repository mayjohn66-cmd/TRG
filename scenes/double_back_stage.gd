## 배로 갚아준다! (LAW_13, 1.5.0) 승리 무대: 붉은 불길 속에서 승자가 나타나 손가락을 내지르고, 대사가 도장처럼 쾅 찍힌다.
## 손과 불길은 그대로 승리 화면까지 이어진다. seek만으로 그리는 순수 재생이라 타이머·RNG·판 상태를 쓰지 않는다.
extends Control

const HAND := "res://assets/fx/double_back_v150/hand.webp"
const FONT: Font = preload("res://assets/fonts/game_ui_font.tres")
const LINE := "배로 갚아준다!"
const ACTOR_AT := 0.46
const POINT_AT := 1.18
const IMPACT_AT := 1.72
const INTRO_SECONDS := 2.90
const DIM_TARGET := 0.84
const DIM_RAMP_END := 0.8
const FADE_SECONDS := 0.42
const HANDOFF_SECONDS := 0.70
const RED := Color("ff4326")
const EMBER := Color("ffb23a")

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0
var _hand: Texture2D
var _actor: Texture2D


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "DoubleBackStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view
	_hand = TextureCache.fetch(HAND)


## 이긴 사도의 그림 (VictoryCutscene이 넘긴다). 없으면 손과 불길만 나온다.
func set_actor(texture: Texture2D) -> void:
	_actor = texture
	queue_redraw()


func seek(time: float, view: Vector2) -> void:
	if time == _time and view == size:
		return
	_time = time
	size = view
	queue_redraw()


func _draw() -> void:
	if _hand == null:
		return
	var ratio := minf(size.x / 1366.0, size.y / 768.0)
	var handoff := smoothstep(INTRO_SECONDS, INTRO_SECONDS + HANDOFF_SECONDS, _time)
	var center := size * Vector2(0.5, 0.56)
	var shake := Vector2.ZERO
	var after := maxf(_time - IMPACT_AT, 0.0)
	if after > 0.0 and after < 0.34:
		shake = Vector2(sin(after * 90.0), cos(after * 76.0)) * 9.0 * (1.0 - after / 0.34) * ratio
	_draw_fire(ratio, handoff, shake)
	_draw_actor(center + shake, ratio, handoff)
	_draw_hand(center + shake, ratio, handoff)
	_draw_line(center + shake, ratio, handoff, after)


## 화면 아래에서 치솟는 불길: 시작 자리(판 가운데)에서 양옆으로 번진다.
func _draw_fire(ratio: float, handoff: float, shake: Vector2) -> void:
	var origin := (_focus * size / _source_view).x
	var wide := smoothstep(0.08, 0.85, _time)
	var fade := lerpf(1.0, 0.0, handoff)
	if wide <= 0.0 or fade <= 0.0:
		return
	var power := 1.0 + 0.45 * sin(smoothstep(POINT_AT - 0.05, POINT_AT + 0.5, _time) * PI)
	PaintedFx.stamp(self, PaintedFx.SMOKE, Vector2(size.x * 0.5, size.y * 1.02), Vector2(size.x * 1.3, size.y * 0.9), Color(1.0, 0.22, 0.08, 0.42 * wide * fade))
	for layer: int in 2:
		for index: int in 13:
			var x := size.x * (float(index) + 0.5 * layer) / 12.0
			var reach := absf(x - origin) / size.x
			var born := smoothstep(reach * 0.8, reach * 0.8 + 0.28, wide * 1.2)
			if born <= 0.0:
				continue
			var flicker := 0.82 + 0.18 * sin(_time * 9.0 + index * 1.7 + layer * 2.1)
			var tall := (250.0 if layer == 0 else 165.0) * ratio * born * flicker * power
			PaintedFx.flame(self, Vector2(x, size.y + 14.0 * ratio) + shake, Vector2(0.06 * sin(_time * 5.0 + index), -1).normalized(), tall, 62.0 * ratio, Color(RED if layer == 0 else EMBER, fade * (0.80 if layer == 0 else 0.92)), _time * 3.0 + index)


func _draw_actor(center: Vector2, ratio: float, handoff: float) -> void:
	if _actor == null:
		return
	var enter := 1.0 - pow(1.0 - clampf((_time - ACTOR_AT) / 0.36, 0.0, 1.0), 3.0)
	var alpha := enter * (1.0 - smoothstep(0.0, 0.45, handoff))
	if alpha <= 0.0:
		return
	var tall := size.y * 0.74
	var extent := Vector2(tall * _actor.get_width() / _actor.get_height(), tall)
	var lunge := smoothstep(POINT_AT - 0.10, POINT_AT + 0.08, _time) * 26.0 * ratio
	var at := Vector2(center.x - 268.0 * ratio - (1.0 - enter) * 420.0 * ratio + lunge, size.y * 0.52 + (center.y - size.y * 0.56))
	PaintedFx.stamp(self, PaintedFx.SMOKE, at, extent * Vector2(1.25, 1.1), Color(1.0, 0.30, 0.10, 0.50 * alpha))
	draw_texture_rect(_actor, Rect2(at - extent * 0.5, extent), false, Color(1, 1, 1, alpha))


func _draw_hand(center: Vector2, ratio: float, handoff: float) -> void:
	var thrust := clampf((_time - POINT_AT + 0.14) / 0.20, 0.0, 1.0)
	if thrust <= 0.0:
		return
	var punch := 1.0 - pow(1.0 - thrust, 3.0)
	var recoil := sin(smoothstep(POINT_AT + 0.06, POINT_AT + 0.30, _time) * PI) * 16.0
	var k := ratio * lerpf(1.0, 1.02, handoff)
	var home := center + Vector2(120.0 - 340.0 * (1.0 - punch) - recoil, 34.0) * ratio
	var at := home.lerp(size * Vector2(0.29, 0.60), handoff)
	var extent := Vector2(430, 430.0 * _hand.get_height() / _hand.get_width()) * k * lerpf(0.6, 1.0, punch)
	# 손을 휘감은 불길
	for index: int in 7:
		var spot := at + Vector2(-0.42 + 0.115 * index, 0.24 - 0.05 * (index % 3)) * extent
		var tall := (218.0 + 34.0 * sin(_time * 8.0 + index * 1.9)) * k * punch
		PaintedFx.flame(self, spot, Vector2(-0.45, -1).normalized(), tall, 58.0 * k, Color(RED if index % 2 == 0 else EMBER, 0.85 * punch), _time * 3.4 + index)
	PaintedFx.stamp(self, _hand, at, extent, Color(1, 1, 1, smoothstep(0.0, 0.35, thrust)), -0.06)
	for index: int in 3:  # 소매를 타고 오르는 앞쪽 불길
		PaintedFx.flame(self, at + Vector2(-0.44 + 0.10 * index, 0.42) * extent, Vector2(-0.3, -1).normalized(), (120.0 + 20.0 * sin(_time * 9.0 + index * 2.3)) * k * punch, 32.0 * k, Color(EMBER if index == 1 else RED, 0.9 * punch), _time * 4.0 + index * 1.3)
	var burst := _time - POINT_AT
	if burst > 0.0 and burst < 0.42:
		var tip := at + Vector2(0.44, -0.12) * extent
		PaintedFx.stamp(self, PaintedFx.IMPACT, tip, Vector2.ONE * (90.0 + 260.0 * burst / 0.42) * k, Color(Color("fff0b8"), 1.0 - burst / 0.42))
		for index: int in 6:
			var ray := Vector2.from_angle(-0.62 + 0.25 * index)
			PaintedFx.streak(self, tip + ray * 40.0 * k, tip + ray * (120.0 + 420.0 * burst) * k, 9.0 * k, Color(EMBER, 1.0 - burst / 0.42))


## 대사 도장: 크게 떨어져 쾅 찍힌다. 승리 화면으로 넘어가면 제목이 그 자리를 맡으므로 사라진다.
func _draw_line(center: Vector2, ratio: float, handoff: float, after: float) -> void:
	var drop := clampf((_time - IMPACT_AT + 0.16) / 0.16, 0.0, 1.0)
	var alpha := smoothstep(0.0, 0.5, drop) * (1.0 - smoothstep(0.0, 0.35, handoff))
	if alpha <= 0.0:
		return
	var text := L10n.t(LINE)
	var px := 84
	while px > 30 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 700.0:
		px -= 2
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var box := Vector2(wide.x + 72.0, px * 1.62)
	var at := center + Vector2(150.0, 196.0) * ratio
	if after > 0.0 and after < 0.5:
		PaintedFx.stamp(self, PaintedFx.RIPPLE, at, Vector2(900, 420) * ratio * (0.5 + after), Color(EMBER, 1.0 - after / 0.5))
	draw_set_transform(at, -0.075, Vector2.ONE * ratio * lerpf(2.5, 1.0, drop * drop))
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(Color("b5121b"), alpha)
	plate.border_color = Color(Color("fff3d6"), alpha)
	plate.set_border_width_all(7)
	plate.set_corner_radius_all(14)
	plate.shadow_color = Color(0.08, 0.0, 0.0, 0.55 * alpha)
	plate.shadow_size = 14
	draw_style_box(plate, Rect2(-box * 0.5, box))
	var baseline := Vector2(-wide.x * 0.5, (FONT.get_ascent(px) - FONT.get_descent(px)) * 0.5)
	draw_string_outline(FONT, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 14, Color(Color("3a0508"), alpha))
	draw_string(FONT, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(Color("fff6e0"), alpha))
	draw_set_transform(Vector2.ZERO)
