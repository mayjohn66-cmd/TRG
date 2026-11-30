# File: res://tests/test_toy_pawns.gd
# Class: class_name TestToyPawns
# Role: 1.4.0 M5 미니 장난감 계열 4종 (EVO_11 · V1_4 4.4절 · 10.7절 G1~G11) - 도미노 연쇄 · 탱탱볼 바운스 · 피젯 스피너 가속 · 레고 따라오기 · 필살기 4종 · 잠금.
class_name TestToyPawns
extends TestCase

const Kind := GameEnums.PawnKind


func _toys(seed_value: int = 5) -> GameState:
	var loadout: Array = []
	for unit: int in [1, 2, 3, 4]:
		loadout.append(Vector2i(Kind.TOY, unit))
	return make_state(2, seed_value, {1: loadout})


func _new_turn(state: GameState) -> void:
	state.turn_serial += 1


func test_loadout_and_gate() -> void:
	var state := _toys()
	check_eq(state.get_pawn(11).sub_type(), GameEnums.PawnSubType.TOY_DOMINO, "1번 = 도미노 블록")
	check_eq(state.get_pawn(14).sub_type(), GameEnums.PawnSubType.TOY_LEGO, "4번 = 레고 브릭")
	check_eq(str(ReleaseGate.PAWN_KIND_SINCE.get(int(Kind.TOY), "")), "1.4.0", "미니 장난감은 1.4.0 공개")
	for sub: GameEnums.PawnSubType in PawnCatalog.SUB_TYPES[Kind.TOY]:
		check(PawnCatalog.skill_of(sub) != &"", "%s 필살기" % str(sub))


## 시험 판은 24칸 (코너 6·12·18 · 빵집 4·10·14·20 · 옷장 9·16): 특수 칸을 피해 자리를 잡는다.
func test_spinner_speeds_up_within_a_turn() -> void:
	var state := _toys()
	_new_turn(state)
	place(state, 13, 1, [0])
	check_eq(move(state, 13, 2).path.size(), 2, "1번째 이동 그대로")
	check_eq(move(state, 13, 2).path.size(), 3, "2번째 +1칸")
	check_eq(move(state, 13, 2).path.size(), 4, "3번째 +2칸")
	_new_turn(state)
	place(state, 13, 21, [20])
	check_eq(move(state, 13, 1).path.size(), 1, "차례가 바뀌면 초기화")
	_new_turn(state)
	place(state, 13, 1, [0])
	check(exec(state, ToySkillCommand.new(1, 13, &"full_spin")), "풀 스핀")
	check_eq(move(state, 13, 2).path.size(), 4, "다음 굴림 +2칸")
	check_eq(move(state, 13, 2).path.size(), 3, "풀 스핀은 한 번만 (2번째 가속 +1만)")
	place(state, 13, 1, [0])
	check_eq(MoveExecutor.forced_advance(state, state.get_pawn(13), 2).path.size(), 2, "카드·밀기 같은 강제 이동은 세지도 늘지도 않는다")


func test_ball_bounces_off_corners() -> void:
	var state := _toys()
	place(state, 12, 5, [4])
	check_eq(move(state, 12, 3).path.size(), 5, "6번 코너를 지나가면 +2칸")
	place(state, 12, 10, [9])
	check_eq(move(state, 12, 2).path.size(), 4, "12번 코너에 멈춰도 +2칸")
	place(state, 12, 20, [19])
	check_eq(move(state, 12, 2).path.size(), 2, "코너가 없으면 그대로")


func test_domino_chain_launches_the_nearest_enemy_ahead() -> void:
	var state := _toys()
	place(state, 11, 1, [0])
	place(state, 21, 3, [2])
	place(state, 22, 4, [3])
	place(state, 23, 5, [4])
	var report: MoveReport = move(state, 11, 2)
	check(not state.get_pawn(21).has_left_start, "도착 칸 잡기")
	check(not state.get_pawn(22).has_left_start and state.get_pawn(23).has_left_start, "앞 1~2칸 중 가장 가까운 적 1개만 연쇄")
	check(report.domino_chained.has(22), "보고서에 남는다")
	var fresh := _toys()
	place(fresh, 11, 1, [0])
	place(fresh, 21, 3, [2])
	var guarded: PlayerPawn = place(fresh, 22, 5, [4])
	guarded.ward = true
	move(fresh, 11, 2)
	check(guarded.has_left_start and not guarded.ward, "연쇄도 잡기라 보호막이 막는다 (G3)")


func test_lego_follows_other_rolled_moves() -> void:
	var state := _toys()
	state.round_number = 3
	place(state, 14, 1, [0])
	place(state, 13, 21, [20])
	var report: MoveReport = move(state, 13, 1)
	check_eq(state.get_pawn(14).current_tile_idx, 2, "다른 내 말이 굴림 이동을 마치면 +1칸")
	check(report.lego_followed.has(14), "보고서에 남는다")
	_new_turn(state)
	place(state, 13, 21, [20])
	move(state, 13, 1)
	_new_turn(state)
	place(state, 13, 21, [20])
	move(state, 13, 1)
	check_eq(state.get_pawn(14).current_tile_idx, 3, "라운드당 2번까지")
	state.round_number = 4
	place(state, 13, 21, [20])
	MoveExecutor.forced_advance(state, state.get_pawn(13), 1)
	check_eq(state.get_pawn(14).current_tile_idx, 3, "강제 이동 뒤에는 따라오지 않는다 (G9)")
	place(state, 14, BoardSpec.tile_count - 1, [BoardSpec.tile_count - 2])
	place(state, 13, 21, [20])
	move(state, 13, 1)
	check(state.get_pawn(14).current_tile_idx == BoardSpec.tile_count - 1 and not state.get_pawn(14).is_finished, "패시브로는 결승선에 들어가지 않는다")


func test_toy_skills() -> void:
	var state := _toys()
	place(state, 11, 1, [0])
	place(state, 21, 2, [1])
	check(exec(state, ToySkillCommand.new(1, 11, &"domino_push")), "도미노 밀기")
	check_eq(state.get_pawn(21).current_tile_idx, 5, "앞 칸 덩어리를 3칸 민다")
	check(state.attack_log.is_empty(), "공격이 아니다 (G4)")
	place(state, 12, 13, [12])
	place(state, 22, 16, [15])
	place(state, 23, 17, [16])
	check(exec(state, ToySkillCommand.new(1, 12, &"wall_bounce")), "벽 튕기기")
	check_eq(state.get_pawn(12).current_tile_idx, 15, "앞 1~4칸 중 말이 없는 가장 먼 칸")
	var lego: PlayerPawn = place(state, 14, 3, [2])
	var ball: PlayerPawn = state.get_pawn(12)
	check(ToyPawns.join_leader(state, lego) == ball, "더 앞선 내 말이 있다")
	var behind: int = PawnSkills.snack_back_tile(state, ball)
	check(exec(state, ToySkillCommand.new(1, 14, &"brick_join")), "브릭 결합")
	check(lego.current_tile_idx == behind and behind < ball.current_tile_idx, "가장 앞선 내 말 바로 뒤 (%d)" % behind)
	var front := _toys()
	var alone: PlayerPawn = place(front, 14, 20, [19])
	place(front, 13, 5, [4])
	check(ToyPawns.join_leader(front, alone) == null and not ToySkillCommand.available(front, alone, &"brick_join"), "레고가 가장 앞서면 쓸 수 없다 (G11)")
