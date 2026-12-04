# File: res://core_engine/augments/shared_hand.gd
# Class: class_name SharedHand
# Role: [초증강] 전원 공용 손패 (SUPER_20, 1.4.0, V1_4 7.2 · 10.5 E2·E3 · 026-⑥).
#       다음 증강전이 끝날 때까지 남아 있는 모든 플레이어의 손패가 중앙 공용 손패(최대 10장) 하나로 합쳐진다.
#       구현: 각자의 hands[player]가 같은 배열 하나를 가리킨다. 그래서 누가 뽑든 공용으로 들어가고(E2), 자기 차례에 누구나 꺼내 쓰고,
#       방어 카드는 피격자가 방어 팝업에서 꺼내 쓴다. 다음 증강전이 끝나면 꼴찌부터 1장씩 나눠 주고 넘치는 카드는 덱 맨 밑으로.
class_name SharedHand
extends RefCounted

const KEY: String = "shared_hand"
const POOL_LIMIT: int = 10


static func active(state: GameState) -> bool:
	return state != null and state.super_status.has(KEY)


static func until_round(state: GameState) -> int:
	return int((state.super_status.get(KEY, {}) as Dictionary).get("until", -1))


## 꼴찌부터 (완주 수 적은 쪽 → 남은 거리 먼 쪽).
static func worst_first(state: GameState) -> Array[int]:
	var players: Array[int] = state.active_players(state.player_ids)
	players.sort_custom(func(a: int, b: int) -> bool:
		var ka: Array = [state.finished_count(a), -SuperAugments._remaining(state, a), a]
		var kb: Array = [state.finished_count(b), -SuperAugments._remaining(state, b), b]
		return ka < kb)
	return players


## 공용 손패를 연다: 꼴찌 손패부터 합류, 10장이 넘치면 덱 맨 밑으로 (E2).
static func start(state: GameState, by_player: int) -> int:
	var pool: Array[StringName] = []
	for player_id: int in worst_first(state):
		for card_id: Variant in state.hands[player_id]:
			if pool.size() < POOL_LIMIT:
				pool.append(StringName(card_id))
			else:
				state.card_deck.push_front(StringName(card_id))
	var until: int = SuperStatus.next_draft_round(state.round_number)
	state.super_status[KEY] = {"until": until, "by": by_player}
	for player_id: int in state.active_players(state.player_ids):
		state.hands[player_id] = pool
	return until


## 손패 배열이 따로 복원·동기화된 뒤 다시 하나로 묶는다 (첫 사람의 배열을 공용으로).
static func relink(state: GameState, pool: Array = []) -> void:
	if not active(state):
		return
	var players: Array[int] = state.active_players(state.player_ids)
	if players.is_empty():
		return
	var shared: Array = pool if not pool.is_empty() else state.hands[players[0]]
	for player_id: int in players:
		state.hands[player_id] = shared


## 증강전이 끝나 공용 손패를 푼다: 꼴찌부터 1장씩 돌아가며 나눠 주고(각자 손패 상한까지), 남는 카드는 덱 맨 밑으로.
static func dissolve(state: GameState) -> Array[Dictionary]:
	var deliveries: Array[Dictionary] = []
	if not active(state):
		return deliveries
	var players: Array[int] = worst_first(state)
	var pool: Array = (state.hands[players[0]] as Array).duplicate() if not players.is_empty() else []
	state.super_status.erase(KEY)
	for player_id: int in players:
		state.hands[player_id] = [] as Array[StringName]
	var index: int = 0
	while not pool.is_empty():
		var card_id: StringName = StringName(pool.pop_front())
		var given: bool = false
		for _tries: int in players.size():
			var player_id: int = players[index % players.size()]
			index += 1
			if (state.hands[player_id] as Array).size() < state.hand_limit(player_id):
				(state.hands[player_id] as Array).append(card_id)
				deliveries.append({"id": card_id, "player": player_id})
				given = true
				break
		if not given:
			state.card_deck.push_front(card_id)
			deliveries.append({"id": card_id, "player": -1})
	return deliveries
