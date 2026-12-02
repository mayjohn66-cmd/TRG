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
 expect(STAGE.CARVE_AT.size()==3 and STAGE.CARVE_AT[2]+STAGE.CARVE_DURATION[2]<STAGE.IGNITE_AT,"all cuts finish before ignition")
 expect(is_equal_approx(STAGE.INTRO_SECONDS,2.78),"shared prelude length preserved")
 for view:Vector2 in [Vector2(1366,768),Vector2(844,390)]:
  stage.seek(.30,view)
  var extent:=stage._hero.size
  expect(stage._hero.material.get_shader_parameter("cuts")==Vector3.ZERO,"entire face starts uncarved")
  expect(is_zero_approx(stage._hero.material.get_shader_parameter("flame")),"plain pumpkin starts dark")
  for i:int in 3:
   var start:float=STAGE.CARVE_AT[i]
   stage.seek(start,view)
   expect(is_zero_approx(STAGE.carve_progress(i,start)),"cut does not preappear")
   stage.seek(start+STAGE.CARVE_DURATION[i]+.01,view)
   expect(is_equal_approx(STAGE.carve_progress(i,stage._time),1),"cut completes")
   expect(stage._chips[i].visible,"removed skin falls after cut completes")
   expect(is_zero_approx(STAGE.flame_glow(stage._time)),"carved cavity remains unlit")
   expect(stage._hero.size==extent,"carving never grows pumpkin")
  stage.seek(1.65,view)
  expect(stage._hero.material.get_shader_parameter("cuts")==Vector3.ONE and is_zero_approx(STAGE.flame_glow(1.65)),"brief completed dark face pause")
  stage.seek(2.10,view)
  expect(stage._hero.material.get_shader_parameter("flame")>.95,"light comes after all carving")
  var frame:=stage._hero.get_rect()
  stage.seek(4.0,view);stage.seek(2.10,view)
  expect(stage._hero.get_rect()==frame,"backward seek restores frame")
  stage.seek(STAGE.GROW_AT,view)
  expect(stage._hero.size==extent,"zoom starts only after ignition")
  var previous:=extent.x
  for time:float in [2.3,2.6,2.9,STAGE.GROW_END]:
   stage.seek(time,view)
   expect(stage._hero.size.x>previous,"zoom continues across poster handoff")
   previous=stage._hero.size.x
  stage.seek(STAGE.INTRO_SECONDS-.001,view);var before:=stage._hero.get_rect()
  stage.seek(STAGE.INTRO_SECONDS+.001,view)
  expect(stage._hero.position.distance_to(before.position)<2 and stage._hero.size.distance_to(before.size)<2,"no jump at cutscene boundary")
  stage.seek(STAGE.GROW_END,view);var final_pose:=stage._hero.get_rect()
  stage.seek(4.0,view)
  expect(stage._hero.visible and stage._hero.get_rect()==final_pose,"enlarged pumpkin holds its final print pose")
  expect(is_equal_approx(stage._hero.material.get_shader_parameter("printed"),1.0),"poster has ink treatment")
  expect(Rect2(Vector2.ZERO,view).encloses(final_pose),"hero remains inside PC/mobile frame")
  for chip:TextureRect in stage._chips:expect(not chip.visible,"skin pieces gone before poster")
 expect(stage.get_child_count()==4,"one pumpkin plus three cutouts, no incoming pumpkins")
 stage.free()
 var state:=GameState.new();state.match_rules={"board":"ghost_swamp"};state.setup([1,2] as Array[int],4321)
 var plan:=PresentationAudio.victory_plan("LAW_02",0,4,false)
 var events:Array=[]
 for cue:Dictionary in plan:events.append(cue.event)
 expect(events.count(&"lantern_carve")==3 and events.count(&"lantern_ignite")==1,"three carve cues then single ignition")
 expect(not events.has(&"pumpkin_gather") and not events.has(&"lantern_burst") and not events.has(&"spirit_orb_gather"),"no gathering or explosion cue")
 expect(Sfx.SYNTH.has(&"lantern_carve"),"dedicated short carving sound exists")
 var rng_before:int=state.rng.state;var snapshot:=TurnSnapshot.capture(state).data
 var cut:=VictoryCutscene.new();root.add_child(cut)
 cut.setup(VictoryCutscene.MODE_LAW,Color("ff8c1a"),AvatarCombatArt.texture(&"avatar_01",&"victory"),null,"","","호박밭 6회 수확","미리보기")
 cut.set_law_context("LAW_02",Vector2(683,335),&"avatar_01","미리보기",1)
 cut.play();cut.set_process(false)
 expect(cut._prelude._board_stage.get_script()==STAGE,"real victory uses carving stage")
 for t:float in [0.0,.7,1.1,1.6,2.1,3.4,1.1]:
  cut._spot_view=-1;cut._intro_view=t if t<STAGE.INTRO_SECONDS else -1;cut.set_time(t-STAGE.INTRO_SECONDS)
 expect(state.rng.state==rng_before and TurnSnapshot.capture(state).data==snapshot,"sampling changes neither simulation nor RNG")
 var completed:=[0];cut.completed.connect(func() -> void:completed[0]+=1)
 cut.cancel();cut.cancel();expect(completed[0]==1 and not cut.active,"skip/reset completes once")
 cut.free()
 for note:String in failures:printerr("LANTERN_ART_FAIL ",note)
 if failures.is_empty():print("LANTERN_ART_OK: %d checks"%checks)
 quit(0 if failures.is_empty() else 1)
