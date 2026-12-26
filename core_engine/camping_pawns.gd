# File: res://core_engine/camping_pawns.gd
# Class: class_name CampingPawns
# Role: 1.5.0 M3 수인 숲 캠핑 계열 4종(EVO_14, HANDOFF-101 · V1_5 4.2절) 규칙.
#       캠프파이어 불씨 · 도토리 주머니 저장 · 캠핑 텐트 야영 방어 · 사냥 부메랑 스치기 견제 + 필살기 도착 칸.
class_name CampingPawns
extends RefCounted

const EMBER_MAX: int = 3
const EMBER_STEPS: int = 2
const CAMPFIRE_LEAP: int = 4
const ACORN_STEPS: int = 2
const ACORN_REACH: int = 3
const ACORN_KNOCKBACK: int = 2
const GRAZE_STEPS: int = 1
const BOOMERANG_REACH: int = 3


## 내 차례가 시작될 때 캠프파이어가 서 있는 칸을 적어 둔다 (보드 위에 없으면 -1).
static func mark_turn(state: GameState, player_id: int) -> void:
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.sub_type() == GameEnums.PawnSubType.CAMP_FIRE:
			pawn.ember_from = pawn.current_tile_idx if pawn.has_left_start and not pawn.is_finished else -1


## 내 차례가 끝날 때: 차례 시작과 같은 칸에 그대로 있으면 불씨 +1 (최대 3).
static func tick_embers(state: GameState, player_id: int) -> void:
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.ember_from > 0 and pawn.has_left_start and not pawn.is_finished and pawn.current_tile_idx == pawn.ember_from:
			pawn.embers = mini(pawn.embers + 1, EMBER_MAX)
		pawn.ember_from = -1


## 모닥불 점화 도착 칸: 앞으로 4칸 (결승선은 넘지 않는다). 갈 곳이 없으면 -1.
static func leap_tile(state: GameState, fire: PlayerPawn) -> int:
	var tile: int = mini(fire.current_tile_idx + CAMPFIRE_LEAP, StationeryPawns.last_safe_tile(state))
	return tile if tile > fire.current_tile_idx else -1


## 도토리 주머니: 상점 자리(빵집·편의점·마녀 상점·호박밭·잔칫상)·정령 칸에 멈추면 도토리 1개를 담는다 (최대 1개).
static func store_acorn(state: GameState, pawn: PlayerPawn, tile: TileNode) -> void:
	if pawn.sub_type() != GameEnums.PawnSubType.CAMP_ACORN or pawn.acorn:
		return
	if tile.tile_type != TileNode.TileType.BAKERY and tile.tile_type != TileNode.TileType.SPIRIT:
		return
	pawn.acorn = true
	state.passive_triggered.emit(pawn.entity_id, &"acorn_store")


## 이번 굴림에 쓸 도토리 보너스 (주머니마다 +2칸). 꺼내 쓰면 비워진다.
static func take_acorns(state: GameState, player_id: int) -> int:
	var bonus: int = 0
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.acorn:
			pawn.acorn = false
			bonus += ACORN_STEPS
	return bonus


## 캠핑 텐트: 코너에 정확히 멈추면 1회 보호막 (이미 있으면 그대로).
static func pitch_tent(state: GameState, pawn: PlayerPawn) -> void:
	if pawn.sub_type() != GameEnums.PawnSubType.CAMP_TENT or pawn.ward:
		return
	pawn.ward = true
	state.passive_triggered.emit(pawn.entity_id, &"tent_ward")


## 사냥 부메랑: 지나친 칸의 첫 적 말에게 스치기 견제 (다음 이동 -1칸). 견제했으면 true.
static func graze(state: GameState, boomerang: PlayerPawn, tile: int) -> bool:
	var passed: Array[PlayerPawn] = StationeryPawns.enemies_at(state, boomerang, tile)
	if passed.is_empty():
		return false
	StationeryPawns.slow(passed[0], GRAZE_STEPS)
	state.passive_triggered.emit(boomerang.entity_id, &"boomerang_graze")
	return true
