## 연속 성공 전리품(RollSuccess) 20종: v01 6종(윷·별·초승달·엄지척·점수봉·배팅 칩) + HANDOFF-094 v02 12종 전리품 선반 + 1.5.0 2종(시험지·황금 물고기).
## 트리거·미추가 필터·최근 6개 상한·정착 후 _process 정지·되감기 초기화·자산 예산·좌측 로그/HeroStepCounter 비겹침.
extends SceneTree
var history: RollSuccessHistory
var failures: Array[String] = []
var checks := 0
var serial := 1

func _initialize() -> void: run.call_deferred()
func frames(n: int = 2) -> void:
	for i: int in n: await process_frame
func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures.append(note)
func tool(id: StringName) -> void:
	serial += 1
	history.arm(serial,1,id)
func show_result(result: RollResult) -> void:
	history.reveal(serial,1,result.to_dict())

func run() -> void:
	history = RollSuccessHistory.new()
	root.add_child(history)
	await frames()
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	var clock := Engine.time_scale
	tool(&"YUT")
	for face: int in [4,5,4]:
		var yut := RollResult.make(&"YUT",face,{"face":face})
		yut.reroll = true
		show_result(yut)
	check(history._rows.get_child_count()==3 and (history._rows.get_child(1) as Label).text==L10n.t("모"),"Yut Mo use word stamps in order")
	check(not history._footer.visible and history._footer.text.is_empty(),"Yut bonus caption is removed")
	# HANDOFF-094: 리볼버는 좌측 숫자 대신 생존 격발마다 황동 탄피가 떨어져 쌓인다 (칸수 숫자는 우상단 HeroStepCounter 전담)
	tool(&"REVOLVER")
	var gun := ToolRussianRoulette.new()
	gun.load_chamber(5)
	show_result(gun.roll(rng))
	check(history.visible and history._success._stamps.size()==1 and history._success._vp!=null and history._success._shelf_models.size()==1,"safe pull reuses one real 3D brass casing")
	check(history._success._shelf_models[0].find_child("BrassCase",true,false)!=null,"revolver trophy reuses the cartridge brass mesh")
	check(history._success.find_child("CurrentBonus",true,false)==null,"left +N number is gone")
	history._success._process(0.7)
	check(not history._success.is_processing(),"casing settles and stops")
	show_result(gun.roll(rng))
	check(history.success_count==2 and history._success._stamps.size()==2,"second survival adds a second casing")
	show_result(gun.cash_out())
	check(history.success_count==2,"cash out adds no casing")
	tool(&"REVOLVER")
	gun.load_chamber(1)
	show_result(gun.roll(rng))
	show_result(gun.roll(rng))
	check(history.success_count==1 and history._footer.text==L10n.t("턴 종료"),"fired shot keeps earned casings and adds none")
	tool(&"LIFE_ROULETTE")
	var seven := RollResult.make(&"LIFE_ROULETTE",7,{"face":7})
	seven.reroll = true
	for i: int in 8: show_result(seven)
	check(history.success_count==8 and history._success._stamps.size()==6,"long streak retains total with six visible stamps")
	check(history._success._stamps.back().scale.x>1.0,"new stamp begins above its impact size")
	history._success._process(0.7)
	check(history._success._stamps.back().scale.is_equal_approx(Vector2.ONE),"stamp lands once and stops")
	check(not history._success.is_processing(),"settled stamps stop processing")
	var last := history.success_count
	history.reveal(serial-1,1,seven.to_dict())
	check(history.success_count==last,"stale reveal cannot add a star")
	show_result(RollResult.make(&"LIFE_ROULETTE",4,{"face":4}))
	check(history.success_count==last,"ordinary roulette face adds no star")
	show_result(seven)
	check(not history._footer.visible and history._footer.text.is_empty(),"success trophy has no extra-roll text")
	tool(&"DICE_MAHJONG")
	var mahjong := ToolMahjong.new()
	show_result(mahjong.roll_category(&"pinfu",rng))
	check(history.success_count==0 and not history.visible,"ordinary Mahjong hides empty trophy tray")
	show_result(mahjong.roll_category(&"yakuman",rng))
	check(history.success_count==1 and history._success._props.size()==1,"yakuman adds one 3D score stick")
	tool(&"DICE_TAROT")
	var tarot := ToolTarot.new()
	show_result(tarot.roll_fate(&"chariot",rng))
	check(history.success_count==0,"ordinary tarot card adds no moon")
	show_result(tarot.roll_fate(&"wheel",rng))
	check(history.success_count==1 and history._success._stamps.size()==1,"wheel awards moon stamp")
	tool(&"DICE_YACHT")
	var yacht := ToolYacht.new()
	show_result(yacht.roll(rng))
	check(history.success_count==0,"Yacht pending roll adds no thumbs up")
	yacht.dice = [6,6,6,6,6]
	show_result(yacht.cash_out())
	check(history.success_count==1 and history._success._stamps.size()==1,"confirmed Yacht earns a stamp despite no extra history row")
	tool(&"DICE_BLACKJACK")
	var blackjack := ToolBlackjack.new()
	blackjack.cards = [10,7]
	blackjack._started = true
	show_result(blackjack._after_draw([7],true))
	check(history.success_count==0 and not history.visible,"ordinary blackjack deal stays compact")
	show_result(blackjack.cash_out())
	check(history.success_count==0,"stand adds no chip")
	blackjack.cards = [1,13]
	blackjack._started = true
	show_result(blackjack._after_draw([13],true))
	check(history.success_count==1 and history.visible and history._success._props.size()==1,"21 earns a visible 3D betting chip")
	blackjack.cards = [10,8,9]
	blackjack._started = true
	show_result(blackjack._after_draw([9],false))
	check(history.success_count==1,"bust does not add a chip")
	await v02_shelf()
	await ticket_print_gate()
	var state := rng.state
	history._refresh(false)
	check(rng.state==state and Engine.time_scale==clock,"display does not change gameplay RNG or time scale")
	history.clear()
	check(history.success_count==0 and history._success._vp==null and not history.visible,"turn reset clears objects and viewport")
	history.queue_free()
	await frames()
	await layout_checks()
	for failure: String in failures: printerr("ROLL_SUCCESS_FAIL ",failure)
	if failures.is_empty(): print("ROLL_SUCCESS_OK ",checks)
	quit(0 if failures.is_empty() else 1)



func again(id: StringName, steps: int = 3, details: Dictionary = {}) -> RollResult:
	var result := RollResult.make(id,steps,details)
	result.reroll = true
	return result

func plain(id: StringName, steps: int = 3, details: Dictionary = {}) -> RollResult:
	return RollResult.make(id,steps,details)

## v02 12종: 도구별 성공 결과 하나와 성공이 아닌 결과들(일반 확정·턴 종료·스스로 확정)을 돌려준다.
func samples(id: StringName) -> Dictionary:
	var fail := plain(id,0,{})
	fail.ends_turn = true
	if id in RollSuccessDisplay.SUM_TOOLS:
		var going := plain(id,3,{"accumulated":3})
		going.can_continue = true
		var full := plain(id,9,{"accumulated":9,"voluntary":false,"full":true})
		return {"win":going,"also_win":full,"miss":[plain(id,6,{"accumulated":6,"voluntary":true}),fail]}
	var miss: Array = [plain(id,3,{}),fail]
	return {"win":again(id,4,{}),"also_win":again(id,5,{}),"miss":miss}

func v02_shelf() -> void:
	var display := history._success
	for id: StringName in RollSuccessDisplay.TROPHIES:
		var sample := samples(id)
		tool(id)
		for result: RollResult in sample.miss:
			show_result(result)
		check(history.success_count==0 and display._stamps.is_empty(),"%s: ordinary / voluntary / failed results add no trophy" % id)
		check(not history.visible,"%s: empty shelf stays hidden" % id)
		tool(id)
		show_result(sample.win)
		check(history.success_count==1 and display._stamps.size()==1 and history.visible,"%s: success adds one trophy" % id)
		var mark: TextureRect = display._stamps[0]
		if id in RollTrophyModels.TOOLS:
			check(mark.texture == null and display._shelf_models.size()==1,"%s: real model replaces sprite" % id)
			check(display._shelf_models[0].get_meta("source_tool")==id,"%s: uses its matching source model" % id)
		else:
			check(str(mark.texture.resource_path)==RollSuccessDisplay.trophy_path(id),"%s: uses its assigned trophy sprite" % id)
		check(mark.mouse_filter==Control.MOUSE_FILTER_IGNORE and display.mouse_filter==Control.MOUSE_FILTER_IGNORE,"%s: trophies never block input" % id)
		check(display.is_processing() and display._age < RollSuccessDisplay.SETTLE,"%s: new trophy animates" % id)
		display._process(0.15)
		check(display.is_processing(),"%s: still moving mid-settle" % id)
		display._process(0.2)
		check(not display.is_processing(),"%s: settles within ~0.3s and stops processing" % id)
		var slot: Dictionary = display._slot(0)
		check(mark.position.is_equal_approx(slot.pos) and mark.scale.is_equal_approx(Vector2.ONE),"%s: trophy rests on its shelf slot" % id)
		show_result(sample.also_win)
		for i: int in 7: show_result(sample.win)
		check(history.success_count==9 and display._stamps.size()==RollSuccessDisplay.shown_limit(id),"%s: total kept, only six shown" % id)
		display._process(1.0)
		var inside := true
		for shown: TextureRect in display._stamps:
			# 스프라이트 둘레의 투명 여백은 빼고 본다 (막대는 가운데 가로 띠만 그려져 있다)
			var r := Rect2(shown.position,shown.size).grow(-shown.size.x*(0.38 if RollSuccessDisplay.shelf_mode(id)=="stack" else 0.12))
			if id not in RollTrophyModels.TOOLS:
				inside = inside and r.position.x>=-4.0 and r.end.x<=display.size.x+4.0 and r.position.y>=-4.0 and r.end.y<=display.size.y+4.0
		if id in RollTrophyModels.TOOLS:
			for model: Node3D in display._shelf_models:
				var box := RollTrophyModels.world_bounds_of(model)
				var left := display.size.x*0.5 + box.position.x/RollSuccessDisplay.WORLD_PER_PIXEL
				var right := display.size.x*0.5 + box.end.x/RollSuccessDisplay.WORLD_PER_PIXEL
				var top := display.size.y*0.5 - box.end.y/RollSuccessDisplay.WORLD_PER_PIXEL
				var bottom := display.size.y*0.5 - box.position.y/RollSuccessDisplay.WORLD_PER_PIXEL
				inside = inside and left>=-4 and right<=display.size.x+4 and top>=-4 and bottom<=display.size.y+4
		check(inside,"%s: six trophies stay inside the shelf (%s)" % [id,display.size])
		if id in RollTrophyModels.TOOLS:
			check(display._shelf_models.size()==RollSuccessDisplay.shown_limit(id) and display._vp!=null,"%s: six actual model instances" % id)
			check(display.find_children("ReusedTrophy3D","SubViewport",true,false).size()==1,"%s: one shared 3D viewport" % id)
			check(display._vp.render_target_update_mode != SubViewport.UPDATE_ALWAYS,"%s: no continuous rendering after settle" % id)
			if id == &"DICE_CAPSULE":
				var pair: Node3D = display._shelf_models.back()
				var cup := pair.find_child("CupHalf",true,false) as Node3D
				var lid := pair.find_child("LidHalf",true,false) as Node3D
				check(cup != null and lid != null,"capsule cup and lid are independent parts")
				display._age = 0.0
				display._pose()
				display._sync_shelf_models()
				check(cup.visible and not lid.visible,"capsule lid follows the cup with a short delay")
				display._age = 0.12
				display._pose()
				display._sync_shelf_models()
				var moving_gap := cup.global_position.distance_to(lid.global_position)
				display._process(1.0)
				check(not is_equal_approx(moving_gap,cup.global_position.distance_to(lid.global_position)),"capsule halves follow different falling paths")
			if id in [&"DICE_FUKUBIKI",&"DICE_SODA"]:
				for model: Node3D in display._shelf_models:
					check(absf(RollTrophyModels.lowest_world_y(model)-display._floor_world_y())<0.0001,"%s: actual mesh touches the floor" % id)
			if id == &"DICE_CAPSULE":
				for model: Node3D in display._shelf_models:
					for part: String in ["CupHalf","LidHalf"]:
						var half := model.find_child(part,true,false) as Node3D
						check(absf(RollTrophyModels.lowest_world_y(half)-display._floor_world_y())<0.0001,"each capsule half touches the floor independently")
			if id == &"DICE_SCRATCH":
				for index: int in range(1,display._shelf_models.size()):
					var behind := RollTrophyModels.bounds_of(display._shelf_models[index-1])
					var front := RollTrophyModels.bounds_of(display._shelf_models[index])
					check(front.position.z>behind.end.z+0.01,"ticket and print layers do not intersect the previous sheet")
			var oldest := display._shelf_models[0]
			var meshes := oldest.find_children("*","MeshInstance3D",true,false)
			var next_meshes := display._shelf_models[1].find_children("*","MeshInstance3D",true,false)
			check(not meshes.is_empty() and meshes[0].mesh == next_meshes[0].mesh,"%s: instances share source mesh memory" % id)
			var tris := 0
			for model: Node3D in display._shelf_models:
				for mesh: Node in model.find_children("*","MeshInstance3D",true,false): tris += mesh.mesh.get_faces().size()/3
			check(tris <= 10000,"%s: six trophies stay below 10k triangles (%d)" % [id,tris])
			display.set_count(10,true)
			check(display._shelf_models[0] == oldest,"%s: previous model instances preserved" % id)
			display._process(1.0)
		else:
			check(display.find_children("*","MeshInstance3D",true,false).is_empty() and display._vp==null,"%s: remains 2D" % id)
		match RollSuccessDisplay.shelf_mode(id):
			"hang": check(display.find_child("ShrineRope",false,false)!=null,"omikuji hangs from a shrine rope")
			"roll": check(display.find_child("WoodTray",false,false)!=null,"%s rolls onto a wooden tray" % id)
		var stale := history.success_count
		history.reveal(serial-1,1,sample.win.to_dict())
		check(history.success_count==stale,"%s: stale reveal cannot add" % id)
		history.clear()
		check(display._stamps.is_empty() and display.get_child_count()==0 and not history.visible,"%s: rewind / turn change empties the shelf" % id)
		await frames(1)
	tool(&"DICE_CROC")
	show_result(samples(&"DICE_CROC").win)
	tool(&"DICE_PIRATE")
	check(history.success_count==0 and display._stamps.is_empty(),"tool change clears trophies")
	var motion := RollSuccessDisplay.new()
	root.add_child(motion)
	for id: StringName in [&"REVOLVER",&"DICE_FUKUBIKI",&"DICE_ICECREAM",&"DICE_SCRATCH",&"DICE_SODA"]:
		motion.configure(id)
		motion.size = motion.custom_minimum_size
		var entries: Array[Vector2] = []
		for n: int in range(1,5):
			motion.set_count(n,true)
			motion._age = 0.0
			motion._pose()
			entries.append(motion._stamps.back().position+motion._stamps.back().size*0.5)
			motion._process(1.0)
		for at: Vector2 in entries:
			check(absf(at.x-motion.size.x*0.5)<=4.1 and is_equal_approx(at.y,8.0),"%s: each prop falls from the same small entry area" % id)
		if id == &"DICE_SODA":
			for index: int in range(1,4):
				var below: Dictionary = motion._slot(index-1)
				var above: Dictionary = motion._slot(index)
				check(above.pos.x>below.pos.x and is_equal_approx(above.pos.y,below.pos.y),"empty cans stand side by side in one row")
	motion.queue_free()
	# Existing props remain stable; paper knots touch the rope after resize.
	var shelf := RollSuccessDisplay.new()
	root.add_child(shelf)
	shelf.configure(&"DICE_OMIKUJI")
	shelf.size = Vector2(210,146)
	shelf.set_count(1)
	var first := shelf._stamps[0]
	var resting := first.position
	shelf.set_count(2,true)
	check(shelf._stamps[0] == first and first.position == resting,"adding trophy preserves settled sprite and pose")
	shelf.set_count(6)
	for width: float in [210.0, 280.0]:
		shelf.size.x = width
		shelf._layout()
		for paper: TextureRect in shelf._stamps:
			var knot := paper.position + paper.pivot_offset
			check(is_equal_approx(knot.y,shelf._rope_y(knot.x)),"paper knot touches rope after resize")
	shelf.set_count(1)
	check(shelf._stamps[0] == first,"count rollback retains oldest trophy")
	shelf.queue_free()
	# 자산 예산: 12종 WebP 합계 250KB 이하
	var total := 0
	for id: StringName in RollSuccessDisplay.TROPHIES:
		var file := FileAccess.open(RollSuccessDisplay.trophy_path(id),FileAccess.READ)
		check(file!=null,"%s sprite exists" % id)
		if file!=null: total += file.get_length()
	for fixture: String in ["rope", "tray"]:
		var file := FileAccess.open(RollSuccessDisplay.PAINTED_DIR % fixture,FileAccess.READ)
		if file != null: total += file.get_length()
	check(RollSuccessDisplay.TROPHIES.size()==14 and total<=250*1024,"14 v02 sprites within 250 KB (%d bytes)" % total)
	var all := {}
	for id: StringName in RollSuccessDisplay.TOOLS: all[id] = true
	all[&"YUT"] = true
	check(all.size()==20,"20 kinds covered (%d)" % all.size())

## 실제 판: 좌측 선반이 우상단 HeroStepCounter·좌측 하단 최근 기록과 겹치지 않는다 (PC 1366×768 · 모바일 844×390).
func layout_checks() -> void:
	var board: MainBoard = load("res://scenes/main_board.tscn").instantiate()
	board.instant_roll_for_test = true
	root.add_child(board)
	await frames(4)
	for window: Vector2i in [Vector2i(1366,768),Vector2i(844,390)]:
		root.size = window
		await frames(2)
		var view := board.get_viewport_rect()
		var counter := Rect2(board.hero_counter().position,board.hero_counter().size)
		var log_rect := board._action_log.get_global_rect() if board._action_log!=null and board._action_log.visible else Rect2()
		var shelf: RollSuccessHistory = board._roll_history
		for id: StringName in RollSuccessDisplay.TOOLS:
			serial += 1
			shelf.arm(serial,1,id)
			var sample: RollResult = samples(id).win if RollSuccessDisplay.TROPHIES.has(id) else null
			if sample==null: continue
			for i: int in 6: shelf.reveal(serial,1,sample.to_dict())
			board._place_roll_history()
			var rect := Rect2(shelf.position,shelf.size)
			check(shelf.visible,"%s shelf visible on the board" % id)
			check(not rect.intersects(counter),"%s shelf %s clear of HeroStepCounter %s at %s" % [id,rect,counter,window])
			check(log_rect.size==Vector2.ZERO or not rect.intersects(log_rect),"%s shelf %s clear of recent log %s at %s" % [id,rect,log_rect,window])
			check(view.encloses(rect),"%s shelf inside the screen at %s" % [id,window])
		shelf.clear()
	board.queue_free()
	await frames(2)


## 웹(호환 렌더러): 당첨 복권 인쇄면은 인쇄 뷰포트가 처음 그려지기 전에는 검은 사각형으로 보이므로 그 전까지 숨긴다.
func ticket_print_gate() -> void:
	history.clear()
	tool(&"DICE_SCRATCH")
	var display := history._success
	var win := RollResult.make(&"DICE_SCRATCH",12,{})
	win.reroll = true
	show_result(win)
	var face := display._shelf_models[0].find_child("RevealedWinningPrint",true,false) as Node3D if not display._shelf_models.is_empty() else null
	check(face != null and not face.visible and not display._print_ready,"scratch print face waits for its first drawn frame")
	# 헤드리스(더미 렌더러)는 그리기 완료 신호를 내지 않으므로 그린 직후 시점을 직접 알린다
	RenderingServer.frame_post_draw.emit()
	await process_frame
	check(display._print_ready and face != null and face.visible,"scratch print face appears once the print viewport has drawn")
	show_result(win)
	var second := display._shelf_models.back().find_child("RevealedWinningPrint",true,false) as Node3D
	check(second != null and second.visible,"later tickets reuse the ready print immediately")
	history.clear()
	check(not display._print_ready,"clearing the shelf resets the print gate")
