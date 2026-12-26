extends SceneTree
## 1.5.0 M3 문방구·캠핑 기물의 화면 검사: 컷인 8종(탐색 안정성·소리 시각·대상 그림), 실제 보드에서 필살기 순서,
## 대상 고르기 창과 못 쓸 때 안내, 미니 압정 모형·말 위 상태 표시·설명 문구, 손패 공개.

const SKILLS: Array[StringName] = V150SkillCommand.SKILLS
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures.append(note)

func _kind(index: int) -> GameEnums.PawnKind:
	return GameEnums.PawnKind.STATIONERY if index < 4 else GameEnums.PawnKind.CAMPING

func run() -> void:
	L10n.install(); ReleaseGate.preview = true
	for index: int in 8: await cutin_check(index)
	for index: int in 8: await board_check(index)
	await marks_check()
	await freed_view_check()
	for failure: String in failures: printerr("V150_PAWN_FAIL ", failure)
	if failures.is_empty(): print("V150_PAWN_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)

func cutin_check(index: int) -> void:
	var pawn := PlayerPawn.new()
	pawn.kind = _kind(index)
	pawn.unit_no = index % 4 + 1
	var skill: StringName = SKILLS[index]
	expect(PawnCatalog.skill_of(pawn.sub_type()) == skill and V140PawnSkillCutin.SKILLS.has(skill), "%s 컷인 연결" % skill)
	var cutin := V140PawnSkillCutin.new()
	cutin.setup_skill(PawnArt.sprite(pawn), Color("74c0fc"), skill)
	root.add_child(cutin)
	var idle: Array = _pose(cutin, 0.27)
	var moved: bool = false
	for time: float in [0.45, 0.62, 0.8]:
		var pose: Array = _pose(cutin, time)
		moved = moved or pose != idle
		_pose(cutin, 1.15)
		expect(_pose(cutin, time) == pose, "%s 같은 시각이면 같은 자세" % skill)
		cutin.set_presentation_time(time * 2.0, 2.6)
		expect(_read(cutin) == pose, "%s 배속이 달라도 같은 동작" % skill)
	expect(moved, "%s 동작이 있다" % skill)
	expect((cutin.partner != null) == V150SkillCommand.TARGETED.has(skill) or skill == &"polarity_flip", "%s 상대 말 그림" % skill)
	var cues: Array[Dictionary] = V140PawnSkillCutin.sound_cues(skill)
	expect(cues.size() == 2, "%s 소리 2번 (준비·결과)" % skill)
	for cue: Dictionary in cues: expect(cue.at >= 0 and cue.at < 1.3, "%s 소리가 컷인 안에" % skill)
	cutin.queue_free(); await process_frame

func _pose(cutin: V140PawnSkillCutin, time: float) -> Array:
	cutin.set_presentation_time(time, 1.3)
	return _read(cutin)

func _read(cutin: V140PawnSkillCutin) -> Array:
	var pose: Array = []
	for value: float in [cutin._sprite.position.x, cutin._sprite.position.y, cutin._sprite.scale.x, cutin._sprite.scale.y, cutin._sprite.rotation]:
		pose.append(snappedf(value, 0.01))
	if cutin.partner != null: pose.append(cutin.partner.position.snappedf(0.01))
	return pose

func _board() -> MainBoard:
	root.size = Vector2i(1366, 768)
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true; root.add_child(board)
	for frame: int in 3: await process_frame
	board._bot.set_enabled(false); board.manager.set_process(false); board.pacing_enabled = false
	board.state.round_number = 5
	return board

func board_check(index: int) -> void:
	var board: MainBoard = await _board()
	var me: int = board.manager.current_player_id()
	var foe: int = 2 if me == 1 else 1
	var probe := TestCase.new()
	var pawn: PlayerPawn = probe.place(board.state, me * 10 + 1, 9, [7, 8])
	pawn.evolve(_kind(index), index % 4 + 1)
	var skill: StringName = SKILLS[index]
	if skill != &"campfire_leap" and skill != &"camp_call":
		board._start_skill(pawn)
		expect(not pawn.skill_used and board._choice_overlay == null, "%s 노릴 말이 없으면 쓰이지 않는다" % skill)
	probe.place(board.state, foe * 10 + 1, 10, [9])
	if skill == &"paper_pin" or skill == &"acorn_throw" or skill == &"boomerang_orbit": probe.place(board.state, foe * 10 + 2, 11, [10])
	board._refresh_all()
	var before: Vector2 = (board._pawn_views[pawn.entity_id] as Node2D).position
	var events: Array = []
	board.manager.event_received.connect(func(kind: StringName, _data: Dictionary) -> void: events.append(kind))
	board.instant_roll_for_test = false
	board.manager.act(&"proceed")
	board._start_skill(pawn)
	if skill in [&"paper_pin", &"acorn_throw", &"boomerang_orbit", &"camp_call"]:
		expect(board._choice_overlay != null and not pawn.skill_used, "%s 후보가 여럿이면 고른다" % skill)
		var target: int = me * 10 + 3 if skill == &"camp_call" else foe * 10 + 2
		board._close_choice()
		board._on_v150_target_picked(target, pawn.entity_id)
	expect(pawn.skill_used, "%s 발동" % skill)
	expect(events.has(&"skill_preparing") and events.find(&"skill_preparing") < events.find(&"skill_used"), "%s 준비 → 결과 순서" % skill)
	expect(board._announcer.active and board._announcer._current.get("extra") is V140PawnSkillCutin, "%s 전용 컷인" % skill)
	expect((board._pawn_views[pawn.entity_id] as Node2D).position == before, "%s 컷인 동안 말이 먼저 움직이지 않는다" % skill)
	var first: PlayerPawn = board.state.get_pawn(foe * 10 + 1)
	var second: PlayerPawn = board.state.get_pawn(foe * 10 + 2)
	match skill:
		&"erase_cover": expect(not first.has_left_start and pawn.current_tile_idx == 10, "덮어 처치")
		&"ddakji_slam": expect(not first.has_left_start and pawn.current_tile_idx == 9, "제자리 사출")
		&"polarity_flip": expect(first.current_tile_idx == 12, "2칸 밀림")
		&"paper_pin": expect(second.move_penalty == 3 and first.move_penalty == 0, "고른 말에만")
		&"campfire_leap": expect(pawn.current_tile_idx >= 13, "4칸 도약")
		&"acorn_throw": expect(second.current_tile_idx == 9 and second.has_left_start, "고른 말이 뒤로 2칸")
		&"camp_call": expect(board.state.get_pawn(me * 10 + 3).carrier == pawn, "고른 대기 말이 업힌다")
		&"boomerang_orbit": expect(not second.has_left_start and first.has_left_start, "고른 말만 사출")
	board._announcer.skip_current()
	for frame: int in 3: await process_frame
	board._reset_presentation()
	board.queue_free(); await process_frame

class TweenErrors extends Logger:
	var count: int = 0
	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		if (code + rationale).contains("Tweener"): count += 1

## 말이 날아가는 도중에 새 판이 말을 지우면 이동 연출도 함께 끝난다 (예전에는 지워진 말을 계속 옮기려다 엔진 오류가 났다).
func freed_view_check() -> void:
	var errors := TweenErrors.new()
	OS.add_logger(errors)
	var board: MainBoard = await _board()
	for opts: Dictionary in [{"dur": 0.6}, {"homerun": true}]:
		var view := Node2D.new()
		board.add_child(view)
		board._glide(view, Vector2(300, 200), 1.0, opts)
		var tween: Tween = view.get_meta("fx")
		await process_frame
		expect(tween.is_valid(), "이동 연출이 돌고 있다 %s" % opts)
		view.free()
		for frame: int in 3: await process_frame
		expect(not tween.is_valid() and errors.count == 0, "지워진 말의 이동 연출이 오류 없이 끝난다 %s" % opts)
	OS.remove_logger(errors)
	board.queue_free(); await process_frame

func marks_check() -> void:
	var board: MainBoard = await _board()
	board.instant_roll_for_test = false
	var me: int = board.manager.current_player_id()
	var foe: int = 2 if me == 1 else 1
	var probe := TestCase.new()
	var fire: PlayerPawn = probe.place(board.state, me * 10 + 1, 9, [8])
	fire.evolve(GameEnums.PawnKind.CAMPING, 1); fire.embers = 3
	var pouch: PlayerPawn = probe.place(board.state, me * 10 + 2, 11, [10])
	pouch.evolve(GameEnums.PawnKind.CAMPING, 2); pouch.acorn = true
	var slowed: PlayerPawn = probe.place(board.state, foe * 10 + 1, 14, [13])
	slowed.move_penalty = 3
	board.state.place_attachment(17, TrapTack.new(me))
	board._refresh_all()
	expect((board._structure_views.get(17, {}) as Dictionary).get("kind", &"") == &"tack", "미니 압정 모형")
	var tip: Array[String] = board._attachment_tip_lines(board.state.board.get_tile(17).attachments[0])
	expect(tip[0].contains("미니 압정") and tip[1].contains("멈춥니다"), "미니 압정 설명")
	for entry: Array in [[fire, "불씨 3개"], [pouch, "도토리 저장"], [slowed, "-3칸"]]:
		board._fill_pawn_tip((entry[0] as PlayerPawn).entity_id)
		expect(board._tip_title.text.contains(entry[1]), "말 설명에 %s" % entry[1])
		var token := (board._pawn_views[(entry[0] as PlayerPawn).entity_id] as Node2D).get_node("Bounce/Token") as PawnToken
		var signature: String = token._signature
		(entry[0] as PlayerPawn).embers = 0; (entry[0] as PlayerPawn).acorn = false; (entry[0] as PlayerPawn).move_penalty = 0
		board._refresh_pawn_marks((entry[0] as PlayerPawn).entity_id)
		expect(token._signature != signature, "상태가 바뀌면 표시도 다시 그린다")
	var path: Array[int] = [15, 16, 17, 18]
	expect(MainBoard.public_forced_stop(board.state, slowed, path).get("reason", &"") == &"tack", "압정에 멈추는 길을 미리 알린다")
	slowed.evolve(GameEnums.PawnKind.STATIONERY, 1)
	expect(MainBoard.public_forced_stop(board.state, slowed, path).is_empty(), "지우개는 첫 함정을 지우고 지나간다")
	board.state.card_peeked.emit(me, foe, &"ACT_06")
	for frame: int in 240:
		await process_frame
		if board._announcer.active: break
	expect(board._announcer.active, "손패 공개를 모두에게 보여 준다")
	board._reset_presentation()
	board.queue_free(); await process_frame
