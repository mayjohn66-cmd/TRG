extends SceneTree
## 1.5.0 판정 도구 3종 화면 시험 (V1_5 3절): 육각 연필 · 인형뽑기 크레인 · 강태공 낚싯대.
## 삼각형 예산 · 결과와 그림이 같은가 · 원인이 결과보다 먼저인가 · 되감기 · 인형 고르기(판 위 직접 누르기) · 꺼내 놓은 낚싯대 · 전리품 · 번역.
## V150_SHOT_DIR=폴더 로 실제 화면을 저장한다 (화면이 있는 실행에서만).

const BUDGET: Dictionary = {&"DICE_PENCIL": 1500, &"DICE_CLAW": 6500, &"DICE_FISHING": 3500}
var checks := 0
var failures: Array[String] = []


func expect(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures.append(note)
		print("FAIL ", note)


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	ReleaseGate.preview = true
	L10n.install()
	L10n.set_language(OS.get_environment("V150_LANG") if OS.get_environment("V150_LANG") != "" else "ko")
	_test_views()
	_test_cues_and_translations()
	await _test_trophies()
	await _test_board()
	print("V150_TOOLS checks=%d failures=%d" % [checks, failures.size()])
	print("V150_TOOLS_OK" if failures.is_empty() else "V150_TOOLS_FAILED")
	quit(0 if failures.is_empty() else 1)


func _triangles(node: Node) -> int:
	var total := 0
	for mesh: Node in node.find_children("*", "MeshInstance3D", true, false):
		total += (mesh as MeshInstance3D).mesh.get_faces().size() / 3
	return total


func _test_views() -> void:
	var view := V150ToolView.new()
	root.add_child(view)
	# 연필: 어떤 번호·세기든 마지막에 그 면이 정확히 위를 본다
	for face: int in range(1, 7):
		for power: float in [0.0, 0.5, 1.0]:
			var result: Dictionary = ToolPencil.of_face(face).to_dict()
			var before := result.duplicate(true)
			view.begin(&"DICE_PENCIL", result, power)
			view.apply_time(0.9)
			expect(not view.settled, "연필: 구르는 중에는 결과가 아니다")
			view.apply_time(V150ToolView.NEW_SETTLE_AT[&"DICE_PENCIL"])
			expect(view.settled and view.top_face() == face, "연필: 윗면 %d (실제 %d, 세기 %.1f)" % [face, view.top_face(), power])
			var side := (view._parts["roller"] as Node3D).get_node("Face%d" % face) as Node3D
			expect((side.global_basis * Vector3.UP).normalized().dot(Vector3.UP) > 0.9999, "연필: 면이 반듯이 눕는다")
			expect(absf((view._parts["pencil"] as Node3D).position.y - V150ToolView.PENCIL_R * cos(PI / 6.0)) < 0.001, "연필: 바닥에 닿아 있다")
			expect((view._parts["mark"] as Node3D).visible == (face == 6), "빨간 동그라미는 ★만")
			expect(result == before, "연출이 결과를 바꾸지 않는다")
	expect(_triangles(view._root) <= BUDGET[&"DICE_PENCIL"], "연필 삼각형 %d" % _triangles(view._root))
	# 인형뽑기: 고른 인형만 움직이고, 놓침은 집게가 풀린 뒤에 떨어진다
	for doll: int in 3:
		for success: bool in [true, false]:
			view.begin(&"DICE_CLAW", ToolClaw.of_doll(doll, success, 12).to_dict())
			var dolls: Array = view._parts["dolls"]
			var rest: Array[Vector3] = []
			for item: Node3D in dolls: rest.append(item.position)
			view.apply_time(V150ToolView.CLAW_ABOVE_AT)
			expect(absf((view._parts["claw"] as Node3D).position.x - V150ToolView.DOLL_X[doll]) < 0.01, "집게가 고른 인형 위로 간다")
			expect(dolls[doll].position == rest[doll], "잡기 전에는 인형이 움직이지 않는다")
			view.apply_time(V150ToolView.CLAW_UP_AT)
			var lifted: Vector3 = dolls[doll].position
			expect(lifted.y > rest[doll].y + 0.2, "집어 올린다 (%d)" % doll)
			view.apply_time(V150ToolView.CLAW_SLIP_AT - 0.02)
			expect(dolls[doll].position.y > rest[doll].y + 0.2 and not view.settled, "출구 직전까지는 성공·실패가 같아 보인다")
			view.apply_time(V150ToolView.NEW_SETTLE_AT[&"DICE_CLAW"] + 0.4)
			expect(view.settled, "크레인 결과 확정")
			var at: Vector3 = dolls[doll].position
			if success:
				expect(at.y < 0.5 and at.z > 1.0 and absf(at.x - V150ToolView.CLAW_EXIT_X) < 0.01, "성공: 배출함으로 나온다 %s" % str(at))
			else:
				expect(absf(at.y - V150ToolView.CLAW_FLOOR) < 0.1 and at.z < 0.9, "놓침: 상자 안 바닥에 떨어진다 %s" % str(at))
			for other: int in 3:
				if other != doll: expect(dolls[other].position == rest[other], "다른 인형은 그대로")
			view.apply_time(V150ToolView.CLAW_UP_AT)
			expect(dolls[doll].position.is_equal_approx(lifted), "되감아도 같은 모습")
	expect(_triangles(view._root) <= BUDGET[&"DICE_CLAW"], "크레인 삼각형 %d" % _triangles(view._root))
	# 낚싯대: 풍덩 → 휘어짐 → 첨벙 순서, 무엇이 걸렸는지는 튀어 오를 때 처음 보인다
	for entry: Array in ToolFishing.CATCHES:
		view.begin(&"DICE_FISHING", ToolFishing.of_catch(entry[0]).to_dict(), 1.0)
		var straight := _bend(view)
		view.apply_time(V150ToolView.LEAP_AT - 0.02)
		expect(not (view._parts["catch"] as Node3D).visible and not view.settled, "낚이기 전에는 정체가 보이지 않는다")
		expect(_bend(view) > straight + 0.8, "물리면 낚싯대가 팽팽하게 휜다")
		view.apply_time(V150ToolView.NEW_SETTLE_AT[&"DICE_FISHING"])
		expect((view._parts["catch"] as Node3D).visible and (view._parts["catch"] as Node3D).position.y > 1.6, "%s: 수면 위로 튀어 오른다" % entry[0])
		expect((view._parts["catch"] as Node3D).has_node("BootShaft") == (entry[0] == &"boot"), "장화만 장화 모양")
		expect((view._parts["sparkles"] as Array).size() == (6 if entry[0] == &"golden" else 0), "반짝임은 황금 대어만")
		expect(_triangles(view._root) <= BUDGET[&"DICE_FISHING"], "낚싯대 %s 삼각형 %d" % [entry[0], _triangles(view._root)])
	expect(view._stage.size == Vector2i(630, 450) and view._stage.msaa_3d == Viewport.MSAA_2X, "3D 화면 크기·MSAA는 다른 도구와 같다")
	view.queue_free()


func _bend(view: V150ToolView) -> float:
	var total := 0.0
	for joint: Node3D in view._parts["joints"]: total += joint.rotation.z
	return total


func _test_cues_and_translations() -> void:
	var results: Array[Dictionary] = []
	for face: int in range(1, 7): results.append(ToolPencil.of_face(face).to_dict())
	for doll: int in 3:
		for success: bool in [true, false]: results.append(ToolClaw.of_doll(doll, success, 7).to_dict())
	for entry: Array in ToolFishing.CATCHES: results.append(ToolFishing.of_catch(entry[0]).to_dict())
	for result: Dictionary in results:
		var id := StringName(result["tool_id"])
		for cue: Array in V150ToolView.sound_cues(id, result):
			expect(Sfx.EVENTS.has(cue[1]), "효과음 %s 등록" % cue[1])
			if cue[1] in [&"good", &"bad", &"card_pick"]:
				expect(float(cue[0]) >= float(V150ToolView.NEW_SETTLE_AT[id]), "%s: 결과 소리는 결과가 보인 뒤" % id)
		var text := V150ToolView.caption(id, result["details"], int(result["steps"]))
		for language: String in ["en", "ja"]:
			L10n.set_language(language)
			var shown := L10n.t(text)
			expect(not _has_hangul(shown), "%s 번역 (%s): %s" % [id, language, shown])
	for id: StringName in V150ToolView.NEW_KINDS:
		var texts: Array[String] = [str(MainBoard.TOOL_CARDS[id][0]), str(MainBoard.TOOL_CARDS[id][2]), str(MainBoard.TOOL_CARDS[id][3]), str(MainBoard.TOOL_RULES[id]["note"])]
		for row: Array in MainBoard.TOOL_RULES[id]["rows"]: texts.append_array([str(row[0]), str(row[1])])
		for language: String in ["en", "ja"]:
			L10n.set_language(language)
			for text: String in texts: expect(not _has_hangul(L10n.t(text)), "%s 도감 번역 (%s): %s" % [id, language, L10n.t(text)])
	L10n.set_language(OS.get_environment("V150_LANG") if OS.get_environment("V150_LANG") != "" else "ko")


func _has_hangul(text: String) -> bool:
	for i: int in text.length():
		if text.unicode_at(i) >= 0xAC00 and text.unicode_at(i) <= 0xD7A3: return true
	return false


func _test_trophies() -> void:
	expect(RollSuccessDisplay.supports(&"DICE_PENCIL") and RollSuccessDisplay.supports(&"DICE_FISHING"), "연필·낚싯대는 전리품이 쌓인다")
	expect(not RollSuccessDisplay.supports(&"DICE_CLAW"), "인형뽑기는 한 번 더가 없어 선반이 없다")
	for id: StringName in [&"DICE_PENCIL", &"DICE_FISHING"]:
		expect(ResourceLoader.exists(RollSuccessDisplay.trophy_path(id)), "%s 전리품 그림" % id)
		var shelf := RollSuccessDisplay.new()
		root.add_child(shelf)
		shelf.configure(id)
		shelf.size = shelf.custom_minimum_size
		for count: int in range(1, 5):
			shelf.set_count(count, false)
			expect(shelf._stamps.size() == count, "%s 전리품 %d개" % [id, count])
		await process_frame
		await _shot("trophy_%s" % id)
		shelf.queue_free()


func _shot(label: String) -> void:
	var folder := OS.get_environment("V150_SHOT_DIR")
	if folder == "" or DisplayServer.get_name() == "headless": return
	for _i: int in 3: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [folder, label])


func _wait(board: MainBoard, done: Callable, seconds: float) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if done.call(): return true
		await process_frame
	return done.call()


func _board(tool: BaseJudgmentTool) -> MainBoard:
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	for _i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.state.tools[board.manager.current_player_id()] = tool
	board._refresh_all()
	return board


func _test_board() -> void:
	for dimensions: Vector2i in [Vector2i(1366, 768), Vector2i(844, 390)]:
		root.size = dimensions
		root.content_scale_size = dimensions
		for language: String in ["en", "ja", "ko"]:  # 글이 길어지는 언어에서도 버튼이 겹치지 않는다
			L10n.set_language(language)
			await _test_claw_control(dimensions)
	L10n.set_language(OS.get_environment("V150_LANG") if OS.get_environment("V150_LANG") != "" else "ko")
	root.size = Vector2i(1366, 768)
	root.content_scale_size = root.size
	await _test_claw_board()
	await _test_fishing_board()


func _test_claw_control(dimensions: Vector2i) -> void:
	var control := V140DirectControl.new()
	control.setup(&"DICE_CLAW")
	root.add_child(control)
	for _i: int in 3: await process_frame
	control._layout()
	await process_frame
	expect(control.view is V150ToolView and control.doll_cards.size() == 3 and control.doll_hits.size() == 3, "인형 셋을 고르는 화면")
	expect(not control._turn.visible, "아무거나 뽑는 버튼은 없다")
	var inside := Rect2(Vector2.ZERO, control._panel.size)
	var controls: Array[Control] = [control._caption, control._cancel]
	controls.append_array(control.doll_cards)
	for a: int in controls.size():
		expect(inside.encloses(controls[a].get_rect()), "%s: %s 화면 안" % [dimensions, controls[a].name])
		expect(not controls[a].get_rect().intersects(control.view.get_rect()), "%s: 버튼이 크레인을 가리지 않는다" % dimensions)
		for b: int in range(a + 1, controls.size()):
			expect(not controls[a].get_rect().intersects(controls[b].get_rect()), "%s %s: %s / %s 겹침" % [dimensions, L10n.current_lang, controls[a].name, controls[b].name])
	for i: int in 3:
		expect(control.doll_cards[i].size.y >= 44.0 and control.doll_hits[i].size.x >= 44.0, "%s: 누르는 자리 44px 이상 %s" % [dimensions, control.doll_cards[i].size])
		expect(control.doll_cards[i].text.contains("%d%%" % ToolClaw.DOLLS[i][1]), "확률이 버튼에 적혀 있다: %s" % control.doll_cards[i].text)
		expect(control.doll_hits[i].get_rect().has_point(control.project(V150ToolView.doll_center(i))), "누르는 자리가 인형 위에 있다")
		for j: int in range(i + 1, 3):
			expect(not control.doll_hits[i].get_rect().intersects(control.doll_hits[j].get_rect()), "%s: 인형 자리끼리 겹치지 않는다" % dimensions)
	await _shot("claw_pick_%d_%s" % [dimensions.x, L10n.current_lang])
	var picked: Array = []
	control.action_requested.connect(func(action: StringName, params: Dictionary) -> void: picked.append([action, params]))
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.pressed = true
	control._input(space)
	expect(picked.is_empty(), "스페이스로는 뽑히지 않는다")
	control.doll_hits[2].pressed.emit()
	control.doll_cards[0].pressed.emit()
	expect(picked.size() == 1 and picked[0] == [&"roll", {"doll": 2}], "한 번만, 고른 인형 그대로 전달 %s" % str(picked))
	control.start_result(ToolClaw.of_doll(2, true, 12).to_dict(), 1)
	control.set_process(false)
	control._process(1.5)
	expect(control.result_text().is_empty(), "떨어지기 전에는 결과를 알리지 않는다")
	await _shot("claw_lift_%d_%s" % [dimensions.x, L10n.current_lang])
	control._process(1.25)
	expect(L10n.t(control.result_text()) == L10n.t("★대형 황금 인형 획득!"), "결과 글자: %s" % control.result_text())
	await _shot("claw_win_%d_%s" % [dimensions.x, L10n.current_lang])
	control._process(3.0)
	expect(control.result_done, "결과 연출이 끝난다")
	control.queue_free()
	await process_frame


func _test_claw_board() -> void:
	var board := await _board(ToolClaw.new())
	board.instant_roll_for_test = false
	board._open_v140_control(board.state.tools[board.manager.current_player_id()])
	await process_frame
	var modal := board._choice_overlay as V140DirectControl
	expect(modal != null, "인형뽑기 고르기 창이 열린다")
	if modal != null:
		modal.doll_cards[ToolClaw.SMALL].pressed.emit()
		expect(board._fx_busy and int((modal._result.get("details", {}) as Dictionary).get("doll", -1)) == ToolClaw.SMALL, "고른 소형 인형으로 엔진이 판정한다")
		modal._process(6.0)
		for _i: int in 3: await process_frame
		expect(board._choice_overlay == null and not board._fx_busy, "결과 뒤 판으로 돌아온다")
	board.queue_free()
	await process_frame


func _test_fishing_board() -> void:
	var board := await _board(ToolFishing.new())
	expect(board._fishing_idle == null, "쓰기 전에는 3D 화면을 만들지 않는다")
	board.instant_roll_for_test = false
	var tool: BaseJudgmentTool = board.state.tools[board.manager.current_player_id()]
	expect(MainBoard.GATED_TAKE_OUT.has(tool.tool_id), "낚싯대는 먼저 꺼낸다")
	board._refresh_all()
	await process_frame
	await _shot("fishing_before")
	expect(board._needs_take_out(tool), "꺼내기 전")
	await board._take_out(tool)
	await _wait(board, func() -> bool: return board._fishing_idle != null and board._fishing_idle.visible, 4.0)
	expect(board._fishing_idle != null and board._fishing_idle.visible, "꺼내면 판 가운데 낚싯대가 놓인다")
	await _shot("fishing_idle")
	board.queue_free()
	await process_frame
	for entry: Array in [[ToolPencil.of_face(6), 1.6], [ToolPencil.of_face(3), 1.0], [ToolFishing.of_catch(&"golden"), 2.0]]:
		var presenter := RollPresenter.new()
		root.add_child(presenter)
		var result: Dictionary = entry[0].to_dict()
		presenter.skip_place = true  # 이미 판에 꺼내 놓은 상태에서 바로 던진다
		presenter.play(StringName(result["tool_id"]), result)
		presenter.set_process(false)
		presenter._update(entry[1])
		expect(presenter._v150_view != null, "실제 연출이 새 3D 무대를 쓴다")
		await _shot("present_%s_%d" % [result["tool_id"], int(result["steps"])])
		presenter.cancel()
		presenter.release_views()
		presenter.queue_free()
		await process_frame
