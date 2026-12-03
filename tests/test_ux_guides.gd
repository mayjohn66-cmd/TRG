# File: res://tests/test_ux_guides.gd
# Class: class_name TestUxGuides
# Role: HANDOFF-059 UX 안내의 엔진 쪽 계산.
#       UX-02: 방어 카드(수은 보호막)를 쥐고도 막지 못한 사출에 화면용 이유(hit_undefendable)가 붙는지 (판정·통계는 그대로).
#       UX-03: 말 고르기 미리보기가 공개된 강제 정지 칸(땅 정령·전기자석파)에서 끊기는지.
#       UX-07: 다단계 도구의 pending_steps()가 시간 초과 때 cash_out이 확정할 값과 같은지 (상태는 그대로).
class_name TestUxGuides
extends TestCase


func _setup(seed_value: int) -> GameState:
	var state := GameState.new()
	state.boost_gimmicks = false
	state.setup([1, 2] as Array[int], seed_value)
	for player_id: Variant in state.hands.keys():
		(state.hands[player_id] as Array).clear()
	return state


func _reasons(state: GameState) -> Array:
	var seen: Array = []
	state.hit_undefendable.connect(func(pawn_id: int, reason: StringName) -> void: seen.append([pawn_id, reason]))
	return seen


func test_neutral_domino_super_when_holding_counter() -> void:
	var state := _setup(901)
	state.hands[2].append(&"CNT_09")
	var seen: Array = _reasons(state)
	for pair: Array in [[&"neutral", 21], [&"domino", 22], [&"super", 23]]:
		place(state, int(pair[1]), 10, [9])
		state.send_unblockable(state.get_pawn(int(pair[1])), 1, pair[0])
	check_eq(seen, [[21, &"neutral"], [22, &"domino"], [23, &"super"]], "출처마다 이유가 붙는다")
	check_eq(state.unblockable_cause, &"", "원인은 사출 뒤 지운다")


func test_no_reason_without_counter_or_with_attack_record() -> void:
	var state := _setup(902)
	var seen: Array = _reasons(state)
	place(state, 21, 10, [9])
	state.send_unblockable(state.get_pawn(21), 1, &"neutral")
	check(seen.is_empty(), "방어 카드가 없으면 말할 것이 없다")
	state.hands[2].append(&"CNT_09")
	place(state, 22, 12, [11])
	state.begin_attack({"kind": &"capture", "attacker": 1, "attacker_pawn": 11})
	state.send_to_start(state.get_pawn(22), 1)
	state.end_attack()
	check(seen.is_empty(), "공격 기록이 남는 잡기는 방어 팝업이 뜨므로 이유를 달지 않는다")
	place(state, 23, 14, [13])
	state.send_to_start(state.get_pawn(23), 2)
	check(seen.is_empty(), "내가 내 말을 보낸 것에는 달지 않는다")


func test_ban_and_mercury() -> void:
	var state := _setup(903)
	state.hands[2].append(&"CNT_09")
	state.banned_turns[2] = 1
	var seen: Array = _reasons(state)
	place(state, 21, 10, [9])
	state.begin_attack({"kind": &"capture", "attacker": 1, "attacker_pawn": 11})
	state.send_to_start(state.get_pawn(21), 1)
	state.end_attack()
	check_eq(seen, [[21, &"ban"]], "밴 중에는 방어 카드를 낼 수 없다")
	seen.clear()
	state.banned_turns.erase(2)
	state.hands[2].clear()
	place(state, 22, 12, [11])
	state.get_pawn(22).mercury = true
	state.begin_attack({"kind": &"capture", "attacker": 1, "attacker_pawn": 11})
	state.send_to_start(state.get_pawn(22), 1)
	state.end_attack()
	check_eq(seen, [[22, &"mercury"]], "수은 보호막은 잡기를 막지 않는다 (방어 카드가 없어도 알린다)")
	check(not state.get_pawn(22).has_left_start, "판정은 그대로: 잡혀서 출발선")


## UX-03: 말 고르기 미리보기는 공개된 강제 정지 칸(전기자석파)에서 끊긴다. 숨긴 함정·내 함정·보호막이 있으면 끊지 않는다.
func test_preview_stops_at_public_magnet() -> void:
	var state := _setup(904)
	place(state, 21, 5, [4])
	var pawn: PlayerPawn = state.get_pawn(21)
	var path: Array[int] = [6, 7, 8, 9, 10] as Array[int]
	var magnet := TrapMagnet.new(1)
	magnet.is_hidden_trap = false
	state.place_attachment(7, magnet)
	check_eq(MainBoard.public_forced_stop(state, pawn, path), {"index": 1, "reason": &"magnet"}, "공개된 남의 전기자석파에서 멈춘다")
	magnet.is_hidden_trap = true
	check(MainBoard.public_forced_stop(state, pawn, path).is_empty(), "숨긴 함정은 비밀")
	magnet.is_hidden_trap = false
	pawn.ward = true
	check(MainBoard.public_forced_stop(state, pawn, path).is_empty(), "보호막이 막는다")
	pawn.ward = false
	magnet.owner_id = 2
	check(MainBoard.public_forced_stop(state, pawn, path).is_empty(), "내 함정에는 걸리지 않는다")
	magnet.owner_id = 1
	check(MainBoard.public_forced_stop(state, pawn, [6, 7] as Array[int]).is_empty(), "도착 칸이면 어차피 멈추므로 끊지 않는다")
	var report: MoveReport = move(state, 21, 5)
	check(report.stopped_early and state.get_pawn(21).current_tile_idx == 7, "엔진도 같은 칸에서 멈춘다")


func test_preview_stops_at_earth_spirit() -> void:
	var saved: Array = [BoardSpec.tile_count, BoardSpec.board_id, BoardCatalog.current_id]
	var state := GameState.new()
	state.boost_gimmicks = false
	state.match_rules = {"board": "spirit_mountain"}
	state.setup([1, 2] as Array[int], 905)
	var tile: int = BoardSpec.spirit_tiles[1]
	state.spirits[tile] = MountainSpirits.EARTH
	place(state, 11, tile - 2, [tile - 3])
	var path: Array[int] = [tile - 1, tile, tile + 1, tile + 2] as Array[int]
	check_eq(MainBoard.public_forced_stop(state, state.get_pawn(11), path), {"index": 1, "reason": &"earth"}, "땅 정령 칸에서 끊긴다")
	var report: MoveReport = move(state, 11, 4)
	check_eq(state.get_pawn(11).current_tile_idx, tile, "엔진도 그 칸에서 멈춘다 (%s)" % report.spirit)
	var def: Dictionary = BoardCatalog.def_of(saved[1])
	BoardSpec.apply(int(saved[0]), def["portal"], def["shop"], saved[1])
	BoardCatalog.current_id = saved[2]
	AugmentRegistry.apply_board_variants()


func test_pending_steps_matches_cash_out() -> void:
	var tested: Array = []
	for tool_id: StringName in [&"REVOLVER", &"DICE_PIRATE", &"DICE_CROC", &"DICE_BLACKJACK", &"DICE_YACHT", &"HOLDEM", &"DICE_SODA"]:
		for seed_value: int in range(900, 960):
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var tool: BaseJudgmentTool = ToolRegistry.create(tool_id)
			tool.on_turn_begin(rng)
			check_eq(tool.pending_steps(), -1, "%s: 시작 전에는 -1" % tool_id)
			tool.roll(rng)
			if not tool.has_pending_state():
				continue  # 첫 시도에 끝났다 (터짐·물림 등): 다른 씨앗으로
			var expected: int = tool.pending_steps()
			check(expected >= 0, "%s: 중간 상태면 0 이상" % tool_id)
			check_eq(tool.pending_steps(), expected, "%s: 두 번 읽어도 같다 (상태를 바꾸지 않는다)" % tool_id)
			check_eq(tool.cash_out().steps, expected, "%s: 시간 초과 확정값과 같다" % tool_id)
			check_eq(tool.pending_steps(), -1, "%s: 확정 뒤에는 -1" % tool_id)
			tested.append(tool_id)
			break
	check_eq(tested.size(), 7, "다단계 도구 7종 모두 확인 (%s)" % str(tested))
