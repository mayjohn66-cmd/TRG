# File: res://tests/test_snack_pawns.gd
# Class: class_name TestSnackPawns
# Role: 1.4.0 간식 계열 진화 기물 4종 (EVO_12, V1_4_UPDATE_PLAN 4절 · 10.3 C1~C7) - 젤리 곰 탄력·쿠션 · 미니 도넛 설탕 코팅·끈적 시럽 ·
#       미니 푸딩 숙성·각성 · 마카롱 밀어주기 · 필살기 4종 · 스냅샷 · 1.4.0 잠금.
class_name TestSnackPawns
extends TestCase

const Kind := GameEnums.PawnKind


func _snacks(seed_value: int = 5) -> GameState:
	var loadout: Array = []
	for unit: int in [1, 2, 3, 4]:
		loadout.append(Vector2i(Kind.SNACK, unit))
	var state := make_state(2, seed_value, {1: loadout})
	return state


func _new_turn(state: GameState, round_number: int) -> void:
	state.round_number = round_number
	state.turn_serial += 1


func test_loadout_and_release_gate() -> void:
	var state := _snacks()
	check_eq(state.get_pawn(11).sub_type(), GameEnums.PawnSubType.SNACK_JELLY_BEAR, "1번 = 젤리 곰")
	check_eq(state.get_pawn(12).sub_type(), GameEnums.PawnSubType.SNACK_DONUT, "2번 = 미니 도넛")
	check_eq(state.get_pawn(13).sub_type(), GameEnums.PawnSubType.SNACK_PUDDING, "3번 = 미니 푸딩")
	check_eq(state.get_pawn(14).sub_type(), GameEnums.PawnSubType.SNACK_MACARON, "4번 = 마카롱")
	for sub: GameEnums.PawnSubType in PawnCatalog.SUB_TYPES[Kind.SNACK]:
		check(PawnCatalog.skill_of(sub) != &"" and PassiveCallout.text(&"jelly_leap") != "", "%s 필살기" % str(sub))
	check_eq(str(ReleaseGate.PAWN_KIND_SINCE.get(int(Kind.SNACK), "")), "1.4.0", "간식 계열은 1.4.0 공개")
	check(PawnCatalog.released_sets().has(Kind.SNACK), "미리보기에서는 간식 계열이 열린다")
	ReleaseGate.preview = false
	check(not PawnCatalog.released_sets().has(Kind.SNACK) or ReleaseGate.compare(ReleaseGate.current_version(), "1.4.0") >= 0, "1.4.0 전에는 진화 목록에 없다")
	ReleaseGate.preview = true


func test_jelly_bear_leaps_on_odd_rounds_once_per_turn() -> void:
	var state := _snacks()
	_new_turn(state, 1)
	place(state, 11, 3, [2])
	check_eq(MoveExecutor.preview_path(state, state.get_pawn(11), 3).size(), 5, "미리보기도 +2칸")
	check_eq(move(state, 11, 3).path.size(), 5, "홀수 라운드: 도착 칸 다음 칸이 비면 3 + 2칸")
	check_eq(move(state, 11, 2).path.size(), 2, "같은 차례 두 번째 이동에는 없다")
	_new_turn(state, 2)
	check_eq(move(state, 11, 2).path.size(), 2, "짝수 라운드에는 없다")
	_new_turn(state, 3)
	var at: int = state.get_pawn(11).current_tile_idx
	place(state, 21, at + 3, [at + 2])
	check_eq(move(state, 11, 2).path.size(), 2, "도착 칸 다음 칸에 말이 있으면 없다")


func test_jelly_bear_cushions_one_capture_on_even_rounds() -> void:
	var state := _snacks()
	_new_turn(state, 2)
	place(state, 11, 8, [7])
	place(state, 21, 6, [5])
	place(state, 22, 6, [5])
	move(state, 21, 2)
	check(state.get_pawn(11).has_left_start and state.get_pawn(11).current_tile_idx == 8, "짝수 라운드 첫 잡기는 말랑 쿠션이 막는다")
	move(state, 22, 2)
	check(not state.get_pawn(11).has_left_start, "같은 라운드 두 번째 잡기는 막지 못한다")
	_new_turn(state, 3)
	place(state, 11, 8, [7])
	place(state, 21, 6, [5])
	move(state, 21, 2)
	check(not state.get_pawn(11).has_left_start, "홀수 라운드에는 쿠션이 없다")


func test_donut_sugar_coat_and_sticky_syrup() -> void:
	var state := _snacks()
	_new_turn(state, 2)
	var donut: PlayerPawn = place(state, 12, 8, [7])
	check(donut.sugar_coat, "도넛은 설탕 코팅을 입고 시작한다")
	state.begin_attack({"kind": &"card", "attacker": 2})
	check(not state.break_shield(donut), "공격 카드는 코팅이 막지 않는다 (C3)")
	state.end_attack()
	place(state, 21, 6, [5])
	move(state, 21, 2)
	check(donut.has_left_start and not donut.sugar_coat, "잡기를 코팅이 한 번 막는다")
	var syrup: TileAttachment = null
	for attachment: TileAttachment in state.board.get_tile(8).attachments:
		if attachment.attachment_id == "TRP_SYRUP":
			syrup = attachment
	check(syrup != null and syrup.owner_id == 1 and not syrup.is_hidden_trap and syrup.duration_turns == 2, "깨진 칸에 도넛 주인의 공개 끈적 시럽 (2라운드)")
	place(state, 13, 6, [5])
	check_eq(move(state, 13, 4).path.size(), 4, "내 말은 시럽에 면역")
	place(state, 22, 6, [5])
	var report: MoveReport = move(state, 22, 4)
	check(report.stopped_early and state.get_pawn(22).current_tile_idx == 8, "상대 말은 시럽에 걸려 멈춘다")
	check(not state.board.get_tile(8).has_trap(), "시럽은 한 번 발동하면 사라진다")
	# 특수 칸에서는 시럽을 남기지 않는다 (C4)
	var special: int = BoardSpec.bakery_tiles[0]
	donut = place(state, 12, special, [special - 1])
	donut.sugar_coat = true
	place(state, 21, special - 2, [special - 3])
	move(state, 21, 2)
	check(not donut.sugar_coat and not state.board.get_tile(special).has_trap(), "특수 칸에서 깨지면 시럽이 없다")
	# 사출 뒤 재출격하면 코팅이 다시 생긴다
	state.send_to_start(donut, 2)
	check(donut.sugar_coat, "출발선으로 돌아가면 다시 코팅 (C3)")


func test_pudding_ages_then_awakens_for_good() -> void:
	var state := _snacks()
	_new_turn(state, 1)
	var pudding: PlayerPawn = place(state, 13, 0, [], false)
	check_eq(move(state, 13, 3).path.size(), 2, "출격 라운드(1라운드차): -1칸")
	check_eq(pudding.pudding_round, 1, "출격 라운드 기록")
	_new_turn(state, 2)
	check_eq(move(state, 13, 1).path.size(), 1, "숙성 중에도 최소 1칸")
	_new_turn(state, 3)
	check_eq(move(state, 13, 3).path.size(), 5, "3라운드차 각성: +2칸")
	check(pudding.pudding_awake, "각성")
	state.send_to_start(pudding, 2)
	_new_turn(state, 4)
	check(pudding.pudding_awake and move(state, 13, 3).path.size() == 5, "한 번 각성하면 사출 뒤에도 유지")
	# 각성 전 사출은 숙성 초기화 (C5)
	var fresh := _snacks()
	_new_turn(fresh, 1)
	var cup: PlayerPawn = place(fresh, 13, 0, [], false)
	move(fresh, 13, 3)
	_new_turn(fresh, 2)
	fresh.send_to_start(cup, 2)
	check_eq(cup.pudding_round, 0, "각성 전 사출이면 숙성 초기화")
	_new_turn(fresh, 3)
	check_eq(move(fresh, 13, 3).path.size(), 2, "다시 출격한 라운드부터 숙성")


func test_macaron_pushes_an_ally_once_per_turn() -> void:
	var state := _snacks()
	_new_turn(state, 2)
	place(state, 12, 6, [5])
	place(state, 14, 5, [4])
	var report: MoveReport = move(state, 14, 4)
	check_eq(state.get_pawn(12).current_tile_idx, 8, "지나간 칸의 아군을 +2칸 밀어 준다")
	check_eq(report.macaron_pushed, 12, "보고서에 남는다")
	check(state.get_pawn(14).current_tile_idx > 8, "마카롱은 제 눈금대로 간다")
	var at: int = state.get_pawn(14).current_tile_idx
	place(state, 13, at + 1, [at])
	move(state, 14, 1)
	check_eq(state.get_pawn(13).current_tile_idx, at + 1, "같은 차례에는 한 번만")
	var fresh := _snacks()  # 앞에서 마카롱이 아군에 업혔으니 새 판에서 본다
	_new_turn(fresh, 2)
	place(fresh, 14, 15, [14])
	place(fresh, 13, 16, [15])
	place(fresh, 21, 18, [17])
	move(fresh, 14, 1)
	state = fresh
	check_eq(state.get_pawn(13).current_tile_idx, 18, "멈춘 칸의 아군도 밀어 준다")
	check(not state.get_pawn(21).has_left_start, "밀려난 말도 도착 칸에서 잡기를 판정한다 (C6)")


func test_snack_skills() -> void:
	var state := _snacks()
	_new_turn(state, 1)
	var jelly: PlayerPawn = place(state, 11, 6, [5])
	var hand_before: int = (state.hands[1] as Array).size()
	check(exec(state, SnackSkillCommand.new(1, 11, &"jelly_snack")), "말랑 간식")
	check(jelly.current_tile_idx == 5 and (state.hands[1] as Array).size() == hand_before + 2 and jelly.skill_used, "뒤로 1칸 + 카드 2장")
	jelly.skill_used = false
	place(state, 11, 1, [0])
	check(not PawnSkills.is_ready(jelly), "1번 칸에서는 못 쓴다")
	var donut: PlayerPawn = place(state, 12, 9, [8])
	check(not PawnSkills.is_ready(donut), "코팅이 있으면 재코팅할 것이 없다")
	donut.sugar_coat = false
	check(exec(state, SnackSkillCommand.new(1, 12, &"sugar_recoat")) and donut.sugar_coat, "설탕 재코팅")
	var pudding: PlayerPawn = place(state, 13, 11, [10])
	check(exec(state, SnackSkillCommand.new(1, 13, &"pudding_rush")) and pudding.pudding_awake, "즉시 완성")
	var macaron: PlayerPawn = place(state, 14, 15, [14])
	var waiting: PlayerPawn = place(state, 11, 0, [], false)
	place(state, 21, 14, [13])
	check(exec(state, SnackSkillCommand.new(1, 14, &"macaron_call", 11)), "마카롱 합류")
	check(waiting.has_left_start and waiting.current_tile_idx == 14, "대기 말이 바로 뒤 1칸에 출격")
	check(not state.get_pawn(21).has_left_start, "그 칸의 적은 잡힌다 (C7)")
	macaron.skill_used = false
	place(state, 14, 1, [0])
	place(state, 12, 0, [], false)
	check(exec(state, SnackSkillCommand.new(1, 14, &"macaron_call", 12)) and state.get_pawn(12).current_tile_idx == 1, "1번 미만이면 1번에 출격")


func test_snack_fields_survive_a_snapshot() -> void:
	var state := _snacks()
	state.turn_serial = 9
	var donut: PlayerPawn = state.get_pawn(12)
	var pudding: PlayerPawn = state.get_pawn(13)
	donut.sugar_coat = false
	pudding.pudding_round = 3
	pudding.pudding_awake = true
	state.get_pawn(11).jelly_guard_round = 4
	var snapshot: TurnSnapshot = TurnSnapshot.capture(state)
	donut.sugar_coat = true
	pudding.pudding_round = 0
	pudding.pudding_awake = false
	state.get_pawn(11).jelly_guard_round = -1
	state.turn_serial = 0
	snapshot.restore(state, true)
	check(not donut.sugar_coat and pudding.pudding_round == 3 and pudding.pudding_awake and state.get_pawn(11).jelly_guard_round == 4, "간식 상태 복원")
	check_eq(state.turn_serial, 9, "차례 번호 복원")
