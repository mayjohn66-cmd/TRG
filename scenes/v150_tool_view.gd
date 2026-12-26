## 1.5.0 판정 도구 3종 결과 연출 (V1_5 3절): 육각 연필 · 인형뽑기 크레인 · 강태공 낚싯대.
## 1.4.0 도구 무대(V140ToolView)와 같은 계약·같은 부품 틀을 쓴다: begin(tool_id, result, power) → apply_time(t) → settled.
## 결정론적: 시각 t만으로 모습이 정해진다 (난수·Timer 없음). power(파워 게이지)는 연출 세기일 뿐 결과와 무관하다.
class_name V150ToolView
extends V140ToolView

const NEW_KINDS: Array[StringName] = [&"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING"]
## 종류별 결과 확정 시각 (settled)과 전체 길이.
const NEW_SETTLE_AT: Dictionary = {&"DICE_PENCIL": 1.35, &"DICE_CLAW": 2.62, &"DICE_FISHING": 1.95}
const NEW_TOTAL: Dictionary = {&"DICE_PENCIL": 1.95, &"DICE_CLAW": 3.15, &"DICE_FISHING": 2.75}

## 연필: 육각기둥 한 면의 너비(= 반지름)와 길이
const PENCIL_R := 0.46
const PENCIL_LEN := 3.7
## 마지막 한 면은 모서리에서 버티다가 넘어간다
const PENCIL_LAST_AT := 0.92
const PENCIL_STOP_AT := 1.28

## 인형뽑기: 가로 이동 → 하강 → 집기 → 올리기 → 출구로 → (놓침이면 그 직전에 풀림) → 떨어짐
const CLAW_ABOVE_AT := 0.55
const CLAW_DOWN_AT := 0.98
const CLAW_GRAB_AT := 1.16
const CLAW_UP_AT := 1.58
const CLAW_EXIT_AT := 2.20
const CLAW_SLIP_AT := 2.02
const CLAW_LAND_AT := 2.52
const CLAW_REST_Y := 2.72
const CLAW_EXIT_X := -1.18
const CLAW_FLOOR := 0.92
## 인형 자리 (소형 · 중형 · 대형)
const DOLL_X: Array[float] = [-0.36, 0.38, 1.18]
const DOLL_SCALE: Array[float] = [0.62, 0.84, 1.08]

## 낚싯대: 찌가 물에 닿는 시각 · 풍덩 가라앉는 시각 · 첨벙 튀어 오르는 시각
const CAST_LAND_AT := 0.42
const BITE_AT := 1.02
const LEAP_AT := 1.50
const WATER_Y := 0.34
const BOBBER_AT := Vector3(-0.62, WATER_Y, 0.42)
const FISH_LOOK: Dictionary = {
	&"minnow": [0.50, Color("9fc6d8"), Color("e6f2f5")], &"crucian": [0.78, Color("b07c3a"), Color("f0d7a0")],
	&"carp": [1.08, Color("e2572b"), Color("fff1dc")], &"golden": [1.18, Color("ffc42e"), Color("fff0a8")],
}

var _power := 0.6


static func supports(tool_id: StringName) -> bool:
	return NEW_KINDS.has(tool_id)


static func caption(tool_id: StringName, details: Dictionary, steps: int, _can_continue: bool = false) -> String:
	match tool_id:
		&"DICE_PENCIL": return ToolPencil.caption(details, steps)
		&"DICE_CLAW": return ToolClaw.caption(details, steps)
		&"DICE_FISHING": return ToolFishing.caption(details, steps)
	return ""


## 효과음 시각 [시각, 소리, dB, 높낮이]. 그림에서 일이 벌어지는 순간에만 난다.
static func sound_cues(tool_id: StringName, result: Dictionary) -> Array:
	var details: Dictionary = result.get("details", {})
	match tool_id:
		&"DICE_PENCIL":
			var plan: Array = []
			for at: float in [0.10, 0.22, 0.35, 0.50, 0.68, PENCIL_LAST_AT]:
				plan.append([at, &"pencil_roll", -7.0, 1.12 - at * 0.22])
			plan.append([PENCIL_STOP_AT, &"pencil_roll", -4.0, 0.82])
			plan.append([1.40, &"good" if bool(details.get("star", false)) else &"card_pick", -6.0])
			return plan
		&"DICE_CLAW":
			var plan: Array = [[0.02, &"claw_motor", -9.0], [CLAW_ABOVE_AT, &"claw_motor", -10.0, 0.9], [CLAW_DOWN_AT + 0.10, &"claw_grab", -6.0], [CLAW_UP_AT, &"claw_motor", -9.0]]
			if bool(details.get("success", false)):
				plan.append([CLAW_LAND_AT, &"claw_drop", -4.0])
				plan.append([NEW_SETTLE_AT[tool_id] + 0.05, &"good", -6.0])
			else:
				plan.append([CLAW_SLIP_AT, &"claw_slip", -4.0])
			return plan
		&"DICE_FISHING":
			var plan: Array = [[0.06, &"fish_cast", -8.0], [CAST_LAND_AT, &"fish_plop", -7.0], [BITE_AT, &"fish_plop", -3.0, 0.78], [BITE_AT + 0.08, &"fish_reel", -8.0], [LEAP_AT, &"fish_splash", -4.0]]
			plan.append([NEW_SETTLE_AT[tool_id], &"good" if bool(details.get("golden", false)) else (&"bad" if str(details.get("catch", "")) == "boot" else &"card_pick"), -6.0])
			return plan
	return []


func begin(tool_id: StringName, result: Dictionary, power: float = 0.6) -> void:
	_power = clampf(power, 0.0, 1.0)
	if _stage == null:
		_build_stage()
	for child: Node in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	_parts.clear()
	_sprays.clear()
	kind = tool_id
	_details = result.get("details", {})
	_steps = int(result.get("steps", 0))
	_continues = false
	total_time = float(NEW_TOTAL.get(kind, 1.5))
	_root.position = Vector3.ZERO
	var camera := _stage.get_camera_3d()
	match kind:
		&"DICE_PENCIL":
			_build_pencil()
		&"DICE_CLAW":
			camera.position = Vector3(1.1, 3.1, 7.0)
			camera.look_at(Vector3(0, 1.72, 0))
			camera.size = 4.3
			_build_claw()
		&"DICE_FISHING":
			camera.position = Vector3(0.6, 4.2, 7.0)
			camera.look_at(Vector3(0.05, 1.36, 0))
			camera.size = 4.3
			_build_fishing()
	apply_time(0.0)


func apply_time(t: float) -> void:
	settled = t >= float(NEW_SETTLE_AT.get(kind, 1.0))
	if _root == null or _parts.is_empty():
		return
	match kind:
		&"DICE_PENCIL": _apply_pencil(t)
		&"DICE_CLAW": _apply_claw(t)
		&"DICE_FISHING": _apply_fishing(t)


## 굴리기 전 쉬는 모습 (굴리기 버튼 위 소품·꺼내 놓은 낚싯대).
func show_rest(tool_id: StringName) -> void:
	match tool_id:
		&"DICE_PENCIL":
			begin(tool_id, {"details": {"face": ToolPencil.STAR_FACE}})
			apply_time(PENCIL_STOP_AT)
			(_parts["mark"] as Node3D).visible = false
		_: begin(tool_id, {"details": {"doll": ToolClaw.DEFAULT_DOLL, "catch": &"minnow"}})
	settled = false


## 납작한 별 테두리 (연필의 ★ 면).
static func _star(outer: float, inner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		var angle := TAU * i / 10.0 - PI / 2.0
		points.append(Vector2(cos(angle), sin(angle)) * (outer if i % 2 == 0 else inner))
	return points


## 별은 오목해서 prism 뚜껑(부채꼴)로는 어긋난다: 가운데 점에서 펼친 윗면 하나로 만든다.
static func _star_face(outer: float, inner: float) -> ArrayMesh:
	var vertices := PackedVector3Array([Vector3.ZERO])
	for point: Vector2 in _star(outer, inner):
		vertices.append(Vector3(point.x, 0, point.y))
	var indices := PackedInt32Array()
	for i: int in 10:
		indices.append_array([0, 1 + (i + 1) % 10, 1 + i])
	return GEO.mesh(vertices, indices)


func _shadow(parent: Node3D, extent: Vector2, at: Vector3) -> MeshInstance3D:
	var shadow := _part(parent, GEO.prism(GEO.rounded_outline(extent, minf(extent.x, extent.y) * 0.45), 0.01), Color(0.05, 0.08, 0.12, 0.30), at)
	(shadow.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.name = "GroundShadow"
	return shadow


# --- 육각 연필: 미끄러지지 않고 모서리를 넘으며 데굴데굴 구른다 ----------------------------------------------------

func _build_pencil() -> void:
	_parts["shadow"] = _shadow(_root, Vector2(PENCIL_LEN + 0.7, 0.95), Vector3(0.1, 0.0, 0))
	var pencil := Node3D.new()
	pencil.name = "HexPencil"
	_root.add_child(pencil)
	var roller := Node3D.new()
	roller.name = "Roller"
	pencil.add_child(roller)
	# 육각 단면: 0번 면이 위(+Y)를 본다. 옆으로 눕힌 기둥(축 = X).
	var hex := PackedVector2Array()
	for i: int in 6:
		var angle := deg_to_rad(30.0 + 60.0 * i)
		hex.append(Vector2(cos(angle), sin(angle)) * PENCIL_R)
	var lying := Vector3(0, 0, -PI / 2.0)
	var body := _part(roller, GEO.prism(hex, PENCIL_LEN), Color("ffcb2e"), Vector3.ZERO, lying)
	body.name = "PencilBody"
	(body.material_override as StandardMaterial3D).roughness = 0.38
	var tip := PENCIL_LEN * 0.5
	_part(roller, GEO.loft(hex, PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.34, 0.52)])), Color("f0c998"), Vector3(tip, 0, 0), lying).name = "WoodTip"
	_part(roller, GEO.loft(hex, PackedVector2Array([Vector2(0.34, 0.52), Vector2(0.04, 0.78)])), Color("353941"), Vector3(tip, 0, 0), lying).name = "Lead"
	var metal := _part(roller, _cyl(PENCIL_R * 0.94, PENCIL_R * 0.94, 0.34, 12), Color("ced4da"), Vector3(-tip - 0.15, 0, 0), lying)
	metal.name = "Ferrule"
	_part(roller, _cyl(PENCIL_R * 0.86, PENCIL_R * 0.90, 0.36, 12), Color("f28ba0"), Vector3(-tip - 0.48, 0, 0), lying).name = "Eraser"
	# 면마다 흰 판 위에 번호 (다섯 면) 또는 빨간 별 (한 면)
	var apothem := PENCIL_R * cos(PI / 6.0)
	for index: int in ToolPencil.STAR_FACE:
		var side := Node3D.new()
		side.name = "Face%d" % (index + 1)
		side.rotation.x = deg_to_rad(60.0 * index)
		roller.add_child(side)
		var plate := _part(side, GEO.prism(GEO.rounded_outline(Vector2(0.92, PENCIL_R * 0.90), 0.10, 2), 0.012), Color("fffaf0"), Vector3(0.1, apothem + 0.004, 0))
		(plate.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if index + 1 == ToolPencil.STAR_FACE:
			var star := _part(side, _star_face(0.22, 0.095), Color("e03131"), Vector3(0.1, apothem + 0.02, 0))
			star.name = "Star"
			(star.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			(star.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
			for edge: float in [-1.0, 1.0]:
				_part(side, GEO.prism(GEO.rounded_outline(Vector2(1.05, PENCIL_R * 0.62), 0.05, 1), 0.01), Color("e03131"), Vector3(0.1 + edge * 1.12, apothem + 0.004, 0))
		else:
			var number := Label3D.new()
			number.name = "Number"
			number.text = str(index + 1)
			number.font_size = 96
			number.pixel_size = 0.0042
			number.outline_size = 0
			number.modulate = Color("22304a")
			number.double_sided = false
			number.position = Vector3(0.1, apothem + 0.02, 0)
			number.rotation.x = -PI / 2.0
			side.add_child(number)
	# 정답 표시: 멈춘 뒤 채점하듯 빨간 동그라미가 그려진다 (별 면)
	var mark := Node3D.new()
	mark.name = "RedMark"
	_root.add_child(mark)
	for i: int in 20:
		var angle := TAU * i / 20.0 - PI * 0.6
		var dash := _part(mark, _box(Vector3(0.36, 0.03, 0.085)), Color("e03131"), Vector3(cos(angle) * 1.12, 0, sin(angle) * 0.92), Vector3(0, -atan2(cos(angle) * 0.92, -sin(angle) * 1.12), 0))
		(dash.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_parts["pencil"] = pencil
	_parts["roller"] = roller
	_parts["mark"] = mark
	_parts["face"] = clampi(int(_details.get("face", 1)), 1, ToolPencil.STAR_FACE)
	_parts["turns"] = 5 + int(round(_power * 2.0))


## 지금까지 넘어간 면 수 (정수 = 한 면이 바닥에 붙은 상태). 점점 느려지다 마지막 면에서 버틴 뒤 툭 넘어간다.
func _pencil_turns(t: float) -> float:
	var total := int(_parts["turns"])
	if t < PENCIL_LAST_AT:
		var u := clampf(t / PENCIL_LAST_AT, 0.0, 1.0)
		return (total - 1.0) * (1.0 - pow(1.0 - u, 1.7))
	var p := clampf(inverse_lerp(PENCIL_LAST_AT, PENCIL_STOP_AT, t), 0.0, 1.0)
	var rise := smoothstep(0.0, 0.62, p) * 0.5
	var fall := pow(clampf((p - 0.62) / 0.38, 0.0, 1.0), 2.0) * 0.5
	return total - 1.0 + rise + fall


func _apply_pencil(t: float) -> void:
	var total := int(_parts["turns"])
	var turned := _pencil_turns(t)
	# 모서리를 축으로 넘어가므로 중심은 호를 그린다 (정면에서 봐도 떠 있거나 파고들지 않는다)
	var done := floorf(turned)
	var phi := deg_to_rad(60.0 * (turned - done) - 30.0)
	var travelled := done * PENCIL_R + PENCIL_R * 0.5 + PENCIL_R * sin(phi)
	var height := PENCIL_R * cos(phi)
	var toss := maxf(0.0, 1.0 - t / 0.14)
	var z := total * PENCIL_R - travelled
	(_parts["pencil"] as Node3D).position = Vector3(0, height + toss * toss * 0.7, z)
	(_parts["pencil"] as Node3D).rotation.y = 0.12
	(_parts["roller"] as Node3D).rotation.x = -deg_to_rad(60.0 * (turned - total + int(_parts["face"]) - 1))
	(_parts["shadow"] as Node3D).position.z = z
	(_parts["shadow"] as Node3D).rotation.y = 0.12
	var star := bool(_details.get("star", false))
	var mark := _parts["mark"] as Node3D
	mark.visible = star and t >= PENCIL_STOP_AT
	mark.position = Vector3(0.1, PENCIL_R * 2.1, 0)
	var drawn := int(ceil(20.0 * clampf((t - PENCIL_STOP_AT) / 0.26, 0.0, 1.0)))
	for i: int in mark.get_child_count():
		(mark.get_child(i) as Node3D).visible = i < drawn
	# 거의 위에서 내려다본다: 윗면 하나만 정면으로 보여 어느 번호가 정답인지 헷갈리지 않는다
	var near := smoothstep(PENCIL_LAST_AT, PENCIL_STOP_AT + 0.05, t)
	var camera := _stage.get_camera_3d()
	var focus := Vector3(0, 0.3, lerpf(1.25, 0.05, near))
	camera.position = focus + Vector3(0, 8.0, 2.4)
	camera.look_at(focus)
	camera.size = lerpf(5.2, 3.9, near)


## 윗면 번호 (시험용): 지금 자세에서 가장 위를 보는 면.
func top_face() -> int:
	var best := 0
	var best_y := -INF
	for index: int in ToolPencil.STAR_FACE:
		var side := (_parts["roller"] as Node3D).get_node("Face%d" % (index + 1)) as Node3D
		var up := (side.global_basis * Vector3.UP).normalized().y
		if up > best_y:
			best_y = up
			best = index + 1
	return best


# --- 인형뽑기 크레인: 유리 상자 안 인형 셋, 레일을 따라 움직이는 세 발 집게 --------------------------------------

func _build_claw() -> void:
	_shadow(_root, Vector2(4.1, 2.5), Vector3(0, 0.0, 0.1))
	var case_color := Color("e8447f")
	var outline := GEO.rounded_outline(Vector2(3.7, 2.0), 0.16, 2)
	_part(_root, GEO.loft(outline, PackedVector2Array([Vector2(1.03, 0.0), Vector2(1.03, 0.10), Vector2(0.99, 0.16), Vector2(0.99, 0.80), Vector2(1.03, 0.84), Vector2(1.03, 0.92)])), case_color, Vector3.ZERO).name = "Cabinet"
	_part(_root, GEO.loft(outline, PackedVector2Array([Vector2(1.03, 0.0), Vector2(1.04, 0.08), Vector2(1.04, 0.34), Vector2(0.98, 0.44)])), case_color, Vector3(0, 3.06, 0)).name = "Canopy"
	_part(_root, _box(Vector3(2.5, 0.20, 0.05)), Color("ffe066"), Vector3(0, 3.28, 1.04)).name = "Marquee"
	for i: int in 7:
		var bulb := _part(_root, _ball(0.055, 6, 3), Color("fff9db"), Vector3(-1.05 + 0.35 * i, 3.28, 1.09))
		(bulb.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_part(_root, _box(Vector3(3.5, 2.16, 0.05)), Color("35246b"), Vector3(0, 1.98, -0.94)).name = "BackWall"
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.92, 0.92]:
			_part(_root, _box(Vector3(0.11, 2.18, 0.11)), Color("fff3f7"), Vector3(x * 1.77, 1.98, z))
	# 인형이 놓인 바닥과 왼쪽 출구 (어두운 구멍 + 앞면 배출함)
	_part(_root, _box(Vector3(2.62, 0.05, 1.72)), Color("8ce0d5"), Vector3(0.44, CLAW_FLOOR + 0.01, 0)).name = "PlushFloor"
	_part(_root, _box(Vector3(0.80, 0.03, 1.0)), Color("231a3d"), Vector3(CLAW_EXIT_X, CLAW_FLOOR + 0.005, 0.30)).name = "ExitHole"
	for x: float in [-0.44, 0.44]:
		_part(_root, _box(Vector3(0.06, 0.26, 1.06)), Color(0.85, 0.95, 1.0, 0.45), Vector3(CLAW_EXIT_X + x, CLAW_FLOOR + 0.13, 0.30))
	_part(_root, _box(Vector3(0.94, 0.62, 0.06)), Color("fff3f7"), Vector3(CLAW_EXIT_X, 0.44, 1.03)).name = "PrizeDoor"
	_part(_root, _box(Vector3(0.78, 0.46, 0.03)), Color("231a3d"), Vector3(CLAW_EXIT_X, 0.44, 1.065))
	# 조작판: 조이스틱과 단추 두 개
	_part(_root, _box(Vector3(1.5, 0.12, 0.34)), Color("ffd8e6"), Vector3(0.75, 0.78, 1.12), Vector3(0.35, 0, 0)).name = "ControlDeck"
	_part(_root, _cyl(0.03, 0.03, 0.26, 6), Color("ced4da"), Vector3(0.38, 0.96, 1.14))
	_part(_root, _ball(0.09, 8, 4), Color("e03131"), Vector3(0.38, 1.11, 1.14)).name = "Joystick"
	for i: int in 2:
		_part(_root, _cyl(0.085, 0.085, 0.06, 10), [Color("ffd43b"), Color("4dabf7")][i], Vector3(0.85 + 0.30 * i, 0.86, 1.13), Vector3(0.35, 0, 0))
	# 인형 셋
	var dolls: Array[Node3D] = []
	for index: int in 3:
		var doll := _doll(index)
		doll.name = "Doll%d" % index
		_root.add_child(doll)
		dolls.append(doll)
	_parts["dolls"] = dolls
	# 레일 · 이동 뭉치 · 줄 · 세 발 집게
	_part(_root, _box(Vector3(3.4, 0.07, 0.10)), Color("ced4da"), Vector3(0, 3.02, 0.0)).name = "Rail"
	var trolley := _part(_root, _box(Vector3(0.44, 0.15, 0.36)), Color("4c5a75"), Vector3(0, 2.94, 0))
	trolley.name = "Trolley"
	var cable := _part(_root, _cyl(0.022, 0.022, 1.0, 6), Color("e9ecef"), Vector3.ZERO)
	cable.name = "Cable"
	var claw := Node3D.new()
	claw.name = "Claw"
	_root.add_child(claw)
	_part(claw, _cyl(0.10, 0.17, 0.20, 10), Color("ffd43b"), Vector3(0, 0.0, 0)).name = "ClawHub"
	var prongs: Array[Node3D] = []
	for i: int in 3:
		var mount := Node3D.new()
		mount.rotation.y = TAU * i / 3.0 + PI / 6.0
		claw.add_child(mount)
		var hinge := Node3D.new()
		hinge.position = Vector3(0, -0.06, 0.12)
		mount.add_child(hinge)
		_part(hinge, _box(Vector3(0.075, 0.36, 0.06)), Color("ced4da"), Vector3(0, -0.13, 0.10), Vector3(-0.72, 0, 0))
		_part(hinge, _box(Vector3(0.07, 0.34, 0.055)), Color("ced4da"), Vector3(0, -0.38, 0.17), Vector3(0.34, 0, 0))
		prongs.append(hinge)
	# 유리는 마지막에 (안쪽을 가리지 않을 만큼 옅게)
	var glass := _part(_root, _box(Vector3(3.44, 2.12, 0.02)), Color(0.80, 0.93, 1.0, 0.10), Vector3(0, 1.98, 0.95))
	glass.name = "Glass"
	_part(_root, _box(Vector3(0.10, 1.9, 0.01)), Color(1, 1, 1, 0.26), Vector3(1.25, 1.98, 0.965), Vector3(0, 0, -0.32))
	_parts["trolley"] = trolley
	_parts["cable"] = cable
	_parts["claw"] = claw
	_parts["prongs"] = prongs
	_parts["doll"] = clampi(int(_details.get("doll", ToolClaw.DEFAULT_DOLL)), 0, 2)


## 인형: 0 소형 토끼 · 1 중형 곰 · 2 대형 황금 곰(왕관). 원점은 발바닥.
func _doll(index: int) -> Node3D:
	var doll := Node3D.new()
	var tone: Color = [Color("ffb3cf"), Color("a9744a"), Color("ffc62e")][index]
	var light: Color = [Color("fff0f5"), Color("f1d6b2"), Color("fff1b0")][index]
	var figure := Node3D.new()
	figure.scale = Vector3.ONE * DOLL_SCALE[index]
	doll.add_child(figure)
	var torso := _part(figure, _ball(0.30, 10, 5), tone, Vector3(0, 0.27, 0))
	torso.scale = Vector3(1.0, 0.95, 0.85)
	var belly := _part(figure, _ball(0.19, 8, 4), light, Vector3(0, 0.27, 0.13))
	belly.scale = Vector3(1, 1, 0.75)
	_part(figure, _ball(0.29, 12, 6), tone, Vector3(0, 0.72, 0)).name = "Head"
	var muzzle := _part(figure, _ball(0.12, 8, 4), light, Vector3(0, 0.66, 0.23))
	muzzle.scale = Vector3(1.15, 0.8, 0.7)
	_part(figure, _ball(0.04, 6, 3), Color("3b2a2a"), Vector3(0, 0.70, 0.32))
	for side: int in [-1, 1]:
		_part(figure, _ball(0.042, 6, 3), Color("2b2026"), Vector3(side * 0.12, 0.78, 0.255))
		_part(figure, _ball(0.11, 8, 4), tone, Vector3(side * 0.30, 0.34, 0.08)).scale = Vector3(0.9, 1.25, 0.9)
		_part(figure, _ball(0.12, 8, 4), tone, Vector3(side * 0.17, 0.10, 0.16)).scale = Vector3(0.95, 0.85, 1.15)
		if index == 0:
			var ear := _part(figure, _ball(0.10, 8, 4), tone, Vector3(side * 0.13, 1.10, 0), Vector3(0, 0, -side * 0.16))
			ear.scale = Vector3(0.75, 2.3, 0.55)
		else:
			_part(figure, _ball(0.11, 8, 4), tone, Vector3(side * 0.21, 0.95, 0)).scale = Vector3(1, 1, 0.6)
	if index == 2:
		_part(figure, _cyl(0.17, 0.14, 0.10, 8), Color("f08c00"), Vector3(0, 1.02, 0))
		for i: int in 5:
			var angle := TAU * i / 5.0 + PI / 2.0
			_part(figure, _cyl(0.0, 0.05, 0.13, 4), Color("f08c00"), Vector3(cos(angle) * 0.13, 1.12, sin(angle) * 0.13))
		for mesh: Node in figure.get_children():
			var skin := (mesh as MeshInstance3D).material_override as StandardMaterial3D
			skin.metallic = 0.25
			skin.roughness = 0.35
	elif index == 1:
		_part(figure, _box(Vector3(0.30, 0.09, 0.07)), Color("e03131"), Vector3(0, 0.48, 0.21))  # 나비넥타이
	return doll


## 인형 머리 위 (집게가 닿는 높이).
static func doll_top(index: int) -> float:
	return (1.30 if index == 0 else 1.04) * DOLL_SCALE[index]


## 화면에서 누를 자리: 인형 가운데 (무대 좌표).
static func doll_center(index: int) -> Vector3:
	return Vector3(DOLL_X[index], CLAW_FLOOR + 0.52 * DOLL_SCALE[index], 0.15)


func _apply_claw(t: float) -> void:
	var picked := int(_parts["doll"])
	var success := bool(_details.get("success", false))
	var target := DOLL_X[picked]
	var grab_y := CLAW_FLOOR + doll_top(picked) + 0.12
	# 집게의 가로·세로 위치
	var x := lerpf(CLAW_EXIT_X, target, smoothstep(0.0, CLAW_ABOVE_AT, t))
	x = lerpf(x, CLAW_EXIT_X, smoothstep(CLAW_UP_AT, CLAW_EXIT_AT, t))
	var y := lerpf(CLAW_REST_Y, grab_y, smoothstep(CLAW_ABOVE_AT, CLAW_DOWN_AT, t))
	y = lerpf(y, CLAW_REST_Y, smoothstep(CLAW_GRAB_AT, CLAW_UP_AT, t))
	# 집은 채 나를 때는 인형 무게로 살짝 흔들린다
	var carried := smoothstep(CLAW_UP_AT, CLAW_UP_AT + 0.1, t) * (1.0 - smoothstep(CLAW_EXIT_AT, CLAW_EXIT_AT + 0.25, t))
	var sway := sin((t - CLAW_UP_AT) * 15.0) * 0.07 * carried
	(_parts["trolley"] as Node3D).position.x = x
	var claw := _parts["claw"] as Node3D
	claw.position = Vector3(x + sway, y, 0.10)
	claw.rotation.z = sway
	var cable := _parts["cable"] as Node3D
	var top := Vector3(x, 2.90, 0.05)
	var hang := claw.position + Vector3(0, 0.08, 0)
	cable.position = (top + hang) * 0.5
	cable.scale.y = top.distance_to(hang)
	cable.rotation.z = sway * 0.6
	# 집게 벌림: 내려갈 때 벌리고, 잡으면 오므리고, 놓을 때(성공은 출구 위 · 놓침은 출구 직전) 다시 벌어진다
	var release := CLAW_EXIT_AT if success else CLAW_SLIP_AT
	var open := lerpf(0.10, 0.62, smoothstep(0.25, CLAW_ABOVE_AT, t))
	open = lerpf(open, 0.10 - 0.05 * DOLL_SCALE[picked], smoothstep(CLAW_DOWN_AT, CLAW_GRAB_AT, t))
	open = lerpf(open, 0.62, smoothstep(release, release + (0.10 if success else 0.05), t))
	for hinge: Node3D in _parts["prongs"]:
		hinge.rotation.x = -open
	# 인형들: 고른 인형만 움직인다
	var dolls: Array = _parts["dolls"]
	for index: int in 3:
		var doll := dolls[index] as Node3D
		doll.position = Vector3(DOLL_X[index], CLAW_FLOOR + 0.03, 0.10)
		doll.rotation = Vector3(0, -0.10, 0)
		doll.scale = Vector3.ONE
	var held := dolls[picked] as Node3D
	if t >= CLAW_GRAB_AT:
		var hanging := Vector3(claw.position.x, claw.position.y - 0.12 - doll_top(picked), 0.10)
		if t < release:
			held.position = hanging
			held.rotation.z = sway * 1.6
		else:
			var drop := t - release
			var from := Vector3(_claw_x_at(release), CLAW_REST_Y - 0.12 - doll_top(picked), 0.10)
			if success:
				# 출구로 톡 떨어져 앞면 배출함에 나온다
				var hidden_at := CLAW_LAND_AT - 0.06
				if t < hidden_at:
					held.position = Vector3(from.x, from.y - (from.y - CLAW_FLOOR + doll_top(picked)) * pow(drop / (hidden_at - release), 2.0), 0.28)
					var gone := smoothstep(CLAW_FLOOR + 0.02, CLAW_FLOOR - 0.5, held.position.y)
					held.scale = Vector3.ONE * maxf(1.0 - gone, 0.01)
				else:
					var out := smoothstep(hidden_at, CLAW_LAND_AT + 0.12, t)
					var hop := sin(out * PI) * 0.22
					var shown: float = [0.95, 0.82, 0.76][picked]
					held.position = Vector3(CLAW_EXIT_X, 0.16 + hop, lerpf(0.95, 1.30, out))
					held.scale = Vector3.ONE * shown * lerpf(0.5, 1.0, out)
					held.rotation.z = sin(t * 9.0) * 0.06 * (1.0 - smoothstep(CLAW_LAND_AT + 0.1, CLAW_LAND_AT + 0.6, t))
			else:
				# 출구 직전에 툭 풀려 바닥에 통 떨어진다
				var floor_y := CLAW_FLOOR + 0.03
				var fall := clampf(drop / 0.26, 0.0, 1.0)
				var bounce := 0.0
				if drop > 0.26:
					bounce = absf(sin((drop - 0.26) * 11.0)) * 0.16 * maxf(0.0, 1.0 - (drop - 0.26) / 0.42)
				held.position = Vector3(from.x + 0.24 * clampf(drop / 0.5, 0.0, 1.0), lerpf(from.y, floor_y, fall * fall) + bounce, 0.52)
				held.rotation.z = -0.9 * smoothstep(0.0, 0.42, drop)
	_root.position.x = _recoil(t, CLAW_LAND_AT, CLAW_LAND_AT + 0.18, 0.02) if success else 0.0


## 그 시각 집게의 가로 위치 (나르는 구간).
func _claw_x_at(t: float) -> float:
	return lerpf(DOLL_X[int(_parts["doll"])], CLAW_EXIT_X, smoothstep(CLAW_UP_AT, CLAW_EXIT_AT, t))


# --- 강태공 낚싯대: 돌 두른 연못, 마디마다 휘는 낚싯대, 찌와 낚인 것 --------------------------------------------

func _build_fishing() -> void:
	_shadow(_root, Vector2(4.4, 3.1), Vector3(0, 0.0, 0.15))
	var pond := PackedVector2Array()
	for i: int in 24:
		var angle := TAU * i / 24.0
		pond.append(Vector2(cos(angle) * 1.78, sin(angle) * 1.18 + 0.12))
	_part(_root, GEO.loft(pond, PackedVector2Array([Vector2(1.10, 0.0), Vector2(1.12, 0.10), Vector2(1.06, 0.26)])), Color("6fae52"), Vector3.ZERO).name = "Bank"
	var water := _part(_root, GEO.prism(pond, 0.04), Color("2f9fd0"), Vector3(0, WATER_Y - 0.06, 0))
	water.name = "Water"
	(water.material_override as StandardMaterial3D).roughness = 0.18
	var deep := _part(_root, GEO.prism(pond, 0.01), Color("5fc3e8"), Vector3(-0.1, WATER_Y - 0.035, 0.05))
	deep.scale = Vector3(0.70, 1, 0.62)
	for i: int in 14:
		var angle := TAU * i / 14.0 + 0.1
		var stone := _part(_root, _ball(0.21, 6, 3), [Color("adb0a6"), Color("8f948c"), Color("c3c2b3")][i % 3], Vector3(cos(angle) * 1.86, 0.24, sin(angle) * 1.25 + 0.12), Vector3(0, angle, 0))
		stone.scale = Vector3(1.15, 0.72 + 0.1 * (i % 2), 0.9)
		(stone.material_override as StandardMaterial3D).metallic = 0.0
	for pad: Array in [[Vector3(0.85, 0, 0.62), 0.26], [Vector3(1.15, 0, 0.28), 0.18], [Vector3(-1.10, 0, -0.42), 0.22]]:
		_part(_root, _cyl(pad[1], pad[1], 0.03, 9), Color("4c9b3f"), pad[0] + Vector3(0, WATER_Y - 0.01, 0))
	_part(_root, _ball(0.09, 6, 4), Color("ffa8c5"), Vector3(0.85, WATER_Y + 0.05, 0.62)).name = "Lotus"
	for i: int in 3:
		_part(_root, _cyl(0.0, 0.035, 0.75 - 0.12 * i, 4), Color("3f8f3a"), Vector3(-1.62 + 0.11 * i, 0.60, -0.62 - 0.06 * i), Vector3(0, 0, 0.10 - 0.09 * i))
	# 낚싯대: 손잡이 + 여섯 마디 (마디마다 조금씩 굽어 전체가 휜다)
	var rod := Node3D.new()
	rod.name = "Rod"
	rod.position = Vector3(1.72, 0.42, 0.10)
	_root.add_child(rod)
	_part(rod, _cyl(0.065, 0.075, 0.46, 8), Color("5b3a22"), Vector3(0, 0.12, 0)).name = "Grip"
	_part(rod, _cyl(0.12, 0.12, 0.11, 10), Color("ced4da"), Vector3(-0.10, 0.27, 0), Vector3(PI / 2.0, 0, 0)).name = "Reel"
	var joints: Array[Node3D] = []
	var parent: Node3D = rod
	const SEGMENT := 0.40
	for i: int in 6:
		var joint := Node3D.new()
		joint.position = Vector3(0, 0.34 if i == 0 else SEGMENT, 0)
		parent.add_child(joint)
		var thick := 0.045 - 0.006 * i
		_part(joint, _cyl(thick - 0.005, thick, SEGMENT, 6), Color("b98544") if i % 2 == 0 else Color("a06f35"), Vector3(0, SEGMENT * 0.5, 0))
		joints.append(joint)
		parent = joint
	var tip := Node3D.new()
	tip.name = "Tip"
	tip.position = Vector3(0, SEGMENT, 0)
	parent.add_child(tip)
	var line := _part(_root, _cyl(0.010, 0.010, 1.0, 4), Color("f8f9fa"), Vector3.ZERO)
	line.name = "Line"
	(line.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bobber := Node3D.new()
	bobber.name = "Bobber"
	_root.add_child(bobber)
	_part(bobber, _ball(0.115, 10, 5), Color("f8f9fa"), Vector3.ZERO)
	var cap := SphereMesh.new()
	cap.radius = 0.121
	cap.height = 0.121
	cap.is_hemisphere = true
	cap.radial_segments = 10
	cap.rings = 3
	_part(bobber, cap, Color("e03131"), Vector3.ZERO)
	_part(bobber, _cyl(0.018, 0.018, 0.16, 5), Color("ffd43b"), Vector3(0, 0.17, 0))
	# 물결 두 겹과 물방울
	var ripples: Array[MeshInstance3D] = []
	for i: int in 2:
		var ripple := _part(_root, GEO.annulus(0.30, Vector2.ZERO, Vector2(0.24, 0.24), 0.008, 18), Color(1, 1, 1, 0.7), BOBBER_AT + Vector3(0, 0.0, 0))
		(ripple.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ripples.append(ripple)
	for i: int in 9:
		var drop := _part(_root, _ball(0.055, 6, 3), Color("bfe9fb"), BOBBER_AT)
		(drop.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sprays.append(drop)
	var catch_id := StringName(str(_details.get("catch", "boot")))
	var caught := boot_model() if catch_id == &"boot" else fish_model(catch_id)
	caught.name = "Catch"
	_root.add_child(caught)
	var sparkles: Array[MeshInstance3D] = []
	if bool(_details.get("golden", false)):
		for i: int in 6:
			var sparkle := _part(_root, GEO.octahedron(0.09), Color("fff3a0"), Vector3.ZERO)
			(sparkle.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			sparkles.append(sparkle)
	_parts["sparkles"] = sparkles
	_parts["joints"] = joints
	_parts["rod"] = rod
	_parts["tip"] = tip
	_parts["line"] = line
	_parts["bobber"] = bobber
	_parts["ripples"] = ripples
	_parts["catch"] = caught


## 물고기 (머리가 +Y: 줄에 매달린 모습). 전리품 선반의 황금 물고기도 이 모델을 쓴다.
func fish_model(catch_id: StringName) -> Node3D:
	var look: Array = FISH_LOOK.get(catch_id, FISH_LOOK[&"minnow"])
	var fish := Node3D.new()
	var figure := Node3D.new()
	figure.scale = Vector3.ONE * float(look[0])
	fish.add_child(figure)
	var plump := 1.0 if catch_id != &"crucian" else 1.28
	var body := _part(figure, _ball(0.30, 12, 7), look[1], Vector3(0, -0.52, 0))
	body.scale = Vector3(0.95 * plump, 1.75, 0.62)
	body.name = "FishBody"
	var belly := _part(figure, _ball(0.26, 10, 5), look[2], Vector3(-0.07 * plump, -0.50, 0))
	belly.scale = Vector3(0.88 * plump, 1.62, 0.66)
	for side: int in [-1, 1]:
		_part(figure, GEO.prism(PackedVector2Array([Vector2(0, 0), Vector2(side * 0.34, 0.30), Vector2(side * 0.10, 0.34)]) if side > 0 else PackedVector2Array([Vector2(0, 0), Vector2(side * 0.10, 0.34), Vector2(side * 0.34, 0.30)]), 0.05), look[1].darkened(0.12), Vector3(0, -0.98, 0), Vector3(PI / 2.0, 0, 0)).name = "Tail"
		_part(figure, _ball(0.055, 8, 4), Color("ffffff"), Vector3(0.05, -0.20, side * 0.145))
		_part(figure, _ball(0.030, 6, 3), Color("20232b"), Vector3(0.05, -0.19, side * 0.185))
		_part(figure, GEO.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.20, 0.10), Vector2(0.14, 0.24)]), 0.03), look[1].lightened(0.18), Vector3(-0.04, -0.46, side * 0.20), Vector3(PI / 2.0, 0, 0))
	_part(figure, GEO.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.20, 0.14), Vector2(0.14, 0.40), Vector2(0, 0.52)]), 0.05), look[1].darkened(0.12), Vector3(0.20 * plump, -0.32, 0), Vector3(PI / 2.0, 0, 0)).name = "BackFin"
	if catch_id == &"carp":
		for spot: Vector3 in [Vector3(0.14, -0.40, 0.13), Vector3(0.10, -0.72, 0.13)]:
			_part(figure, _ball(0.10, 6, 3), Color("fff1dc"), spot).scale = Vector3(1.0, 1.3, 0.6)
	if catch_id == &"golden":
		for node: Node in figure.get_children():
			var skin := (node as MeshInstance3D).material_override as StandardMaterial3D
			if skin.albedo_color.s > 0.2:
				skin.metallic = 0.45
				skin.roughness = 0.25
				skin.emission_enabled = true
				skin.emission = Color("7a4a00")
	return fish


## 낡은 장화 (목이 위로 매달린다).
func boot_model() -> Node3D:
	var boot := Node3D.new()
	var leather := Color("7a5236")
	_part(boot, _cyl(0.23, 0.20, 0.62, 10), leather, Vector3(0, -0.36, 0)).name = "BootShaft"
	_part(boot, _cyl(0.255, 0.255, 0.09, 10), Color("9a6d49"), Vector3(0, -0.07, 0))
	_part(boot, _cyl(0.19, 0.19, 0.02, 10), Color("2d1d14"), Vector3(0, -0.02, 0))
	var toe := _part(boot, _ball(0.23, 10, 5), leather, Vector3(-0.22, -0.72, 0))
	toe.scale = Vector3(1.45, 0.75, 0.95)
	_part(boot, GEO.prism(GEO.rounded_outline(Vector2(0.86, 0.46), 0.18, 2), 0.08), Color("33251c"), Vector3(-0.15, -0.88, 0)).name = "BootSole"
	_part(boot, _box(Vector3(0.20, 0.17, 0.03)), Color("c9a06b"), Vector3(-0.05, -0.38, 0.20), Vector3(0, 0, 0.2)).name = "Patch"
	return boot


func _apply_fishing(t: float) -> void:
	var sunk := smoothstep(BITE_AT, BITE_AT + 0.10, t)
	var leap := clampf((t - LEAP_AT) / 0.40, 0.0, 1.0)
	# 낚싯대: 뒤로 젖혔다가 던지고, 물리면 활처럼 휘고, 낚아 올리면 다시 선다
	var back := smoothstep(0.0, 0.13, t) * (1.0 - smoothstep(0.13, 0.30, t))
	var pull := sunk * (1.0 - smoothstep(LEAP_AT, LEAP_AT + 0.22, t))
	var strain := pull * (0.75 + 0.25 * _power)
	var shiver := sin(t * 58.0) * 0.012 * pull * (0.5 + _power)
	var lean := 0.42 - back * 0.55 + smoothstep(0.13, 0.30, t) * 0.10
	lean = lerpf(lean, 0.16, pull)
	lean = lerpf(lean, 0.20, smoothstep(LEAP_AT, LEAP_AT + 0.22, t))
	(_parts["rod"] as Node3D).rotation = Vector3(0, 0, lean + shiver)
	var bend := 0.035 + strain * 0.27 - back * 0.07 + leap * 0.10
	var joints: Array = _parts["joints"]
	for i: int in joints.size():
		(joints[i] as Node3D).rotation.z = bend * (0.45 + 0.20 * i)
	var tip: Vector3 = _root.to_local((_parts["tip"] as Node3D).global_position)
	# 찌: 대 끝에 매달렸다가 날아가 물에 뜨고, 깔짝이다 풍덩 가라앉는다
	var bobber := _parts["bobber"] as Node3D
	var dangling := tip + Vector3(0, -0.55, 0.05)
	var fly := clampf((t - 0.14) / (CAST_LAND_AT - 0.14), 0.0, 1.0)
	var at := dangling
	if t >= CAST_LAND_AT:
		var nibble := 0.0
		for bite: float in [0.66, 0.84]:
			nibble += maxf(0.0, 1.0 - absf(t - bite) / 0.06) * 0.07
		at = BOBBER_AT + Vector3(0, sin(t * 7.0) * 0.012 - nibble - sunk * 0.55, 0)
	elif t > 0.14:
		at = dangling.lerp(BOBBER_AT, fly) + Vector3(0, sin(fly * PI) * 0.55, 0)
	# 낚인 것: 수면 아래에서 첨벙 튀어 올라 줄에 매달린다
	var caught := _parts["catch"] as Node3D
	var hold := Vector3(tip.x - 0.10, 2.30, 0.30)
	caught.visible = t >= LEAP_AT
	var jump := 1.0 - pow(1.0 - leap, 2.2)
	caught.position = (BOBBER_AT + Vector3(0, 0.25, 0)).lerp(hold, jump) + Vector3(0, sin(leap * PI) * 0.28, 0)
	var hung := maxf(0.0, t - LEAP_AT - 0.40)
	caught.rotation = Vector3(0, -0.35, sin(leap * PI) * 0.9 + sin(hung * 9.0) * 0.16 * exp(-hung * 2.2))
	caught.scale = Vector3.ONE * lerpf(0.55, 1.0, jump)
	bobber.visible = t < BITE_AT + 0.14 or t >= LEAP_AT
	bobber.position = at if t < LEAP_AT else caught.position + Vector3(0, 0.22, 0)
	_stretch_line(tip, bobber.position + Vector3(0, 0.20, 0) if bobber.visible else Vector3(BOBBER_AT.x, WATER_Y, BOBBER_AT.z))
	# 물결: 찌가 닿을 때와 풍덩·첨벙 때 퍼진다
	var ripples: Array = _parts["ripples"]
	for i: int in ripples.size():
		var ripple := ripples[i] as MeshInstance3D
		var start := CAST_LAND_AT
		if t >= LEAP_AT: start = LEAP_AT
		elif t >= BITE_AT: start = BITE_AT
		var age := (t - start - 0.10 * i) / 0.55
		ripple.visible = age > 0.0 and age < 1.0
		ripple.scale = Vector3(1, 1, 0.72) * (0.5 + 1.9 * clampf(age, 0.0, 1.0))
		(ripple.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - clampf(age, 0.0, 1.0))
	# 물방울: 풍덩(작게) · 첨벙(크게, 게이지가 셀수록 높이)
	var big := t >= LEAP_AT
	var since := t - (LEAP_AT if big else BITE_AT)
	for i: int in _sprays.size():
		var drop := _sprays[i]
		var angle := TAU * i / _sprays.size()
		var reach := (0.95 if big else 0.40) * (0.75 + 0.35 * (i % 3) * 0.5)
		var lift := (3.3 + _power * 0.9 if big else 1.9) * (0.8 + 0.13 * (i % 4))
		var height := lift * since - 5.6 * since * since
		drop.visible = since > 0.0 and height > 0.0
		drop.position = BOBBER_AT + Vector3(cos(angle) * reach * since * 1.5, height, sin(angle) * reach * since)
	for i: int in (_parts["sparkles"] as Array).size():
		var sparkle: MeshInstance3D = _parts["sparkles"][i]
		var angle := TAU * i / 6.0 + t * 1.6
		sparkle.visible = t >= LEAP_AT + 0.30
		sparkle.position = caught.position + Vector3(cos(angle) * 0.78, -0.55 + sin(angle * 2.0) * 0.45, sin(angle) * 0.45)
		sparkle.scale = Vector3.ONE * (0.55 + 0.55 * absf(sin(t * 6.0 + i)))


func _stretch_line(from: Vector3, to: Vector3) -> void:
	var line := _parts["line"] as Node3D
	var delta := to - from
	line.position = (from + to) * 0.5
	line.basis = Basis(Quaternion(Vector3.UP, delta.normalized())).scaled_local(Vector3(1, maxf(delta.length(), 0.01), 1)) if delta.length() > 0.01 else Basis.IDENTITY
