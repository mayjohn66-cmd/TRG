# File: res://core_engine/commands/snack_skill_command.gd
# Class: class_name SnackSkillCommand
# Role: 1.4.0 간식 기물 필살기 4종 실행 (V1_4 4절 · 10.3 C2·C7). 굴림은 그대로 남는다. 스냅샷으로 undo 가능.
#       jelly_snack 말랑 간식: 뒤로 1칸 (도착 칸 미판정) + 카드 2장 / sugar_recoat 설탕 재코팅 / pudding_rush 즉시 완성 /
#       macaron_call 마카롱 합류: 대기 말 1개를 바로 뒤 1칸(최소 1번)에 출격시키고 그 칸을 평소처럼 판정한다
class_name SnackSkillCommand
extends GameCommand

const SNACK_DRAW: int = 2

var pawn_id: int = -1
var partner_id: int = -1
var skill: StringName = &""
## 실행 결과 (UI·로그가 읽는다)
var landing_tile: int = -1
var drawn: Array[StringName] = []
var report: MoveReport = null


func _init(acting_player: int = -1, snack_pawn_id: int = -1, skill_id: StringName = &"", partner_pawn_id: int = -1) -> void:
	super()
	sender_id = acting_player
	pawn_id = snack_pawn_id
	skill = skill_id
	partner_id = partner_pawn_id
	command_name = "SnackSkill"


func can_execute(_ctx: RuleContext) -> bool:
	if state == null:
		return false
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null or pawn.owner_id != sender_id or PawnCatalog.skill_of(pawn.sub_type()) != skill or not PawnSkills.is_ready(pawn):
		return false
	if skill == &"macaron_call":
		var partner: PlayerPawn = state.get_pawn(partner_id)
		return partner != null and PawnSkills.drop_partners(state, pawn).has(partner)
	return true


func _run() -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	pawn.skill_used = true
	match skill:
		&"jelly_snack":
			landing_tile = PawnSkills.snack_back_tile(state, pawn)
			state.teleport_stack(pawn, landing_tile)  # 순수 위치 이동: 도착 칸 효과·함정·잡기는 판정하지 않는다 (C2)
			for _i: int in SNACK_DRAW:
				var card: StringName = state.draw_card_from_pawn(pawn.owner_id, pawn.entity_id)
				if card != &"":
					drawn.append(card)
		&"sugar_recoat":
			pawn.sugar_coat = true
		&"pudding_rush":
			pawn.pudding_awake = true
		&"macaron_call":
			var partner: PlayerPawn = state.get_pawn(partner_id)
			landing_tile = PawnSkills.snack_back_tile(state, pawn)
			partner.has_left_start = true
			SnackPawns.on_sortie(state, partner)
			var ctx := RuleContext.new()
			ctx.state = state
			ctx.actor_id = sender_id
			ctx.pawn = partner
			report = MoveReport.new()
			report.pawn_id = partner.entity_id
			MoveExecutor.teleport_to(state, partner, ctx, report, landing_tile)  # 적이 있으면 잡기, 함정이 있으면 발동 (C7)
