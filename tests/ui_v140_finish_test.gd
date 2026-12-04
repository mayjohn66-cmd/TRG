extends SceneTree
var checks := 0
var failures: Array[String] = []
const SWAMP := preload("res://scenes/swamp_fx.gd")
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
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	var rng := board.state.rng.state
	var before: Array = board.state.hands[1].duplicate()
	var probe := GameState.new()
	probe.setup([1, 2] as Array[int], 717)
	probe.hands[1] = [&"ACT_28", &"ACT_31", &"TRP_12", &"CNT_16", &"ACT_32"]
	probe.hands[2] = [] as Array[StringName]
	SharedHand.start(probe, 1)
	var order := SharedHand.worst_first(probe)
	var shared_rng := probe.rng.state
	var receipts := SharedHand.dissolve(probe)
	expect(receipts.size() == 5 and not SharedHand.active(probe), "dissolve returns actual delivered pool")
	for i: int in receipts.size():
		expect(int(receipts[i].player) == order[i % order.size()], "resolved order is worst-first round robin")
		expect((probe.hands[int(receipts[i].player)] as Array).has(receipts[i].id), "receipt matches authoritative hand")
	expect(probe.rng.state == shared_rng, "redistribution never draws RNG")
	var resolved: Array[Dictionary] = [{"id": &"ACT_31", "player": 2}, {"id": &"ACT_28", "player": 1}, {"id": &"TRP_12", "player": -1}]
	var fx := board._build_v140_augment_motion(&"redistribute", {"deliveries": resolved})
	fx.set_process(false)
	expect(fx.jobs.size() == 3, "exact deliveries, no recreated random order")
	expect(fx.jobs[0].to == board._v140_profile_point(2), "first recipient uses resolved worst-first result")
	expect(fx.jobs[2].to == fx.deck, "overflow returns to deck")
	fx.seek(0.16)
	var first_at: Vector2 = fx.jobs[0].node.position
	expect(fx.jobs[0].node.front, "public pool is initially face up")
	fx.seek(0.60)
	expect(not fx.jobs[0].node.front, "received card turns face down")
	fx.seek(0.16)
	expect(fx.jobs[0].node.position.is_equal_approx(first_at), "redistribution seek is deterministic")
	fx.cancel()
	fx.queue_free()
	for side: StringName in [GhostSwamp.SHADY, GhostSwamp.RIM]:
		var effects: Array[StringName] = GhostSwamp.SHADY_EFFECTS if side == GhostSwamp.SHADY else GhostSwamp.RIM_EFFECTS
		for effect: StringName in effects:
			var portal := SWAMP.RiftPortal.new()
			portal.size = Vector2(1366, 768)
			portal.shady = side == GhostSwamp.SHADY
			portal.effect = effect
			portal.card_count = 4
			root.add_child(portal)
			expect(portal.portrait != null, "actual character portrait: %s" % side)
			expect(portal.cards.size() == (4 if effect == GhostSwamp.HAND_SWAP else 0), "only hand replacement creates outgoing cards")
			portal.progress = 0.5
			await process_frame
			expect(portal.find_children("*", "Label", true, false).is_empty(), "no floating captions in %s" % effect)
			portal.queue_free()
	for blocked: bool in [false, true]:
		var pop := SWAMP.SpikyPop.new()
		pop.blocked = blocked
		root.add_child(pop)
		pop.progress = 0.58
		await process_frame
		expect(pop.girl != null and pop.girl.get_width() <= 512, "Speaki standalone sprite within web budget")
		pop.queue_free()
	var arena := DuelArena.new()
	arena.board = board
	arena.challenger = 1
	arena.defender = 2
	var stopwatch := DuelStopwatchStage.new()
	stopwatch.arena = arena
	root.add_child(stopwatch)
	expect(stopwatch.body_art != null and stopwatch.body_art.get_width() <= 512, "painted stopwatch imported within budget")
	for viewport: Vector2 in [Vector2(800, 400), Vector2(520, 150), Vector2(360, 130)]:
		stopwatch.size = viewport
		stopwatch.sync_clock(1.75)
		await process_frame
		expect(stopwatch.shown_text(1.75) == "1.75" and stopwatch.shown_text(2.0) == "?.??", "blind timer rules preserved")
	stopwatch.queue_free()
	arena.free()
	var stream := Sfx._stream_for(&"achievement_unlock")
	expect(Sfx._files_for(&"achievement_unlock") == ["res://assets/sfx/curated/achievement_unlock_01.ogg"], "dedicated achievement recording selected")
	expect(stream != null and stream.get_length() < 0.82 and stream.get_length() > 0.70, "short complete chime")
	expect(board.state.rng.state == rng and board.state.hands[1] == before, "all presentation sampling leaves gameplay untouched")
	board.instant_roll_for_test = false
	board._play_rift_open(12, GhostSwamp.SHADY, GhostSwamp.TURN_END)
	await process_frame
	expect(board.get_node_or_null("RiftOpenMotion") != null, "live portrait queued")
	board._reset_presentation()
	for i: int in 3: await process_frame
	expect(board.get_node_or_null("RiftOpenMotion") == null, "skip removes portrait and effect nodes")
	var a: Node2D = board._pawn_views[11]
	var a_scale := a.scale
	board._play_rift_exchange(11, 21, Vector2(500, 300), Vector2(650, 400))
	await process_frame
	board._reset_presentation()
	for i: int in 3: await process_frame
	expect(a.scale.is_equal_approx(a_scale) and not a.has_meta("rift_original_scale"), "skip restores paired pawn scale")
	board.queue_free()
	await process_frame
	for message: String in failures: printerr("V140_FINISH_FAIL ", message)
	print("V140_FINISH: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
