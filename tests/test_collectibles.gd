# File: res://tests/test_collectibles.gd
# Class: class_name TestCollectibles
# Role: 수집품 기물 세트(코롯토·치비구루미) - 완주해야 버프가 생기고, 코롯토는 주사위 결과 +1, 치비구루미는 손패 상한 +1과 완주 순간 카드 1장을 주는지 검증
class_name TestCollectibles
extends TestCase


func _find(sub: GameEnums.PawnSubType) -> Array:
	for kind: GameEnums.PawnKind in PawnCatalog.SUB_TYPES.keys():
		var list: Array = PawnCatalog.SUB_TYPES[kind]
		for index: int in list.size():
			if list[index] == sub:
				return [kind, index + 1]
	return [GameEnums.PawnKind.BASIC, 0]


func _state_with(sub: GameEnums.PawnSubType, finished: bool) -> GameState:
	var state := GameState.new()
	state.setup([1, 2] as Array[int], 31)
	var pawn: PlayerPawn = state.get_pawn(11)
	var ku: Array = _find(sub)
	pawn.kind = ku[0]
	pawn.unit_no = ku[1]
	pawn.is_finished = finished
	return state


func test_set_is_registered_with_two_collectibles_and_art() -> void:
	check(PawnCatalog.EVOLVABLE_SETS.has(GameEnums.PawnKind.COLLECTIBLE), "지급 가능한 세트")
	check_eq(PawnCatalog.display_set_name(GameEnums.PawnKind.COLLECTIBLE), "수집품", "세트 이름")
	check_eq(PawnCatalog.unit_label(GameEnums.PawnKind.COLLECTIBLE, 1), "수집품:코롯토", "1호기 코롯토")
	check_eq(PawnCatalog.unit_label(GameEnums.PawnKind.COLLECTIBLE, 2), "수집품:치비구루미", "2호기 치비구루미")
	check(AugmentRegistry.get_def(&"EVO_9_1") != null and AugmentRegistry.get_def(&"EVO_9_2") != null, "기물 지급 증강 2종")
	for key: String in ["COLLECT_COROTTO", "COLLECT_CHIBI"]:
		check(ResourceLoader.exists("res://content_trickcal/illustrations/pawns/%s.png" % key), key + " 그림")


func test_corotto_gives_roll_plus_one_only_after_finishing() -> void:
	var racing: GameState = _state_with(GameEnums.PawnSubType.COLLECT_COROTTO, false)
	check_eq(CollectibleBuffs.roll_bonus(racing, 1), 0, "아직 달리는 중이면 버프가 없다")
	var done: GameState = _state_with(GameEnums.PawnSubType.COLLECT_COROTTO, true)
	check_eq(CollectibleBuffs.roll_bonus(done, 1), 1, "완주하면 주사위 +1")
	check_eq(CollectibleBuffs.roll_bonus(done, 2), 0, "다른 사람에게는 없다")


func test_chibigurumi_raises_hand_limit_after_finishing() -> void:
	var racing: GameState = _state_with(GameEnums.PawnSubType.COLLECT_CHIBI, false)
	check(not CollectibleBuffs.chibi_active(racing, 1), "달리는 중에는 버프가 없다")
	check_eq(racing.hand_limit(1), GameEnums.MAX_HAND_SIZE, "달리는 중에는 손패 상한 그대로")
	var done: GameState = _state_with(GameEnums.PawnSubType.COLLECT_CHIBI, true)
	check(CollectibleBuffs.chibi_active(done, 1), "완주하면 버프가 켜진다")
	check_eq(done.hand_limit(1), GameEnums.MAX_HAND_SIZE + 1, "완주하면 손패 상한 +1")
	check_eq(done.hand_limit(2), GameEnums.MAX_HAND_SIZE, "다른 사람은 그대로")
	done.hand_bonus[1] = 1  # 에심당 뽈사탕과 겹친다
	check_eq(done.hand_limit(1), GameEnums.MAX_HAND_SIZE + 2, "뽈사탕 +1과 함께 +2")


func test_chibigurumi_draws_a_card_when_it_finishes() -> void:
	var state: GameState = _state_with(GameEnums.PawnSubType.COLLECT_CHIBI, false)
	var pawn: PlayerPawn = state.get_pawn(11)
	pawn.has_left_start = true
	var hand: Array = state.hands[1]
	while hand.size() < GameEnums.MAX_HAND_SIZE:
		hand.append(state.card_deck.pop_back())
	var drawn: Array = []
	state.card_drawn.connect(func(player_id: int, card_id: StringName) -> void: drawn.append([player_id, card_id]))
	state.finish_stack(pawn)
	check(pawn.is_finished, "완주")
	check_eq(hand.size(), GameEnums.MAX_HAND_SIZE + 1, "손패가 가득 차 있어도 늘어난 상한으로 카드 1장을 받는다")
	check(drawn.size() == 1 and int(drawn[0][0]) == 1, "카드 1장 지급 신호 (%s)" % [drawn])
	var corotto: GameState = _state_with(GameEnums.PawnSubType.COLLECT_COROTTO, false)
	var other: PlayerPawn = corotto.get_pawn(11)
	other.has_left_start = true
	var before: int = (corotto.hands[1] as Array).size()
	corotto.finish_stack(other)
	check_eq((corotto.hands[1] as Array).size(), before, "코롯토는 카드를 주지 않는다")


## 실제 턴 흐름: 코롯토를 완주시킨 사람의 굴림은 눈금 +1이 붙고, 보너스 이유에 수집품이 실린다.
func test_corotto_bonus_applies_to_a_real_roll() -> void:
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.hotseat_mode = true
	manager.draft_enabled = false
	tree.root.add_child(manager)
	manager.set_process(false)
	manager.start_game([1, 2] as Array[int], 4242)
	var events: Array = []
	manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void: events.append({"kind": kind, "data": data}))
	var pawn: PlayerPawn = manager.state.get_pawn(11)
	var ku: Array = _find(GameEnums.PawnSubType.COLLECT_COROTTO)
	pawn.kind = ku[0]
	pawn.unit_no = ku[1]
	pawn.is_finished = true
	manager.state.tools[1] = ScriptedTool.new([2])
	manager.act(&"proceed", {"player_id": 1})
	manager.act(&"roll", {"player_id": 1})
	check_eq(manager.move_queue, int_array([3]), "눈금 2 + 코롯토 1 = 3칸")
	var boosted: Array = events.filter(func(e: Dictionary) -> bool: return e["kind"] == &"roll_boosted")
	check(not boosted.is_empty() and int(boosted[0]["data"]["collect"]) == 1, "보너스 이유에 수집품 +1")
	tree.root.remove_child(manager)
	manager.free()
