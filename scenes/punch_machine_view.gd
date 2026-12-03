## 오락실 펀치 머신 (DICE_PUNCH, 1.4.0 M6 · V1_4 9.7) 결과 연출 — 경량 3D 아케이드 무대 (HANDOFF-045 K4).
## 다른 도구 보기와 같은 계약: begin(result) → apply_time(t) → settled. 시각 t만으로 모습이 정해진다 (난수·Timer 없음).
## 0.25초 펀치 → 펀치백이 뒤로 75° 훅 접힘(반동) → 0.55초 LED 카운트업 → 950점 이상이면 스파크·경고등 점멸.
class_name PunchMachineView
extends Control

const SIZE := Vector2(420, 300)
const HIT_AT := 0.25
const COUNT_TIME := 0.55
const SETTLE_AT := HIT_AT + COUNT_TIME + 0.05
const TOTAL := 1.55
const INK := Color("1b1b2f")

var settled := false
var total_time := TOTAL
var _score := 0
var _steps := 0
var _overload := false
var _power := 0.6
var _t := 0.0
var _stage:SubViewport
var _root:Node3D
var _parts:Dictionary={}
const MODEL=preload("res://scenes/punch_machine_model.gd")


func _init() -> void:
 custom_minimum_size = SIZE
 size = SIZE
 mouse_filter = Control.MOUSE_FILTER_IGNORE


static func caption(details: Dictionary, steps: int) -> String:
 if bool(details.get("overload", false)):
  return L10n.tf("★%03d점! 기계 과부하 %d칸!", [int(details.get("score", 0)), steps])
 return L10n.tf("%03d점 → %d칸", [int(details.get("score", 0)), steps])


## 효과음 시각 [시각, 소리, dB].
static func sound_cues(result: Dictionary) -> Array:
 var cues: Array = [[HIT_AT, &"slam", -2.0]]
 if bool(result.get("details", {}).get("overload", false)):
  cues.append([SETTLE_AT, &"hero_impact", -3.0])
 else:
  cues.append([SETTLE_AT, &"good", -6.0])
 return cues


## power: 파워 게이지 세기 (0~1, 반동 연출에만 쓴다 · 점수와 무관).
func begin(result: Dictionary, power: float = 0.6) -> void:
 var details: Dictionary = result.get("details", {})
 _score = int(details.get("score", 0))
 _overload = bool(details.get("overload", false))
 _steps = int(result.get("steps", 0))
 _power = clampf(power, 0.0, 1.0)
 settled = false
 if _stage==null:_build_stage()
 apply_time(0.0)


func apply_time(t: float) -> void:
 _t = t
 settled = t >= SETTLE_AT
 if _root==null:return
 var k:=maxf(0,t-HIT_AT)
 var swing:=0.0 if t<HIT_AT else deg_to_rad(75.0)*(.6+.4*_power)*exp(-k*3.2)*cos(k*9)
 _parts.hinge.rotation.x=swing
 var reach:=smoothstep(0,HIT_AT,t)*(1-smoothstep(HIT_AT+.1,HIT_AT+.4,t))
 _parts.glove.position=Vector3(.56,1.35,lerpf(1.55,.39,reach))
 _parts.glove.visible=t<HIT_AT+.48
 _parts.led.text="%03d"%shown_score()
 var fault_age:=t-SETTLE_AT
 var glitch:=false
 for at:float in [.07,.205,.32,.515,.62]:
  if fault_age>=at and fault_age<at+.035:glitch=_overload and settled
 _parts.led.position=Vector3(-.36+(sin(t*181)*.008 if glitch else 0.0),1.67,.381)
 _parts.led_ghost.text=_parts.led.text
 _parts.led_ghost.visible=glitch;_parts.led_cuts.visible=glitch
 _parts.led_ghost.position=Vector3(-.345+sin(t*97)*.008,1.675,.380)
 _parts.led_cuts.position.y=sin(t*91)*.012 if glitch else 0.0
 var blink:=_overload and settled and int(t*8)%2==0
 _parts.led.modulate=Color("fff3b0") if blink else Color("ffcf62")
 for lamp:MeshInstance3D in _parts.lamps:
  var mat:=lamp.material_override as StandardMaterial3D
  mat.albedo_color=Color("ff333d") if blink else Color("782833")
  mat.emission_enabled=blink;mat.emission=Color("ff333d")
 preload("res://scenes/punch_machine_fault_fx.gd").apply(_parts,t-SETTLE_AT,_overload and settled)
 _root.position.x=sin(t*101)*.035*(1-smoothstep(HIT_AT,HIT_AT+.18,t)) if t>=HIT_AT else 0.0


func shown_score() -> int:
 return int(round(_score * clampf((_t - HIT_AT) / COUNT_TIME, 0.0, 1.0)))


func _build_stage() -> void:
 _stage=SubViewport.new();_stage.name="PunchMachineStage"
 _stage.size=Vector2i(SIZE*1.5);_stage.own_world_3d=true;_stage.transparent_bg=true
 _stage.msaa_3d=Viewport.MSAA_2X;_stage.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
 add_child(_stage)
 var display:=TextureRect.new();display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 display.texture=_stage.get_texture();display.size=SIZE;display.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(display)
 var world:=WorldEnvironment.new();world.environment=Environment.new()
 world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 world.environment.ambient_light_color=Color("e0ebf4");world.environment.ambient_light_energy=.65
 _stage.add_child(world)
 for entry:Array in [[Vector3(-38,-32,0),Color("fff0d7"),1.0],[Vector3(-25,135,0),Color("bccbe8"),.45]]:
  var light:=DirectionalLight3D.new();light.rotation_degrees=entry[0];light.light_color=entry[1];light.light_energy=entry[2];_stage.add_child(light)
 var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=3.3
 camera.position=Vector3(2.4,2.6,6.8);_stage.add_child(camera);camera.look_at(Vector3(0,1.15,.10));camera.current=true
 _root=Node3D.new();_stage.add_child(_root);_parts=MODEL.build(_root)
