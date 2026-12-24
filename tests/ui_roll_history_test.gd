## Focused presentation check: public outcomes, confirmation, turn boundaries and phone layout.
extends SceneTree

var board: MainBoard
var failures: Array[String] = []
var checks := 0

func _initialize() -> void:
	GameEnums.draft_start = 1  # 이 검사는 게임 시작에 증강이 바로 열리는 옛 일정을 전제로 한다 (실제 일정은 4라운드부터 -- test_augment_timeline·ui_smoke가 본다)
	run.call_deferred()

func frames(count: int = 3) -> void:
	for index: int in count: await process_frame

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)

func capture(label: String) -> void:
	var folder := OS.get_environment("ROLL_HISTORY_CAPTURE_DIR")
	if folder.is_empty(): return
	await create_timer(0.23).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label+".png"))
	if label=="revolver_fail":
		var pixels := root.get_texture().get_image()
		var zoom := float(pixels.get_width())/root.get_visible_rect().size.x
		var area := board._roll_history.get_global_rect().grow(10)
		pixels.get_region(Rect2i(area.position*zoom,area.size*zoom)).save_png(folder.path_join("result_stack_preview.png"))

func show_result(result: RollResult) -> void:
	board._handle_roll_event({"player_id":1,"result":result.to_dict()})
	await frames()
	board._place_roll_history()

func yut(face: int) -> RollResult:
	# Use a real tool result with a reproducible face, without touching match RNG.
	var tool := ToolYut.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	for index: int in 200:
		var result := tool.roll(rng)
		if int(result.details.face)==face: return result
	return null

func run() -> void:
	create_timer(80).timeout.connect(func() -> void: printerr("ROLL_HISTORY_FAIL timeout"); quit(1))
	MobileSupport.force_touch = true
	root.content_scale_size = Vector2i(1366,768)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size = Vector2i(844,390)
	board = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await frames()
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	board.ai_mode = false
	board.pacing_enabled = false
	board._close_opening()
	board._on_draft_auto_pressed()
	await frames()
	board._reset_presentation()
	board._close_draft_overlay()
	board._close_augment_review()
	board._announcer.cancel()
	board.set_process(false)
	board.layout_for(root.get_visible_rect().size)
	var before := board.state.rng.state
	var history: RollSuccessHistory = board._roll_history as RollSuccessHistory
	check(not history.visible,"no history before the first reveal")
	await show_result(yut(4))
	await show_result(yut(5))
	await show_result(yut(4))
	check(history.entries.map(func(item: Dictionary) -> String: return item.text)==["윷","모","윷"],"Yut face sequence is retained in order")
	check(not history._footer.visible and history._footer.text.is_empty(),"extra roll has no redundant caption")
	var oldest: Label = history._rows.get_child(0)
	var newest: Label = history._rows.get_child(2)
	check(oldest.scale==Vector2.ONE and is_equal_approx(oldest.modulate.a,1.0),"old results do not replay their arrival animation")
	check(newest.is_inside_tree() and newest.get_theme_stylebox("normal") is StyleBoxEmpty and newest.material is ShaderMaterial,"Yut uses ink stamp instead of plaque")
	check(newest.text==L10n.word("윷") and (history._rows.get_child(1) as Label).text==L10n.t("모"),"Yut Mo are stamped in original order")
	for stamp: Array in [["ja","ユッ"],["en","Yut"],["ko","윷"]]:
		L10n.set_language(stamp[0])
		history._refresh()
		var printed: Label = history._rows.get_child(2)
		check(printed.text==stamp[1] and printed.get_theme_font("font").get_string_size(printed.text,HORIZONTAL_ALIGNMENT_LEFT,-1,printed.get_theme_font_size("font_size")).x<=printed.custom_minimum_size.x,"Yut stamp shows the full word in "+str(stamp[0]))
	newest = history._rows.get_child(2)
	await create_timer(0.28).timeout
	check(newest.scale.is_equal_approx(Vector2.ONE) and is_equal_approx(newest.modulate.a,1.0),"result settles without persistent pulsing")
	for size: Vector2i in [Vector2i(844,390),Vector2i(740,360),Vector2i(1366,768)]:
		root.size = size
		await frames()
		board.layout_for(root.get_visible_rect().size)
		board._place_roll_history()
		await frames()
		board._place_roll_history()
		check(root.get_visible_rect().encloses(history.get_rect()),"history fits viewport "+str(size))
		check(history.position.x+history.size.x<board._board_center().x-170,"Yut history stays beside tool "+str(size))
		await capture("yut_%d" % size.x)
	await show_result(yut(0))
	check(history.entries.back().text=="낙" and history._footer.text==L10n.t("턴 종료"),"Nak remains visible as terminal outcome")
	var count := history.entries.size()
	history.reveal(board._roll_turn_serial-1,1,yut(3).to_dict())
	check(history.entries.size()==count,"stale reveal cannot append")
	board._on_phase_changed(TurnManager.State.PHASE_TURN_BEGIN,1,30)
	await show_result(yut(2))
	check(history.entries.size()==1 and history.entries[0].text=="개","new turn for the same player resets sequence")
	var gun := ToolRussianRoulette.new()
	board.state.tools[1] = gun
	board.manager.current_state = TurnManager.State.PHASE_ROLL_WAIT
	board._refresh_all()
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	gun.load_chamber(2)
	await show_result(gun.roll(rng))
	await show_result(gun.roll(rng))
	await show_result(gun.roll(rng))
	check(history.entries.map(func(item: Dictionary) -> String: return item.text)==["성공","성공","실패"],"safe shots followed by failure")
	check(history.success_count==2 and history._success._stamps.size()==2,"failure keeps the two earned casings without another success")
	await capture("revolver_fail")
	board._on_phase_changed(TurnManager.State.PHASE_TURN_BEGIN,1,30)
	gun.load_chamber(5)
	await show_result(gun.roll(rng))
	await show_result(gun.roll(rng))
	await show_result(gun.cash_out())
	check(history.entries.size()==2 and history._footer.text==L10n.tf("%d칸 확정",[6]),"cash-out confirms six steps without a phantom shot")
	board._on_phase_changed(TurnManager.State.PHASE_TURN_BEGIN,1,30)
	gun.load_chamber(5)
	for index: int in 5: await show_result(gun.roll(rng))
	check(history.entries.size()==5 and history._footer.text==L10n.tf("%d칸 확정",[15]),"automatic fifth safe shot is counted")
	await capture("revolver_five")
	for language: String in ["en","ja","ko"]:
		L10n.set_language(language)
		history._refresh()
		await frames()
		# 1.3.1 정리: 꼬리 글자판(N칸 확정·턴 종료)은 띄우지 않는다 (결과는 굴림 연출·알림이 보여 준다). 글자는 기록용으로 채운다.
		check(not history._footer.visible and not history._footer.text.is_empty(),"footer text kept but not shown "+language)
		await capture("revolver_"+language)
	var blackjack := ToolBlackjack.new()
	var dealt := blackjack.roll(rng)
	while not dealt.can_continue: dealt = blackjack.roll(rng)
	await show_result(dealt)
	await show_result(blackjack.cash_out())
	check(history.entries.size()==1,"stand does not count as another blackjack draw")
	await frames()
	board._place_roll_history()
	check(not history.visible,"Blackjack uses its in-stage total instead of an external history")
	await capture("blackjack")
	var long_draw := dealt.to_dict()
	for index: int in 5: history.reveal(board._roll_turn_serial,1,long_draw)
	for size: Vector2i in [Vector2i(844,390),Vector2i(740,360),Vector2i(1366,768)]:
		root.size = size
		await frames()
		board.layout_for(root.get_visible_rect().size)
		board._place_roll_history()
		await frames()
		board._place_roll_history()
		check(not history.visible,"Blackjack history stays compact after six draws "+str(size))
		check(root.get_visible_rect().encloses(board._stage_blackjack.get_rect()),"Blackjack stage fits "+str(size))
		await capture("blackjack_six_%d" % size.x)
	var yacht := ToolYacht.new()
	await show_result(yacht.roll(rng))
	await show_result(yacht.cash_out())
	check(history.entries.size()==1,"Yacht confirmation does not count as a roll")
	await show_result(yacht.roll(rng))
	await show_result(yacht.roll(rng))
	await show_result(yacht.roll(rng))
	count = history.entries.size()
	await show_result(yacht.roll(rng))
	check(history.entries.size()==count,"automatic Yacht confirmation is not another roll")
	# 화투 패는 한 번에 끝나는 도구: "1회 굴림" 기록판이 다시 굴리는 것처럼 보이면 안 된다 (망통 턴 종료 포함).
	board._reset_presentation()
	history.arm(board._roll_turn_serial,1,&"DICE_HWATU")
	var hwatu_hand := RollResult.make(&"DICE_HWATU",4,{"cards":[0,32],"hand":&"kkut","label":"9끗"})
	history.reveal(board._roll_turn_serial,1,hwatu_hand.to_dict())
	var mangtong := RollResult.make(&"DICE_HWATU",0,{"cards":[4,28],"hand":&"mangtong","label":"망통"})
	mangtong.ends_turn = true
	history.reveal(board._roll_turn_serial,1,mangtong.to_dict())
	check(history.entries.is_empty() and not history.visible,"Hwatu single draw shows no roll-count history")
	board._reset_presentation()
	history.arm(board._roll_turn_serial,1,&"LIFE_ROULETTE")
	var seven := RollResult.make(&"LIFE_ROULETTE",7,{"face":7})
	seven.reroll = true
	for index: int in 8: history.reveal(board._roll_turn_serial,1,seven.to_dict())
	check(history.entries.size()==8 and history.success_count==8 and history._success._stamps.size()==6,"long chains retain total and show six success stamps")
	# 1.3.1 정리: 글자 머리줄은 숨기고 성공 도장만 보여 준다 (전체 횟수는 기록에 그대로 남는다)
	check(history.success_count==8 and not history._header.get_parent().visible,"success total is kept while the text heading stays hidden")
	check(history.mouse_filter==Control.MOUSE_FILTER_IGNORE,"history does not intercept roll input")
	# Trophy trays stay beside all six tools, including the three card stages.
	var trophy_tools: Dictionary = {
		&"REVOLVER":ToolRussianRoulette.new(), &"LIFE_ROULETTE":ToolLifeRoulette.new(),
		&"DICE_MAHJONG":ToolMahjong.new(), &"DICE_TAROT":ToolTarot.new(),
		&"DICE_YACHT":ToolYacht.new(), &"DICE_BLACKJACK":ToolBlackjack.new()
	}
	for trophy_id: StringName in trophy_tools:
		board.state.tools[1] = trophy_tools[trophy_id]
		board._refresh_all()
		history.arm(board._roll_turn_serial,1,trophy_id)
		var award := RollResult.make(trophy_id,7,{"fired":false,"face":7})
		award.reroll = true
		for i: int in 3: history.reveal(board._roll_turn_serial,1,award.to_dict())
		for viewport_size: Vector2i in [Vector2i(844,390),Vector2i(740,360),Vector2i(1366,768)]:
			root.size = viewport_size
			await frames()
			board.layout_for(root.get_visible_rect().size)
			board._place_roll_history()
			await frames()
			board._place_roll_history()
			check(root.get_visible_rect().encloses(history.get_rect()),"trophies fit "+str(trophy_id)+" "+str(viewport_size))
			var stage := board._stage_for(trophy_id)
			if stage!=null:
				check(not stage.get_rect().intersects(history.get_rect()),"trophies do not cover stage "+str(trophy_id)+" "+str(viewport_size))
			await capture("trophies_%s_%d" % [trophy_id,viewport_size.x])
	check(board.state.rng.state==before,"presentation leaves match RNG unchanged")
	board._reset_presentation()
	check(history.entries.is_empty() and not history.visible,"reset clears current history")
	# Actual animation must not expose the result on arrival of roll_resolved.
	board.instant_roll_for_test = false
	board.state.tools[1] = ToolYut.new()
	board._handle_roll_event({"player_id":2,"result":yut(4).to_dict()})
	check(history.entries.is_empty(),"throw begins without revealing outcome")
	await create_timer(3.0).timeout
	check(history.entries.size()==1 and history.entries[0].text=="윷","throw appends only after presentation reveal")
	board.queue_free()
	await frames()
	for failure: String in failures: printerr("ROLL_HISTORY_FAIL "+failure)
	print("ROLL_HISTORY_CHECKS ",checks)
	if failures.is_empty(): print("ROLL_HISTORY_OK")
	quit(0 if failures.is_empty() else 1)
