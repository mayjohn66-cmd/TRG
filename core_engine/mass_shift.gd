# File: res://core_engine/mass_shift.gd
# Class: class_name MassShift
# Role: 단체 이동 카드 (1.5.0, HANDOFF-101 M4) - ACT_29 OMR 밀려 쓰기(모든 말 앞/뒤 1칸) · ACT_34 옥상으로 따라와!(코너 앞뒤 3칸의 말을 코너로 소집).
#       두 단계로 나눈다: ① move - 카드를 낸 순간 모두 한꺼번에 옮긴다 (맞은 사람마다 공격 기록 하나) ② settle - 방어 여부가 모두 정해진 뒤
#       (TurnManager._open_counter_offer) 겹친 칸·완주·도착 함정을 정산한다. 막은 사람의 말은 제자리로 돌아가고 정산에서도 빠진다.
#       1~3라운드 초반 보호 중에는 겹쳐도 사출 없이 함께 선다.
class_name MassShift
extends RefCounted

const OMR: StringName = &"omr"
const ROOFTOP: StringName = &"rooftop"
const CARD_IDS: Dictionary = {OMR: &"ACT_29", ROOFTOP: &"ACT_34"}
## 옥상으로 따라와!: 코너 앞뒤로 휘말리는 칸 수.
const ROOFTOP_RANGE: int = 3


## 트랙 위(대기·완주 제외)에 서 있는 말 덩어리의 대표들.
static func track_leaders(state: GameState) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for pawn: PlayerPawn in state.pawns:
		if pawn.has_left_start and not pawn.is_finished and pawn.carrier == null and pawn.current_tile_idx != GameEnums.GOAL_TILE and not state.is_graduated(pawn.owner_id):
			result.append(pawn)
	return result


static func rooftop_leaders(state: GameState, corner: int) -> Array[PlayerPawn]:
	return track_leaders(state).filter(func(pawn: PlayerPawn) -> bool: return absi(pawn.current_tile_idx - corner) <= ROOFTOP_RANGE)


## OMR: 이 말이 옮겨 갈 칸 (0 = 결승선을 넘어 완주). 뒤로는 1번 칸 하한.
static func omr_tile(state: GameState, pawn: PlayerPawn, direction: int) -> int:
	if direction < 0:
		return maxi(pawn.current_tile_idx - 1, 1)
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.pawn = pawn
	var path: Array[int] = state.board.calculate_path(pawn, 1, ctx)
	var tile: int = path[0] if not path.is_empty() else pawn.current_tile_idx
	if tile == GameEnums.GOAL_TILE or TempoUp.in_zone_for(state, tile):
		return GameEnums.GOAL_TILE if pawn.can_finish(state) else pawn.current_tile_idx
	return tile


## 옮길 계획 [{pawn, from, to}] (제자리인 말은 뺀다). spot: OMR은 방향(±1), 옥상은 코너 칸.
static func plan(state: GameState, kind: StringName, spot: int) -> Array[Dictionary]:
	var moves: Array[Dictionary] = []
	for leader: PlayerPawn in (rooftop_leaders(state, spot) if kind == ROOFTOP else track_leaders(state)):
		var to: int = spot if kind == ROOFTOP else omr_tile(state, leader, spot)
		if to != leader.current_tile_idx:
			moves.append({"pawn": leader.entity_id, "from": leader.current_tile_idx, "to": to})
	return moves


## ① 모두 한꺼번에 옮긴다. 완주할 말은 정산까지 제자리에서 기다린다 (막을 수도 있으므로).
static func move(state: GameState, kind: StringName, by_player: int, spot: int) -> void:
	var moves: Array[Dictionary] = plan(state, kind, spot)
	state.mass_shifted.emit(kind, moves, {"by": by_player, "spot": spot})
	# 원래 자리: 겹침 정산의 우선순위(앞선 말·코너에 가까운 말)와 이미 함께 서 있던 말 구분에 쓴다
	var origins: Dictionary = {}
	for leader: PlayerPawn in track_leaders(state):
		origins[leader.entity_id] = leader.current_tile_idx
	for entry: Dictionary in moves:
		var pawn: PlayerPawn = state.get_pawn(int(entry["pawn"]))
		state.record_hit(pawn)
		if int(entry["to"]) == GameEnums.GOAL_TILE:
			continue
		pawn.place_at(int(entry["to"]))
		state.sync_stack_position(pawn)
	state.mass_pending = {"kind": kind, "by": by_player, "spot": spot, "moves": moves, "origins": origins, "source": state.attack_source.duplicate()}


## 이 사람이 이번 단체 이동을 막아 빠졌는가 (계획대로처럼 그대로 맞은 방어는 빠지지 않는다).
static func _dodged(state: GameState, player_id: int) -> bool:
	var serial: int = int((state.mass_pending.get("source", {}) as Dictionary).get("serial", -1))
	for entry: Dictionary in state.attack_log:
		if int(entry.get("serial", -2)) == serial and int(entry["victim"]) == player_id:
			return bool(entry["countered"]) and not bool(entry.get("absorbed", false))
	return false


## 지금 상태로 정산하면 출발선으로 밀려날 말들. 칸마다 살아남는 말 하나를 정하고(시전자 말 → 앞선 말 / 코너에 가까웠던 말) 그와 다른 편을 밀어낸다.
## 카드를 내기 전부터 같은 칸에 함께 서 있던 말끼리는(OMR) 건드리지 않는다.
static func doomed(state: GameState) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	if state.mass_pending.is_empty() or MatchPhase.blocks_move_capture(state):
		return result
	var pending: Dictionary = state.mass_pending
	var kind: StringName = StringName(pending["kind"])
	var by_player: int = int(pending["by"])
	var origins: Dictionary = pending["origins"]
	var finishing: Dictionary = {}
	var tiles: Dictionary = {}
	for entry: Dictionary in pending["moves"]:
		if int(entry["to"]) == GameEnums.GOAL_TILE:
			finishing[int(entry["pawn"])] = true
		else:
			tiles[int(entry["to"])] = true
	for tile: int in tiles:
		var here: Array[PlayerPawn] = []
		for leader: PlayerPawn in state.leaders_at(tile):
			if leader.has_left_start and origins.has(leader.entity_id) and not finishing.has(leader.entity_id) and not _dodged(state, leader.owner_id):
				here.append(leader)
		if here.size() < 2:
			continue
		here.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool:
			if (a.owner_id == by_player) != (b.owner_id == by_player):
				return a.owner_id == by_player
			var from_a: int = int(origins[a.entity_id])
			var from_b: int = int(origins[b.entity_id])
			if kind == ROOFTOP and absi(from_a - tile) != absi(from_b - tile):
				return absi(from_a - tile) < absi(from_b - tile)
			if from_a != from_b:
				return from_a > from_b
			return a.entity_id < b.entity_id)
		var winner: PlayerPawn = here[0]
		for other: PlayerPawn in here:
			if other.owner_id != winner.owner_id and (kind == ROOFTOP or origins[other.entity_id] != origins[winner.entity_id]):
				result.append(other)
	return result


## ② 방어 여부가 모두 정해졌다: 겹친 칸 사출 → 완주 → 새로 선 칸의 함정.
static func settle(state: GameState) -> void:
	if state.mass_pending.is_empty():
		return
	var losers: Array[PlayerPawn] = doomed(state)
	var pending: Dictionary = state.mass_pending
	var by_player: int = int(pending["by"])
	var kind: StringName = StringName(pending["kind"])
	var movers: Array[PlayerPawn] = []
	var finishers: Array[PlayerPawn] = []
	for entry: Dictionary in pending["moves"]:
		var pawn: PlayerPawn = state.get_pawn(int(entry["pawn"]))
		if pawn == null or _dodged(state, pawn.owner_id):
			continue
		if int(entry["to"]) == GameEnums.GOAL_TILE:
			finishers.append(pawn)
		else:
			movers.append(pawn)
	state.mass_pending = {}
	var ejected: Array[int] = []
	state.resume_attack(pending["source"])
	for loser: PlayerPawn in losers:
		var members: Array[PlayerPawn] = loser.stack_members()
		state.note_ejection_cause(loser, CARD_IDS[kind])
		state.send_to_start(loser, by_player)
		for member: PlayerPawn in members:
			if not member.has_left_start:
				ejected.append(member.entity_id)
	state.end_attack()
	state.mass_settled.emit(kind, ejected)
	for pawn: PlayerPawn in finishers:
		if pawn.has_left_start and not pawn.is_finished and pawn.carrier == null:
			state.finish_stack(pawn)
	for pawn: PlayerPawn in movers:
		if pawn.has_left_start and not pawn.is_finished and pawn.carrier == null and state.board.get_tile(pawn.current_tile_idx).has_trap():
			MoveExecutor.resolve_forced_arrival(state, pawn)
