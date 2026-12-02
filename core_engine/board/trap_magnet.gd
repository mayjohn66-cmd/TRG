# File: res://core_engine/board/trap_magnet.gd
# Class: class_name TrapMagnet
# Role: TRP_13 전기자석파 (1.4.0 M6, V1_4 6.2 · 10.8 M4) - 상대 말이 지나가거나 멈추면 그 칸에 강제로 멈춰 세우고,
#       그 상대의 다음 굴림 눈금을 -2칸 한다 (방해령 메죵의 state.roll_penalty와 합산, 적용 때 최소 1칸). 1회 발동 후 사라진다
class_name TrapMagnet
extends TileAttachment

const ID: String = "TRP_13"
const PENALTY: int = 2


func _init(owner: int = -1) -> void:
	attachment_id = ID
	owner_id = owner


func on_step_trigger(victim: BoardEntity, ctx: RuleContext) -> bool:
	var pawn: PlayerPawn = victim as PlayerPawn
	if pawn == null or ctx.state == null or pawn.owner_id == owner_id:
		return false
	var state: GameState = ctx.state
	ctx.metadata["cutscene_id"] = &"trap_magnet"
	duration_turns = 0
	var previous: int = int(state.roll_penalty.get(pawn.owner_id, 0))
	state.record_effect(pawn.owner_id, "roll_penalty", previous)
	state.roll_penalty[pawn.owner_id] = previous + CardRegistry.param(&"TRP_13", PENALTY)
	state.roll_penalty_set.emit(pawn.owner_id, int(state.roll_penalty[pawn.owner_id]))
	return true
