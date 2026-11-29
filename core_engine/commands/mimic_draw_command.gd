# File: res://core_engine/commands/mimic_draw_command.gd
# Class: class_name MimicDrawCommand
# Role: ACT_28 변신!이 따라 할 카드가 없을 때: 카드 2장 획득
class_name MimicDrawCommand
extends GameCommand


func _init(acting_player: int = -1) -> void:
	super()
	sender_id = acting_player
	command_name = "MimicDraw"


func can_execute(_ctx: RuleContext) -> bool:
	return state != null


func _run() -> void:
	for _i: int in CardMimic.FALLBACK_DRAW:
		state.draw_card(sender_id)
