## 공용 특수 승리 LAW_10 「5중 나생문 (FIVEFOLD RASHOMON!)」 도입 무대 (1.4.0 M5, V1_4 9.6).
## 암전 + 붉은 먹물 소환진 → 거대한 귀면 철문 5겹이 뒤→앞으로 0.28초 간격 수직 강하 → 공격 광선이 부딪혀 튕기고 산산조각 → 만화 제목.
## spirit_bomb·jack_o_lantern과 같은 결정론적 Seekable 2D 무대: setup + seek(time, view) + _draw (Timer·_process·randf 없음). 그림 파일 없이 도형으로 그린다.
extends Control

const COUNT := 5
const SLAM_START := 0.24
const SLAM_INTERVAL := 0.28
const SLAM_FALL := 0.16
const IMPACT_AT := 1.92
const INTRO_SECONDS := 2.68
const DIM_TARGET := 0.80
const DIM_RAMP_END := 0.35
const FADE_SECONDS := 0.40
const INK := Color("181214")
const ACCENT := Color("c92a2a")
const IRON := Color("5c5f66")
const SHARDS := 22

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "RashomonStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view


## i번째 문(0 = 맨 뒤)이 땅에 닿는 시각 (효과음 큐도 이 시각을 쓴다).
static func slam_at(index: int) -> float:
	return SLAM_START + SLAM_INTERVAL * index + SLAM_FALL


static func slammed(time: float) -> int:
	var count := 0
	for index: int in COUNT:
		if time >= slam_at(index):
			count += 1
	return count


func seek(time: float, view: Vector2) -> void:
	if time == _time and view == size:
		return
	_time = time
	size = view
	queue_redraw()


func _ratio() -> float:
	return minf(size.x / 1366.0, size.y / 768.0)


func _center() -> Vector2:
	return _focus * size / _source_view


func _draw() -> void:
	var ratio := _ratio()
	var handoff := 1.0 - smoothstep(INTRO_SECONDS, INTRO_SECONDS + FADE_SECONDS, _time)
	if handoff <= 0.0:
		return
	var center := _center()
	# 소환진: 붉은 먹물 원 두 겹이 0~0.24초에 번진다
	var spread := smoothstep(0.0, 0.24, _time)
	if spread > 0.0:
		var ground := center + Vector2(0, 120) * ratio
		_ellipse(ground, Vector2(300, 70) * ratio * spread, Color(ACCENT, 0.35 * handoff))
		_ellipse_outline(ground, Vector2(320, 76) * ratio * spread, Color(ACCENT, 0.9 * handoff), 4.0 * ratio)
		_ellipse_outline(ground, Vector2(250, 58) * ratio * spread, Color(INK, 0.8 * handoff), 3.0 * ratio)
	var broken := smoothstep(IMPACT_AT + 0.08, IMPACT_AT + 0.30, _time)
	# 문 5겹: 뒤(작고 높게)에서 앞(크고 낮게)으로
	for index: int in COUNT:
		var land := slam_at(index)
		var start := land - SLAM_FALL
		if _time < start:
			continue
		var fall := clampf((_time - start) / SLAM_FALL, 0.0, 1.0)
		var depth := float(index) / float(COUNT - 1)
		var gate_size := Vector2(150 + 70 * depth, 210 + 90 * depth) * ratio
		var base := center + Vector2(0, 110 - 45 * (COUNT - 1 - index)) * ratio  # 뒤 문일수록 높이 서서 윗부분이 앞 문 위로 겹겹이 보인다
		var drop := (1.0 - fall * fall) * (size.y * 0.9)
		var shake := sin((_time - land) * 70.0) * 6.0 * ratio * (1.0 - smoothstep(land, land + 0.2, _time)) if _time >= land else 0.0
		var gate_pos := base + Vector2(shake, -drop)
		if broken > 0.0 and index == COUNT - 1:
			continue  # 맨 앞 문은 부서져 파편으로 그린다
		_draw_gate(gate_pos, gate_size, handoff * (1.0 - 0.6 * broken), depth)
		if _time >= land and _time < land + 0.25:  # 먼지 구름
			var puff := (_time - land) / 0.25
			for side: int in [-1, 1]:
				draw_circle(base + Vector2(side * (gate_size.x * 0.5 + 30 * puff * ratio), 0), (16 + 30 * puff) * ratio, Color(0.85, 0.8, 0.72, 0.6 * (1.0 - puff) * handoff))
	# 공격 광선이 문에 부딪혀 튕긴다 (1.64초부터)
	var beam := smoothstep(1.64, IMPACT_AT, _time) * (1.0 - smoothstep(IMPACT_AT, IMPACT_AT + 0.2, _time))
	if beam > 0.0:
		var hit := center + Vector2(0, 30) * ratio
		draw_line(Vector2(-40, hit.y - 180 * ratio), hit, Color(1.0, 0.35, 0.2, beam * handoff), 26.0 * ratio, true)
		draw_line(hit, Vector2(size.x + 40, hit.y - 260 * ratio), Color(1.0, 0.85, 0.5, beam * handoff), 14.0 * ratio, true)
	if _time >= IMPACT_AT:
		var t := clampf((_time - IMPACT_AT) / (INTRO_SECONDS - IMPACT_AT), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.9, 0.8, (1.0 - smoothstep(0.0, 0.15, _time - IMPACT_AT)) * 0.55 * handoff))
		for shard: int in SHARDS:
			var angle := shard * TAU / SHARDS + 0.2 * sin(shard * 2.7)
			var reach := (80.0 + 380.0 * (0.5 + 0.5 * absf(sin(shard * 1.3)))) * (1.0 - pow(1.0 - t, 2.0)) * ratio
			var at := center + Vector2(cos(angle), sin(angle) * 0.7) * reach
			var s := (14.0 * (1.0 - t) + 4.0) * ratio
			draw_colored_polygon(PackedVector2Array([at + Vector2(-s, -s * 0.4), at + Vector2(s * 0.6, -s), at + Vector2(s, s * 0.5), at + Vector2(-s * 0.3, s)]), Color(IRON if shard % 2 == 0 else ACCENT, (1.0 - t) * handoff))


## 귀면 철문 하나: 쇠판 + 테두리 + 붉은 귀면(뿔·눈·송곳니).
func _draw_gate(bottom_center: Vector2, gate_size: Vector2, alpha: float, depth: float) -> void:
	var rect := Rect2(bottom_center - Vector2(gate_size.x * 0.5, gate_size.y), gate_size)
	var shade := IRON.darkened(0.35 * (1.0 - depth))
	draw_rect(rect, Color(shade, alpha))
	draw_rect(rect, Color(INK, alpha), false, maxf(3.0, gate_size.x * 0.025))
	draw_line(rect.position + Vector2(rect.size.x * 0.5, 0), rect.position + Vector2(rect.size.x * 0.5, rect.size.y), Color(INK, alpha * 0.8), maxf(2.0, gate_size.x * 0.015))
	var face := rect.position + Vector2(rect.size.x * 0.5, rect.size.y * 0.42)
	var r := gate_size.x * 0.22
	draw_circle(face, r, Color(ACCENT, alpha))
	for side: int in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([face + Vector2(side * r * 0.5, -r * 0.7), face + Vector2(side * r * 1.1, -r * 1.6), face + Vector2(side * r * 0.9, -r * 0.5)]), Color(Color("f1e3c8"), alpha))
		draw_circle(face + Vector2(side * r * 0.38, -r * 0.15), r * 0.17, Color(Color("ffe066"), alpha))
		draw_colored_polygon(PackedVector2Array([face + Vector2(side * r * 0.35, r * 0.35), face + Vector2(side * r * 0.2, r * 0.75), face + Vector2(side * r * 0.08, r * 0.35)]), Color(Color("f8f9fa"), alpha))


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	if color.a <= 0.0 or radii.x <= 0.0:
		return
	var points := PackedVector2Array()
	for step: int in 32:
		var angle := step * TAU / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _ellipse_outline(center: Vector2, radii: Vector2, color: Color, width: float) -> void:
	if radii.x <= 0.0:
		return
	var points := PackedVector2Array()
	for step: int in 33:
		var angle := step * TAU / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_polyline(points, color, width, true)
