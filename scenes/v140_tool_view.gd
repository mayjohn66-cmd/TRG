## 1.4.0 판정 도구 4종 결과 연출 (V1_4 3절 · 9.2): 악어 룰렛 · 후쿠비키 · 탄산캔 · 노래방.
## 그림 파일 없이 코드로 만든 저폴리 3D 완구 무대. 다른 도구 보기와 같은 계약: begin(result) → apply_time(t) → settled.
## 결정론적: 시각 t만으로 모습이 정해진다 (난수·Timer 없음). 부품별 저폴리 메시와 실제 배출/힌지 경로를 공유한다.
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
const SODA_OPENING_CENTER := Vector2(0,0.20)
const SODA_OPENING_RADII := Vector2(0.13,0.19)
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
const GEO = preload("res://scenes/v140_tool_geometry.gd")


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func caption(tool_id: StringName, details: Dictionary, steps: int, can_continue: bool = false) -> String:
	match tool_id:
		&"DICE_CROC": return ToolCrocRoulette.caption(details, steps, can_continue)
		&"DICE_SODA":
			if bool(details.get("burst", false)): return L10n.tf("펑! 캔이 터졌다! 누적 %d칸 사라짐, 턴 종료", [int(details.get("lost", 0))])
			if bool(details.get("full", false)): return L10n.tf("4번 흔들어도 무사! %d칸 확정", [steps])
			if can_continue: return L10n.tf("흔들흔들! %d번 · 누적 %d칸", [int(details.get("shakes", 0)), steps])
			return L10n.tf("치익! %d칸 이동 확정", [steps])
		&"DICE_KARAOKE":
			if bool(details.get("perfect", false)): return L10n.tf("★100점! 서비스 연장 %d칸 + 한 번 더!", [steps])
			return L10n.tf("%d점 → %d칸", [int(details.get("score", 0)), steps])
		&"DICE_FUKUBIKI": return ToolFukubiki.caption(details, steps)
	return ""


## 효과음 시각 [시각, 소리, dB] (RollPresenter가 PresentationAudio 큐로 바꾼다).
static func sound_cues(tool_id: StringName, result: Dictionary) -> Array:
	var details: Dictionary = result.get("details", {})
	match tool_id:
		&"DICE_CROC":
			var pitch := 1.0 + 0.07 * clampi(int(details.get("presses",1))-1,0,3)
			var plan:Array = [[PRESS_AT,&"croc_tooth_click",-5.0,pitch]]
			if bool(details.get("bitten",false)): plan.append([SNAP_AT,&"croc_bite",-3.0])
			elif not bool(result.get("can_continue",false)): plan.append([.55,&"good",-6.0])
			return plan
		&"DICE_SODA":
			var plan:Array = []
			if not bool(details.get("voluntary",false)):
				plan.append([.08,&"soda_shake",-5.0,1.0+.06*clampi(int(details.get("shakes",1))-1,0,3)])
			if bool(details.get("burst",false)): plan.append([POP_AT,&"soda_burst",-4.0])
			elif not bool(result.get("can_continue",false)): plan.append([POP_AT,&"soda_open",-4.0])
			return plan
		&"DICE_FUKUBIKI":
			var plan:Array = [[.2,&"fukubiki_spin",-7.0],[.5,&"fukubiki_spin",-7.0],[BALL_OUT_AT,&"fukubiki_ball",-5.0]]
			if bool(details.get("jackpot",false)):
				for at:float in [1.35,1.60,1.85]: plan.append([at,&"fukubiki_bell",-6.0])
			else: plan.append([1.4,&"card_pick",-7.0])
			return plan
		&"DICE_KARAOKE":
			var event:StringName = &"karaoke_100" if bool(details.get("perfect",false)) else (&"karaoke_fail" if int(details.get("score",70))<70 else &"good")
			return [[.02,&"karaoke_riff",-7.0],[.55,&"karaoke_count",-9.0],[1.55,event,-6.0]]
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
	camera.position = Vector3(2.7, 3.6, 7.0)
	stage.add_child(camera)
	camera.look_at(Vector3(0, 1.4, 0))
	camera.current = true
	_root = Node3D.new()
	stage.add_child(_root)


func _mat(color: Color, rough: float = 0.6) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	if color == Color("ced4da") or color == Color("adb5bd"):
		material.metallic = 0.65
		material.roughness = 0.28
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


static func _ball(radius: float, sides: int = 12, rings: int = 6) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = rings
	return mesh


static func _recoil(t: float, start: float, end: float, strength: float) -> float:
	var decay := 1.0 - clampf(inverse_lerp(start, end, t), 0.0, 1.0)
	return sin(maxf(t - start, 0.0) * 60.0) * strength * decay if t >= start else 0.0


# --- 악어 룰렛: 아래턱에 이빨 8개, 누른 이빨이 내려가고 함정이면 위턱이 콰직 ---------------------------------------

func _build_croc() -> void:
	var body:=Node3D.new();_root.add_child(body)
	var outline:=PackedVector2Array()
	# Long, rounded rectangular jaws: muzzle projects well beyond the low rear eyes.
	for i:int in 32:
		var a:=TAU*i/32.0
		var p:=Vector2(signf(cos(a))*pow(absf(cos(a)),0.55)*1.08,signf(sin(a))*pow(absf(sin(a)),0.65)*1.40+0.22)
		if p.y<0:p.x*=0.91
		outline.append(p)
	_part(body,GEO.molded_shell(outline,PackedVector2Array([Vector2(0.80,0.06),Vector2(0.97,0.16),Vector2(1.0,0.37),Vector2(0.94,0.51)])),Color("3aaa44"),Vector3.ZERO)
	_part(body,GEO.prism(outline,0.075),Color("a62434"),Vector3(0,0.53,0)).scale=Vector3(0.88,1,0.86)
	var tongue:=_part(body,_ball(0.48),Color("ec6c73"),Vector3(0,0.58,0.42));tongue.scale=Vector3(1.1,0.10,1.7)
	var throat:=_part(body,GEO.mouth_cavity(),Color("701e2a"),Vector3.ZERO);throat.name="MouthThroat"
	var jaw:=Node3D.new();jaw.position=Vector3(0,1.00,-1.00);body.add_child(jaw)
	_parts["jaw_shell"]=_part(jaw,GEO.molded_shell(outline,PackedVector2Array([Vector2(0.94,0.025),Vector2(1.0,0.13),Vector2(0.98,0.36),Vector2(0.86,0.50),Vector2(0.60,0.55),Vector2(0.32,0.56),Vector2(0.12,0.56)]),true),Color("70c743"),Vector3(0,0,1.00))
	var shell_ink:=ShaderMaterial.new();shell_ink.shader=preload("res://scenes/v140_croc_shell.gdshader")
	(_parts["jaw_shell"] as MeshInstance3D).material_override=shell_ink
	_part(jaw,GEO.prism(outline,0.035),Color("a62434"),Vector3(0,0.015,1.00)).scale=Vector3(0.86,1,0.84)
	var tail:=_part(body,_cyl(0.35,0.035,1.25,8),Color("389c3c"),Vector3(0,0.24,-1.65),Vector3(PI/2,0,0))
	tail.name="CrocTail"
	for z:float in [-0.80,-1.15,-1.55,-1.90]:
		_part(body,_cyl(0.0,0.14,0.20,4),Color("267a32"),Vector3(0,0.49 if z> -1.2 else 0.36,z))
	for side:int in [-1,1]:
		var eye:=_part(jaw,_ball(0.22),Color("f5f9dc"),Vector3(side*0.61,1.01,0.64));eye.scale=Vector3(0.95,0.85,0.65);eye.name="CrocEye%d" % side
		var eye_ink:=ShaderMaterial.new();eye_ink.shader=preload("res://scenes/v140_toy_eye.gdshader");eye.material_override=eye_ink
		var cheek:=_part(body,_ball(0.45,8,4),Color("3aaa44"),Vector3(side*0.98,0.72,-0.99));cheek.scale=Vector3(0.35,0.85,0.55)
		_part(body,_cyl(0.16,0.16,0.18,10),Color("4c9b34"),Vector3(side*1.05,1.00,-1.00),Vector3(0,0,PI/2))
		var foot:=_part(body,_croc_paw(0.24,0.33),Color("389e3a"),Vector3(side*1.12,0.17,-0.92));foot.rotation.y=-side*0.20
		var front_foot:=_part(body,_croc_paw(0.18,0.23),Color("389e3a"),Vector3(side*1.16,0.15,0.50));front_foot.rotation.y=-side*0.35
	_parts["jaw"]=jaw
	var pressed:Array=_details.get("teeth",[]);var teeth:Array[MeshInstance3D]=[];var rest:Array[Vector3]=[]
	var tooth_profile:=PackedVector2Array([Vector2(0.11,-0.13),Vector2(0.11,0.025),Vector2(0.08,0.10),Vector2(0.025,0.13),Vector2(0.0,0.135)])
	for index:int in ToolCrocRoulette.TEETH:
		var angle:=lerpf(-PI*0.90,-PI*0.10,float(index)/7.0)
		var at:=Vector3(cos(angle)*0.91,0.72,-sin(angle)*1.35+0.05)
		var color:=Color("fff7df")
		if pressed.has(index) and index!=int(pressed.back()):at.y-=0.22;color=Color("bfdba3")
		teeth.append(_part(body,GEO.lathe_uv(tooth_profile,10),color,at));rest.append(at)
		var upper:=_part(jaw,_cyl(0.115,0.025,0.12,8),Color("fff7df"),Vector3(at.x,-0.025,at.z+1.00))
		upper.name="UpperTooth%d" % index
	_parts["teeth"]=teeth;_parts["tooth_rest"]=rest
	_parts["last"]=int(pressed.back()) if not pressed.is_empty() else -1;_parts["body"]=body


	for mesh:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override is StandardMaterial3D:(mesh.material_override as StandardMaterial3D).roughness=0.82 if mesh.name=="MouthThroat" else 0.32


static func _croc_paw(width:float,length:float) -> ArrayMesh:
	var outline:=PackedVector2Array()
	for i:int in 12:outline.append(Vector2(cos(TAU*i/12)*width,sin(TAU*i/12)*length))
	return GEO.molded_shell(outline,PackedVector2Array([Vector2(0.70,-0.10),Vector2(1.0,-0.03),Vector2(0.98,0.04),Vector2(0.72,0.11)]))


func _apply_croc(t: float) -> void:
	var jaw:Node3D=_parts["jaw"]
	var body:Node3D=_parts["body"]
	var bitten:bool=bool(_details.get("bitten",false))
	var last:int=int(_parts["last"])
	if last>=0:
		var tooth:MeshInstance3D=_parts["teeth"][last]
		tooth.position=_parts["tooth_rest"][last]-Vector3(0,0.22*smoothstep(PRESS_AT-0.18,PRESS_AT,t),0)
	var open:=0.40
	if bitten:open=lerpf(open,0.0,smoothstep(SNAP_AT,SNAP_AT+0.12,t))
	jaw.rotation.x=-open
	body.rotation.y=-0.12
	body.position.x=_recoil(t,SNAP_AT+0.12,SNAP_AT+0.45,0.06) if bitten else 0.0


func _build_fukubiki() -> void:
	var wood:=ShaderMaterial.new();wood.shader=preload("res://scenes/v140_raffle_wood.gdshader")
	var base:=_part(_root,GEO.molded_shell(GEO.rounded_outline(Vector2(2.8,2.9),0.12),PackedVector2Array([Vector2(0.96,0.01),Vector2(1.0,0.06),Vector2(1.0,0.15),Vector2(0.97,0.18)])),Color("754930"),Vector3(0,0,0.35));base.material_override=wood
	var fixed:=Node3D.new();fixed.name="RaffleFrame";_root.add_child(fixed)
	for depth:float in [-0.85,0.65]:
		for side:int in [-1,1]:
			var top:=Vector3(side*0.10,1.46,depth)
			var foot:=Vector3(side*0.75,0.18,depth)
			var delta:=top-foot
			var leg:=_part(fixed,GEO.molded_shell(GEO.rounded_outline(Vector2(0.14,0.20),0.045),PackedVector2Array([Vector2(0.85,-delta.length()/2),Vector2(1.0,-delta.length()/2+0.05),Vector2(1.0,delta.length()/2-0.05),Vector2(0.85,delta.length()/2)])),Color("e9e3d4"),(top+foot)/2,Vector3(0,0,-atan2(delta.x,delta.y)))
			leg.name="AFrameLeg"
		var bearing:=_part(fixed,GEO.annulus(0.16,Vector2.ZERO,Vector2(0.09,0.09),0.16,16),Color("b6bcb6"),Vector3(0,1.58,depth),Vector3(PI/2,0,0))
		(bearing.material_override as StandardMaterial3D).metallic=0.55
	_parts["raffle_frame"]=fixed
	var drum:=Node3D.new();drum.position=Vector3(0,1.58,-0.15);_root.add_child(drum)
	var octagon:=PackedVector2Array()
	for i:int in 8:octagon.append(Vector2(cos(TAU*i/8+PI/8),sin(TAU*i/8+PI/8))*0.89)
	var shell:=_part(drum,GEO.loft(octagon,PackedVector2Array([Vector2(0.86,-0.48),Vector2(0.97,-0.42),Vector2(1.0,-0.32),Vector2(1.0,0.32),Vector2(0.97,0.42),Vector2(0.86,0.48)])),Color("ae743b"),Vector3.ZERO,Vector3(PI/2,0,0))
	var face:=ShaderMaterial.new();face.shader=preload("res://scenes/v140_raffle_wood.gdshader");face.set_shader_parameter("paint_face",true);shell.material_override=face
	_parts["drum_shell"]=shell
	_part(drum,_cyl(0.075,0.075,0.70,16),Color("9da5a5"),Vector3(0,0,0.82),Vector3(PI/2,0,0))
	_part(drum,_cyl(0.075,0.075,0.40,16),Color("9da5a5"),Vector3(0,0,-0.65),Vector3(PI/2,0,0))
	_part(drum,_cyl(0.12,0.12,0.12,16),Color("343a3e"),Vector3(0,0,1.14),Vector3(PI/2,0,0))
	var arm:=_part(drum,GEO.molded_shell(GEO.rounded_outline(Vector2(0.76,0.15),0.06),PackedVector2Array([Vector2(0.88,-0.05),Vector2(1.0,-0.02),Vector2(1.0,0.02),Vector2(0.88,0.05)])),Color("343b3e"),Vector3(0.31,0,1.23),Vector3(PI/2,0,0))
	(arm.material_override as StandardMaterial3D).metallic=0.35
	var grip_profile:=PackedVector2Array([Vector2(0.07,-0.21),Vector2(0.11,-0.18),Vector2(0.135,-0.10),Vector2(0.14,0.08),Vector2(0.11,0.18),Vector2(0.07,0.21)])
	var grip:=_part(drum,GEO.lathe_uv(grip_profile,12),Color("292f31"),Vector3(0.62,0,1.48),Vector3(PI/2,0,0));grip.name="CrankGrip";_parts["crank_grip"]=grip
	_parts["drum"]=drum
	var outlet:=Vector3(0.0,0.46,0.58)
	var spout_profile:=PackedVector2Array([Vector2(0.19,-0.125),Vector2(0.205,-0.10),Vector2(0.205,0.06),Vector2(0.225,0.105),Vector2(0.215,0.125),Vector2(0.175,0.125),Vector2(0.175,-0.125),Vector2(0.19,-0.125)])
	var spout:=_part(_root,GEO.lathe_uv(spout_profile,16),Color("afb7af"),outlet,Vector3(PI/2,0,0));_parts["outlet_tube"]=spout
	(spout.material_override as StandardMaterial3D).metallic=0.60
	var saddle:=_part(_root,GEO.molded_shell(GEO.rounded_outline(Vector2(0.46,0.55),0.07),PackedVector2Array([Vector2(0.97,0.18),Vector2(1.0,0.21),Vector2(0.80,0.27)])),Color("806039"),Vector3(0,0,0.43));saddle.material_override=wood
	var tray_center:=Vector3(0.0,0.22,1.25)
	var liner:=_part(_root,GEO.molded_shell(GEO.rounded_outline(Vector2(1.35,0.95),0.08),PackedVector2Array([Vector2(0.96,-0.04),Vector2(1.0,-0.02),Vector2(1.0,0.03),Vector2(0.98,0.04)])),Color("9c302c"),tray_center)
	(liner.material_override as StandardMaterial3D).roughness=0.85
	_parts["tray_floor"]=liner
	_parts["tray_rim"]=_part(_root,GEO.raffle_tray_rim(),Color("30383b"),tray_center)
	var ball_id:=StringName(_details.get("ball",&"white"))
	var ball:=_part(_root,_ball(0.15),BALL_COLORS.get(ball_id,Color.WHITE),outlet)
	_parts["ball"]=ball;_parts["rainbow"]=ball_id==&"rainbow"
	_parts["outlet"]=outlet+Vector3(0,0,0.12);_parts["tray"]=tray_center+Vector3(0,0.19,0.10)


func _apply_fukubiki(t: float) -> void:
	var drum:Node3D=_parts["drum"]
	# Monotonic 2.5-turn crank motion; the drum never unwinds as it slows down.
	drum.rotation.z=-TAU*2.5*smoothstep(0.05,0.80,t)
	var ball:MeshInstance3D=_parts["ball"]
	var out:=clampf((t-BALL_OUT_AT)/0.35,0.0,1.0)
	ball.visible=t>=BALL_OUT_AT
	ball.position=(_parts["outlet"] as Vector3).lerp(_parts["tray"],out)+Vector3(0,0.08*sin(out*PI),0)
	if bool(_parts["rainbow"]):
		(ball.material_override as StandardMaterial3D).albedo_color=Color.from_hsv(fmod(t*1.4,1.0),0.65,1.0)
	ball.rotation.x=out*TAU


func _build_soda() -> void:
	var can:=Node3D.new();_root.add_child(can)
	var profile:=PackedVector2Array([Vector2(0.44,0.03),Vector2(0.50,0.08),Vector2(0.55,0.18),Vector2(0.55,1.53),Vector2(0.52,1.66),Vector2(0.47,1.74),Vector2(0.46,1.79)])
	var shell:=_part(can,GEO.lathe_uv(profile,16),Color.WHITE,Vector3.ZERO)
	var coating:=shell.material_override as StandardMaterial3D
	coating.albedo_texture=load("res://assets/models/v140/labels/soda_wrap_v04.png")
	coating.metallic=0.30;coating.roughness=0.28
	_parts["can_shell"]=shell
	_part(can,_cyl(0.44,0.44,0.03,12),Color("adb5bd"),Vector3(0,0.03,0))
	_part(can,GEO.ring(0.46,0.035,12,4),Color("ced4da"),Vector3(0,0.06,0))
	var lid:=Node3D.new();lid.position.y=1.80;can.add_child(lid)
	_parts["lid_plate"]=_part(lid,GEO.annulus(0.47,SODA_OPENING_CENTER,SODA_OPENING_RADII,0.035,12),Color("adb5bd"),Vector3.ZERO)
	_part(lid,GEO.ring(0.47,0.027,12,4),Color("ced4da"),Vector3(0,0.02,0))
	var opening:=Node3D.new();opening.position=Vector3(0,0.018,SODA_OPENING_CENTER.y);lid.add_child(opening);_parts["opening"]=opening
	var tab:=Node3D.new();tab.position=Vector3(0,0.075,0.06);lid.add_child(tab)
	var pull:=_part(tab,GEO.ring(0.105,0.034,12,4),Color("ced4da"),Vector3(0,0,-0.06));pull.scale.z=1.55
	_parts["tab_grip"]=pull
	_part(tab,_box(Vector3(0.10,0.035,0.22)),Color("ced4da"),Vector3(0,0,0.11))
	_part(lid,_cyl(0.035,0.035,0.05,8),Color("ced4da"),Vector3(0,0.055,0.06))
	_parts["can"]=can;_parts["tab"]=tab;_parts["lid"]=lid
	var foam_profile:=PackedVector2Array([Vector2(0.11,0.0),Vector2(0.16,0.16),Vector2(0.13,0.35),Vector2(0.25,0.56),Vector2(0.20,0.78),Vector2(0.27,0.98),Vector2(0.14,1.12)])
	var jet:=_part(can,GEO.lathe(foam_profile,8),Color("f5ddac"),Vector3(0,1.84,SODA_OPENING_CENTER.y))
	_parts["jet"]=jet
	for i:int in 4:
		var puff:=SphereMesh.new();puff.radius=0.15+0.025*(i%3);puff.height=puff.radius*2;puff.radial_segments=6;puff.rings=2
		_part(jet,puff,Color("fff0cd"),Vector3(sin(i*2.4)*0.12,0.28+i*0.25,cos(i*2.4)*0.12))
	var count:=12 if bool(_details.get("burst",false)) else 9
	for i:int in count:
		var bubble:=SphereMesh.new();bubble.radius=0.07+0.025*(i%3);bubble.height=bubble.radius*2; bubble.radial_segments=6;bubble.rings=2
		var drop:=_part(_root,bubble,Color("fff0ce") if i%3!=0 else Color("cf9855"),Vector3(0,1.85,0.20))
		(drop.material_override as StandardMaterial3D).roughness=0.25
		_sprays.append(drop)



func _apply_soda(t: float) -> void:
	var can:Node3D=_parts["can"]
	var burst:bool=bool(_details.get("burst",false))
	var opened:=not burst and not _continues
	var voluntary:bool=bool(_details.get("voluntary",false))
	var shake:=0.0 if voluntary else 1.0-smoothstep(0.28,0.40,t)
	var count:=clampf(float(_details.get("shakes",0)),0.0,4.0)
	var pressure:=1.0+0.035*lerpf(count if voluntary else maxf(0,count-1),count,smoothstep(0,0.28,t))
	can.scale=Vector3(pressure,1,pressure)
	can.position=Vector3(0,sin(t*42.0)*0.10*shake,0)
	can.rotation=Vector3(0,-0.12,sin(t*42.0)*0.10*shake)
	var tab:Node3D=_parts["tab"]
	tab.rotation.x=1.15*smoothstep(POP_AT-0.08,POP_AT+0.12,t) if opened else 0.0
	var lid:Node3D=_parts["lid"]
	var fly:=clampf((t-POP_AT)/0.60,0.0,1.0)
	lid.position=Vector3(0,1.80+2.1*sin(fly*PI*0.7),0.4*fly) if burst else Vector3(0,1.80,0)
	lid.rotation.z=3.0*fly if burst else 0.0
	if burst:can.scale*=1.0+0.06*sin(clampf((t-POP_AT+0.06)/0.06,0,1)*PI)
	var jet:MeshInstance3D=_parts["jet"]
	jet.visible=(opened or burst) and t>=POP_AT and t<POP_AT+0.45
	jet.scale.y=sin(clampf((t-POP_AT)/0.45,0,1)*PI)
	jet.position=Vector3(0,1.84,SODA_OPENING_CENTER.y)
	for i:int in _sprays.size():
		var drop:MeshInstance3D=_sprays[i]
		drop.visible=(opened or burst) and t>=POP_AT+i*0.012 and t<POP_AT+0.65+i*0.012
		if not drop.visible:continue
		var k:=clampf((t-POP_AT-i*0.012)/0.55,0.0,1.0)
		var a:=i*TAU/_sprays.size()
		var spread:float=(1.5 if burst else 0.35)*k
		drop.position=can.transform*Vector3(cos(a)*spread,1.84+(2.0 if burst else 1.2)*sin(k*PI*0.8)-0.4*k*k,SODA_OPENING_CENTER.y+sin(a)*spread*0.6)
		drop.scale=Vector3.ONE*(1.0-0.6*k)


func _build_karaoke() -> void:
	# Monitor only: one shallow rear shell, a real bezel opening, recessed glass and a connected stand.
	var base_outline:=GEO.rounded_outline(Vector2(2.25,0.98),0.25)
	_parts["monitor_base"]=_part(_root,GEO.molded_shell(base_outline,PackedVector2Array([Vector2(0.92,0.04),Vector2(1.0,0.08),Vector2(1.0,0.14),Vector2(0.90,0.18)])),Color("273c46"),Vector3(0,0,-0.18))
	var neck_outline:=GEO.rounded_outline(Vector2(0.34,0.32),0.07)
	_parts["monitor_neck"]=_part(_root,GEO.molded_shell(neck_outline,PackedVector2Array([Vector2(1.30,0.17),Vector2(0.90,0.34),Vector2(0.78,0.78),Vector2(0.90,0.87)])),Color("405761"),Vector3(0,0,-0.32))
	_parts["monitor_hinge"]=_part(_root,_cyl(0.11,0.11,0.58,12),Color("52646a"),Vector3(0,0.82,-0.35),Vector3(0,0,PI/2))
	var rear_outline:=GEO.rounded_outline(Vector2(3.08,1.83),0.18)
	_parts["monitor_rear"]=_part(_root,GEO.molded_shell(rear_outline,PackedVector2Array([Vector2(0.86,-0.22),Vector2(0.97,-0.18),Vector2(1.0,-0.07),Vector2(0.98,-0.015)])),Color("273c46"),Vector3(0,1.58,-0.085),Vector3(PI/2,0,0))
	_parts["monitor_bezel"]=_part(_root,GEO.monitor_bezel(),Color("263942"),Vector3(0,1.58,0))
	var screen:=_part(_root,_box(Vector3(2.80,1.52,0.015)),Color("06171c"),Vector3(0,1.58,-0.005))
	_parts["screen"]=screen
	var glass_mesh:=QuadMesh.new();glass_mesh.size=Vector2(2.80,1.52)
	var glass:=_part(_root,glass_mesh,Color(0.12,0.24,0.28,0.07),Vector3(0,1.58,0.068))
	var glass_material:=glass.material_override as StandardMaterial3D
	glass_material.roughness=0.10;glass_material.render_priority=1
	_parts["monitor_glass"]=glass
	var power:=_part(_root,_cyl(0.016,0.016,0.008,8),Color("8fdfae"),Vector3(1.27,0.735,0.085),Vector3(PI/2,0,0))
	(power.material_override as StandardMaterial3D).emission_enabled=true
	(power.material_override as StandardMaterial3D).emission=Color("366c48")
	var digits:Array=[]
	var bars:Array=[Vector3(0,0.40,0),Vector3(0.24,0.20,0),Vector3(0.24,-0.20,0),Vector3(0,-0.40,0),Vector3(-0.24,-0.20,0),Vector3(-0.24,0.20,0),Vector3.ZERO]
	for digit:int in 3:
		var segments:Array=[]
		for segment:int in 7:
			var horizontal:bool=segment in [0,3,6]
			var shape:=Vector3(0.39,0.07,0.008) if horizontal else Vector3(0.07,0.29,0.008)
			segments.append(_part(_root,GEO.round_box(shape,0.02),Color("163f3a"),Vector3((digit-1)*0.75,1.65,0.042)+bars[segment]))
		digits.append(segments)
	_parts["digits"]=digits
	var mic:=Node3D.new();mic.position=Vector3(1.45,0.14,0.85);mic.rotation.z=-0.28;_root.add_child(mic)
	_part(mic,_cyl(0.095,0.12,0.88,12),Color("344957"),Vector3(0,0.48,0))
	_part(mic,_cyl(0.13,0.13,0.12,12),Color("e6b655"),Vector3(0,0.94,0))
	var grille:=_part(mic,_ball(0.23),Color("adb5bd"),Vector3(0,1.18,0));grille.scale.y=1.2
	for i:int in 3:
		_part(mic,GEO.ring(0.21,0.012,12,3),Color("566776"),Vector3(0,1.05+i*0.10,0))
	_part(mic,_box(Vector3(0.08,0.18,0.035)),Color("78d5bb"),Vector3(0,0.66,0.105))
	_parts["mic"]=mic
	var waves:Array=[]
	for i:int in 3:
		var wave:=_part(_root,GEO.ring(0.24,0.018,16,3),Color("71cfba"),Vector3(1.5,1.33,0.90),Vector3(PI/2,0,0))
		waves.append(wave)
	_parts["waves"]=waves
	var rays:Array=[]
	for i:int in 6:
		var ray:=_part(_root,_box(Vector3(0.035,0.75,0.015)),Color("ffe073"),Vector3(-1.3+i*0.52,2.75,0))
		ray.rotation.z=(i-2.5)*0.18;rays.append(ray)
	_parts["rays"]=rays


const DIGIT_SEGMENTS := [0x3f,0x06,0x5b,0x4f,0x66,0x6d,0x7d,0x07,0x7f,0x6f]
func _apply_karaoke(t: float) -> void:
	var score:int=int(_details.get("score",0))
	var shown:=int(round(lerpf(0.0,float(score),smoothstep(0.55,1.20,t))))
	if t<1.20:shown=mini(shown+int(abs(sin(t*47.0))*9),99)
	else:shown=score
	for digit:int in 3:
		var value:int=int(shown/pow(10,2-digit))%10
		for segment:int in 7:
			var material:StandardMaterial3D=_parts["digits"][digit][segment].material_override
			var on:bool=(DIGIT_SEGMENTS[value] & (1<<segment))!=0 and (digit>0 or shown>=100)
			material.albedo_color=Color("b0f778") if on else Color("163f3a")
			material.emission_enabled=true  # 켜고 끄면 셰이더가 바뀌어 첫 점수 세기에서 멈칫한다 — 늘 켜 두고 색만 바꾼다
			material.emission=Color("91e959") if on else Color.BLACK
			material.emission_energy_multiplier=0.45
	var perfect:bool=bool(_details.get("perfect",false))
	(_parts["mic"] as Node3D).rotation.z=-0.28+0.035*sin(t*28.0)*(1.0-smoothstep(0.5,0.6,t))
	for i:int in 3:
		var wave:MeshInstance3D=_parts["waves"][i]
		var phase:=fposmod(t*2.0+i*0.27,1.0)
		wave.visible=t<0.55
		wave.scale=Vector3.ONE*(1+phase*1.8)
		wave.position=(_parts["mic"] as Node3D).transform*Vector3(0,1.18,0.25+phase*0.5)
	for i:int in 6:
		var ray:MeshInstance3D=_parts["rays"][i]
		ray.visible=perfect and t>=1.5 and t<2.2
		ray.rotation.z=(i-2.5)*0.18+0.12*sin(t*12+i)
