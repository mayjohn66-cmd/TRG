# File: res://core_engine/commands/rollback_burn_command.gd
# Class: class_name RollbackBurnCommand
# Role: ACT_31 서버 롤백 실행 - 대상의 손패 1장을 덱 맨 밑으로 보낸다. 공격 기록(effects.burned)을 남겨 공격 방어가 되돌릴 수 있다
class_name RollbackBurnCommand
extends GameCommand

var target_player: int = -1
var card_index: int = -1
## 실행 결과 (로그·화면): 태운 카드
var burned: StringName = &""


func _init(acting_player: int = -1, target: int = -1, index: int = -1) -> void:
	super()
	sender_id = acting_player
	target_player = target
	card_index = index
	command_name = "ServerRollback"


func can_execute(_ctx: RuleContext) -> bool:
	return state != null and CardRollback.targets(state, sender_id).has(target_player)


func _run() -> void:
	var hand: Array = state.hands[target_player]
	var index: int = card_index if card_index >= 0 and card_index < hand.size() else CardRollback.preferred_index(state, target_player)
	burned = hand[index]
	hand.remove_at(index)
	state.card_deck.push_front(burned)  # 덱 맨 밑 (뽑기는 pop_back)
	state.record_effect(target_player, "burned", burned)
	state.card_rolled_back.emit(sender_id, target_player, burned)
