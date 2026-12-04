# File: res://tests/test_ghost_swamp.gd
# Class: class_name TestGhostSwamp
# Role: 유령 늪 보드 (1.4.0, V1_4_UPDATE_PLAN 2절 · 10.1절 A1~A9) - 호박밭(카드 + LAW_02 기록) · 숨은 스피키(딱 멈추면 업힌 말째 사출,
#       1회 보호막·사출 면역만 막음, 튀어나오면 그 라운드 + 다음 1라운드 휴식 뒤 다시 숨음) · 차원문(셰이디/림 각 3종) · 잭 오 랜턴 · 스냅샷 · 1.4.0 잠금.
class_name TestGhostSwamp
extends TestCase


func _swamp(seed_value: int = 4321) -> GameState:
	var state := GameState.new()
	state.boost_gimmicks = false
	state.match_rules = {"board": "ghost_swamp"}
	state.setup([1, 2] as Array[int], seed_value)
	return state


func _saved() -> Array:
	return [BoardSpec.tile_count, BoardSpec.board_id, BoardCatalog.current_id]


func _restore(saved: Array) -> void:
	var def: Dictionary = BoardCatalog.def_of(saved[1])
	BoardSpec.apply(int(saved[0]), def["portal"], def["shop"], saved[1])
	BoardCatalog.current_id = saved[2]
	AugmentRegistry.apply_board_variants()


## 스피키가 없는 호박밭 한 곳.
func _safe_patch(state: GameState) -> int:
	for tile: int in BoardSpec.bakery_tiles:
		if tile != state.spiky_tile:
			return tile
	return -1


func test_layout_and_release_gate() -> void:
	var saved: Array = _saved()
	var layout: Dictionary = BoardCatalog.layout_of(&"ghost_swamp")
	check_eq(layout["bakery_tiles"], [5, 13, 19, 30] as Array[int], "호박밭 4곳 = 빵집 자리")
	check_eq(layout["rift_tiles"], [12, 22] as Array[int], "차원문 2곳 = 옷장 자리")
	check((layout["portal_tiles"] as Array).is_empty() and (layout["portal_warp_targets"] as Dictionary).is_empty(), "옷장·옷장 워프는 없다")
	check((BoardSpec.layout_for(32)["rift_tiles"] as Array).is_empty(), "다른 보드에는 차원문이 없다")
	var state := _swamp()
	for tile: int in [12, 22]:
		check(state.board.get_tile(tile).tile_type == TileNode.TileType.RIFT and BoardSpec.is_special_tile(tile), "%d번은 차원문 (일반 함정 금지 칸)" % tile)
	check(state.board.get_tile(13).tile_type == TileNode.TileType.BAKERY, "호박밭은 빵집과 같은 칸 규칙")
	# 1.4.0 전에는 보드 목록에서 빠진다 (시험 실행기는 잠금을 연다)
	ReleaseGate.preview = false
	check(not BoardCatalog.ids().has(&"ghost_swamp") or ReleaseGate.compare(ReleaseGate.current_version(), "1.4.0") >= 0, "1.4.0 전에는 유령 늪을 고를 수 없다")
	ReleaseGate.preview = true
	check(BoardCatalog.ids().has(&"ghost_swamp"), "미리보기에서는 유령 늪이 열린다")
	_restore(saved)


func test_spiky_hides_secretly_and_deterministically() -> void:
	var saved: Array = _saved()
	var state := _swamp(77)
	check(BoardSpec.bakery_tiles.has(state.spiky_tile), "1라운드 시작에 스피키가 호박밭 한 곳에 숨는다 (A4)")
	check_eq(_swamp(77).spiky_tile, state.spiky_tile, "같은 시드면 같은 자리 (온라인 락스텝)")
	var spots: Dictionary = {}
	for seed_value: int in range(1, 40):
		spots[_swamp(seed_value).spiky_tile] = true
	check_eq(spots.size(), 4, "4곳 모두 숨을 수 있다 (%s)" % str(spots.keys()))
	# 다른 보드는 rng를 쓰지 않고 스피키도 없다
	var classic := GameState.new()
	classic.match_rules = {"board": "classic"}
	classic.setup([1, 2] as Array[int], 77)
	check_eq(classic.spiky_tile, -1, "다른 보드에는 스피키가 없다")
	_restore(saved)


func test_safe_patch_gives_card_and_counts_harvest() -> void:
	var saved: Array = _saved()
	var state := _swamp()
	var patch: int = _safe_patch(state)
	place(state, 11, patch - 2, [patch - 3])
	var hand_before: int = (state.hands[1] as Array).size()
	var report: MoveReport = move(state, 11, 2)
	check_eq(report.spiky_tile, -1, "스피키 없는 호박밭")
	check((state.hands[1] as Array).size() == hand_before + 1, "호박밭: 카드 1장")
	check_eq(state.stat(1, VictoryLaw.BAKERY), 1, "잭 오 랜턴 수확 기록 +1")
	_restore(saved)


func test_spiky_ejects_the_whole_stack_and_rests() -> void:
	var saved: Array = _saved()
	var state := _swamp()
	var lair: int = state.spiky_tile
	place(state, 11, lair - 2, [lair - 3])
	place(state, 12, lair - 2, [lair - 3])
	state.get_pawn(11).carried.append(state.get_pawn(12))  # 12번 말을 업고 있다
	state.get_pawn(12).carrier = state.get_pawn(11)
	var hand_before: int = (state.hands[1] as Array).size()
	var report: MoveReport = move(state, 11, 2)
	check_eq(report.spiky_tile, lair, "스피키가 튀어나온다")
	check(not state.get_pawn(11).has_left_start and not state.get_pawn(12).has_left_start, "딱 멈춘 말과 업힌 말이 함께 출발선으로 (A1)")
	check(report.spiky_ejected.has(11) and report.spiky_ejected.has(12), "사출된 말 둘 다 보고")
	check((state.hands[1] as Array).size() == hand_before, "카드는 없다")
	check_eq(state.stat(1, VictoryLaw.BAKERY), 0, "튀어나온 멈춤은 수확으로 세지 않는다 (A9)")
	check_eq(state.spiky_tile, -1, "튀어나온 스피키는 쉰다 (4곳 모두 안전)")
	check_eq(state.spiky_wake_round, state.round_number + 2, "그 라운드 나머지 + 다음 1라운드 휴식")
	# 쉬는 동안 원래 자리도 평범한 호박밭 (수확으로 센다, A9)
	place(state, 21, lair - 1, [lair - 2])
	report = move(state, 21, 1)
	check_eq(report.spiky_tile, -1, "쉬는 동안은 안전")
	check_eq(state.stat(2, VictoryLaw.BAKERY), 1, "쉬는 자리 멈춤도 수확")
	_restore(saved)


func test_passing_is_safe_and_shields_block() -> void:
	var saved: Array = _saved()
	var state := _swamp()
	var lair: int = state.spiky_tile
	place(state, 11, lair - 1, [lair - 2])
	var report: MoveReport = move(state, 11, 2)
	check_eq(report.spiky_tile, -1, "지나가기만 하면 안전")
	check_eq(state.spiky_tile, lair, "스피키는 그대로 숨어 있다")
	# 1회 보호막 (긴급 엄폐·림·보호의 물약과 같은 ward)은 막고 사라진다
	var pawn: PlayerPawn = place(state, 11, lair - 2, [lair - 3])
	pawn.ward = true
	report = move(state, 11, 2)
	check(report.spiky_blocked and pawn.has_left_start and pawn.current_tile_idx == lair, "1회 보호막이 사출을 막고 제자리 (A3)")
	check(not pawn.ward, "보호막은 깨진다")
	check_eq(state.spiky_tile, -1, "막아도 스피키는 튀어나와 쉰다")
	# 사출 면역 라운드(기억상실빔)도 막는다
	state.spiky_tile = lair
	state.amnesia_round = state.round_number
	pawn = place(state, 11, lair - 2, [lair - 3])
	report = move(state, 11, 2)
	check(report.spiky_blocked and pawn.has_left_start, "기억상실빔 라운드에는 사출되지 않는다 (A3)")
	state.amnesia_round = -1
	# 공격이 아니므로 방어 카드 팝업 출처가 열리지 않는다
	state.spiky_tile = lair
	pawn = place(state, 11, lair - 2, [lair - 3])
	move(state, 11, 2)
	check(state.attack_source.is_empty(), "스피키 사출은 공격이 아니다 (방어 팝업 없음)")
	_restore(saved)


func test_spiky_rehides_two_rounds_later() -> void:
	var saved: Array = _saved()
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.hotseat_mode = true
	manager.draft_enabled = false
	manager.match_rules = {"board": "ghost_swamp"}
	tree.root.add_child(manager)
	manager.start_game([1, 2] as Array[int], 99)
	var hid: Array[int] = [0]
	manager.event_received.connect(func(kind: StringName, _data: Dictionary) -> void:
		if kind == &"spiky_hid":
			hid[0] += 1)
	var state: GameState = manager.state
	state.round_number = 3
	GhostSwamp.spring_spiky(state)
	state.round_number = 4
	manager._enter_round_start()
	check_eq(state.spiky_tile, -1, "다음 라운드는 쉰다")
	state.round_number = 5
	manager._enter_round_start()
	check(BoardSpec.bakery_tiles.has(state.spiky_tile), "다음다음 라운드 시작에 다시 숨는다 (A4)")
	check_eq(hid[0], 1, "다시 숨을 때 한 번 알린다")
	state.round_number = 6
	manager._enter_round_start()
	check_eq(hid[0], 1, "숨어 있는 동안은 다시 섞지 않는다")
	tree.root.remove_child(manager)
	manager.free()
	_restore(saved)


func test_spiky_survives_a_turn_snapshot() -> void:
	var saved: Array = _saved()
	var state := _swamp()
	var lair: int = state.spiky_tile
	var snapshot: TurnSnapshot = TurnSnapshot.capture(state)
	GhostSwamp.spring_spiky(state)
	snapshot.restore(state, true)
	check_eq(state.spiky_tile, lair, "되감기·동기화 스냅샷에 스피키 자리가 들어 있다")
	check_eq(state.spiky_wake_round, 0, "휴식 라운드도 되돌린다")
	_restore(saved)


## 차원문을 원하는 결과로 열어 본다 (추첨을 건너뛰고 _open_rift의 결과 처리만 시험하려고 roll을 고정한 상태로 시드를 찾는다).
func _open_with(effect: StringName, setup: Callable) -> Array:
	for seed_value: int in range(1, 400):
		var state := _swamp(seed_value)
		var mover: PlayerPawn = setup.call(state)
		var probe := state.rng.state
		var roll: Array = GhostSwamp.roll_rift(state, mover)
		state.rng.state = probe
		if roll[1] == effect:
			return [state, move(state, mover.entity_id, 2)]
	return []


func _at_rift(state: GameState) -> PlayerPawn:
	return place(state, 11, 10, [9])


func test_rift_rim_effects() -> void:
	var saved: Array = _saved()
	var result: Array = _open_with(GhostSwamp.WARP, _at_rift)
	var state: GameState = result[0]
	var report: MoveReport = result[1]
	check_eq(report.rift_side, GhostSwamp.RIM, "림이 나온다")
	check_eq(state.get_pawn(11).current_tile_idx, 22, "반대편 차원문으로 워프 (12 → 22)")
	check_eq(report.rift_tile, 12, "열린 차원문은 12번 (도착한 22번은 다시 열리지 않는다)")
	result = _open_with(GhostSwamp.CARDS, _at_rift)
	state = result[0]
	check_eq(int((result[1] as MoveReport).rift_detail.get("cards", 0)), 2, "카드 2장")
	result = _open_with(GhostSwamp.SHIELD, _at_rift)
	check(((result[0] as GameState).get_pawn(11)).ward, "1회 보호막")
	# 이미 보호막이 있으면 보호막 대신 다른 림 효과
	for seed_value: int in range(1, 200):
		var probe_state := _swamp(seed_value)
		var mover: PlayerPawn = _at_rift(probe_state)
		mover.ward = true
		check(GhostSwamp.roll_rift(probe_state, mover)[1] != GhostSwamp.SHIELD, "보호막이 있으면 보호막은 다시 나오지 않는다 (A6)")
	_restore(saved)


func test_rift_shady_effects() -> void:
	var saved: Array = _saved()
	# 손패 전부 교체: 장수는 그대로, 버린 카드는 덱 밑으로
	var result: Array = _open_with(GhostSwamp.HAND_SWAP, func(state: GameState) -> PlayerPawn:
		state.hands[1] = [&"ACT_02", &"ACT_03", &"ACT_04"]
		return _at_rift(state))
	var state: GameState = result[0]
	check_eq((state.hands[1] as Array).size(), 3, "손패 장수는 그대로")
	check(state.card_deck.slice(0, 3).has(&"ACT_02"), "버린 카드는 덱 맨 밑으로")
	# 말 랜덤 교체: 트랙 위 적 말과 자리 맞교환, 적 말이 없으면 무효
	result = _open_with(GhostSwamp.PAWN_SWAP, func(state: GameState) -> PlayerPawn:
		place(state, 21, 25, [24])
		return _at_rift(state))
	state = result[0]
	check_eq(state.get_pawn(11).current_tile_idx, 25, "내 말은 적 말 자리로")
	check_eq(state.get_pawn(21).current_tile_idx, 12, "적 말은 차원문으로")
	result = _open_with(GhostSwamp.PAWN_SWAP, _at_rift)
	check_eq(int((result[1] as MoveReport).rift_detail.get("target", 0)), -1, "트랙 위 적 말이 없으면 무효 (A5)")
	check_eq((result[0] as GameState).get_pawn(11).current_tile_idx, 12, "제자리")
	# 그대로 턴 종료: 보고서가 남은 굴림 취소를 알린다
	result = _open_with(GhostSwamp.TURN_END, _at_rift)
	check((result[1] as MoveReport).end_turn_now, "남은 굴림을 모두 취소하고 턴 종료 (A7)")
	_restore(saved)


func test_rift_draws_follow_portal_and_restore_source() -> void:
	var saved: Array = _saved()
	for effect: StringName in [GhostSwamp.HAND_SWAP, GhostSwamp.CARDS]:
		var events: Array[String] = []
		var result := _open_with(effect, func(state: GameState) -> PlayerPawn:
			state.hands[1] = [&"ACT_02", &"ACT_03"]
			state.tile_event.connect(func(_id: int, _tile: int, kind: StringName, _detail: Dictionary) -> void:
				if kind == &"rift": events.append("rift"))
			state.card_drawn.connect(func(_player: int, _card: StringName) -> void:
				events.append("draw")
				check_eq(state.draw_source_pawn, 11, "actual reward originates at the rift pawn"))
			return _at_rift(state))
		check_eq(events, ["rift", "draw", "draw"], "one portal precedes two actual draws")
		check_eq((result[0] as GameState).draw_source_pawn, -1, "reward origin restored after event")
	_restore(saved)


func test_rift_odds_are_even() -> void:
	var saved: Array = _saved()
	var state := _swamp(2024)
	var mover: PlayerPawn = _at_rift(state)
	var counts: Dictionary = {}
	for _index: int in 6000:
		var effect: StringName = GhostSwamp.roll_rift(state, mover)[1]
		counts[effect] = int(counts.get(effect, 0)) + 1
	for effect: StringName in GhostSwamp.SHADY_EFFECTS + GhostSwamp.RIM_EFFECTS:
		var share: float = float(counts.get(effect, 0)) / 6000.0
		check(absf(share - 1.0 / 6.0) < 0.025, "%s 확률 1/6 근처 (%.3f, A6)" % [effect, share])
	_restore(saved)


func test_jack_o_lantern_variant() -> void:
	var saved: Array = _saved()
	_swamp()
	AugmentRegistry.apply_board_variants()
	var law := VictoryLaw.new("LAW_02")
	check_eq(law.law_name, "잭 오 랜턴", "유령 늪의 LAW_02는 잭 오 랜턴")
	check(law.condition_text().contains("호박밭"), "조건: 호박밭에 멈춤")
	var variant: Dictionary = VictoryLaw.variant("LAW_02")
	check_eq(str(variant.get("result_phrase", "")), "JACK-O'-LANTERN!", "만화 제목")
	check_eq(StringName(variant.get("stage", &"")), &"jack_o_lantern", "전용 도입 무대")
	_restore(saved)
	check_eq(VictoryLaw.new("LAW_02").law_name, "봉인된 에르핀의 식권", "되돌리면 원래 이름")
