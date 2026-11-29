# File: res://core_engine/cards/card_rollback.gd
# Class: class_name CardRollback
# Role: ACT_31 서버 롤백 (1.4.0, V1_4 6절 · 10.4 D1) - [공격 발동] 상대 1명의 손패를 보고 고른 1장을 소각(덱 맨 밑으로).
#       대상 손패가 0장이면 쓸 수 없다. 손패는 쓴 사람 화면에만 보인다. 컴퓨터는 방어 카드부터 태운다. 공격 방어로 막을 수 있다.
class_name CardRollback
extends BaseCard


func _init() -> void:
	card_id = &"ACT_31"
	display_name = "서버 롤백"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func needs_target() -> bool:
	return true


static func targets(state: GameState, player_id: int) -> Array[int]:
	var result: Array[int] = []
	for other: int in StatusCardCommand.targets(state, player_id):
		if not (state.hands.get(other, []) as Array).is_empty():
			result.append(other)
	return result


## 컴퓨터(또는 고르지 않았을 때)가 태울 카드: 방어 카드 먼저, 없으면 맨 앞 카드 (D1).
static func preferred_index(state: GameState, target: int) -> int:
	var hand: Array = state.hands.get(target, [])
	for index: int in hand.size():
		var card: BaseCard = CardRegistry.get_card(hand[index])
		if card != null and card.category == GameEnums.CardCategory.COUNTER:
			return index
	return 0 if not hand.is_empty() else -1


func could_play(state: GameState, player_id: int) -> bool:
	return not targets(state, player_id).is_empty()


## params: {"target_player": int, "card_index": int (생략하면 preferred_index)}
func can_play(state: GameState, player_id: int, params: Dictionary) -> bool:
	var target: int = int(params.get("target_player", -1))
	if not targets(state, player_id).has(target):
		return false
	var index: int = int(params.get("card_index", -1))
	return index == -1 or (index >= 0 and index < (state.hands[target] as Array).size())


func create_command(_state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return RollbackBurnCommand.new(player_id, int(params.get("target_player", -1)), int(params.get("card_index", -1)))
