# File: res://core_engine/commands/v150_skill_command.gd
# Class: class_name V150SkillCommand
# Role: 1.5.0 M3 문방구·캠핑 필살기 8종 (HANDOFF-101 · V1_5 4절). 굴림은 그대로 남는다. 스냅샷으로 undo 가능.
#       erase_cover 앞 1~2칸 적을 덮어 처치 / ddakji_slam 앞 1칸 적 사출(1회 보호막 무시) / polarity_flip 앞뒤 2칸 적을 바깥으로 2칸 /
#       paper_pin 고른 적의 다음 이동 -3칸 / campfire_leap +4칸 도약 / acorn_throw 앞 3칸 적 뒤로 2칸 /
#       camp_call 대기 말을 내 칸으로 불러 업기 / boomerang_orbit 앞 3칸 적 사출(나는 제자리)
class_name V150SkillCommand
extends GameCommand

const SKILLS: Array[StringName] = [&"erase_cover", &"ddakji_slam", &"polarity_flip", &"paper_pin", &"campfire_leap", &"acorn_throw", &"camp_call", &"boomerang_orbit"]
## 말 하나를 골라 쓰는 필살기 (후보가 여럿이면 화면이 고르게 한다. 고르지 않으면 첫 후보).
const TARGETED: Array[StringName] = [&"erase_cover", &"ddakji_slam", &"paper_pin", &"acorn_throw", &"camp_call", &"boomerang_orbit"]

var pawn_id: int = -1
var skill: StringName = &""
var target_id: int = -1
## 실행 결과 (UI·로그)
var landing_tile: int = -1
var victims: Array[int] = []
var pushed: Array[int] = []
var report: MoveReport = null


func _init(acting_player: int = -1, actor_pawn_id: int = -1, skill_id: StringName = &"", target_pawn_id: int = -1) -> void:
	super()
	sender_id = acting_player
	pawn_id = actor_pawn_id
	skill = skill_id
	target_id = target_pawn_id
	command_name = "V150Skill"


## 고를 수 있는 말들 (첫 번째가 기본 대상).
static func targets(state: GameState, pawn: PlayerPawn, skill_id: StringName) -> Array[PlayerPawn]:
	var none: Array[PlayerPawn] = []
	match skill_id:
		&"erase_cover": return StationeryPawns.enemies_ahead(state, pawn, StationeryPawns.COVER_REACH) if StationeryPawns.strike_allowed(state, pawn) else none
		&"ddakji_slam": return StationeryPawns.enemies_ahead(state, pawn, 1) if StationeryPawns.strike_allowed(state, pawn) else none
		&"boomerang_orbit": return StationeryPawns.enemies_ahead(state, pawn, CampingPawns.BOOMERANG_REACH) if StationeryPawns.strike_allowed(state, pawn) else none
		&"acorn_throw": return StationeryPawns.enemies_ahead(state, pawn, CampingPawns.ACORN_REACH)
		&"paper_pin": return StationeryPawns.pin_targets(state, pawn)
		&"camp_call": return PawnSkills.drop_partners(state, pawn)
	return none


static func available(state: GameState, pawn: PlayerPawn, skill_id: StringName) -> bool:
	match skill_id:
		&"polarity_flip": return not StationeryPawns.polarity_moves(state, pawn).is_empty()
		&"campfire_leap": return CampingPawns.leap_tile(state, pawn) != -1
	return not targets(state, pawn, skill_id).is_empty()


func can_execute(_ctx: RuleContext) -> bool:
	if state == null:
		return false
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null or pawn.owner_id != sender_id or PawnCatalog.skill_of(pawn.sub_type()) != skill or not PawnSkills.is_ready(pawn) or not available(state, pawn, skill):
		return false
	if TARGETED.has(skill):
		var candidates: Array[PlayerPawn] = targets(state, pawn, skill)
		if target_id == -1:
			target_id = candidates[0].entity_id
		return candidates.has(state.get_pawn(target_id))
	return true


func _run() -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	var target: PlayerPawn = state.get_pawn(target_id) if TARGETED.has(skill) else null
	pawn.skill_used = true
	match skill:
		&"erase_cover":
			landing_tile = target.current_tile_idx
			_leap_to(pawn, landing_tile)  # 가는 길의 함정은 건너뛰고 도착 칸에서 함정·잡기를 평소처럼 판정한다
			victims.assign(report.captured_pawn_ids)
		&"ddakji_slam":
			_eject(pawn, target, true)
		&"boomerang_orbit":
			_eject(pawn, target, false)
		&"polarity_flip":
			for move: Array in StationeryPawns.polarity_moves(state, pawn):
				var enemy: PlayerPawn = move[0]
				pushed.append(enemy.entity_id)
				StationeryPawns.shove(state, enemy, int(move[1]))
		&"paper_pin":
			StationeryPawns.slow(target, StationeryPawns.PIN_STEPS)
		&"campfire_leap":
			landing_tile = CampingPawns.leap_tile(state, pawn)
			_leap_to(pawn, landing_tile)
		&"acorn_throw":
			landing_tile = maxi(target.current_tile_idx - CampingPawns.ACORN_KNOCKBACK, 1)
			pushed.append(target.entity_id)
			StationeryPawns.shove(state, target, landing_tile)
		&"camp_call":
			landing_tile = pawn.current_tile_idx
			target.has_left_start = true
			target.revenge_boost = false
			SnackPawns.on_sortie(state, target)
			state.teleport_stack(target, landing_tile)
			state.stack_pawns(pawn, target)  # 이미 서 있는 칸이라 함정·상점은 다시 판정하지 않는다


func _leap_to(pawn: PlayerPawn, tile: int) -> void:
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = sender_id
	ctx.pawn = pawn
	ctx.metadata["skill"] = skill
	report = MoveReport.new()
	report.pawn_id = pawn.entity_id
	MoveExecutor.teleport_to(state, pawn, ctx, report, tile)


## 제자리에서 적 덩어리를 출발선으로 사출한다 (다른 처치 필살기와 같은 방어 규칙).
func _eject(pawn: PlayerPawn, target: PlayerPawn, ignore_shield: bool) -> void:
	state.begin_attack({"kind": &"capture", "attacker": pawn.owner_id, "attacker_pawn": pawn.entity_id, "tile": target.current_tile_idx})
	if ignore_shield:
		state.record_hit(target)  # 방어 카드로 되돌리면 벗겨진 보호막도 돌아온다
		StationeryPawns.strip_shields(state, target)
	if not state.break_shield(target):
		var members: Array[PlayerPawn] = target.stack_members()
		state.pawn_captured.emit(pawn.entity_id, target.entity_id)
		state.send_to_start(target, pawn.owner_id)
		for member: PlayerPawn in members:
			if not member.has_left_start:
				victims.append(member.entity_id)
	state.end_attack()
