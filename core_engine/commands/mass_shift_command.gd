# File: res://core_engine/commands/mass_shift_command.gd
# Class: class_name MassShiftCommand
# Role: 단체 이동 카드(ACT_29 OMR 밀려 쓰기 · ACT_34 옥상으로 따라와!) 실행 - 옮기기까지만 하고, 겹친 칸 정산은 방어가 끝난 뒤 TurnManager가 부른다 (MassShift.settle).
class_name MassShiftCommand
extends GameCommand

var kind: StringName = &""
## OMR: 방향(±1) / 옥상: 코너 칸.
var spot: int = 0


func _init(acting_player: int = -1, shift_kind: StringName = &"", shift_spot: int = 0) -> void:
	super()
	sender_id = acting_player
	kind = shift_kind
	spot = shift_spot
	command_name = "MassShift"


func can_execute(_ctx: RuleContext) -> bool:
	if state == null or not state.mass_pending.is_empty():
		return false
	if kind == MassShift.ROOFTOP:
		return CardRooftop.is_target_tile(state, spot)
	return absi(spot) == 1 and not MassShift.track_leaders(state).is_empty()


func _run() -> void:
	MassShift.move(state, kind, sender_id, spot)
