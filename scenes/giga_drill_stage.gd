## Board eruption -> upward escape -> sky ending. Read-only live-board context.
extends Control
const MERGE_END:=1.35
const IMPACT_AT:=1.96
const INTRO_SECONDS:=2.72
const SKY_EXIT:=3.52
const FADE_SECONDS:=.40
const DIM_TARGET:=.42
const DIM_RAMP_END:=.35
const TIP_V:=67.0/512.0
const DRILL_PATH:="res://assets/fx/giga_drill/v01/drill.png"
const HOLE_PATH:="res://assets/fx/giga_drill/v02/board_hole.png"
const SKY_PATH:="res://assets/fx/giga_drill/v02/sky.png"
const PRINT=preload("res://scenes/giga_drill_print.gdshader")
const SKY_PRINT=preload("res://scenes/giga_sky_print.gdshader")
var _focus:=Vector2.ZERO
var _source_view:=Vector2.ONE
var _time:=0.0
var _drill:TextureRect
var _sky:TextureRect
var _hole:TextureRect
var _lip:TextureRect
var _pawns:Array[TextureRect]=[]
var _pieces:Array[TextureRect]=[]
var _spiral:Node2D
var _board_context:=false
var _board_ref:WeakRef

func picture(texture:Texture2D,label:String) -> TextureRect:
 var node:=TextureRect.new();node.name=label;node.texture=texture
 node.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 add_child(node);return node

func setup(focus:Vector2,source_view:Vector2) -> void:
 name="GigaDrillStage";mouse_filter=Control.MOUSE_FILTER_IGNORE
 _focus=focus;_source_view=source_view
 if _drill!=null:return
 _sky=picture(TextureCache.fetch(SKY_PATH),"CarriedSkyEnding");_sky.modulate.a=0
 _sky.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 var sky_ink:=ShaderMaterial.new();sky_ink.shader=SKY_PRINT;_sky.material=sky_ink
 var hole:=TextureCache.fetch(HOLE_PATH)
 _hole=picture(hole,"BoardRupture");_hole.hide()
 var basic:=PawnArt.load_sprite([PawnArt.BASIC_PATH]);var art:=AtlasTexture.new();art.atlas=basic.texture;art.region=basic.region
 for index:int in 3:_pawns.append(picture(art,"StackPawn%d"%index))
 _drill=picture(TextureCache.fetch(DRILL_PATH),"AscendingGoldenDrill")
 var ink:=ShaderMaterial.new();ink.shader=PRINT;_drill.material=ink
 var lip:=AtlasTexture.new();lip.atlas=hole;lip.region=Rect2(0,hole.get_height()*.55,hole.get_width(),hole.get_height()*.45)
 _lip=picture(lip,"ForegroundBoardLip");_lip.hide()
 for index:int in 6:_pieces.append(picture(null,"BoardFragment%d"%index))
 _set_piece_art()
 _spiral=Node2D.new();_spiral.name="SpiralEnergy";add_child(_spiral);_spiral.draw.connect(_draw_spiral)

## Only read artwork and its screen centre. No board node/state is hidden, moved or edited.
func set_board_context(board:Node) -> void:
 _source_view=get_viewport_rect().size
 _focus=board.get_global_transform_with_canvas()*(board._surface_project(Vector2.ONE*.5)+board._off_center)
 _board_context=true;_board_ref=weakref(board)
 _set_piece_art()

func _set_piece_art() -> void:
 var texture:=TextureCache.fetch(HOLE_PATH)
 var dim:=texture.get_size()
 # Real splintered wooden rim cutouts, not flat rectangular surface-color chips.
 var regions:Array[Rect2]=[Rect2(.18,.12,.16,.23),Rect2(.42,.08,.14,.22),Rect2(.68,.12,.16,.23),Rect2(.12,.58,.17,.25),Rect2(.42,.70,.17,.22),Rect2(.69,.57,.17,.26)]
 for index:int in _pieces.size():
  var atlas:=AtlasTexture.new();atlas.atlas=texture
  atlas.region=Rect2(regions[index].position*dim,regions[index].size*dim)
  _pieces[index].texture=atlas

static func sky_alpha(time:float) -> float:return smoothstep(IMPACT_AT+.24,INTRO_SECONDS,time)

static func drill_frame(time:float,view:Vector2,ground:Vector2) -> Rect2:
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var flight:=clampf((time-IMPACT_AT)/(SKY_EXIT-IMPACT_AT),0,1)
 var height:=lerpf(380,32,smoothstep(0,1,flight))*ratio
 var tip_y:=lerpf(ground.y,-64*ratio,pow(flight,.75))
 var x:=lerpf(ground.x,view.x*.5,smoothstep(0,.65,flight))
 var extent:=Vector2(height*320/512,height)
 return Rect2(Vector2(x-extent.x*.5,tip_y-height*TIP_V),extent)

func seek(time:float,view:Vector2) -> void:
 _time=time;size=view
 if _drill==null:return
 if _board_ref!=null and _board_ref.get_ref()!=null:
  var board:Node=_board_ref.get_ref()
  _source_view=get_viewport_rect().size
  _focus=board.get_global_transform_with_canvas()*(board._surface_project(Vector2.ONE*.5)+board._off_center)
 var ratio:=minf(view.x/1366.0,view.y/768.0)
 var ground:=_focus*view/_source_view
 var sky:=sky_alpha(time)
 _sky.size=view;_sky.position=Vector2.ZERO;_sky.modulate.a=sky
 (_sky.material as ShaderMaterial).set_shader_parameter("printed",smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,time))
 var merge:=smoothstep(.45,MERGE_END,time)
 for index:int in 3:
  var pawn:=_pawns[index];pawn.size=Vector2.ONE*70*ratio
  pawn.position=ground-Vector2(pawn.size.x*.5,pawn.size.y+46*index*ratio)+Vector2(0,25*merge*ratio)
  pawn.visible=time<MERGE_END
  pawn.modulate=Color([Color("ef96b5"),Color("95c9ee"),Color("ffe09c")][index],(1-merge)*smoothstep(0,.18,time))
 var open:=smoothstep(IMPACT_AT,IMPACT_AT+.12,time)
 var hole_size:=Vector2(255,96)*ratio*lerpf(.45,1,open)
 var hole_pos:=ground-hole_size*.5
 for part:TextureRect in [_hole,_lip]:part.visible=time>=IMPACT_AT;part.modulate.a=1-sky
 _hole.position=hole_pos;_hole.size=hole_size
 _lip.position=hole_pos+Vector2(0,hole_size.y*.55);_lip.size=hole_size*Vector2(1,.45)
 var frame:=drill_frame(time,view,ground)
 _drill.position=frame.position;_drill.size=frame.size
 _drill.visible=time>=IMPACT_AT and time<SKY_EXIT
 var ink:=_drill.material as ShaderMaterial
 ink.set_shader_parameter("printed",smoothstep(INTRO_SECONDS,INTRO_SECONDS+FADE_SECONDS,time)*.45)
 ink.set_shader_parameter("print_scale",ratio)
 ink.set_shader_parameter("spin",sin(time*32)*.004*(1-sky))
 ink.set_shader_parameter("ground_y",ground.y/view.y)
 ink.set_shader_parameter("ground_clip",1-smoothstep(INTRO_SECONDS,INTRO_SECONDS+.08,time))
 var t:=clampf((time-IMPACT_AT)/.60,0,1)
 for index:int in 6:
  var piece:=_pieces[index];piece.size=Vector2(36,26)*ratio
  var angle:=index*TAU/6
  piece.position=ground+Vector2(cos(angle)*(20+95*t),sin(angle)*25-100*t+100*t*t)*ratio-piece.size*.5
  piece.pivot_offset=piece.size*.5;piece.rotation=t*(index-2.5)*.55
  piece.visible=time>=IMPACT_AT and time<IMPACT_AT+.60
  piece.modulate.a=(1-smoothstep(.55,1,t))*(1-sky)
 _spiral.queue_redraw();queue_redraw()

func _draw_spiral() -> void:
 var ratio:=minf(size.x/1366.0,size.y/768.0)
 var alpha:=smoothstep(0,.25,_time)*(1-smoothstep(IMPACT_AT,IMPACT_AT+.15,_time))
 if alpha<=0:return
 var base:=_focus*size/_source_view
 var merge:=smoothstep(.45,MERGE_END,_time)
 for band:int in 2:
  var points:=PackedVector2Array()
  for index:int in 65:
   var k:=index/64.0;var angle:=_time*9+k*TAU*2.2+band*PI
   points.append(base+Vector2(cos(angle)*lerpf(65,40,merge)*(1-.4*k),-k*lerpf(170,16,merge)+sin(angle)*10)*ratio)
  _spiral.draw_polyline(points,Color(Color("2f9e44") if band==0 else Color("fcc419"),alpha*.85),5*ratio,true)

func _draw() -> void:
 if _time>=IMPACT_AT and _time<IMPACT_AT+.10:
  var flash:=1-smoothstep(IMPACT_AT,IMPACT_AT+.10,_time)
  draw_rect(Rect2(Vector2.ZERO,size),Color(1,.94,.65,flash*.25))
