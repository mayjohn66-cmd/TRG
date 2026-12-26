# File: res://tests/test_augments_and_victory.gd
# Class: class_name TestAugmentsAndVictory
# Role: 증강 드래프트(4대 카테고리)·기물 진화/세트 시너지·신규 함정·소환 카드·호텔·승리 판정(일반 + 특수 5종) 검증
class_name TestAugmentsAndVictory
extends TestCase

const Phase := TurnManager.State
const Kind := GameEnums.PawnKind


func _loadout(kind: GameEnums.PawnKind) -> Array:
	return [Vector2i(kind, 1), Vector2i(kind, 2), Vector2i(kind, 3), Vector2i(kind, 4)]


func _manager(player_count: int, draft: bool, loadouts: Dictionary = {}) -> TurnManager:
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.hotseat_mode = true
	manager.draft_enabled = draft
	tree.root.add_child(manager)
	var ids: Array[int] = []
	for i: int in range(1, player_count + 1):
		ids.append(i)
	manager.start_game(ids, 777, loadouts)
	return manager


func _dispose(manager: TurnManager) -> void:
	tree.root.remove_child(manager)
	manager.free()


func _do(manager: TurnManager, player_id: int, action: StringName, params: Dictionary = {}) -> void:
	var payload: Dictionary = params.duplicate()
	payload["player_id"] = player_id
	manager.act(action, payload)


# --- 기물 진화 / 세트 --------------------------------------------------------

func test_pawn_catalog_labels_and_default_pawns_are_basic() -> void:
	var state := make_state()
	check_eq(state.get_pawn(11).kind, Kind.BASIC, "기본 말")
	check_eq(state.get_pawn(11).display_label(), "기본", "기본 표기")
	check_eq(PawnCatalog.unit_label(Kind.CHESS, 1), "체스:폰", "체스 1호기 폰")
	check_eq(PawnCatalog.unit_label(Kind.CHESS, 2), "체스:나이트", "체스 2호기 나이트")
	check_eq(PawnCatalog.unit_letter(Kind.JANGGI, 1), "포", "장기 1호기 라벨")
	for kind: GameEnums.PawnKind in PawnCatalog.EVOLVABLE_SETS:
		for unit: int in range(1, 5):
			check(PawnCatalog.sub_type_of(kind, unit) != GameEnums.PawnSubType.NONE, "각 세트의 1~4호기에는 세부 기물이 있다 (%d-%d)" % [kind, unit])


func test_evolution_unlocks_units_sequentially_up_to_four() -> void:
	var state := make_state()
	var evolved: Array[int] = []
	state.pawn_evolved.connect(func(pawn_id: int, _kind: int, unit_no: int) -> void: evolved.append(unit_no))
	for slot: int in [3, 1, 4, 2]:
		check(state.evolve_pawn(state.get_pawn(10 + slot), Kind.CHESS), "슬롯 %d 진화" % slot)
	check_eq(evolved, [1, 2, 3, 4] as Array[int], "1~4호기 순차 해금")
	check_eq(state.get_pawn(13).display_label(), "체스:폰", "처음 진화한 말이 1호기")
	check_eq(state.get_pawn(12).unit_no, 4, "마지막 말이 4호기")
	check_eq(state.set_count(1, Kind.CHESS), 4, "체스 4세트")
	check(state.basic_pawns_of(1).is_empty(), "기본 말이 남지 않음")
	check(not state.evolve_pawn(state.get_pawn(11), Kind.YUT), "이미 진화한 말은 다시 진화할 수 없음")


func test_evolution_rejects_full_set_and_non_basic_pawns() -> void:
	var state := make_state(2, 1, {1: _loadout(Kind.YUT)})
	check(state.basic_pawns_of(1).is_empty(), "윷 4세트로 시작")
	check(not state.evolve_pawn(state.get_pawn(11), Kind.CHESS), "기본 말이 아니면 거부")
	var other := make_state()
	for slot: int in [1, 2, 3, 4]:
		other.evolve_pawn(other.get_pawn(10 + slot), Kind.GO)
	check_eq(other.set_count(2, Kind.GO), 0, "상대의 세트 수는 영향 없음")
	check(other.evolve_pawn(other.get_pawn(21), Kind.GO), "상대는 자기 세트를 처음부터 쌓는다")
	check_eq(other.get_pawn(21).unit_no, 1, "상대의 첫 진화는 1호기")


func test_chess_unit_three_is_the_bishop_and_unit_four_the_straight_rook() -> void:
	var state := make_state(2, 1, {1: [Vector2i(Kind.CHESS, 3), Vector2i(Kind.CHESS, 4), 0, 0]})
	check_eq(state.get_pawn(11).sub_type(), GameEnums.PawnSubType.CHESS_BISHOP, "체스 3호기 = 비숍")
	check(state.get_pawn(12).gets_straight_bonus() and not state.get_pawn(11).gets_straight_bonus(), "룩만 직진 보너스")


func test_stacking_rules_with_sets() -> void:
	var state := make_state(2, 1, {1: [Vector2i(Kind.CHESS, 1), Vector2i(Kind.GO, 1), Vector2i(Kind.YUT, 1), 0]})
	check(state.get_pawn(11).can_stack_with(state.get_pawn(12)), "체스 + 바둑도 가능 (모든 아군 업기)")
	check(state.get_pawn(11).can_stack_with(state.get_pawn(13)), "윷은 모든 세트와 가능")
	check(state.get_pawn(11).can_stack_with(state.get_pawn(14)), "체스 + 기본도 가능")
	check(state.get_pawn(14).can_stack_with(state.get_pawn(13)), "기본 + 윷 가능")


func test_snapshot_keeps_evolution_and_status_flags() -> void:
	var state := make_state()
	state.evolve_pawn(state.get_pawn(11), Kind.MONOPOLY)
	state.get_pawn(12).restrained_turns = 2
	state.get_pawn(13).is_imprisoned = true
	var snapshot: TurnSnapshot = TurnSnapshot.capture(state)
	state.get_pawn(11).evolve(Kind.BASIC, 0)
	state.get_pawn(12).restrained_turns = 0
	state.get_pawn(13).is_imprisoned = false
	snapshot.restore(state)
	check_eq(state.get_pawn(11).kind, Kind.MONOPOLY, "진화 복원")
	check_eq(state.get_pawn(12).restrained_turns, 2, "구속 복원")
	check(state.get_pawn(13).is_imprisoned, "감금 복원")


# --- 증강 풀 / 선택지 --------------------------------------------------------

func test_augment_pool_has_all_four_categories() -> void:
	var counts: Dictionary = {}
	for def: AugmentDef in AugmentRegistry.all():
		counts[def.category] = int(counts.get(def.category, 0)) + 1
	check_eq(counts[GameEnums.AugmentCategory.PAWN_EVOLUTION], 48, "기물 지급: 문방구 4 · 캠핑 4 (1.5.0) + 미니 장난감 4 · 간식 4 (1.4.0) + 윷 1 + 체스 4 + 장기 4 + 모노폴리 4 + 바둑 2 + 쇼기 4 + 아케이드 7 + TRPG 4 + 수집품 2")
	check_eq(counts[GameEnums.AugmentCategory.TOOL_SWAP], 28, "판정 도구 교체 28종 (D6 제외, 1.4.0 5종 · 1.5.0 3종 포함)")
	check_eq(counts[GameEnums.AugmentCategory.LAW_ENACT], 13, "교칙 13종 (1.5.0 완벽한 균형·배로 갚아준다!, 1.4.0 5중 나생문·천원돌파 포함)")
	check_eq(counts[GameEnums.AugmentCategory.CARD_PACKAGE], 3, "카드 패키지 3종 (생떼·방어 보급·공병 보급)")
	check_eq(counts[GameEnums.AugmentCategory.UTILITY], 18, "범용 보급 18종 (1.4.0 M6 리로딩·총동원령, v1.1 관성 드리프트·현상금 수배서, 1.3.1 풀 파워)")
	check_eq(counts[GameEnums.AugmentCategory.SUPER_GAMBLE], 20, "초증강 20종 (1.5.0 역주행 라운드·보드 대환장 셔플, 1.4.0 공용 손패·핑거 스냅 포함)")


func test_offers_are_three_distinct_mixed_categories() -> void:
	var state := make_state(2, 99)
	state.round_number = 7  # 3번째 드래프트부터 모든 계열이 섞인다 (1·2번째는 계열을 좁힌다: test_tempo_up)
	for trial: int in 40:
		var offers: Array[StringName] = AugmentRegistry.generate_offers(state, 1)
		check_eq(offers.size(), 3, "3지선다")
		var categories: Dictionary = {}
		for offer: StringName in offers:
			categories[AugmentRegistry.get_def(offer).category] = true
		check_eq(categories.size(), 3, "서로 다른 카테고리 3개")
		check_eq(offers.size(), _unique(offers).size(), "중복 없음")


func _unique(items: Array) -> Array:
	var result: Array = []
	for item: Variant in items:
		if not result.has(item):
			result.append(item)
	return result


func test_offers_respect_availability() -> void:
	var state := make_state(2, 5)
	state.tools[1] = ToolRegistry.create(&"HOLDEM")
	for law_id: String in LawRegistry.ALL_IDS:
		state.rulebook.enqueue_law(LawRegistry.create(law_id))  # 마지막 4개만 남는다
	for slot: int in [1, 2, 3, 4]:
		state.evolve_pawn(state.get_pawn(10 + slot), Kind.CHESS)
	var seen: Dictionary = {}
	for trial: int in 60:
		for offer: StringName in AugmentRegistry.generate_offers(state, 1):
			seen[offer] = true
	check(not seen.has(&"TOOL_HOLDEM"), "이미 쓰는 도구는 제시하지 않음")
	check(not seen.has(&"AUG_LAW_08"), "법전에 있는 교칙은 제시하지 않음")
	for def: AugmentDef in AugmentRegistry.all():
		if def.category == GameEnums.AugmentCategory.PAWN_EVOLUTION:
			check(not seen.has(def.augment_id), "기본 말이 없으면 기물 지급은 제시하지 않음")
	check(seen.has(&"CARD_PACKAGE"), "카드 패키지는 항상 가능")


func test_each_augment_category_applies_its_effect() -> void:
	var state := make_state()
	var evolve: Dictionary = AugmentRegistry.get_def(&"EVO_%d_1" % Kind.YUT).apply(state, 1, {"pawn_id": 13})
	check(evolve["ok"], "진화 성공")
	check_eq(state.get_pawn(13).display_label(), "윷말", "고른 말이 윷 1호기로 진화")
	check_eq(state.get_pawn(11).kind, Kind.BASIC, "다른 말은 그대로")
	var bad: Dictionary = AugmentRegistry.get_def(&"EVO_%d_1" % Kind.YUT).apply(state, 1, {"pawn_id": 21})
	check(not bad["ok"], "남의 말은 진화시킬 수 없음")
	check_eq(state.get_pawn(21).kind, Kind.BASIC, "남의 말 불변")
	var tool: Dictionary = AugmentRegistry.get_def(&"TOOL_SLOT_777").apply(state, 2)
	check(tool["ok"], "도구 교체")
	check_eq((state.tools[2] as BaseJudgmentTool).tool_id, &"SLOT_777", "777 슬롯머신으로 교체")
	AugmentRegistry.get_def(&"AUG_LAW_05").apply(state, 1)
	check(state.rulebook.has_law("LAW_05"), "교칙이 법전에 등록됨")
	var cards: Dictionary = AugmentRegistry.get_def(&"CARD_PACKAGE").apply(state, 1)
	check(cards["ok"], "카드 패키지")
	check_eq((state.hands[1] as Array).size(), 2, "손패에 2장")


func test_law_augment_uses_fifo_rulebook() -> void:
	var state := make_state()
	for law_id: String in ["LAW_01", "LAW_02", "LAW_03", "LAW_04", "LAW_05"]:
		AugmentRegistry.get_def(StringName("AUG_%s" % law_id)).apply(state, 1)
	check_eq(state.rulebook.law_ids(), ["LAW_02", "LAW_03", "LAW_04", "LAW_05"] as Array[String], "5번째에서 가장 오래된 교칙이 밀려남")


# --- TurnManager 드래프트 흐름 -------------------------------------------------

func test_draft_opens_in_round_one_with_offers_for_every_player() -> void:
	var manager: TurnManager = _manager(4, true)
	check_eq(manager.current_state, Phase.PHASE_ROUND_START, "1라운드는 드래프트로 시작")
	for player_id: int in [1, 2, 3, 4]:
		check_eq(manager.draft_offers_for(player_id).size(), 3, "P%d 3지선다" % player_id)
	check_eq(manager.draft_pending_players(), int_array([1, 2, 3, 4]), "플레이 순서대로 대기")
	_dispose(manager)


func test_draft_opens_every_third_round_forever() -> void:
	for round_number: int in [1, 4, 7, 10, 13, 40]:
		check(GameEnums.is_draft_round(round_number), "라운드 %d는 드래프트 라운드" % round_number)
	for round_number: int in [0, 2, 3, 5, 6, 8, 9, 11, 12]:
		check(not GameEnums.is_draft_round(round_number), "라운드 %d는 드래프트 없음" % round_number)


func test_late_game_offers_still_have_three_distinct_choices() -> void:
	var state := make_state(2, 1)
	for pawn: PlayerPawn in state.basic_pawns_of(1):
		state.give_unit(pawn, GameEnums.PawnKind.CHESS, [pawn.slot] as Array[int])
	for i: int in 30:
		var offers: Array[StringName] = AugmentRegistry.generate_offers(state, 1)
		check_eq(offers.size(), 3, "기본 말이 없어도 3지선다")
		var seen: Dictionary = {}
		for offer: StringName in offers:
			check(not seen.has(offer), "선택지가 겹치지 않음")
			seen[offer] = true
			check(AugmentRegistry.get_def(offer).category != GameEnums.AugmentCategory.PAWN_EVOLUTION, "기본 말이 없으면 기물 지급은 나오지 않음")


func test_draft_pick_applies_effect_and_finishes_when_everyone_picked() -> void:
	var manager: TurnManager = _manager(2, true)
	manager._draft_offers[1] = [&"EVO_2_1", &"TOOL_HOLDEM", &"AUG_LAW_03"] as Array[StringName]
	manager._draft_offers[2] = [&"CARD_PACKAGE", &"AUG_LAW_04", &"TOOL_YUT"] as Array[StringName]
	_do(manager, 1, &"pick_augment", {"index": 0, "pawn_id": 13})
	check(manager.state.get_pawn(13).kind == GameEnums.PawnKind.BASIC, "모두 고르기 전에는 아직 발동하지 않는다")
	check_eq(manager.draft_pending_players(), int_array([2]), "P2만 남음")
	check_eq(manager.current_state, Phase.PHASE_ROUND_START, "아직 드래프트 중")
	_do(manager, 2, &"pick_augment", {"index": 1})
	check(manager.state.get_pawn(13).kind == GameEnums.PawnKind.CHESS and manager.state.get_pawn(13).unit_no in [1, 2, 3, 4], "모두 고르면 P1이 고른 기본 말이 체스 기물 중 하나로 진화")
	check(manager.state.rulebook.has_law("LAW_04"), "P2의 교칙이 등록됨")
	check_eq(manager.current_state, Phase.PHASE_TURN_BEGIN, "모두 고르면 첫 턴")
	check_eq(manager.augments[1], [&"EVO_2_1"] as Array, "선택 기록")
	_dispose(manager)


func test_draft_rejects_bad_pawn_and_double_pick() -> void:
	var manager: TurnManager = _manager(2, true)
	var rejected: Array = []
	manager.action_rejected.connect(func(player_id: int, action: StringName, reason: StringName) -> void: rejected.append(reason))
	manager._draft_offers[1] = [&"EVO_3_1", &"TOOL_YUT", &"CARD_PACKAGE"] as Array[StringName]
	_do(manager, 1, &"pick_augment", {"index": 0, "pawn_id": 21})
	check_eq(rejected, [&"invalid_pawn"] as Array, "남의 말로는 진화 불가")
	_do(manager, 1, &"pick_augment", {"index": 1})
	_do(manager, 1, &"pick_augment", {"index": 2})
	check_eq(rejected.size(), 2, "이미 고른 플레이어의 재선택은 거부")
	_dispose(manager)


func test_draft_reroll_replaces_one_slot_once_with_a_different_augment() -> void:
	var manager: TurnManager = _manager(2, true)
	var rejected: Array = []
	manager.action_rejected.connect(func(player_id: int, action: StringName, reason: StringName) -> void: rejected.append(reason))
	var before: Array[StringName] = manager.draft_offers_for(1)
	_do(manager, 1, &"reroll_augment", {"index": 1})
	var after: Array[StringName] = manager.draft_offers_for(1)
	check(after[1] != before[1] and not before.has(after[1]), "리롤한 슬롯은 기존 선택지와 다른 증강으로 바뀜")
	check(after[0] == before[0] and after[2] == before[2], "다른 슬롯은 그대로")
	check(AugmentRegistry.get_def(after[1]).is_available(manager.state, 1), "새 증강도 선택 가능한 것")
	check(manager.draft_reroll_used(1, 1) and not manager.draft_reroll_used(1, 0), "슬롯별로 사용 기록")
	_do(manager, 1, &"reroll_augment", {"index": 1})
	check_eq(rejected, [&"reroll_used"] as Array, "같은 슬롯은 한 번만 리롤")
	_do(manager, 1, &"reroll_augment", {"index": 0})
	check(manager.draft_reroll_used(1, 0), "다른 슬롯은 각각 1회 리롤 가능")
	_do(manager, 1, &"reroll_augment", {"index": 9})
	check_eq(rejected.back(), &"invalid_index", "범위 밖 슬롯은 거부")
	_do(manager, 1, &"pick_augment", {"index": 2})
	_do(manager, 1, &"reroll_augment", {"index": 2})
	check_eq(rejected.back(), &"wrong_phase", "이미 고른 뒤에는 리롤 불가")
	_dispose(manager)


func test_banned_player_can_still_reroll_an_augment() -> void:
	var manager: TurnManager = _manager(2, true)
	var rejected: Array = []
	manager.action_rejected.connect(func(_player_id: int, _action: StringName, reason: StringName) -> void: rejected.append(reason))
	manager.state.banned_turns[1] = 2
	var before: Array[StringName] = manager.draft_offers_for(1)
	_do(manager, 1, &"reroll_augment", {"index": 0})
	check(rejected.is_empty(), "알고리즘 밴은 증강 리롤을 막지 않는다 (%s)" % str(rejected))
	check(manager.draft_reroll_used(1, 0) and manager.draft_offers_for(1)[0] != before[0], "밴 중에도 슬롯이 바뀐다")
	_dispose(manager)

func test_auto_pick_and_timeout_auto_pick() -> void:
	var manager: TurnManager = _manager(3, true)
	manager.auto_pick_draft(1)
	check_eq(manager.draft_pending_players(), int_array([2, 3]), "P1 자동 선택 완료")
	manager.tick(GameEnums.PHASE_TIME_DRAFT + 0.1)
	check_eq(manager.current_state, Phase.PHASE_TURN_BEGIN, "시간 초과 시 남은 플레이어는 자동 선택되고 진행")
	for player_id: int in [1, 2, 3]:
		check_eq((manager.augments[player_id] as Array).size(), 1, "P%d 증강 1개 획득" % player_id)
	_dispose(manager)


func test_draft_only_in_rounds_1_4_and_7() -> void:
	var manager: TurnManager = _manager(2, true)
	manager.auto_pick_draft(1)
	manager.auto_pick_draft(2)
	var opened: Array[int] = []
	for round_before: int in [1, 2, 3, 4, 5, 6, 7, 8]:
		manager.state.round_number = round_before
		manager._enter_neutral_npc_phase()
		if manager.current_state == Phase.PHASE_ROUND_START:
			opened.append(manager.state.round_number)
			manager.auto_pick_draft(1)
			manager.auto_pick_draft(2)
	check_eq(opened, [4, 7] as Array[int], "2~8라운드 중 4, 7라운드 시작에만 드래프트")
	_dispose(manager)


# --- 신규 함정 / 소환 카드 -------------------------------------------------------

func test_trap_pit_ignores_its_owner() -> void:
	var state := make_state()
	state.place_attachment(2, TrapPit.new(1))
	place(state, 11, 0, [], false)
	move(state, 11, 4)
	check_eq(state.get_pawn(11).current_tile_idx, 4, "설치자는 통과")
	check_eq(state.get_pawn(11).restrained_turns, 0, "구속 없음")

func test_mine_blast_hits_everyone_within_two_tiles() -> void:
	var state := make_state()
	check(exec(state, PlaceMineFieldCommand.new(2, 6)), "지뢰 설치")
	check(state.board.get_tile(6).has_attachment("TRP_03"), "6번에 지뢰")
	place(state, 21, 8, [7])    # 반경 2 이내 (적, 지뢰 설치자 쪽)
	place(state, 12, 4, [3])    # 반경 2 이내 (아군)
	place(state, 22, 12, [11])  # 반경 밖
	place(state, 11, 3, [2])
	var report: MoveReport = move(state, 11, 5)  # 4, 5, 6에서 지뢰를 밟는다
	check(report.trapped, "밟은 말도 폭발에 휘말림")
	check_eq(state.get_pawn(21).current_tile_idx, 0, "반경 2칸 안의 기물은 피아 구분 없이 출발선으로")
	check_eq(state.get_pawn(12).current_tile_idx, 0, "아군도 폭파")
	check_eq(state.get_pawn(22).current_tile_idx, 12, "반경 밖은 안전")
	check(not state.board.get_tile(6).has_attachment("TRP_03"), "지뢰 소모")


func test_mine_blast_radius_follows_graph_edges() -> void:
	var board := BoardGraph.new()
	defer_free(board)
	check_eq(board.tiles_within(12, 1), int_array([11, 12, 13]), "반환점의 반경 1")
	check_eq(board.tiles_within(0, 2), int_array([0, 1, 2, 22, 23]), "0번의 반경 2: 트랙 양쪽으로 두 칸씩")


func test_island_imprisons_on_landing_until_even_roll() -> void:
	var state := make_state()
	var card: BaseCard = CardRegistry.get_card(&"TRP_C01")
	check(not card.can_play(state, 2, {"tile": 3}), "코너가 아닌 타일은 거부")
	check(card.can_play(state, 2, {"tile": 12}), "코너는 가능")
	check(not card.can_play(state, 2, {"tile": 0}), "출발선 코너는 불가")
	exec(state, card.create_command(state, 2, {"tile": 12}))
	check(not card.can_play(state, 1, {"tile": 18}), "무인도는 보드에 하나만")
	place(state, 11, 10, [9])
	move(state, 11, 2)
	check_eq(state.get_pawn(11).current_tile_idx, 12, "무인도에 도착")
	check(state.get_pawn(11).is_imprisoned, "갇힘")
	var odd: MoveReport = move(state, 11, 3)
	check(odd.canceled and odd.jailed, "홀수 눈금이고 낼 카드도 없으면 헛수고")
	check_eq(state.get_pawn(11).current_tile_idx, 12, "제자리")
	var even: MoveReport = move(state, 11, 2)
	check(even.released, "짝수 눈금에 탈출")
	check(not state.get_pawn(11).is_imprisoned, "감금 해제")
	check(even.path.size() == 2, "탈출과 동시에 눈금만큼 이동")
	place(state, 12, 10, [9])
	move(state, 12, 2)
	check(not state.board.get_tile(12).has_attachment("TRP_C01"), "한 번 가두면 무인도는 사라진다")
	check(not state.get_pawn(12).is_imprisoned and state.get_pawn(12).current_tile_idx == 12, "다음 말은 갇히지 않는다")
	state.get_pawn(12).is_imprisoned = true
	state.give_card(1, &"ACT_04")
	var hand_before: int = (state.hands[1] as Array).size()
	var bail: MoveReport = move(state, 12, 3)
	check(bail.released and bail.paid_bail and (state.hands[1] as Array).size() == hand_before - 1, "홀수여도 카드 1장을 내면 탈출")


func test_corner_traps_last_three_owner_turns() -> void:
	for trap: TileAttachment in [TrapIsland.new(1), TrapJumpPad.new(1), TrapToll.new(1), TrapTar.new(1)]:
		check_eq(trap.duration_turns, 3, "%s: 설치자의 턴 3번(3라운드) 유지" % trap.attachment_id)
		check(not trap.tick_turn() and not trap.tick_turn() and trap.tick_turn(), "%s: 세 번째 턴에 만료" % trap.attachment_id)


func test_island_does_not_imprison_its_owner_or_passers() -> void:
	var state := make_state()
	state.place_attachment(12, TrapIsland.new(1))
	place(state, 11, 10, [9])
	move(state, 11, 2)
	check(not state.get_pawn(11).is_imprisoned, "설치자는 갇히지 않음")
	place(state, 21, 10, [9])
	move(state, 21, 4)  # 12번을 통과해 14번에 도착
	check(not state.get_pawn(21).is_imprisoned, "통과만 하면 갇히지 않음")

func test_tile_cards_report_that_they_need_a_tile() -> void:
	for card_id: StringName in [&"TRP_02", &"TRP_03", &"TRP_06", &"TRP_C01", &"TRP_C04", &"SUM_01", &"SUM_02", &"ACT_13"]:
		check(CardRegistry.get_card(card_id).needs_tile(), "%s는 타일을 고른다" % card_id)
	for card_id: StringName in [&"CNT_01", &"ACT_04", &"ACT_06", &"ACT_14"]:
		check(not CardRegistry.get_card(card_id).needs_tile(), "%s는 타일이 필요 없다" % card_id)


func test_new_traps_round_trip_through_snapshot() -> void:
	var state := make_state()
	exec(state, PlaceMineFieldCommand.new(1, 9))
	state.place_attachment(14, TrapPit.new(2))
	state.place_attachment(15, TrapIsland.new(1))
	var snapshot: TurnSnapshot = TurnSnapshot.capture(state)
	for tile: TileNode in state.board.tiles:
		tile.clear_attachments()
	snapshot.restore(state)
	check(state.board.get_tile(9).has_attachment("TRP_03"), "지뢰 복원")
	check(state.board.get_tile(14).has_attachment("TRP_02"), "나락 복원")
	check_eq(state.board.get_tile(15).attachments[0].duration_turns, 3, "무인도 지속 시간 복원")


# --- 모노폴리 / 윷 세트 효과 ------------------------------------------------------

func test_monopoly_pawn_builds_a_toll_hotel_that_stops_enemies_and_expires() -> void:
	var probe := make_state(2, 1, {1: _loadout(Kind.MONOPOLY)})
	place(probe, 11, 0, [], false)
	move(probe, 11, 2)
	check(not probe.board.get_tile(2).has_attachment("HOTEL"), "미니카는 이동만으로는 호텔을 짓지 않는다 (필살기)")
	var manager: TurnManager = _manager(2, false, {1: [Vector2i(Kind.MONOPOLY, 1), 0, 0, 0]})
	var state: GameState = manager.state
	place(state, 11, 2, [1])
	_do(manager, 1, &"use_skill", {"pawn_id": 11})
	check(state.get_pawn(11).skill_used and state.board.get_tile(2).has_attachment("HOTEL"), "필살기 [호텔 건설]: 지금 칸에 호텔")
	check(not manager.can_use_skill(1, 11), "한 판에 한 번")
	var hotel: TileAttachment = state.board.get_tile(2).attachments[0]
	check_eq(hotel.attachment_id, "HOTEL", "호텔")
	check_eq(hotel.duration_turns, 5, "내 턴 5번간 유지")
	place(state, 21, 0, [], false)
	var enemy: MoveReport = move(state, 21, 4)
	check(enemy.stopped_early, "적이 밟으면 정지")
	check_eq(state.get_pawn(21).current_tile_idx, 2, "호텔 타일에서 멈춤")
	check(not state.board.get_tile(2).has_attachment("HOTEL"), "호텔은 통행료를 받으면 소모")
	check(hotel.is_expired(), "소모된 호텔은 만료 상태")
	_dispose(manager)
	var second := make_state(2, 1, {1: _loadout(Kind.MONOPOLY)})
	second.place_attachment(2, Hotel.new(1))
	var kept: TileAttachment = second.board.get_tile(2).attachments[0]
	place(second, 12, 0, [], false)
	var own: MoveReport = move(second, 12, 4)
	check(not own.stopped_early, "내 호텔은 그냥 지나감")
	check(second.board.get_tile(2).has_attachment("HOTEL"), "내 호텔은 소모되지 않음")
	for i: int in 4:
		check(not kept.tick_turn(), "%d번째 턴 경과" % (i + 1))
	check(kept.tick_turn(), "내 턴 5번 뒤 만료")


# --- 승리 판정 ----------------------------------------------------------------------

func _reason(state: GameState, player_id: int) -> StringName:
	return VictoryChecker.player_reason(state, player_id)


func test_normal_victory_requires_all_four_pawns_home() -> void:
	var state := make_state()
	for slot: int in [1, 2, 3]:
		state.finish_stack(state.get_pawn(10 + slot))
	check_eq(_reason(state, 1), &"", "3/4는 승리가 아님")
	state.finish_stack(state.get_pawn(14))
	check_eq(_reason(state, 1), VictoryChecker.ALL_HOME, "4/4 완주")


func test_evaluate_checks_current_player_first_and_returns_empty_when_nobody_wins() -> void:
	var state := make_state()
	var order: Array[int] = [1, 2]
	check(VictoryChecker.evaluate(state, order, 1).is_empty(), "승자 없음")
	for player_id: int in [1, 2]:
		for pawn: PlayerPawn in state.pawns_of(player_id):
			state.finish_stack(pawn)
	check_eq(VictoryChecker.evaluate(state, order, 2)["winner"], 2, "동시에 조건을 만족하면 현재 턴 플레이어가 우선")


func test_unit_augments_give_the_named_unit_and_refuse_duplicates() -> void:
	var state := make_state()
	var rook: AugmentDef = AugmentRegistry.get_def(&"EVO_2_4")
	check_eq(rook.display_name, "기물 지급: 체스:룩", "선택지는 세부 기물 하나를 이름으로 지급")
	check(rook.is_available(state, 1), "아직 없으니 받을 수 있다")
	check(rook.apply(state, 1, {"pawn_id": 11})["ok"], "룩 지급")
	check_eq(state.get_pawn(11).display_label(), "체스:룩", "정확히 룩이 지급된다 (랜덤 아님)")
	check(not rook.is_available(state, 1), "이미 룩을 가졌으면 제시하지 않는다")
	var again: Dictionary = rook.apply(state, 1, {"pawn_id": 12})
	check(not again["ok"] and state.get_pawn(12).kind == GameEnums.PawnKind.BASIC, "이미 가진 기물은 받을 수 없다")
	check(AugmentRegistry.get_def(&"EVO_2_1").is_available(state, 1), "다른 체스 기물은 계속 받을 수 있다")
	# 바둑은 흑·백 두 종이고 각각 2개까지, 윷말은 4개까지
	var black: AugmentDef = AugmentRegistry.get_def(&"EVO_5_1")
	check(black.apply(state, 1, {"pawn_id": 12})["ok"] and black.apply(state, 1, {"pawn_id": 13})["ok"], "흑돌 2개까지 받는다")
	check(not black.is_available(state, 1), "흑돌 두 개를 가졌으면 흑돌은 더 못 받는다")
	check(AugmentRegistry.get_def(&"EVO_5_2").is_available(state, 1) or state.basic_pawns_of(1).size() == 1, "백돌은 별개 선택지")
	check(AugmentRegistry.get_def(&"EVO_5_1").describe(state, 1).contains("이미 가진 기물은 받을 수 없습니다"), "설명에 중복 불가 안내")


func test_the_only_victory_is_getting_all_four_pawns_home() -> void:
	check(VictoryChecker.reason_text(VictoryChecker.ALL_HOME).contains("승리"), "승리 사유 문구")
	var state := make_state(2, 1, {1: _loadout(Kind.CHESS)})
	check_eq(_reason(state, 1), &"", "체스 4개를 모아도 세트 특수 승리는 없다")
	for pawn: PlayerPawn in state.pawns_of(1):
		state.finish_stack(pawn)
	check_eq(_reason(state, 1), VictoryChecker.ALL_HOME, "4개 완주만이 승리")


func test_yut_pawns_no_longer_reroll_on_four_or_five() -> void:
	var manager: TurnManager = _manager(2, false)
	manager.state.evolve_pawn(manager.state.get_pawn(11), Kind.YUT)
	manager.state.tools[1] = ScriptedTool.new([4, 2])
	_do(manager, 1, &"proceed")
	_do(manager, 1, &"roll")
	_do(manager, 1, &"select_pawn", {"pawn_id": 11})
	check(not (manager.current_state == Phase.PHASE_ROLL_WAIT and manager.current_player_id() == 1), "윷말은 눈금 4·5로는 추가 굴림이 없다 (처치할 때만)")
	_dispose(manager)


func test_airplane_gets_one_card_when_passing_the_halfway_tile() -> void:
	# 1.3.1: 반환점 카드는 미니카에서 비행기 패시브로 옮겼다
	var half: int = BoardSpec.halfway_tile
	var state := make_state(2, 1, {1: [0, Vector2i(Kind.MONOPOLY, 2), 0, 0]})
	place(state, 12, half - 1, [half - 2])
	var report: MoveReport = move(state, 12, 2)
	check_eq(report.salary_cards, 1, "비행기는 반환점을 지날 때 카드 1장")
	check_eq((state.hands[1] as Array).size(), 1, "손패에 반영")
	var finish := make_state(2, 1, {1: [0, Vector2i(Kind.MONOPOLY, 2), 0, 0]})
	place(finish, 12, BoardSpec.tile_count - 1, [BoardSpec.tile_count - 2])
	check_eq(move(finish, 12, 2).salary_cards, 0, "출발선 통과로는 받지 않는다")
	var car := make_state(2, 1, {1: [Vector2i(Kind.MONOPOLY, 1), 0, 0, 0]})
	place(car, 11, half - 1, [half - 2])
	check_eq(move(car, 11, 2).salary_cards, 0, "미니카는 이제 반환점 카드를 받지 않는다")


func test_mini_car_gets_one_card_on_a_booster_pad() -> void:
	var pad: int = BoardSpec.dash_tiles[0]
	var state := make_state(2, 1, {1: [Vector2i(Kind.MONOPOLY, 1), 0, 0, 0]})
	state.boost_gimmicks = true
	place(state, 11, pad - 1, [pad - 2])
	var report: MoveReport = move(state, 11, 1)
	check_eq(report.booster_cards, 1, "미니카는 부스터 발판을 밟으면 카드 1장")
	check_eq(state.get_pawn(11).current_tile_idx, pad + GameData.dash_steps(), "발판 가속은 그대로")
	var basic := make_state(2, 1)
	basic.boost_gimmicks = true
	place(basic, 11, pad - 1, [pad - 2])
	move(basic, 11, 1)  # 날아간 칸이 빵집이면 평소 카드도 받는다: 그보다 1장 더
	check_eq((state.hands[1] as Array).size(), (basic.hands[1] as Array).size() + 1, "손패에 반영 (기본 말보다 1장 더)")
	var passing := make_state(2, 1, {1: [Vector2i(Kind.MONOPOLY, 1), 0, 0, 0]})
	passing.boost_gimmicks = true
	place(passing, 11, pad - 1, [pad - 2])
	check_eq(move(passing, 11, 2).booster_cards, 0, "지나가기만 하면 (발판이 안 터지면) 카드 없음")
	var plane := make_state(2, 1, {1: [0, Vector2i(Kind.MONOPOLY, 2), 0, 0]})
	plane.boost_gimmicks = true
	place(plane, 12, pad - 1, [pad - 2])
	check_eq(move(plane, 12, 1).booster_cards, 0, "다른 기물은 부스터 카드가 없다")


func test_black_stone_gets_one_extra_step_on_odd_rolls() -> void:
	var state := make_state(2, 1, {1: [Vector2i(Kind.GO, 1), 0, 0, 0]})
	place(state, 11, 4, [3])
	move(state, 11, 3)
	check_eq(state.get_pawn(11).current_tile_idx, 8, "홀수 3 → 4칸")
	move(state, 11, 2)
	check_eq(state.get_pawn(11).current_tile_idx, 10, "짝수 2 → 그대로 2칸")


# --- 최종 순위 ---------------------------------------------------------------------------

func test_standings_rank_winner_then_finished_pawns_then_distance_then_turn_order() -> void:
	var state := make_state(4, 3)
	for pawn: PlayerPawn in state.pawns_of(3):
		pawn.is_finished = true
		pawn.has_left_start = true
	# P1: 완주 2개, P2: 완주 2개지만 남은 말이 더 앞섬, P4: 완주 0개
	for index: int in 2:
		state.pawns_of(1)[index].is_finished = true
		state.pawns_of(2)[index].is_finished = true
	place(state, 13, 3, [2])
	place(state, 23, 15, [14])
	var ranking: Array[Dictionary] = VictoryChecker.standings(state, [1, 2, 3, 4] as Array[int], 3)
	var order: Array[int] = []
	for entry: Dictionary in ranking:
		order.append(int(entry["player"]))
	check_eq(order, [3, 2, 1, 4] as Array[int], "승자 → 완주 수 → 남은 거리 순")
	check_eq(int(ranking[0]["rank"]), 1, "1등")
	check_eq(int(ranking[3]["rank"]), 4, "4등")
	check_eq(int(ranking[0]["finished"]), 4, "승자는 4개 완주")
	check(int(ranking[1]["progress"]) > int(ranking[2]["progress"]), "진행도도 순위와 같은 방향")
	# 완전히 같으면 승자 다음 차례부터
	var tie := make_state(4, 4)
	for pawn: PlayerPawn in tie.pawns_of(2):
		pawn.is_finished = true
	var tied: Array[Dictionary] = VictoryChecker.standings(tie, [1, 2, 3, 4] as Array[int], 2)
	check_eq([int(tied[1]["player"]), int(tied[2]["player"]), int(tied[3]["player"])], [3, 4, 1], "동률은 승자 다음 차례 순")


func test_hotels_stop_walkers_but_not_pawns_flying_on_a_dash_pad() -> void:
	var state := make_state(2, 3)
	state.boost_gimmicks = true
	var pad: int = BoardSpec.dash_tiles[0]
	state.place_attachment(pad + 1, Hotel.new(2))
	var pawn: PlayerPawn = place(state, 11, pad - 2, [pad - 3])
	var report: MoveReport = move(state, 11, 2)
	check(not report.stopped_early, "발판 가속 중에는 지나치는 호텔에 걸리지 않는다")
	check_eq(pawn.current_tile_idx, pad + GameData.dash_steps(), "발판 +칸까지 날아간다")
	check(state.board.get_tile(pad + 1).has_attachment("HOTEL"), "호텔은 그대로")
	var walker: PlayerPawn = place(state, 12, pad - 1, [pad - 2])
	var walked: MoveReport = move(state, 12, 3)
	check(walked.stopped_early and walker.current_tile_idx == pad + 1, "걸어서 지나가면 여전히 호텔에서 멈춘다")


func test_trap_pit_ejects_only_on_dice_four_or_more() -> void:
	var state := make_state()
	state.place_attachment(2, TrapPit.new(2))
	place(state, 11, 0, [], false)
	var weak: MoveReport = move(state, 11, 3)
	check(not weak.stopped_early and state.get_pawn(11).current_tile_idx == 3, "눈금 3은 통과")
	place(state, 12, 0, [], false)
	var strong: MoveReport = move(state, 12, 4)
	check(strong.trapped and not state.get_pawn(12).has_left_start, "눈금 4 이상이면 나락으로 사출")
	check_eq(state.board.get_tile(2).attachments.size(), 0, "발동 후 소모")


func test_summon_cards_stay_on_the_board_and_vanish_after_their_first_catch() -> void:
	var state := make_state()
	var bandit: BaseCard = CardRegistry.get_card(&"SUM_01")
	var ghost: BaseCard = CardRegistry.get_card(&"SUM_02")
	check(bandit.needs_tile() and ghost.needs_tile(), "둘 다 소환할 코너를 고른다")
	check(bandit.can_play(state, 1, {"tile": BoardSpec.halfway_tile}) and ghost.can_play(state, 1, {"tile": BoardSpec.halfway_tile}), "상단 코너(반환점)에 소환")
	check(not bandit.can_play(state, 1, {"tile": BoardSpec.side}) and not ghost.can_play(state, 1, {"tile": BoardSpec.side}), "오른쪽 꼭짓점(8번)에는 소환할 수 없다")
	check(not bandit.can_play(state, 1, {"tile": 3}) and not ghost.can_play(state, 1, {"tile": 3 * BoardSpec.side}), "다른 칸에는 소환할 수 없다")
	# 소환 즉시 움직이지 않는다: 코너에 그대로 서 있다 (그 칸에 말이 있어도 잡지 않는다)
	place(state, 23, BoardSpec.halfway_tile, [BoardSpec.halfway_tile - 1])
	exec(state, bandit.create_command(state, 1, {"tile": BoardSpec.halfway_tile}))
	check_eq(state.npcs.size(), 1, "소환되면 보드에 남는다")
	var npc: NeutralNPC = state.npcs[0]
	check_eq(npc.current_tile_idx, BoardSpec.halfway_tile, "소환 즉시 움직이지 않는다")
	check(not bandit.can_play(state, 1, {"tile": BoardSpec.halfway_tile}) and not ghost.can_play(state, 1, {"tile": BoardSpec.halfway_tile}), "중립 기물은 한 번에 하나만")
	# 라운드 끝: 정방향으로 1~3칸 걷다가 처음 만난 적 말 하나를 처치하고 사라진다
	place(state, 21, npc.current_tile_idx + 2, [npc.current_tile_idx + 1])
	place(state, 22, npc.current_tile_idx + 3, [npc.current_tile_idx + 2])
	var report: Dictionary = npc.run_ai(state, 3)
	check(bool(report["vanished"]), "라운드 끝에 처치하고 사라진다")
	check_eq(report["caught"], [21], "가장 가까운 적 하나만 잡는다")
	check(state.get_pawn(22).has_left_start, "그 뒤의 말은 안전")
	state.remove_npc(npc)
	# 소환 칸에 말이 서 있어도 소환할 때는 잡지 않는다
	exec(state, ghost.create_command(state, 1, {"tile": BoardSpec.halfway_tile}))
	check(state.get_pawn(23).has_left_start and state.npcs.size() == 1, "소환 칸의 말은 소환만으로는 잡히지 않는다")


func test_neutral_npc_stays_and_keeps_walking_without_a_target() -> void:
	var state := make_state()
	var ghost: NeutralNPC = state.spawn_npc(BoardSpec.halfway_tile, GameEnums.NpcBehavior.PATROL_REVERSE, 1, &"SUM_02")
	var report: Dictionary = ghost.run_ai(state, 2)
	check(not bool(report["vanished"]), "아무도 못 잡으면 보드에 남는다")
	check_eq(report["path"], [BoardSpec.halfway_tile - 1, BoardSpec.halfway_tile - 2] as Array[int], "역방향으로 2칸 걷는다")
	check((report["caught"] as Array).is_empty(), "잡은 말 없음")
	for i: int in 20:
		var steps: int = ghost.run_ai(state)["path"].size()
		check(steps >= NpcSweep.WANDER_MIN and steps <= NpcSweep.WANDER_MAX, "걸음 수는 1~3칸 (%d)" % steps)
