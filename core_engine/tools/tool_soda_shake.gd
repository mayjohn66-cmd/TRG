# File: res://core_engine/tools/tool_soda_shake.gd
# Class: class_name ToolSodaShake
# Role: 탄산캔 흔들어 따기 (1.4.0, V1_4 3절 7 · 9.2 · 10.2 B3·B4) - 기본 2칸에서 [흔들기]마다 +3칸 (최대 4회 = 14칸).
#       흔들 때마다 그 회차의 폭발 확률 10% / 20% / 35% / 50%, 터지면 0칸 + 턴 종료. [따기]로 확정 (흔들기 0회 바로 따기 = 2칸 허용).
#       4회째 흔들기에 성공하면 자동으로 따서 14칸. 2회 흔들고 따기 EV 8 × 0.9 × 0.8 = 5.76 (최적).
class_name ToolSodaShake
extends BaseJudgmentTool

const BASE_STEPS: int = 2
const STEPS_PER_SHAKE: int = 3
## 회차별 폭발 확률 (%).
const BURST_PERCENT: Array[int] = [10, 20, 35, 50]
const MAX_SHAKES: int = 4

var shakes: int = 0
var _shaking: bool = false
var _open_now: bool = false


func _init() -> void:
	tool_id = &"DICE_SODA"
	display_name = "탄산캔 흔들어 따기"


## 다음 굴림 행동을 [따기]로 (흔들지 않고 바로 따기, B4).
func prefer_open() -> void:
	_open_now = true


func accumulated() -> int:
	return BASE_STEPS + STEPS_PER_SHAKE * shakes


func has_pending_state() -> bool:
	return _shaking and shakes > 0


## 흔들기 한 번 (prefer_open이면 바로 따기).
func roll(rng: RandomNumberGenerator) -> RollResult:
	if _open_now:
		_open_now = false
		return _commit(true)
	_shaking = true
	var chance: int = BURST_PERCENT[mini(shakes, BURST_PERCENT.size() - 1)]
	if rng.randi_range(1, 100) <= chance:
		var lost: int = accumulated()
		var tries: int = shakes + 1
		_reset()
		var burst: RollResult = RollResult.make(tool_id, 0, {"burst": true, "lost": lost, "shakes": tries})
		burst.ends_turn = true
		return burst
	shakes += 1
	if shakes >= MAX_SHAKES:
		return _commit(false)
	var pending: RollResult = RollResult.make(tool_id, accumulated(), {"burst": false, "accumulated": accumulated(), "shakes": shakes})
	pending.can_continue = true
	return pending


## [따기]: 지금까지 흔든 만큼 확정.
## UX-07: 지금 시간이 다 되면 확정될 칸수 (cash_out과 같은 값, 상태는 그대로).
func pending_steps() -> int:
	return accumulated() if has_pending_state() else -1


func cash_out() -> RollResult:
	if not has_pending_state():
		return null
	return _commit(true)


## 흔들기 전 [따기] (시간 초과·컴퓨터도 같은 길): 기본 2칸.
func open_now() -> RollResult:
	return _commit(true)


func _commit(voluntary: bool) -> RollResult:
	var total: int = accumulated()
	var tries: int = shakes
	_reset()
	return RollResult.make(tool_id, total, {"burst": false, "accumulated": total, "shakes": tries, "voluntary": voluntary, "full": tries >= MAX_SHAKES})


func _reset() -> void:
	_shaking = false
	shakes = 0
	_open_now = false


static func caption(details: Dictionary, steps: int, can_continue: bool = false) -> String:
	if bool(details.get("burst", false)):
		return "펑! 캔이 터졌다! 누적 %d칸 사라짐, 턴 종료" % int(details.get("lost", 0))
	if bool(details.get("full", false)):
		return "4번 흔들어도 무사! %d칸 확정" % steps
	if can_continue:
		return "흔들흔들! %d번 · 누적 %d칸" % [int(details.get("shakes", 0)), steps]
	return "치익! %d칸 이동 확정" % steps
