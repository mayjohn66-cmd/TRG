# File: res://core_engine/cards/card_trick.gd
# Class: class_name CardTrick
# Role: ACT_30 트릭 (1.5.0, HANDOFF-101 M4) - [너프 발동] 상대 1명의 다음 차례 판정 도구를 무작위 다른 도구로 바꾼다 (그 차례가 끝나면 원래대로). ToolTrickCommand.
class_name CardTrick
extends BaseCard


func _init() -> void:
	card_id = &"ACT_30"
	display_name = "트릭"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func needs_target() -> bool:
	return true


func could_play(state: GameState, player_id: int) -> bool:
	return not ToolTrickCommand.targets(state, player_id).is_empty()


## params: {"target_player": int}
func can_play(state: GameState, player_id: int, params: Dictionary) -> bool:
	return ToolTrickCommand.targets(state, player_id).has(int(params.get("target_player", -1)))


func create_command(_state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return ToolTrickCommand.new(player_id, int(params.get("target_player", -1)))
