## User-approved sequence: one pumpkin is carved, then lit, then enlarged into the same print.
## Pure seek sampling: no gather/accumulation stage, timers, RNG or simulation changes.
extends Control
const LANTERN_PATH := "res://assets/fx/jack_o_lantern/v01/lantern.png"
const PLAIN_PATH := "res://assets/fx/jack_o_lantern/v02/uncarved.png"
const MASK_PATH := "res://assets/fx/jack_o_lantern/v02/carve_mask.png"
const INK_SHADER = preload("res://scenes/jack_o_lantern_print.gdshader")
const CARVE_AT: Array[float] = [.42,.82,1.20]
const CARVE_DURATION: Array[float] = [.18,.18,.28]
const FACE_CENTERS: Array[Vector2] = [Vector2(.33,.47),Vector2(.66,.49),Vector2(.50,.70)]
const IGNITE_AT := 1.72
const IMPACT_AT := 2.18 ## Kept as the shared prelude handoff signal; no explosion.
const INTRO_SECONDS := 2.78
const GROW_AT := 2.08
const GROW_END := 3.18
const PRINT_AT := 2.63
const DIM_TARGET := .80
const DIM_RAMP_END := .40
const FADE_SECONDS := .40
var _focus := Vector2.ZERO
var _source_view := Vector2.ONE
var _time := 0.0
var _hero: TextureRect
var _chips: Array[TextureRect] = []

func setup(focus: Vector2, source_view: Vector2) -> void:
 name="JackOLanternStage";mouse_filter=Control.MOUSE_FILTER_IGNORE
 _focus=focus;_source_view=source_view
 if _hero==null:
  _hero=_picture();_hero.name="CarriedLanternPrint";add_child(_hero)
  for index:int in 3:
   var chip:=_picture();chip.name="CarvedSkin%d"%index
   (chip.material as ShaderMaterial).set_shader_parameter("chip",index)
   add_child(chip);_chips.append(chip)

func _picture() -> TextureRect:
 var picture:=TextureRect.new();picture.texture=TextureCache.fetch(PLAIN_PATH)
 picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var ink:=ShaderMaterial.new();ink.shader=INK_SHADER
 ink.set_shader_parameter("carved_art",TextureCache.fetch(LANTERN_PATH))
 ink.set_shader_parameter("carve_mask",TextureCache.fetch(MASK_PATH))
 picture.material=ink
 return picture

static func carve_progress(index:int,time:float) -> float:
 return smoothstep(CARVE_AT[index],CARVE_AT[index]+CARVE_DURATION[index],time)

static func flame_glow(time:float) -> float:
 return smoothstep(IGNITE_AT,2.08,time)

## After ignition, one continuous framing move crosses the intro/poster boundary.
static func hero_frame(time:float,view:Vector2,target:Vector2) -> Rect2:
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var enter:=smoothstep(.04,.28,time)
 var grow:=smoothstep(GROW_AT,GROW_END,time)
 var extent:=Vector2.ONE*lerpf(380,620,grow)*ratio
 var center:=target-Vector2(0,70)*ratio+Vector2(0,16*(1-enter))*ratio
 center=center.lerp(view*Vector2(.40,.42),grow)
 center.x=clampf(center.x,extent.x*.5+12*ratio,view.x-extent.x*.5-12*ratio)
 center.y=clampf(center.y,extent.y*.5+12*ratio,view.y-extent.y*.5-12*ratio)
 return Rect2(center-extent*.5,extent)

func seek(time:float,view:Vector2) -> void:
 _time=time;size=view
 if _hero==null:return
 var frame:=hero_frame(time,view,_focus*view/_source_view)
 var printed:=smoothstep(PRINT_AT,GROW_END,time)
 _hero.position=frame.position;_hero.size=frame.size;_hero.visible=time>=.04
 _hero.modulate.a=smoothstep(.04,.22,time)*lerpf(1.0,.48,smoothstep(GROW_END,GROW_END+.25,time))
 var ink:=_hero.material as ShaderMaterial
 ink.set_shader_parameter("cuts",Vector3(carve_progress(0,time),carve_progress(1,time),carve_progress(2,time)))
 ink.set_shader_parameter("flame",flame_glow(time)*(1-.025*sin(time*27)*(1-printed)))
 ink.set_shader_parameter("printed",printed)
 ink.set_shader_parameter("print_scale",minf(view.x/1366.0,view.y/768.0))
 for index:int in 3:
  var chip:=_chips[index]
  var start:=CARVE_AT[index]+CARVE_DURATION[index]
  var fall:=clampf((time-start)/.30,0,1)
  chip.visible=time>=start and time<start+.30
  chip.size=frame.size;chip.pivot_offset=frame.size*FACE_CENTERS[index]
  var side:float=-1 if index==0 else 1
  chip.position=frame.position+Vector2(side*34*fall,95*fall*fall)*minf(view.x/1366.0,view.y/768.0)
  chip.rotation=side*.55*fall
  chip.modulate.a=1-smoothstep(.35,1,fall)
 queue_redraw()
