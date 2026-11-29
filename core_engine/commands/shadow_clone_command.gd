# File: res://core_engine/commands/shadow_clone_command.gd
# Class: class_name ShadowCloneCommand
# Role: ACT_32 그림자 분신술 - 이번 차례 굴림을 나눌 수 있게 표시한다 (나누기는 TurnManager가 말 고르기에서 split으로 받는다)
class_name ShadowCloneCommand
extends GameCommand


func _init(acting_player: int = -1) -> void:
	super()
	sender_id = acting_player
	command_name = "ShadowClone"


func can_execute(_ctx: RuleContext) -> bool:
	return state != null


func _run() -> void:
	state.shadow_clone[sender_id] = true
