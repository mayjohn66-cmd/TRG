# File: res://core_engine/stationery_pawns.gd
# Class: class_name StationeryPawns
# Role: 1.5.0 M3 문방구 계열 4종(EVO_13, HANDOFF-101 · V1_5 4.1절) 규칙.
#       지우개 함정 지우기 +1칸 · 딱지 처치 +2칸과 손패 1장 공개 · 말굽 자석 아군 끌어오기 · 압정 미니 압정 + 필살기 대상 찾기.
#       다음 이동을 줄이는 견제(종이 고정 -3 · 부메랑 스침 -1)도 여기서 다룬다 (겹치면 큰 쪽만, 최소 1칸).
class_name StationeryPawns
extends RefCounted

const ERASE_BONUS: int = 1
const COVER_REACH: int = 2
const DDAKJI_CHARGE: int = 2
const MAGNET_REACH: int = 2
const MAGNET_PUSH: int = 2
const PIN_STEPS: int = 3


## 앞(+1..+reach) 칸에 선 출발한 적 대표 말들 (가까운 순서). 결승선과 당겨진 결승 구역은 보지 않는다.
static func enemies_ahead(state: GameState, pawn: PlayerPawn, reach: int) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for offset: int in range(1, reach + 1):
		result.append_array(enemies_at(state, pawn, pawn.current_tile_idx + offset))
	return result


static func enemies_at(state: GameState, pawn: PlayerPawn, tile: int) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	if tile < 1 or tile > last_safe_tile(state):
		return result
	for leader: PlayerPawn in state.leaders_at(tile):
		if leader.owner_id != pawn.owner_id and leader.has_left_start and not leader.is_finished:
			result.append(leader)
	return result


## 밀거나 도약해서 갈 수 있는 마지막 칸: 완주는 굴림 이동으로만 한다 (당겨진 결승 구역이면 그 앞 칸).
static func last_safe_tile(state: GameState) -> int:
	var zone: int = TempoUp.zone_start_for(state)
	return (zone if zone > 0 else BoardSpec.tile_count) - 1


## 적을 출발선으로 보내는 필살기를 지금 쓸 수 있는가 (1~3라운드 초반 보호 · 평화주의자면 불가).
static func strike_allowed(state: GameState, pawn: PlayerPawn) -> bool:
	return not MatchPhase.blocks_move_capture(state) and not SuperStatus.pacifist_active(state, pawn.owner_id)


## 극성 반전이 밀 말들과 도착 칸 [[말, 칸], ...]: 앞은 앞으로, 뒤는 뒤로 2칸 (1번 ~ 결승선 앞 칸).
static func polarity_moves(state: GameState, magnet: PlayerPawn) -> Array:
	var moves: Array = []
	for offset: int in range(-MAGNET_REACH, MAGNET_REACH + 1):
		if offset == 0:
			continue
		var tile: int = magnet.current_tile_idx + offset
		for enemy: PlayerPawn in enemies_at(state, magnet, tile):
			moves.append([enemy, clampi(tile + signi(offset) * MAGNET_PUSH, 1, last_safe_tile(state))])
	return moves


## 종이 고정 대상: 보드 위의 모든 적 대표 말 (결승선에 가까운 순서).
static func pin_targets(state: GameState, pawn: PlayerPawn) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for enemy: PlayerPawn in state.pawns:
		if enemy.owner_id != pawn.owner_id and enemy.has_left_start and not enemy.is_finished and enemy.carrier == null:
			result.append(enemy)
	result.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool:
		var left: int = state.pawn_progress_distance(a)
		var right: int = state.pawn_progress_distance(b)
		return left < right if left != right else a.entity_id < b.entity_id)
	return result


## 말을 칸으로 밀어 놓는다: 도착 칸의 함정만 판정하고, 상점·워프·잡기·업기·완주는 일어나지 않는다 (결투 후퇴와 같은 규칙).
static func shove(state: GameState, pawn: PlayerPawn, tile: int) -> void:
	if tile == pawn.current_tile_idx:
		return
	state.teleport_stack(pawn, tile)
	MoveExecutor.resolve_forced_arrival(state, pawn)


## 말굽 자석: 이동이 끝난 칸 바로 뒤 1칸의 내 말을 끌어올 수 있으면 그 말 (없으면 null).
static func magnet_partner(state: GameState, magnet: PlayerPawn) -> PlayerPawn:
	var back: int = magnet.current_tile_idx - 1
	if magnet.sub_type() != GameEnums.PawnSubType.STATION_MAGNET or back < 1:
		return null
	for ally: PlayerPawn in state.leaders_at(back):
		if ally != magnet and ally.owner_id == magnet.owner_id and ally.has_left_start and not ally.is_imprisoned and magnet.can_stack_with(ally):
			return ally
	return null


## 압정: 떠난 출발 칸에 미니 압정을 남긴다 (출발선·특수 칸·이미 함정이 있는 칸에는 남기지 않는다).
static func leave_tack(state: GameState, pawn: PlayerPawn, tile: int) -> void:
	if tile < 1 or tile == pawn.current_tile_idx or BoardSpec.is_special_tile(tile) or state.board.get_tile(tile).has_trap():
		return
	state.place_attachment(tile, TrapTack.new(pawn.owner_id))


## 딱지: 피해자의 손패 1장을 모두에게 공개한다 (손패가 없거나 공용 손패면 공개하지 않는다).
static func peek_card(state: GameState, by_player: int, victim: int) -> StringName:
	var hand: Array = state.hands.get(victim, [])
	if hand.is_empty() or SharedHand.active(state):
		return &""
	var card_id: StringName = hand[state.rng.randi_range(0, hand.size() - 1)]
	state.card_peeked.emit(by_player, victim, card_id)
	return card_id


## 풀스윙 딱지치기: 1회성 보호막을 모두 벗긴다 (막은 것으로 세지 않는다). 상시 면역(평화주의자·기억상실빔·기사의 맹세)은 그대로다.
static func strip_shields(state: GameState, pawn: PlayerPawn) -> void:
	pawn.ward = false
	pawn.ward_box = false
	pawn.shield = false
	pawn.sugar_coat = false
	if pawn.sub_type() == GameEnums.PawnSubType.SNACK_JELLY_BEAR:
		pawn.jelly_guard_round = state.round_number


## 견제를 건다: 겹치면 큰 쪽만 남는다.
static func slow(pawn: PlayerPawn, steps: int) -> void:
	pawn.move_penalty = maxi(pawn.move_penalty, steps)


## 이 덩어리의 다음 이동에서 깎을 칸 수.
static func penalty_of(pawn: PlayerPawn) -> int:
	var penalty: int = 0
	for member: PlayerPawn in pawn.stack_members():
		penalty = maxi(penalty, member.move_penalty)
	return penalty


static func clear_penalty(pawn: PlayerPawn) -> void:
	for member: PlayerPawn in pawn.stack_members():
		member.move_penalty = 0
