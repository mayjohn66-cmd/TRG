# File: res://core_engine/cards/card_rooftop.gd
# Class: class_name CardRooftop
# Role: ACT_34 옥상으로 따라와! (1.5.0, HANDOFF-101 M4) - [공격 발동] 고른 코너 앞뒤 3칸 안의 모든 말(내 말 포함)을 그 코너로 소집한다. 겹치면 내 말 우선,
#       내 말이 없으면 코너에 가장 가까웠던 말이 남고 나머지 편은 출발선으로 사출. 자세한 규칙은 MassShift.
class_name CardRooftop
extends BaseCard


func _init() -> void:
	card_id = &"ACT_34"
	display_name = "옥상으로 따라와!"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func needs_tile() -> bool:
	return true


## 고를 수 있는 코너: 앞뒤 3칸 안에 트랙 위 말이 하나라도 있다.
static func is_target_tile(state: GameState, tile: int) -> bool:
	return BoardSpec.bonus_corner_tiles.has(tile) and not MassShift.rooftop_leaders(state, tile).is_empty()


func could_play(state: GameState, _player_id: int) -> bool:
	return BoardSpec.bonus_corner_tiles.any(func(tile: int) -> bool: return is_target_tile(state, tile))


## params: {"tile": 코너 칸}
func can_play(state: GameState, _player_id: int, params: Dictionary) -> bool:
	return is_target_tile(state, int(params.get("tile", -1)))


func create_command(_state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return MassShiftCommand.new(player_id, MassShift.ROOFTOP, int(params.get("tile", -1)))
