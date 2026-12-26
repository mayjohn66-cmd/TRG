## 수인 마을 대잔치 (LAW_02의 수인 숲판, 1.5.0) 승리 무대: 상이 차려지고 고기가 박자에 맞춰 쌓이면 네 사도가 둘러서서 환호한다.
## 같은 그림이 그대로 승리 화면까지 이어진다. seek만으로 그리는 순수 재생이라 타이머·RNG·판 상태를 쓰지 않는다.
extends Control

const TABLE := "res://assets/fx/beast_v150/table.webp"
const MEAT := "res://assets/fx/beast_v150/meat.webp"
const HOST := "res://assets/fx/beast_v150/host_%s.webp"
const COUNT := 6
const FIRST_DROP_AT := 0.52
const DROP_INTERVAL := 0.22
const DROP_TIME := 0.28
const HOST_FIRST_AT := 0.70
const HOST_INTERVAL := 0.26
const IMPACT_AT := 2.02
const INTRO_SECONDS := 2.94
const DIM_TARGET := 0.80
const DIM_RAMP_END := 0.9
const FADE_SECONDS := 0.42
const HANDOFF_SECONDS := 0.80
const PILE: Array[Vector2] = [Vector2(-92, 4), Vector2(92, 4), Vector2(0, -4), Vector2(-47, -58), Vector2(47, -58), Vector2(0, -114)]
const TILTS: Array[float] = [-0.25, 0.25, 0.0, -0.35, 0.3, -0.1]
const HOST_AT: Array[Vector2] = [Vector2(-262, -52), Vector2(262, -52), Vector2(-176, -196), Vector2(176, -196)]
const CONFETTI: Array[Color] = [Color("ffd45e"), Color("e07a2f"), Color("8cc267"), Color("fff3d8"), Color("d9534a")]

var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0
var _table: Texture2D
var _meat: Texture2D
var _hosts: Array[Texture2D] = []


func setup(focus: Vector2, source_view: Vector2) -> void:
	name = "BeastFeastStage"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_focus = focus
	_source_view = source_view
	_table = TextureCache.fetch(TABLE)
	_meat = TextureCache.fetch(MEAT)
	_hosts.clear()
	for host: StringName in BeastForest.HOSTS:
		_hosts.append(TextureCache.fetch(HOST % host))


static func drop_at(index: int) -> float:
	return FIRST_DROP_AT + DROP_INTERVAL * index


static func host_at(index: int) -> float:
	return HOST_FIRST_AT + HOST_INTERVAL * index


func seek(time: float, view: Vector2) -> void:
	if time == _time and view == size:
		return
	_time = time
	size = view
	queue_redraw()


func _draw() -> void:
	if _table == null or _meat == null:
		return
	var ratio := minf(size.x / 1366.0, size.y / 768.0)
	var handoff := smoothstep(INTRO_SECONDS, INTRO_SECONDS + HANDOFF_SECONDS, _time)
	var start := _focus * size / _source_view + Vector2(0, 60) * ratio
	var reach := Vector2(370, 330) * ratio  # 네 사도까지 화면 안에 담는다
	start = start.clamp(reach, (size - Vector2(370, 170) * ratio).max(reach))
	var center := start.lerp(size * Vector2(0.385, 0.67), handoff)
	var k := ratio * lerpf(1.0, 1.12, handoff)
	var cheer := maxf(_time - IMPACT_AT, 0.0)
	# 모닥불 빛
	var glow := smoothstep(0.1, 0.6, _time)
	PaintedFx.stamp(self, PaintedFx.SMOKE, center + Vector2(0, -60) * k, Vector2(860, 560) * k, Color(1.0, 0.56, 0.2, glow * (0.20 + 0.10 * smoothstep(0.0, 0.2, cheer))))
	if cheer > 0.0:
		PaintedFx.stamp(self, PaintedFx.RIPPLE, center + Vector2(0, 20) * k, Vector2(760, 300) * k * smoothstep(0.0, 0.5, cheer), Color(1.0, 0.82, 0.4, 1.0 - smoothstep(0.1, 0.6, cheer)))
	for index: int in _hosts.size():
		_draw_host(index, center, k, cheer)
	# 상
	var rise := smoothstep(0.12, 0.42, _time)
	var knock := sin(smoothstep(IMPACT_AT, IMPACT_AT + 0.22, _time) * PI) * 8.0
	var table_size := Vector2(480, 480.0 * _table.get_height() / _table.get_width())
	PaintedFx.stamp(self, _table, center + Vector2(0, 74 + 130 * (1.0 - rise) - knock) * k, table_size * k, Color(1, 1, 1, rise))
	for index: int in COUNT:
		var land := drop_at(index)
		if _time < land - DROP_TIME:
			continue
		var fall := clampf(inverse_lerp(land - DROP_TIME, land, _time), 0.0, 1.0)
		var bounce := sin(smoothstep(land, land + 0.16, _time) * PI) * 9.0
		var air := 1.0 - fall * fall
		var at := PILE[index] + Vector2((34.0 if index % 2 == 0 else -34.0) * air, -340.0 * air - bounce - knock)
		PaintedFx.stamp(self, _meat, center + at * k, Vector2(128, 107) * k, Color(1, 1, 1, smoothstep(0.0, 0.2, fall)), TILTS[index] + air * 0.7)
	if cheer > 0.0:
		_draw_confetti(center, k, cheer)


func _draw_host(index: int, center: Vector2, k: float, cheer: float) -> void:
	var born := host_at(index)
	if _hosts[index] == null or _time < born:
		return
	var pop := smoothstep(born, born + 0.2, _time)
	var over := sin(smoothstep(born, born + 0.32, _time) * PI) * 0.14
	# 환호: 서로 엇갈려 폴짝 뛰다가 승리 화면에서는 가라앉는다
	var calm := 1.0 - smoothstep(INTRO_SECONDS + HANDOFF_SECONDS, INTRO_SECONDS + HANDOFF_SECONDS + 0.5, _time)
	var jump := absf(sin(cheer * 7.0 + index * 0.9)) * 34.0 * smoothstep(0.0, 0.12, cheer) * calm
	var sway := sin(cheer * 7.0 + index) * 0.10 * calm * smoothstep(0.0, 0.12, cheer)
	PaintedFx.stamp(self, _hosts[index], center + (HOST_AT[index] - Vector2(0, jump)) * k, Vector2.ONE * 150.0 * k * lerpf(0.3, 1.0, pop) * (1.0 + over), Color(1, 1, 1, pop), sway)


func _draw_confetti(center: Vector2, k: float, cheer: float) -> void:
	for index: int in 28:
		var angle := -PI * (0.12 + 0.76 * float((index * 11) % 28) / 27.0)
		var speed := 420.0 + 34.0 * float((index * 7) % 9)
		var life := cheer - 0.012 * float(index % 6)
		if life <= 0.0 or life >= 1.5:
			continue
		var at := Vector2(cos(angle), sin(angle)) * speed * life + Vector2(0, 430.0 * life * life - 60.0)
		draw_set_transform(center + at * k, life * (5.0 + index % 4), Vector2(1.0, absf(cos(life * 9.0 + index))) * k)
		draw_rect(Rect2(-7, -5, 14, 10), Color(CONFETTI[index % CONFETTI.size()], 1.0 - smoothstep(1.0, 1.5, life)))
	draw_set_transform(Vector2.ZERO)
