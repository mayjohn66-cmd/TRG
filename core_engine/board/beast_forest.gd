# File: res://core_engine/board/beast_forest.gd
# Class: class_name BeastForest
# Role: 수인 숲 보드(1.5.0)의 칸 규칙 (V1_5_UPDATE_PLAN 2절).
#       수인 마을 잔칫상(빵집 자리, BAKERY): 네 칸이 게이지 하나(0~4)를 함께 쓴다. 딱 멈출 때마다 +1. 1~3번째는 카드 1장,
#       4번째(막타)는 카드 2장 + 이 말에 1회 보호막(이미 있으면 다음 굴림 +2칸) + LAW_02 수인 마을 대잔치 기록 +1, 그리고 게이지를 비운다.
#       수인 마을 광장(옷장 자리, PLAZA): 딱 멈추면 티그·베니·루포·디아나 중 한 명이 25%씩 나온다. 한 말은 한 차례에 한 번만 (이어지는 이동의 무한 반복 방지).
#       모든 추첨은 GameState.rng (모든 참가자가 같은 결과). 다른 보드에서는 rng를 쓰지 않는다.
class_name BeastForest
extends RefCounted

const FEAST_GOAL: int = 4
const FEAST_CARDS: int = 1
const FEAST_FINAL_CARDS: int = 2
## 보호막이 이미 있을 때 대신 받는 다음 굴림 보너스.
const SHIELD_SPARE_STEPS: int = 2

const TIG: StringName = &"tig"
const BENNY: StringName = &"benny"
const LUPO: StringName = &"lupo"
const DIANA: StringName = &"diana"
const HOSTS: Array[StringName] = [TIG, BENNY, LUPO, DIANA]
const TIG_STEPS: int = 3
const BENNY_CARDS: int = 2

## [{id, name, text}] — 도감·기록·연출 문구.
const HOST_DEFS: Array[Dictionary] = [
	{"id": TIG, "name": "티그", "text": "이 말이 바로 앞으로 3칸 더 돌진"},
	{"id": BENNY, "name": "베니", "text": "생떼 카드 2장 받기"},
	{"id": LUPO, "name": "루포", "text": "가장 앞선 상대의 손패 1장 빼앗기 (내 손패가 가득 차면 덱 밑으로)"},
	{"id": DIANA, "name": "디아나", "text": "가장 가까운 적 말 1개를 출발선으로 (1~3라운드이거나 적 말이 없으면 내 말에 1회 보호막)"},
]

## 시험용: 다음 광장에서 나올 사람 (비우면 추첨 그대로). rng는 똑같이 쓴다.
static var forced_host: StringName = &""


static func def_of(host: StringName) -> Dictionary:
	for entry: Dictionary in HOST_DEFS:
		if entry["id"] == host:
			return entry
	return {}


static func name_of(host: StringName) -> String:
	return str(def_of(host).get("name", ""))


static func text_of(host: StringName) -> String:
	return str(def_of(host).get("text", ""))


## 이 판이 수인 숲인가 (잔칫상이 있는 보드).
static func active() -> bool:
	return BoardSpec.shop_kind == &"feast" and not BoardSpec.bakery_tiles.is_empty()


static func setup(state: GameState) -> void:
	state.feast_stack = 0
	state.plaza_turns.clear()


## 잔칫상에 딱 멈췄다. 업힌 말 덩어리도 한 번만 센다 (대표 말로 한 번 부른다).
static func visit_feast(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	state.feast_stack += 1
	var final: bool = state.feast_stack >= FEAST_GOAL
	report.feast_tile = mover.current_tile_idx
	report.feast_stack = state.feast_stack
	var info: Dictionary = {"stack": state.feast_stack, "final": final, "shield": &""}
	if not final:
		state.tile_event.emit(mover.entity_id, mover.current_tile_idx, &"feast", info)
		var card_id: StringName = state.draw_card(mover.owner_id)
		if card_id != &"":
			report.drawn_card = card_id
		return
	info["shield"] = &"steps" if GhostSwamp.has_shield(mover) else &"ward"
	state.tile_event.emit(mover.entity_id, mover.current_tile_idx, &"feast", info)  # 원인 먼저: 보상보다 앞에 알린다
	state.stat_tile = mover.current_tile_idx
	state.add_stat(mover.owner_id, VictoryLaw.FEAST)
	state.stat_tile = -1
	draw_cards(state, mover, FEAST_FINAL_CARDS)
	grant_shield(state, mover)
	state.feast_stack = 0


## 이 말에서 날아가는 카드 여러 장. 반환: 실제로 받은 장수 (손패 상한에 막히면 적다).
static func draw_cards(state: GameState, mover: PlayerPawn, count: int) -> int:
	var got: int = 0
	for _index: int in count:
		if state.draw_card_from_pawn(mover.owner_id, mover.entity_id) != &"":
			got += 1
	return got


## 1회 보호막. 이미 있으면 겹치지 않고 다음 굴림 +2칸.
static func grant_shield(state: GameState, mover: PlayerPawn) -> void:
	if GhostSwamp.has_shield(mover):
		VendingDrinks.grant_roll_bonus(state, mover.owner_id, SHIELD_SPARE_STEPS)
	else:
		mover.ward = true


## 이 말이 이번 차례에 광장을 이미 겪었는가.
static func plaza_spent(state: GameState, mover: PlayerPawn) -> bool:
	return int(state.plaza_turns.get(mover.entity_id, -1)) == state.turn_serial


## 광장에 딱 멈췄다. 반환: 이어서 앞으로 갈 칸 수 (티그면 3, 아니면 0).
static func visit_plaza(state: GameState, mover: PlayerPawn, report: MoveReport) -> int:
	for member: PlayerPawn in mover.stack_members():
		state.plaza_turns[member.entity_id] = state.turn_serial
	var host: StringName = HOSTS[state.rng.randi_range(0, HOSTS.size() - 1)]
	if forced_host != &"":
		host = forced_host
	report.plaza_tile = mover.current_tile_idx
	report.plaza_host = host
	var info: Dictionary = {"host": host}
	report.plaza_detail = info
	match host:
		TIG:
			_announce(state, mover, info)
			return TIG_STEPS
		BENNY:
			_announce(state, mover, info)
			info["cards"] = draw_cards(state, mover, BENNY_CARDS)
		LUPO:
			_lupo(state, mover, info)
		DIANA:
			_diana(state, mover, info)
	return 0


static func _announce(state: GameState, mover: PlayerPawn, info: Dictionary) -> void:
	state.tile_event.emit(mover.entity_id, mover.current_tile_idx, &"plaza", info)


## 루포가 훔칠 상대: 순위가 높은 상대부터 보아 손패가 있는 첫 사람 (없으면 -1). 공용 손패 동안은 개인 손패가 없다.
static func lupo_target(state: GameState, player_id: int) -> int:
	if SharedHand.active(state):
		return -1
	var order: Array[int] = SharedHand.worst_first(state)
	order.reverse()
	for other: int in order:
		if other != player_id and not (state.hands.get(other, []) as Array).is_empty():
			return other
	return -1


static func _lupo(state: GameState, mover: PlayerPawn, info: Dictionary) -> void:
	var target: int = lupo_target(state, mover.owner_id)
	info["target"] = target
	info["burned"] = false
	_announce(state, mover, info)
	if target == -1:
		info["cards"] = draw_cards(state, mover, 1)
		return
	var stolen: StringName = state.steal_random_card(target, state.rng)
	if not state.give_card(mover.owner_id, stolen):
		state.card_deck.push_front(stolen)  # 내 손패가 가득: 돌려주지 않고 덱 맨 밑으로
		info["burned"] = true


## 디아나가 보낼 말: 트랙 위 적 대표 말 중 판을 따라 가장 가까운 말 (앞뒤 모두 센다, 같은 거리면 결승에 더 가까운 말).
## 같은 칸에 선 적은 이 도착의 평소 잡기가 정하므로 뺀다.
static func diana_target(state: GameState, mover: PlayerPawn) -> PlayerPawn:
	var best: PlayerPawn = null
	var best_key: Array = []
	for tile: int in range(1, BoardSpec.tile_count):
		if tile == mover.current_tile_idx:
			continue
		for leader: PlayerPawn in state.leaders_at(tile):
			if leader.owner_id == mover.owner_id or not leader.has_left_start or leader.is_finished or leader.is_imprisoned:
				continue
			var gap: int = absi(tile - mover.current_tile_idx)
			var key: Array = [mini(gap, BoardSpec.tile_count - gap), state.pawn_progress_distance(leader), leader.entity_id]
			if best == null or key < best_key:
				best = leader
				best_key = key
	return best


static func _diana(state: GameState, mover: PlayerPawn, info: Dictionary) -> void:
	var target: PlayerPawn = null if MatchPhase.blocks_move_capture(state) else diana_target(state, mover)
	info["target"] = target.entity_id if target != null else -1
	info["blocked"] = false
	if target == null:
		info["shield"] = &"steps" if GhostSwamp.has_shield(mover) else &"ward"
		_announce(state, mover, info)
		grant_shield(state, mover)
		return
	_announce(state, mover, info)  # 원인 먼저: 막혔는지는 아래 사출 판정 뒤에 적는다 (화면은 재생할 때 읽는다)
	state.note_ejection_cause(target, &"diana")
	state.send_to_start(target, -1)  # 장치 사출: 방어 카드는 묻지 않고, 1회 보호막·사출 면역은 막는다. 처치 기록에도 넣지 않는다
	if target.has_left_start:
		info["blocked"] = true
		state.ejection_causes.erase(target.entity_id)
		for member: PlayerPawn in target.stack_members():
			state.ejection_causes.erase(member.entity_id)


## 봇: 지금 게이지에서 잔칫상에 멈추는 값어치에 더할 점수 (막타는 크게, 다음 사람에게 막타를 깔아 주는 3번째는 조금 깎는다).
static func feast_score(state: GameState) -> float:
	match state.feast_stack:
		FEAST_GOAL - 1: return 30.0
		FEAST_GOAL - 2: return -15.0
	return 0.0
