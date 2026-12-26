# File: res://core_engine/cards/card_omr.gd
# Class: class_name CardOmr
# Role: ACT_29 OMR 밀려 쓰기 (1.5.0, HANDOFF-101 M4) - [공격 발동] 보드 위 모든 말(내 말 포함)을 앞 또는 뒤로 1칸 (방향은 낸 사람이 고른다). 자세한 규칙은 MassShift.
class_name CardOmr
extends BaseCard


func _init() -> void:
	card_id = &"ACT_29"
	display_name = "OMR 밀려 쓰기"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func could_play(state: GameState, _player_id: int) -> bool:
	return not MassShift.track_leaders(state).is_empty()


## params: {"direction": 1 앞 / -1 뒤}. 아무도 움직이지 않는 방향(모두 1번 칸에서 뒤로)은 낼 수 없다.
func can_play(state: GameState, _player_id: int, params: Dictionary) -> bool:
	var direction: int = int(params.get("direction", 0))
	return absi(direction) == 1 and not MassShift.plan(state, MassShift.OMR, direction).is_empty()


func create_command(_state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return MassShiftCommand.new(player_id, MassShift.OMR, int(params.get("direction", 1)))
