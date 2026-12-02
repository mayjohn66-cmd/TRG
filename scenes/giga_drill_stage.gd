## 공용 특수 승리 LAW_11 「천원돌파 (GIGA DRILL BREAK!)」 도입 무대 (1.4.0 M6, V1_4 9.7).
## 3단으로 업힌 말이 초록·황금 나선 에너지에 휘감기며 황금 드릴로 합체(0~1.35초) → 위로 치솟아 결승선 천장을 정면 돌파(1.96초) → 파편·섬광.
## rashomon·spirit_bomb과 같은 결정론적 Seekable 2D 무대: setup + seek(time, view) + _draw (Timer·_process·randf 없음). 그림 파일 없이 도형으로 그린다.
extends Control

const MERGE_END := 1.35
const IMPACT_AT := 1.96
const INTRO_SECONDS := 2.72
const FADE_SECONDS := 0.40
const DIM_TARGET := 0.78
const DIM_RAMP_END := 0.35
const INK := Color("13201a")
const GREEN := Color("2f9e44")
const GOLD := Color("fcc419")
const WALL := Color("495057")
const SHARDS := 26

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "GigaDrillStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view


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
	var ground := center + Vector2(0, 150) * ratio
	var wall_y := center.y - 175.0 * ratio
	var broken := _time >= IMPACT_AT
	# 결승선 천장: 체크무늬 띠가 달린 두꺼운 벽 (돌파 전까지)
	if not broken:
		var wall := Rect2(Vector2(0, wall_y - 70 * ratio), Vector2(size.x, 70 * ratio))
		draw_rect(wall, Color(WALL, 0.92 * handoff))
		var cell := 26.0 * ratio
		var count := int(size.x / cell) + 1
		for i: int in count:
			draw_rect(Rect2(Vector2(i * cell, wall_y - 18 * ratio), Vector2(cell, 18 * ratio)), Color(Color.WHITE if i % 2 == 0 else INK, 0.9 * handoff))
	# 상승: 1.35초 뒤 드릴이 천장까지 치솟는다
	var rise := smoothstep(MERGE_END, IMPACT_AT, _time)
	var base := ground.lerp(Vector2(center.x, wall_y + 40 * ratio), rise * rise) if not broken else Vector2(center.x, wall_y - 120 * ratio * smoothstep(IMPACT_AT, INTRO_SECONDS, _time))
	var merge := smoothstep(0.35, MERGE_END, _time)
	# 나선 에너지: 초록·황금 띠가 감아 돈다
	var spin := _time * 9.0
	for band: int in 2:
		var color := GREEN if band == 0 else GOLD
		var points := PackedVector2Array()
		for step: int in 41:
			var k := step / 40.0
			var angle := spin + k * TAU * 2.2 + band * PI
			var radius := (90.0 - 50.0 * k) * ratio * (1.0 - 0.35 * merge)
			points.append(base + Vector2(cos(angle) * radius, -k * 230.0 * ratio + sin(angle) * radius * 0.25))
		draw_polyline(points, Color(color, 0.85 * handoff * smoothstep(0.0, 0.25, _time)), 7.0 * ratio, true)
	# 업힌 말 3개 (합체 전) → 황금 드릴 (합체 후)
	if merge < 1.0:
		for index: int in 3:
			var at := base + Vector2(0, -60.0 * index) * ratio
			_pawn(at, 34.0 * ratio, Color([Color("e64980"), Color("4dabf7"), Color("ffd43b")][index], (1.0 - merge) * handoff))
	if merge > 0.0:
		_drill(base, Vector2(120, 260) * ratio * (0.6 + 0.4 * merge), merge * handoff)
	# 돌파: 섬광 + 벽 파편이 사방으로
	if broken:
		var t := clampf((_time - IMPACT_AT) / (INTRO_SECONDS - IMPACT_AT), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.97, 0.75, (1.0 - smoothstep(0.0, 0.18, _time - IMPACT_AT)) * 0.65 * handoff))
		var hole := Vector2(center.x, wall_y - 35 * ratio)
		for shard: int in SHARDS:
			var angle := -PI * 0.5 + (shard - SHARDS * 0.5) * 0.12 + 0.1 * sin(shard * 2.3)
			var reach := (120.0 + 420.0 * (0.5 + 0.5 * absf(sin(shard * 1.7)))) * (1.0 - pow(1.0 - t, 2.0)) * ratio
			var at := hole + Vector2(cos(angle), sin(angle)) * reach + Vector2(0, 300.0 * t * t * ratio)
			var s := (18.0 * (1.0 - t) + 5.0) * ratio
			draw_colored_polygon(PackedVector2Array([at + Vector2(-s, -s * 0.5), at + Vector2(s * 0.7, -s), at + Vector2(s, s * 0.4), at + Vector2(-s * 0.4, s)]), Color(WALL if shard % 3 else GOLD, (1.0 - t) * handoff))


## 말 실루엣 하나 (머리 + 몸통).
func _pawn(at: Vector2, radius: float, color: Color) -> void:
	if color.a <= 0.0:
		return
	draw_colored_polygon(PackedVector2Array([at + Vector2(-radius, 0), at + Vector2(radius, 0), at + Vector2(radius * 0.45, -radius * 1.2), at + Vector2(-radius * 0.45, -radius * 1.2)]), color)
	draw_circle(at + Vector2(0, -radius * 1.55), radius * 0.55, color)
	draw_arc(at + Vector2(0, -radius * 1.55), radius * 0.55, 0.0, TAU, 20, Color(INK, color.a), 3.0, true)


## 황금 드릴: 위를 향한 원뿔 + 나선 홈.
func _drill(base: Vector2, drill_size: Vector2, alpha: float) -> void:
	var tip := base + Vector2(0, -drill_size.y)
	var left := base + Vector2(-drill_size.x * 0.5, 0)
	var right := base + Vector2(drill_size.x * 0.5, 0)
	draw_colored_polygon(PackedVector2Array([left, right, tip]), Color(GOLD, alpha))
	draw_polyline(PackedVector2Array([left, tip, right, left]), Color(INK, alpha), 4.0, true)
	for groove: int in 5:
		var k := (groove + 1) / 6.0
		var shift := fmod(_time * 2.4 + groove * 0.2, 1.0) * 0.16
		var y := lerpf(base.y, tip.y, clampf(k - shift, 0.0, 1.0))
		var half := drill_size.x * 0.5 * (1.0 - (base.y - y) / drill_size.y)
		draw_line(Vector2(base.x - half, y + half * 0.25), Vector2(base.x + half, y - half * 0.25), Color(Color("e67700"), alpha), 5.0, true)
