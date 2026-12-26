## Catalog-driven coverage: adding a skill cannot silently keep a static portrait.
extends SceneTree
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures.append(note)

func pawn_for(skill: StringName) -> PlayerPawn:
	for kind: GameEnums.PawnKind in PawnCatalog.SUB_TYPES:
		var units: Array = PawnCatalog.SUB_TYPES[kind]
		for i: int in units.size():
			if PawnCatalog.skill_of(units[i]) == skill:
				var pawn := PlayerPawn.new()
				pawn.kind=kind; pawn.unit_no=i+1; pawn.promoted=PawnCatalog.PROMOTED_SKILLS.has(skill)
				return pawn
	return null

func run() -> void:
	L10n.install();ReleaseGate.preview=true
	var seen: Dictionary = {}
	for skill: StringName in PawnCatalog.SKILL_IDS.values():
		if seen.has(skill): continue
		seen[skill]=true
		expect(V140PawnSkillCutin.SKILLS.has(skill),"catalog skill has motion: %s"%skill)
		var pawn: PlayerPawn = pawn_for(skill)
		expect(pawn!=null,"catalog pawn for %s"%skill)
		if pawn==null: continue
		var art: Dictionary = PawnArt.sprite(pawn)
		var cutin := V140PawnSkillCutin.new();cutin.setup_skill(art,Color("74c0fc"),skill);root.add_child(cutin)
		var baseline := PawnSkillCutin.new();baseline.setup(art,Color.WHITE)
		var moving := false
		for time: float in [.42,.65,.89]:
			cutin.set_presentation_time(time,1.3);baseline.set_presentation_time(time,1.3)
			moving = moving or cutin._sprite.position!=baseline._sprite.position or cutin._sprite.scale!=baseline._sprite.scale or not is_zero_approx(cutin._sprite.rotation) or cutin._sprite.modulate!=baseline._sprite.modulate
			if cutin.prop != null: expect(cutin.prop.size.x<=90 and cutin.prop.size.y<=90,"prop stays bounded")
		expect(moving,"distinct action beyond entrance/exit: %s"%skill)
		cutin.set_presentation_time(.65,1.3)
		var pose := [cutin._sprite.position,cutin._sprite.scale,cutin._sprite.rotation,cutin._sprite.modulate]
		cutin.set_presentation_time(1.15,1.3);cutin.set_presentation_time(.65,1.3)
		expect(pose==[cutin._sprite.position,cutin._sprite.scale,cutin._sprite.rotation,cutin._sprite.modulate],"seek repeats action: %s"%skill)
		cutin.set_presentation_time(1.3,2.6)
		expect(pose==[cutin._sprite.position,cutin._sprite.scale,cutin._sprite.rotation,cutin._sprite.modulate],"pace repeats action: %s"%skill)
		for cue: Dictionary in cutin.sound_cues(skill):
			expect(Sfx.EVENTS.has(cue.event) or Sfx.SYNTH.has(cue.event) or Sfx.ALIASES.has(cue.event),"known sound event: %s"%cue.event)
			expect(cue.at>0 and cue.at<1.3,"sound follows action clock")
		baseline.free();cutin.queue_free();await process_frame
	expect(seen.size()==38 and V140PawnSkillCutin.SKILLS.size()==seen.size(),"all38 skills covered exactly once")
	for skill: StringName in V140PawnSkillCutin.SKILLS.slice(8): await board_check(skill)
	for failure: String in failures: printerr("ALL_SKILLS_FAIL ",failure)
	if failures.is_empty(): print("ALL_SKILLS_OK: %d checks"%checks)
	quit(0 if failures.is_empty() else 1)

func board_check(skill: StringName) -> void:
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test=true;root.add_child(board)
	for frame: int in 3: await process_frame
	board._bot.set_enabled(false);board.manager.set_process(false);board.pacing_enabled=false
	var player: int = board.manager.current_player_id()
	var helper := TestCase.new()
	var pawn: PlayerPawn = helper.place(board.state,player*10+1,6,[4,5])
	var model: PlayerPawn = pawn_for(skill)
	pawn.evolve(model.kind,model.unit_no);pawn.promoted=model.promoted
	var friend: PlayerPawn = helper.place(board.state,player*10+2,10,[9])
	var enemy: int = (2 if player==1 else 1)*10+1
	helper.place(board.state,enemy,7,[6])
	board.state.round_number = 5  # 처치 필살기는 4라운드부터 (1.5.0 M3)
	if skill in [&"drop",&"camp_call"]: helper.place(board.state,friend.entity_id,0,[],false)
	if skill in [&"back_kick",&"arrow_shot"]: helper.place(board.state,enemy,4,[3])
	board._refresh_all()
	var events: Array = []
	board.manager.event_received.connect(func(kind: StringName,_data: Dictionary) -> void: events.append(kind))
	board.instant_roll_for_test=false
	board.manager._handle_use_skill(player,{"pawn_id":pawn.entity_id,"partner":friend.entity_id,"target":friend.entity_id if skill==&"camp_call" else enemy,"tile":BoardSpec.halfway_tile,"angle":0.0,"power":.5})
	expect(events.has(&"skill_used"),"valid engine action: %s"%skill)
	expect(board._announcer.active and board._announcer._current.get("extra") is V140PawnSkillCutin,"animated intro on real route: %s"%skill)
	expect(board._announcer.history.count("필살기 발동!")==1,"one intro only: %s"%skill)
	if skill==&"shoot": expect(board._presentation_active(),"alkkagi shot queued behind intro")
	board._announcer.cancel();board._reset_presentation();board.queue_free();await process_frame
