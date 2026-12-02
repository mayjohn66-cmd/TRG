# File: res://core_engine/board/trap_mimic.gd
# Class: class_name TrapMimic
# Role: TRP_12 미믹 상자 (1.4.0 M6, V1_4 6.2 · 10.8 M1~M3) - 상대 화면에는 보급 상자로 위장한다 (함정 공개 설정에서도).
#       상대 말이 어떤 이동으로든 딱 멈추면(지나가면 안전) 덩어리째 출발선으로 사출하고 설치자는 카드 1장을 얻는다 (손패 상한 준수).
#       함정 방어·1회 보호막으로 막으면 설치자 카드도 없다 (공격 기록 effects "reward"로 되돌린다). 설치자 자신의 말은 안전, 1회 발동 후 사라진다
class_name TrapMimic
extends TileAttachment

const ID: String = "TRP_12"


func _init(owner: int = -1) -> void:
	attachment_id = ID
	owner_id = owner


func on_step_trigger(victim: BoardEntity, ctx: RuleContext) -> bool:
	var pawn: PlayerPawn = victim as PlayerPawn
	if pawn == null or ctx.state == null or pawn.owner_id == owner_id or not bool(ctx.metadata.get("is_landing", false)):
		return false
	var state: GameState = ctx.state
	ctx.metadata["cutscene_id"] = &"trap_mimic"
	duration_turns = 0
	state.note_ejection_cause(pawn, &"TRP_12")
	state.send_to_start(pawn, owner_id)
	if not pawn.has_left_start:
		var card_id: StringName = state.draw_card(owner_id)
		if card_id != &"":
			var entry: Dictionary = state.record_hit(pawn)
			if not entry.is_empty():
				(entry["effects"] as Dictionary)["reward"] = String(card_id)  # 방어하면 설치자 손패에서 회수
	return true
