extends SceneTree
const STAGE=preload("res://scenes/rashomon_stage.gd")
var checks:=0
var failures:Array[String]=[]
func expect(ok:bool,note:String) -> void:
 checks+=1
 if not ok:failures.append(note)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 L10n.install();ReleaseGate.preview=true
 var stage:=STAGE.new();root.add_child(stage);stage.setup(Vector2(683,335),Vector2(1366,768))
 expect(STAGE.COUNT==5 and is_equal_approx(STAGE.IMPACT_AT,1.92) and is_equal_approx(STAGE.INTRO_SECONDS,2.68),"planned clock preserved")
 for view:Vector2 in [Vector2(1366,768),Vector2(844,390)]:
  for index:int in 5:
   var land:float=STAGE.slam_at(index)
   expect(STAGE.slammed(land-.001)==index and STAGE.slammed(land)==index+1,"one landing per slam cue")
   stage.seek(land,view)
   expect(stage._gates[index].visible,"gate present when it lands")
   var landing:=STAGE.gate_pose(index,land,view,Vector2(683,335)*view/Vector2(1366,768))
   var first:=STAGE.gate_pose(0,STAGE.slam_at(0),view,Vector2(683,335)*view/Vector2(1366,768))
   expect(landing.is_equal_approx(first),"every gate lands in the same full-size foreground seat")
   expect(is_equal_approx(landing.get_center().x,view.x*.5),"foreground landing is screen-centred")
   expect(landing.size.y>=view.y*.80,"foreground gate is large, not a small side prop")
   for at:float in [land-.05,land+.10,1.70,2.40,3.40]:
    var pose:=STAGE.gate_pose(index,at,view,Vector2(100,200))
    expect(is_equal_approx(pose.get_center().x,view.x*.5),"retreat/drop/print share central axis even with off-centre board focus")
   if index<4:
    var later:=STAGE.gate_pose(index,STAGE.slam_at(index+1)-.02,view,Vector2(683,335)*view/Vector2(1366,768))
    expect(later.size.x<landing.size.x and later.end.y>landing.end.y and later.get_center().y>landing.get_center().y,"landed gate shrinks and recedes downwards before next landing")
    expect(STAGE.retreat_steps(index,land+.04)==0,"brief grounded hold before retreat")
   expect(stage._gates[index].position.y>STAGE.gate_pose(index,land-.10,view,Vector2(683,335)*view/Vector2(1366,768)).position.y,"gate descends to ground")
  stage.seek(1.7,view)
  var count:=0
  for gate:TextureRect in stage._gates:
   if gate.visible:count+=1
  expect(count==1 and stage._gates[4].visible,"front gate fully occludes all four receded gates")
  stage.seek(2.4,view)
  for gate:TextureRect in stage._gates:expect(is_instance_valid(gate) and gate.texture!=null,"defense keeps all five gates intact behind front gate")
  var frame:=stage._gates[4].get_rect()
  stage.seek(4,view);stage.seek(2.4,view)
  expect(stage._gates[4].get_rect()==frame,"backward seek restores exact frame")
  stage.seek(3.08,view);var final_pose:=stage._gates[4].get_rect();stage.seek(4,view)
  expect(stage._gates[4].get_rect()==final_pose,"same final gate carries into poster")
  for gate:TextureRect in stage._gates:
   expect(Rect2(Vector2.ZERO,view).encloses(gate.get_rect()),"gate remains in PC/mobile viewport")
   expect(is_equal_approx(gate.material.get_shader_parameter("printed"),1),"each gate has print treatment")
 expect(stage._gates[4].visible and not stage._gates[3].visible,"poster shows only the foremost gate")
 expect(stage.get_child_count()==6,"five copies of one art plus one shared attack layer")
 var contact:=STAGE.contact_point(Vector2(1366,768),Vector2(683,335))
 expect(STAGE.gate_pose(4,STAGE.IMPACT_AT,Vector2(1366,768),Vector2(683,335)).has_point(contact),"attack contact belongs to front gate")
 stage.free()
 var plan:=PresentationAudio.victory_plan("LAW_10",0,4,false);var events:Array=[]
 for cue:Dictionary in plan:events.append(cue.event)
 expect(events.count(&"rashomon_slam")==5 and events.count(&"rashomon_deflect")==1,"five dedicated slams and one deflection cue")
 expect(Sfx.SYNTH.has(&"rashomon_slam") and Sfx.SYNTH.has(&"rashomon_deflect"),"dedicated sounds resolve")
 var state:=GameState.new();state.setup([1,2] as Array[int],4321)
 var rng_before:int=state.rng.state;var snapshot:=TurnSnapshot.capture(state).data
 var cut:=VictoryCutscene.new();root.add_child(cut)
 cut.setup(VictoryCutscene.MODE_LAW,Color("c92a2a"),AvatarCombatArt.texture(&"avatar_01",&"victory"),null,"","","방어 5회 성공","미리보기")
 cut.set_law_context("LAW_10",Vector2(683,335),&"avatar_01","미리보기",1)
 cut.play();cut.set_process(false)
 expect(cut._prelude._board_stage.get_script()==STAGE,"actual LAW10 uses painted gates")
 for t:float in [0.0,.5,1.6,1.9,2.2,3.4,.7]:
  cut._spot_view=-1;cut._intro_view=t if t<STAGE.INTRO_SECONDS else -1;cut.set_time(t-STAGE.INTRO_SECONDS)
 expect(state.rng.state==rng_before and TurnSnapshot.capture(state).data==snapshot,"sampling leaves simulation and RNG intact")
 var completed:=[0];cut.completed.connect(func() -> void:completed[0]+=1)
 cut.cancel();cut.cancel();expect(completed[0]==1 and not cut.active,"reset/skip completes once")
 cut.free()
 for note:String in failures:printerr("RASHOMON_ART_FAIL ",note)
 if failures.is_empty():print("RASHOMON_ART_OK: %d checks"%checks)
 quit(0 if failures.is_empty() else 1)
