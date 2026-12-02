## Five painted closed gates land in front, then recede before the next arrival, stop the attack, and carry into print.
## One sampled clock; gates never break or vanish when they successfully defend.
extends Control
const COUNT:=5
const SLAM_START:=.24
const SLAM_INTERVAL:=.28
const SLAM_FALL:=.16
const IMPACT_AT:=1.92
const INTRO_SECONDS:=2.68
const DIM_TARGET:=.80
const DIM_RAMP_END:=.35
const FADE_SECONDS:=.40
const GATE_PATH:="res://assets/fx/rashomon/v01/gate.png"
const SEAL_PATH:="res://assets/fx/rashomon/v01/ink_seal.png"
const PRINT=preload("res://scenes/rashomon_print.gdshader")
var _focus:=Vector2.ZERO
var _source_view:=Vector2.ONE
var _time:=0.0
var _gates:Array[TextureRect]=[]
var _attack:Node2D
var _seal:Texture2D

func setup(focus:Vector2,source_view:Vector2) -> void:
 name="RashomonStage";mouse_filter=Control.MOUSE_FILTER_IGNORE
 _focus=focus;_source_view=source_view
 _seal=TextureCache.fetch(SEAL_PATH)
 if _gates.is_empty():
  for index:int in COUNT:
   var gate:=TextureRect.new();gate.name="IronGate%d"%index
   gate.texture=TextureCache.fetch(GATE_PATH);gate.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
   gate.mouse_filter=Control.MOUSE_FILTER_IGNORE
   var ink:=ShaderMaterial.new();ink.shader=PRINT
   ink.set_shader_parameter("depth",float(index)/(COUNT-1));gate.material=ink
   add_child(gate);_gates.append(gate)
  _attack=Node2D.new();_attack.name="ReflectedAttack";add_child(_attack);_attack.draw.connect(_draw_attack)

static func slam_at(index:int) -> float:return SLAM_START+SLAM_INTERVAL*index+SLAM_FALL
static func slammed(time:float) -> int:
 var count:=0
 for index:int in COUNT:
  if time>=slam_at(index):count+=1
 return count

## Each later landing pushes older gates back one seat; retreat overlaps its descent.
static func retreat_steps(index:int,time:float) -> float:
 var steps:=0.0
 for next:int in range(index+1,COUNT):
  steps+=smoothstep(slam_at(next)-.20,slam_at(next)-.02,time)
 return steps

## The same landed frames recompose continuously into the poster; no replacement image.
static func gate_pose(index:int,time:float,view:Vector2,_target:Vector2) -> Rect2:
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var steps:=retreat_steps(index,time)
 var print_move:=smoothstep(IMPACT_AT+.26,INTRO_SECONDS+FADE_SECONDS,time)
 # Centre stays fixed horizontally; retreat shrinks the gate downwards, never upward.
 var depth_scale:=pow(.78,steps)
 var extent:=Vector2.ONE*640*ratio*depth_scale*lerpf(1.0,.92,print_move)
 var foreground_base:=view.y*lerpf(.90,.86,print_move)
 var base:=Vector2(view.x*.5,foreground_base+(1-depth_scale)*view.y*.07)
 var land:=slam_at(index);var fall:=clampf((time-(land-SLAM_FALL))/SLAM_FALL,0,1)
 var drop:=(1-fall*fall)*view.y*1.10
 var shake:=sin((time-land)*70)*5*ratio*(1-smoothstep(land,land+.18,time)) if time>=land else 0.0
 return Rect2(base-Vector2(extent.x*.5,extent.y)+Vector2(0,shake-drop),extent)

static func contact_point(view:Vector2,target:Vector2) -> Vector2:
 var front:=gate_pose(COUNT-1,IMPACT_AT,view,target)
 return front.position+front.size*Vector2(.18,.57)

func seek(time:float,view:Vector2) -> void:
 _time=time;size=view
 var target:=_focus*view/_source_view
 var printed:=smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,time)
 for index:int in _gates.size():
  var gate:=_gates[index];var frame:=gate_pose(index,time,view,target)
  gate.position=frame.position;gate.size=frame.size
  var covered:=index<COUNT-1 and time>=slam_at(index+1)
  gate.visible=time>=slam_at(index)-SLAM_FALL and not covered
  gate.modulate.a=lerpf(1.0,.52,smoothstep(INTRO_SECONDS+FADE_SECONDS,INTRO_SECONDS+FADE_SECONDS+.25,time))
  var ink:=gate.material as ShaderMaterial
  ink.set_shader_parameter("depth",1-retreat_steps(index,time)/(COUNT-1))
  ink.set_shader_parameter("printed",printed)
  ink.set_shader_parameter("print_scale",minf(view.x/1366.0,view.y/768.0))
  ink.set_shader_parameter("hit",sin(clampf((time-IMPACT_AT)/.14,0,1)*PI)*(.35 if index==COUNT-1 else .08))
 if _attack!=null:_attack.queue_redraw()
 queue_redraw()

func _ratio() -> float:return minf(size.x/1366.0,size.y/768.0)
func _target() -> Vector2:return _focus*size/_source_view

func _draw() -> void:
 var ratio:=_ratio();var alpha:=1-smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,_time)
 if alpha<=0:return
 var spread:=smoothstep(0,.24,_time)
 var front:=gate_pose(COUNT-1,IMPACT_AT,size,_target())
 var ground:=front.position+front.size*Vector2(.5,.96)
 # A painted ink seal, not a procedural dashed ellipse.
 if _seal!=null:
  PaintedFx.stamp(self,_seal,ground,Vector2(800,175)*ratio*spread,Color(1,1,1,alpha*.85))
 for index:int in COUNT:
  var land:=slam_at(index)
  if _time<land or _time>=land+.24:continue
  var puff:=clampf((_time-land)/.24,0,1)
  var frame:=gate_pose(index,land,size,_target())
  var base:=frame.position+Vector2(frame.size.x*.5,frame.size.y*.94)
  PaintedFx.stamp(self,PaintedFx.DUST,base,Vector2(frame.size.x*(.8+.6*puff),48*ratio),Color(.84,.78,.68,alpha*.65*sin(puff*PI)))

func _draw_attack() -> void:
 var ratio:=_ratio();var hit:=contact_point(size,_target())
 if _time>=1.64 and _time<IMPACT_AT:
  var t:=smoothstep(1.64,IMPACT_AT,_time)
  var from:=Vector2(-60,hit.y-110*ratio);var head:=from.lerp(hit,t)
  var tail:=head.move_toward(from,300*ratio)
  PaintedFx.streak(_attack,tail,head,28*ratio,Color(1,.28,.12,1))
  PaintedFx.streak(_attack,tail,head,9*ratio,Color(1,.91,.6,.9))
 if _time>=IMPACT_AT and _time<IMPACT_AT+.42:
  var t:=clampf((_time-IMPACT_AT)/.42,0,1)
  var reflected:=Vector2(-80,hit.y-260*ratio)
  var head:=hit.lerp(reflected,1-pow(1-t,2))
  var tail:=head.move_toward(hit,190*ratio)
  PaintedFx.streak(_attack,tail,head,18*ratio,Color(1,.82,.35,1-t))
  var flash:=1-smoothstep(0,.14,_time-IMPACT_AT)
  PaintedFx.stamp(_attack,PaintedFx.IMPACT,hit,Vector2(90,110)*ratio,Color(1,.87,.6,flash),-.3)
  # The attack shatters; these are short light fragments, never iron door debris.
  for index:int in 7:
   var direction:=Vector2(-1,-.9+index*.28).normalized()
   var at:=hit+direction*(45+110*t)*ratio
   PaintedFx.streak(_attack,at-direction*24*ratio,at,5*ratio,Color(1,.87,.55,(1-t)*.8))
