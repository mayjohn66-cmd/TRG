# File: res://core_engine/snack_pawns.gd
# Class: class_name SnackPawns
# Role: 1.4.0 간식 계열 진화 기물 4종(EVO_12, V1_4 4절 · 10.3 C1~C7)의 이동 보정 규칙.
#       젤리 곰 쫀득 탄력(홀수 라운드 +2) · 미니 푸딩 숙성(-1)/각성(+2) · 미니 도넛 끈적 시럽 설치 · 마카롱 밀어주기 대상 찾기.
class_name SnackPawns
extends RefCounted

const JELLY_LEAP: int = 2
const PUDDING_AGING_ROUNDS: int = 2  ## 출격 라운드 = 1, 2라운드 동안 숙성, 3라운드차 각성
const PUDDING_BONUS: int = 2
const MACARON_PUSH: int = 2


## 미니 푸딩이 이번 라운드에 각성했는가 (출격 라운드를 1라운드로 센다). 각성하면 영구 유지.
static func refresh_pudding(state: GameState, pawn: PlayerPawn) -> void:
	if pawn == null or pawn.sub_type() != GameEnums.PawnSubType.SNACK_PUDDING or pawn.pudding_awake:
		return
	if pawn.pudding_round <= 0:
		return
	if state.round_number - pawn.pudding_round + 1 > PUDDING_AGING_ROUNDS:
		pawn.pudding_awake = true
		state.passive_triggered.emit(pawn.entity_id, &"pudding_awake")


## 굴림 이동의 칸 수 보정 (푸딩 숙성 -1·각성 +2). 이미 출격한 말에만 쓴다.
static func adjusted_steps(state: GameState, pawn: PlayerPawn, steps: int) -> int:
	if pawn == null or steps <= 0 or pawn.sub_type() != GameEnums.PawnSubType.SNACK_PUDDING:
		return steps
	refresh_pudding(state, pawn)
	if pawn.pudding_awake:
		return steps + PUDDING_BONUS
	if pawn.pudding_round > 0 or not pawn.has_left_start:  # 출격하는 굴림부터 숙성 1라운드차
		return maxi(1, steps - 1)
	return steps


## 출격할 때 숙성을 시작한다 (각성 전이면 출격 라운드부터 다시 센다).
static func on_sortie(state: GameState, pawn: PlayerPawn) -> void:
	if pawn == null:
		return
	match pawn.sub_type():
		GameEnums.PawnSubType.SNACK_PUDDING:
			if not pawn.pudding_awake:
				pawn.pudding_round = state.round_number
		GameEnums.PawnSubType.SNACK_DONUT:
			pawn.sugar_coat = true


## 젤리 곰 쫀득 탄력: 홀수 라운드, 도착할 칸 바로 다음 칸이 비어 있으면 +2칸 (차례당 1회).
static func jelly_leap_ready(state: GameState, pawn: PlayerPawn) -> bool:
	return pawn != null and pawn.sub_type() == GameEnums.PawnSubType.SNACK_JELLY_BEAR and state.round_number % 2 == 1 \
			and pawn.jelly_leap_turn != state.turn_serial


## 미니 도넛 설탕 코팅이 깨진 칸에 끈적 시럽을 남긴다 (특수 칸·이미 함정이 있는 칸·출발선·결승선에는 남기지 않는다).
static func drop_syrup(state: GameState, pawn: PlayerPawn) -> void:
	if pawn == null or pawn.sub_type() != GameEnums.PawnSubType.SNACK_DONUT or not pawn.has_left_start or pawn.is_finished:
		return
	var tile: int = pawn.current_tile_idx
	if tile <= 0 or tile == GameEnums.GOAL_TILE or BoardSpec.is_special_tile(tile):
		return
	var node: TileNode = state.board.get_tile(tile)
	if node == null or node.has_trap():
		return
	state.place_attachment(tile, TrapSyrup.new(pawn.owner_id))
