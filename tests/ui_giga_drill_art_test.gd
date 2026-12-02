extends SceneTree
const STAGE=preload("res://scenes/giga_drill_stage.gd")
var checks:=0
var failures:Array[String]=[]
func expect(ok:bool,note:String) -> void:
 checks+=1
 if not ok:failures.append(note)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 L10n.install();ReleaseGate.preview=true
 var stage:=STAGE.new();root.add_child(stage);stage.setup(Vector2(683,335),Vector2(1366,768))
 expect(is_equal_approx(STAGE.MERGE_END,1.35) and is_equal_approx(STAGE.IMPACT_AT,1.96) and is_equal_approx(STAGE.INTRO_SECONDS,2.72),"spec timing preserved")
 for view:Vector2 in [Vector2(1366,768),Vector2(844,390)]:
  stage.seek(.20,view)
  expect(stage._pawns.size()==3,"three real pawn pictures")
  for pawn:TextureRect in stage._pawns:expect(pawn.visible and pawn.modulate.a>.9,"stack starts before merge")
  var wall:=STAGE.wall_frame(view)
  for t:float in [1.35,1.60,1.90,STAGE.IMPACT_AT-.001]:
   var frame:=STAGE.drill_frame(t,view)
   var tip:=frame.position.y+frame.size.y*STAGE.TIP_V
   expect(tip>=wall.end.y-.01,"painted drill tip does not enter ceiling before impact")
  stage.seek(STAGE.IMPACT_AT,view)
  var frame:=stage._drill.get_rect()
  expect(absf(frame.position.y+frame.size.y*STAGE.TIP_V-wall.end.y)<.01,"painted tip touches ceiling at impact")
  expect(not stage._walls[1].visible and stage._walls[0].visible and stage._walls[2].visible,"only actual central contact section opens")
  for pawn:TextureRect in stage._pawns:expect(not pawn.visible,"pawns merged before launch")
  for piece:TextureRect in stage._pieces:expect(piece.visible and piece.texture is AtlasTexture,"fragments come from the painted ceiling")
  stage.seek(2.40,view)
  expect(stage._drill.position.y+stage._drill.size.y*STAGE.TIP_V<wall.position.y,"tip passes through and above ceiling")
  var pose:=stage._drill.get_rect();stage.seek(.2,view);stage.seek(2.40,view)
  expect(stage._drill.get_rect()==pose,"backward seek restores launch pose")
  stage.seek(3.12,view);var final_pose:=stage._drill.get_rect();stage.seek(4,view)
  expect(stage._drill.get_rect()==final_pose,"same final drill holds in poster")
  expect(Rect2(Vector2.ZERO,view).encloses(final_pose),"print stays within PC/mobile viewport")
  expect(is_equal_approx(stage._drill.material.get_shader_parameter("printed"),1),"same art morphs to ink")
  for piece:TextureRect in stage._pieces:expect(not piece.visible,"fragments end before poster")
 stage.free()
 var plan:=PresentationAudio.victory_plan("LAW_11",0,4,false);var events:Array=[]
 for cue:Dictionary in plan:events.append(cue.event)
 for key:StringName in [&"giga_drill_charge",&"giga_drill_rise",&"giga_drill_break"]:
  expect(events.count(key)==1 and Sfx.SYNTH.has(key),"dedicated sound resolves once: "+String(key))
 var state:=GameState.new();state.setup([1,2] as Array[int],4321)
 var snapshot:=TurnSnapshot.capture(state).data;var rng_before:int=state.rng.state
 var cut:=VictoryCutscene.new();root.add_child(cut)
 cut.setup(VictoryCutscene.MODE_LAW,Color("fcc419"),AvatarCombatArt.texture(&"avatar_01",&"victory"),null,"","","말 3개 이상 업고 동시 완주","미리보기")
 cut.set_law_context("LAW_11",Vector2(683,335),&"avatar_01","미리보기",1);cut.play();cut.set_process(false)
 expect(cut._prelude._board_stage.get_script()==STAGE,"real LAW11 uses new stage")
 for t:float in [.2,1.1,1.7,1.96,2.4,3.5,1.1]:
  cut._spot_view=-1;cut._intro_view=t if t<STAGE.INTRO_SECONDS else -1;cut.set_time(t-STAGE.INTRO_SECONDS)
 expect(TurnSnapshot.capture(state).data==snapshot and state.rng.state==rng_before,"presentation changes neither simulation nor RNG")
 var completed:=[0];cut.completed.connect(func() -> void:completed[0]+=1);cut.cancel();cut.cancel()
 expect(completed[0]==1 and not cut.active,"skip/reset completes once")
 cut.free()
 for note:String in failures:printerr("GIGA_ART_FAIL ",note)
 if failures.is_empty():print("GIGA_ART_OK: %d checks"%checks)
 quit(0 if failures.is_empty() else 1)
