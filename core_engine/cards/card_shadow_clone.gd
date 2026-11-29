# File: res://core_engine/cards/card_shadow_clone.gd
# Class: class_name CardShadowClone
# Role: ACT_32 그림자 분신술 (1.4.0, V1_4 6절 · 026-⑤) - [버프 발동] 이번 굴림 결과를 내 말 2개에 나누어 움직일 수 있다 (각 최소 1칸).
#       눈금이 1칸 이하이거나 움직일 말이 1개뿐이면 일반 이동. 두 번째 말도 도착 칸·잡기·업기를 평소처럼 판정한다.
class_name CardShadowClone
extends BaseCard


func _init() -> void:
	card_id = &"ACT_32"
	display_name = "그림자 분신술"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func could_play(state: GameState, player_id: int) -> bool:
	return not bool(state.shadow_clone.get(player_id, false))


func can_play(state: GameState, player_id: int, _params: Dictionary) -> bool:
	return could_play(state, player_id)


func create_command(_state: GameState, player_id: int, _params: Dictionary) -> GameCommand:
	return ShadowCloneCommand.new(player_id)
