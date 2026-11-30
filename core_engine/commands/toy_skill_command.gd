# File: res://core_engine/commands/toy_skill_command.gd
# Class: class_name ToySkillCommand
# Role: 1.4.0 M5 미니 장난감 필살기 4종 (V1_4 4.4절 · 10.7절 G4·G6·G8·G11). 굴림은 그대로 남는다. 스냅샷으로 undo 가능.
#       domino_push 앞 1칸 덩어리를 3칸 밀기(공격 아님) / wall_bounce 앞 1~4칸 중 말 없는 가장 먼 칸으로 점프 /
#       full_spin 이번 차례 다음 굴림 +2 (그 굴림이 한 번 더면 카드 1장) / brick_join 가장 앞선 내 말의 바로 뒤 칸으로
class_name ToySkillCommand
extends GameCommand

var pawn_id: int = -1
var skill: StringName = &""
## 실행 결과 (UI·로그)
var target_id: int = -1
var landing_tile: int = -1
var report: MoveReport = null


func _init(acting_player: int = -1, toy_pawn_id: int = -1, skill_id: StringName = &"") -> void:
	super()
	sender_id = acting_player
	pawn_id = toy_pawn_id
	skill = skill_id
	command_name = "ToySkill"


static func available(state: GameState, pawn: PlayerPawn, skill_id: StringName) -> bool:
	match skill_id:
		&"domino_push": return ToyPawns.push_target(state, pawn) != null
		&"wall_bounce": return ToyPawns.bounce_tile(state, pawn) != -1
		&"brick_join": return ToyPawns.join_leader(state, pawn) != null
		&"full_spin": return pawn.full_spin_turn != state.turn_serial
	return false


func can_execute(_ctx: RuleContext) -> bool:
	if state == null:
		return false
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	return pawn != null and pawn.owner_id == sender_id and PawnCatalog.skill_of(pawn.sub_type()) == skill and PawnSkills.is_ready(pawn) and available(state, pawn, skill)


func _run() -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	pawn.skill_used = true
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = sender_id
	match skill:
		&"domino_push":
			var target: PlayerPawn = ToyPawns.push_target(state, pawn)
			target_id = target.entity_id
			report = MoveExecutor.forced_advance(state, target, ToyPawns.DOMINO_PUSH)  # 공격 아님, 도착 칸은 평소처럼 (G4)
		&"wall_bounce":
			landing_tile = ToyPawns.bounce_tile(state, pawn)
			ctx.pawn = pawn
			report = MoveReport.new()
			report.pawn_id = pawn.entity_id
			MoveExecutor.teleport_to(state, pawn, ctx, report, landing_tile)  # 중간 함정은 건너뛰고 도착 칸만 판정 (G6)
		&"full_spin":
			pawn.full_spin_turn = state.turn_serial
			pawn.spin_card_turn = state.turn_serial
		&"brick_join":
			var leader: PlayerPawn = ToyPawns.join_leader(state, pawn)
			target_id = leader.entity_id
			landing_tile = PawnSkills.snack_back_tile(state, leader)
			ctx.pawn = pawn
			report = MoveReport.new()
			report.pawn_id = pawn.entity_id
			if landing_tile != pawn.current_tile_idx:
				MoveExecutor.teleport_to(state, pawn, ctx, report, landing_tile)  # 잡기·함정 정상 판정 (G11)
