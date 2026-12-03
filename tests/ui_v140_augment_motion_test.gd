extends SceneTree
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for k: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	var rng := board.state.rng.state
	var hand: Array = board.state.hands[1].duplicate()
	var fixtures := {
		&"shared": {"counts": {1: 7, 2: 6}, "pool": [&"ACT_31", &"TRP_12", &"CNT_16", &"ACT_28", &"ACT_32", &"ACT_36", &"TRP_11", &"TRP_13", &"SUM_05", &"ACT_31"], "order": [1, 2]},
		&"snap": {"burned": {1: [&"ACT_31"], 2: [&"TRP_12", &"CNT_16"]}, "public": false},
		&"reload": {"player": 1, "count": 3, "returned": [&"ACT_31", &"JNK_CUKE", &"TRP_12"]},
		&"mobilize": {"player": 1, "count": 1}}
	board.ai_mode = true
	board.local_player_id = 1
	for kind: StringName in fixtures:
		var fx := board._build_v140_augment_motion(kind, fixtures[kind])
		fx.set_process(false)
		for cue: Dictionary in fx.cues(kind):
			expect(float(cue.at) + Sfx._stream_for(cue.event).get_length() <= float(fx.TIMES[kind]), "%s waits for cue tail" % kind)
		fx.seek(fx.duration * 0.37)
		var positions: Array = []
		for job: Dictionary in fx.jobs: positions.append(job.node.position)
		fx.seek(fx.duration * 0.78)
		fx.seek(fx.duration * 0.37)
		for i: int in positions.size(): expect(fx.jobs[i].node.position.is_equal_approx(positions[i]), "%s deterministic seek" % kind)
		if kind == &"shared":
			expect(fx.jobs.size() == 13, "all merged cards represented once")
			var revealed := 0
			fx.seek(fx.duration * 0.78)
			for job: Dictionary in fx.jobs:
				if job.node.front: revealed += 1
				if not job.reveal: expect(job.to == fx.deck, "overflow goes to deck unseen")
			expect(revealed == 10, "only ten public pool cards reveal")
		if kind == &"snap":
			expect(fx.jobs.size() == 3, "exact resolved burned count, no extra halving")
			fx.seek(fx.duration * 0.5)
			expect(fx.jobs[0].node.front, "local burned face visible")
			for i: int in [1, 2]: expect(fx.jobs[i].node.art == null and not fx.jobs[i].node.front, "remote art never loaded")
			fx.seek(fx.duration * 0.96)
			expect(float(fx.jobs[0].node.ash.get_shader_parameter("amount")) > 0.98, "burned cards dissolve")
		if kind == &"reload":
			fx.seek(fx.duration * 0.85)
			expect(fx.jobs.size() == 3, "old hand only, no fabricated replacements")
			expect(fx.jobs[1].node.position.distance_to(fx.center) < 1, "junk vanishes away from deck")
			expect(float(fx.jobs[1].node.ash.get_shader_parameter("amount")) > 0.99, "junk removed rather than recycled")
		fx.cancel()
		expect(fx.complete and not fx.visible and not fx.is_processing(), "cancel hides and stops %s" % kind)
		fx.queue_free()
		await process_frame
	expect(board.state.rng.state == rng and board.state.hands[1] == hand, "visuals leave gameplay untouched")
	var fast := V140AugmentMotion.new()
	root.add_child(fast)
	fast.play(&"mobilize", "", 0.25)
	fast.set_process(false)
	for cue: Dictionary in fast.cues(&"mobilize"):
		expect(float(cue.at) * 0.25 + Sfx._stream_for(cue.event).get_length() < fast.duration, "fast playback waits for sound tail")
	fast.cancel()
	fast.queue_free()
	# Insert reload ahead of the real replacement draws for this pick.
	board.instant_roll_for_test = false
	board._draft_open = true
	board.manager.current_state = TurnManager.State.PHASE_ROUND_START
	board._pick_serial = 8
	var marker := func() -> void: pass
	board._draft_deferred.assign([{"step": marker, "pawn": -1, "pick": 7}, {"step": marker, "pawn": -1, "pick": 8}])
	board._reload_sequence(1, fixtures[&"reload"])
	expect(board._draft_deferred.size() == 3 and board._draft_deferred[1].step.get_method() == &"_play_v140_augment_effect", "reload precedes real draw jobs for its own pick")
	board._draft_deferred.assign([{"step": marker, "pawn": 11, "pick": 8}, {"step": marker, "pawn": 12, "pick": 8}])
	board._mobilize_sequence(1, UtilityAugments.MOBILIZE, "", [11, 12])
	expect(board._draft_deferred.size() == 4 and board._draft_deferred[1].pawn == 11 and board._draft_deferred[2].pawn == 12, "mobilize signal precedes both real warps; protection follows")
	board._draft_deferred.clear()
	board._draft_open = false
	board._play_v140_augment_effect(&"snap", fixtures[&"snap"])
	await process_frame
	expect(board._augment_hand_hold and board.get_node_or_null("AugmentActionMotion") != null, "live queue holds resolved hand UI")
	expect(not board._roll_button.visible, "roll button cannot overlap effect caption")
	board._reset_presentation()
	for k: int in 3: await process_frame
	expect(not board._augment_hand_hold and board.get_node_or_null("AugmentActionMotion") == null, "skip restores hand and frees action layer")
	board.queue_free()
	await process_frame
	for message: String in failures: printerr("AUGMENT_MOTION_FAIL ", message)
	print("AUGMENT_MOTION: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
