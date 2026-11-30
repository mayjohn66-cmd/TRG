## 1.4.0 판정 도구 4종 결과 연출 (V1_4 3절 · 9.2): 악어 룰렛 · 후쿠비키 · 탄산캔 · 노래방.
## 그림 파일 없이 코드로 만든 저폴리 3D (기본 도형 메시) 무대. 다른 도구 보기와 같은 계약: begin(result) → apply_time(t) → settled.
## 결정론적: 시각 t만으로 모습이 정해진다 (난수·Timer 없음). 정식 3D 모델(3D 아트 AI 납품) 전까지 쓴다.
class_name V140ToolView
extends Control

const SIZE := Vector2(420, 300)
const KINDS: Array[StringName] = [&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE"]
## 종류별 결과 확정 시각 (settled)과 전체 길이.
const SETTLE_AT: Dictionary = {&"DICE_CROC": 0.70, &"DICE_FUKUBIKI": 1.55, &"DICE_SODA": 1.05, &"DICE_KARAOKE": 1.70}
const TOTAL: Dictionary = {&"DICE_CROC": 1.30, &"DICE_FUKUBIKI": 2.10, &"DICE_SODA": 1.60, &"DICE_KARAOKE": 2.30}
## 악어: 이빨을 누르는 시각 · 콰직 시각
const PRESS_AT := 0.30
const SNAP_AT := 0.46
## 탄산캔: 흔들기가 끝나고 따거나 터지는 시각
const POP_AT := 0.80
## 후쿠비키: 구슬이 나오는 시각
const BALL_OUT_AT := 0.95
const BALL_COLORS: Dictionary = {&"white": Color("f8f9fa"), &"blue": Color("339af0"), &"red": Color("f03e3e"), &"gold": Color("fcc419"), &"rainbow": Color("cc5de8")}

var kind: StringName = &"DICE_CROC"
var settled := false
var total_time := 1.3
var _details: Dictionary = {}
var _steps := 0
var _continues := false
var _stage: SubViewport = null
var _root: Node3D = null
## 종류별 움직이는 부품
var _parts: Dictionary = {}
var _sprays: Array[MeshInstance3D] = []
var _score_label: Label3D = null


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func caption(tool_id: StringName, details: Dictionary, steps: int, can_continue: bool = false) -> String:
	match tool_id:
		&"DICE_CROC": return ToolCrocRoulette.caption(details, steps, can_continue)
		&"DICE_SODA": return ToolSodaShake.caption(details, steps, can_continue)
		&"DICE_KARAOKE": return ToolKaraoke.caption(details, steps)
		&"DICE_FUKUBIKI": return ToolFukubiki.caption(details, steps)
	return ""


## 효과음 시각 [시각, 소리, dB] (RollPresenter가 PresentationAudio 큐로 바꾼다).
static func sound_cues(tool_id: StringName, result: Dictionary) -> Array:
	var details: Dictionary = result.get("details", {})
	match tool_id:
		&"DICE_CROC":
			if bool(details.get("bitten", false)):
				return [[PRESS_AT, &"toy_click", -6.0], [SNAP_AT, &"bad", -3.0]]
			return [[PRESS_AT, &"toy_click", -6.0]] + ([[0.55, &"good", -6.0]] if not bool(result.get("can_continue", false)) else [])
		&"DICE_SODA":
			var cues: Array = []
			for k: int in maxi(1, int(details.get("shakes", 1))):
				cues.append([0.08 + 0.16 * (k % 4), &"yut_clack", -12.0])
			if bool(details.get("burst", false)):
				cues.append([POP_AT, &"bad", -3.0])
			elif not bool(result.get("can_continue", false)):
				cues.append([POP_AT, &"icecream_snap", -4.0])
			return cues
		&"DICE_FUKUBIKI":
			return [[0.2, &"yut_clack", -11.0], [0.5, &"yut_clack", -11.0], [BALL_OUT_AT, &"toy_click", -6.0], [1.4, &"good" if bool(details.get("jackpot", false)) else &"card_pick", -6.0]]
		&"DICE_KARAOKE":
			return [[0.15, &"ticket_rustle", -10.0], [1.55, &"good" if bool(details.get("perfect", false)) else &"card_pick", -6.0]]
	return []


func begin(tool_id: StringName, result: Dictionary) -> void:
	kind = tool_id
	_details = result.get("details", {})
	_steps = int(result.get("steps", 0))
	_continues = bool(result.get("can_continue", false))
	total_time = float(TOTAL.get(kind, 1.5))
	if _stage == null:
		_build_stage()
	for child: Node in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	_parts.clear()
	_sprays.clear()
	_score_label = null
	match kind:
		&"DICE_CROC": _build_croc()
		&"DICE_FUKUBIKI": _build_fukubiki()
		&"DICE_SODA": _build_soda()
		&"DICE_KARAOKE": _build_karaoke()
	apply_time(0.0)


func apply_time(t: float) -> void:
	settled = t >= float(SETTLE_AT.get(kind, 1.0))
	if _root == null:
		return
	match kind:
		&"DICE_CROC": _apply_croc(t)
		&"DICE_FUKUBIKI": _apply_fukubiki(t)
		&"DICE_SODA": _apply_soda(t)
		&"DICE_KARAOKE": _apply_karaoke(t)


# --- 무대 ---------------------------------------------------------------------

func _build_stage() -> void:
	var stage := SubViewport.new()
	stage.name = "V140ToolStage"
	stage.size = Vector2i(SIZE * 1.5)
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_2X
	stage.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(stage)
	_stage = stage
	var display := TextureRect.new()
	display.texture = stage.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.size = SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("e0ebf4")
	world.environment.ambient_light_energy = 0.6
	stage.add_child(world)
	for entry: Array in [[Vector3(-42, -30, 0), Color("fff0d7"), 0.95], [Vector3(-24, 137, 0), Color("bccbe8"), 0.45]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = entry[0]
		light.light_color = entry[1]
		light.light_energy = entry[2]
		stage.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 4.2
	camera.position = Vector3(0, 3.6, 7.0)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 1.4, 0))
	camera.current = true
	_root = Node3D.new()
	stage.add_child(_root)


func _mat(color: Color, rough: float = 0.6) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _part(parent: Node3D, mesh: Mesh, color: Color, at: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color)
	node.position = at
	node.rotation = rot
	parent.add_child(node)
	return node


static func _box(size_v: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size_v
	return mesh


static func _cyl(top: float, bottom: float, height: float, sides: int = 12) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return mesh


static func _ball(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	return mesh


static func _recoil(t: float, start: float, end: float, strength: float) -> float:
	var decay := 1.0 - clampf(inverse_lerp(start, end, t), 0.0, 1.0)
	return sin(maxf(t - start, 0.0) * 60.0) * strength * decay if t >= start else 0.0


# --- 악어 룰렛: 아래턱에 이빨 8개, 누른 이빨이 내려가고 함정이면 위턱이 콰직 ---------------------------------------

func _build_croc() -> void:
	var green := Color("2f9e44")
	var body := Node3D.new()
	_root.add_child(body)
	_part(body, _box(Vector3(3.0, 0.5, 1.9)), green, Vector3(0, 0.25, 0))  # 아래턱
	_part(body, _box(Vector3(2.7, 0.08, 1.6)), Color("ff8787"), Vector3(0, 0.52, 0))  # 입속
	var jaw := Node3D.new()  # 위턱 (뒤쪽 경첩으로 열리고 닫힌다)
	jaw.position = Vector3(0, 0.5, -0.9)
	body.add_child(jaw)
	_part(jaw, _box(Vector3(3.0, 0.45, 1.9)), green.darkened(0.08), Vector3(0, 0.22, 0.95))
	for side: int in [-1, 1]:
		_part(jaw, _ball(0.26), Color("f8f9fa"), Vector3(side * 0.7, 0.55, 0.3))
		_part(jaw, _ball(0.13), Color("1b1b1b"), Vector3(side * 0.7, 0.62, 0.5))
	_parts["jaw"] = jaw
	var pressed: Array = _details.get("teeth", [])
	var teeth: Array[MeshInstance3D] = []
	for index: int in ToolCrocRoulette.TEETH:
		var row: int = index / 4
		var column: int = index % 4
		var at := Vector3(-1.05 + column * 0.7, 0.68, -0.35 + row * 0.75)
		var color: Color = Color("fff9db")
		if pressed.has(index) and (pressed.back() != index or not bool(_details.get("bitten", false))):
			color = Color("8ce99a")  # 무사히 누른 이빨
		var tooth := _part(body, _cyl(0.06, 0.2, 0.36, 6), color, at)
		teeth.append(tooth)
	_parts["teeth"] = teeth
	_parts["last"] = int(pressed.back()) if not pressed.is_empty() else -1
	_parts["body"] = body


func _apply_croc(t: float) -> void:
	var jaw: Node3D = _parts["jaw"]
	var body: Node3D = _parts["body"]
	var bitten: bool = bool(_details.get("bitten", false))
	var last: int = int(_parts["last"])
	if last >= 0:
		var tooth: MeshInstance3D = (_parts["teeth"] as Array)[last]
		var press: float = smoothstep(PRESS_AT - 0.12, PRESS_AT, t)
		tooth.position.y = 0.68 - 0.16 * press
	var open: float = 0.75
	if bitten:
		open = lerpf(0.75, 0.0, smoothstep(SNAP_AT, SNAP_AT + 0.07, t))
	else:
		open = 0.75 + 0.05 * sin(t * 6.0)
	jaw.rotation.x = -open
	body.rotation.y = -0.35 + 0.08 * sin(t * 2.0)
	body.position.x = _recoil(t, SNAP_AT + 0.05, SNAP_AT + 0.45, 0.06) if bitten else 0.0


# --- 후쿠비키: 팔각 추첨기가 돌고 배출구에서 구슬 하나가 굴러 나온다 ---------------------------------------------

func _build_fukubiki() -> void:
	var stand := _part(_root, _box(Vector3(2.6, 0.2, 1.6)), Color("8b5a2b"), Vector3(0, 0.1, 0))
	stand.name = "Stand"
	for side: int in [-1, 1]:
		_part(_root, _box(Vector3(0.16, 1.4, 0.5)), Color("a0522d"), Vector3(side * 1.05, 0.9, 0))
	var drum := Node3D.new()
	drum.position = Vector3(0, 1.45, 0)
	_root.add_child(drum)
	_part(drum, _cyl(0.85, 0.85, 1.8, 8), Color("c92a2a"), Vector3.ZERO, Vector3(0, 0, PI / 2.0))
	_part(drum, _cyl(0.87, 0.87, 0.08, 8), Color("fcc419"), Vector3(0.92, 0, 0), Vector3(0, 0, PI / 2.0))
	_part(drum, _box(Vector3(0.1, 0.7, 0.1)), Color("495057"), Vector3(1.0, 0.35, 0))  # 손잡이
	_parts["drum"] = drum
	_part(_root, _box(Vector3(1.4, 0.06, 0.8)), Color("f1f3f5"), Vector3(0.3, 0.25, 0.75))  # 받침 쟁반
	var ball_id: StringName = StringName(_details.get("ball", &"white"))
	var ball := _part(_root, _ball(0.16), BALL_COLORS.get(ball_id, Color.WHITE), Vector3(0, 1.0, 0.6))
	_parts["ball"] = ball
	_parts["rainbow"] = ball_id == &"rainbow"


func _apply_fukubiki(t: float) -> void:
	var drum: Node3D = _parts["drum"]
	var turn: float = smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.8, 1.0, t))
	drum.rotation.x = -TAU * 1.6 * (t * 0.9 + 0.0) * turn - 0.4 * smoothstep(0.8, 1.0, t)
	var ball: MeshInstance3D = _parts["ball"]
	var out: float = clampf((t - BALL_OUT_AT) / 0.4, 0.0, 1.0)
	ball.visible = t >= BALL_OUT_AT
	ball.position = Vector3(lerpf(0.0, 0.5, out), 1.0 - 0.72 * (1.0 - pow(1.0 - out, 2.0)) + 0.12 * sin(out * PI), lerpf(0.6, 0.75, out))
	if bool(_parts["rainbow"]):
		(ball.material_override as StandardMaterial3D).albedo_color = Color.from_hsv(fmod(t * 1.4, 1.0), 0.65, 1.0)
		ball.scale = Vector3.ONE * (1.0 + 0.25 * smoothstep(1.3, 1.5, t))


# --- 탄산캔: 흔들흔들 → 딸깍 따면 거품 분수, 터지면 캔이 튀고 거품이 사방으로 --------------------------------------

func _build_soda() -> void:
	var can := Node3D.new()
	can.position = Vector3(0, 0.0, 0)
	_root.add_child(can)
	_part(can, _cyl(0.55, 0.55, 1.8, 14), Color("1c7ed6"), Vector3(0, 0.9, 0))
	_part(can, _cyl(0.56, 0.56, 0.35, 14), Color("f8f9fa"), Vector3(0, 1.05, 0))  # 띠
	_part(can, _cyl(0.5, 0.55, 0.08, 14), Color("ced4da"), Vector3(0, 1.84, 0))
	var tab := _part(can, _box(Vector3(0.28, 0.03, 0.14)), Color("adb5bd"), Vector3(0, 1.9, 0.1))
	_parts["can"] = can
	_parts["tab"] = tab
	var count: int = 16 if bool(_details.get("burst", false)) else 10
	for index: int in count:
		_sprays.append(_part(_root, _ball(0.09 + 0.03 * (index % 3)), Color(1, 1, 1, 0.85), Vector3(0, 1.9, 0)))


func _apply_soda(t: float) -> void:
	var can: Node3D = _parts["can"]
	var burst: bool = bool(_details.get("burst", false))
	var opened: bool = not burst and not _continues
	var shake: float = 1.0 - smoothstep(POP_AT - 0.1, POP_AT, t)
	can.rotation.z = sin(t * 34.0) * 0.28 * shake
	can.position.x = sin(t * 34.0) * 0.12 * shake
	var tab: MeshInstance3D = _parts["tab"]
	tab.rotation.x = -1.2 * smoothstep(POP_AT - 0.05, POP_AT + 0.05, t) if opened else 0.0
	if burst:
		var fly: float = clampf((t - POP_AT) / 0.6, 0.0, 1.0)
		can.position.y = 1.2 * sin(fly * PI) if t >= POP_AT else 0.0
		can.rotation.x = -2.2 * fly
	for index: int in _sprays.size():
		var drop: MeshInstance3D = _sprays[index]
		drop.visible = (opened or burst) and t >= POP_AT
		if not drop.visible:
			continue
		var k: float = clampf((t - POP_AT - index * 0.015) / 0.55, 0.0, 1.0)
		var angle: float = index * TAU / _sprays.size()
		var spread: float = (1.6 if burst else 0.45) * k
		drop.position = Vector3(cos(angle) * spread, 1.9 + (2.0 if burst else 1.3) * sin(k * PI * 0.8) - 0.4 * k * k, sin(angle) * spread * 0.6)
		drop.scale = Vector3.ONE * (1.0 - 0.6 * k)


# --- 노래방: 모니터의 점수가 0부터 올라가 멈추고, 100점이면 번쩍 ------------------------------------------------

func _build_karaoke() -> void:
	_part(_root, _box(Vector3(3.2, 2.0, 0.3)), Color("212529"), Vector3(0, 1.6, -0.3))
	var screen := _part(_root, _box(Vector3(2.9, 1.7, 0.05)), Color("3b1f6b"), Vector3(0, 1.6, -0.12))
	_parts["screen"] = screen
	var label := Label3D.new()
	label.text = "0"
	label.font_size = 160
	label.outline_size = 24
	label.modulate = Color("ffe066")
	label.position = Vector3(0, 1.62, -0.05)
	label.pixel_size = 0.006
	_root.add_child(label)
	_score_label = label
	var mic := Node3D.new()
	mic.position = Vector3(1.55, 0.2, 0.7)
	_root.add_child(mic)
	_part(mic, _cyl(0.08, 0.1, 0.9, 8), Color("495057"), Vector3(0, 0.45, 0))
	_part(mic, _ball(0.2), Color("adb5bd"), Vector3(0, 1.0, 0))
	_parts["mic"] = mic


func _apply_karaoke(t: float) -> void:
	var score: int = int(_details.get("score", 0))
	var count: float = smoothstep(0.2, 1.5, t)
	var shown: int = int(round(lerpf(0.0, float(score), count)))
	if t < 1.5:
		shown = mini(shown + int(abs(sin(t * 47.0)) * 9.0), 99)  # 숫자가 굴러가는 느낌 (확정 전에는 100이 먼저 보이지 않는다)
	_score_label.text = str(score if t >= 1.5 else shown)
	var perfect: bool = bool(_details.get("perfect", false))
	var flash: float = smoothstep(1.5, 1.6, t) * (1.0 - smoothstep(1.9, 2.2, t))
	(_parts["screen"] as MeshInstance3D).material_override.albedo_color = Color("3b1f6b").lerp(Color("fcc419") if perfect else Color("5f3dc4"), flash)
	(_parts["mic"] as Node3D).rotation.z = 0.12 * sin(t * 9.0)
