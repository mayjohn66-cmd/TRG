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
 for view:Vector2 in [Vector2(1366,768),Vector2(844,390)]:
  var ground:=Vector2(683,335)*view/Vector2(1366,768)
  stage.seek(.2,view)
  for pawn:TextureRect in stage._pawns:expect(pawn.visible,"three pawns prepare on board")
  for t:float in [1.35,1.6,STAGE.IMPACT_AT-.001]:
   stage.seek(t,view)
   expect(not stage._drill.visible and not stage._hole.visible,"drill and hole do not appear above board before eruption")
  expect(STAGE.tremor_offset(1.75).length()>1,"centre trembles before eruption")
  expect(STAGE.tremor_offset(4).is_zero_approx(),"tremor settles after launch")
  stage.seek(STAGE.ROCKET_AT+.3,view)
  expect(stage._exhaust.visible,"rocket thrust follows emerging drill")
  stage.seek(STAGE.SKY_EXIT,view)
  expect(stage._spark.visible and not stage._drill.visible,"drill turns into sky sparkle")
  expect(STAGE.SPARK_END<STAGE.INTRO_SECONDS,"victory waits for light to disappear")
  stage.seek(STAGE.IMPACT_AT,view)
  expect(stage._hole.visible and stage._lip.visible and stage._drill.visible,"hole and drill erupt together")
  var frame:=stage._drill.get_rect()
  expect(absf(frame.position.y+frame.size.y*STAGE.TIP_V-ground.y)<.01,"painted tip starts exactly on board surface")
  expect(stage._lip.get_index()>stage._drill.get_index(),"front board lip occludes emerging body")
  for piece:TextureRect in stage._pieces:expect((piece.texture as AtlasTexture).atlas==stage._hole.texture,"wooden debris comes from the same ruptured rim")
  expect(stage._drill.material.get_shader_parameter("ground_clip")>.99,"below-board portion clipped")
  var y:=frame.position.y;var height:=frame.size.y
  for t:float in [2.10,2.35,2.50,2.65,2.75]:
   stage.seek(t,view)
   expect(stage._drill.position.y<y,"drill keeps ascending")
   y=stage._drill.position.y;height=stage._drill.size.y
  stage.seek(STAGE.CLOSE_AT+.3,view)
  var close_height:=stage._drill.size.y
  expect(stage._drill.rotation>=.39 and stage._drill.rotation<.5,"close drill leans further while pointing upward")
  expect(stage._speed.visible,"close tracking shot streams speed streaks")
  expect(STAGE.close_shake(STAGE.CLOSE_AT+.3,1).length()>1,"close drill has visible engine vibration")
  expect(STAGE.close_shake(STAGE.WIDE_AT+.1,1).is_zero_approx(),"engine vibration ends before wide shot")
  expect(STAGE.close_shake(STAGE.CLOSE_AT+.3,.5).is_equal_approx(STAGE.close_shake(STAGE.CLOSE_AT+.3,1)*.5),"engine vibration respects mobile scale")
  expect(close_height>400*minf(view.x/1366.0,view.y/768.0),"tracking close shot clearly shows drill")
  expect(stage._sky.size.x>view.x,"close shot changes sky framing")
  stage.seek(STAGE.WIDE_AT,view)
  expect(stage._drill.size.y<close_height*.25,"wide sky cut makes drill distant")
  expect(stage._sky.size==view,"wide shot restores full sky")
  expect(stage._drill.rotation>.3,"wide ascent follows diagonal rocket reference")
  var wide_pos:=stage._drill.position;var wide_height:=stage._drill.size.y
  stage.seek(STAGE.SKY_EXIT-.2,view)
  expect(stage._drill.position.y<wide_pos.y and stage._drill.position.x>wide_pos.x,"rocket recedes to upper-right sky")
  expect(stage._drill.size.y<wide_height and stage._exhaust.visible,"distant drill shrinks with luminous trail")
  stage.seek(STAGE.CLOSE_AT+.3,view);var close_pose:=stage._drill.get_rect()
  stage.seek(STAGE.SKY_EXIT,view);stage.seek(STAGE.CLOSE_AT+.3,view)
  expect(stage._drill.get_rect()==close_pose,"reverse seek restores close camera shot")
  stage.seek(2.35,view);var pose:=stage._drill.get_rect();stage.seek(.2,view);stage.seek(2.35,view)
  expect(stage._drill.get_rect()==pose,"reverse seek restores ascent")
  stage.seek(STAGE.INTRO_SECONDS+STAGE.FADE_SECONDS,view)
  expect(not stage._drill.visible and not stage._spark.visible,"drill exits sky without reappearing as large poster prop")
  expect(not stage._speed.visible and not stage._exhaust.visible,"flight effects clear before victory")
  expect(is_equal_approx(stage._sky.modulate.a,1),"opaque sky ending replaces board")
  expect(stage._sky.size==view,"sky fills PC/mobile viewport")
  expect(is_equal_approx(stage._sky.material.get_shader_parameter("printed"),1),"sky carries into pop-art finale")
  for piece:TextureRect in stage._pieces:expect(not piece.visible,"board debris clears before ending")
 var middle:=Vector2(683,335);var v:=Vector2(1366,768)
 var a:=STAGE.drill_frame(2.4,v,middle).position.y-STAGE.drill_frame(2.5,v,middle).position.y
 var b:=STAGE.drill_frame(2.6,v,middle).position.y-STAGE.drill_frame(2.7,v,middle).position.y
 expect(b>a,"rocket upward travel accelerates")
 stage.free()
 var board:MainBoard=load("res://scenes/main_board.tscn").instantiate();board.instant_roll_for_test=true;root.add_child(board)
 for i:int in 4:await process_frame
 board._bot.set_enabled(false);board.manager.set_process(false);board._close_opening();board._announcer.cancel();board._reset_presentation();board._refresh_all()
 var snapshot:=TurnSnapshot.capture(board.state).data;var rng_before:int=board.state.rng.state
 var surface_transform:=board._board_surface.transform
 var cut:=VictoryCutscene.new();root.add_child(cut)
 cut.setup(VictoryCutscene.MODE_LAW,Color("fcc419"),AvatarCombatArt.texture(&"avatar_01",&"victory"),null,"","","말 3개 이상 업고 동시 완주","미리보기")
 cut.set_board_spots(board,[]);cut.set_law_context("LAW_11",Vector2(683,335),&"avatar_01","미리보기",1)
 cut.play();cut.set_process(false)
 expect(cut._prelude._board_stage._board_context,"real victory supplies live board context")
 var expected:Vector2=board.get_global_transform_with_canvas()*(board._surface_project(Vector2.ONE*.5)+board._off_center)
 expect(cut._prelude._board_stage._focus.distance_to(expected)<.01,"eruption anchor is actual projected board centre")
 for t:float in [.2,1.5,1.96,2.4,3.2,4.4,5.4,6.6,1.0]:
  cut._spot_view=-1;cut._intro_view=t if t<STAGE.INTRO_SECONDS else -1;cut.set_time(t-STAGE.INTRO_SECONDS)
  if t in [3.2,4.4,5.4]:expect(is_zero_approx(cut._actor.modulate.a),"victory portrait waits through close/wide/spark shots")
  if t==6.6:expect(cut._actor.modulate.a>0,"victory portrait follows departure")
 expect(TurnSnapshot.capture(board.state).data==snapshot and board.state.rng.state==rng_before,"eruption never mutates board state or RNG")
 expect(board._board_surface.transform==surface_transform,"real board is not moved or damaged")
 var original_position:=board.position
 board.position+=Vector2(12,7)
 cut._prelude._board_stage.seek(2.1,cut.size)
 expect(cut._prelude._board_stage._focus.distance_to(expected+Vector2(12,7))<.01,"eruption tracks current board transform")
 board.position=original_position
 var completed:=[0];cut.completed.connect(func() -> void:completed[0]+=1);cut.cancel();cut.cancel()
 expect(completed[0]==1 and not cut.active,"skip/reset completes once")
 cut.free();board.queue_free();await process_frame
 var plan:=PresentationAudio.victory_plan("LAW_11",0,4,false);var events:Array=[]
 for cue:Dictionary in plan:events.append(cue.event)
 for key:StringName in [&"giga_drill_charge",&"giga_drill_rise",&"giga_drill_break"]:expect(events.count(key)==1,"one cue per eruption phase")
 for note:String in failures:printerr("GIGA_ART_FAIL ",note)
 if failures.is_empty():print("GIGA_ART_OK: %d checks"%checks)
 quit(0 if failures.is_empty() else 1)
