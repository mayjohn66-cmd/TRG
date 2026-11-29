# File: res://core_engine/tools/tool_karaoke.gd
# Class: class_name ToolKaraoke
# Role: 노래방 점수판 (1.4.0, V1_4 3절 13 · 9.2) - 마이크에 열창하면 7세그먼트 점수판이 점수를 매긴다. 0칸 없음 (최소 1칸).
#       8분할: 60점대 음치(1/8) 1칸 · 70점대(2/8) 3칸 · 80점대(2/8) 5칸 · 90~99점(2/8) 7칸 · ★100점 서비스 연장(1/8) 9칸 + 한 번 더.
#       1회 EV 40/8 = 5.00, 한 번 더 포함 5.71.
class_name ToolKaraoke
extends BaseJudgmentTool

## [칸수, 8분할 중 몫, 점수 하한, 점수 상한, 한 번 더]
const GRADES: Array = [
	[1, 1, 60, 69, false],
	[3, 2, 70, 79, false],
	[5, 2, 80, 89, false],
	[7, 2, 90, 99, false],
	[9, 1, 100, 100, true],
]
const SLICES: int = 8


func _init() -> void:
	tool_id = &"DICE_KARAOKE"
	display_name = "노래방 점수판"


func roll(rng: RandomNumberGenerator) -> RollResult:
	var pick: int = rng.randi_range(1, SLICES)
	var acc: int = 0
	for grade: Array in GRADES:
		acc += int(grade[1])
		if pick <= acc:
			return of_grade(grade, rng.randi_range(int(grade[2]), int(grade[3])))
	return of_grade(GRADES[0], 60)


static func of_grade(grade: Array, score: int) -> RollResult:
	var result: RollResult = RollResult.make(&"DICE_KARAOKE", int(grade[0]), {"score": score, "perfect": bool(grade[4])})
	result.reroll = bool(grade[4])
	return result


## 칸수로 결과를 만든다 (시험·연출 공용).
static func of_steps(steps: int) -> RollResult:
	for grade: Array in GRADES:
		if int(grade[0]) == steps:
			return of_grade(grade, int(grade[2]))
	return of_grade(GRADES[0], 60)


static func caption(details: Dictionary, steps: int) -> String:
	if bool(details.get("perfect", false)):
		return "★100점! 서비스 연장 %d칸 + 한 번 더!" % steps
	return "%d점 → %d칸" % [int(details.get("score", 0)), steps]
