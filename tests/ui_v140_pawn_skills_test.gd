extends SceneTree

var failures: Array[String] = []
var checks := 0
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures.append(note)

func run() -> void:
	L10n.install(); ReleaseGate.preview = true
	for index: int in 8:
		var pawn := PlayerPawn.new()
		pawn.kind = GameEnums.PawnKind.SNACK if index<4 else GameEnums.PawnKind.TOY
		pawn.unit_no = index%4+1
		var skill: StringName = V140PawnSkillCutin.SKILLS[index]
		var cutin := V140PawnSkillCutin.new()
		cutin.setup_skill(PawnArt.sprite(pawn),Color("74c0fc"),skill)
		root.add_child(cutin)
		cutin.set_presentation_time(.62,1.3)
		var pose := [cutin._sprite.position,cutin._sprite.scale,cutin._sprite.rotation,cutin._sprite.modulate]
		var partner_pose: Vector2 = cutin.partner.position if cutin.partner != null else Vector2.ZERO
		cutin.set_presentation_time(1.15,1.3)
		cutin.set_presentation_time(.62,1.3)
		expect(pose == [cutin._sprite.position,cutin._sprite.scale,cutin._sprite.rotation,cutin._sprite.modulate], "%s deterministic seek"%skill)
		expect(cutin.partner==null or cutin.partner.position==partner_pose,"partner deterministic seek")
		cutin.set_presentation_time(1.24,2.6)
		expect(pose == [cutin._sprite.position,cutin._sprite.scale,cutin._sprite.rotation,cutin._sprite.modulate],"pace preserves action")
		for cue: Dictionary in cutin.sound_cues(skill): expect(cue.at>=0 and cue.at<1.3,"cue fits cutin")
		match skill:
			&"domino_push": expect(absf(cutin._sprite.rotation)>.5,"domino tips to push")
			&"wall_bounce": expect(cutin._sprite.position.y < -40,"ball leaps high")
			&"brick_join":
				cutin.set_presentation_time(.4,1.3)
				expect(cutin._sprite.position.y < -60,"brick descends")
			&"pudding_rush": expect(cutin._sprite.modulate.b<1,"pudding caramel tint")
		cutin.queue_free(); await process_frame
	await skip_checks()
	for index: int in 8: await board_check(index)
	for failure: String in failures: printerr("V140_PAWN_SKILL_FAIL ",failure)
	if failures.is_empty(): print("V140_PAWN_SKILL_OK: %d checks"%checks)
	quit(0 if failures.is_empty() else 1)

func skip_checks() -> void:
	var announcer := EventAnnouncer.new();root.add_child(announcer);announcer.set_process(false)
	var pawn := PlayerPawn.new();pawn.kind=GameEnums.PawnKind.TOY;pawn.unit_no=3
	var first := V140PawnSkillCutin.new();first.setup_skill(PawnArt.sprite(pawn),Color.WHITE,&"full_spin")
	announcer.announce("필살기","필살기 발동!","",Color.WHITE,first,1.3,true,{"cinematic":true})
	announcer._process(.4)
	var queued := V140PawnSkillCutin.new();queued.setup_skill(PawnArt.sprite(pawn),Color.WHITE,&"full_spin")
	announcer.announce("필살기","필살기 발동!","",Color.WHITE,queued,1.3,true,{"cinematic":true})
	expect(not queued._audio_started and not queued.is_visible_in_tree(),"queued skill is silent")
	announcer.skip_current(); announcer._process(.01); await process_frame
	expect(not is_instance_valid(first),"skip frees first skill and audio owner")
	announcer.cancel(); await process_frame
	expect(not is_instance_valid(queued),"cancel clears queued skill")
	announcer.queue_free(); await process_frame

func board_check(index: int) -> void:
	root.size=Vector2i(1366,768)
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test=true;root.add_child(board)
	for frame: int in 3: await process_frame
	board._bot.set_enabled(false);board.manager.set_process(false);board.pacing_enabled=false
	var player: int = board.manager.current_player_id()
	var other_player: int = 2 if player==1 else 1
	var probe := TestCase.new()
	var pawn: PlayerPawn = probe.place(board.state,player*10+1,6,[4,5])
	pawn.evolve(GameEnums.PawnKind.SNACK if index<4 else GameEnums.PawnKind.TOY,index%4+1)
	pawn.sugar_coat=false;pawn.pudding_awake=false
	var other: PlayerPawn = probe.place(board.state,player*10+2,0,[],false)
	if index==4: probe.place(board.state,other_player*10+1,7,[6])
	if index==7: probe.place(board.state,player*10+2,14,[13])
	board._refresh_all()
	var view: Node2D = board._pawn_views[pawn.entity_id]
	var before: Vector2 = view.position
	var events: Array = []
	board.manager.event_received.connect(func(kind: StringName,_data: Dictionary) -> void: events.append(kind))
	board.state.card_drawn.connect(func(_owner: int,_id: StringName) -> void: events.append(&"card"))
	board.state.pawn_warped.connect(func(_id: int,_from: int,_to: int) -> void: events.append(&"warp"))
	var skill: StringName = V140PawnSkillCutin.SKILLS[index]
	board.instant_roll_for_test=false
	if index<4: board.manager._skill_snack(player,pawn,skill,{"partner":other.entity_id})
	else: board.manager._skill_toy(player,pawn,skill)
	expect(events.has(&"skill_used") and events[0]==&"skill_preparing","%s preparation precedes effects"%skill)
	expect(board._announcer.active and board._announcer._current.get("extra") is V140PawnSkillCutin,"one dedicated skill gate")
	expect(view.position==before,"intro holds pawn before result")
	expect(board._v140_skill_opened.is_empty(),"used event consumes preparation marker")
	if index==0:
		expect(events.count(&"card")==2 and pawn.current_tile_idx==5,"jelly engine keeps backward1 plus2 cards")
	if index==1: expect(pawn.sugar_coat,"donut coat restored")
	if index==2: expect(pawn.pudding_awake,"pudding awakened")
	# Invalid repeat must not create another intro notice.
	var count: int = events.count(&"skill_preparing")
	if index<4: board.manager._skill_snack(player,pawn,skill,{"partner":other.entity_id})
	else: board.manager._skill_toy(player,pawn,skill)
	expect(events.count(&"skill_preparing")==count,"invalid repeat emits no phantom intro")
	board._announcer.skip_current()
	for frame: int in 3: await process_frame
	board._reset_presentation()
	expect(board._v140_skill_opened.is_empty(),"reset clears skill markers")
	board.queue_free(); await process_frame
