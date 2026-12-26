# File: res://tests/test_beast_forest.gd
# Class: class_name TestBeastForest
# Role: 수인 숲 보드 (1.5.0, V1_5_UPDATE_PLAN 2절) - 칸 배치 · 잔칫상 공용 게이지와 막타 보상 · 광장 4인 · 말당 차례 1회 상한 ·
#       1~3라운드 보호 · 수인 마을 대잔치(막타 2회) · 스냅샷 · 1.5.0 잠금.
class_name TestBeastForest
extends TestCase


func _forest(seed_value: int = 4321, round_number: int = 5) -> GameState:
	var state := GameState.new()
	state.boost_gimmicks = false
	state.match_rules = {"board": "beast_forest"}
	state.setup([1, 2, 3] as Array[int], seed_value)
	state.round_number = round_number
	state.turn_serial = 1
	return state


func _saved() -> Array:
	return [BoardSpec.tile_count, BoardSpec.board_id, BoardCatalog.current_id, GameEnums.draft_start]


func _restore(saved: Array) -> void:
	var def: Dictionary = BoardCatalog.def_of(saved[1])
	BoardSpec.apply(int(saved[0]), def["portal"], def["shop"], saved[1])
	BoardCatalog.current_id = saved[2]
	GameEnums.draft_start = saved[3]
	BeastForest.forced_host = &""
	AugmentRegistry.apply_board_variants()


func _hand(state: GameState, player_id: int) -> Array:
	return state.hands[player_id]


func test_layout_and_release_gate() -> void:
	var saved: Array = _saved()
	var layout: Dictionary = BoardCatalog.layout_of(&"beast_forest")
	check_eq(layout["bakery_tiles"], [3, 11, 19, 27] as Array[int], "잔칫상 4곳")
	check_eq(layout["plaza_tiles"], [12, 22] as Array[int], "광장 2곳")
	check_eq(layout["dash_tiles"], [6, 26] as Array[int], "부스터 2곳")
	check_eq(layout["corner_tiles"], [0, 8, 16, 24] as Array[int], "코너는 그대로")
	check((layout["portal_tiles"] as Array).is_empty() and (layout["portal_warp_targets"] as Dictionary).is_empty(), "옷장은 없다")
	for other: StringName in [&"classic", &"monatium", &"belatien", &"ghost_swamp"]:
		var plain: Dictionary = BoardCatalog.layout_of(other)
		check(plain["bakery_tiles"] == ([5, 13, 19, 30] as Array[int]) and plain["dash_tiles"] == ([3, 27] as Array[int]) and (plain["plaza_tiles"] as Array).is_empty(), "%s 배치는 그대로" % other)
	var state := _forest()
	check(state.board.get_tile(12).tile_type == TileNode.TileType.PLAZA and state.board.get_tile(3).tile_type == TileNode.TileType.BAKERY, "그래프의 칸 종류")
	check(state.board.get_tile(5).tile_type == TileNode.TileType.NORMAL, "다른 보드의 상점 자리는 평범한 칸")
	check(BoardSpec.is_special_tile(22) and BoardSpec.is_special_tile(6) and not BoardSpec.is_special_tile(30), "일반 함정 금지 칸")
	ReleaseGate.preview = false
	var open: bool = ReleaseGate.compare(ReleaseGate.current_version(), "1.5.0") >= 0
	check_eq(BoardCatalog.ids().has(&"beast_forest"), open, "1.5.0 전에는 고를 수 없다")
	check(open or BoardCatalog.sanitize("beast_forest") == BoardCatalog.DEFAULT_ID, "잠긴 동안 저장·네트워크 값도 기본 보드로")
	ReleaseGate.preview = true
	_restore(saved)


func test_feast_gauge_is_shared_and_final_hit_pays() -> void:
	var saved: Array = _saved()
	var state := _forest()
	add_law(state, "LAW_02")
	var visits: Array = [[11, 3], [21, 11], [31, 19]]
	for index: int in visits.size():
		var pawn_id: int = visits[index][0]
		var tile: int = visits[index][1]
		var player_id: int = pawn_id / 10
		place(state, pawn_id, tile - 1, [tile - 2])
		var before: int = _hand(state, player_id).size()
		var report: MoveReport = move(state, pawn_id, 1)
		check_eq(state.feast_stack, index + 1, "%d번째 멈춤 (누구든 같은 게이지)" % (index + 1))
		check_eq([report.feast_tile, report.feast_stack], [tile, index + 1], "보고서")
		check_eq(_hand(state, player_id).size(), before + 1, "카드 1장")
		check(not state.get_pawn(pawn_id).ward and state.stat(player_id, VictoryLaw.FEAST) == 0, "막타 전에는 보호막·기록 없음")
	place(state, 12, 26, [25])
	var hand: int = _hand(state, 1).size()
	var last: MoveReport = move(state, 12, 1)
	check_eq(last.feast_stack, 4, "막타")
	check_eq(_hand(state, 1).size(), hand + 2, "막타: 카드 2장")
	check(state.get_pawn(12).ward, "막타: 1회 보호막")
	check_eq(state.stat(1, VictoryLaw.FEAST), 1, "막타 기록 +1")
	check_eq(state.feast_stack, 0, "게이지 초기화")
	check_eq(state.stat(1, VictoryLaw.BAKERY), 0, "빵집 방문 기록은 쓰지 않는다")
	_restore(saved)


func test_final_hit_with_shield_gives_steps_and_respects_hand_limit() -> void:
	var saved: Array = _saved()
	var state := _forest()
	state.feast_stack = 3
	place(state, 11, 2, [1]).ward = true
	var hand: Array = _hand(state, 1)
	while hand.size() < state.hand_limit(1) - 1:
		hand.append(&"ACT_02")
	move(state, 11, 1)
	check(state.get_pawn(11).ward, "보호막은 그대로")
	check_eq(int(state.corner_buff.get(1, 0)), 2, "이미 보호막이 있으면 다음 굴림 +2칸")
	check_eq(_hand(state, 1).size(), state.hand_limit(1), "손패 상한까지만")
	_restore(saved)


func test_feast_ignores_passing_and_counts_a_stack_once() -> void:
	var saved: Array = _saved()
	var state := _forest()
	place(state, 11, 2, [1])
	move(state, 11, 2)
	check_eq(state.feast_stack, 0, "지나가면 차지 않는다")
	place(state, 11, 10, [9])
	place(state, 12, 10, [9])
	state.get_pawn(11).carried.append(state.get_pawn(12))
	state.get_pawn(12).carrier = state.get_pawn(11)
	move(state, 11, 1)
	check_eq(state.feast_stack, 1, "업은 말 2개도 한 번")
	_restore(saved)


func test_tig_dashes_and_plaza_is_once_per_turn() -> void:
	var saved: Array = _saved()
	var state := _forest()
	BeastForest.forced_host = BeastForest.TIG
	var log: Array[String] = []
	state.tile_event.connect(func(_id: int, _tile: int, kind: StringName, _info: Dictionary) -> void: log.append(String(kind)))
	state.pawn_stepped.connect(func(_id: int, _from: int, to: int) -> void: log.append(str(to)))
	place(state, 11, 11, [10])
	place(state, 21, 15, [14])
	var report: MoveReport = move(state, 11, 1)
	check_eq(state.get_pawn(11).current_tile_idx, 15, "티그: +3칸")
	check(report.captured_pawn_ids.has(21) and not state.get_pawn(21).has_left_start, "도착한 칸에서 평소처럼 잡는다")
	check(log.find("plaza") > log.find("12") and log.find("plaza") < log.find("13"), "등장이 돌진보다 먼저 (%s)" % str(log))
	check(BeastForest.plaza_spent(state, state.get_pawn(11)), "이번 차례에 겪었다")
	place(state, 11, 21, [20])
	report = move(state, 11, 1)
	check(report.plaza_tile == -1 and state.get_pawn(11).current_tile_idx == 22, "같은 차례에 같은 말은 다시 만나지 않는다")
	place(state, 12, 21, [20])
	check_eq(move(state, 12, 1).plaza_tile, 22, "다른 말은 만난다")
	state.turn_serial += 1
	place(state, 11, 21, [20])
	check_eq(move(state, 11, 1).plaza_tile, 22, "다음 차례에는 다시 만난다")
	_restore(saved)


func test_benny_gives_two_cards() -> void:
	var saved: Array = _saved()
	var state := _forest()
	BeastForest.forced_host = BeastForest.BENNY
	place(state, 11, 11, [10])
	var before: int = _hand(state, 1).size()
	var report: MoveReport = move(state, 11, 1)
	check_eq(_hand(state, 1).size(), before + 2, "베니: 카드 2장")
	check_eq(int(report.plaza_detail.get("cards", 0)), 2, "보고서에 받은 장수")
	check_eq(state.draw_source_pawn, -1, "카드 출발점 되돌림")
	_restore(saved)


func test_lupo_robs_the_leader_with_cards() -> void:
	var saved: Array = _saved()
	var state := _forest()
	BeastForest.forced_host = BeastForest.LUPO
	place(state, 21, 20, [19])
	place(state, 31, 5, [4])
	state.hands[1] = [] as Array[StringName]
	state.hands[2] = [&"ACT_02"] as Array[StringName]
	state.hands[3] = [&"ACT_03"] as Array[StringName]
	place(state, 11, 11, [10])
	var report: MoveReport = move(state, 11, 1)
	check_eq(int(report.plaza_detail["target"]), 2, "선두 상대에게서")
	check(_hand(state, 1) == [&"ACT_02"] and _hand(state, 2).is_empty(), "1장이 옮겨진다")
	# 선두의 손패가 비었으면 다음 순위
	place(state, 12, 11, [10])
	check_eq(int(move(state, 12, 1).plaza_detail["target"]), 3, "선두가 빈손이면 다음 사람")
	# 내 손패가 가득: 빼앗아 덱 맨 밑으로
	state.hands[2] = [&"ACT_04"] as Array[StringName]
	while _hand(state, 1).size() < state.hand_limit(1):
		_hand(state, 1).append(&"ACT_02")
	place(state, 13, 11, [10])
	report = move(state, 13, 1)
	check(bool(report.plaza_detail["burned"]) and _hand(state, 2).is_empty() and state.card_deck[0] == &"ACT_04", "가득 차면 덱 맨 밑으로")
	# 아무도 손패가 없으면 덱에서 1장
	state.hands[1] = [] as Array[StringName]
	place(state, 14, 11, [10])
	report = move(state, 14, 1)
	check(int(report.plaza_detail["target"]) == -1 and _hand(state, 1).size() == 1, "모두 빈손이면 덱에서 1장")
	_restore(saved)


func test_diana_sends_the_nearest_enemy_home() -> void:
	var saved: Array = _saved()
	var state := _forest()
	BeastForest.forced_host = BeastForest.DIANA
	place(state, 21, 9, [8])   # 뒤로 3칸
	place(state, 31, 15, [14])  # 앞으로 3칸: 같은 거리면 앞선 말
	place(state, 22, 20, [19])
	place(state, 11, 11, [10])
	var report: MoveReport = move(state, 11, 1)
	check_eq(int(report.plaza_detail["target"]), 31, "같은 거리면 결승에 가까운 말")
	check(not state.get_pawn(31).has_left_start and state.get_pawn(21).has_left_start, "그 말만 출발선으로")
	check(state.attack_source.is_empty() and state.stat(1, VictoryLaw.KILLS) == 0, "공격이 아니다 (방어 팝업·처치 기록 없음)")
	# 1회 보호막은 막고 닳는다 (5중 나생문 기록)
	var target: PlayerPawn = place(state, 21, 11, [10])
	target.ward = true
	place(state, 12, 11, [10])
	place(state, 21, 13, [12])
	state.get_pawn(21).ward = true
	var blocks: int = state.stat(2, VictoryLaw.BLOCKS)
	report = move(state, 12, 1)
	check(bool(report.plaza_detail["blocked"]) and state.get_pawn(21).has_left_start and not state.get_pawn(21).ward, "보호막이 막는다")
	check_eq(state.stat(2, VictoryLaw.BLOCKS), blocks + 1, "막기 기록 +1")
	check(not state.ejection_causes.has(21), "막힌 사출의 원인은 남지 않는다")
	_restore(saved)


func test_diana_switches_to_a_shield_when_safe() -> void:
	var saved: Array = _saved()
	GameEnums.draft_start = 4
	for round_number: int in [1, 2, 3, 4]:
		var state := _forest(7, round_number)
		BeastForest.forced_host = BeastForest.DIANA
		place(state, 21, 14, [13])
		place(state, 11, 11, [10])
		move(state, 11, 1)
		var early: bool = round_number <= 3
		check_eq(state.get_pawn(21).has_left_start, early, "%d라운드 적 말" % round_number)
		check_eq(state.get_pawn(11).ward, early, "%d라운드 내 보호막" % round_number)
	var empty := _forest()
	BeastForest.forced_host = BeastForest.DIANA
	place(empty, 11, 11, [10]).ward = true
	move(empty, 11, 1)
	check(empty.get_pawn(11).ward and int(empty.corner_buff.get(1, 0)) == 2, "적 말도 없고 보호막도 이미 있으면 다음 굴림 +2칸")
	_restore(saved)


func test_hosts_are_even_and_deterministic() -> void:
	var saved: Array = _saved()
	var counts: Dictionary = {}
	var state := _forest(99)
	var mover: PlayerPawn = place(state, 11, 12, [11])
	for index: int in 4000:
		state.turn_serial = index
		var report := MoveReport.new()
		state.hands[1] = [] as Array[StringName]
		BeastForest.visit_plaza(state, mover, report)
		counts[report.plaza_host] = int(counts.get(report.plaza_host, 0)) + 1
	for host: StringName in BeastForest.HOSTS:
		check(absf(float(counts.get(host, 0)) / 4000.0 - 0.25) < 0.03, "%s 25%% 근처 (%d)" % [host, int(counts.get(host, 0))])
	var seen: Array = []
	for _copy: int in 2:
		var twin := _forest(77)
		place(twin, 11, 11, [10])
		var report: MoveReport = move(twin, 11, 1)
		seen.append([report.plaza_host, twin.rng.state, twin.get_pawn(11).current_tile_idx])
	check_eq(seen[0], seen[1], "같은 시드면 같은 결과")
	_restore(saved)


func test_snapshot_restores_gauge_and_plaza_turns() -> void:
	var saved: Array = _saved()
	var state := _forest()
	state.feast_stack = 3
	state.plaza_turns = {11: 1}
	var snapshot: TurnSnapshot = TurnSnapshot.capture(state)
	state.feast_stack = 0
	state.plaza_turns.clear()
	snapshot.restore(state, true)
	check(state.feast_stack == 3 and BeastForest.plaza_spent(state, state.get_pawn(11)), "되감기·동기화에 게이지와 광장 기록이 들어 있다")
	_restore(saved)


func test_beast_feast_law() -> void:
	var saved: Array = _saved()
	var state := _forest()
	AugmentRegistry.apply_board_variants()
	var law := VictoryLaw.new("LAW_02")
	check_eq(law.law_name, "수인 마을 대잔치", "수인 숲의 LAW_02")
	check(law.goal() == 2 and law.stat_key == VictoryLaw.FEAST and law.resettable(), "목표 2회 · 막타 기록 · 이의 있음으로 초기화")
	check_eq(law.condition_text(), "잔칫상 막타 2회", "조건 문구")
	var card: AugmentDef = AugmentRegistry.get_def(&"AUG_LAW_02")
	check(card.desc.contains("2회") and not card.desc.contains("6회") and not card.desc.contains("빵집"), "선택 카드 문구 (%s)" % card.desc)
	state.add_stat(1, VictoryLaw.FEAST)
	add_law(state, "LAW_02")
	SpecialVictory.on_law_enacted(state, state.rulebook.active_laws_queue.back())
	check_eq(state.stat(1, VictoryLaw.FEAST), 0, "제정 시점에 0부터")
	for expected: int in [1, 2]:
		state.feast_stack = 3
		place(state, 11, 2, [1])
		move(state, 11, 1)
		check_eq(SpecialVictory.achieved_by(state, 1) == &"LAW_02", expected == 2, "막타 %d회" % expected)
	_restore(saved)
	var plain := VictoryLaw.new("LAW_02")
	check(plain.goal() == 6 and plain.stat_key == VictoryLaw.BAKERY and AugmentRegistry.get_def(&"AUG_LAW_02").desc.contains("빵집에"), "다른 보드는 빵집 6회 그대로")
