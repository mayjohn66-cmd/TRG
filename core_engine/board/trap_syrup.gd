# File: res://core_engine/board/trap_syrup.gd
# Class: class_name TrapSyrup
# Role: TRP_SYRUP 끈적 시럽 (1.4.0 미니 도넛, V1_4 10.3 C4) - 설탕 코팅이 깨진 칸에 저절로 남는 공개 함정.
#       상대 말이 지나가거나 멈추면 그 칸에서 강제로 멈춘다. 주인(도넛 주인)의 말은 면역, 1회 발동 후 사라지고 설치자의 턴 2번(2라운드) 뒤 마른다
class_name TrapSyrup
extends TileAttachment

const LIFETIME_TURNS: int = 2


func _init(owner: int = -1) -> void:
	attachment_id = "TRP_SYRUP"
	owner_id = owner
	is_hidden_trap = false
	always_revealed = true
	duration_turns = LIFETIME_TURNS


func on_step_trigger(victim: BoardEntity, ctx: RuleContext) -> bool:
	var pawn: PlayerPawn = victim as PlayerPawn
	if pawn == null or ctx.state == null or pawn.owner_id == owner_id:
		return false
	ctx.metadata["cutscene_id"] = &"trap_syrup"
	duration_turns = 0
	return true
