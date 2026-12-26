# File: res://core_engine/tools/tool_fishing.gd
# Class: class_name ToolFishing
# Role: 강태공 낚싯대 (1.5.0, V1_5 3.3) - 연못에 찌를 던져 걸린 것을 낚아 올린다. 0칸 없음 (최소 1칸).
#       100분율: 낡은 장화 15% 1칸 · 피라미 25% 3칸 · 통통한 붕어 30% 5칸 · 대형 잉어 20% 8칸 · ★전설의 황금 대어 10% 12칸 + 한 번 더.
#       1회 EV 5.20, 한 번 더 포함 5.78. 공용 파워 게이지 8번째 도구 (세기는 확률에 영향 없음, [풀 파워]만 +2칸).
class_name ToolFishing
extends BaseJudgmentTool

## [낚인 것 id, 칸수, 100분율 몫, 한 번 더]
const CATCHES: Array = [
	[&"boot", 1, 15, false],
	[&"minnow", 3, 25, false],
	[&"crucian", 5, 30, false],
	[&"carp", 8, 20, false],
	[&"golden", 12, 10, true],
]
const CATCH_NAMES: Dictionary = {&"boot": "낡은 장화", &"minnow": "피라미", &"crucian": "통통한 붕어", &"carp": "대형 잉어", &"golden": "전설의 황금 대어"}


func _init() -> void:
	tool_id = &"DICE_FISHING"
	display_name = "강태공 낚싯대"


func roll(rng: RandomNumberGenerator) -> RollResult:
	var pick: int = rng.randi_range(1, 100)
	var acc: int = 0
	for entry: Array in CATCHES:
		acc += int(entry[2])
		if pick <= acc:
			return of_catch(entry[0])
	return of_catch(&"boot")


## 낚인 것으로 결과를 만든다 (시험·연출 공용).
static func of_catch(catch_id: StringName) -> RollResult:
	for entry: Array in CATCHES:
		if entry[0] == catch_id:
			var result: RollResult = RollResult.make(&"DICE_FISHING", int(entry[1]), {"catch": catch_id, "golden": bool(entry[3])})
			result.reroll = bool(entry[3])
			return result
	return of_catch(&"boot")


static func caption(details: Dictionary, _steps: int) -> String:
	var catch_id: StringName = StringName(str(details.get("catch", "boot")))
	if bool(details.get("golden", false)):
		return "★황금 대어! 한 번 더!"
	return "%s 낚았다!" % str(CATCH_NAMES.get(catch_id, "낡은 장화"))
