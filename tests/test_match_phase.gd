# File: res://tests/test_match_phase.gd
# Class: class_name TestMatchPhase
# Role: HANDOFF-087 5단계 매치 페이즈(준비→개전→과열→광기→대붕괴) 경계(일반전·스피드전)와 1~3라운드 초반 보호
#       (이동 중 처치만 막고 공존 · 카드/함정 사출은 그대로 · 4라운드부터 새 도착만 잡기 · 봇 잡기 보너스 0) 검증.
class_name TestMatchPhase
extends TestCase

const REAL_DRAFT_SCHEDULE: bool = true  # 실제 일정: 첫 증강 4라운드 = 개전
const Kind := GameEnums.PawnKind


func _state(round_number: int, kinds: Dictionary = {}) -> GameState:
	var state: GameState = make_state(2, 7, kinds)
	state.round_number = round_number
	return state


func _restore_stage_rounds() -> void:
	TempoUp.stage_rounds = TempoUp.STAGE_ROUNDS.duplicate()


func test_phase_boundaries_follow_normal_tempo_rounds() -> void:
	_restore_stage_rounds()
	var expected: Dictionary = {1: 0, 3: 0, 4: 1, 7: 1, 8: 2, 13: 2, 14: 3, 19: 3, 20: 4, 25: 4}
	for round_number: int in expected:
		check_eq(MatchPhase.phase(round_number), int(expected[round_number]), "일반전 %dR 단계" % round_number)
	check_eq([MatchPhase.tag_text(4), MatchPhase.tag_text(8), MatchPhase.tag_text(14), MatchPhase.tag_text(20), MatchPhase.tag_text(5)], ["개전", "과열", "광기", "대붕괴", ""], "전환 태그는 4·8·14·20R")
	check_eq(MatchPhase.schedule_lines(), ["1~3R 준비 · 잡기 불가", "4~7R 개전 · 잡기 가능", "8~13R 과열 · 이동 +1", "14~19R 광기 · 이동 +2", "20R~ 대붕괴 · 이동 +3"] as Array[String], "5단계 일정")


func test_speed_match_starts_open_and_heat_together_on_round_four() -> void:
	TempoUp.stage_rounds = MatchRules.SPEED_STAGE_ROUNDS.duplicate()
	check_eq([MatchPhase.phase(3), MatchPhase.phase(4), MatchPhase.phase(7), MatchPhase.phase(8), MatchPhase.phase(12)], [0, 2, 2, 3, 4], "스피드전: 준비 → 4R 과열(개전 동시) → 8R 광기 → 12R 대붕괴")
	check_eq(MatchPhase.tag_text(4), "개전·과열", "4R 태그는 개전·과열")
	check_eq(MatchPhase.phase(4), TempoUp.level(4) + 1, "배지 단계는 실제 템포 업 효과와 같다")
	check_eq(MatchPhase.schedule_lines(), ["1~3R 준비 · 잡기 불가", "4~7R 개전·과열 · 이동 +1", "8~11R 광기 · 이동 +2", "12R~ 대붕괴 · 이동 +3"] as Array[String], "스피드전 일정")
	_restore_stage_rounds()


func test_early_rounds_let_pawns_share_a_tile_instead_of_capturing() -> void:
	var state: GameState = _state(2)
	place(state, 11, 3, [2])
	place(state, 21, 5, [4])
	var report: MoveReport = move(state, 11, 2)
	check(report.captured_pawn_ids.is_empty(), "1~3R에는 잡지 않는다")
	check(state.get_pawn(21).has_left_start and state.get_pawn(21).current_tile_idx == 5, "적 말은 그대로 남는다")
	check_eq(state.get_pawn(11).current_tile_idx, 5, "같은 칸에 함께 선다")
	check_eq(int((state.law_stats.get(1, {}) as Dictionary).get(&"kills", 0)), 0, "처치 기록 없음")
	# 4라운드가 되어도 이미 함께 선 말은 그대로 (새로 도착하는 말부터 잡는다)
	state.round_number = 4
	check(state.get_pawn(21).has_left_start and state.get_pawn(21).current_tile_idx == 5, "4R로 넘어가도 공존 말은 자동으로 잡히지 않는다")
	place(state, 12, 3, [2])
	move(state, 12, 2)
	check(not state.get_pawn(21).has_left_start, "4R부터 새로 도착한 말은 정상으로 잡는다")


func test_own_stacking_still_works_in_early_rounds() -> void:
	var state: GameState = _state(1)
	place(state, 11, 3, [2])
	place(state, 12, 5, [4])
	move(state, 11, 2)
	check(state.get_pawn(11).carrier != null or state.get_pawn(12).carrier != null or state.get_pawn(11).current_tile_idx == 5, "내 말끼리는 그대로 만난다 (업기)")


func test_checker_king_does_not_kill_in_passing_during_early_rounds() -> void:
	var state: GameState = _state(3, {1: [Vector2i(Kind.ARCADE, 1), 0, 0, 0]})
	place(state, 11, 2, [1])
	place(state, 21, 3, [2])
	move(state, 11, 3)
	check(state.get_pawn(21).has_left_start, "킹 체커 스침 처치도 1~3R에는 없다")
	state.round_number = 4
	place(state, 11, 2, [1])
	move(state, 11, 3)
	check(not state.get_pawn(21).has_left_start, "4R부터는 스쳐 지나가며 처치")


func test_cards_and_traps_still_eject_in_early_rounds() -> void:
	var state: GameState = _state(2)
	place(state, 21, 6, [5])
	state.send_to_start(state.get_pawn(21), 1)  # 공격 카드·함정·필살기의 사출 경로
	check(not state.get_pawn(21).has_left_start, "카드·함정 사출은 1~3R에도 그대로")


func test_bots_see_no_capture_bonus_in_early_rounds() -> void:
	var state: GameState = _state(2)
	place(state, 11, 3, [2])
	place(state, 21, 5, [4])
	check(not BotBrain.has_capturable_enemy(state, state.get_pawn(11), 5), "1~3R 봇 잡기 보너스 0")
	check(BotTemper.humans_caught_by(state, state.get_pawn(11), 2, [2] as Array[int]).is_empty(), "사람 말을 잡는 수로도 보지 않는다")
	state.round_number = 4
	check(BotBrain.has_capturable_enemy(state, state.get_pawn(11), 5), "4R부터는 잡기 보너스")


func test_switch_turns_the_protection_off() -> void:
	var state: GameState = _state(2)
	MatchPhase.early_peace_enabled = false
	place(state, 11, 3, [2])
	place(state, 21, 5, [4])
	move(state, 11, 2)
	MatchPhase.early_peace_enabled = true
	check(not state.get_pawn(21).has_left_start, "early_peace_enabled = false면 1R에도 잡는다 (순수 잡기 검사 격리)")
