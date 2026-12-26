# File: res://core_engine/board/trap_tack.gd
# Class: class_name TrapTack
# Role: TRP_TACK 미니 압정 (1.5.0 문방구 압정, V1_5 4.1절) - 압정이 떠난 칸에 저절로 남는 공개 함정.
#       상대 말이 지나가거나 멈추면 그 칸에서 강제로 멈춘다. 주인의 말은 면역, 1회 발동 후 사라지고 주인의 다음 차례에 걷힌다.
#       무한의 함정(LAW_03) 개수에는 세지 않는다 (law_exempt)
class_name TrapTack
extends TileAttachment

const LIFETIME_TURNS: int = 1


func _init(owner: int = -1) -> void:
	attachment_id = "TRP_TACK"
	owner_id = owner
	is_hidden_trap = false
	always_revealed = true
	duration_turns = LIFETIME_TURNS
	law_exempt = true


func on_step_trigger(victim: BoardEntity, ctx: RuleContext) -> bool:
	var pawn: PlayerPawn = victim as PlayerPawn
	if pawn == null or ctx.state == null or pawn.owner_id == owner_id:
		return false
	ctx.metadata["cutscene_id"] = &"trap_tack"
	duration_turns = 0
	return true
