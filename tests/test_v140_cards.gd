# File: res://tests/test_v140_cards.gd
# Class: class_name TestV140Cards
# Role: 1.4.0 생떼 카드 (V1_4_UPDATE_PLAN 6절 · 10.4 D1~D5 · 026-③~⑤) - 계획대로(기타 방어) · 역주행 표지판 · 서버 롤백 · 핵폭탄 · 그림자 분신술 · 변신! · 잠금.
class_name TestV140Cards
extends TestCase


func test_cards_are_registered_and_gated() -> void:
	for id: StringName in [&"CNT_16", &"TRP_11"]:
		check(CardRegistry.DECK_COMPOSITION.has(id) and CardRegistry.get_card(id) != null, "%s 등록" % id)
		check_eq(str(ReleaseGate.CARD_SINCE.get(id, "")), "1.4.0", "%s는 1.4.0 공개" % id)
	check_eq(CardCounter.kind_label(&"CNT_16"), "기타 방어", "계획대로는 [기타 방어]")
	ReleaseGate.preview = false
	var locked: bool = ReleaseGate.compare(ReleaseGate.current_version(), "1.4.0") < 0
	check(not locked or (CardRegistry.deck_copies(&"CNT_16") == 0 and not CardRegistry.all_ids().has(&"TRP_11")), "1.4.0 전에는 덱·카드 패키지에 없다")
	ReleaseGate.preview = true


func test_planned_takes_the_hit_and_draws_three() -> void:
	var state := make_state(2, 3)
	place(state, 11, 8, [7])
	place(state, 21, 6, [5])
	(state.hands[1] as Array).clear()
	(state.hands[1] as Array).append(&"CNT_16")
	move(state, 21, 2)
	check(not state.get_pawn(11).has_left_start, "잡혔다")
	var attacks: Array[Dictionary] = CardCounter.open_attacks(state, 1, &"CNT_16")
	check_eq(attacks.size(), 1, "잡기에 계획대로를 낼 수 있다")
	check(exec(state, CounterCommand.new(1, &"CNT_16", int(attacks[0]["id"]))), "계획대로 발동")
	check(not state.get_pawn(11).has_left_start, "막지 않는다: 잡힌 채로 남는다")
	check_eq((state.hands[1] as Array).size(), 1 + 3, "카드 3장 (낸 카드는 손패 처리에서 빠진다)")
	check(CardCounter.open_attacks(state, 1, &"CNT_16").is_empty(), "같은 공격에 두 번 낼 수 없다")


func test_wrong_way_sign_reverses_the_rest_of_the_roll() -> void:
	var state := make_state(2, 3)
	place(state, 11, 5, [4])
	state.place_attachment(7, TrapReverse.new(2))
	var report: MoveReport = move(state, 11, 5)
	check_eq(state.get_pawn(11).current_tile_idx, 4, "7번에서 남은 3칸을 뒤로: 7 → 4")
	check_eq(report.reversed_steps, 3, "뒤로 3칸")
	check(not state.board.get_tile(7).has_trap(), "1회 발동 후 사라진다")
	# 1번 칸 하한
	place(state, 11, 1, [0])
	state.place_attachment(2, TrapReverse.new(2))
	move(state, 11, 6)
	check_eq(state.get_pawn(11).current_tile_idx, 1, "뒤로 가도 1번 칸에서 멈춘다")
	# 역이동 중 밟는 함정은 발동, 다른 표지판은 다시 뒤집지 않는다
	place(state, 11, 10, [9])
	state.place_attachment(12, TrapReverse.new(2))
	state.place_attachment(11, TrapReverse.new(2))
	move(state, 11, 4)
	check(state.board.get_tile(11).has_trap() == false or state.get_pawn(11).current_tile_idx < 11, "첫 표지판에서 반전")
	place(state, 11, 10, [9])
	for tile: int in [11, 12]:
		for attachment: TileAttachment in state.board.get_tile(tile).attachments.duplicate():
			state.board.get_tile(tile).remove_attachment(attachment)
	state.place_attachment(12, TrapReverse.new(2))
	state.place_attachment(11, TrapPit.new(2))
	move(state, 11, 5)
	check(not state.get_pawn(11).has_left_start, "뒤로 가며 밟은 나락(눈금 5)에 빠진다")
	# 내 표지판·도착 칸·추가 이동에는 걸리지 않는다
	place(state, 21, 14, [13])
	state.place_attachment(16, TrapReverse.new(2))
	move(state, 21, 4)
	check_eq(state.get_pawn(21).current_tile_idx, 18, "내 표지판은 그냥 지나간다")
	place(state, 11, 20, [19])
	state.place_attachment(22, TrapReverse.new(2))
	move(state, 11, 2)
	check(state.get_pawn(11).current_tile_idx == 22 and state.board.get_tile(22).has_trap(), "도착 칸에서는 뒤집을 남은 이동이 없다")


func test_server_rollback_burns_a_chosen_card_and_can_be_countered() -> void:
	var state := make_state(2, 3)
	(state.hands[2] as Array).assign([&"ACT_14", &"CNT_10", &"ACT_17"])
	(state.hands[1] as Array).assign([&"ACT_31"])
	check(CardRollback.targets(state, 1).has(2), "손패가 있는 상대를 고를 수 있다")
	check_eq(CardRollback.preferred_index(state, 2), 1, "컴퓨터는 방어 카드부터 태운다 (D1)")
	state.begin_attack({"kind": &"card", "card_id": &"ACT_31", "attacker": 1})
	check(exec(state, RollbackBurnCommand.new(1, 2, 2)), "서버 롤백")
	state.end_attack()
	check_eq(state.hands[2], [&"ACT_14", &"CNT_10"], "고른 1장이 손패에서 사라진다")
	check_eq(state.card_deck[0], &"ACT_17", "덱 맨 밑으로")
	var attacks: Array[Dictionary] = CardCounter.open_attacks(state, 2, &"CNT_10")
	check_eq(attacks.size(), 1, "공격 방어로 막을 수 있다")
	check(exec(state, CounterCommand.new(2, &"CNT_10", int(attacks[0]["id"]))), "민트초코")
	check((state.hands[2] as Array).has(&"ACT_17"), "막으면 태운 카드가 손패로 돌아온다")
	(state.hands[2] as Array).clear()
	check(not CardRollback.targets(state, 1).has(2), "손패 0장이면 대상이 될 수 없다 (D1)")


func test_nuke_marks_then_blasts_three_tiles_on_my_next_turn() -> void:
	var state := make_state(2, 3)
	place(state, 11, 9, [8])
	check(not CardNuke.is_target_tile(state, 9), "말이 있는 칸은 예고할 수 없다")
	check(not CardNuke.is_target_tile(state, 0), "출발선은 예고할 수 없다")
	state.place_attachment(4, TrapPit.new(2))
	check(not CardNuke.is_target_tile(state, 4), "함정이 있는 칸도 안 된다")
	check(exec(state, NukeCommand.new(1, 10)), "10번 예고")
	check(not CardNuke.is_target_tile(state, 10), "같은 칸 중복 예고 불가")
	check_eq(CardNuke.blast_tiles(1), [1, 2] as Array[int], "0번은 범위에서 빠진다")
	place(state, 21, 11, [10])
	place(state, 22, 13, [12])
	var blasts: Array[Dictionary] = NukeCommand.detonate(state, 2)
	check(blasts.is_empty() and state.nukes.size() == 1, "남의 차례에는 터지지 않는다")
	blasts = NukeCommand.detonate(state, 1)
	check_eq(blasts.size(), 1, "내 차례 시작에 터진다")
	check(not state.get_pawn(11).has_left_start and not state.get_pawn(21).has_left_start, "중심 앞뒤 1칸: 내 말도 적 말도 사출")
	check(state.get_pawn(22).has_left_start, "범위 밖은 무사")
	check(state.nukes.is_empty(), "예고는 터지면 사라진다")
	var attacks: Array[Dictionary] = CardCounter.open_attacks(state, 2, &"CNT_10")
	check_eq(attacks.size(), 1, "맞은 상대는 공격 방어로 막을 수 있다")
	# 졸업하면 소멸
	exec(state, NukeCommand.new(2, 20))
	state.rankings.append(2)
	NukeCommand.detonate(state, 1)
	check(state.nukes.is_empty(), "시전자가 먼저 졸업하면 예고가 사라진다")


func test_mimic_copies_the_last_card_someone_else_played() -> void:
	var state := make_state(2, 3)
	var before: int = (state.hands[1] as Array).size()
	check_eq(CardMimic.source(state, 1), &"", "아직 아무도 안 냈다")
	check(exec(state, CardMimic.new().create_command(state, 1, {})), "따라 할 카드가 없으면")
	check_eq((state.hands[1] as Array).size(), before + 2, "카드 2장 획득")
	place(state, 11, 6, [5])
	place(state, 21, 9, [8])
	(state.hands[2] as Array).append(&"ACT_22")
	state.consume_card(2, &"ACT_22")
	(state.hands[1] as Array).append(&"ACT_26")
	state.consume_card(1, &"ACT_26")
	check_eq(CardMimic.source(state, 1), &"ACT_22", "남이 마지막으로 낸 카드 (내 카드는 빼고)")
	check_eq(CardMimic.source(state, 2), &"ACT_26", "2번에게는 1번이 낸 카드")
	(state.hands[2] as Array).append(&"CNT_10")
	state.consume_card(2, &"CNT_10")
	check_eq(CardMimic.source(state, 1), &"ACT_22", "방어 카드는 따라 하지 않는다")
	var mimic := CardMimic.new()
	check(mimic.can_play(state, 1, {"pawn_id": 11}) and not mimic.can_play(state, 1, {"pawn_id": 21}), "대상은 따라 한 카드 규칙대로 내가 고른다")
	check(exec(state, mimic.create_command(state, 1, {"pawn_id": 11})), "긴급 엄폐를 따라 함")
	check(state.get_pawn(11).ward_box, "내 말에 박스")


func test_shadow_clone_splits_the_roll_between_two_pawns() -> void:
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.hotseat_mode = true
	manager.draft_enabled = false
	tree.root.add_child(manager)
	manager.start_game([1, 2] as Array[int], 777, {})
	var state: GameState = manager.state
	place(state, 11, 4, [3])
	place(state, 12, 9, [8])
	state.shadow_clone[1] = true
	manager.move_queue.assign([5])
	manager.change_state(TurnManager.State.PHASE_SELECT_PAWN)
	check(manager.can_split_roll(1), "말 2개 · 눈금 5: 나눌 수 있다")
	manager.act(&"select_pawn", {"player_id": 1, "pawn_id": 11, "split": 2})
	check_eq(state.get_pawn(11).current_tile_idx, 6, "첫 말 2칸")
	check(manager.current_state == TurnManager.State.PHASE_SELECT_PAWN and manager.move_queue.size() == 1 and manager.move_queue[0] == 3, "남은 3칸은 다른 말을 고른다")
	manager.act(&"select_pawn", {"player_id": 1, "pawn_id": 11})
	check_eq(state.get_pawn(11).current_tile_idx, 6, "같은 말은 다시 고를 수 없다")
	manager.act(&"select_pawn", {"player_id": 1, "pawn_id": 12})
	check_eq(state.get_pawn(12).current_tile_idx, 12, "둘째 말 3칸")
	state.shadow_clone[1] = true
	manager.move_queue.assign([1])
	check(not manager.can_split_roll(1), "1칸이면 나눌 수 없다")
	tree.root.remove_child(manager)
	manager.free()


func test_finger_snap_burns_half_of_every_hand() -> void:
	var state := make_state(3, 3)
	(state.hands[1] as Array).assign([&"ACT_14", &"ACT_15", &"ACT_17", &"ACT_22", &"ACT_24", &"ACT_25"])
	(state.hands[2] as Array).assign([&"ACT_14", &"ACT_15", &"ACT_17", &"ACT_22", &"ACT_24"])
	(state.hands[3] as Array).assign([&"ACT_14"])
	var deck_before: int = state.card_deck.size()
	check(SuperAugments.is_available(SuperAugments.FINGER_SNAP, state, 1), "손패가 있으면 고를 수 있다")
	SuperAugments.apply(SuperAugments.FINGER_SNAP, state, 1)
	check_eq([(state.hands[1] as Array).size(), (state.hands[2] as Array).size(), (state.hands[3] as Array).size()], [3, 3, 1], "6→3 · 5→3(2장 소각) · 1→1 (E1)")
	check_eq(state.card_deck.size(), deck_before + 5, "소각한 카드는 덱 맨 밑으로")
	for p: int in [1, 2, 3]:
		(state.hands[p] as Array).clear()
	check(not SuperAugments.is_available(SuperAugments.FINGER_SNAP, state, 1) and not SuperAugments.is_available(SuperAugments.SHARED_HAND, state, 1), "모두 0장이면 둘 다 드래프트에서 빠진다 (E3)")


func test_shared_hand_merges_plays_and_redistributes() -> void:
	var state := make_state(3, 3)
	place(state, 11, 20, [19])
	place(state, 21, 10, [9])
	place(state, 31, 2, [1])
	(state.hands[1] as Array).assign([&"ACT_14", &"ACT_15", &"ACT_17", &"ACT_22"])
	(state.hands[2] as Array).assign([&"ACT_24", &"ACT_25", &"ACT_26", &"CNT_10"])
	(state.hands[3] as Array).assign([&"ACT_11", &"ACT_12", &"ACT_13", &"ACT_16"])
	var deck_before: int = state.card_deck.size()
	check_eq(SharedHand.worst_first(state), [3, 2, 1] as Array[int], "꼴찌부터")
	SuperAugments.apply(SuperAugments.SHARED_HAND, state, 1)
	check(SharedHand.active(state) and is_same(state.hands[1], state.hands[2]) and is_same(state.hands[2], state.hands[3]), "모두 같은 공용 손패")
	check_eq((state.hands[1] as Array).size(), 10, "최대 10장")
	check((state.hands[1] as Array).has(&"ACT_16") and (state.hands[1] as Array).has(&"CNT_10"), "꼴찌 손패부터 합류 (E2)")
	check_eq(state.card_deck.size(), deck_before + 2, "넘치는 2장은 덱 맨 밑으로")
	check_eq(state.hand_limit(2), 10, "공용 상한 10장")
	state.consume_card(3, &"ACT_11")
	check(not (state.hands[1] as Array).has(&"ACT_11"), "누가 쓰든 공용에서 빠진다")
	state.draw_card(2)
	check_eq((state.hands[1] as Array).size(), 10, "새로 얻는 카드도 공용 (E2)")
	SuperAugments.apply(SuperAugments.FINGER_SNAP, state, 2)
	check_eq((state.hands[3] as Array).size(), 5, "공용 손패 중 핑거 스냅: 공용 풀 전체의 절반 (026-⑥)")
	check(GhostSwamp.swap_hand(state, 1).is_empty() and (state.hands[1] as Array).size() == 5, "셰이디 손패 교체는 무효 (026-⑥)")
	check(not SuperAugments.is_available(SuperAugments.REDISTRIBUTE, state, 1), "공용 손패 중에는 재분배가 나오지 않는다")
	SharedHand.dissolve(state)
	check(not SharedHand.active(state) and not is_same(state.hands[1], state.hands[2]), "증강전 뒤 풀린다")
	check_eq([(state.hands[3] as Array).size(), (state.hands[2] as Array).size(), (state.hands[1] as Array).size()], [2, 2, 1], "꼴찌부터 1장씩 나눈다")


func test_duel_cards_split_into_six_fixed_games() -> void:
	check(ReleaseGate.card_open(&"ACT_09") and CardRegistry.deck_copies(&"ACT_09") == 2, "일기토 데스매치 2장은 종목별 일기토 7종과 함께 덱에 있다 (HANDOFF-083)")
	var names: Array[String] = []
	for id: StringName in CardDuel.GAME_OF:
		check_eq(CardRegistry.deck_copies(id), 1, "%s 1장" % id)
		names.append(CardRegistry.get_card(id).display_name)
	check_eq(names, ["일기토 : 묵찌빠 단두대", "일기토 : 석양의 무법자", "일기토 : 병뚜껑 절벽 컬링", "일기토 : 엘리아스 E카드", "일기토 : 할리갈리 디럭스", "일기토 : 스피키 룰렛", "일기토 : 5초의 심판"], "카드 이름 = 결투장 종목 이름 (I1·I2, M6 5초의 심판)")
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.hotseat_mode = true
	manager.draft_enabled = false
	tree.root.add_child(manager)
	manager.start_game([1, 2] as Array[int], 777, {})
	var games: Array = []
	manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		if kind == &"duel_started":
			games.append(int(data["game"])))
	place(manager.state, 21, 5, [4])
	place(manager.state, 11, 3, [2])
	(manager.state.hands[1] as Array).assign([&"ACT_09C"])
	manager.act(&"play_card", {"player_id": 1, "card_id": &"ACT_09C", "target_player": 2})
	check_eq(games, [DuelRules.Game.CURLING], "카드에 적힌 종목을 바로 시작 (병뚜껑 절벽 컬링)")
	tree.root.remove_child(manager)
	manager.free()


func test_isekai_truck_launches_enemies_and_gives_a_perk_card() -> void:
	var state := make_state(3, 3)
	check(exec(state, SweepCommand.new(1, BoardSpec.halfway_tile, &"SUM_05")), "상단 코너에 트럭 소환")
	var truck: NeutralNPC = state.npcs[0]
	check(truck.is_truck() and truck.rounds_left == 2, "2라운드 달린다")
	var start: int = BoardSpec.halfway_tile
	place(state, 11, start + 1, [start])
	place(state, 21, start + 2, [start + 1])
	(state.hands[2] as Array).clear()
	var run: Dictionary = truck.run_ai(state)
	check_eq((run["path"] as Array).size(), 3, "정방향 3칸")
	check(state.get_pawn(11).has_left_start, "소환자 말은 안전 (I4)")
	check(not state.get_pawn(21).has_left_start, "적 말은 출발선으로")
	check_eq((state.hands[2] as Array).size(), 1, "사출된 상대에게 전생 특전 카드 1장")
	check(truck.hits == 1 and not bool(run["vanished"]), "1번 부딪힘, 아직 남는다")
	var at: int = truck.current_tile_idx
	var shielded: PlayerPawn = place(state, 31, at + 1, [at])
	shielded.ward = true
	var hand_before: int = (state.hands[3] as Array).size()
	run = truck.run_ai(state)
	check(shielded.has_left_start and (state.hands[3] as Array).size() == hand_before, "막으면 카드도 없다 (I5)")
	check(bool(run["vanished"]) and truck.hits == 2, "2번째 충돌(막혀도 센다)에 퇴장")


func test_fivefold_rashomon_counts_one_time_blocks() -> void:
	var state := make_state(2, 3)
	var law := VictoryLaw.new("LAW_10")
	check_eq(law.goal(), 5, "5회")
	var pawn: PlayerPawn = place(state, 11, 6, [5])
	pawn.ward = true
	place(state, 21, 4, [3])
	move(state, 21, 2)
	check_eq(state.stat(1, VictoryLaw.BLOCKS), 1, "보호막으로 잡기를 막으면 +1")
	pawn.turn_guard = true
	place(state, 22, 4, [3])
	move(state, 22, 2)
	check_eq(state.stat(1, VictoryLaw.BLOCKS), 1, "기사의 맹세 같은 상시 면역은 세지 않는다 (H1)")
	pawn.turn_guard = false
	(state.hands[1] as Array).assign([&"CNT_10", &"CNT_16"])
	state.begin_attack({"kind": &"card", "card_id": &"ACT_23", "attacker": 2})
	state.record_effect(1, "hack", 0)
	state.hacked_turns[1] = 1
	state.end_attack()
	var attacks: Array[Dictionary] = CardCounter.open_attacks(state, 1, &"CNT_16")
	exec(state, CounterCommand.new(1, &"CNT_16", int(attacks[0]["id"])))
	check_eq(state.stat(1, VictoryLaw.BLOCKS), 1, "[기타 방어]는 세지 않는다")
	state.begin_attack({"kind": &"card", "card_id": &"ACT_23", "attacker": 2})
	state.record_effect(1, "hack", 0)
	state.end_attack()
	attacks = CardCounter.open_attacks(state, 1, &"CNT_10")
	exec(state, CounterCommand.new(1, &"CNT_10", int(attacks[0]["id"])))
	check_eq(state.stat(1, VictoryLaw.BLOCKS), 2, "방어 카드로 막으면 +1")


func test_random_start_tool_rule() -> void:
	check(not bool(MatchRules.defaults()["random_start_tool"]), "기본은 끄기")
	var rules: Dictionary = MatchRules.sanitize({"random_start_tool": true, "augment_bans": ["TOOL_DICE_CROC"]})
	check(bool(rules["random_start_tool"]), "켜기 저장")
	var state := GameState.new()
	state.boost_gimmicks = false
	state.match_rules = rules
	state.setup([1, 2, 3, 4] as Array[int], 41)
	var seen: Dictionary = {}
	for player_id: int in [1, 2, 3, 4]:
		var tool_id: StringName = (state.tools[player_id] as BaseJudgmentTool).tool_id
		check(tool_id != &"D6" and tool_id != &"DICE_CROC", "%d번: D6·밴 도구가 아닌 도구 (%s)" % [player_id, tool_id])
		seen[tool_id] = true
	check_eq(seen.size(), 4, "4명이 서로 다른 도구")
	var again := GameState.new()
	again.match_rules = rules
	again.setup([1, 2, 3, 4] as Array[int], 41)
	check_eq((again.tools[3] as BaseJudgmentTool).tool_id, (state.tools[3] as BaseJudgmentTool).tool_id, "같은 시드면 같은 배정 (온라인 락스텝)")
	var off := GameState.new()
	off.setup([1, 2] as Array[int], 41)
	check(off.start_tools.is_empty() and (off.tools[1] as BaseJudgmentTool).tool_id == &"D6", "끄면 모두 D6")


## M6 (10.8 M1~M4): 미믹 상자는 딱 멈출 때만 덩어리째 사출 + 설치자 카드 1장, 방어하면 카드도 회수 / 전기자석파는 강제 정지 + 다음 굴림 -2 (합산).
func test_mimic_chest_and_thunder_wave() -> void:
	for id: StringName in [&"TRP_12", &"TRP_13"]:
		check(CardRegistry.DECK_COMPOSITION.get(id, 0) == 2 and CardRegistry.get_card(id) != null, "%s 2장" % id)
		check_eq(str(ReleaseGate.CARD_SINCE.get(id, "")), "1.4.0", "%s는 1.4.0 공개" % id)
	var state := make_state(2, 3)
	place(state, 21, 5, [4])
	state.place_attachment(7, TrapMimic.new(1))
	move(state, 21, 3)
	check(state.get_pawn(21).current_tile_idx == 8 and state.board.get_tile(7).has_trap(), "지나가면 안전 (미믹은 그대로)")
	place(state, 21, 5, [4])
	var hand_before: int = (state.hands[1] as Array).size()
	move(state, 21, 2)
	check(not state.get_pawn(21).has_left_start, "딱 멈추면 출발선으로 사출")
	check_eq((state.hands[1] as Array).size(), hand_before + 1, "설치자 카드 1장")
	check(not state.board.get_tile(7).has_trap(), "1회 후 사라진다")
	place(state, 11, 5, [4])
	state.place_attachment(7, TrapMimic.new(1))
	move(state, 11, 2)
	check(state.get_pawn(11).has_left_start and state.board.get_tile(7).has_trap(), "설치자 자신의 말은 안전")
	# 방어하면 설치자 카드도 없다 (도굴꾼으로 막기)
	var guard := make_state(2, 4)
	place(guard, 21, 5, [4])
	guard.place_attachment(7, TrapMimic.new(1))
	(guard.hands[2] as Array).clear()
	(guard.hands[2] as Array).append(&"CNT_07")
	(guard.hands[1] as Array).clear()
	move(guard, 21, 2)
	check_eq((guard.hands[1] as Array).size(), 1, "걸리면 설치자 카드 1장")
	var attacks: Array[Dictionary] = CardCounter.open_attacks(guard, 2, &"CNT_07")
	check_eq(attacks.size(), 1, "미믹에 함정 방어를 낼 수 있다")
	if not attacks.is_empty():
		check(exec(guard, CounterCommand.new(2, &"CNT_07", int(attacks[0]["id"]))), "도굴꾼 발동")
		check(guard.get_pawn(21).has_left_start and guard.get_pawn(21).current_tile_idx == 7, "막으면 사출이 되돌려진다")
		check(not (guard.hands[1] as Array).has(&"") and (guard.hands[1] as Array).size() == 0, "막으면 설치자 카드도 회수 (%s)" % str(guard.hands[1]))
	# 전기자석파
	var zap := make_state(2, 5)
	place(zap, 21, 5, [4])
	zap.place_attachment(7, TrapMagnet.new(1))
	zap.roll_penalty[2] = 1  # 메죵 -1이 먼저 걸려 있었다
	var report: MoveReport = move(zap, 21, 5)
	check(report.stopped_early and zap.get_pawn(21).current_tile_idx == 7, "지나가도 그 칸에 강제 정지")
	check_eq(int(zap.roll_penalty.get(2, 0)), 3, "다음 굴림 -2 (메죵 -1과 합산)")
	check(not zap.board.get_tile(7).has_trap(), "1회 후 사라진다")
	place(zap, 21, 5, [4])
	zap.get_pawn(21).ward = true
	zap.place_attachment(7, TrapMagnet.new(1))
	zap.roll_penalty.erase(2)
	move(zap, 21, 5)
	check(zap.get_pawn(21).current_tile_idx == 10 and not zap.roll_penalty.has(2), "1회 보호막이 막는다")


## M6 (7.0 · 10.8 N1~N3): 리로딩은 손패 전부를 덱 밑으로 → 같은 장수 새로 / 총동원령은 대기 말 2개를 2·3번 칸 + 도착 뒤 보호막.
func test_reload_and_mobilize() -> void:
	var state := make_state(2, 7)
	for id: StringName in [UtilityAugments.RELOAD, UtilityAugments.MOBILIZE]:
		check(AugmentRegistry.get_def(id) != null, "%s 증강 등록" % id)
		check_eq(str(ReleaseGate.AUGMENT_SINCE.get(id, "")), "1.4.0", "%s는 1.4.0 공개" % id)
		check_eq(AugmentRegistry.get_def(id).display_group(), &"instant", "%s는 [즉발 발동]" % id)
	var hand: Array = state.hands[1]
	hand.clear()
	hand.append_array([&"JNK_CUKE", &"ACT_01", &"TRP_06"])
	var deck_before: int = state.card_deck.size()
	check(UtilityAugments.is_available(UtilityAugments.RELOAD, state, 1), "손패가 있으면 리로딩 후보")
	UtilityAugments.apply(UtilityAugments.RELOAD, state, 1)
	check_eq(hand.size(), 3, "버린 3장만큼 새로 뽑는다")
	check(not hand.has(&"JNK_CUKE"), "오이도 함께 바뀐다")
	check_eq(state.card_deck.size(), deck_before + 2 - 3, "오이는 덱에 넣지 않는다 (2장만 덱 밑으로, 3장 뽑음)")
	hand.clear()
	check(not UtilityAugments.is_available(UtilityAugments.RELOAD, state, 1), "손패 0장이면 후보에서 빠진다")
	# 총동원령
	place(state, 21, 3, [2])
	check(UtilityAugments.is_available(UtilityAugments.MOBILIZE, state, 1), "대기 말이 있으면 후보")
	UtilityAugments.apply(UtilityAugments.MOBILIZE, state, 1)
	var first: PlayerPawn = state.get_pawn(11)
	var second: PlayerPawn = state.get_pawn(12)
	check(first.current_tile_idx == 2 and second.current_tile_idx == 3, "낮은 번호 말부터 2·3번 칸 (%d, %d)" % [first.current_tile_idx, second.current_tile_idx])
	check(first.ward and second.ward, "출격한 말에 1회 보호막")
	check(not state.get_pawn(21).has_left_start, "도착 칸의 적은 잡힌다")
	var trap := make_state(2, 8)
	trap.place_attachment(2, TrapMimic.new(2))
	UtilityAugments.apply(UtilityAugments.MOBILIZE, trap, 1)
	check(not trap.get_pawn(11).has_left_start and not trap.get_pawn(11).ward, "도착 칸 함정에 걸린 말은 보호막을 받지 못한다 (N1)")
	check(trap.get_pawn(12).ward, "살아남은 말은 보호막")
	for pawn: PlayerPawn in trap.pawns_of(1):
		pawn.has_left_start = true
		pawn.current_tile_idx = 10
	check(not UtilityAugments.is_available(UtilityAugments.MOBILIZE, trap, 1), "대기 말이 없으면 후보에서 빠진다")


## M6 (10.8 P1~P6): 천원돌파 - 업은 채 내 말 3개 이상이 한 번에 완주하면 달성, 4/4 완주가 되어도 일반 완주보다 먼저 / 연대책임 짝은 세지 않는다.
func test_giga_drill_break() -> void:
	check(LawRegistry.ALL_IDS.has("LAW_11") and AugmentRegistry.get_def(&"AUG_LAW_11") != null, "LAW_11 등록")
	check_eq(str(ReleaseGate.AUGMENT_SINCE.get(&"AUG_LAW_11", "")), "1.4.0", "1.4.0 공개")
	var state := make_state(2, 3)
	var law := VictoryLaw.new("LAW_11")
	state.rulebook.enqueue_law(law)
	SpecialVictory.on_law_enacted(state, law)
	check(not law.resettable(), "이의 있음! 비대상 (P5)")
	var goal_tile: int = BoardSpec.tile_count - 1
	var a: PlayerPawn = place(state, 11, goal_tile - 1, [goal_tile - 2])
	var b: PlayerPawn = place(state, 12, goal_tile - 1, [goal_tile - 2])
	state.stack_pawns(a, b)
	move(state, 11, 3)
	check(a.is_finished and b.is_finished and not law.achieved(state, 1), "2개 업기 완주는 아니다")
	var c: PlayerPawn = place(state, 13, goal_tile - 1, [goal_tile - 2])
	var d: PlayerPawn = place(state, 14, goal_tile - 1, [goal_tile - 2])
	a.is_finished = false
	place(state, 11, goal_tile - 1, [goal_tile - 2])
	state.stack_pawns(c, d)
	state.stack_pawns(c, a)
	move(state, 13, 3)
	check(law.achieved(state, 1), "3개 업기 동시 완주로 달성")
	check_eq(VictoryChecker.player_reason(state, 1, false), &"", "4/4가 되어도 이동 중 일반 졸업은 미룬다 (P4)")
	check_eq(VictoryChecker.player_reason(state, 1, true), &"LAW_11", "차례 끝에는 LAW_11로 졸업")
	# 연대책임 짝은 세지 않는다
	var bond := make_state(2, 4)
	bond.rulebook.enqueue_law(VictoryLaw.new("LAW_11"))
	var lead: PlayerPawn = place(bond, 11, goal_tile - 1, [goal_tile - 2])
	var rider: PlayerPawn = place(bond, 12, goal_tile - 1, [goal_tile - 2])
	bond.stack_pawns(lead, rider)
	var partner: PlayerPawn = place(bond, 13, 5, [4])
	bond.bind_pawns(lead, partner)
	move(bond, 11, 3)
	check(partner.is_finished and bond.stat(1, VictoryLaw.GIGA) == 2, "연대책임으로 딸려 온 짝은 덩어리가 아니다 (%d)" % bond.stat(1, VictoryLaw.GIGA))
	# P1: 아무도 남은 말이 3개 이상이 아니면 드래프트에서 뺀다
	var late := make_state(2, 5)
	check(SpecialVictory.giga_possible(late), "처음에는 가능")
	for pid: int in [1, 2]:
		for pawn: PlayerPawn in late.pawns_of(pid).slice(0, 2):
			pawn.is_finished = true
	check(not SpecialVictory.giga_possible(late) and not AugmentRegistry.get_def(&"AUG_LAW_11").is_available(late, 1), "남은 말이 모두 2개 이하면 후보에서 빠진다")



## M6 (10.8 L1~L2): 5초의 심판 - 0.01초 단위, 5.00초에 가까운 쪽 승리, 완전 동률 1회 재대결 → 2차 동률은 신청자 승, 봇 오차는 난이도별.
func test_five_second_judgment() -> void:
	var game: int = DuelRules.Game.STOPWATCH
	check_eq(CardDuel.game_of(&"ACT_09G"), game, "ACT_09G = 5초의 심판")
	check_eq(str(ReleaseGate.CARD_SINCE.get(&"ACT_09G", "")), "1.4.0", "1.4.0 공개")
	var setup: Dictionary = DuelRules.setup_game(game, RandomNumberGenerator.new())
	check(DuelRules.is_simultaneous(game) and DuelRules.valid_input(game, 999, true) and not DuelRules.valid_input(game, 1000, true), "동시 입력 · 0~9.99초")
	check_eq(DuelRules.timeout_input(game, RandomNumberGenerator.new()), 999, "못 멈추면 9.99초")
	check_eq(int(DuelRules.resolve(game, setup, 1, 2, {1: 487, 2: 521})["winner"]), 1, "4.87초(오차 0.13) > 5.21초(0.21)")
	check_eq(int(DuelRules.resolve(game, setup, 1, 2, {1: 470, 2: 510})["winner"]), 2, "5.10초가 더 가깝다")
	check_eq(int(DuelRules.resolve(game, setup, 1, 2, {1: 495, 2: 505})["winner"]), -1, "완전 동률(오차 0.05)이면 재대결")
	setup["draws"] = 1
	var second: Dictionary = DuelRules.resolve(game, setup, 1, 2, {1: 495, 2: 505})
	check(int(second["winner"]) == 1 and second["decided_by"] == &"tie_break", "2차 동률이면 신청자 승")
	check_eq(DuelRules.detail_text(game, setup, 1, 2, {1: 487, 2: 999}), "(4.87초 vs 9.99초)", "기록 문구")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var worst := {1: 0, 5: 0}
	for level: int in [1, 5]:
		for i: int in 400:
			worst[level] = maxi(int(worst[level]), absi(DuelRules.bot_input(game, setup, true, rng, [], level) - 500))
	check(int(worst[1]) <= 85 and int(worst[5]) <= 22 and int(worst[1]) > int(worst[5]), "봇 오차 Lv.1 ±0.85 · Lv.5 ±0.22 (%s)" % str(worst))
	# 엔진: 재대결 횟수가 setup에 실려 2차 동률을 가른다
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.hotseat_mode = true
	manager.draft_enabled = false
	tree.root.add_child(manager)
	manager.start_game([1, 2] as Array[int], 778, {})
	var reveals: Array = []
	manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		if kind == &"duel_revealed":
			reveals.append(data))
	place(manager.state, 21, 5, [4])
	place(manager.state, 11, 3, [2])
	(manager.state.hands[1] as Array).assign([&"ACT_09G"])
	manager.act(&"play_card", {"player_id": 1, "card_id": &"ACT_09G", "target_player": 2})
	for round_index: int in 2:
		manager.act(&"duel_pick", {"player_id": 1, "value": 495})
		manager.act(&"duel_pick", {"player_id": 2, "value": 505})
	check(reveals.size() == 2 and int(reveals[0]["winner"]) == -1 and int(reveals[1]["winner"]) == 1, "1차 동률 재대결 → 2차 동률 신청자 승 (%s)" % str(reveals.map(func(r: Dictionary) -> int: return int(r["winner"]))))
	tree.root.remove_child(manager)
	manager.free()


## M6 (10.8 O1~O2): Lv.6 용암 - AI·페이싱은 Lv.5, 판 규칙은 랜덤 도구 스타트·함정 비공개·초증강 2배·법전·보통 속도. 1.4.0 전 빌드에는 없다.
func test_lava_difficulty() -> void:
	check(BotTemper.training_levels().has(BotTemper.LAVA) and not BotTemper.ALL.has(BotTemper.LAVA), "놀이터에만 Lv.6 (친선전 봇은 1~5)")
	check_eq(BotTemper.params(BotTemper.LAVA), BotTemper.params(5), "AI는 Lv.5 핵불닭과 같다")
	check_eq(BotTemper.sanitize(6), 6, "저장값 6을 그대로 읽는다")
	var rules: Dictionary = MatchRules.for_difficulty(BotTemper.LAVA)
	check(bool(rules["random_start_tool"]) and not bool(rules["trap_reveal"]) and int(rules["super_freq"]) == 2 and bool(rules["laws"]) and int(rules["pacing"]) == 5, "Lv.6 규칙 (%s)" % str(rules))
	check(not bool(MatchRules.for_difficulty(5).get("random_start_tool", false)), "Lv.5는 랜덤 도구 스타트가 아니다")
	ReleaseGate.preview = false
	var locked: bool = ReleaseGate.compare(ReleaseGate.current_version(), "1.4.0") < 0
	check(not locked or (not BotTemper.training_levels().has(BotTemper.LAVA) and BotTemper.sanitize(6) == BotTemper.DEFAULT_LEVEL), "1.4.0 전에는 Lv.6이 없다")
	ReleaseGate.preview = true
