## 유령 늪 LAW_02 「잭 오 랜턴 (JACK-O'-LANTERN!)」 도입 무대 (1.4.0, V1_4_UPDATE_PLAN 2.3·9.1).
## 늪지 밤안개 속으로 여섯 방향에서 호박이 모여 거대 잭 오 랜턴이 6단계로 커지고, 눈·입에 주황·보라 도깨비불이 붙은 뒤
## 섬광 폭발로 만화 제목에 넘긴다. spirit_bomb_stage와 같은 결정론적 Seekable 2D 무대: setup + seek(time, view) + _draw (Timer·_process·randf 없음).
## 그림 파일 없이 도형으로 그린다 (정식 2D 그림은 2D 아트 AI 납품 뒤 교체).
extends Control

const COUNT := 6
const GATHER_START := 0.22
const GATHER_INTERVAL := 0.22
const FLIGHT := 0.26
const IGNITE_AT := 1.72
const IMPACT_AT := 2.18
const INTRO_SECONDS := 2.78
## 이 무대가 도는 동안 배경을 어둡게 하는 정도 (LawVictoryPrelude가 읽는다).
const DIM_TARGET := 0.80
const DIM_RAMP_END := 0.40  ## 어두워지기를 마치는 시각 (0~0.40초 밤안개 암전)
const FADE_SECONDS := 0.40
## 랜턴이 떠 있는 높이 (초점 위, 1366×768 기준 px)와 합류 단계별 반지름 (28 → 148px).
const HOVER := 150.0
const RADII: Array[float] = [28.0, 52.0, 76.0, 100.0, 124.0, 148.0]
const PUMPKIN := Color("ff8c1a")
const PUMPKIN_DARK := Color("c2560c")
const INK := Color("1a0f24")
const WISP_ORANGE := Color("ffb347")
const WISP_PURPLE := Color("a678ff")
const SOURCES: Array[Vector2] = [
	Vector2(-520, -240), Vector2(520, -240), Vector2(-610, 50),
	Vector2(610, 50), Vector2(-470, 300), Vector2(470, 300),
]
const SPARKS := 24

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "JackOLanternStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view


## i번째 호박이 출발하는 시각 (효과음 큐도 이 시각을 쓴다).
static func gather_at(index: int) -> float:
	return GATHER_START + GATHER_INTERVAL * index


static func merge_at(index: int) -> float:
	return gather_at(index) + FLIGHT


static func merged(time: float) -> int:
	var count := 0
	for index: int in COUNT:
		if time >= merge_at(index):
			count += 1
	return count


## 시각 t의 랜턴 반지름: 합류마다 다음 단계로 탄성 있게 부푼다.
static func lantern_radius(time: float) -> float:
	var count := merged(time)
	if count == 0:
		return 0.0
	var from: float = 0.0 if count == 1 else RADII[count - 2]
	var to: float = RADII[count - 1]
	var settle := clampf((time - merge_at(count - 1)) / 0.20, 0.0, 1.0)
	var overshoot := sin(settle * PI) * (to - from) * 0.2 * (1.0 - settle)
	return lerpf(from, to, 1.0 - pow(1.0 - settle, 3.0)) + overshoot


## 눈·입 불빛 (0 = 꺼짐, 1 = 활활): 1.54초부터 눈, IGNITE_AT부터 입.
static func eye_glow(time: float) -> float:
	return smoothstep(1.54, IGNITE_AT, time)


static func mouth_glow(time: float) -> float:
	return smoothstep(IGNITE_AT, IMPACT_AT, time)


func seek(time: float, view: Vector2) -> void:
	if time == _time and view == size:
		return
	_time = time
	size = view
	queue_redraw()


func _ratio() -> float:
	return minf(size.x / 1366.0, size.y / 768.0)


func _target() -> Vector2:
	return _focus * size / _source_view


func lantern_center() -> Vector2:
	var ratio := _ratio()
	var center := _target() - Vector2(0.0, HOVER) * ratio
	center.y = maxf(center.y, RADII[COUNT - 1] * 1.2 * ratio + 16.0 * ratio)
	if _time >= IGNITE_AT and _time < IMPACT_AT:  # 썩소 맥동 진동
		center += Vector2(sin(_time * 63.0), cos(_time * 47.0)) * 2.0 * ratio
	return center


func _draw() -> void:
	var ratio := _ratio()
	var handoff := 1.0 - smoothstep(INTRO_SECONDS, INTRO_SECONDS + FADE_SECONDS, _time)
	if handoff <= 0.0:
		return
	var center := lantern_center()
	# 바닥 도깨비불 (0~0.4초에 차례로 켜진다)
	for wisp: int in 10:
		var lit := smoothstep(0.04 * wisp, 0.04 * wisp + 0.2, _time)
		var at := Vector2(size.x * (0.08 + 0.093 * wisp), size.y * (0.9 + 0.03 * sin(wisp * 1.7)))
		at.y += sin(_time * 3.0 + wisp) * 6.0 * ratio
		draw_circle(at, (7.0 + 3.0 * sin(_time * 5.0 + wisp)) * ratio, Color(WISP_PURPLE if wisp % 2 == 0 else Color("52e5b7"), 0.6 * lit * handoff))
	for index: int in COUNT:
		_draw_flying_pumpkin(index, center, ratio, handoff)
	var impact := _time - IMPACT_AT
	var radius := lantern_radius(_time) * ratio
	if radius > 0.0:
		_draw_lantern(center, radius, ratio, handoff)
	if impact >= 0.0:
		_draw_burst(center, impact, ratio, handoff)


func _draw_flying_pumpkin(index: int, center: Vector2, ratio: float, alpha: float) -> void:
	var start := gather_at(index)
	var t := clampf((_time - start) / FLIGHT, 0.0, 1.0)
	if _time < start or t >= 1.0:
		return
	var source := center + SOURCES[index] * ratio
	var bend := Vector2(-SOURCES[index].y, SOURCES[index].x).normalized() * 120.0 * ratio * (1.0 if index % 2 == 0 else -1.0)
	var control := source.lerp(center, 0.5) + bend
	var eased := t * t * (3.0 - 2.0 * t)
	var at := source.lerp(control, eased).lerp(control.lerp(center, eased), eased)
	_draw_pumpkin(at, 22.0 * ratio, alpha, 0.0, 0.0)


## 호박 하나 (골 진 타원 3개 + 꼭지), 눈·입 불빛이 있으면 잭 오 랜턴 얼굴.
func _draw_pumpkin(center: Vector2, radius: float, alpha: float, eyes: float, mouth: float) -> void:
	var outline := Color(INK, alpha)
	for lobe: int in 3:
		var offset := (lobe - 1) * radius * 0.45
		var lobe_radius := radius * (0.62 if lobe != 1 else 0.7)
		_ellipse(center + Vector2(offset, 0.0), Vector2(lobe_radius, radius * 0.82), Color(PUMPKIN if lobe == 1 else PUMPKIN_DARK, alpha))
		_ellipse_outline(center + Vector2(offset, 0.0), Vector2(lobe_radius, radius * 0.82), outline, maxf(radius * 0.05, 1.5))
	draw_rect(Rect2(center + Vector2(-radius * 0.08, -radius * 1.02), Vector2(radius * 0.16, radius * 0.24)), Color(Color("2b8a3e"), alpha))
	if eyes > 0.0:
		var glow := Color(WISP_ORANGE.lerp(Color("ffe066"), 0.4), alpha * eyes)
		for side: int in [-1, 1]:
			var eye := center + Vector2(side * radius * 0.32, -radius * 0.15)
			draw_colored_polygon(PackedVector2Array([eye + Vector2(-radius * 0.16, radius * 0.1), eye + Vector2(radius * 0.16, radius * 0.1), eye + Vector2(0, -radius * 0.18)]), glow)
			draw_circle(eye, radius * 0.22 * eyes, Color(WISP_PURPLE, 0.18 * alpha * eyes))
	if mouth > 0.0:
		var points := PackedVector2Array()
		for step: int in 9:
			points.append(center + Vector2(-radius * 0.48 + step * radius * 0.12, radius * (0.28 if step % 2 == 0 else 0.4)))
		points.append(center + Vector2(radius * 0.3, radius * 0.56))
		points.append(center + Vector2(-radius * 0.3, radius * 0.56))
		draw_colored_polygon(points, Color(WISP_ORANGE.lerp(Color("ffe066"), 0.3), alpha * mouth))


func _draw_lantern(center: Vector2, radius: float, ratio: float, alpha: float) -> void:
	var eyes := eye_glow(_time)
	var mouth := mouth_glow(_time)
	if eyes > 0.0:  # 도깨비불 후광
		draw_circle(center, radius * (1.25 + 0.05 * sin(_time * 18.0)), Color(WISP_PURPLE, 0.16 * eyes * alpha))
	_draw_pumpkin(center, radius, alpha, eyes, mouth)


func _draw_burst(center: Vector2, impact: float, ratio: float, alpha: float) -> void:
	var span := INTRO_SECONDS - IMPACT_AT
	var t := clampf(impact / span, 0.0, 1.0)
	var flash := 1.0 - smoothstep(0.0, 0.16, impact)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.72, 0.30, flash * 0.6 * alpha))
	# 눈·입에서 뻗는 섬광 빔
	for beam: int in 3:
		var origin := center + (Vector2(-0.32, -0.15) if beam == 0 else (Vector2(0.32, -0.15) if beam == 1 else Vector2(0.0, 0.4))) * lantern_radius(_time) * ratio
		var direction := (origin - center).normalized() if beam != 2 else Vector2(0.0, 1.0)
		var reach := (240.0 + 520.0 * t) * ratio
		draw_line(origin, origin + direction * reach, Color(Color("ffe066"), (1.0 - t) * alpha), (16.0 * (1.0 - t) + 3.0) * ratio, true)
	# 보라·주황 불티 방사형 (각도는 시각만으로 정해진다)
	for spark: int in SPARKS:
		var angle := spark * TAU / SPARKS + 0.13 * sin(spark * 2.3)
		var reach := (110.0 + 420.0 * (0.6 + 0.4 * absf(sin(spark * 1.7)))) * (1.0 - pow(1.0 - t, 2.2)) * ratio
		var at := center + Vector2(cos(angle), sin(angle) * 0.7) * reach
		draw_circle(at, (12.0 * (1.0 - t) + 3.0) * ratio, Color(WISP_PURPLE if spark % 2 == 0 else WISP_ORANGE, (1.0 - t) * alpha))


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	if color.a <= 0.0:
		return
	var points := PackedVector2Array()
	for step: int in 32:
		var angle := step * TAU / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _ellipse_outline(center: Vector2, radii: Vector2, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for step: int in 33:
		var angle := step * TAU / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, color, width, true)
