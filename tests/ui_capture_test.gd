extends SceneTree

var board: MainBoard
var failures: Array[String] = []
var frames: int = 0

func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		MatchPhase.early_peace_enabled = false  # 잡기 연출 검사: HANDOFF-087 1~3R 초반 보호는 test_match_phase가 본다
		GameSession.avatar_id = &"avatar_03"
		board = load("res://scenes/main_board.tscn").instantiate()
		board.instant_roll_for_test = true
		root.add_child(board)
	if frames == 3:
		_run()
	return false

func expect(value: bool, message: String) -> void:
	if not value: failures.append(message)

func _run() -> void:
	board._bot.set_enabled(false)
	board.ai_mode = false
	# 실제 판처럼 1라운드 증강 드래프트 단계를 먼저 넘긴다 (드래프트 중의 연출은 증강 공개 뒤로 미뤄진다). 증강은 고르지 않는다.
	board.manager._draft_offers.clear()
	board.manager._draft_picks.clear()
	board.manager._begin_turn()
	board._close_draft_overlay()
	board._close_opening()
	board._intro_pending = false
	board._announcer.cancel()
	board._announced_round = board.state.round_number
	board.pacing_enabled = false
	board.instant_roll_for_test = true
	board._reset_presentation()
	board._fx_until_msec = 0
	var state: GameState = board.state
	# A bot's first step can run between phase refreshes. Its slot must already
	# reflect deployment while that same movement phase is still in progress.
	var bot_pawn: PlayerPawn = state.get_pawn(31)
	var bot_ctx := RuleContext.new()
	bot_ctx.state = state
	bot_ctx.actor_id = 3
	bot_ctx.dice_value = 1
	var bot_report: MoveReport = MoveExecutor.begin(state, bot_pawn, bot_ctx)
	MoveExecutor.apply_step(state, bot_pawn, bot_ctx, 1, true, true, bot_report)
	expect((board._profiles[3]["slots"][0]["status"] as Label).text == "출전", "bot deployment updates its profile slot before the next phase refresh")
	state.send_to_start(bot_pawn, 3)
	var mine: PlayerPawn = state.get_pawn(11)
	var enemy: PlayerPawn = state.get_pawn(21)
	mine.current_tile_idx = 1
	mine.has_left_start = true
	mine.step_history.assign([1])
	enemy.current_tile_idx = 2
	enemy.has_left_start = true
	enemy.step_history.assign([2])
	board._refresh_all()
	board._announcer.cancel()
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = 1
	ctx.raw_roll = 1
	ctx.dice_value = 1
	board.instant_roll_for_test = false
	var report: MoveReport = MoveExecutor.execute(state, mine, ctx)
	await _wait_for_pose()
	expect(report.captured_pawn_ids.has(21), "real move captures the opposing pawn")
	expect(board._capture_cutin.active, "actual capture signal opens the overlay")
	expect(board._capture_cutin._strike != null, "the actual capture overlay loads the painted A SINGULAR STRIKE lettering")
	expect(board._capture_cutin.attacker_avatar == &"avatar_03", "my selected avatar attacks")
	expect(board._capture_cutin.defender_avatar == board._avatar_for(2), "opponent's own avatar is hit")
	expect(board._ui_busy(), "input waits for the short presentation")
	var victim_start: Vector2 = (board._pawn_views[21] as Node2D).position
	var snapshot: Dictionary = TurnSnapshot.capture(state).to_dict()
	var rng_state: int = state.rng.state
	await create_timer(0.40).timeout
	expect(board._capture_cutin.busy(), "capture holds long enough to read the slow recoil")
	expect(float(CaptureCutin.caption_at(board._capture_cutin.elapsed)["alpha"]) > 0.0, "strike lettering stays visible alongside the character illustrations")
	await create_timer(CaptureCutin.DURATION - 0.40 + 0.08).timeout
	expect(not board._capture_cutin.busy(), "presentation cleans up after its full slow-motion duration")
	expect(TurnSnapshot.capture(state).to_dict() == snapshot and state.rng.state == rng_state, "visual frames do not mutate authoritative state/RNG")
	expect((board._pawn_views[21] as Node2D).position.distance_to(victim_start) > 3.0, "ejection starts promptly after the pose without a second cutin delay")
	# 날아간 말은 출발선에 잠깐 나타났다 사라지면 안 된다: 화면 밖으로 날아간 뒤로는 숨겨진 채로 있다
	var victim_view: Node2D = board._pawn_views[21]
	var start_spot: Vector2 = board._pawn_position(state.get_pawn(21))
	var flashed_at_start: bool = false
	var victim_panel: Control = board._profiles[2]["panel"]
	var hit_mid_flight: bool = false
	var hit_after_landing: bool = false
	var until: int = Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < until and (board._presentation_active() or board._fx_running(victim_view)):
		if victim_view.visible and victim_view.position.distance_to(start_spot) < 4.0:
			flashed_at_start = true
		if victim_panel.has_meta("react_tween"):
			if board._fx_running(victim_view):
				hit_mid_flight = true
			else:
				hit_after_landing = true
		await process_frame
	await _wait_for_queue()
	hit_after_landing = hit_after_landing or victim_panel.has_meta("react_tween")
	expect(not hit_mid_flight, "hit sound and profile hit reaction wait until the ejected pawn has landed")
	expect(hit_after_landing, "the victim's profile reacts once the ejection has finished")
	for i: int in 3:
		await process_frame
	expect(not flashed_at_start and not victim_view.visible, "ejected pawn never pops up on the start line")
	expect(not (victim_view.get_node("Bounce/Badge") as Label).text.contains("복수"), "no revenge caption under the pawn (%s)" % (victim_view.get_node("Bounce/Badge") as Label).text)
	state.send_to_start(state.get_pawn(12), 2)
	expect(not board._capture_cutin.active, "trap-like generic reset does not show the attack")
	await _wait_for_queue()
	board._on_pawn_captured(21, 11)
	state.send_to_start(state.get_pawn(11), 2)  # 실제 잡기처럼 잡힌 말이 출발선으로 (처치가 확정돼야 컷인이 나온다)
	await _wait_for_pose()
	expect(board._capture_cutin.attacker_avatar == board._avatar_for(2) and board._capture_cutin.defender_avatar == &"avatar_03", "roles reverse when the opponent captures me")
	state.snapshot_restored.emit()
	expect(not board._capture_cutin.busy() and board._capture_marks.is_empty(), "snapshot restoration clears current poses")
	board._stage_warps = 1
	board._on_pawn_captured(21, 11)
	state.snapshot_restored.emit()
	board._stage_warps = 0
	board._fx_after_announcer()
	expect(not board._capture_cutin.busy(), "restoration invalidates delayed capture callbacks")
	board._new_game()
	expect(not board._capture_cutin.busy() and board._capture_marks.is_empty(), "rematch removes old poses and queue")
	board.instant_roll_for_test = true
	if failures.is_empty(): print("UI_CAPTURE_OK: real capture, selected avatars, reverse roles, reset exclusion, no simulation mutation, cleanup")
	else:
		for failure: String in failures: push_error(failure)
	quit(0 if failures.is_empty() else 1)


func _wait_for_pose() -> void:
	var until: int = Time.get_ticks_msec() + 4000
	while not board._capture_cutin.active and Time.get_ticks_msec() < until:
		await create_timer(0.01).timeout


func _wait_for_queue() -> void:
	var until: int = Time.get_ticks_msec() + 4000
	while board._presentation_active() and Time.get_ticks_msec() < until:
		await create_timer(0.01).timeout
	expect(not board._presentation_active(), "the presentation queue finishes")
