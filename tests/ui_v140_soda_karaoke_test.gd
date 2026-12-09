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
	for lang: String in ["ko", "en", "ja"]:
		L10n.set_language(lang)
		for dimensions: Vector2i in [Vector2i(1366,768), Vector2i(844,390)]:
			root.size = dimensions; root.content_scale_size = dimensions
			for count: int in range(4):
				var soda := V140DirectControl.new()
				soda.setup(&"DICE_SODA", [], 0, {"shakes": count})
				root.add_child(soda)
				for frame: int in 3: await process_frame
				expect(soda._stop.visible and not soda._stop.disabled, "open available even before first shake")
				expect(not soda._caption.get_rect().intersects(soda._turn.get_rect()), "instruction clear of shake button")
				expect(not soda._prop_button.get_rect().intersects(soda._tab_button.get_rect()), "body and tab targets separate")
				expect(soda._tab_button.size.y >= 48 and soda._prop_button.size.y >= 48, "touch target minimum")
				var requests: Array = []
				soda.action_requested.connect(func(action: StringName, params: Dictionary) -> void: requests.append([action,params]))
				soda._tab_button.pressed.emit()
				soda._turn.pressed.emit()
				expect(requests.size() == 1, "open submits once")
				expect(requests[0][0] == (&"roll" if count == 0 else &"stop"), "zero-shake opening uses engine open roll")
				if count == 0: expect(requests[0][1].get("open",false), "zero-shake open parameter")
				var original := soda.view
				soda.start_result({"steps":2+count*3,"details":{"shakes":count,"voluntary":true}},1)
				soda.set_process(false)
				expect(not soda._audio._cues.any(func(cue: Dictionary) -> bool: return cue.event == &"yut_clack"), "opening does not replay shakes")
				soda._process(.13)
				expect(soda.view._parts["can"].position == Vector3.ZERO, "voluntary open keeps can still")
				soda._process(.77)
				expect(soda.view._parts["tab"].rotation.x > .5 and soda.view._parts["jet"].visible, "tab opens before foam")
				soda._process(2)
				expect(soda.result_done and soda.view == original and not soda.result_text().is_empty(), "same model finishes open")
				soda.start_result({"steps":0,"ends_turn":true,"details":{"shakes":count+1,"burst":true,"lost":2+count*3}},1)
				soda._process(3)
				for frame: int in 3: await process_frame
				expect(not soda._turn.visible and soda._caption.get_rect().end.y <= soda._panel.size.y-12, "long burst caption fits without action overlap")
				soda.queue_free(); await process_frame
			for score: int in [60,80,100]:
				var karaoke := V140DirectControl.new()
				karaoke.setup(&"DICE_KARAOKE")
				root.add_child(karaoke)
				for frame: int in 3: await process_frame
				expect(not karaoke.view._parts["waves"].any(func(wave: Node3D) -> bool: return wave.visible), "ready mic is quiet")
				expect(not karaoke._caption.get_rect().intersects(karaoke._turn.get_rect()), "sing instruction separated")
				var original := karaoke.view
				karaoke.start_result({"steps":9 if score==100 else 1,"details":{"score":score,"perfect":score==100}},1)
				karaoke.set_process(false)
				karaoke._process(.2)
				expect(karaoke.view._parts["waves"][0].visible and karaoke.result_text().is_empty(), "mic leads score and caption")
				karaoke._process(1.0)
				expect(karaoke.result_text().is_empty(), "caption remains hidden before settle")
				karaoke._process(.6)
				expect(karaoke.view._parts["rays"][0].visible == (score==100), "only perfect score gets lights")
				karaoke._process(2)
				expect(karaoke.result_done and karaoke.view == original and not karaoke.result_text().is_empty(), "score reveal completes")
				karaoke.queue_free(); await process_frame
	L10n.set_language("ko")
	await continuation_checks()
	await board_checks()
	await soda_chain_check()
	for failure: String in failures: printerr("V140_SODA_KARAOKE_FAIL ",failure)
	if failures.is_empty(): print("V140_SODA_KARAOKE_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)

func continuation_checks() -> void:
	var soda := V140DirectControl.new()
	soda.setup(&"DICE_SODA")
	root.add_child(soda); await process_frame
	soda.set_process(false)
	for count: int in range(1,5):
		soda.start_result({"steps":2+count*3,"can_continue":count<4,"details":{"shakes":count,"full":count==4}},1)
		expect(is_equal_approx(soda.view._parts["can"].scale.x,1+.035*(count-1)), "pressure continues previous shake")
		expect(soda._audio._cues.filter(func(cue: Dictionary) -> bool: return cue.event==&"soda_shake").size()==1, "only current shake has shake sound")
		soda._process(2)
		if count<4:
			soda.resume_choice(); soda._process(.4)
			expect(not soda.committed and soda._shakes==count and soda.view._parts["tab"].rotation.x==0, "safe shake resumes sealed can")
		soda.result_done = false
	soda.start_result({"steps":0,"ends_turn":true,"details":{"shakes":3,"burst":true,"lost":8}},1)
	soda._process(.9)
	expect(soda.view._parts["lid"].position.y>1.8 and soda.view._parts["jet"].visible, "burst throws lid and foam")
	soda.queue_free(); await process_frame

func board_checks() -> void:
	for id: StringName in [&"DICE_SODA",&"DICE_KARAOKE"]:
		var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
		board.instant_roll_for_test = true; root.add_child(board)
		for frame: int in 3: await process_frame
		board._bot.set_enabled(false); board.manager.set_process(false)
		var player: int = board.manager.current_player_id()
		board.state.tools[player] = ToolRegistry.create(id)
		board._refresh_all(); board.instant_roll_for_test = false
		board._open_v140_control(board.state.tools[player]); await process_frame
		var modal := board._choice_overlay as V140DirectControl
		var requests: Array = []
		board.manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
			if kind==&"roll_resolved": requests.append(data))
		if id==&"DICE_SODA": modal._stop.pressed.emit()
		else: modal._prop_button.pressed.emit()
		expect(board._fx_busy and modal.revealing and requests.size()==1, "board locks through engine result")
		if id==&"DICE_SODA": expect(int(requests[0].result.steps)==2, "zero shake opens for 2 spaces")
		modal._process(5)
		for frame: int in 3: await process_frame
		expect(board._choice_overlay==null and not board._fx_busy, "result releases board")
		board.queue_free(); await process_frame

func soda_chain_check() -> void:
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true; root.add_child(board)
	for frame: int in 3: await process_frame
	board._bot.set_enabled(false); board.manager.set_process(false)
	var player: int = board.manager.current_player_id()
	var tool := ToolSodaShake.new()
	board.state.tools[player] = tool
	board._refresh_all()
	if board.manager.current_state == TurnManager.State.PHASE_TURN_BEGIN: board._act(&"proceed")
	# Choose a deterministic safe first shake, without altering the game probabilities.
	var probe := RandomNumberGenerator.new()
	for seed_value: int in range(1,100):
		probe.seed = seed_value
		if probe.randi_range(1,100)>10:
			board.state.rng.seed = seed_value
			break
	board.instant_roll_for_test = false
	board._open_v140_control(tool); await process_frame
	var modal := board._choice_overlay as V140DirectControl
	var original := modal.view
	modal._prop_button.pressed.emit()
	expect(modal._result.get("can_continue",false) and tool.shakes==1, "engine safe shake remains pending")
	modal._process(3)
	for frame: int in 2: await process_frame
	modal._process(.6)
	expect(modal.view==original and modal._shakes==1 and not modal.committed, "same can resumes after safe shake")
	board._close_choice(); await process_frame
	board._open_v140_control(tool); await process_frame
	modal = board._choice_overlay as V140DirectControl
	expect(modal._shakes==1 and is_equal_approx(modal.view._parts["can"].scale.x,1.035), "reopened stage retains engine pressure")
	modal._tab_button.pressed.emit()
	expect(int(modal._result.get("steps",0))==5 and not modal._result.get("can_continue",true), "pending open commits accumulated 5 spaces")
	modal._process(5)
	for frame: int in 3: await process_frame
	expect(board._choice_overlay==null and not board._fx_busy and not tool.has_pending_state(), "pending open releases engine and stage")
	board.queue_free(); await process_frame
