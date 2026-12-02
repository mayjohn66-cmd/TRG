## Three actual pawn illustrations merge into one painted drill; its tip breaks the finish ceiling.
## Same drill and pose continue into the victory print. No timer, RNG or gameplay mutation.
extends Control
const MERGE_END:=1.35
const IMPACT_AT:=1.96
const INTRO_SECONDS:=2.72
const FADE_SECONDS:=.40
const DIM_TARGET:=.78
const DIM_RAMP_END:=.35
const TIP_V:=67.0/512.0 ## Measured opaque gold tip in the normalized native artwork.
const DRILL_PATH:="res://assets/fx/giga_drill/v01/drill.png"
const CEILING_PATH:="res://assets/fx/giga_drill/v01/ceiling.png"
const PRINT=preload("res://scenes/giga_drill_print.gdshader")
var _focus:=Vector2.ZERO
var _source_view:=Vector2.ONE
var _time:=0.0
var _drill:TextureRect
var _pawns:Array[TextureRect]=[]
var _walls:Array[TextureRect]=[]
var _pieces:Array[TextureRect]=[]
var _spiral:Node2D

func picture(texture:Texture2D,label:String) -> TextureRect:
 var node:=TextureRect.new();node.name=label;node.texture=texture
 node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(node);return node

func setup(focus:Vector2,source_view:Vector2) -> void:
 name="GigaDrillStage";mouse_filter=Control.MOUSE_FILTER_IGNORE
 _focus=focus;_source_view=source_view
 if _drill!=null:return
 var wall:=TextureCache.fetch(CEILING_PATH)
 var region:=PaintedFx.region(wall)
 for index:int in 3:
  var fractions:Vector2=[Vector2(0,.36),Vector2(.36,.28),Vector2(.64,.36)][index]
  var atlas:=AtlasTexture.new();atlas.atlas=wall
  atlas.region=Rect2(region.position+Vector2(region.size.x*fractions.x,0),Vector2(region.size.x*fractions.y,region.size.y))
  _walls.append(picture(atlas,"Ceiling%d"%index))
 var basic:=PawnArt.load_sprite([PawnArt.BASIC_PATH])
 var art:=AtlasTexture.new();art.atlas=basic.texture;art.region=basic.region
 for index:int in 3:_pawns.append(picture(art,"StackPawn%d"%index))
 _drill=picture(TextureCache.fetch(DRILL_PATH),"CarriedGoldenDrill")
 var ink:=ShaderMaterial.new();ink.shader=PRINT;_drill.material=ink
 for index:int in 6:
  var atlas:=AtlasTexture.new();atlas.atlas=wall
  atlas.region=Rect2(region.position+Vector2(region.size.x*(.36+float(index%3)*.28/3),region.size.y*.5*(index/3)),Vector2(region.size.x*.28/3,region.size.y*.5))
  _pieces.append(picture(atlas,"CeilingFragment%d"%index))
 _spiral=Node2D.new();_spiral.name="SpiralEnergy";add_child(_spiral);_spiral.draw.connect(_draw_spiral)

static func wall_frame(view:Vector2) -> Rect2:
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var extent:=Vector2(880,120)*ratio
 return Rect2(Vector2(view.x*.5-extent.x*.5,view.y*.28-extent.y),extent)

## Tip contact is solved from the painted source padding, not guessed from its base.
static func drill_frame(time:float,view:Vector2) -> Rect2:
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var wall:=wall_frame(view)
 var height:=330*ratio
 var resting_tip:=view.y*.82-height*(1-TIP_V)
 var rise:=smoothstep(MERGE_END,IMPACT_AT,time)
 var tip_y:=lerpf(resting_tip,wall.end.y,rise*rise)
 if time>IMPACT_AT:
  tip_y=lerpf(wall.end.y,maxf(32*ratio,wall.position.y-35*ratio),smoothstep(IMPACT_AT,2.38,time))
 var poster:=smoothstep(2.38,INTRO_SECONDS+FADE_SECONDS,time)
 height=lerpf(height,460*ratio,poster)
 tip_y=lerpf(tip_y,view.y*.10,poster)
 var extent:=Vector2(height*320/512,height)
 var x:=lerpf(view.x*.5,view.x*.40,poster)
 return Rect2(Vector2(x-extent.x*.5,tip_y-height*TIP_V),extent)

func seek(time:float,view:Vector2) -> void:
 _time=time;size=view
 if _drill==null:return
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var merge:=smoothstep(.45,MERGE_END,time)
 for index:int in 3:
  var pawn:=_pawns[index];pawn.size=Vector2.ONE*90*ratio
  pawn.position=Vector2(view.x*.5-pawn.size.x*.5,view.y*.82-pawn.size.y-62*index*ratio-8*sin(merge*PI)*ratio)
  pawn.visible=time<MERGE_END
  pawn.modulate=Color([Color("ef96b5"),Color("95c9ee"),Color("ffe09c")][index],(1-merge)*smoothstep(0,.18,time))
 var frame:=drill_frame(time,view)
 _drill.position=frame.position;_drill.size=frame.size
 _drill.visible=time>=.45
 _drill.modulate.a=merge*lerpf(1.0,.5,smoothstep(INTRO_SECONDS+FADE_SECONDS,INTRO_SECONDS+FADE_SECONDS+.2,time))
 var ink:=_drill.material as ShaderMaterial
 ink.set_shader_parameter("printed",smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,time))
 ink.set_shader_parameter("print_scale",ratio)
 ink.set_shader_parameter("spin",sin(time*32)*.004*(1-smoothstep(IMPACT_AT,2.4,time)))
 var wall:=wall_frame(view)
 for index:int in 3:
  var fractions:Vector2=[Vector2(0,.36),Vector2(.36,.28),Vector2(.64,.36)][index]
  _walls[index].position=wall.position+Vector2(wall.size.x*fractions.x,0)
  _walls[index].size=wall.size*Vector2(fractions.y,1)
  _walls[index].visible=time<IMPACT_AT or index!=1
  _walls[index].modulate.a=1-smoothstep(IMPACT_AT+.20,INTRO_SECONDS,time)
 var t:=clampf((time-IMPACT_AT)/.60,0,1)
 for index:int in 6:
  var piece:=_pieces[index];piece.size=wall.size*Vector2(.28/3,.5)
  var origin:=wall.position+Vector2(wall.size.x*(.36+float(index%3)*.28/3),wall.size.y*.5*(index/3))
  var side:float=-1 if index%3<1 else 1
  piece.position=origin+Vector2(side*(80+index%3*35)*t,-(120+index%2*65)*t+125*t*t)*ratio
  piece.pivot_offset=piece.size*.5;piece.rotation=side*t*(.6+.2*index)
  piece.visible=time>=IMPACT_AT and time<IMPACT_AT+.60
  piece.modulate.a=1-smoothstep(.55,1,t)
 _spiral.queue_redraw();queue_redraw()

func _draw_spiral() -> void:
 var ratio:=minf(size.x/1366.0,size.y/768.0)
 var alpha:=smoothstep(0,.25,_time)*(1-smoothstep(MERGE_END,MERGE_END+.16,_time))
 if alpha<=0:return
 var base:=Vector2(size.x*.5,size.y*.82)
 for band:int in 2:
  var points:=PackedVector2Array()
  for index:int in 65:
   var k:=index/64.0;var angle:=_time*9+k*TAU*2.2+band*PI
   points.append(base+Vector2(cos(angle)*(72-30*k),-k*230+sin(angle)*12)*ratio)
  _spiral.draw_polyline(points,Color(Color("2f9e44") if band==0 else Color("fcc419"),alpha*.85),6*ratio,true)
  _spiral.draw_polyline(points,Color(Color("b2f2bb") if band==0 else Color("fff3bf"),alpha*.5),2*ratio,true)

func _draw() -> void:
 if _time>=IMPACT_AT and _time<IMPACT_AT+.12:
  var flash:=1-smoothstep(IMPACT_AT,IMPACT_AT+.12,_time)
  draw_rect(Rect2(Vector2.ZERO,size),Color(1,.94,.65,flash*.45))
