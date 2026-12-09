## Success-only trophies: lit 3D props, printed ink stamps, and (HANDOFF-094 v02) 2D shelf trophies.
## v02 전리품 선반: 도구마다 현실 물건(탄피·막대·오미쿠지·복권·빈 캔·구슬·캡슐·이빨·칼·도장)이 왼쪽에 쌓인다.
## Existing 3D tool props are reused on one shared viewport; other marks stay 2D.
class_name RollSuccessDisplay
extends Control

const STACK_TOOLS: Array[StringName] = [&"DICE_MAHJONG",&"DICE_BLACKJACK"]
const STAMPS := {&"LIFE_ROULETTE":"star",&"DICE_TAROT":"moon",&"DICE_YACHT":"thumb"}
## v02 전리품: 도구 → [스프라이트 이름, 쌓는 방식]
## drop 떨어져 쌓임(피라미드) · stack 막대 차곡차곡 · hang 끈에 매달기 · slap 복권 착! 겹치기 · roll 받침 위로 굴러옴 · stamp 도장 쾅!
const TROPHIES := {
	&"REVOLVER": ["casing", "drop"], &"DICE_ICECREAM": ["icecream_stick", "stack"], &"DICE_OMIKUJI": ["omikuji", "hang"],
	&"DICE_SCRATCH": ["scratch_ticket", "slap"], &"DICE_SODA": ["soda_can", "drop"], &"DICE_FUKUBIKI": ["rainbow_ball", "roll"],
	&"DICE_CAPSULE": ["capsule_shell", "roll"], &"DICE_CROC": ["croc_tooth", "stamp"], &"DICE_PIRATE": ["pirate_sword", "stamp"],
	&"DICE_KARAOKE": ["karaoke_100", "stamp"], &"CHINCHIRO": ["red_six", "stamp"], &"DICE_DARTS": ["bullseye", "stamp"],
}
## 칸을 더해 가며 계속 도전하는 도구: 안전하게 넘긴 시도(스스로 멈춘 확정 제외)가 성공이다.
const SUM_TOOLS: Array[StringName] = [&"REVOLVER",&"DICE_SODA",&"DICE_CROC",&"DICE_PIRATE"]
const TOOLS: Array[StringName] = [&"REVOLVER",&"LIFE_ROULETTE",&"DICE_MAHJONG",&"DICE_TAROT",&"DICE_YACHT",&"DICE_BLACKJACK",&"DICE_DARTS",
	&"DICE_ICECREAM",&"DICE_OMIKUJI",&"DICE_SCRATCH",&"DICE_SODA",&"DICE_FUKUBIKI",&"DICE_CAPSULE",&"DICE_CROC",&"DICE_PIRATE",&"DICE_KARAOKE",&"CHINCHIRO"]
const ART_DIR := "res://assets/ui/trickcal/roll_success_v02/%s.webp"
const PAINTED_DIR := "res://assets/ui/trickcal/roll_success_v03/%s.webp"
const PAINTED := ["casing", "icecream_stick", "omikuji", "scratch_ticket", "soda_can", "rainbow_ball", "capsule_shell"]
const MAX_SHOWN := 6
const SETTLE := 0.30  # v02 전리품 정착 시간 (이후 _process 정지)
var tool_id: StringName = &""
var count: int = 0
var _vp: SubViewport
var _view: TextureRect
var _pile: Node3D
var _props: Array[Node3D] = []
var _stamps: Array[TextureRect] = []
var _age: float = 1.0
var _latest: int = -1
var _rest: Vector3
var _rotation: Vector3
var _stamp_rest: Vector2
var _stamp_turn: float = 0.0
var _rope: Line2D
var _tray: Panel
var _shelf_models: Array[Node3D] = []
var _shelf_camera: Camera3D
var _ticket_print: SubViewport
const WORLD_PER_PIXEL := 0.01

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(180,102)
	resized.connect(_layout)
	set_process(false)

static func supports(tool: StringName) -> bool:
	return tool in TOOLS

## 글자판 없이 그림(도장·전리품)만 보이는 도구 (3D 소품을 쌓는 마작·블랙잭 제외).
static func is_ink_stamp(tool: StringName) -> bool:
	return STAMPS.has(tool) or TROPHIES.has(tool)

static func trophy_of(tool: StringName) -> String:
	return str((TROPHIES.get(tool, ["", ""]) as Array)[0])

static func trophy_path(tool: StringName) -> String:
	var item := trophy_of(tool)
	return (PAINTED_DIR if item in PAINTED else ART_DIR) % item

static func shelf_mode(tool: StringName) -> String:
	return str((TROPHIES.get(tool, ["", "stamp"]) as Array)[1]) if TROPHIES.has(tool) else "stamp"

func clear() -> void:
	count = 0
	_latest = -1
	_age = 1.0
	_props.clear()
	_stamps.clear()
	_shelf_models.clear()
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_vp = null
	_view = null
	_pile = null
	_rope = null
	_tray = null
	_shelf_camera = null
	_ticket_print = null
	set_process(false)
	hide()

func configure(tool: StringName) -> void:
	if tool_id == tool: return
	clear()
	tool_id = tool
	custom_minimum_size = Vector2(246,166) if tool == &"DICE_DARTS" else (Vector2(210,146) if is_ink_stamp(tool) else Vector2(180,102))

func _mode() -> String:
	return shelf_mode(tool_id)

func _settle_time() -> float:
	if tool_id in STACK_TOOLS: return 0.56
	return SETTLE if TROPHIES.has(tool_id) else 0.56

func set_count(total: int, animate: bool = false) -> void:
	total = maxi(0,total)
	if total == count: return
	var previous := count
	count = total
	if tool_id in STACK_TOOLS:
		if _vp == null: _build_world()
		for prop: Node3D in _props:
			_pile.remove_child(prop)
			prop.queue_free()
		_props.clear()
		for i: int in mini(count,MAX_SHOWN):
			var prop := _make_prop()
			_pile.add_child(prop)
			prop.position = _target(i)
			prop.rotation = _target_rotation(i)
			_props.append(prop)
		_latest = _props.size()-1
		if _latest >= 0:
			_rest = _props[_latest].position
			_rotation = _props[_latest].rotation
	else:
		var use_models := tool_id in RollTrophyModels.TOOLS
		if use_models and _vp == null: _build_shelf_world()
		# Preserve settled sprites when another success arrives.
		while _stamps.size() > mini(count, MAX_SHOWN):
			var old: TextureRect = _stamps.pop_back()
			remove_child(old)
			old.queue_free()
			if use_models:
				var old_model: Node3D = _shelf_models.pop_back()
				_pile.remove_child(old_model)
				old_model.queue_free()
		_build_fixtures()
		var tex: Texture2D = null if use_models else (load(trophy_path(tool_id)) if TROPHIES.has(tool_id) else load("res://assets/ui/trickcal/roll_success_v01/%s.webp" % STAMPS.get(tool_id,"star")))
		for i: int in range(_stamps.size(), mini(count,MAX_SHOWN)):
			var mark := TextureRect.new()
			mark.texture = tex
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not use_models:
				var ink := ShaderMaterial.new()
				ink.shader = preload("res://scenes/roll_stamp_outline.gdshader")
				ink.set_shader_parameter("ink_grain", 0.0)
				if trophy_of(tool_id) in PAINTED:
					ink.set_shader_parameter("outline_px", 0.65)
					ink.set_shader_parameter("outline_color", Color("3b2a1e"))
				mark.material = ink
			if tool_id == &"DICE_ICECREAM":
				var burn := Label.new()
				burn.name = "BurnedLabel"
				burn.text = L10n.t("한번 더!")
				burn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				burn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				burn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				burn.add_theme_font_size_override("font_size", 6)
				burn.add_theme_color_override("font_color", Color("704426"))
				mark.add_child(burn)
			mark.name = ("%s%d" % [trophy_of(tool_id).to_pascal_case(), i + 1]) if TROPHIES.has(tool_id) else ("Stamp%d" % (i + 1))
			if tool_id == &"DICE_DARTS":
				mark.name = "BullseyeStamp%d" % (i + 1)
			add_child(mark)
			_stamps.append(mark)
			if use_models:
				var prop := RollTrophyModels.make(tool_id, _ticket_print.get_texture() if _ticket_print != null else null)
				_pile.add_child(prop)
				_shelf_models.append(prop)
		_latest = _stamps.size()-1
	_layout()
	_age = 0.0 if animate and total > previous else 1.0
	show()
	_pose()
	_sync_shelf_models()
	set_process(_age < _settle_time())
	_update_viewport()

## 끈(오미쿠지)·목제 받침(구슬·캡슐) 같은 선반 고정물은 첫 전리품과 함께 한 번만 만든다.
func _build_fixtures() -> void:
	if _mode() == "hang" and _rope == null:
		_rope = Line2D.new()
		_rope.name = "ShrineRope"
		_rope.width = 5.0
		_rope.default_color = Color.WHITE
		_rope.texture = load(PAINTED_DIR % "rope")
		_rope.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		_rope.joint_mode = Line2D.LINE_JOINT_ROUND
		_rope.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_rope.end_cap_mode = Line2D.LINE_CAP_ROUND
		add_child(_rope)
		move_child(_rope, 0)
	if _mode() == "roll" and _tray == null:
		_tray = Panel.new()
		_tray.name = "WoodTray"
		_tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var wood := StyleBoxTexture.new()
		wood.texture = load(PAINTED_DIR % "tray")
		_tray.add_theme_stylebox_override("panel", wood)
		add_child(_tray)
		move_child(_tray, 0)

## i번째(0부터) 전리품의 정착 위치·크기·기울기.
func _slot(i: int) -> Dictionary:
	var mode := _mode()
	match mode:
		"drop":
			# 바닥에 3·2·1 피라미드로 쌓인다
			# 탄피는 눕혀 쌓으니 낮고 촘촘하게, 캔은 세워 쌓는다
			var casing := tool_id == &"REVOLVER"
			var edge := 70.0 if casing else 58.0
			var rise := 17.0 if casing else 40.0
			var row: int = 0 if i < 3 else (1 if i < 5 else 2)
			var col: int = i - int([0, 3, 5][row])
			var in_row: int = int([3, 2, 1][row])
			var x: float = size.x * 0.5 + (col - (in_row - 1) * 0.5) * (62.0 if casing else 60.0) - edge * 0.5
			var y := size.y - edge - (14.0 if casing else 2.0) - row * rise
			return {"pos": Vector2(x, y), "edge": edge, "turn": deg_to_rad([-6.0, 5.0, -3.0, 7.0, -5.0, 4.0][i % 6])}
		"stack":
			var edge := 112.0
			return {"pos": Vector2(size.x * 0.5 - edge * 0.5 + (6.0 if i % 2 else -6.0), size.y - edge * 0.5 - 22.0 - i * 15.0), "edge": edge, "turn": deg_to_rad(-4.0 if i % 2 else 3.0)}
		"slap":
			var edge := 104.0
			var step := (size.x - edge - 8.0) / 5.0
			return {"pos": Vector2(4.0 + i * step, size.y * 0.5 - edge * 0.5 + (6.0 if i % 2 else -6.0)), "edge": edge, "turn": deg_to_rad(-9.0 if i % 2 == 0 else 7.0)}
		"roll":
			var edge := 56.0
			var row: int = 0 if i < 3 else 1
			var col: int = i % 3
			# 받침 위 한 줄 3개, 그 위 줄은 사이사이에 얹힌다 (구슬·캡슐 더미)
			var x: float = size.x * 0.5 + (col - 1) * 58.0 - edge * 0.5 + row * 14.0
			var y := size.y - edge - 22.0 - row * (16.0 if tool_id == &"DICE_CAPSULE" else 30.0)
			return {"pos": Vector2(x, y), "edge": edge, "turn": 0.0}
		"hang":
			var edge := 70.0
			var pitch := (size.x - edge) / maxf(5.0, 1.0)
			return {"pos": Vector2(i * pitch, _rope_y(i * pitch + edge * 0.5) - edge * 0.12), "edge": edge, "turn": 0.0}
	# stamp: 기존 별·초승달·엄지척과 같은 3×2 격자
	var stamp_edge := 74.0 if tool_id == &"DICE_DARTS" else 62.0
	var pitch := 81.0 if tool_id == &"DICE_DARTS" else 69.0
	return {"pos": Vector2((size.x-(pitch*2.0+stamp_edge))*0.5+(i%3)*pitch, 7.0+(i/3)*(80.0 if tool_id == &"DICE_DARTS" else 69.0)),
		"edge": stamp_edge, "turn": deg_to_rad(-8.0 if i%2==0 else 6.0)}

## Shared curve keeps the paper knots on the rope after resizing.
func _rope_y(x: float) -> float:
	var t := clampf((x - 6.0) / maxf(size.x - 12.0, 1.0), 0.0, 1.0)
	return 16.0 + 8.0 * (1.0 - absf(t * 2.0 - 1.0))

func _layout() -> void:
	if _view != null: _view.size = size
	if _shelf_camera != null:
		_vp.size = Vector2i(size * 3.0)
		_shelf_camera.size = size.y * WORLD_PER_PIXEL
	if _rope != null:
		_rope.points = PackedVector2Array([Vector2(6, 16), Vector2(size.x * 0.5, 24), Vector2(size.x - 6, 16)])
	if _tray != null:
		_tray.position = Vector2(10, size.y - 30)
		_tray.size = Vector2(size.x - 20, 22)
	for i: int in _stamps.size():
		var mark := _stamps[i]
		var slot := _slot(i)
		var edge: float = slot["edge"]
		mark.size = Vector2(edge,edge)
		var burn := mark.get_node_or_null("BurnedLabel") as Label
		if burn != null:
			burn.position = Vector2(edge * 0.2, edge * 0.5 - 6.0)
			burn.size = Vector2(edge * 0.6, 12.0)
		if mark.material is ShaderMaterial:
			(mark.material as ShaderMaterial).set_shader_parameter("draw_size", mark.size)
		# 매달린 오미쿠지는 매듭(위 가운데)을 축으로 흔들린다
		mark.pivot_offset = Vector2(edge * 0.5, edge * 0.12) if _mode() == "hang" else mark.size*0.5
		mark.position = slot["pos"]
		mark.rotation = slot["turn"]
		mark.scale = Vector2.ONE
		mark.modulate.a = 1.0
	if _latest >= 0 and _latest < _stamps.size():
		_stamp_rest = _stamps[_latest].position
		_stamp_turn = _stamps[_latest].rotation
	_sync_shelf_models()
	if _vp != null: _update_viewport()

func _process(delta: float) -> void:
	_age += delta
	_pose()
	_sync_shelf_models()
	if _age >= _settle_time(): set_process(false)
	_update_viewport()

func _pose() -> void:
	if _latest < 0: return
	if tool_id in STACK_TOOLS and _latest < _props.size():
		var p := clampf(_age/0.42,0.0,1.0)
		var lift := 1.55*pow(1.0-p/0.72,2.0) if p<0.72 else sin((p-0.72)/0.28*PI)*0.12
		_props[_latest].position = _rest+Vector3(0,lift,0)
		_props[_latest].rotation = _rotation+Vector3(0,0,(1.0-p)*0.28)
		return
	if _latest >= _stamps.size(): return
	var mark := _stamps[_latest]
	if not TROPHIES.has(tool_id) or _mode() == "stamp":
		# 도장 쾅!: 크게 → 눌림 → 제자리, 짧은 떨림
		var p := clampf(_age/0.14,0.0,1.0)
		var settle := clampf((_age-0.14)/0.15,0.0,1.0)
		var zoom := lerpf(1.8,0.9,p*p) if _age<0.14 else lerpf(0.9,1.0,1.0-pow(1.0-settle,2.0))
		mark.scale = Vector2.ONE*zoom
		mark.modulate.a = clampf(_age/0.06,0.0,1.0)
		var shock := sin(settle*PI*3.0)*(1.0-settle)*2.0 if _age>=0.14 else 0.0
		mark.position = _stamp_rest+Vector2(shock,0)
		return
	var t := clampf(_age / SETTLE, 0.0, 1.0)
	mark.modulate.a = clampf(_age / 0.05, 0.0, 1.0)
	mark.scale = Vector2.ONE
	match _mode():
		"drop":
			# 포물선 낙하(쨍그랑·깡!) + 짧은 바운스
			var fall := 0.7
			var offset: Vector2
			if t < fall:
				var f := t / fall
				offset = Vector2(lerpf(-26.0, 0.0, f), -96.0 * (1.0 - f * f))
			else:
				var b := (t - fall) / (1.0 - fall)
				offset = Vector2(0, -sin(b * PI) * 9.0 * (1.0 - b))
			mark.position = _stamp_rest + offset
			mark.rotation = _stamp_turn + (1.0 - t) * (1.6 if tool_id == &"REVOLVER" else 0.32)
		"stack":
			mark.position = _stamp_rest + Vector2(0, -60.0 * pow(1.0 - t, 2.0))
			mark.rotation = _stamp_turn + (1.0 - t) * 0.25
		"slap":
			var k := 1.0 - pow(1.0 - t, 3.0)
			mark.scale = Vector2.ONE * lerpf(1.45, 1.0, k)
			mark.position = _stamp_rest + Vector2(0, -18.0 * (1.0 - k))
			mark.rotation = _stamp_turn * k
		"roll":
			var k := 1.0 - pow(1.0 - t, 2.0)
			mark.position = _stamp_rest + Vector2(-110.0 * (1.0 - k), 0)
			mark.rotation = (-TAU if tool_id == &"DICE_FUKUBIKI" else -0.65) * (1.0 - k)
			if tool_id == &"DICE_CAPSULE":
				mark.position.y -= sin(t * PI * 2.0) * 5.0 * (1.0 - t)
		"hang":
			var drop := clampf(t / 0.3, 0.0, 1.0)
			var swing := clampf((t - 0.3) / 0.7, 0.0, 1.0)
			mark.position = _stamp_rest + Vector2(0, -24.0 * (1.0 - drop))
			mark.rotation = sin(swing * PI * 3.0) * 0.32 * (1.0 - swing)
	if t >= 1.0:
		mark.position = _stamp_rest
		mark.rotation = _stamp_turn
		mark.scale = Vector2.ONE

func _update_viewport() -> void:
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_processing() else SubViewport.UPDATE_ONCE
		if not is_processing(): _freeze_after_draw(_vp)

## Keep the final frame, then explicitly disable the render target as well.
func _freeze_after_draw(view: SubViewport) -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(view): return
	if view == _ticket_print or (view == _vp and not is_processing()):
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED

## 2D motion anchors drive actual 3D transforms in a shared camera plane.
func _sync_shelf_models() -> void:
	for i: int in _shelf_models.size():
		var mark := _stamps[i]
		var model := _shelf_models[i]
		var center := mark.position + mark.size * 0.5
		model.position = Vector3((center.x-size.x*0.5)*WORLD_PER_PIXEL, (size.y*0.5-center.y)*WORLD_PER_PIXEL, i*0.035)
		model.rotation = Vector3(0, sin(_age*PI/SETTLE)*0.12 if i == _latest and _age < SETTLE else 0.0, -mark.rotation)
		model.scale = Vector3.ONE * mark.size.x * 0.88 * WORLD_PER_PIXEL * mark.scale.x
		model.visible = mark.modulate.a > 0.01

func _build_shelf_world() -> void:
	_vp = SubViewport.new()
	_vp.name = "ReusedTrophy3D"
	_vp.size = Vector2i(custom_minimum_size * 3.0)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_view = TextureRect.new()
	_view.name = "SharedTrophyView"
	_view.texture = _vp.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3dc")
	env.ambient_light_energy = 0.65
	environment.environment = env
	_vp.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40,-35,0)
	key.light_energy = 1.15
	_vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25,140,0)
	fill.light_energy = 0.5
	_vp.add_child(fill)
	_shelf_camera = Camera3D.new()
	_shelf_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_shelf_camera.size = custom_minimum_size.y * WORLD_PER_PIXEL
	_shelf_camera.position = Vector3(0,0,8)
	_shelf_camera.current = true
	_vp.add_child(_shelf_camera)
	_pile = Node3D.new()
	_vp.add_child(_pile)
	if tool_id == &"DICE_SCRATCH":
		_ticket_print = SubViewport.new()
		_ticket_print.name = "SharedWinningTicketPrint"
		_ticket_print.size = Vector2i(ScratchTicketView.TicketPrint.SIZE)
		_ticket_print.disable_3d = true
		_ticket_print.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(_ticket_print)
		var print_face := ScratchTicketView.TicketPrint.new()
		print_face.cells = [0,0,0]
		print_face.gold = [true,true,true]
		print_face.roll_time = ScratchTicketView.TOTAL_TIME
		_ticket_print.add_child(print_face)
		_freeze_after_draw(_ticket_print)

func _build_world() -> void:
	_vp = SubViewport.new()
	_vp.name = "Trophy3D"
	_vp.size = Vector2i(540,306)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_vp)
	_view = TextureRect.new()
	_view.texture = _vp.get_texture()
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	var world := Node3D.new()
	_vp.add_child(world)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fff3dc")
	env.ambient_light_energy = 0.50
	environment.environment = env
	world.add_child(environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-40,-35,0)
	key.light_energy = 1.15
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25,140,0)
	fill.light_energy = 0.50
	world.add_child(fill)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.70
	camera.position = Vector3(3.8,4.0,6.0)
	world.add_child(camera)
	camera.look_at(Vector3(0,0.35,0))
	_pile = Node3D.new()
	world.add_child(_pile)

func _target(i: int) -> Vector3:
	if tool_id == &"DICE_BLACKJACK": return Vector3(0,i*0.145,0)
	if tool_id == &"DICE_MAHJONG": return Vector3((i%2)*0.10-0.05,i*0.13,0)
	return Vector3.ZERO

func _target_rotation(i: int) -> Vector3:
	if tool_id == &"DICE_MAHJONG": return Vector3(0,deg_to_rad(-9 if i%2==0 else 10),0)
	return Vector3(0,deg_to_rad(i*17),0)

func _material(hex: String, metal: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.metallic = metal
	mat.roughness = 0.3 if metal>0.0 else 0.62
	return mat

func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, open_top: bool = false) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 40
	mesh.cap_top = not open_top
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance

func _box(parent: Node3D, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance

func _make_prop() -> Node3D:
	var prop := Node3D.new()
	if tool_id == &"DICE_MAHJONG":
		_box(prop,Vector3(1.65,0.11,0.20),Vector3.ZERO,_material("d5ccaf"))
		_cylinder(prop,0.065,0.008,Vector3(0,0.06,0),_material("c72d36"))
	else:
		var blue := _material("238790")
		var cream := _material("fff0d0")
		_cylinder(prop,0.46,0.125,Vector3.ZERO,blue)
		for i: int in 10:
			var theta := i*TAU/10.0
			var edge := _box(prop,Vector3(0.12,0.129,0.09),Vector3(sin(theta)*0.404,0,cos(theta)*0.404),cream)
			edge.rotation.y = theta
		_cylinder(prop,0.31,0.006,Vector3(0,0.066,0),cream)
		_cylinder(prop,0.245,0.008,Vector3(0,0.071,0),blue)
	return prop
