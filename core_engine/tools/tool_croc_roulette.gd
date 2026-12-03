# File: res://core_engine/tools/tool_croc_roulette.gd
# Class: class_name ToolCrocRoulette
# Role: 악어 룰렛 (1.4.0, V1_4 3절 2 · 9.2 · 10.2 B1·B3) - 입을 벌린 악어의 아랫니 8개 중 1개가 함정 이빨.
#       누를 때마다 가속 누적 +2 → +3 → +3 → +4 (누적 2·5·8·12, 최대 4회). [멈추기]로 확정, 함정 이빨이면 턱이 닫혀 0칸 + 턴 종료.
#       함정 이빨은 굴림 시작에 8개 중 1개로 정하고(락스텝 상태), 플레이어가 실제로 고른 이빨로 판정한다 (고르지 않으면 정해진 순서).
#       3회 정지 EV 8×5/8 = 5.00 · 4회 풀도박 EV 12×4/8 = 6.00.
class_name ToolCrocRoulette
extends BaseJudgmentTool

const TEETH: int = 8
const GAINS: Array[int] = [2, 3, 3, 4]
const MAX_PRESSES: int = 4

var _armed: bool = false
var _trap: int = 0
## 누른 이빨 번호 (누른 순서대로).
var pressed: Array[int] = []
var accumulated: int = 0
var _order: Array[int] = []
var _preferred: int = -1


func _init() -> void:
	tool_id = &"DICE_CROC"
	display_name = "악어 룰렛"


## 다음에 누를 이빨 (화면에서 고른 이빨). 이미 누른 이빨이나 범위 밖이면 무시한다.
func prefer_tooth(tooth: int) -> void:
	_preferred = tooth


func has_pending_state() -> bool:
	return _armed and accumulated > 0


## 함정 이빨과 기본으로 누를 순서를 정한다 (재현 가능한 판정·시험용).
func arm(trap: int, order: Array[int] = []) -> void:
	_trap = clampi(trap, 0, TEETH - 1)
	pressed.clear()
	accumulated = 0
	_order = order.duplicate()
	if _order.size() != TEETH:
		_order.clear()
		for index: int in TEETH:
			_order.append(index)
	_armed = true


func trap_tooth() -> int:
	return _trap


## 이빨 하나를 누른다.
func roll(rng: RandomNumberGenerator) -> RollResult:
	if not _armed:
		arm(rng.randi_range(0, TEETH - 1), sample_distinct(rng, TEETH, TEETH))
	var tooth: int = -1
	if _preferred >= 0 and _preferred < TEETH and not pressed.has(_preferred):
		tooth = _preferred
	else:
		for candidate: int in _order:
			if not pressed.has(candidate):
				tooth = candidate
				break
	_preferred = -1
	pressed.append(tooth)
	if tooth == _trap:
		var lost: int = accumulated
		var teeth: Array[int] = pressed.duplicate()
		_reset()
		var bitten: RollResult = RollResult.make(tool_id, 0, {"bitten": true, "lost": lost, "teeth": teeth, "presses": teeth.size()})
		bitten.ends_turn = true
		return bitten
	accumulated += GAINS[pressed.size() - 1]
	if pressed.size() >= MAX_PRESSES:
		return _commit(false)
	var pending: RollResult = RollResult.make(tool_id, accumulated, {"bitten": false, "accumulated": accumulated, "teeth": pressed.duplicate(), "presses": pressed.size()})
	pending.can_continue = true
	return pending


## UX-07: 지금 시간이 다 되면 확정될 칸수 (cash_out과 같은 값, 상태는 그대로).
func pending_steps() -> int:
	return accumulated if has_pending_state() else -1


func cash_out() -> RollResult:
	if not has_pending_state():
		return null
	return _commit(true)


func _commit(voluntary: bool) -> RollResult:
	var total: int = accumulated
	var teeth: Array[int] = pressed.duplicate()
	_reset()
	return RollResult.make(tool_id, total, {"bitten": false, "accumulated": total, "teeth": teeth, "presses": teeth.size(), "voluntary": voluntary, "full": teeth.size() >= MAX_PRESSES})


func _reset() -> void:
	_armed = false
	pressed.clear()
	accumulated = 0


static func caption(details: Dictionary, steps: int, can_continue: bool = false) -> String:
	if bool(details.get("bitten", false)):
		return "콰직! 함정 이빨! 누적 %d칸 사라짐, 턴 종료" % int(details.get("lost", 0))
	if bool(details.get("full", false)):
		return "이빨 4개 모두 무사! %d칸 확정" % steps
	if can_continue:
		return "딸깍! 이빨 %d개 · 누적 %d칸" % [int(details.get("presses", 0)), steps]
	return "멈추고 %d칸 이동 확정" % steps
