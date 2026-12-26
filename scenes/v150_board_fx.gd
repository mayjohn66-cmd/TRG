# File: res://scenes/v150_board_fx.gd
# Class: class_name V150BoardFX
# Role: 1.5.0 M4 보드 연출 한 장면 - omr(전원 한 칸 이동) · rooftop(코너로 소집) · shuffle(말·함정 소용돌이) · reverse(역주행 물결).
#       규칙 결과는 이미 정해져 있다: 넘겨받은 말의 화면 자리(from → to)를 한꺼번에 움직이고, 다 끝나면 complete가 된다 (HANDOFF-058: 배너 → 이동 → 정산).
class_name V150BoardFX
extends Node2D

const FONT: Font = preload("res://assets/fonts/game_ui_font.tres")
## 장면별 [말이 움직이기 시작하는 때, 멈추는 때, 끝나는 때]
const CLOCK: Dictionary = {&"omr": [0.95, 1.45, 1.62], &"rooftop": [0.95, 1.50, 1.82], &"shuffle": [0.30, 2.50, 2.86], &"reverse": [0.0, 1.05, 1.30]}
const FORWARD := Color("8ce99a")
const BACKWARD := Color("ff8787")
const ROOF := Color("ffb257")
const VIOLET := Color("b79bff")
const SKY := Color("7cc7ff")
const INK := Color("1b1420")

var kind: StringName = &"omr"
var elapsed := 0.0
var pace := 1.0
var complete := false
## 배너 글 (이미 번역된 글)
var title := ""
var tint := FORWARD
## 배너 화살표: 1 앞으로 / -1 뒤로 / 0 없음
var arrow := 0
var center := Vector2.ZERO
var extent := Vector2(150, 78)
var _board: WeakRef
var _generation := 0
## [{id, view(WeakRef), from, to, scale, to_scale, rotation, z}]
var _pawns: Array[Dictionary] = []
## 셔플에서 함께 도는 함정 [{from, to, texture}] (모르는 함정은 from·to 없이 물음표만 돈다)
var _traps: Array[Dictionary] = []
## 역주행 물결이 지나가는 칸 자리 (뒤로 가는 순서)
var _track: Array[Vector2] = []
var _phase := -1


func setup(board: MainBoard, effect: StringName, speed: float) -> void:
	name = "V150BoardFX"
	kind = effect
	pace = clampf(speed, 0.35, 2.0)
	z_index = 58
	_board = weakref(board)
	_generation = board._fx_generation
	center = board._board_center() + Vector2(0, -20)


func add_pawn(pawn_id: int, view: Node2D, to: Vector2, to_scale: float) -> void:
	_pawns.append({"id": pawn_id, "view": weakref(view), "from": view.position, "to": to, "scale": view.scale, "to_scale": Vector2.ONE * to_scale, "rotation": view.rotation, "z": view.z_index})


func add_trap(from: Vector2, to: Vector2, texture: Texture2D) -> void:
	_traps.append({"from": from, "to": to, "texture": texture})


func set_track(points: Array[Vector2]) -> void:
	_track = points


func start_at() -> float:
	return float((CLOCK[kind] as Array)[0])


func stop_at() -> float:
	return float((CLOCK[kind] as Array)[1])


func total() -> float:
	return float((CLOCK[kind] as Array)[2])


func _process(delta: float) -> void:
	if complete or _board == null:
		return
	var board: MainBoard = _board.get_ref()
	if board == null or board._fx_generation != _generation:
		finish()
		return
	seek(elapsed + delta / pace)
	_sounds(board)
	if elapsed >= total():
		finish()


## 시각 t의 모습 (시험·장면 확인은 이것만 부른다).
func seek(t: float) -> void:
	elapsed = t
	if kind != &"reverse":
		for index: int in _pawns.size():
			_pose(_pawns[index], index)
	queue_redraw()


## 말을 모두 도착 자리에 놓고 끝낸다 (건너뛰기·판 초기화 때도 말이 떠 있지 않게).
func finish() -> void:
	if complete:
		return
	complete = true
	set_process(false)
	for item: Dictionary in _pawns:
		var view: Node2D = (item["view"] as WeakRef).get_ref()
		if view == null:
			continue
		view.position = item["to"]
		view.scale = item["to_scale"]
		view.rotation = item["rotation"]
		view.z_index = item["z"]
	queue_redraw()


func _sounds(board: MainBoard) -> void:
	var now := 0 if elapsed < start_at() else (1 if elapsed < stop_at() else 2)
	if now == _phase:
		return
	_phase = now
	match kind:
		&"omr":
			Sfx.play([&"page_flip", &"dash", &"toy_click"][now], -5.0)
		&"rooftop":
			Sfx.play([&"attack_alert", &"dash", &"slam"][now], -6.0)
			if now == 2:
				board.screen_shake(7.0, 0.22)
		&"shuffle":
			Sfx.play([&"warp", &"hurricane_wind", &"slam"][now], -6.0)
			if now == 2:
				board.screen_shake(6.0, 0.2)
		&"reverse":
			if now > 0:
				Sfx.play([&"", &"reverse_flip", &"toy_click"][now], -5.0)


func _pose(item: Dictionary, index: int) -> void:
	var view: Node2D = (item["view"] as WeakRef).get_ref()
	if view == null:
		return
	var from: Vector2 = item["from"]
	var to: Vector2 = item["to"]
	var span := stop_at() - start_at()
	var u := clampf((elapsed - start_at()) / span, 0.0, 1.0)
	view.scale = (item["scale"] as Vector2).lerp(item["to_scale"], u)
	match kind:
		&"omr":  # 모두 같은 박자로 밀린다: 살짝 떴다 내려앉는다
			var slide := smoothstep(0.0, 1.0, u)
			view.position = from.lerp(to, slide) + Vector2(0, -16.0 * sin(u * PI))
			view.rotation = float(item["rotation"]) + 0.16 * sin(u * PI) * signf(to.x - from.x)
		&"rooftop":  # 목덜미를 잡힌 듯 끌려간다: 늦게 출발해 빠르게 도착
			var pull := u * u * (3.0 - 2.0 * u) if u < 1.0 else 1.0
			var tremble := sin(elapsed * 46.0 + index) * 2.4 if elapsed > 0.55 and u <= 0.0 else 0.0
			view.position = from.lerp(to, pull) + Vector2(tremble, -34.0 * sin(u * PI))
			view.rotation = float(item["rotation"]) + 0.34 * sin(u * PI) * signf(from.x - to.x)
		&"shuffle":
			view.position = whirl(from, to, index, _pawns.size() + _traps.size())
			var spin := sin(clampf(u, 0.0, 1.0) * PI)
			view.rotation = float(item["rotation"]) + 0.35 * sin(elapsed * 11.0 + index) * spin
	view.z_index = int(item["z"]) + (30 if u > 0.0 and u < 1.0 else 0)


## 셔플: 떠올라 가운데 소용돌이를 돌고 새 자리로 내려앉는 한 점의 자리.
func whirl(from: Vector2, to: Vector2, index: int, count: int) -> Vector2:
	var lift := smoothstep(start_at(), start_at() + 0.52, elapsed)
	var land := smoothstep(stop_at() - 0.60 + 0.10 * float(index % 3) / 2.0, stop_at() - 0.02, elapsed)
	var turn := clampf((elapsed - start_at()) / (stop_at() - start_at()), 0.0, 1.0)
	var angle := TAU * float(index) / maxf(1.0, count) + TAU * 2.4 * (turn * turn * (3.0 - 2.0 * turn))
	var tier := 0.72 + 0.28 * float(index % 3)
	var local_center := _local_center()
	var orbit := local_center + Vector2(cos(angle), sin(angle)) * extent * tier + Vector2(0, -26.0 * float(index % 3))
	var at := from.lerp(orbit, lift) + Vector2(0, -40.0 * sin(lift * PI))
	return at.lerp(to, land) + Vector2(0, -46.0 * sin(land * PI))


## 말 층 좌표로 본 판 가운데.
func _local_center() -> Vector2:
	var board: MainBoard = _board.get_ref() if _board != null else null
	return center - (board._pawn_layer.position if board != null and board._pawn_layer != null else Vector2.ZERO)


func _layer_offset() -> Vector2:
	return center - _local_center()


func _draw() -> void:
	if complete:
		return
	match kind:
		&"omr": _draw_wake()
		&"rooftop": _draw_tethers()
		&"shuffle": _draw_whirl()
		&"reverse": _draw_wave()
	if title != "":
		_draw_banner()


func _draw_wake() -> void:
	var u := (elapsed - start_at()) / (stop_at() - start_at())
	if u <= 0.0 or u >= 1.0:
		return
	var shift := _layer_offset()
	for item: Dictionary in _pawns:
		var view: Node2D = (item["view"] as WeakRef).get_ref()
		if view != null:
			PaintedFx.streak(self, (item["from"] as Vector2) + shift, view.position + shift, 13.0, Color(tint, 0.75 * sin(u * PI)))


## 옥상: 코너 고리와, 말마다 코너로 이어지는 붉은 줄.
func _draw_tethers() -> void:
	var shift := _layer_offset()
	var show := smoothstep(0.35, 0.60, elapsed) * (1.0 - smoothstep(stop_at() - 0.08, stop_at() + 0.10, elapsed))
	for item: Dictionary in _pawns:
		var view: Node2D = (item["view"] as WeakRef).get_ref()
		if view == null or show <= 0.0:
			continue
		var a := view.position + shift + Vector2(0, -14)
		var b := (item["to"] as Vector2) + shift + Vector2(0, -14)
		draw_line(a, b, Color(INK, 0.55 * show), 6.0, true)
		draw_line(a, b, Color(ROOF, 0.95 * show), 2.5, true)
	if _pawns.is_empty():
		return
	var corner: Vector2 = get_meta("corner", center)
	var beat := 0.5 + 0.5 * sin(elapsed * 9.0)
	PaintedFx.stamp(self, PaintedFx.RIPPLE, corner, Vector2(118, 58) * (1.0 + 0.10 * beat), Color(ROOF, 0.9 * smoothstep(0.1, 0.3, elapsed) * (1.0 - smoothstep(stop_at(), total(), elapsed))))
	var hit := (elapsed - stop_at()) / (total() - stop_at())
	if hit > 0.0:
		PaintedFx.stamp(self, PaintedFx.IMPACT, corner + Vector2(0, -12), Vector2.ONE * (70.0 + 130.0 * hit), Color(Color("fff0c0"), 1.0 - hit))
		PaintedFx.stamp(self, PaintedFx.DUST, corner + Vector2(0, 8), Vector2(150, 44) * (0.7 + 0.6 * hit), Color(ROOF, 1.0 - hit))


func _draw_whirl() -> void:
	var power := smoothstep(start_at() - 0.1, start_at() + 0.45, elapsed) * (1.0 - smoothstep(stop_at() - 0.55, stop_at(), elapsed))
	if power > 0.0:
		PaintedFx.stamp(self, PaintedFx.SMOKE, center, extent * Vector2(3.4, 3.6), Color(Color("4b3a9c"), 0.55 * power))
		for ring: int in 5:
			var radius := extent * (0.42 + 0.24 * ring)
			var lead := elapsed * (6.4 - 0.7 * ring) + ring * 1.3
			var points := PackedVector2Array()
			for step: int in 25:
				var theta := lead + TAU * 0.62 * float(step) / 24.0
				points.append(center + Vector2(cos(theta), sin(theta)) * radius + Vector2(0, 30.0 - 17.0 * ring))
			draw_polyline(points, Color(VIOLET if ring % 2 == 0 else SKY, 0.70 * power), 7.0 - 0.7 * ring, true)
			draw_polyline(points, Color(1, 1, 1, 0.35 * power), 2.0, true)
	for index: int in _traps.size():
		_draw_trap(_traps[index], index)
	var hit := (elapsed - stop_at()) / (total() - stop_at())
	if hit > 0.0:
		var shift := _layer_offset()
		for item: Dictionary in _pawns:
			PaintedFx.stamp(self, PaintedFx.DUST, (item["to"] as Vector2) + shift + Vector2(0, 4), Vector2(62, 18) * (0.7 + 0.6 * hit), Color(VIOLET, 0.9 * (1.0 - hit)))


func _draw_trap(trap: Dictionary, index: int) -> void:
	var shift := _layer_offset()
	var known: bool = trap["texture"] != null
	var from: Vector2 = (trap["from"] as Vector2) - shift if known else _local_center()
	var to: Vector2 = (trap["to"] as Vector2) - shift if known else _local_center()
	var at := whirl(from, to, index + _pawns.size(), _pawns.size() + _traps.size()) + shift
	var alpha := 1.0
	if not known:  # 정체를 모르는 함정: 어디서 떠서 어디로 갔는지는 알려 주지 않는다
		alpha = smoothstep(start_at() + 0.2, start_at() + 0.6, elapsed) * (1.0 - smoothstep(stop_at() - 0.7, stop_at() - 0.35, elapsed))
	else:
		alpha = smoothstep(0.0, 0.2, elapsed)
	if alpha <= 0.0:
		return
	draw_circle(at, 19.0, Color(INK, 0.85 * alpha))
	draw_arc(at, 19.0, 0.0, TAU, 28, Color(Color("d9b8ff"), alpha), 2.5, true)
	if known:
		draw_texture_rect(trap["texture"], Rect2(at - Vector2(14, 14), Vector2(28, 28)), false, Color(1, 1, 1, alpha))
	else:
		draw_string(FONT, at + Vector2(-6, 8), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, alpha))


## 역주행: 길을 따라 뒤쪽을 가리키는 화살이 물결처럼 지나간다.
func _draw_wave() -> void:
	var count := _track.size()
	if count < 2:
		return
	var head := (elapsed / stop_at()) * float(count + 8)
	for index: int in count:
		var gap := head - float(index)
		if gap < 0.0 or gap > 9.0:
			continue
		var at := _track[index]
		var way := at.direction_to(_track[(index + 1) % count])
		var alpha := sin(clampf(gap / 9.0, 0.0, 1.0) * PI)
		var side := way.orthogonal() * 12.0
		var tip := at + way * 13.0
		var chevron := PackedVector2Array([at - way * 5.0 + side, tip, at - way * 5.0 - side])
		draw_polyline(chevron, Color(INK, alpha), 11.0, true)
		draw_polyline(chevron, Color(Color("ff6b5e"), alpha), 6.0, true)


func _draw_banner() -> void:
	var leave_from := maxf(start_at(), 0.95) if kind != &"shuffle" else 1.0
	var enter := clampf(elapsed / 0.16, 0.0, 1.0)
	var alpha := enter * (1.0 - smoothstep(leave_from, leave_from + 0.22, elapsed))
	if alpha <= 0.0:
		return
	var px := 44
	var wide := FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var room := 470.0 if arrow == 0 else 390.0
	while px > 22 and wide > room:
		px -= 2
		wide = FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var wing := 0.0 if arrow == 0 else 58.0
	var box := Vector2(wide + 56.0 + wing * 2.0, 84.0)
	draw_set_transform(center, 0.0, Vector2.ONE * lerpf(1.35, 1.0, 1.0 - pow(1.0 - enter, 3.0)))
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(Color("241a2c"), 0.95 * alpha)
	plate.border_color = Color(tint, alpha)
	plate.set_border_width_all(4)
	plate.set_corner_radius_all(20)
	plate.shadow_color = Color(0, 0, 0, 0.35 * alpha)
	plate.shadow_size = 10
	draw_style_box(plate, Rect2(-box * 0.5, box))
	var baseline := Vector2(-wide * 0.5, (FONT.get_ascent(px) - FONT.get_descent(px)) * 0.5)
	draw_string_outline(FONT, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(INK, alpha))
	draw_string(FONT, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(tint.lightened(0.35), alpha))
	if arrow != 0:
		var run := fposmod(elapsed * 2.4, 1.0)
		for side: int in [-1, 1]:
			for n: int in 2:
				var x := side * (wide * 0.5 + 34.0) + (float(n) - 0.5) * 17.0 * arrow + run * 6.0 * arrow
				draw_polyline(PackedVector2Array([Vector2(x - 6.0 * arrow, -13), Vector2(x + 7.0 * arrow, 0), Vector2(x - 6.0 * arrow, 13)]), Color(tint, alpha * (0.55 + 0.45 * n)), 6.0, true)
	draw_set_transform(Vector2.ZERO)
