# File: res://tests/test_augment_timeline.gd
# Class: class_name TestAugmentTimeline
# Role: 증강 타임라인(AugmentTimeline)의 계산 검증 - 어느 라운드가 증강인가(4·7·10…: 1~3라운드는 기본 규칙을 먼저 체험), 초증강·법전이 섞이는 라운드(7부터), 왼쪽 글의 종류, 라운드 시작 사전 예고
class_name TestAugmentTimeline
extends TestCase

## 실제 일정(첫 증강은 4라운드)으로 검증한다는 표시 (러너가 읽는다).
const REAL_DRAFT_SCHEDULE: bool = true


func test_draft_rounds_are_4_then_every_three() -> void:
	var drafts: Array[int] = []
	for round_number: int in range(1, 26):
		if AugmentTimeline.is_draft_round(round_number):
			drafts.append(round_number)
	check_eq(drafts, [4, 7, 10, 13, 16, 19, 22, 25] as Array[int], "증강 라운드는 4라운드와 그 뒤 3라운드마다 (1~3라운드는 증강 없이 기본 규칙 체험)")
	check(not AugmentTimeline.is_draft_round(1) and not AugmentTimeline.is_draft_round(2) and not AugmentTimeline.is_draft_round(3), "1~3라운드에는 증강이 없다")


func test_advanced_augments_mix_in_by_tempo_stage() -> void:
	check(not AugmentTimeline.is_super_round(1) and not AugmentTimeline.is_super_round(4), "1·4라운드는 초증강이 섞이지 않는다")
	check(not AugmentTimeline.is_super_round(7), "7라운드(템포 0)는 쉬운 증강만 섞인다")
	check(AugmentTimeline.is_super_round(10) and AugmentTimeline.is_super_round(16), "템포 1단계(8R)부터 고급 증강이 섞인 증강 라운드에 별 표시")
	check(not AugmentTimeline.is_super_round(8), "증강 라운드가 아니면 별 표시가 없다")


func test_entries_keep_the_current_round_centered_at_both_edges() -> void:
	var list: Array[Dictionary] = AugmentTimeline.entries(3, 25)
	check_eq(list.size(), 5, "칩은 현재 라운드 포함 다섯 개")
	check_eq(list.map(func(entry: Dictionary) -> int: return entry["round"]), [1, 2, 3, 4, 5], "현재 라운드 앞뒤로 두 칸씩 표시")
	check(bool(list[2]["current"]) and not bool(list[1]["current"]) and not bool(list[3]["current"]), "가운데 칸만 current")
	check(bool(list[3]["draft"]) and int(list[3]["round"]) == 4, "4라운드 칩은 증강")
	check(not bool(list[0]["draft"]) and not bool(list[1]["draft"]), "1·2라운드 칩은 증강이 아니다")
	var start: Array[Dictionary] = AugmentTimeline.entries(1, 25)
	check(not start[0]["available"] and not start[1]["available"] and start[2]["available"], "1라운드 왼쪽은 빈칸")
	var near_end: Array[Dictionary] = AugmentTimeline.entries(24, 25)
	check(near_end.size() == 5 and near_end[3]["available"] and not near_end[4]["available"], "상한 뒤 라운드는 번호 없는 칸")


func test_caption_counts_rounds_until_the_next_augment() -> void:
	var first: Dictionary = AugmentTimeline.caption_for(1, false, 25)
	check_eq(first["kind"], &"later", "1라운드에는 첫 증강(4라운드)이 아직 멀다")
	check_eq(int(first["rounds"]), 3, "1라운드 -> 4라운드는 3라운드 뒤")
	check_eq(AugmentTimeline.caption_for(3, false, 25)["kind"], &"soon", "다음 라운드가 증강이면 [다음 라운드 증강!]")
	check_eq(AugmentTimeline.caption_for(4, true, 25)["kind"], &"now", "4라운드 증강을 고르는 중이면 [이번 라운드 증강!]")
	var after_pick: Dictionary = AugmentTimeline.caption_for(4, false, 25)
	check_eq(after_pick["kind"], &"later", "4라운드 증강을 고른 뒤에는 다음 증강(7라운드)을 센다")
	check_eq(int(after_pick["rounds"]), 3, "4라운드 -> 7라운드는 3라운드 뒤")
	check_eq(AugmentTimeline.caption_for(5, false, 25)["kind"], &"later", "5라운드는 7라운드까지 2라운드 뒤")
	check_eq(AugmentTimeline.caption_for(25, false, 25)["kind"], &"none", "상한 라운드를 넘으면 남은 증강이 없다")


func test_warning_appears_only_the_round_before_an_augment() -> void:
	var warned: Array[int] = []
	for round_number: int in range(1, 26):
		if AugmentTimeline.warns_next_round(round_number, 25):
			warned.append(round_number)
	check_eq(warned, [3, 6, 9, 12, 15, 18, 21, 24] as Array[int], "증강 한 라운드 전(3·6·9…)에만 사전 예고")
	check(not AugmentTimeline.warns_next_round(25, 25), "상한 라운드 뒤에는 예고하지 않는다")


## 온보딩(2026-11): 1~3라운드는 증강 없이 바로 굴리고 움직일 수 있고, 첫 증강은 4라운드 시작에 열린다. 몇 번째 드래프트인지는 옛 일정 기준을 그대로 쓴다 (4라운드 = 2번째).
func test_first_draft_waits_until_round_four_and_numbers_stay() -> void:
	check_eq([AugmentRegistry.draft_number(1), AugmentRegistry.draft_number(3), AugmentRegistry.draft_number(4), AugmentRegistry.draft_number(7), AugmentRegistry.draft_number(10)], [0, 0, 2, 3, 4], "몇 번째 드래프트 (4라운드 = 2번째, 첫 드래프트 전은 0)")
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	tree.root.add_child(manager)
	manager.set_process(false)
	defer_free(manager)
	manager.start_game([1, 2, 3, 4] as Array[int], 2026)
	check_eq(manager.state.round_number, 1, "게임은 1라운드로 시작")
	check(manager.current_state != TurnManager.State.PHASE_ROUND_START and manager._draft_offers.is_empty(), "1라운드에는 증강 선택 없이 바로 턴이 시작된다")


## 이동 거리 계산식 말풍선 (2026-11): 눈금 + 보너스 내역을 한 줄로.
func test_move_breakdown_text_adds_destination_tile() -> void:
	check_eq(MainBoard.move_breakdown_text(5, ["복수 부스터 +4칸"], 0, 12), "기본 5 + 리벤지 부스터 4 = 총 9칸 이동 (도착 12번 칸)", "기본 + 보너스 = 총 N칸 (도착 칸 번호) 한 문장")
	check_eq(MainBoard.move_breakdown_text(3, [], 0, 7), "총 3칸 이동 (도착 7번 칸)", "보너스가 없어도 도착 칸")


func test_move_breakdown_text_lists_every_bonus() -> void:
	check_eq(MainBoard.move_breakdown_text(5, ["복수 부스터 +4칸", "흑돌 홀수 +1칸"]), "기본 5 + 리벤지 부스터 4 + 흑돌 홀수 1 = 총 10칸 이동", "눈금 5 + 리벤지 4 + 흑돌 1")
	check_eq(MainBoard.move_breakdown_text(3, []), "총 3칸 이동", "보너스가 없으면 합계만")
	check_eq(MainBoard.move_breakdown_text(4, ["점프 부스트! (+2칸)", "퀸 +2칸"]), "기본 4 + 점프 부스트 2 + 퀸 2 = 총 8칸 이동", "느낌표·괄호 표기도 읽는다")
	check_eq(MainBoard.move_breakdown_text(6, ["비숍 코너 진입 +1칸", "들이받힘"]), "기본 6 + 비숍 코너 진입 1 = 총 7칸 이동", "칸 수가 없는 능력 문구는 건너뛴다")
	check_eq(MainBoard.move_breakdown_text(5, ["복수 부스터 +4칸"], 7), "기본 5 + 리벤지 부스터 4 = 총 7칸 이동", "실제 경로가 짧으면(결승선 등) 총합을 그 칸수로")


## 이모지는 글꼴이 아니라 그림으로: {e:이름} 표식 -> [그림][글자] 줄, 로그용으로는 표식을 뗀다.
func test_emoji_text_markers_become_pictures_and_strip_cleanly() -> void:
	check_eq(EmojiText.strip("{e:target} 승리 조건: 완주"), "승리 조건: 완주", "표식을 떼면 글자만")
	check(EmojiText.texture("target") != null and EmojiText.texture("fire") != null, "그림 두 개가 있다")
	check(EmojiText.texture("nope") == null, "없는 이름은 null")
	var column: Control = EmojiText.build("{e:fire} 한 줄\n두 번째 줄", 20, Color.WHITE)
	check_eq(column.get_child_count(), 2, "줄마다 가로줄")
	check(column.get_child(0).get_child(0) is TextureRect and column.get_child(0).get_child(1) is Label, "첫 줄은 [그림 + 글자]")
	check(column.get_child(1).get_child(0) is Label, "표식 없는 줄은 글자만")
	column.free()


func test_move_breakdown_text_roll_terms_and_minus() -> void:
	# UX-01 (HANDOFF-059): 굴림 보정(부호 있음)과 [-N칸] 기물 메모도 식에 들어간다
	check_eq(MainBoard.move_breakdown_text(5, [], 0, -1, false, [["템포 업", 2], ["방해령 메죵", -1]]), "기본 5 + 템포 업 2 - 방해령 메죵 1 = 총 6칸 이동", "굴림 보정 더하기·빼기")
	check_eq(MainBoard.move_breakdown_text(4, ["푸딩 숙성 -1칸"]), "기본 4 - 푸딩 숙성 1 = 총 3칸 이동", "빼는 기물 메모")
	check_eq(MainBoard.move_breakdown_text(3, ["퀸 +2칸"], 0, 9, false, [["피라 대출 상환", -2]]), "기본 3 - 피라 대출 상환 2 + 퀸 2 = 총 3칸 이동 (도착 9번 칸)", "굴림 보정이 먼저, 기물 메모가 뒤")
	check_eq(MainBoard.move_breakdown_text(1, [], 0, -1, false, [["피라 대출 상환", -2]], 1), "기본 1 - 피라 대출 상환 2 = 총 1칸 이동", "최소 1칸처럼 실제 합이 다르면 그 값으로")
	var terms: Array = MainBoard._roll_boost_terms({"from": 4, "to": 7, "corner": 2, "bonus": 1})
	check_eq(terms, [["도착 칸 버프", 2], ["카드 보너스", 1]], "가속 보너스 내역을 나눈다")
	check_eq(MainBoard._roll_boost_terms({"from": 4, "to": 6}), [["가속 보너스", 2]], "내역이 없으면 가속 보너스 한 줄")


func test_move_breakdown_text_marks_icons_only_when_asked() -> void:
	check_eq(MainBoard.move_breakdown_text(5, ["복수 부스터 +4칸", "흑돌 홀수 +1칸"], 0, 12, true), "{e:dice} 기본 5 + {e:fire} 리벤지 부스터 4 + {e:black} 흑돌 홀수 1 = 총 10칸 이동 (도착 12번 칸)", "그림 표식: 기본=주사위, 리벤지=불꽃, 흑돌=검은 동그라미")
	check_eq(EmojiText.strip(MainBoard.move_breakdown_text(5, ["복수 부스터 +4칸"], 0, 12, true)), "기본 5 + 리벤지 부스터 4 = 총 9칸 이동 (도착 12번 칸)", "표식을 떼면 평소 문장")
	for name: String in ["dice", "black"]:
		check(EmojiText.texture(name) != null, "%s 그림" % name)
