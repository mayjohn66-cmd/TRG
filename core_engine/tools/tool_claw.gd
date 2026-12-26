# File: res://core_engine/tools/tool_claw.gd
# Class: class_name ToolClaw
# Role: 인형뽑기 크레인 (1.5.0, V1_5 3.2) - 굴릴 때마다 인형 3종 중 하나를 직접 골라 뽑는다. 0칸·한 번 더 없음 (놓쳐도 1칸).
#       소형 90% → 3~4칸 (EV 3.25) · 중형 70% → 6~8칸 (EV 5.20) · 대형 황금 45% → 12칸 (EV 5.95). 실패는 모두 1칸.
#       고른 인형은 굴림 행동의 doll 값으로 온다. 고르지 않은 굴림(시간 초과·자동 진행)은 표준인 중형으로 뽑는다.
class_name ToolClaw
extends BaseJudgmentTool

const SMALL: int = 0
const MEDIUM: int = 1
const LARGE: int = 2
const DEFAULT_DOLL: int = MEDIUM
const MISS_STEPS: int = 1
## [인형 id, 성공 확률(%), 최소 칸, 최대 칸]
const DOLLS: Array = [
	[&"small", 90, 3, 4],
	[&"medium", 70, 6, 8],
	[&"large", 45, 12, 12],
]
const DOLL_NAMES: Array[String] = ["소형 인형", "중형 경품", "대형 황금 인형"]

var _doll: int = DEFAULT_DOLL


func _init() -> void:
	tool_id = &"DICE_CLAW"
	display_name = "인형뽑기 크레인"


## 이번에 뽑을 인형 (범위를 벗어나면 중형). 한 번 굴리면 다시 중형으로 돌아간다: 매번 새로 고른다.
func prefer_doll(doll: int) -> void:
	_doll = doll if doll >= 0 and doll < DOLLS.size() else DEFAULT_DOLL


func roll(rng: RandomNumberGenerator) -> RollResult:
	var doll: int = _doll
	_doll = DEFAULT_DOLL
	var entry: Array = DOLLS[doll]
	if rng.randi_range(1, 100) > int(entry[1]):
		return of_doll(doll, false)
	return of_doll(doll, true, rng.randi_range(int(entry[2]), int(entry[3])))


## 인형과 성공 여부로 결과를 만든다 (시험·연출 공용).
static func of_doll(doll: int, success: bool, steps: int = 0) -> RollResult:
	var entry: Array = DOLLS[clampi(doll, 0, DOLLS.size() - 1)]
	var value: int = clampi(steps, int(entry[2]), int(entry[3])) if success else MISS_STEPS
	return RollResult.make(&"DICE_CLAW", value, {"doll": clampi(doll, 0, DOLLS.size() - 1), "success": success, "gold_doll": success and doll == LARGE})


## 인형 하나의 기대 칸수.
static func expected(doll: int) -> float:
	var entry: Array = DOLLS[doll]
	var chance: float = float(entry[1]) / 100.0
	return chance * (float(entry[2]) + float(entry[3])) / 2.0 + (1.0 - chance) * MISS_STEPS


static func caption(details: Dictionary, _steps: int) -> String:
	if not bool(details.get("success", false)):
		return "앗, 놓쳤다!"
	if bool(details.get("gold_doll", false)):
		return "★대형 황금 인형 획득!"
	return "%s 획득!" % DOLL_NAMES[clampi(int(details.get("doll", 0)), 0, 2)]
