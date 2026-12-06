# File: res://core_engine/rules/match_phase.gd
# Class: class_name MatchPhase
# Role: HANDOFF-087 5단계 매치 페이즈 (준비 → 개전 → 과열 → 광기 → 대붕괴) + 1~3라운드 초반 보호.
#       표시·연출·초반 보호 층만 5단계다. 이동 보너스·리벤지·드래프트 풀은 그대로 TempoUp(0~3)이 정한다.
#       단계 경계는 고정 숫자가 아니라 이번 판의 실제 템포 업 라운드(TempoUp.stage_rounds)에서 계산한다
#       (일반전 8·14·20 / 스피드전 4·8·12 — 스피드전은 4라운드에 개전과 과열이 함께 시작한다).
#       초반 보호: 첫 증강 라운드(GameEnums.draft_start = 4) 전에는 내 말의 이동(굴림·워프·부스터·이동 카드·추가 이동)
#       중에 일어나는 처치(도착 잡기·체커 킹 스침 처치, 그 뒤의 도미노 연쇄)가 일어나지 않고 같은 칸에 공존한다.
#       카드·함정·필살기·소환수·보드 기믹은 막지 않는다. 라운드 번호만으로 정해지는 순수 함수라 스냅샷·네트워크 동기화가 필요 없다.
class_name MatchPhase
extends RefCounted

enum Phase { PREP, OPEN, HEAT, FRENZY, COLLAPSE }

const NAMES: Array[String] = ["준비", "개전", "과열", "광기", "대붕괴"]
## 배지 라벨 (단계명 · 핵심 효과).
const LABELS: Array[String] = ["준비 · 잡기 불가", "개전 · 잡기 가능", "과열 · 이동 +1", "광기 · 이동 +2", "대붕괴 · 이동 +3"]
const COLORS: Array[Color] = [Color("3AA675"), Color("E89B1E"), Color("E86A17"), Color("D92B4B"), Color("7C3AED")]
## 배지 바탕 (연한 단계 색).
const TINTS: Array[Color] = [Color("e3f6ec"), Color("fdf0d6"), Color("fde6d6"), Color("fbe0e6"), Color("ece3fd")]

## 초반 보호 스위치. 규칙 단위 테스트(옛 일정 draft_start = 1)는 자연히 꺼지고, 순수 잡기 검사는 false로 격리할 수 있다.
static var early_peace_enabled: bool = true


## 초반 보호 구간인가 (첫 증강 라운드 전).
static func early_peace(round_number: int) -> bool:
	return early_peace_enabled and round_number < GameEnums.draft_start


## 이 판에서 이동 중 처치가 막히는가.
static func blocks_move_capture(state: GameState) -> bool:
	return state != null and early_peace(state.round_number)


## 이 라운드의 단계 (0~4).
static func phase(round_number: int) -> int:
	if round_number < GameEnums.draft_start:
		return Phase.PREP
	return Phase.OPEN + TempoUp.level(round_number)


## 단계가 시작되는 라운드 (없는 단계 = 스피드전의 개전 단독 구간이면 과열과 같은 라운드).
static func start_round(stage: int) -> int:
	match stage:
		Phase.PREP:
			return 1
		Phase.OPEN:
			return GameEnums.draft_start
	var index: int = clampi(stage - Phase.HEAT, 0, TempoUp.stage_rounds.size() - 1)
	return maxi(TempoUp.stage_rounds[index], GameEnums.draft_start)


## 이 라운드에서 새로 시작하는 단계들 (전환 태그·배너용). 스피드전 4라운드는 [개전, 과열].
static func starts_at(round_number: int) -> Array[int]:
	var result: Array[int] = []
	for stage: int in range(Phase.OPEN, Phase.COLLAPSE + 1):
		if start_round(stage) == round_number:
			result.append(stage)
	return result


## 라운드 칩 전환 태그 글자 ("개전" / "과열" / 스피드전 4라운드 "개전·과열"). 없으면 "".
static func tag_text(round_number: int) -> String:
	var names: Array[String] = []
	for stage: int in starts_at(round_number):
		names.append(NAMES[stage])
	return "·".join(names)


## 5단계 전체 일정 (툴팁·도감) "4~7R 개전 · 잡기 가능".
static func schedule_lines() -> Array[String]:
	var lines: Array[String] = []
	for row: Array in schedule():
		lines.append("%s %s" % row)
	return lines


## 5단계 전체 일정 [[라운드 구간, 단계 라벨], ...] (라벨은 번역 키 그대로).
static func schedule() -> Array:
	var rows: Array = []
	for stage: int in range(Phase.PREP, Phase.COLLAPSE + 1):
		var first: int = start_round(stage)
		var next_first: int = -1
		for later: int in range(stage + 1, Phase.COLLAPSE + 1):
			if start_round(later) > first:
				next_first = start_round(later)
				break
		if stage == Phase.OPEN and start_round(Phase.HEAT) == first:
			continue  # 스피드전: 개전 단독 구간이 없다 (과열과 함께 시작)
		var span: String = "%dR~" % first if next_first < 0 else ("%dR" % first if next_first - 1 == first else "%d~%dR" % [first, next_first - 1])
		var label: String = LABELS[stage]
		if stage == Phase.HEAT and start_round(Phase.OPEN) == first:
			label = "개전·과열 · 이동 +1"  # 스피드전: 4라운드에 개전과 과열이 함께 시작
		rows.append([span, label])
	return rows
