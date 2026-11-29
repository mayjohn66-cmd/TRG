# File: res://core_engine/board/trap_reverse.gd
# Class: class_name TrapReverse
# Role: TRP_11 역주행 표지판 (1.4.0, V1_4 6절 · 10.4 D3) - 굴림 이동으로 지나가던 상대 말의 남은 이동을 그 자리에서 뒤로 반전한다.
#       남은 칸수만큼 뒤로 가고(1번 칸 하한), 뒤로 가며 밟는 함정·도착 칸 잡기는 평소처럼 판정한다. 역이동 중 다른 표지판은 다시 뒤집지 않는다. 1회 발동 후 사라진다
class_name TrapReverse
extends TileAttachment


func _init(owner: int = -1) -> void:
	attachment_id = "TRP_11"
	owner_id = owner


func on_step_trigger(victim: BoardEntity, ctx: RuleContext) -> bool:
	var pawn: PlayerPawn = victim as PlayerPawn
	if pawn == null or ctx.state == null or pawn.owner_id == owner_id or bool(ctx.metadata.get("is_landing", false)):
		return false  # 도착 칸이면 뒤집을 남은 이동이 없다
	if ctx.charge_depth != 0 or bool(ctx.metadata.get("reversed", false)) or not ctx.metadata.has("planned_steps"):
		return false  # 굴림 이동으로 지나갈 때만 (추가 이동·역이동 중에는 발동하지 않는다)
	var left: int = int(ctx.metadata["planned_steps"]) - ctx.path_nodes.size()
	if left <= 0:
		return false
	ctx.metadata["reverse_left"] = left
	ctx.metadata["cutscene_id"] = &"trap_reverse"
	duration_turns = 0
	return true
