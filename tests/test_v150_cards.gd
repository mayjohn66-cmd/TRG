# File: res://tests/test_v150_cards.gd
# Class: class_name TestV150Cards
# Role: 1.5.0 M4 (HANDOFF-101 · V1_5 5~7절) - 공용 특수 승리 LAW_12·LAW_13, 생떼 카드 ACT_29·30·34, 초증강 SUPER_22·23: 규칙·방어·초반 보호·역주행 하한·되돌리기·봇·잠금.
class_name TestV150Cards
extends TestCase

const REAL_DRAFT_SCHEDULE: bool = true  # 실제 일정(4라운드부터 증강·잡기)으로 본다


## 실제 32칸 판 (코너 8·16·24 · 빵집 5·13·19·30 · 옷장 12·22 · 부스터 3·27). 5라운드 = 잡기 가능, 템포 업 전.
func _match(players: int = 3) -> GameState:
	BoardSpec.apply(32)
	var state: GameState = make_state(players, 7)
	state.round_number = 5
	for id: int in range(1, players + 1):
		(state.hands[id] as Array).clear()
	return state


func _manager(players: Array[int] = [1, 2, 3], seed_value: int = 4242) -> TurnManager:
	BoardSpec.apply(32)
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.draft_enabled = false
	manager.hotseat_mode = true
	tree.root.add_child(manager)
	defer_free(manager)
	manager.set_process(false)
	manager.start_game(players, seed_value, {})
	manager.state.round_number = 5
	for id: int in players:
		(manager.state.hands[id] as Array).clear()
	manager.act(&"proceed")
	return manager


func _play(manager: TurnManager, player: int, id: StringName, params: Dictionary) -> void:
	var payload: Dictionary = params.duplicate()
	payload["player_id"] = player
	payload["card_id"] = id
	manager.act(&"play_card", payload)


func _record(manager: TurnManager, kinds: Array[StringName]) -> Array:
	var log: Array = []
	manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		if kinds.has(kind): log.append([kind, data]))
	return log


func _tile(state: GameState, pawn_id: int) -> int:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	return pawn.current_tile_idx if pawn.has_left_start else -1


## 카드를 내고 방어 없이 정산까지.
func _shift(state: GameState, player: int, kind: StringName, spot: int) -> bool:
	state.begin_attack({"kind": &"card", "card_id": MassShift.CARD_IDS[kind], "attacker": player})
	var ok: bool = exec(state, MassShiftCommand.new(player, kind, spot))
	state.end_attack()
	return ok


func cleanup() -> void:
	BoardSpec.apply(24)
	super()


# --- 잠금 -----------------------------------------------------------------

func test_everything_is_gated_until_150() -> void:
	for id: StringName in [&"ACT_29", &"ACT_30", &"ACT_34"]:
		check(int(CardRegistry.DECK_COMPOSITION.get(id, 0)) == 2 and CardRegistry.get_card(id) != null, "%s 2장 등록" % id)
	BoardSpec.apply(32)
	ReleaseGate.preview = true
	var open_total: int = 0
	for id: StringName in CardRegistry.DECK_COMPOSITION:
		open_total += CardRegistry.deck_copies(id)
	check_eq(open_total, 118, "1.5.0 기본 덱 118장")
	check(LawRegistry.ALL_IDS.has("LAW_12") and LawRegistry.ALL_IDS.has("LAW_13"), "법전 2종 등록")
	if ReleaseGate.compare(ReleaseGate.current_version(), "1.5.0") < 0:
		ReleaseGate.preview = false
		for id: StringName in [&"ACT_29", &"ACT_30", &"ACT_34"]:
			check_eq(CardRegistry.deck_copies(id), 0, "%s는 1.5.0 전 덱에 없다" % id)
		for id: StringName in [&"SUPER_22", &"SUPER_23", &"AUG_LAW_12", &"AUG_LAW_13"]:
			check(not ReleaseGate.is_open(str(ReleaseGate.AUGMENT_SINCE.get(id, ""))), "%s는 1.5.0 전 드래프트에 없다" % id)
		var manager: TurnManager = _manager()
		check(not manager._auto_law_candidates().any(func(id: String) -> bool: return id in ["LAW_12", "LAW_13"]), "자동 법전에도 나오지 않는다")
		ReleaseGate.preview = true
		check(manager._auto_law_candidates().has("LAW_12") and manager._auto_law_candidates().has("LAW_13"), "공개되면 자동 법전 후보")
		check_eq(LawRegistry.open_ids().size(), 13, "공개되면 법전 13종")
		ReleaseGate.preview = false
		check_eq(LawRegistry.open_ids().size(), 11, "그 전에는 수집 분모가 11종 그대로 (ACH_16)")
		ReleaseGate.preview = true


# --- 완벽한 균형 (LAW_12) ---------------------------------------------------

func test_balance_counts_once_per_own_turn_end() -> void:
	var state: GameState = _match()
	place(state, 11, 2)
	place(state, 12, 18)
	check(SpecialVictory.note_balance(state, 1).is_empty() and state.stat(1, VictoryLaw.BALANCE) == 0, "법전에 없으면 세지 않는다")
	add_law(state, "LAW_12")
	check_eq(SpecialVictory.note_balance(state, 1), [11, 12] as Array[int], "2↔18")
	check_eq(state.stat(1, VictoryLaw.BALANCE), 1, "+1")
	place(state, 13, 8)
	place(state, 14, 24)
	SpecialVictory.note_balance(state, 1)
	check_eq(state.stat(1, VictoryLaw.BALANCE), 2, "두 쌍이어도 +1, 같은 자리를 지켜도 다음 차례에 또 센다")
	check(VictoryChecker.newly_qualified(state, [1, 2, 3] as Array[int], 1, true).any(func(e: Dictionary) -> bool: return int(e["player"]) == 1 and String(e["reason"]) == "LAW_12"), "2회면 승리")
	for id: int in [11, 12, 13, 14]:
		place(state, id, 0, [], false)
	place(state, 11, 16)
	check(VictoryLaw.balance_pair(state, 1).is_empty(), "대기 중인 0번 말과의 16칸은 세지 않는다")
	place(state, 12, 15)
	place(state, 13, 31)
	check_eq(VictoryLaw.balance_pair(state, 1), [12, 13] as Array[int], "15↔31")
	place(state, 13, 30)
	check(VictoryLaw.balance_pair(state, 1).is_empty(), "1칸만 밀려도 깨진다")
	check(VictoryLaw.RESETTABLE_KEYS.has(VictoryLaw.BALANCE) and VictoryLaw.RESETTABLE_KEYS.has(VictoryLaw.DOUBLE_BACK), "이의 있음!으로 지울 수 있다")


func test_balance_is_drafted_only_while_someone_has_two_pawns_left() -> void:
	var state: GameState = _match(2)
	check(SpecialVictory.law_possible(state, "LAW_12"), "시작할 때는 가능")
	for id: int in [11, 12, 13, 21, 22, 23]:
		state.get_pawn(id).is_finished = true
	check(not SpecialVictory.law_possible(state, "LAW_12"), "모두 1개만 남으면 나오지 않는다")
	state.get_pawn(23).is_finished = false
	check(SpecialVictory.law_possible(state, "LAW_12"), "한 명이라도 2개 남았으면 나온다")


func test_balance_wins_through_the_turn_flow() -> void:
	var manager: TurnManager = _manager()
	var state: GameState = manager.state
	add_law(state, "LAW_12")
	place(state, 11, 5)
	place(state, 12, 21)
	var log: Array = _record(manager, [&"law_balance", &"player_ranked"])
	manager.advance_to_next_player()
	check(log.size() == 1 and int(log[0][1]["value"]) == 1, "내 차례 끝에 +1 (%s)" % str(log))
	manager.advance_to_next_player()
	manager.advance_to_next_player()
	check_eq(log.size(), 1, "남의 차례 끝에는 세지 않는다")
	manager.advance_to_next_player()
	check(state.is_graduated(1) and StringName(state.rank_reasons[1]) == &"LAW_12", "두 번째 차례 끝에 특수 승리")


# --- 배로 갚아준다! (LAW_13) -------------------------------------------------

func _revenge_state() -> GameState:
	var state: GameState = _match()
	state.boost_gimmicks = true
	add_law(state, "LAW_13")
	return state


## 부스터가 켜진 11번 말이 눈금 steps로 도착할 칸.
func _revenge_landing(steps: int) -> int:
	var probe: GameState = _revenge_state()
	probe.get_pawn(11).revenge_boost = true
	return MoveExecutor.preview_path(probe, probe.get_pawn(11), steps).back()


func test_double_back_counts_revenge_sorties_not_pawns() -> void:
	var land: int = _revenge_landing(3)
	var state: GameState = _revenge_state()
	place(state, 21, land)
	place(state, 22, land)
	state.get_pawn(22).carrier = state.get_pawn(21)
	state.get_pawn(21).carried.append(state.get_pawn(22))
	state.get_pawn(11).revenge_boost = true
	move(state, 11, 3)
	check(not state.get_pawn(21).has_left_start and not state.get_pawn(22).has_left_start, "업힌 두 말을 함께 잡았다")
	check_eq(state.stat(1, VictoryLaw.DOUBLE_BACK), 1, "한 번의 출발은 +1")
	place(state, 23, 20)
	place(state, 11, 17)
	move(state, 11, 3)
	check_eq(state.stat(1, VictoryLaw.DOUBLE_BACK), 1, "출발 이동이 아닌 처치는 세지 않는다")
	var plain: GameState = _revenge_state()
	place(plain, 21, 4)
	move(plain, 11, 4)
	check(not plain.get_pawn(21).has_left_start and plain.stat(1, VictoryLaw.DOUBLE_BACK) == 0, "부스터 없는 출발은 세지 않는다")


func test_defended_revenge_kill_is_not_counted() -> void:
	var land: int = _revenge_landing(3)
	var state: GameState = _revenge_state()
	(state.hands[2] as Array).append(&"CNT_09")
	place(state, 21, land)
	state.get_pawn(11).revenge_boost = true
	move(state, 11, 3)
	check_eq(state.stat(1, VictoryLaw.DOUBLE_BACK), 0, "방어할 수 있는 동안에는 아직 세지 않는다")
	var entry: Dictionary = CardCounter.open_attacks(state, 2, &"CNT_09")[0]
	exec(state, CounterCommand.new(2, &"CNT_09", int(entry["id"])))
	check(state.get_pawn(21).has_left_start and state.stat(1, VictoryLaw.DOUBLE_BACK) == 0, "막으면 세지 않는다")
	var passed: GameState = _revenge_state()
	(passed.hands[2] as Array).append(&"CNT_09")
	place(passed, 21, land)
	passed.get_pawn(11).revenge_boost = true
	move(passed, 11, 3)
	passed.commit_attack(CardCounter.open_attacks(passed, 2, &"CNT_09")[0])
	check_eq(passed.stat(1, VictoryLaw.DOUBLE_BACK), 1, "막지 않으면 그때 센다")


# --- OMR 밀려 쓰기 (ACT_29) --------------------------------------------------

func test_omr_shifts_every_pawn_and_clamps() -> void:
	var state: GameState = _match()
	place(state, 11, 1)
	place(state, 12, 10)
	place(state, 21, 15)
	place(state, 31, 31)
	check(_shift(state, 1, MassShift.OMR, -1), "뒤로")
	check_eq([_tile(state, 11), _tile(state, 12), _tile(state, 21), _tile(state, 31), _tile(state, 13)], [1, 9, 14, 30, -1], "모두 1칸 뒤로, 1번 칸 하한, 대기 말은 그대로")
	MassShift.settle(state)
	check(state.mass_pending.is_empty(), "정산 끝")
	place(state, 31, 31)
	check(_shift(state, 1, MassShift.OMR, 1), "앞으로")
	check(not state.get_pawn(31).is_finished, "완주는 방어 여부가 정해진 뒤")
	MassShift.settle(state)
	check(state.get_pawn(31).is_finished, "31번은 앞으로 밀리면 완주")
	for id: int in [11, 12, 21]:
		place(state, id, 0, [], false)
	check(not CardOmr.new().could_play(state, 1), "트랙 위에 말이 없으면 낼 수 없다")
	place(state, 21, 1)
	check(not CardOmr.new().can_play(state, 1, {"direction": -1}) and CardOmr.new().can_play(state, 1, {"direction": 1}), "아무도 못 움직이는 방향은 고를 수 없다")


func test_omr_overlap_priority() -> void:
	var state: GameState = _match()
	place(state, 11, 2)
	place(state, 21, 1)
	_shift(state, 1, MassShift.OMR, -1)
	MassShift.settle(state)
	check(_tile(state, 11) == 1 and _tile(state, 21) == -1, "시전자 말 우선")
	state = _match()
	place(state, 21, 1)
	place(state, 31, 2)
	_shift(state, 1, MassShift.OMR, -1)
	MassShift.settle(state)
	check(_tile(state, 31) == 1 and _tile(state, 21) == -1, "적끼리는 원래 앞선 말 우선")
	state = _match()
	place(state, 21, 9)
	place(state, 31, 9)
	_shift(state, 1, MassShift.OMR, 1)
	MassShift.settle(state)
	check(_tile(state, 21) == 10 and _tile(state, 31) == 10, "원래 함께 서 있던 말끼리는 그대로")
	state = _match()
	state.round_number = 2
	place(state, 11, 2)
	place(state, 21, 1)
	_shift(state, 1, MassShift.OMR, -1)
	MassShift.settle(state)
	check(_tile(state, 11) == 1 and _tile(state, 21) == 1, "1~3라운드에는 겹쳐도 공존")


func test_omr_arrival_springs_traps() -> void:
	var state: GameState = _match()
	place(state, 21, 9)
	state.place_attachment(10, TrapMimic.new(1))
	_shift(state, 1, MassShift.OMR, 1)
	check(_tile(state, 21) == 10, "정산 전에는 서 있기만 한다")
	MassShift.settle(state)
	check_eq(_tile(state, 21), -1, "밀려 들어간 칸의 함정이 발동한다")


func test_defending_a_mass_shift_keeps_only_that_players_pawns() -> void:
	var manager: TurnManager = _manager()
	var state: GameState = manager.state
	(state.hands[1] as Array).append(&"ACT_29")
	(state.hands[2] as Array).append(&"CNT_10")
	place(state, 11, 2)
	place(state, 21, 1)
	place(state, 22, 12)
	place(state, 31, 20)
	_play(manager, 1, &"ACT_29", {"direction": -1})
	check(manager.counter_pending(), "1칸 밀린 상대에게 방어를 묻는다")
	check(not state.mass_pending.is_empty() and _tile(state, 21) == 1, "정산은 답을 기다린다")
	_play(manager, 2, &"CNT_10", {})
	check(not manager.counter_pending() and state.mass_pending.is_empty(), "답하면 정산까지 끝난다")
	check_eq([_tile(state, 11), _tile(state, 21), _tile(state, 22), _tile(state, 31)], [1, 1, 12, 19], "막은 사람의 말만 제자리, 겹쳐도 사출되지 않는다")
	check(manager.current_player_id() == 1 and manager.current_state == TurnManager.State.PHASE_TURN_BEGIN, "시전자의 차례가 이어진다")


func test_passing_a_mass_shift_defence_ejects_and_scores_once() -> void:
	var manager: TurnManager = _manager()
	var state: GameState = manager.state
	(state.hands[1] as Array).append(&"ACT_29")
	(state.hands[2] as Array).append(&"CNT_10")
	place(state, 11, 2)
	place(state, 21, 1)
	place(state, 22, 6)
	_play(manager, 1, &"ACT_29", {"direction": -1})
	manager.act(&"counter_pass", {"player_id": 2})
	check(_tile(state, 21) == -1 and not manager.counter_pending() and state.mass_pending.is_empty(), "막지 않으면 사출")
	check_eq(state.stat(1, &"kills"), 1, "처치 1")


# --- 옥상으로 따라와! (ACT_34) ------------------------------------------------

func test_rooftop_gathers_and_clears() -> void:
	var state: GameState = _match()
	check(not CardRooftop.new().could_play(state, 1), "코너 근처에 말이 없으면 낼 수 없다")
	place(state, 11, 13)
	place(state, 21, 19)
	place(state, 31, 16)
	place(state, 32, 20)
	check(CardRooftop.is_target_tile(state, 16) and not CardRooftop.is_target_tile(state, 8) and not CardRooftop.is_target_tile(state, 12), "앞뒤 3칸 안에 말이 있는 코너만")
	_shift(state, 1, MassShift.ROOFTOP, 16)
	MassShift.settle(state)
	check_eq([_tile(state, 11), _tile(state, 21), _tile(state, 31), _tile(state, 32)], [16, -1, -1, 20], "시전자 말만 남고 4칸 밖은 무사")
	state = _match()
	place(state, 21, 14)
	place(state, 31, 17)
	_shift(state, 1, MassShift.ROOFTOP, 16)
	MassShift.settle(state)
	check(_tile(state, 31) == 16 and _tile(state, 21) == -1, "시전자 말이 없으면 코너에 가까웠던 말")
	state = _match()
	state.round_number = 3
	place(state, 11, 14)
	place(state, 21, 17)
	_shift(state, 1, MassShift.ROOFTOP, 16)
	MassShift.settle(state)
	check(_tile(state, 11) == 16 and _tile(state, 21) == 16, "초반 보호: 소집만 하고 공존")
	state = _match()
	place(state, 11, 14)
	place(state, 21, 17)
	state.get_pawn(21).ward = true
	_shift(state, 1, MassShift.ROOFTOP, 16)
	MassShift.settle(state)
	check(_tile(state, 21) == 16 and not state.get_pawn(21).ward, "1회 보호막: 소집은 되고 사출만 막는다")


func test_rooftop_is_blocked_for_a_pacifist_and_undone_by_rollback() -> void:
	var state: GameState = _match()
	SuperStatus.set_pacifist(state, 1)
	check(SuperStatus.card_blocked(state, 1, &"ACT_34") and not SuperStatus.card_blocked(state, 1, &"ACT_29"), "평화주의자는 옥상 소집을 못 쓴다")
	var manager: TurnManager = _manager()
	state = manager.state
	(state.hands[1] as Array).append(&"ACT_34")
	(state.hands[2] as Array).append(&"CNT_01")
	place(state, 11, 14)
	place(state, 21, 17)
	_play(manager, 1, &"ACT_34", {"tile": 16})
	check(manager.counter_pending(), "방어 창")
	_play(manager, 2, &"CNT_01", {})
	check(_tile(state, 11) == 14 and _tile(state, 21) == 17 and state.mass_pending.is_empty(), "바이츠 더 더스트: 소집 자체가 없던 일")
	check_eq(manager.current_player_id(), 2, "공격한 사람의 차례는 끝난다")


# --- 트릭 (ACT_30) ----------------------------------------------------------

func test_trick_swaps_the_tool_for_exactly_one_turn() -> void:
	var manager: TurnManager = _manager()
	var state: GameState = manager.state
	(state.hands[1] as Array).append(&"ACT_30")
	var original: BaseJudgmentTool = state.tools[2]
	var log: Array = _record(manager, [&"tool_trick_started", &"tool_trick_ended"])
	_play(manager, 1, &"ACT_30", {"target_player": 2})
	check(state.tool_tricks.has(2) and state.tools[2] == original, "걸린 뒤에도 자기 차례 전에는 그대로")
	check(not CardTrick.new().can_play(state, 1, {"target_player": 2}), "이미 걸린 사람에게 또 걸 수 없다")
	state.rest_next_turn[2] = true
	manager.advance_to_next_player()
	check(state.tool_tricks.has(2) and state.tools[2] == original, "쉬는 차례에는 쓰이지 않고 미뤄진다")
	while manager.current_player_id() != 2:
		manager.advance_to_next_player()
	var swapped: BaseJudgmentTool = state.tools[2]
	check(swapped != original and swapped.tool_id != original.tool_id and ReleaseGate.tool_open(swapped.tool_id), "그 차례는 다른 도구 (%s)" % swapped.tool_id)
	check(not state.tool_tricks.has(2), "한 번 쓰면 사라진다")
	manager._begin_turn(false)
	check(state.tools[2] == swapped, "같은 차례의 추가 굴림도 바뀐 도구")
	manager.advance_to_next_player()
	check(state.tools[2] == original and state.swapped_tools.is_empty(), "차례가 끝나면 원래 도구로")
	check_eq(log.map(func(e: Array) -> StringName: return e[0]), [&"tool_trick_started", &"tool_trick_ended"], "시작·끝 알림 한 번씩")


func test_trick_can_be_defended_and_reflected() -> void:
	var manager: TurnManager = _manager()
	var state: GameState = manager.state
	(state.hands[1] as Array).append(&"ACT_30")
	(state.hands[2] as Array).append(&"CNT_03")
	_play(manager, 1, &"ACT_30", {"target_player": 2})
	check(manager.counter_pending(), "공격 방어로 막을 수 있다")
	_play(manager, 2, &"CNT_03", {})
	check(not state.tool_tricks.has(2) and state.tool_tricks.has(1), "우노 리버스: 건 사람에게 돌아간다")
	var state2: GameState = _match()
	exec(state2, ToolTrickCommand.new(1, 2))
	var before: Dictionary = TurnSnapshot.capture(state2).to_dict()
	var copy: GameState = _match()
	TurnSnapshot.from_dict(before).restore(copy, true)
	check_eq(copy.tool_tricks, state2.tool_tricks, "스냅샷에 담긴다")


func test_tool_augment_during_a_tricked_turn_changes_the_kept_tool() -> void:
	var state: GameState = _match()
	state.tool_tricks[1] = &"YUT"
	check(ToolTrickCommand.begin(state, 1) and (state.tools[1] as BaseJudgmentTool).tool_id == &"YUT", "차례 시작에 교체")
	ToolTrickCommand.restore(state)
	state.tools[1] = ToolRegistry.create(&"YUT")
	state.tool_tricks[1] = &"YUT"
	check(ToolTrickCommand.begin(state, 1) and (state.tools[1] as BaseJudgmentTool).tool_id != &"YUT", "그사이 같은 도구를 얻었으면 다른 것으로 다시 뽑는다")


# --- 역주행 라운드 (SUPER_22) -------------------------------------------------

func test_reverse_round_walks_back_and_stops_at_one() -> void:
	var state: GameState = _match()
	check(SuperAugments.is_available(SuperAugments.REVERSE_ROUND, state, 1), "고를 수 있다")
	check(bool(SuperAugments.apply(SuperAugments.REVERSE_ROUND, state, 1).get("ok", false)) and state.movement_direction() == -1, "이번 라운드 역방향")
	check(not SuperAugments.is_available(SuperAugments.REVERSE_ROUND, state, 1), "겹쳐 켤 수 없다")
	place(state, 11, 10)
	var report: MoveReport = move(state, 11, 4)
	check(_tile(state, 11) == 6 and report.backward and report.path == ([9, 8, 7, 6] as Array[int]), "10 → 6 (%s)" % str(report.path))
	move(state, 11, 20)
	check(_tile(state, 11) == 1 and not state.get_pawn(11).is_finished, "1번 칸에서 멈춘다")
	report = move(state, 11, 5)
	check(_tile(state, 11) == 1 and report.path.is_empty(), "1번 칸에서는 움직이지 않는다")
	move(state, 12, 4)
	check_eq(_tile(state, 12), 4, "대기 말은 앞으로 출격")
	place(state, 21, 15)
	place(state, 11, 18)
	move(state, 11, 3)
	check(_tile(state, 11) == 15 and _tile(state, 21) == -1, "역주행 처치 인정")
	state.round_number = 6
	check(state.movement_direction() == 1, "다음 라운드에는 원래대로")
	move(state, 11, 2)
	check_eq(_tile(state, 11), 17, "앞으로")
	state.round_number = 5
	place(state, 11, 20)
	MoveExecutor.forced_advance(state, state.get_pawn(11), 2)
	check_eq(_tile(state, 11), 22 if BoardSpec.portal_tiles.is_empty() else _tile(state, 11), "카드로 미는 이동은 적힌 방향")


func test_reverse_round_meets_the_wrong_way_sign() -> void:
	var state: GameState = _match()
	SuperStatus.set_reverse(state)
	place(state, 11, 12)
	state.place_attachment(10, TrapReverse.new(2))
	move(state, 11, 6)
	check_eq(_tile(state, 11), 14, "10번 표지판에서 남은 4칸을 다시 앞으로: 10 → 14")
	place(state, 11, 31)
	state.place_attachment(29, TrapReverse.new(2))
	move(state, 11, 6)
	check(state.get_pawn(11).is_finished, "다시 앞으로 뒤집히면 결승선도 넘는다")


func test_reverse_round_never_locks_a_game() -> void:
	var manager: TurnManager = _manager()
	var state: GameState = manager.state
	SuperStatus.set_reverse(state)
	for id: int in [11, 12, 13, 14]:
		place(state, id, 1)
	manager.act(&"roll", {"player_id": 1})
	var controller := BotController.new()
	defer_free(controller)
	controller.manager = manager
	controller.bot_players = [1, 2, 3] as Array[int]
	controller.instant = true
	controller.enabled = true
	var ticks: int = 0
	while manager.current_player_id() == 1 and ticks < 300:
		controller.tick(0.0)
		ticks += 1
	check(manager.current_player_id() != 1, "모든 말이 1번 칸이어도 차례가 넘어간다 (%d)" % ticks)
	check([11, 12, 13, 14].all(func(id: int) -> bool: return _tile(state, id) == 1), "아무도 움직이지 않았다")


# --- 보드 대환장 셔플 (SUPER_23) ----------------------------------------------

func test_board_shuffle_is_a_permutation_without_side_effects() -> void:
	for seed_value: int in 30:
		var state: GameState = _match()
		state.rng.seed = seed_value
		var spots: Dictionary = {11: 2, 12: 9, 21: 14, 22: 20, 31: 29}
		for id: int in spots:
			place(state, id, spots[id])
		state.get_pawn(13).has_left_start = true
		state.get_pawn(13).carrier = state.get_pawn(11)
		state.get_pawn(11).carried.append(state.get_pawn(13))
		state.sync_stack_position(state.get_pawn(11))
		state.place_attachment(4, TrapPit.new(2))
		state.place_attachment(17, TrapReverse.new(3))
		state.get_pawn(14).is_finished = true
		var hands_before: int = (state.hands[1] as Array).size()
		var seen: Array = []
		state.board_shuffled.connect(func(moves: Array[Dictionary], traps: Array) -> void: seen.append([moves, traps]))
		check(bool(SuperAugments.apply(SuperAugments.BOARD_SHUFFLE, state, 1).get("ok", false)), "셔플")
		var after: Array = spots.keys().map(func(id: int) -> int: return _tile(state, id))
		var sorted_after: Array = after.duplicate()
		sorted_after.sort()
		check_eq(sorted_after, [2, 9, 14, 20, 29], "자리 집합은 그대로")
		check(spots.keys().all(func(id: int) -> bool: return _tile(state, id) != spots[id]), "모두 자리가 바뀐다")
		check_eq(_tile(state, 13), _tile(state, 11), "업힌 말은 함께")
		var traps: Array[int] = []
		for tile: TileNode in state.board.tiles:
			if tile.has_trap():
				traps.append(tile.tile_id)
		check(traps.size() == 2 and (seen[0][1] as Array).all(func(trap: Dictionary) -> bool: return int(trap["from"]) != int(trap["to"])), "함정 2개도 다른 칸으로 (%s)" % str(traps))
		check(traps.all(func(tile: int) -> bool: return not BoardSpec.is_special_tile(tile) and tile != 0 and state.leaders_at(tile).is_empty()), "말 없는 일반 칸에")
		check(seen.size() == 1 and (seen[0][0] as Array).size() == 5 and (seen[0][1] as Array).size() == 2, "화면 알림")
		check(state.get_pawn(14).is_finished and (state.hands[1] as Array).size() == hands_before and state.attack_log.is_empty(), "완주·손패·공격 기록은 그대로")
	var lonely: GameState = _match()
	place(lonely, 11, 5)
	check(not SuperAugments.is_available(SuperAugments.BOARD_SHUFFLE, lonely, 1), "트랙 위 말이 1개 이하면 나오지 않는다")


# --- 봇 --------------------------------------------------------------------

func test_bots_play_the_new_cards_sensibly() -> void:
	var state: GameState = _match()
	place(state, 11, 14)
	place(state, 21, 17)
	place(state, 31, 18)
	var used: Dictionary = {}
	for seed_value: int in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for id: StringName in [&"ACT_29", &"ACT_30", &"ACT_34"]:
			(state.hands[1] as Array).assign([id])
			var plan: Dictionary = BotBrain.plan_turn_card(state, 1, {}, rng)
			if not plan.is_empty():
				used[id] = true
				check(CardRegistry.get_card(id).is_legal(state, 1, plan["params"]), "%s 규칙에 맞게 낸다" % id)
	check(used.has(&"ACT_30") and used.has(&"ACT_34"), "트릭·옥상을 쓴다 (%s)" % str(used))
	check(BotBrain.mass_shift_value(state, 2, MassShift.ROOFTOP, 16) > 0.0 and BotBrain.mass_shift_value(state, 1, MassShift.ROOFTOP, 16) > 3.0, "이득 계산")
	(state.hands[2] as Array).assign([&"CNT_10"])
	_shift(state, 1, MassShift.OMR, 1)
	var entry: Dictionary = CardCounter.open_attacks(state, 2, &"CNT_10")[0]
	check_eq(BotBrain.choose_counter(state, 2, [&"CNT_10"], entry, state.rng), &"", "1칸 밀린 것뿐이면 방어 카드를 아낀다")
