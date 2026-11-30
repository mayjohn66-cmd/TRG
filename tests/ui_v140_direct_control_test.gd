extends SceneTree

var failures: Array[String] = []
var checks := 0

func _initialize() -> void: run.call_deferred()
func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)

func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	for dimensions: Vector2i in [Vector2i(1366,768), Vector2i(844,390)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		var control := V140DirectControl.new()
		control.setup(&"DICE_CROC", [0,2], 5)
		root.add_child(control)
		await process_frame
		control._layout()
		for frame: int in 3: await process_frame
		expect(not control._caption.get_rect().intersects(control._stop.get_rect()), "caption stays clear of action button")
		var requests: Array = []
		control.action_requested.connect(func(action: StringName, params: Dictionary) -> void: requests.append([action, params]))
		expect(control.teeth.size() == 8, "8 model hit targets")
		expect(control.teeth[0].disabled and control.teeth[2].disabled, "pressed teeth disabled")
		for i: int in 8:
			var a: Rect2 = control.teeth[i].get_rect()
			expect(a.has_point(control.project(control.view._parts["teeth"][i].global_position)), "target follows tooth")
			expect(control.view.get_rect().has_point(a.get_center()), "tooth visible within stage")
			if control.teeth[i].visible:
				expect(a.size.x >= 48 and a.size.y >= 48, "48px touch target %s %d %s" % [dimensions,i,a.size])
				for j: int in range(i + 1, 8):
					if control.teeth[j].visible: expect(not a.intersects(control.teeth[j].get_rect()), "non-overlapping hit targets")
		control._commit(&"roll", {"tooth": 0})
		expect(requests.is_empty(), "pressed tooth cannot submit")
		control.teeth[4].pressed.emit()
		control._commit(&"roll", {"tooth": 5})
		expect(requests.size() == 1 and requests[0][1].tooth == 4, "selection sends exactly one actual ID")
		var original_view := control.view
		control.start_result({"steps":8,"can_continue":true,"details":{"teeth":[0,2,4],"accumulated":8}}, 1)
		control.set_process(false)
		control._process(.1)
		expect(control._caption.text.is_empty(), "result concealed until tooth settles")
		control._process(2)
		expect(control.result_done and control.view == original_view, "same viewport through result")
		control.resume_choice()
		control._process(.3)
		expect(not control.committed and control.teeth[4].disabled and not control._stop.disabled, "safe result unlocks remaining teeth and stop")
		control.start_result({"steps":8,"details":{"teeth":[0,2,4],"voluntary":true}},1)
		expect(control._audio._cues.size()==1 and control._audio._cues[0].event==&"good", "cashout does not replay tooth click")
		control.queue_free()
		await process_frame
		for touch: bool in [false,true]:
			var raffle := V140DirectControl.new()
			raffle.setup(&"DICE_FUKUBIKI")
			root.add_child(raffle)
			await process_frame
			var rolls: Array = []
			raffle.action_requested.connect(func(action: StringName, params: Dictionary) -> void: rolls.append([action, params]))
			var grip: Vector2 = raffle._panel.get_global_transform_with_canvas() * raffle.project(raffle.view._parts["crank_grip"].global_position)
			var id := 0 if touch else -1
			raffle._pointer_press(grip,true,id)
			expect(raffle._dragging, "grab physical crank")
			var pivot: Vector2 = raffle._panel.get_global_transform_with_canvas() * raffle.project(Vector3(0,1.58,1.33))
			var end := pivot + (grip-pivot).rotated(.7)
			raffle._pointer_move(end)
			expect(raffle._drag_angle > .35 and raffle.view._parts["drum"].rotation.z < -.35, "clockwise drag rotates attached drum")
			raffle._pointer_press(end,false,id)
			raffle._commit(&"roll",{})
			expect(rolls.size()==1, "drag submits once")
			raffle.start_result({"steps":9,"details":{"ball":"gold"}},1)
			raffle.set_process(false)
			raffle._process(.01)
			expect(absf(raffle.view._parts["drum"].rotation.z + .7)<.02, "result continues input angle")
			raffle._process(3)
			expect(raffle.result_done and not raffle._caption.text.is_empty(), "ball reveal completes")
			raffle.queue_free()
			await process_frame
	# Routed GUI input, rather than invoking a selection callback directly.
	for touch: bool in [false,true]:
		var routed := V140DirectControl.new()
		routed.setup(&"DICE_CROC")
		root.add_child(routed)
		for frame: int in 3: await process_frame
		var selected: Array = []
		routed.action_requested.connect(func(_action: StringName, params: Dictionary) -> void: selected.append(params))
		var point: Vector2 = routed.teeth[5].get_global_rect().get_center()
		if touch:
			var down := InputEventScreenTouch.new()
			down.index = 0; down.position = point; down.pressed = true
			Input.parse_input_event(down)
			await process_frame
			var up := down.duplicate() as InputEventScreenTouch
			up.pressed = false
			Input.parse_input_event(up)
		else:
			var motion := InputEventMouseMotion.new()
			motion.position = point; motion.global_position = point
			Input.parse_input_event(motion)
			var down := InputEventMouseButton.new()
			down.position = point; down.global_position = point; down.button_index = MOUSE_BUTTON_LEFT; down.pressed = true
			Input.parse_input_event(down)
			await process_frame
			var up := down.duplicate() as InputEventMouseButton
			up.pressed = false
			Input.parse_input_event(up)
		await process_frame
		expect(selected.size() == 1 and selected[0].tooth == 5, "routed tooth click/touch chooses correct ID")
		routed.queue_free()
		await process_frame
	await board_checks()
	for failure: String in failures: printerr("V140_DIRECT_FAIL ",failure)
	if failures.is_empty(): print("V140_DIRECT_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)

func board_checks() -> void:
	root.size = Vector2i(1366,768)
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	var player: int = board.manager.current_player_id()
	var croc := ToolCrocRoulette.new()
	croc.arm(7,[0,1,2,3,4,5,6,7])
	board.state.tools[player] = croc
	board._refresh_all()
	board._on_roll_pressed()
	await process_frame
	var modal := board._choice_overlay as V140DirectControl
	expect(modal != null, "board opens direct crocodile")
	if modal != null:
		modal.teeth[4].pressed.emit()
		expect(croc.pressed == [4] and croc.accumulated == 2, "engine receives selected tooth")
	board._open_v140_control(croc)
	await process_frame
	board.state.round_number += 1
	board._sync_v140_control()
	expect(board._choice_overlay == null, "stale turn closes input")
	board.queue_free()
	await process_frame
	# Actual asynchronous board path: one safe press, then cash out in the same stage.
	board = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	player = board.manager.current_player_id()
	croc = ToolCrocRoulette.new()
	croc.arm(7,[0,1,2,3,4,5,6,7])
	board.state.tools[player] = croc
	board._refresh_all()
	board.instant_roll_for_test = false
	board._open_v140_control(croc)
	await process_frame
	modal = board._choice_overlay as V140DirectControl
	var original_view := modal.view
	modal.teeth[3].pressed.emit()
	expect(board._fx_busy and modal.revealing, "board waits for direct result")
	modal._process(3)
	for i: int in 2: await process_frame
	modal._process(.6)
	expect(board._choice_overlay == modal and modal.view == original_view and not modal.committed, "board retains safe choice stage")
	modal._stop.pressed.emit()
	expect(modal.revealing and modal._cashout, "stop resolves without another press")
	modal._process(2)
	for i: int in 3: await process_frame
	expect(board._choice_overlay == null and not board._fx_busy and not croc.has_pending_state(), "cashout closes stage and releases board")
	board.queue_free()
	await process_frame
	board = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	player = board.manager.current_player_id()
	board.state.tools[player] = ToolFukubiki.new()
	board._refresh_all()
	board.instant_roll_for_test = false
	board._open_v140_control(board.state.tools[player])
	await process_frame
	modal = board._choice_overlay as V140DirectControl
	modal._turn.pressed.emit()
	expect(board._fx_busy and modal.revealing and modal._result.get("tool_id") == &"DICE_FUKUBIKI", "crank action uses engine roll")
	modal._process(5)
	for i: int in 3: await process_frame
	expect(board._choice_overlay == null and not board._fx_busy, "raffle result releases board")
	board.queue_free()
	await process_frame

