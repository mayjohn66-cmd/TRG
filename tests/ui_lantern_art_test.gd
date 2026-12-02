extends SceneTree
const STAGE=preload("res://scenes/jack_o_lantern_stage.gd")
var checks:=0
var failures:Array[String]=[]
func expect(ok:bool,note:String) -> void:
 checks+=1
 if not ok:failures.append(note)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 L10n.install();ReleaseGate.preview=true
 var stage:=STAGE.new();root.add_child(stage);stage.setup(Vector2(683,335),Vector2(1366,768))
 expect(STAGE.COUNT==6 and is_equal_approx(STAGE.IMPACT_AT,2.18) and is_equal_approx(STAGE.INTRO_SECONDS,2.78),"spec clock preserved")
 for view:Vector2 in [Vector2(1366,768),Vector2(844,390)]:
  for i:int in 6:
   var time:float=STAGE.merge_at(i)
   expect(STAGE.merged(time-.001)==i and STAGE.merged(time)==i+1,"one merge per arrival")
   stage.seek(time,view)
   expect(not stage._flying[i].visible,"arrived pumpkin disappears")
   var endpoint:=STAGE.flying_center(i,time,view,Vector2(683,335)*view/Vector2(1366,768))
   expect(endpoint.distance_to(stage._hero.get_rect().get_center())<.01,"arrival meets actual hero")
  stage.seek(1.60,view)
  expect(STAGE.eye_glow(1.60)>0 and is_zero_approx(STAGE.mouth_glow(1.60)),"eyes light before mouth")
  var frame:=stage._hero.get_rect()
  stage.seek(4.0,view);stage.seek(1.60,view)
  expect(stage._hero.get_rect()==frame,"backward seek restores frame")
  stage.seek(STAGE.INTRO_SECONDS,view);var final_pose:=stage._hero.get_rect()
  stage.seek(4.0,view)
  expect(stage._hero.visible and stage._hero.get_rect()==final_pose,"final frame carries unchanged into poster")
  expect(is_equal_approx(stage._hero.material.get_shader_parameter("printed"),1.0),"poster has ink treatment")
  expect(Rect2(Vector2.ZERO,view).encloses(final_pose),"hero remains inside PC/mobile frame")
 expect(stage._flying.size()==6 and stage.get_child_count()==7,"bounded reuse with one texture")
 stage.free()
 var state:=GameState.new();state.match_rules={"board":"ghost_swamp"};state.setup([1,2] as Array[int],4321)
 var rng_before:int=state.rng.state;var snapshot:=TurnSnapshot.capture(state).data
 var cut:=VictoryCutscene.new();root.add_child(cut)
 cut.setup(VictoryCutscene.MODE_LAW,Color("ff8c1a"),AvatarCombatArt.texture(&"avatar_01",&"victory"),null,"","","호박밭 6회 수확","미리보기")
 cut.set_law_context("LAW_02",Vector2(683,335),&"avatar_01","미리보기",1)
 cut.play();cut.set_process(false)
 expect(cut._prelude._board_stage.get_script()==STAGE,"real victory uses painted lantern stage")
 for t:float in [0.0,1.1,1.8,2.3,3.4,1.1]:
  cut._spot_view=-1;cut._intro_view=t if t<STAGE.INTRO_SECONDS else -1
  cut.set_time(t-STAGE.INTRO_SECONDS)
 expect(state.rng.state==rng_before and TurnSnapshot.capture(state).data==snapshot,"visual sampling changes neither simulation nor RNG")
 var completed:=[0];cut.completed.connect(func() -> void:completed[0]+=1)
 cut.cancel();cut.cancel();expect(completed[0]==1 and not cut.active,"skip/reset completes once")
 cut.free()
 for note:String in failures:printerr("LANTERN_ART_FAIL ",note)
 if failures.is_empty():print("LANTERN_ART_OK: %d checks"%checks)
 quit(0 if failures.is_empty() else 1)
