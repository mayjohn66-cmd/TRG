## Actual card/token visuals, reversible sampling, privacy and bounded cleanup.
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
	var state := GameState.new()
	state.setup([1, 2], 813)
	var rng := state.rng.state
	var hand: Array = state.hands[1].duplicate()
	for kind: StringName in V140CardMotion.TIMES:
		var fx := V140CardMotion.new()
		root.add_child(fx)
		fx.focus = Vector2(683, 350)
		fx.other = Vector2(720, 330)
		if kind in [&"copy", &"rollback"]:
			fx.add_card(&"ACT_31", kind == &"copy")
			if kind == &"copy": fx.add_card(&"ACT_31", true)
		elif kind == &"shadow":
			fx.add_pawn(state.get_pawn(11), Color.RED)
			fx.add_pawn(state.get_pawn(11), Color.RED)
		elif kind == &"truck": fx.add_truck()
		fx.prop = TextureCache.fetch("res://assets/board/traps/TRP_11.png")
		fx.play(kind, Vector2(220, 230), Vector2(890, 500), 0.5)
		fx.set_process(false)
		for cue: Dictionary in V140CardMotion.cues(kind):
			expect(float(cue["at"]) < float(V140CardMotion.TIMES[kind]), "%s cue ends inside timeline" % kind)
		fx.seek(fx.duration * 0.32)
		var positions: Array = []
		for node: Node2D in fx._cards + fx._tokens: positions.append(node.position)
		fx.seek(fx.duration * 0.78)
		fx.seek(fx.duration * 0.32)
		for i: int in positions.size():
			expect((fx._cards + fx._tokens)[i].position.is_equal_approx(positions[i]), "%s reversible sampling" % kind)
		if kind == &"rollback":
			for p: float in [0.1, 0.4, 0.7, 0.95]:
				fx.seek(fx.duration * p)
				expect(fx._backs[0].visible and not fx._faces[0].has_node("CardBody"), "remote rollback never builds or displays face")
			fx.seek(fx.duration * 0.95)
			expect(fx._cards[0].position.distance_to(fx.destination) < 20, "rolled-back card reaches deck bottom")
		fx.cancel()
		expect(fx.complete and not fx.visible and not fx.is_processing(), "%s cancels visuals and audio" % kind)
		fx.queue_free()
		await process_frame
	expect(state.rng.state == rng and state.hands[1] == hand, "presentation leaves hand and gameplay RNG unchanged")
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for k: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.set_process(false)
	board.instant_roll_for_test = false
	var illustration_cutins: Array[Node] = []
	board.child_entered_tree.connect(func(node: Node) -> void:
		if node is V140Cutin: illustration_cutins.append(node))
	board._play_v140_motion(&"aim", {"player": 1, "tile": 5})
	await process_frame
	expect(board.get_node_or_null("CardActionMotion") != null, "real board creates awaited action layer")
	board._reset_presentation()
	for k: int in 3: await process_frame
	expect(board.get_node_or_null("CardActionMotion") == null, "reset releases awaited action layer")
	board._nuke_pending[5] = true
	board.state.nukes.append({"tile": 5, "owner": 1})
	board._refresh_nuke_marks()
	expect(not board._nuke_marks.has(5), "warning mark is held until aiming finishes")
	var aim_rng := board.state.rng.state
	await board._play_v140_card_use(&"nuke_warning", 1, {"params": {"tile": 5}})
	expect(board._nuke_marks.has(5) and not board._nuke_pending.has(5), "awaited aiming releases the actual warning mark")
	expect(board.state.nukes.size() == 1 and board.state.rng.state == aim_rng, "aiming cannot detonate or reroll the armed nuke")
	await board._play_v140_card_use(&"mimic", 1, {"mimic_of": &"ACT_31"})
	await board._play_v140_card_use(&"shadow", 1, {})
	await board._play_v140_trap(&"reverse", 5, 11)
	await board._play_v140_trap(&"emp", 5, 11)
	await board._play_mimic_trap(board._v140_tile_point(5))
	expect(illustration_cutins.is_empty(), "new card and trap routes never insert illustrated cutins")
	expect(board.state.rng.state == aim_rng, "removing cutins keeps gameplay RNG unchanged")
	for id: StringName in [&"ACT_28", &"ACT_31", &"ACT_32", &"SUM_05"]:
		board._reset_presentation()
		board._announcer.instant = false
		var serial: int = board._announcer._serial
		var queued_previews: int = board._announcement_extras.get_child_count() if is_instance_valid(board._announcement_extras) else 0
		board._on_event(&"card_played", {"player_id": 1, "card_id": id, "queued": false, "params": {}})
		var after_previews: int = board._announcement_extras.get_child_count() if is_instance_valid(board._announcement_extras) else 0
		expect(board._announcer._serial > serial or after_previews > queued_previews, "%s displays or queues the shared card-use notification" % id)
	board._reset_presentation()
	var truck := board.state.spawn_npc(BoardSpec.halfway_tile, GameEnums.NpcBehavior.CHASE_NEAREST, 1, NpcSweep.TRUCK_ID)
	await process_frame
	var truck_view: Node2D = board._npc_views.get(truck.entity_id)
	expect(truck_view != null and truck_view.has_meta("card_arrival") and not truck_view.visible, "truck's stationary token waits for arrival")
	board._reset_presentation()
	for k: int in 3: await process_frame
	expect(not truck_view.has_meta("npc_run") and truck_view.visible, "skipping arrival restores the real truck")
	board._trap_pending[9] = true
	board._nuke_pending[7] = true
	board._reset_presentation()
	expect(board._trap_pending.is_empty() and board._nuke_pending.is_empty(), "skip cannot strand pending trap/warning visuals")
	board.queue_free()
	await process_frame
	for error: String in failures: printerr("CARD_MOTION_FAIL ", error)
	print("CARD_MOTION_OK: %d checks" % checks) if failures.is_empty() else print("CARD_MOTION_FAILED")
	quit(0 if failures.is_empty() else 1)
