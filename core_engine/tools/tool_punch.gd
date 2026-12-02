# File: res://core_engine/tools/tool_punch.gd
# Class: class_name ToolPunch
# Role: 오락실 펀치 머신 (1.4.0 M6, V1_4 3절 12 · 9.7 · 10.8 K1~K4) - 펀치백을 후려 000~999점 LED.
#       점수는 100% 순수 확률표(게이지 세기와 무관): ~299 2칸 20% · 300~599 4칸 35% · 600~799 6칸 25% · 800~949 8칸 15% · ★950~999 12칸 5%.
#       구간 안 점수는 균등 난수. 실패·한 번 더 없음 (최소 2칸), EV 5.10. 공용 파워 게이지 6번째 도구 ([풀 파워] 85%+ → +2칸은 TurnManager가 붙인다).
class_name ToolPunch
extends BaseJudgmentTool

## [칸수, 100분율 몫, 점수 하한, 점수 상한]
const GRADES: Array = [
	[2, 20, 0, 299],
	[4, 35, 300, 599],
	[6, 25, 600, 799],
	[8, 15, 800, 949],
	[12, 5, 950, 999],
]
const OVERLOAD: int = 950


func _init() -> void:
	tool_id = &"DICE_PUNCH"
	display_name = "오락실 펀치 머신"


func roll(rng: RandomNumberGenerator) -> RollResult:
	var pick: int = rng.randi_range(1, 100)
	var acc: int = 0
	for grade: Array in GRADES:
		acc += int(grade[1])
		if pick <= acc:
			return of_grade(grade, rng.randi_range(int(grade[2]), int(grade[3])))
	return of_grade(GRADES[0], 0)


static func of_grade(grade: Array, score: int) -> RollResult:
	return RollResult.make(&"DICE_PUNCH", int(grade[0]), {"score": score, "overload": score >= OVERLOAD})


## 칸수로 결과를 만든다 (시험·연출 공용).
static func of_steps(steps: int) -> RollResult:
	for grade: Array in GRADES:
		if int(grade[0]) == steps:
			return of_grade(grade, int(grade[2]))
	return of_grade(GRADES[0], 0)


static func caption(details: Dictionary, steps: int) -> String:
	if bool(details.get("overload", false)):
		return "★%03d점! 기계 과부하 %d칸!" % [int(details.get("score", 0)), steps]
	return "%03d점 → %d칸" % [int(details.get("score", 0)), steps]
