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
	&"DICE_PENCIL": ["exam_100", "slap"], &"DICE_FISHING": ["golden_fish", "drop"],  # 1.5.0
}
## 칸을 더해 가며 계속 도전하는 도구: 안전하게 넘긴 시도(스스로 멈춘 확정 제외)가 성공이다.
const SUM_TOOLS: Array[StringName] = [&"REVOLVER",&"DICE_SODA",&"DICE_CROC",&"DICE_PIRATE"]
const TOOLS: Array[StringName] = [&"REVOLVER",&"LIFE_ROULETTE",&"DICE_MAHJONG",&"DICE_TAROT",&"DICE_YACHT",&"DICE_BLACKJACK",&"DICE_DARTS",
	&"DICE_ICECREAM",&"DICE_OMIKUJI",&"DICE_SCRATCH",&"DICE_SODA",&"DICE_FUKUBIKI",&"DICE_CAPSULE",&"DICE_CROC",&"DICE_PIRATE",&"DICE_KARAOKE",&"CHINCHIRO",&"DICE_PENCIL",&"DICE_FISHING"]
const ART_DIR := "res://assets/ui/trickcal/roll_success_v02/%s.webp"
const PAINTED_DIR := "res://assets/ui/trickcal/roll_success_v03/%s.webp"
const PAINTED := ["casing", "icecream_stick", "omikuji", "scratch_ticket", "soda_can", "rainbow_ball", "capsule_shell"]
const MAX_SHOWN := 6
const FALL_TOOLS: Array[StringName] = [&"REVOLVER", &"DICE_SODA", &"DICE_FUKUBIKI", &"DICE_CAPSULE", &"DICE_ICECREAM", &"DICE_SCRATCH", &"DICE_PENCIL", &"DICE_FISHING"]
## 바닥에 한 줄로 나란히 세우는 전리품 (빈 캔 · 황금 물고기 트로피)
const UPRIGHT: Array[StringName] = [&"DICE_SODA", &"DICE_FISHING"]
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
var _print_ready := false  # 웹(호환 렌더러)에서는 인쇄면 뷰포트가 첫 프레임을 그리기 전 텍스처가 검게 나온다
var _contact_shadows: GroundContacts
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
	_print_ready = false
	_contact_shadows = null
	set_process(false)
	hide()

func configure(tool: StringName) -> void:
	if tool_id == tool: return
	clear()
	tool_id = tool
	custom_minimum_size = Vector2(246,166) if tool == &"DICE_DARTS" else (Vector2(210,146) if is_ink_stamp(tool) else Vector2(180,102))

static func shown_limit(tool: StringName) -> int:
	return 4 if tool in UPRIGHT else MAX_SHOWN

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
		for i: int in mini(count,shown_limit(tool_id)):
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
		while _stamps.size() > mini(count, shown_limit(tool_id)):
			var old: TextureRect = _stamps.pop_back()
			remove_child(old)
			old.queue_free()
			if use_models:
				var old_model: Node3D = _shelf_models.pop_back()
				_pile.remove_child(old_model)
				old_model.queue_free()
		_build_fixtures()
		var tex: Texture2D = null if use_models else (load(trophy_path(tool_id)) if TROPHIES.has(tool_id) else load("res://assets/ui/trickcal/roll_success_v01/%s.webp" % STAMPS.get(tool_id,"star")))
		for i: int in range(_stamps.size(), mini(count,shown_limit(tool_id))):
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
				_show_ticket_print(prop, _print_ready or _ticket_print == null)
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
			if tool_id in UPRIGHT:
				# Separate upright cans stand side by side on one floor line.
				var edge := 50.0
				return {"pos":Vector2(size.x*0.5-edge*0.5+[-69.0,-23.0,23.0,69.0][i%4],size.y-edge-6.0),"edge":edge,"turn":0.0}
			var edge := 70.0
			return {"pos":Vector2(size.x*0.5-edge*0.5+[-12.0,23.0,-32.0,-3.0,34.0,-19.0][i%6],size.y-edge*0.5-22.0+[0.0,-7.0,-6.0,-14.0,-16.0,-26.0][i%6]),"edge":edge,"turn":deg_to_rad([-15.0,17.0,28.0,-6.0,-27.0,9.0][i%6])}
		"stack":
			var edge := 112.0
			return {"pos":Vector2(size.x*0.5-edge*0.5+[-10.0,8.0,-4.0,14.0,-13.0,1.0][i%6],size.y-edge*0.5-18.0+[0.0,-5.0,-9.0,-13.0,-17.0,-20.0][i%6]),"edge":edge,"turn":deg_to_rad([-6.0,9.0,-12.0,4.0,-3.0,12.0][i%6])}
		"slap":
			var edge := 116.0
			return {"pos":Vector2(size.x*0.5-edge*0.5+[0.0,3.0,-2.0,2.0,-3.0,1.0][i%6],size.y*0.5-edge*0.5+15.0-i*2.2),"edge":edge,"turn":deg_to_rad([-3.0,1.0,-1.5,2.0,-0.5,1.0][i%6])}
		"roll":
			if tool_id == &"DICE_CAPSULE":
				var edge := 54.0
				return {"pos":Vector2(size.x*0.5-edge*0.5+[-58.0,16.0,-21.0,60.0,-68.0,0.0][i%6],size.y-edge-24.0),"edge":edge,"turn":0.0}
			var edge := 38.0
			return {"pos":Vector2(size.x*0.5-edge*0.5+[-18.0,50.0,-86.0,16.0,84.0,-52.0][i%6],size.y-edge-24.0),"edge":edge,"turn":deg_to_rad([9.0,-13.0,24.0,-5.0,18.0,-21.0][i%6])}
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
	if tool_id in FALL_TOOLS:
		mark.position = _stamp_rest
		mark.rotation = _stamp_turn
		if tool_id != &"DICE_CAPSULE":
			var rest_center := _stamp_rest + mark.size*0.5
			mark.position += _fall_offset(rest_center,t,_latest)
			mark.rotation += (1.0-t)*(0.18 if tool_id in UPRIGHT else [0.7,-0.6,1.0,-0.4,0.8,-0.9][_latest%6])
		return
	match _mode():
		"hang":
			var drop := clampf(t / 0.3, 0.0, 1.0)
			var swing := clampf((t - 0.3) / 0.7, 0.0, 1.0)
			mark.position = _stamp_rest + Vector2(0, -24.0 * (1.0 - drop))
			mark.rotation = sin(swing * PI * 3.0) * 0.32 * (1.0 - swing)
	if t >= 1.0:
		mark.position = _stamp_rest
		mark.rotation = _stamp_turn
		mark.scale = Vector2.ONE

func _entry_center(index: int) -> Vector2:
	return Vector2(size.x*0.5+[-3.0,2.0,-1.0,4.0,0.0,-4.0][index%6],8.0)

func _fall_offset(rest_center: Vector2, t: float, index: int) -> Vector2:
	var drift: float = [7.0,-9.0,5.0,-6.0,8.0,-4.0][index%6] if not tool_id in UPRIGHT else 0.0
	if t < 0.72:
		var f := t/0.72
		var contact := rest_center-Vector2(drift,0)
		var at := Vector2(lerpf(_entry_center(index).x,contact.x,smoothstep(0.0,1.0,f)),lerpf(8.0,contact.y,f*f))
		return at-rest_center
	var settle := (t-0.72)/0.28
	return Vector2(-drift*pow(1.0-settle,2.0),-sin(settle*PI)*(2.0 if tool_id in UPRIGHT else 7.0)*(1.0-settle))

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
	if view == _ticket_print and not _print_ready:
		_print_ready = true
		for model: Node3D in _shelf_models:
			if is_instance_valid(model): _show_ticket_print(model, true)
		if _vp != null and _vp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			_vp.render_target_update_mode = SubViewport.UPDATE_ONCE  # 인쇄면이 붙은 마지막 모습을 한 번 더 그린다

## 당첨 복권 인쇄면: 인쇄용 뷰포트가 한 번 그려진 뒤에만 보인다 (첫 프레임 검은 사각형 방지).
static func _show_ticket_print(model: Node, ready: bool) -> void:
	var face := model.find_child("RevealedWinningPrint", true, false)
	if face is Node3D: (face as Node3D).visible = ready

## 2D motion anchors drive actual 3D transforms in a shared camera plane.
func _floor_world_y() -> float:
	var floor_pixel := _tray.position.y + 7.0 if _tray != null else size.y - 6.0
	return (size.y*0.5-floor_pixel)*WORLD_PER_PIXEL

func _sync_shelf_models() -> void:
	if _contact_shadows != null: _contact_shadows.contacts.clear()
	for i: int in _shelf_models.size():
		var mark := _stamps[i]
		var model := _shelf_models[i]
		var grounded := tool_id in [&"DICE_SODA",&"DICE_FISHING",&"DICE_FUKUBIKI"]
		var slot := _slot(i)
		var rest_pos: Vector2 = slot.pos
		var center := (rest_pos if grounded else mark.position) + mark.size*0.5
		var layer := i*0.08 if tool_id == &"DICE_SCRATCH" else i*0.035
		model.position = Vector3((center.x-size.x*0.5)*WORLD_PER_PIXEL,(size.y*0.5-center.y)*WORLD_PER_PIXEL,layer)
		var yaw: float = [0.0,0.7,-0.5,1.1,-1.4,0.35][i%6] if tool_id == &"DICE_FUKUBIKI" else 0.0
		model.rotation = Vector3(0,yaw,-float(slot.turn) if grounded else -mark.rotation)
		model.scale = Vector3.ONE*mark.size.x*0.88*WORLD_PER_PIXEL*mark.scale.x
		model.visible = mark.modulate.a > 0.01
		if grounded:
			model.position.y += _floor_world_y()-RollTrophyModels.lowest_world_y(model)
			var offset := mark.position-rest_pos
			model.position += Vector3(offset.x*WORLD_PER_PIXEL,-offset.y*WORLD_PER_PIXEL,0)
		if tool_id == &"DICE_CAPSULE": _pose_capsule_halves(model,i)
		elif tool_id == &"DICE_FUKUBIKI": _add_contact(model)
	if _contact_shadows != null: _contact_shadows.queue_redraw()

func _add_contact(model: Node3D) -> void:
	if _contact_shadows == null or not model.is_visible_in_tree(): return
	var height := maxf(0,RollTrophyModels.lowest_world_y(model)-_floor_world_y())
	var x := model.global_position.x/WORLD_PER_PIXEL+size.x*0.5
	_contact_shadows.contacts.append({"at":Vector2(x,size.y*0.5-_floor_world_y()/WORLD_PER_PIXEL+1),"width":26.0 if tool_id == &"DICE_FUKUBIKI" else 17.0,"alpha":clampf(1.0-height/0.45,0,1)})

## Cup and lid share geometry resources, but have separate paths and contact times.
func _pose_capsule_halves(model: Node3D, index: int) -> void:
	for h: int in 2:
		var half := model.find_child("CupHalf" if h == 0 else "LidHalf",true,false) as Node3D
		if not half.has_meta("rest"): half.set_meta("rest",half.transform)
		var rest: Transform3D = half.get_meta("rest")
		half.transform = rest
		var inverse := (half.get_parent() as Node3D).global_basis.inverse()
		var dx: float = [-4.0,7.0,-8.0,3.0,-5.0,6.0][index%6] * (1.0 if h == 0 else -0.8)
		half.position += inverse * Vector3(dx*WORLD_PER_PIXEL,0,0)
		var tilt: float = [-0.14,0.18,-0.24,0.10,-0.19,0.22][(index+h)%6]
		half.basis = rest.basis * Basis.from_euler(Vector3(0,tilt*0.6,tilt))
		half.position += inverse * Vector3(0,_floor_world_y()-RollTrophyModels.lowest_world_y(half),0)
		var delay := 0.0 if h == 0 else 0.045
		var t := clampf((_age-delay)/(SETTLE-delay),0.0,1.0) if index == _latest else 1.0
		if t < 1.0:
			var resting := half.global_position
			var screen := Vector2(resting.x/WORLD_PER_PIXEL+size.x*0.5,size.y*0.5-resting.y/WORLD_PER_PIXEL)
			var offset := _fall_offset(screen,t,index+h)
			half.position += inverse * Vector3(offset.x*WORLD_PER_PIXEL,-offset.y*WORLD_PER_PIXEL,0)
			half.basis *= Basis.from_euler(Vector3((1.0-t)*0.7,0,(1.0-t)*(0.55 if h == 0 else -0.7)))
		half.visible = index != _latest or _age >= delay
		_add_contact(half)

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
	if tool_id in [&"DICE_FUKUBIKI",&"DICE_CAPSULE"]:
		_contact_shadows = GroundContacts.new()
		add_child(_contact_shadows)
		move_child(_contact_shadows,_view.get_index())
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
	_shelf_camera.near = 0.1
	_shelf_camera.far = 16.0
	_vp.add_child(_shelf_camera)
	_pile = Node3D.new()
	_vp.add_child(_pile)
	if tool_id == &"DICE_SCRATCH":
		_ticket_print = SubViewport.new()
		_print_ready = false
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

## Soft, static contact shadows on the tray; redrawn only while props change.
class GroundContacts extends Node2D:
	var contacts: Array[Dictionary] = []
	var texture := GradientTexture2D.new()
	func _init() -> void:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0,0.4,1.0])
		gradient.colors = PackedColorArray([Color(0,0,0,0.35),Color(0,0,0,0.16),Color.TRANSPARENT])
		texture.gradient = gradient
		texture.width = 64
		texture.height = 16
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5,0.5)
		texture.fill_to = Vector2(1,0.5)
	func _draw() -> void:
		for contact: Dictionary in contacts:
			var at: Vector2 = contact.at
			var width: float = contact.width
			draw_texture_rect(texture,Rect2(at-Vector2(width*0.5,2),Vector2(width,4)),false,Color(1,1,1,float(contact.alpha)))
