# File: res://core_engine/tools/tool_fukubiki.gd
# Class: class_name ToolFukubiki
# Role: 후쿠비키 추첨기 (1.4.0, V1_4 3절 14 · 9.2) - 손잡이를 돌리면 팔각통에서 색 구슬 하나가 하단 배출구로 굴러 나온다. 0칸 없음 (최소 2칸).
#       10분할: 흰(4/10) 2칸 · 파랑(3/10) 5칸 · 빨강(1/10) 7칸 · 금(1/10) 9칸 · ★무지개 특등(1/10) 11칸 + 한 번 더.
#       1회 EV 50/10 = 5.00, 한 번 더 포함 5.56.
class_name ToolFukubiki
extends BaseJudgmentTool

## [구슬 id, 칸수, 10분할 중 몫, 한 번 더]
const BALLS: Array = [
	[&"white", 2, 4, false],
	[&"blue", 5, 3, false],
	[&"red", 7, 1, false],
	[&"gold", 9, 1, false],
	[&"rainbow", 11, 1, true],
]
const SLICES: int = 10
const BALL_NAMES: Dictionary = {&"white": "흰 구슬", &"blue": "파랑 구슬", &"red": "빨강 구슬", &"gold": "금 구슬", &"rainbow": "무지개 특등"}


func _init() -> void:
	tool_id = &"DICE_FUKUBIKI"
	display_name = "후쿠비키 추첨기"


func roll(rng: RandomNumberGenerator) -> RollResult:
	var pick: int = rng.randi_range(1, SLICES)
	var acc: int = 0
	for ball: Array in BALLS:
		acc += int(ball[2])
		if pick <= acc:
			return of_ball(ball[0])
	return of_ball(&"white")


static func of_ball(ball_id: StringName) -> RollResult:
	for ball: Array in BALLS:
		if ball[0] == ball_id:
			var result: RollResult = RollResult.make(&"DICE_FUKUBIKI", int(ball[1]), {"ball": ball_id, "jackpot": bool(ball[3])})
			result.reroll = bool(ball[3])
			return result
	return of_ball(&"white")


static func caption(details: Dictionary, steps: int) -> String:
	var ball: StringName = StringName(str(details.get("ball", "white")))
	if bool(details.get("jackpot", false)):
		return "★무지개 특등! %d칸 + 한 번 더!" % steps
	return "%s → %d칸" % [str(BALL_NAMES.get(ball, "구슬")), steps]
