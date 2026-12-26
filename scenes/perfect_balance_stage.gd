## 완벽한 균형 (LAW_12, 1.5.0) 승리 무대: 황금 저울에 말 두 개가 차례로 내려앉고, 출렁이던 저울대가 완벽한 수평에서 멈추며 섬광이 터진다.
## 같은 그림이 그대로 승리 화면까지 이어진다. seek만으로 그리는 순수 재생이라 타이머·RNG·판 상태를 쓰지 않는다.
extends Control

const STAND := "res://assets/fx/balance_v150/stand.webp"
const BEAM := "res://assets/fx/balance_v150/beam.webp"
const PAN := "res://assets/fx/balance_v150/pan.webp"
const DROP_AT: Array[float] = [0.62, 1.10]
const DROP_TIME := 0.30
const IMPACT_AT := 2.06
const INTRO_SECONDS := 2.96
const DIM_TARGET := 0.80
const DIM_RAMP_END := 0.9
const FADE_SECONDS := 0.42
const HANDOFF_SECONDS := 0.80
const GOLD := Color("ffd45e")
## 저울대 끝(접시를 거는 자리)까지의 거리와 높이. 그림 단위(무대 1배 = 460px 기둥)
const ARM := 214.0
const PIVOT_Y := -170.0

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0
var _stand: Texture2D
var _beam: Texture2D
var _pan: Texture2D
var _pawn: Dictionary = {}


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "PerfectBalanceStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view
	_stand = TextureCache.fetch(STAND)
	_beam = TextureCache.fetch(BEAM)
	_pan = TextureCache.fetch(PAN)
	_pawn = PawnArt.load_sprite([PawnArt.BASIC_PATH])


## 저울대의 기울기(라디안): 첫 말에 왼쪽으로, 둘째 말에 반대로 크게 출렁이다 IMPACT_AT에 정확히 0이 된다.
static func tilt(time: float) -> float:
	if time < DROP_AT[0]:
		return 0.0
	if time < DROP_AT[1]:
		var fall := clampf((time - DROP_AT[0]) / 0.30, 0.0, 1.0)
		return -0.26 * (1.0 - pow(1.0 - fall, 3.0))
	if time >= IMPACT_AT:
		return 0.0
	var left := 1.0 - (time - DROP_AT[1]) / (IMPACT_AT - DROP_AT[1])
	return -0.26 * cos((1.0 - left) * TAU * 1.75) * left * left


func seek(time: float, view: Vector2) -> void:
	if time == _time and view == size:
		return
	_time = time
	size = view
	queue_redraw()


func _draw() -> void:
	if _stand == null or _beam == null or _pan == null:
		return
	var ratio := minf(size.x / 1366.0, size.y / 768.0)
	var handoff := smoothstep(INTRO_SECONDS, INTRO_SECONDS + HANDOFF_SECONDS, _time)
	var reach := Vector2(330, 300) * ratio
	var start := (_focus * size / _source_view + Vector2(0, 20) * ratio).clamp(reach, (size - reach).max(reach))
	var center := start.lerp(size * Vector2(0.34, 0.565), handoff)
	var k := ratio * lerpf(1.08, 0.70, handoff)
	var after := maxf(_time - IMPACT_AT, 0.0)
	var rise := smoothstep(0.10, 0.46, _time)
	var base := center + Vector2(0, 90.0 * (1.0 - rise)) * k
	var pivot := base + Vector2(0, PIVOT_Y) * k
	PaintedFx.stamp(self, PaintedFx.SMOKE, center, Vector2(820, 560) * k, Color(1.0, 0.76, 0.28, rise * (0.16 + 0.16 * smoothstep(0.0, 0.2, after))))
	if after > 0.0:
		_draw_rays(pivot, k, after)
	PaintedFx.stamp(self, _stand, base, Vector2(460, 460) * k, Color(1, 1, 1, rise))
	var angle := tilt(_time)
	for side: int in 2:
		var arm := Vector2(ARM * (-1.0 if side == 0 else 1.0), 2.0).rotated(angle) * k
		_draw_pan(pivot + arm, k, side, rise, angle)
	PaintedFx.stamp(self, _beam, pivot, Vector2(470, 470.0 * _beam.get_height() / _beam.get_width()) * k, Color(1, 1, 1, rise), angle)
	if after > 0.0:
		_draw_level(pivot, k, after)


func _draw_pan(hook: Vector2, k: float, side: int, alpha: float, angle: float) -> void:
	var swing := angle * 0.35
	var extent := Vector2(188, 188)
	var land := DROP_AT[side]
	# 말은 접시보다 먼저 그려 발밑이 접시 테두리에 살짝 잠긴다
	if _time >= land - DROP_TIME and not _pawn.is_empty():
		var fall := clampf(inverse_lerp(land - DROP_TIME, land, _time), 0.0, 1.0)
		var air := 1.0 - fall * fall
		var bounce := sin(smoothstep(land, land + 0.18, _time) * PI) * 8.0
		var region: Rect2 = _pawn["region"]
		var tall := 112.0
		var drawn := Vector2(tall * region.size.x / region.size.y, tall)
		var foot := hook + Vector2(0, 142.0 - 380.0 * air - bounce).rotated(-swing) * k
		draw_set_transform(foot, -swing + air * 0.5 * (1.0 if side == 0 else -1.0), Vector2.ONE * k)
		draw_texture_rect_region(_pawn["texture"], Rect2(Vector2(-drawn.x * 0.5, -drawn.y), drawn), region, Color(1, 1, 1, smoothstep(0.0, 0.2, fall)))
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(hook, -swing, Vector2.ONE * k)
	draw_texture_rect(_pan, Rect2(Vector2(-extent.x * 0.5, -4.0), extent), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


## 수평이 맞는 순간: 저울대를 따라 화면 끝까지 뻗는 빛줄기와 압력파.
func _draw_level(pivot: Vector2, k: float, after: float) -> void:
	var flash := 1.0 - smoothstep(0.0, 0.62, after)
	var span := size.x * smoothstep(0.0, 0.16, after)
	if flash > 0.0:
		for band: Array in [[26.0, 0.20], [10.0, 0.45], [3.0, 1.0]]:
			var thick: float = float(band[0]) * k * (0.4 + 0.6 * flash)
			draw_rect(Rect2(pivot.x - span, pivot.y - thick * 0.5, span * 2.0, thick), Color(Color("fff6cf"), flash * float(band[1])))
		PaintedFx.stamp(self, PaintedFx.IMPACT, pivot, Vector2.ONE * (180.0 + 520.0 * smoothstep(0.0, 0.3, after)) * k, Color(Color("fff2b0"), flash))
		PaintedFx.stamp(self, PaintedFx.RIPPLE, pivot + Vector2(0, 40) * k, Vector2(860, 520) * k * smoothstep(0.0, 0.5, after), Color(GOLD, flash))
	for index: int in 14:
		var life := after - 0.02 * float(index % 5)
		if life <= 0.0 or life >= 1.3:
			continue
		var theta := TAU * float(index) / 14.0 + 0.2
		var far := (70.0 + 300.0 * (1.0 - pow(1.0 - life / 1.3, 2.0))) * k
		PaintedFx.stamp(self, PaintedFx.FLECK, pivot + Vector2(cos(theta), sin(theta) * 0.8) * far, Vector2(34, 15) * k, Color(GOLD, 1.0 - smoothstep(0.7, 1.3, life)), theta)


func _draw_rays(pivot: Vector2, k: float, after: float) -> void:
	var alpha := 0.17 * smoothstep(0.0, 0.2, after)
	for index: int in 12:
		var theta := TAU * float(index) / 12.0 + after * 0.10
		var reach := 620.0 * k
		draw_colored_polygon(PackedVector2Array([pivot, pivot + Vector2.from_angle(theta - 0.07) * reach, pivot + Vector2.from_angle(theta + 0.07) * reach]), Color(GOLD, alpha))
