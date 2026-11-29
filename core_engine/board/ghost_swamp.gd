# File: res://core_engine/board/ghost_swamp.gd
# Class: class_name GhostSwamp
# Role: 유령 늪 보드(1.4.0)의 칸 규칙 (V1_4_UPDATE_PLAN 2절 · 10.1절 A1~A9).
#       호박밭(빵집 자리, BAKERY): 딱 멈추면 카드 1장 + LAW_02 기록. 4곳 중 1곳에 스피키가 몰래 숨어 있어 거기 딱 멈추면 출발선으로 사출
#       (업힌 말 덩어리째, 공격이 아님 → 방어 팝업 없음, 1회 보호막·사출 면역 라운드만 막는다). 튀어나온 스피키는 그 라운드 나머지 + 다음 1라운드를
#       쉬고 다음다음 라운드 시작(중립 기물 이동 뒤)에 무작위 1곳에 다시 숨는다. 첫 잠복은 1라운드 시작.
#       차원문(옷장 자리, RIFT): 딱 멈추면 50% 셰이디(혼돈: 턴 종료 / 손패 전부 교체 / 말 랜덤 교체) 또는 50% 림(질서: 반대편 워프 / 카드 2장 / 1회 보호막).
#       모든 추첨은 GameState.rng (모든 참가자가 같은 결과). 다른 보드에서는 rng를 쓰지 않는다.
class_name GhostSwamp
extends RefCounted

const SHADY: StringName = &"shady"
const RIM: StringName = &"rim"
## 셰이디(혼돈) 3종: 남은 굴림까지 그대로 턴 종료 · 손패 전부 소각 후 같은 장수 새로 받기 · 트랙 위 무작위 적 말과 자리 맞교환.
const TURN_END: StringName = &"turn_end"
const HAND_SWAP: StringName = &"hand_swap"
const PAWN_SWAP: StringName = &"pawn_swap"
## 림(질서) 3종: 반대편 차원문으로 워프 · 카드 2장 · 이 말에 1회 보호막.
const WARP: StringName = &"warp"
const CARDS: StringName = &"cards"
const SHIELD: StringName = &"shield"
const SHADY_EFFECTS: Array[StringName] = [TURN_END, HAND_SWAP, PAWN_SWAP]
const RIM_EFFECTS: Array[StringName] = [WARP, CARDS, SHIELD]
const RIM_CARDS: int = 2
## 스피키가 튀어나온 뒤 다시 숨기까지: 그 라운드 나머지 + 다음 1라운드를 쉬고, round + 2 라운드 시작에 숨는다.
const SPIKY_REST_ROUNDS: int = 2

## [{id, side, name, text}] — 도감·기록·연출 문구.
const EFFECTS: Array[Dictionary] = [
	{"id": TURN_END, "side": SHADY, "name": "그대로 턴 종료", "text": "남은 굴림까지 모두 취소하고 차례 끝"},
	{"id": HAND_SWAP, "side": SHADY, "name": "손패 전부 교체", "text": "손패를 모두 덱 밑으로 버리고 같은 장수만큼 새로 받기"},
	{"id": PAWN_SWAP, "side": SHADY, "name": "말 랜덤 교체", "text": "트랙 위 무작위 적 말과 자리 맞바꾸기"},
	{"id": WARP, "side": RIM, "name": "반대편 차원문 워프", "text": "반대편 차원문으로 순간이동"},
	{"id": CARDS, "side": RIM, "name": "카드 2장 지급", "text": "생떼 카드 2장 받기"},
	{"id": SHIELD, "side": RIM, "name": "말 보호막 부여", "text": "이 말에 1회 보호막 (잡기·함정·스피키)"},
]


static func def_of(effect: StringName) -> Dictionary:
	for entry: Dictionary in EFFECTS:
		if entry["id"] == effect:
			return entry
	return {}


static func name_of(effect: StringName) -> String:
	return str(def_of(effect).get("name", ""))


static func text_of(effect: StringName) -> String:
	return str(def_of(effect).get("text", ""))


static func side_name(side: StringName) -> String:
	return "셰이디" if side == SHADY else "림"


## 이 판이 유령 늪인가 (호박밭이 있는 보드).
static func active() -> bool:
	return BoardSpec.shop_kind == &"pumpkin_patch" and not BoardSpec.bakery_tiles.is_empty()


## 판 시작: 1라운드 시작에 스피키가 첫 번째로 숨는다 (유령 늪이 아니면 아무것도 하지 않고 rng도 쓰지 않는다).
static func setup(state: GameState) -> void:
	state.spiky_tile = -1
	state.spiky_wake_round = 0
	if active():
		hide_spiky(state)


## 무작위 호박밭 한 곳에 스피키를 숨긴다.
static func hide_spiky(state: GameState) -> void:
	var tiles: Array[int] = BoardSpec.bakery_tiles.duplicate()
	tiles.sort()
	state.spiky_tile = tiles[state.rng.randi_range(0, tiles.size() - 1)]
	state.spiky_wake_round = 0


## 라운드 시작(중립 기물 이동 뒤): 쉬던 스피키가 깰 라운드가 되면 다시 숨는다. 다시 숨었으면 true (연출용).
static func on_round_start(state: GameState) -> bool:
	if not active() or state.spiky_tile != -1 or state.spiky_wake_round <= 0:
		return false
	if state.round_number < state.spiky_wake_round:
		return false
	hide_spiky(state)
	return true


## 이 호박밭에 스피키가 숨어 있는가.
static func spiky_at(state: GameState, tile: int) -> bool:
	return state != null and state.spiky_tile >= 0 and state.spiky_tile == tile


## 스피키가 튀어나왔다: 이번 라운드 나머지 + 다음 1라운드를 쉰다 (4곳 모두 안전한 호박밭).
static func spring_spiky(state: GameState) -> void:
	state.spiky_tile = -1
	state.spiky_wake_round = state.round_number + SPIKY_REST_ROUNDS


## 차원문 추첨: 50% 셰이디 / 50% 림, 각자 3종 균등. 림의 보호막은 이미 보호막이 있으면 남은 2종 중 다시 고른다 (A6).
## 반환: [side, effect]
static func roll_rift(state: GameState, mover: PlayerPawn) -> Array:
	var side: StringName = SHADY if state.rng.randi_range(0, 1) == 0 else RIM
	var pool: Array[StringName] = SHADY_EFFECTS if side == SHADY else RIM_EFFECTS
	var effect: StringName = pool[state.rng.randi_range(0, pool.size() - 1)]
	if effect == SHIELD and has_shield(mover):
		var rest: Array[StringName] = [WARP, CARDS]
		effect = rest[state.rng.randi_range(0, rest.size() - 1)]
	return [side, effect]


## 1회 보호막을 이미 가졌는가 (림 보호막 중복 판정).
static func has_shield(pawn: PlayerPawn) -> bool:
	return pawn != null and (pawn.ward or (pawn.shield and pawn.sub_type() == GameEnums.PawnSubType.BADUK_WHITE))


## 반대편 차원문 (차원문이 두 곳이 아니면 -1).
static func other_rift(tile: int) -> int:
	if BoardSpec.rift_tiles.size() != 2 or not BoardSpec.rift_tiles.has(tile):
		return -1
	return BoardSpec.rift_tiles[1] if BoardSpec.rift_tiles[0] == tile else BoardSpec.rift_tiles[0]


## 셰이디 말 랜덤 교체 대상: 트랙(1~마지막 칸) 위 적 대표 말 중 균등 무작위 (없으면 null, A5).
static func swap_target(state: GameState, mover: PlayerPawn) -> PlayerPawn:
	var candidates: Array[PlayerPawn] = []
	for tile: int in range(1, BoardSpec.tile_count):
		for leader: PlayerPawn in state.leaders_at(tile):
			if leader.owner_id == mover.owner_id or not leader.has_left_start or leader.is_finished or leader.is_imprisoned:
				continue
			if mover.stack_members().has(leader):
				continue
			candidates.append(leader)
	if candidates.is_empty():
		return null
	return candidates[state.rng.randi_range(0, candidates.size() - 1)]


## 셰이디 손패 전부 교체: 손패를 모두 덱 맨 밑으로 버리고 같은 장수만큼 덱 위에서 새로 받는다. 반환: 새로 받은 카드들.
static func swap_hand(state: GameState, player_id: int) -> Array[StringName]:
	var hand: Array = state.hands.get(player_id, [])
	var count: int = hand.size()
	var drawn: Array[StringName] = []
	if count == 0 or SharedHand.active(state):  # 공용 손패 동안은 개인 손패가 없어 무효 (026-⑥)
		return drawn
	for card_id: Variant in hand:
		state.card_deck.push_front(StringName(str(card_id)))
	hand.clear()
	for _index: int in count:
		var card_id: StringName = state.draw_card(player_id)
		if card_id == &"":
			break
		drawn.append(card_id)
	return drawn
