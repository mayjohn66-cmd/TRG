# File: res://core_engine/toy_pawns.gd
# Class: class_name ToyPawns
# Role: 1.4.0 M5 미니 장난감 계열 4종(EVO_11, 기획 EVO_13 · V1_4 4.4절 · 10.7절 G1~G11) 규칙.
#       도미노 블록 연쇄 사출 · 탱탱볼 코너 바운스 · 피젯 스피너 가속 · 레고 브릭 따라오기 + 필살기 대상 찾기.
class_name ToyPawns
extends RefCounted

const BALL_BOUNCE: int = 2
const DOMINO_REACH: int = 2
const DOMINO_PUSH: int = 3
const BOUNCE_REACH: int = 4
const LEGO_PER_ROUND: int = 2
const FULL_SPIN_BONUS: int = 2


## 피젯 스피너 가속: 이번 차례 자기 굴림 이동 n번째 (1번째 0 · 2번째 +1 · 3번째부터 +2) + 풀 스핀 예약 +2. count면 이번 이동을 센다.
static func spinner_bonus(state: GameState, pawn: PlayerPawn, count: bool) -> int:
	var moves: int = pawn.spinner_moves if pawn.spinner_turn == state.turn_serial else 0
	moves += 1
	var bonus: int = 0 if moves <= 1 else (1 if moves == 2 else 2)
	if pawn.full_spin_turn == state.turn_serial:
		bonus += FULL_SPIN_BONUS
		if count:
			pawn.full_spin_turn = -1  # 풀 스핀은 다음 굴림 1번에만
	if count:
		pawn.spinner_turn = state.turn_serial
		pawn.spinner_moves = moves
	return bonus


## 도미노 블록 연쇄: 잡은 칸에서 진행 방향 앞 1·2칸(0번 제외) 중 가장 가까운 적 덩어리 하나를 잡기로 사출 (추가 연쇄 없음).
static func domino_chain(state: GameState, domino: PlayerPawn, report: MoveReport) -> void:
	for tile: int in state.board.calculate_path(domino, DOMINO_REACH, RuleContext.new()):
		if tile == GameEnums.GOAL_TILE:
			return
		for leader: PlayerPawn in state.leaders_at(tile):
			if leader.owner_id == domino.owner_id or not leader.has_left_start or leader.is_finished:
				continue
			state.passive_triggered.emit(domino.entity_id, &"domino_chain")
			# 평소 잡기와 같은 순서: 1회 보호막(젤리 쿠션·코팅 포함)이 먼저 막고, 상시 면역이면 넘어가지 않는다 (G3)
			if state.break_shield(leader, &"capture") or MoveExecutor.is_capture_immune(state, leader):
				return
			var members: Array[PlayerPawn] = leader.stack_members()
			state.pawn_captured.emit(domino.entity_id, leader.entity_id)
			state.send_unblockable(leader, domino.owner_id, &"domino")
			if not leader.has_left_start:
				for member: PlayerPawn in members:
					report.domino_chained.append(member.entity_id)
					report.captured_pawn_ids.append(member.entity_id)
			return


## 레고 브릭: mover(레고가 아닌 내 말)가 굴림 이동을 마치면 보드 위 내 레고가 +1칸 따라온다 (라운드당 2번, 31번 칸까지 = 완주 불가).
static func lego_follow(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	if mover == null or mover.sub_type() == GameEnums.PawnSubType.TOY_LEGO:
		return
	for lego: PlayerPawn in state.pawns_of(mover.owner_id):
		if lego.sub_type() != GameEnums.PawnSubType.TOY_LEGO or not lego.has_left_start or lego.is_finished or lego.carrier != null:
			continue
		if lego.lego_round != state.round_number:
			lego.lego_round = state.round_number
			lego.lego_follows = 0
		if lego.lego_follows >= LEGO_PER_ROUND:
			continue
		var next: Array[int] = state.board.calculate_path(lego, 1, RuleContext.new())
		if next.is_empty() or next[0] == GameEnums.GOAL_TILE:
			continue  # 패시브로는 결승선에 들어가지 않는다
		lego.lego_follows += 1
		state.passive_triggered.emit(lego.entity_id, &"lego_follow")
		report.lego_followed.append(lego.entity_id)
		MoveExecutor.forced_advance(state, lego, 1)  # 도착 칸의 잡기·함정은 평소처럼


## 도미노 밀기 대상: 바로 앞 1칸의 맨 위 덩어리 (내 덩어리는 제외). 없으면 null.
static func push_target(state: GameState, domino: PlayerPawn) -> PlayerPawn:
	var next: Array[int] = state.board.calculate_path(domino, 1, RuleContext.new())
	if next.is_empty() or next[0] == GameEnums.GOAL_TILE:
		return null
	for leader: PlayerPawn in state.leaders_at(next[0]):
		if leader != domino and domino.carrier != leader and leader.has_left_start and not leader.is_finished:
			return leader
	return null


## 벽 튕기기 도착 칸: 앞 1~4칸 중 말이 없는 가장 먼 칸 (결승선과 그 너머는 고르지 않는다). 없으면 -1.
static func bounce_tile(state: GameState, ball: PlayerPawn) -> int:
	var best: int = -1
	for tile: int in state.board.calculate_path(ball, BOUNCE_REACH, RuleContext.new()):
		if tile == GameEnums.GOAL_TILE:
			break
		if state.leaders_at(tile).is_empty():
			best = tile
	return best


## 브릭 결합 기준 말: 레고를 뺀 보드 위 내 말 중 가장 앞선 말. 레고 자신이 가장 앞서면 null (사용 불가).
static func join_leader(state: GameState, lego: PlayerPawn) -> PlayerPawn:
	var front: PlayerPawn = state.front_pawn_of(lego.owner_id)
	if front == null or front == lego or front.stack_members().has(lego):
		return null
	return front
