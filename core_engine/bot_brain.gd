# File: res://core_engine/bot_brain.gd
# Class: class_name BotBrain
# Role: AI 봇의 의사결정 휴리스틱(순수 함수). 증강 드래프트·말 선택(점수제)·함정/소환 카드 타일 고르기·개입 카드·러시안 룰렛 멈춤을 판단하며 게임 상태를 바꾸지 않는다
class_name BotBrain
extends RefCounted

## 말 선택 점수표.
const SCORE_GOAL: float = 100.0
const SCORE_CAPTURE: float = 60.0
const SCORE_STOP_SPOT: float = 40.0
const SCORE_ADVANCE: float = 20.0
## 부스터 발판에 멈추면 3칸 더 날아간다.
const SCORE_DASH_PAD: float = 30.0
## 업기: 도착 칸(또는 업기 자석 범위 앞/뒤 1칸)의 내 말과 합류하는 수는 무엇보다 먼저 고른다 (완주 +100·선두 전진을 합친 것보다 크다).
const SCORE_STACK: float = 150.0
## 점프 코너와 반환점 (정확히 멈추면 유리한 칸).
## 턴 시작에 함정·소환 카드를 쓸 확률.
const TRAP_USE_CHANCE: float = 0.6
## 고눈금 개입 기준: 이 값 이상이면 끼어든다.
const HIGH_ROLL: int = 5


# ---------------------------------------------------------------------------
# 말 선택
# ---------------------------------------------------------------------------

## 이동할 말 ID. 선택 가능한 말이 없으면 -1. 점수가 같으면 ID가 낮은 말.
## 사도 포위망 경보가 울린 사람의 말을 잡을 때 더하는 점수.
const SIEGE_BREAK_BONUS: float = 40.0

static func choose_pawn(state: GameState, player_id: int, dice_value: int) -> int:
	var best_id: int = -1
	var best_score: float = -INF
	for pawn: PlayerPawn in state.selectable_pawns(player_id, dice_value):
		var score: float = score_move(state, pawn, dice_value)
		if score > best_score:
			best_score = score
			best_id = pawn.entity_id
	return best_id


## 인형뽑기 (1.5.0, V1_5 3.2)에서 뽑을 인형. 난수를 쓰지 않는다.
## 완주각(소형의 3칸으로 결승) → 소형 / 12칸에 잡을 말이 있으면 대형, 6~8칸이면 중형 / 1위보다 CLAW_CHASE_GAP칸 넘게 뒤지면 대형 / 그 밖에는 중형.
const CLAW_CHASE_GAP: int = 12

static func choose_doll(state: GameState, player_id: int) -> int:
	if _claw_hits(state, player_id, 3, true):
		return ToolClaw.SMALL
	if _claw_hits(state, player_id, 12, false):
		return ToolClaw.LARGE
	for steps: int in [6, 7, 8]:
		if _claw_hits(state, player_id, steps, true) or _claw_hits(state, player_id, steps, false):
			return ToolClaw.MEDIUM
	var leader: int = state.race_leader(player_id)
	if leader != -1 and _remaining(state, player_id) - _remaining(state, leader) > CLAW_CHASE_GAP:
		return ToolClaw.LARGE
	return ToolClaw.MEDIUM


## 이 눈금으로 완주하는 말(goal) 또는 적을 잡는 말이 있는가.
static func _claw_hits(state: GameState, player_id: int, steps: int, goal: bool) -> bool:
	for pawn: PlayerPawn in state.selectable_pawns(player_id, steps):
		var path: Array[int] = MoveExecutor.preview_path(state, pawn, steps)
		if path.is_empty():
			continue
		if goal and path.back() == GameEnums.GOAL_TILE and pawn.can_finish(state):
			return true
		if not goal and has_capturable_enemy(state, pawn, path.back()):
			return true
	return false


## 아직 완주하지 않은 말들의 남은 칸 합.
static func _remaining(state: GameState, player_id: int) -> int:
	var total: int = 0
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if not pawn.is_finished:
			total += state.pawn_progress_distance(pawn)
	return total


## 이 말이 이번 눈금으로 움직일 때의 점수:
## 결승 완주 +100 / 적 말 잡기 +60 / 출발선 외 코너(BoardSpec.bonus_corner_tiles)·빵집에 정확히 멈춤 +40 / 새 말 꺼내기 또는 선두 말 전진 +20.
## 그 외에는 결승에 가까워진 만큼 약간의 가산점을, 눈에 보이는 상대 호텔로 들어가면 감점을 준다.
static func score_move(state: GameState, pawn: PlayerPawn, dice_value: int) -> float:
	var path: Array[int] = MoveExecutor.preview_path(state, pawn, dice_value)
	if path.is_empty():
		return -100.0
	var destination: int = path.back()
	var score: float = 0.0
	if destination == GameEnums.GOAL_TILE and pawn.can_finish(state):
		score += SCORE_GOAL
	elif has_capturable_enemy(state, pawn, destination):
		score += SCORE_CAPTURE + siege_break_bonus(state, pawn.owner_id, destination)
	if destination != GameEnums.GOAL_TILE or not pawn.can_finish(state):
		var tile: TileNode = state.board.get_tile(destination)
		if BoardSpec.bonus_corner_tiles.has(destination) or tile.tile_type == TileNode.TileType.BAKERY:
			score += SCORE_STOP_SPOT
			if BeastForest.active() and tile.tile_type == TileNode.TileType.BAKERY:
				score += BeastForest.feast_score(state)
		elif tile.tile_type == TileNode.TileType.PLAZA:
			score += SCORE_STOP_SPOT * 0.5  # 넷 모두 나에게 이로운 칸 (빵집보다는 덜 확실하다)
	if state.boost_gimmicks and BoardSpec.dash_tiles.has(destination):
		score += SCORE_DASH_PAD
	if would_stack(state, pawn, destination):
		score += SCORE_STACK
	if not pawn.has_left_start or is_front_most(state, pawn):
		score += SCORE_ADVANCE
	var before: int = state.pawn_progress_distance(pawn)
	var after: int = state.board.distance_to_goal(destination, true) + (0 if pawn.can_finish(state) else BoardSpec.tile_count)
	score += float(before - after) * 0.5
	if pawn.is_imprisoned and absi(dice_value) % 2 == 1:
		score -= 30.0
	for step_tile: int in path:
		for attachment: TileAttachment in state.board.get_tile(step_tile).attachments:
			if attachment.attachment_id == "HOTEL" and attachment.owner_id != pawn.owner_id:
				score -= 15.0
	return score


## 이 말이 destination에 멈추면 내 다른 말과 업히는가 (같은 칸, 또는 업기 자석 범위의 앞/뒤 칸). 결승·출발선은 아니다.
static func would_stack(state: GameState, pawn: PlayerPawn, destination: int) -> bool:
	if destination == GameEnums.GOAL_TILE or TempoUp.in_zone_for(state, destination) or pawn.is_imprisoned:
		return false
	for other: PlayerPawn in state.leaders_at(destination):
		if pawn.can_stack_with(other):
			return true
	return MoveExecutor.magnet_target_from(state, pawn, destination) != -1


## 그 타일에 이 말이 잡을 수 있는 적 대표 말이 있는가 (출발선 제외, 잡기 면역 제외).
static func has_capturable_enemy(state: GameState, pawn: PlayerPawn, tile: int) -> bool:
	if tile == GameEnums.GOAL_TILE or MatchPhase.blocks_move_capture(state):
		return false  # HANDOFF-087 초반 보호: 1~3라운드 이동 잡기 보너스 0
	for other: PlayerPawn in state.leaders_at(tile):
		if other.owner_id != pawn.owner_id and not MoveExecutor.is_capture_immune(state, other):
			return true
	return false


## 내 말들 중 결승에 가장 가까이 나가 있는 말인가 (출발한 말만).
static func is_front_most(state: GameState, pawn: PlayerPawn) -> bool:
	return pawn.has_left_start and state.front_pawn_of(pawn.owner_id) == pawn


# ---------------------------------------------------------------------------
# 증강 드래프트
# ---------------------------------------------------------------------------

## offers(증강 ID들) 중 고를 인덱스. 필살기를 가진 기물 지급이 1순위이고, 없으면 윷말·다른 기물·판정 도구 교체·교칙 순으로 고른다.
static func choose_augment(state: GameState, player_id: int, offers: Array[StringName], rng: RandomNumberGenerator) -> int:
	var best: Array[int] = []
	var best_score: float = -INF
	for index: int in offers.size():
		var offered: AugmentDef = AugmentRegistry.get_def(offers[index])
		if not offered.is_available(state, player_id):
			continue  # 제시된 뒤 조건이 바뀌어 지금은 적용되지 않는 증강(예: 보드에 내 말이 없는 초증강)은 고르지 않는다
		var score: float = score_augment(state, player_id, offered)
		if score > best_score + 0.001:
			best_score = score
			best = [index]
		elif absf(score - best_score) <= 0.001:
			best.append(index)
	return best[rng.randi_range(0, best.size() - 1)] if not best.is_empty() else 0


static func score_augment(state: GameState, player_id: int, definition: AugmentDef) -> float:
	match definition.category:
		GameEnums.AugmentCategory.PAWN_EVOLUTION:
			# 필살기를 가진 기물(룩·차·비행기·흑돌)이 1순위, 윷말(잡기 추가 굴림)이 2순위, 나머지 기물은 그다음이다.
			var sub: GameEnums.PawnSubType = PawnCatalog.sub_type_of(definition.payload, definition.units[0])
			if PawnCatalog.skill_of(sub) != &"":
				return 90.0
			if definition.payload == GameEnums.PawnKind.YUT:
				return 75.0
			return 60.0 if _evolved_count(state, player_id) < 2 else 45.0
		GameEnums.AugmentCategory.TOOL_SWAP:
			# 이미 특수 판정 도구가 있으면 다시 바꾸는 이득이 거의 없다: 다른 계열(기물·카드·법전·초증강)을 먼저 고른다
			return 10.0 if AugmentRegistry.has_special_tool(state, player_id) else 50.0
		GameEnums.AugmentCategory.LAW_ENACT:
			return 40.0
		GameEnums.AugmentCategory.SUPER_GAMBLE:
			return super_augment_score(definition.payload)
		GameEnums.AugmentCategory.UTILITY:
			if UtilityAugments.NEW_IDS.has(definition.payload) or definition.payload in [UtilityAugments.RELOAD, UtilityAugments.MOBILIZE]:
				return utility_score(state, player_id, definition.payload)
			# 필살기를 이미 쓴 기물이 있으면 리필·변이가 이득이다
			var spent: bool = state.pawns_of(player_id).any(func(pawn: PlayerPawn) -> bool: return pawn.skill_used and not pawn.is_finished)
			return 65.0 if spent else 45.0
	return 30.0


## 봇의 [범용] 10종 선호: 완주를 앞당기는 것(순보·이동 +1·굴림 운)이 먼저, 판을 뒤섞는 올 픽션은 가장 나중.
## 풀 파워: 봇이 게이지를 놓는 값. 난이도가 높을수록 빨간 끝(UtilityAugments.FULL_POWER_ZONE 이상)을 자주 맞힌다.
const GAUGE_HIT_CHANCE: Dictionary = {0: 0.5, 1: 0.25, 2: 0.35, 3: 0.5, 4: 0.65, 5: 0.8}


static func gauge_power(difficulty: int, rng: RandomNumberGenerator) -> float:
	if rng.randf() < float(GAUGE_HIT_CHANCE.get(BotTemper.ai_level(difficulty), 0.5)):
		return rng.randf_range(UtilityAugments.FULL_POWER_ZONE, 1.0)
	return rng.randf_range(0.2, UtilityAugments.FULL_POWER_ZONE - 0.01)


static func utility_score(state: GameState, player_id: int, effect: StringName) -> float:
	match effect:
		UtilityAugments.CATCH_UP:
			var plan: Array = UtilityAugments.catch_up_plan(state, player_id)
			if plan.size() != 2:
				return 0.0
			var gain: int = state.pawn_progress_distance(plan[0] as PlayerPawn) - state.board.distance_to_goal(int(plan[1]), true)
			return 80.0 if gain >= 8 else 50.0
		UtilityAugments.MOVE_PLUS:
			return 72.0
		UtilityAugments.DRIFT:
			return 66.0
		UtilityAugments.FULL_POWER:
			return 60.0
		UtilityAugments.RELOAD:  # 손패에 오이나 못 쓰는 카드가 많을수록
			var junk: int = (state.hands[player_id] as Array).count(&"JNK_CUKE")
			return 40.0 + 10.0 * junk
		UtilityAugments.MOBILIZE:
			return 50.0 + 12.0 * UtilityAugments.mobilize_pawns(state, player_id).size()
		UtilityAugments.BOUNTY:
			return 58.0
		UtilityAugments.LUCKY_DICE:
			return 62.0
		UtilityAugments.SELECT_SHIELD:
			return 55.0
		UtilityAugments.TRAP_CLEAR1:
			return 55.0 if not UtilityAugments.enemy_traps(state, player_id).is_empty() else 35.0
		UtilityAugments.SHORTEN_GOAL:
			# 내가 레이스에서 앞서 있을 때만 결승선을 당긴다
			return 60.0 if state.race_leader(-1) == player_id else 30.0
		UtilityAugments.HAND_EXPAND:
			return 48.0
		UtilityAugments.EXTRA_TURN:
			return 46.0
		UtilityAugments.CARD_PACK2:
			return 44.0
		UtilityAugments.REROLL_ALL_AUG:
			return 15.0
	return 30.0


## 봇의 초증강 선호: 확실히 이득인 것(영구 가속·카드+호텔·저격·재분배)은 높게, 도박성 짙은 것(판 뒤집기·도박사·캐슬링)은 낮게 본다.
static func super_augment_score(effect: StringName) -> float:
	match effect:
		SuperAugments.DEVIL, SuperAugments.BAKERY, SuperAugments.SNIPER, SuperAugments.RAID:
			return 70.0
		SuperAugments.REDISTRIBUTE, SuperAugments.GUARANTEE, SuperAugments.MINEFIELD, SuperAugments.NITRO:  # 니트로: 길을 막은 칸의 내 말도 날아간다
			return 55.0
		SuperAugments.RUNAWAY:
			return 40.0  # 내 말도 날아갈 수 있는 도박
		SuperAugments.AGITATE:
			return 45.0  # 손패를 전부 버리는 대신 모두의 공격이 한 명에게 간다
		SuperAugments.PACIFIST:
			return 42.0  # 안전하지만 남을 잡을 수 없다
		SuperAugments.NECKLACE:
			return 38.0  # 선두 말이 이번 라운드에 못 끝내면 터진다
		SuperAugments.BLIND_CITY:
			return 25.0  # 혼돈: 내 말도 잡힌다
		SuperAugments.REVERSE_ROUND:
			return 32.0  # 모두가 한 라운드를 잃는다 (1.5.0)
	return 35.0


static func _evolved_count(state: GameState, player_id: int) -> int:
	var count: int = 0
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.kind != GameEnums.PawnKind.BASIC:
			count += 1
	return count


## 진화시킬 기본 말: 가장 앞에 나가 있는(결승에 가까운) 기본 말.
static func choose_evolution_pawn(state: GameState, player_id: int) -> int:
	var best: PlayerPawn = null
	var best_distance: int = 1 << 30
	for pawn: PlayerPawn in state.basic_pawns_of(player_id):
		var distance: int = state.pawn_progress_distance(pawn)
		if distance < best_distance:
			best_distance = distance
			best = pawn
	return best.entity_id if best != null else -1


# ---------------------------------------------------------------------------
# 카드
# ---------------------------------------------------------------------------

## 결승에 가장 가까운 상대 대표 말 (동률이면 낮은 플레이어 번호 = P1 우선). 없으면 null.
static func leading_enemy(state: GameState, player_id: int) -> PlayerPawn:
	var best: PlayerPawn = null
	var best_distance: int = 1 << 30
	for pawn: PlayerPawn in state.pawns:
		if pawn.owner_id == player_id or pawn.is_finished or pawn.carrier != null or not pawn.has_left_start:
			continue
		var distance: int = state.pawn_progress_distance(pawn)
		if distance < best_distance or (distance == best_distance and pawn.owner_id < best.owner_id):
			best_distance = distance
			best = pawn
	return best


## 함정·소환 카드를 놓을 타일. 선두 상대 말 바로 앞 1~4칸의 길목과 출발선 외 코너를 우선하고 (2~3칸 앞이 가장 높다),
## 카드가 허용하는 타일이 하나도 없으면 -1.
static func choose_card_tile(state: GameState, player_id: int, card: BaseCard, rng: RandomNumberGenerator) -> int:
	var scores: Dictionary = {}
	var target: PlayerPawn = leading_enemy(state, player_id)
	if target != null:
		for ahead: int in range(1, 5):
			var path: Array[int] = state.board.calculate_path(target, ahead, RuleContext.new())
			if path.is_empty():
				continue
			var tile: int = path.back()
			var value: float = 60.0 if ahead == 2 or ahead == 3 else 50.0
			scores[tile] = maxf(float(scores.get(tile, 0.0)), value)
	for corner: int in BoardSpec.bonus_corner_tiles:
		scores[corner] = float(scores.get(corner, 0.0)) + 20.0 if scores.has(corner) else 30.0
	var best: Array[int] = []
	var best_score: float = -INF
	for tile: int in scores:
		if not card.is_legal(state, player_id, {"tile": tile}):
			continue
		var score: float = scores[tile]
		if score > best_score:
			best_score = score
			best = [tile]
		elif score == best_score:
			best.append(tile)
	if best.is_empty():
		var any: Array[int] = []
		for tile: int in BoardSpec.tile_count:
			if card.is_legal(state, player_id, {"tile": tile}):
				any.append(tile)
		return any[rng.randi_range(0, any.size() - 1)] if not any.is_empty() else -1
	return best[rng.randi_range(0, best.size() - 1)]


## 내 턴 시작에 쓸 카드 하나: {"card_id": StringName, "params": Dictionary}. 쓸 카드가 없으면 빈 Dictionary.
## tried: 이번 턴에 이미 검토한 카드 ID (같은 카드를 두 번 검토하지 않는다). 검토한 카드는 tried에 추가된다.
static func plan_turn_card(state: GameState, player_id: int, tried: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if state.is_banned(player_id):
		return {}  # 알고리즘 밴: 카드를 낼 수 없다
	var hand: Array = state.hands[player_id]
	for card_id: StringName in hand:
		if tried.has(card_id):
			continue
		var card: BaseCard = CardRegistry.get_card(card_id)
		if not card.is_playable_in(TurnManager.State.PHASE_TURN_BEGIN) or SuperStatus.card_blocked(state, player_id, card_id):
			continue
		tried[card_id] = true
		var plan: Dictionary = _plan_one_turn_card(state, player_id, card, rng)
		if not plan.is_empty():
			return plan
	return {}


static func _plan_one_turn_card(state: GameState, player_id: int, card: BaseCard, rng: RandomNumberGenerator) -> Dictionary:
	match card.card_id:
		&"ACT_04":  # 긴급 로켓 부스터: 굴림 +3, 역주행 중이 아니면 60%
			if state.reverse_move_rounds_left == 0 and not SuperStatus.reverse_active(state) and rng.randf() < 0.6:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_02":  # 뱅! 저격: 선두 말이 결승에 가장 가까운 상대를 70%
			var victims: Array[int] = BangCommand.target_players(state, player_id)
			if not victims.is_empty() and rng.randf() < 0.7:
				var best_player: int = victims[0]
				for victim: int in victims:
					if state.pawn_progress_distance(state.front_pawn_of(victim)) < state.pawn_progress_distance(state.front_pawn_of(best_player)):
						best_player = victim
				return {"card_id": card.card_id, "params": {"target_player": best_player}}
		&"ACT_09", &"ACT_09A", &"ACT_09B", &"ACT_09C", &"ACT_09D", &"ACT_09E", &"ACT_09F", &"ACT_09G":  # 일기토: 상대가 있으면 55%, 가장 앞선 상대에게
			var duel_target: int = DuelRules.default_target(state, player_id)
			if duel_target != -1 and rng.randf() < 0.55:
				return {"card_id": card.card_id, "params": {"target_player": duel_target}}
		&"ACT_03":  # 우노 +4: 다음 차례의 선두 말이 보드 위에 있고 50%
			if card.could_play(state, player_id) and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_07":  # 무너지는 탑: 남의 설치물이 가장 많은 변 (내 설치물보다 많을 때)
			var best_side: int = -1
			var best_gain: int = 0
			for side: int in 4:
				var gain: int = 0
				for tile: int in TowerCommand.side_tiles(side):
					for attachment: TileAttachment in state.board.get_tile(tile).attachments:
						if attachment.owner_id != player_id and not visible_trap(state, attachment):
							continue  # 남이 숨긴 함정은 사람처럼 봇도 모른다 (함정 공개 규칙이면 안다)
						gain += 1 if attachment.owner_id != player_id else -1
				if gain > best_gain:
					best_gain = gain
					best_side = side
			if best_side != -1 and rng.randf() < 0.7:
				return {"card_id": card.card_id, "params": {"side": best_side}}
		&"ACT_08":  # 운명의 수레바퀴: 내 뒤처진 말과 앞선 적 말을 바꿔서 크게 이득일 때
			var enemy_front: PlayerPawn = TarotEffects.leading_enemy(state, player_id)
			var mine_back: PlayerPawn = TarotEffects.trailing_own(state, player_id)
			if enemy_front == null:
				return {}
			if mine_back == null:
				if state.pawn_progress_distance(enemy_front) <= 10 and rng.randf() < 0.6:
					return {"card_id": card.card_id, "params": {}}
			elif state.pawn_progress_distance(mine_back) - state.pawn_progress_distance(enemy_front) >= 6:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_06":  # 이의 있음!: 목표에 가장 가까운 상대의 특수 승리 기록을 지운다
			var best_choice: Dictionary = {}
			var best_ratio: float = 0.5
			for choice: Dictionary in CardObjection.choices(state):
				var target: int = int(choice["target_player"])
				if target == player_id:
					continue
				var law: VictoryLaw = LawRegistry.create(choice["law_id"]) as VictoryLaw
				var ratio: float = float(law.progress(state, target)) / float(law.goal())
				if ratio > best_ratio:
					best_ratio = ratio
					best_choice = choice
			if not best_choice.is_empty():
				return {"card_id": card.card_id, "params": best_choice}
		&"ACT_10":  # 빠루: 앞 3칸에 적 말이 있으면
			for tile: int in CrowbarCommand.reach_tiles(state, player_id):
				for leader: PlayerPawn in state.leaders_at(tile):
					if leader.owner_id != player_id and leader.has_left_start:
						return {"card_id": card.card_id, "params": {}}
		&"ACT_11":  # 밑장빼기: 최대 눈금
			if card.could_play(state, player_id) and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {"steps": CardStatus.MAX_STEPS}}
		&"ACT_12":  # 더 월드: 바로 쓴다
			if card.could_play(state, player_id):
				return {"card_id": card.card_id, "params": {}}
		&"ACT_16":  # 기억상실빔: 내 보드 위 말 바로 뒤(6칸 안)에 적 말이 있으면
			if card.could_play(state, player_id) and _enemy_close_behind(state, player_id, 6) and rng.randf() < 0.6:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_17":  # 강화 망치: 반쯤은 바로 쓴다
			if card.could_play(state, player_id) and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_13":  # 슈팡 특급 배송: 반환점까지의 빈 칸 중 가장 앞선 칸으로 (지금보다 앞일 때만)
			var traveler: PlayerPawn = DoorCommand.traveler(state, player_id)
			if traveler != null and rng.randf() < 0.6:
				var best_tile: int = -1
				var best_distance: int = state.pawn_progress_distance(traveler)
				for tile: int in BoardSpec.tile_count:
					if DoorCommand.is_target_tile(state, tile) and state.board.distance_to_goal(tile, true) < best_distance:
						best_distance = state.board.distance_to_goal(tile, true)
						best_tile = tile
				if best_tile != -1:
					return {"card_id": card.card_id, "params": {"tile": best_tile}}
		&"ACT_18", &"ACT_19", &"ACT_20":  # 방해령 삼총사: 방해령 허리케인 포스!!가 법전에 걸려 있으면 승리 재료라 모아 둔다. 아니면 쓸 수 있을 때 바로 써서 방해한다
			# 컴퓨터 대전(사람 자리가 있는 판)에서는 들고 있지 않고 바로 쓴다 (사람이 방해령을 모을 수 있게 덱에서 빨리 돌려 준다). 그 밖의 판은 예전처럼 반쯤만 쓴다.
			var use_chance: float = 1.0 if not state.pacing_humans.is_empty() else 0.5
			if state.rulebook.has_law(SpecialVictory.HURRICANE_LAW) or not card.could_play(state, player_id) or rng.randf() >= use_chance:
				return {}
			if card.card_id == &"ACT_18":  # 베루: 가장 앞선 적 말
				var shove: Array[PlayerPawn] = HauntCommand.shove_targets(state, player_id)
				shove.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool: return state.pawn_progress_distance(a) < state.pawn_progress_distance(b))
				return {"card_id": card.card_id, "params": {"pawn_id": shove[0].entity_id}}
			if card.card_id == &"ACT_19":  # 사리: 가장 앞선 내 말 (한 칸 더 앞으로)
				var pull: Array[PlayerPawn] = HauntCommand.pull_targets(state, player_id)
				pull.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool: return state.pawn_progress_distance(a) < state.pawn_progress_distance(b))
				return {"card_id": card.card_id, "params": {"pawn_id": pull[0].entity_id}}
			var foe: int = state.race_leader(player_id)  # 메죵: 선두 상대
			if foe != -1 and HauntCommand.penalty_targets(state, player_id).has(foe):
				return {"card_id": card.card_id, "params": {"target_player": foe}}
		&"ACT_21":  # 펭짱 8호: 내 말에서 여러 각도·세기로 겨눠 보고 가장 많은 적 말을 맞히는 샷 (60%)
			var best_shot: Dictionary = {}
			var best_hits: int = 0
			for origin: PlayerPawn in PenguinCommand.origins(state, player_id):
				for attempt: int in 24:
					var angle: float = rng.randf_range(-PI, PI)
					var power: float = rng.randf_range(0.3, 1.0)
					var hit_count: int = (PawnSkills.shot_result(state, origin, angle, power)["hits"] as Array).size()
					if hit_count > best_hits:
						best_hits = hit_count
						best_shot = {"pawn_id": origin.entity_id, "angle": angle, "power": power}
			if best_hits > 0 and rng.randf() < 0.6:
				return {"card_id": card.card_id, "params": best_shot}
		&"ACT_22":  # 긴급 엄폐: 가장 앞선 내 말에 박스를 씌운다 (반쯤)
			var covered: Array[PlayerPawn] = CoverCommand.targets(state, player_id)
			if not covered.is_empty() and rng.randf() < 0.5:
				covered.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool: return state.pawn_progress_distance(a) < state.pawn_progress_distance(b))
				return {"card_id": card.card_id, "params": {"pawn_id": covered[0].entity_id}}
		&"ACT_14", &"ACT_15", &"ACT_23":  # 밴·스킵·해킹: 선두 상대에게
			var leader_player: int = state.race_leader(player_id)
			if leader_player != -1 and card.is_legal(state, player_id, {"target_player": leader_player}) and rng.randf() < 0.6:
				return {"card_id": card.card_id, "params": {"target_player": leader_player}}
		&"ACT_24":  # 피라 대출: 결승선이 가까운 말이 있을 때 한 방 (빚이 없을 때만, 반쯤)
			if card.could_play(state, player_id) and _leader_near_goal(state, player_id, 12) and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_32":  # 그림자 분신술 (1.4.0): 보드 위에 내 말이 2개 이상이면 (반쯤)
			var out: int = 0
			for mine: PlayerPawn in state.pawns_of(player_id):
				if mine.has_left_start and not mine.is_finished:
					out += 1
			if out >= 2 and card.could_play(state, player_id) and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {}}
		&"ACT_28":  # 변신! (1.4.0): 따라 할 카드를 그 카드처럼 고른다 (없으면 카드 2장이라 바로 쓴다)
			var copied: StringName = CardMimic.source(state, player_id)
			if copied == &"":
				return {"card_id": card.card_id, "params": {}} if rng.randf() < 0.7 else {}
			var plan: Dictionary = _plan_one_turn_card(state, player_id, CardRegistry.get_card(copied), rng)
			if plan.is_empty():
				return {}
			return {"card_id": card.card_id, "params": plan.get("params", {})}
		&"ACT_36":  # 핵폭탄 (1.4.0): 지금 적 말이 몰린 곳 옆 빈 칸에 예고 (내 말이 더 많이 휘말리면 쓰지 않는다)
			var best_tile: int = -1
			var best_score: int = 0
			for tile: int in range(1, BoardSpec.tile_count):
				if not CardNuke.is_target_tile(state, tile):
					continue
				var score: int = 0
				for at: int in CardNuke.blast_tiles(tile):
					for leader: PlayerPawn in state.leaders_at(at):
						if leader.has_left_start:
							score += leader.stack_members().size() * (-2 if leader.owner_id == player_id else 1)
				if score > best_score:
					best_score = score
					best_tile = tile
			if best_tile != -1 and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {"tile": best_tile}}
		&"ACT_29":  # OMR 밀려 쓰기 (1.5.0): 내 이득이 큰 방향으로 (사출 > 1칸)
			var best_direction: int = 0
			var best_shift: float = 0.0
			for direction: int in [1, -1]:
				var value: float = mass_shift_value(state, player_id, MassShift.OMR, direction)
				if card.is_legal(state, player_id, {"direction": direction}) and value > best_shift:
					best_shift = value
					best_direction = direction
			if best_direction != 0 and rng.randf() < (0.8 if best_shift >= 5.0 else 0.35):
				return {"card_id": card.card_id, "params": {"direction": best_direction}}
		&"ACT_34":  # 옥상으로 따라와! (1.5.0): 적 말을 가장 많이 날리는 코너
			var best_corner: int = -1
			var best_haul: float = 3.0
			for corner: int in BoardSpec.bonus_corner_tiles:
				if not CardRooftop.is_target_tile(state, corner):
					continue
				var haul: float = mass_shift_value(state, player_id, MassShift.ROOFTOP, corner)
				if haul > best_haul:
					best_haul = haul
					best_corner = corner
			if best_corner != -1 and rng.randf() < 0.75:
				return {"card_id": card.card_id, "params": {"tile": best_corner}}
		&"ACT_30":  # 트릭 (1.5.0): 가장 앞선 상대의 다음 차례 도구를 바꾼다
			var tricked: Array[int] = ToolTrickCommand.targets(state, player_id)
			var front_runner: int = state.race_leader(player_id)
			if not tricked.is_empty() and rng.randf() < 0.5:
				return {"card_id": card.card_id, "params": {"target_player": front_runner if tricked.has(front_runner) else tricked[0]}}
		&"ACT_31":  # 서버 롤백 (1.4.0): 손패가 가장 많은 상대의 방어 카드부터 (D1)
			var victims: Array[int] = CardRollback.targets(state, player_id)
			if not victims.is_empty() and rng.randf() < 0.6:
				victims.sort_custom(func(a: int, b: int) -> bool: return (state.hands[a] as Array).size() > (state.hands[b] as Array).size())
				return {"card_id": card.card_id, "params": {"target_player": victims[0], "card_index": CardRollback.preferred_index(state, victims[0])}}
		&"ACT_25":
			return {}  # 회유책: 차례 시작 창에서만 (BotController가 쓴다)
		&"ACT_26":  # 수은 가드: 가장 앞선 내 말에 (반쯤)
			var coated: Array[PlayerPawn] = CardMercury.targets(state, player_id)
			if not coated.is_empty() and rng.randf() < 0.5:
				coated.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool: return state.pawn_progress_distance(a) < state.pawn_progress_distance(b))
				return {"card_id": card.card_id, "params": {"pawn_id": coated[0].entity_id}}
		&"CNT_01", &"CNT_02", &"CNT_03", &"CNT_04", &"CNT_05", &"CNT_06", &"CNT_07", &"CNT_08", &"CNT_09", &"CNT_10", &"CNT_11":
			return {}  # 방어 카드는 공격당했을 때만
		_:
			if rng.randf() >= TRAP_USE_CHANCE:
				return {}
			if card.needs_tile() and PacingDirector.install_would_win_law(state, player_id):
				return {}  # 히든 법전 브레이크: 11라운드 전에는 부동산 재벌을 끝내는 설치를 아낀다
			if card.needs_tile():
				var tile: int = choose_card_tile(state, player_id, card, rng)
				if tile != -1:
					return {"card_id": card.card_id, "params": {"tile": tile}}
			elif card.is_legal(state, player_id, {}):
				return {"card_id": card.card_id, "params": {}}
	return {}


## 단체 이동 카드(OMR·옥상)를 냈을 때의 어림 이득: 옮겨지는 칸 수 + 겹쳐서 날아갈 말 (내 말의 손해는 뺀다). 상태를 바꾸지 않는다.
static func mass_shift_value(state: GameState, player_id: int, kind: StringName, spot: int) -> float:
	var value: float = 0.0
	var moves: Array[Dictionary] = MassShift.plan(state, kind, spot)
	for entry: Dictionary in moves:
		var pawn: PlayerPawn = state.get_pawn(int(entry["pawn"]))
		var to: int = int(entry["to"]) if int(entry["to"]) != GameEnums.GOAL_TILE else BoardSpec.tile_count + 6
		var gain: float = float(to - int(entry["from"])) * pawn.stack_members().size()
		value += gain if pawn.owner_id == player_id else -gain / maxf(state.player_ids.size() - 1, 1.0)
	if MatchPhase.blocks_move_capture(state) or SuperStatus.pacifist_active(state, player_id) or state.amnesia_active():
		return value
	var landing: Dictionary = {}
	for leader: PlayerPawn in MassShift.track_leaders(state):
		landing[leader] = leader.current_tile_idx
	for entry: Dictionary in moves:
		landing[state.get_pawn(int(entry["pawn"]))] = int(entry["to"])
	for mine: PlayerPawn in landing:
		if mine.owner_id != player_id or int(landing[mine]) == GameEnums.GOAL_TILE:
			continue
		for other: PlayerPawn in landing:
			if other.owner_id != player_id and landing[other] == landing[mine] and other.current_tile_idx != mine.current_tile_idx:
				value += (4.0 + other.current_tile_idx * 0.3) * other.stack_members().size()
	return value


## 개입 창(지금은 피해를 입은 뒤의 RESOLUTION 창뿐)에서 이 봇이 낼 카드 하나. 없으면 빈 Dictionary.
## roll_value: 방금 확정된 눈금 (INTERRUPT_ROLL에서만 의미 있음). actor_is_bot: 지금 턴인 플레이어가 봇인가.
static func plan_window_card(state: GameState, player_id: int, phase: int, roll_value: int, actor_is_bot: bool, current_player: int, tried: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	if state.is_banned(player_id):
		return {}
	var hand: Array = state.hands[player_id]
	for card_id: StringName in hand:
		if tried.has(card_id):
			continue
		var card: BaseCard = CardRegistry.get_card(card_id)
		if not card.is_playable_in(phase) or SuperStatus.card_blocked(state, player_id, card_id):
			continue
		tried[card_id] = true
		if card.category != GameEnums.CardCategory.COUNTER and card.could_play(state, player_id):
			return {"card_id": card.card_id, "params": {}}
	return {}


## 방어 대기에서 봇이 낼 방어 카드: 되갚는 카드를 먼저 고르고(거울의 힘 > 우노 리버스 > 도굴꾼 > 싸이크론 > 포고령 > 빗나감),
## 바이츠 더 더스트는 앞서 나간 말을 잃었을 때만 쓴다. 쓰지 않으면 빈 값.
const COUNTER_PREFERENCE: Array[StringName] = [&"CNT_02", &"CNT_03", &"CNT_11", &"CNT_07", &"CNT_05", &"CNT_06", &"CNT_10", &"CNT_09", &"CNT_08", &"CNT_04", &"CNT_01"]


static func choose_counter(state: GameState, player_id: int, cards: Array, entry: Dictionary, _rng: RandomNumberGenerator) -> StringName:
	# 단체 이동 카드 (1.5.0): 1칸 밀린 정도에는 방어 카드를 쓰지 않고, 이대로 두면 출발선으로 날아갈 때만 막는다
	if not state.mass_pending.is_empty() and MassShift.CARD_IDS.values().has(StringName(entry.get("card_id", &""))) \
			and not MassShift.doomed(state).any(func(pawn: PlayerPawn) -> bool: return pawn.owner_id == player_id):
		return &""
	for card_id: StringName in COUNTER_PREFERENCE:
		if not cards.has(card_id):
			continue
		if card_id == &"CNT_01":
			var lost: int = 0
			for pawn_id: Variant in (entry.get("pawns", {}) as Dictionary).keys():
				var saved: Dictionary = entry["pawns"][pawn_id]
				lost += BoardSpec.tile_count - state.board.distance_to_goal(int(saved["tile"]), bool(saved["started"]))
			if lost < BoardSpec.side:
				continue
		return card_id
	return &""


# ---------------------------------------------------------------------------
# 판정 도구
# ---------------------------------------------------------------------------

## 러시안 룰렛: 빈 총을 pull_target번 당겼으면(누적 칸수 기준) 멈춘다. pull_target은 보통 2~3.
## 해적 룰렛: 구멍이 더 많고(8개 중 1개) 한 번에 +2칸이라 칼을 pull_target+1개(3~4개, 6~8칸) 꽂으면 멈춘다.
static func should_stop_roulette(tool: BaseJudgmentTool, pull_target: int) -> bool:
	if not tool.has_pending_state():
		return false
	if tool is ToolPirateRoulette:
		return (tool as ToolPirateRoulette).swords >= pull_target + 1
	if tool is ToolCrocRoulette:  # 악어: 3번 누르고 멈춘다 (EV 최적, 쉬움은 2번, V1_4 10.2 B3)
		return (tool as ToolCrocRoulette).pressed.size() >= pull_target
	if tool is ToolSodaShake:  # 탄산캔: 2번 흔들고 딴다 (EV 최적, 쉬움은 1번)
		return (tool as ToolSodaShake).shakes >= pull_target
	if not (tool is ToolRussianRoulette):
		return false
	return (tool as ToolRussianRoulette).accumulated >= ToolRussianRoulette.STEPS_PER_EMPTY * pull_target


## 야추 다이스: 가장 많이 겹친 눈금(동률이면 높은 눈금)을 고정한다. 겹친 게 없으면 가장 긴 연속 숫자, 그것도 없으면 가장 높은 주사위 하나를 고정한다.
static func yacht_keep_mask(dice: Array) -> Array[bool]:
	var counts: Dictionary = {}
	for face: Variant in dice:
		counts[int(face)] = int(counts.get(int(face), 0)) + 1
	var best_face: int = 0
	var best_count: int = 0
	for face: Variant in counts.keys():
		var count: int = int(counts[face])
		if count > best_count or (count == best_count and int(face) > best_face):
			best_count = count
			best_face = int(face)
	var keep_faces: Dictionary = {}
	if best_count >= 2:
		keep_faces[best_face] = true
	else:
		var faces: Array[int] = []
		for face: Variant in counts.keys():
			faces.append(int(face))
		faces.sort()
		var run: Array[int] = []
		var current: Array[int] = []
		for face: int in faces:
			if not current.is_empty() and face == current[-1] + 1:
				current.append(face)
			else:
				current = [face]
			if current.size() > run.size():
				run = current.duplicate()
		if run.size() >= 3:
			for face: int in run:
				keep_faces[face] = true
		else:
			keep_faces[faces[-1]] = true
	var mask: Array[bool] = []
	var kept_faces: Dictionary = {}
	for face: Variant in dice:
		# 연속 숫자 노림에서는 같은 눈금을 한 개씩만 고정한다
		var keep: bool = keep_faces.has(int(face)) and (best_count >= 2 or not kept_faces.has(int(face)))
		if keep:
			kept_faces[int(face)] = true
		mask.append(keep)
	return mask


## 야추: 다시 굴릴 횟수가 없거나 이미 7칸 이상 족보(스트레이트·풀하우스·포카드·야추)면 확정한다.
static func should_stop_yacht(tool: BaseJudgmentTool) -> bool:
	if not (tool is ToolYacht) or not tool.has_pending_state():
		return false
	var yacht: ToolYacht = tool as ToolYacht
	return yacht.rerolls_left <= 0 or int(ToolYacht.evaluate(yacht.dice)["steps"]) >= ToolYacht.STEPS_SMALL_OR_FULL


## 홀덤 (1.3.1): 스트레이트 이상(10칸)이면 교환하지 않는다.
static func should_stand_holdem(tool: BaseJudgmentTool) -> bool:
	return tool is ToolHoldem and tool.has_pending_state() and ToolHoldem.steps_for(ToolHoldem.evaluate((tool as ToolHoldem).cards)) >= 10


## 홀덤 교환: 같은 숫자가 겹친 카드는 남긴다. 겹친 게 없으면 같은 문양 4장(플러시 노림), 그것도 없으면 가장 높은 카드 2장만 남긴다.
static func holdem_keep_mask(cards: Array) -> Array[bool]:
	var ranks: Dictionary = {}
	var suits: Dictionary = {}
	for card: Variant in cards:
		ranks[int(card) % 13] = int(ranks.get(int(card) % 13, 0)) + 1
		suits[int(card) / 13] = int(suits.get(int(card) / 13, 0)) + 1
	var mask: Array[bool] = []
	var paired: bool = false
	for card: Variant in cards:
		var keep: bool = int(ranks[int(card) % 13]) >= 2
		paired = paired or keep
		mask.append(keep)
	if paired:
		return mask
	for suit: Variant in suits.keys():
		if int(suits[suit]) >= 4:
			mask = []
			for card: Variant in cards:
				mask.append(int(card) / 13 == int(suit))
			return mask
	var order: Array[int] = []
	for index: int in cards.size():
		order.append(index)
	order.sort_custom(func(a: int, b: int) -> bool: return int(cards[a]) % 13 > int(cards[b]) % 13)
	mask = []
	for index: int in cards.size():
		mask.append(order.find(index) < 2)
	return mask


## 블랙잭: 합계 16 이하면 히트, 17 이상이면 스탠드.
static func should_hit_blackjack(tool: BaseJudgmentTool) -> bool:
	return tool is ToolBlackjack and tool.has_pending_state() and ToolBlackjack.total_of((tool as ToolBlackjack).cards) <= 16


# ---------------------------------------------------------------------------
# 1회용 필살기
# ---------------------------------------------------------------------------

## 필살기를 쓸 가치가 이 기준 이상이면 사용한다.
const SKILL_USE_THRESHOLD: float = 12.0
const SHOT_ANGLE_STEPS: int = 24
const SHOT_POWERS: Array[float] = [0.35, 0.65, 1.0]


## 이 기물이 결승까지 온 거리(클수록 앞선 말). 업힌 말은 함께 센다.
## 사도 포위망 경보가 울린 사람의 말은 잡으면 포위망을 깰 수 있어 값을 크게 올린다 (필살기 표적도 같은 값을 쓴다).
static func pawn_progress(state: GameState, pawn: PlayerPawn) -> float:
	var total: float = 0.0
	for member: PlayerPawn in pawn.stack_members():
		total += maxf(0.0, float(BoardSpec.tile_count - state.pawn_progress_distance(member)))
	if SpecialVictory.siege_armed(state, pawn.owner_id):
		total += SIEGE_BREAK_BONUS
	return total


## 이 칸의 적 말을 잡으면 사도 포위망 경보를 깰 수 있으면 보너스 (1.01: 경보 뒤 한 바퀴 동안 견제할 기회).
static func siege_break_bonus(state: GameState, player_id: int, tile: int) -> float:
	for other: PlayerPawn in state.leaders_at(tile):
		if other.owner_id != player_id and SpecialVictory.siege_armed(state, other.owner_id):
			return SIEGE_BREAK_BONUS
	return 0.0


## 내 필살기 중 지금 쓸 만한 것 하나: {"pawn_id": int, "params": Dictionary, "value": float}. 없으면 빈 Dictionary.
## threshold: 쓰는 최소 가치 (난이도가 높으면 낮춰 더 적극적으로 쓴다).
static func plan_skill(state: GameState, player_id: int, threshold: float = SKILL_USE_THRESHOLD) -> Dictionary:
	var best: Dictionary = {}
	var best_value: float = threshold
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if not PawnSkills.is_ready(pawn):
			continue
		var option: Dictionary = skill_option(state, pawn)
		if not option.is_empty() and float(option["value"]) > best_value:
			best_value = float(option["value"])
			best = {"pawn_id": pawn.entity_id, "params": option["params"], "value": option["value"]}
	return best


static func skill_option(state: GameState, pawn: PlayerPawn) -> Dictionary:
	match PawnCatalog.skill_of(pawn.sub_type()):
		&"charge": return _charge_option(state, pawn)
		&"shoot": return _shoot_option(state, pawn)
		&"warp": return _warp_option(state, pawn)
		&"castle": return _castle_option(state, pawn)
		&"drop": return _drop_option(state, pawn)
		&"fianchetto":
			var corner: int = PawnSkills.fianchetto_tile(pawn)
			if corner == -1:
				return {}
			return {"params": {}, "value": float(state.pawn_progress_distance(pawn) - state.board.distance_to_goal(corner, true))}
		&"bank_shot":
			var route: Array[int] = PawnSkills.bank_shot_path(state, pawn)
			if route.is_empty():
				return {}
			var target: float = 0.0
			for leader: PlayerPawn in state.leaders_at(route.back()):
				if leader.owner_id != pawn.owner_id and not MoveExecutor.is_capture_immune(state, leader):
					target += pawn_progress(state, leader)
			return {"params": {}, "value": target + float(route.size())} if target > 0.0 else {}
		&"arrow_shot":
			var rear: int = PawnSkills.rear_tile(state, pawn)
			if rear == -1:
				return {}
			var arrow: float = 0.0
			for leader: PlayerPawn in state.leaders_at(rear):
				if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
					arrow += pawn_progress(state, leader)
			return {"params": {}, "value": arrow} if arrow > 0.0 else {}
		&"warrior_slash":
			var ahead: Array[int] = PawnSkills.slash_path(state, pawn)
			if ahead.is_empty():
				return {}
			var cut: float = 0.0
			for leader: PlayerPawn in state.leaders_at(ahead.back()):
				if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
					cut += pawn_progress(state, leader)
			return {"params": {}, "value": cut + 1.0} if cut > 0.0 else {}
		&"cannon", &"fireball":
			var target: int = PawnSkills.cannon_tile(state, pawn)
			if target == -1:
				return {}
			var shot: float = 0.0
			for leader: PlayerPawn in state.leaders_at(target):
				if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
					shot += pawn_progress(state, leader)
			return {"params": {}, "value": shot} if shot > 0.0 else {}
		&"keima_jump":
			var jump: Array[int] = PawnSkills.keima_path(state, pawn)
			if jump.is_empty():
				return {}
			var prey: float = 0.0
			for leader: PlayerPawn in state.leaders_at(jump.back()):
				if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
					prey += pawn_progress(state, leader)
			return {"params": {}, "value": prey + float(jump.size())} if prey > 0.0 else {}
		&"knight_guard", &"stealth":
			# 이번 차례에 지나갈 앞쪽 6칸에 보이는 남의 함정이 있으면 쓴다
			var traps: int = 0
			for tile: int in state.board.calculate_path(pawn, 6, RuleContext.new()):
				for attachment: TileAttachment in state.board.get_tile(tile).attachments:
					if attachment.owner_id != pawn.owner_id and visible_trap(state, attachment):
						traps += 1
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 2.0 * float(traps)} if traps > 0 else {}
		&"slash", &"horse", &"back_kick":
			var hits: float = 0.0
			for tile: int in PawnSkills.strike_tiles(pawn, PawnCatalog.skill_of(pawn.sub_type())):
				for leader: PlayerPawn in state.leaders_at(tile):
					if leader.owner_id != pawn.owner_id and leader.has_left_start:
						hits += pawn_progress(state, leader)
			return {"params": {}, "value": hits} if hits > 0.0 else {}
		&"quake":
			var hostile: int = 0  # 보이는 남의 설치물만 센다 (남이 숨긴 함정은 모른다)
			var mine: int = 0
			for tile: int in PawnSkills.quake_tiles(pawn):
				for attachment: TileAttachment in state.board.get_tile(tile).attachments:
					if attachment.owner_id == pawn.owner_id:
						mine += 1
					elif visible_trap(state, attachment):
						hostile += 1
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 4.0 * float(hostile - mine)} if hostile > mine else {}
		&"hotel":
			var own_hotel: bool = state.board.get_tile(pawn.current_tile_idx).attachments.any(func(a: TileAttachment) -> bool: return a.attachment_id == "HOTEL" and a.owner_id == pawn.owner_id)
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if not own_hotel else {}
		&"plant_mine", &"cucumber":
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if not state.board.get_tile(pawn.current_tile_idx).has_trap() else {}
		&"extra_roll":
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 2.0}  # 한 번 더!: 굴리기 전에 바로 쓴다
		&"jelly_snack":  # 손패가 넉넉하면 1칸 손해를 감수하고 카드 2장
			var room: int = state.hand_limit(pawn.owner_id) - (state.hands.get(pawn.owner_id, []) as Array).size()
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if room >= 2 else {}
		&"sugar_recoat", &"pudding_rush":
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0}
		&"domino_push":  # 미니 장난감 (1.4.0 M5): 앞 칸의 적을 밀 때만 (아군은 그대로 둔다)
			var pushed: PlayerPawn = ToyPawns.push_target(state, pawn)
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if pushed != null and pushed.owner_id == pawn.owner_id else {}
		&"wall_bounce":
			var landing: int = ToyPawns.bounce_tile(state, pawn)
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if landing != -1 and not state.board.get_tile(landing).has_trap() else {}
		&"full_spin":
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 2.0} if ToySkillCommand.available(state, pawn, &"full_spin") else {}
		&"brick_join":
			var leader: PlayerPawn = ToyPawns.join_leader(state, pawn)
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if leader != null and state.pawn_progress_distance(leader) + 3 < state.pawn_progress_distance(pawn) else {}
		&"erase_cover", &"ddakji_slam", &"boomerang_orbit":  # 문방구·캠핑 (1.5.0 M3): 가장 많이 나아간, 처치할 수 있는 적
			var strike: StringName = PawnCatalog.skill_of(pawn.sub_type())
			var prey_id: int = -1
			var best_prey: float = 0.0
			for enemy: PlayerPawn in V150SkillCommand.targets(state, pawn, strike):
				if strike != &"ddakji_slam" and MoveExecutor.is_capture_immune(state, enemy):
					continue
				var worth: float = pawn_progress(state, enemy)
				if worth > best_prey:
					best_prey = worth
					prey_id = enemy.entity_id
			return {"params": {"target": prey_id}, "value": best_prey} if prey_id != -1 else {}
		&"polarity_flip":  # 앞의 적을 밀어 주는 손해보다 뒤의 추격을 떼어 놓는 이득이 클 때만
			var gain: int = 0
			for push: Array in StationeryPawns.polarity_moves(state, pawn):
				gain += (push[0] as PlayerPawn).current_tile_idx - int(push[1])
			return {"params": {}, "value": SKILL_USE_THRESHOLD + float(gain)} if gain > 0 else {}
		&"paper_pin":  # 결승선에 가까운 적의 발을 묶는다
			var runners: Array[PlayerPawn] = V150SkillCommand.targets(state, pawn, &"paper_pin")
			return {"params": {"target": runners[0].entity_id}, "value": SKILL_USE_THRESHOLD + 1.0} if not runners.is_empty() and state.pawn_progress_distance(runners[0]) <= 12 else {}
		&"campfire_leap":
			var leap: int = CampingPawns.leap_tile(state, pawn)
			return {"params": {}, "value": SKILL_USE_THRESHOLD + 1.0} if leap - pawn.current_tile_idx >= 3 and not state.board.get_tile(leap).attachments.any(func(a: TileAttachment) -> bool: return a.owner_id != pawn.owner_id and visible_trap(state, a)) else {}
		&"acorn_throw":
			var thrown: Array[PlayerPawn] = V150SkillCommand.targets(state, pawn, &"acorn_throw")
			return {"params": {"target": thrown.back().entity_id}, "value": SKILL_USE_THRESHOLD + 1.0} if not thrown.is_empty() else {}
		&"camp_call":
			var campers: Array[PlayerPawn] = V150SkillCommand.targets(state, pawn, &"camp_call")
			return {"params": {"target": campers[0].entity_id}, "value": SKILL_USE_THRESHOLD + 1.5} if not campers.is_empty() else {}
		&"macaron_call":
			var waiting: Array[PlayerPawn] = PawnSkills.drop_partners(state, pawn)
			if waiting.is_empty():
				return {}
			var value: float = SKILL_USE_THRESHOLD + 1.5
			for leader: PlayerPawn in state.leaders_at(PawnSkills.snack_back_tile(state, pawn)):
				if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
					value += pawn_progress(state, leader)
			return {"params": {"partner": waiting[0].entity_id}, "value": value}
	return {}


## 내 보드 위 말의 뒤 within칸 안에 적 말이 있는가 (기억상실빔을 쓸 만한가).
static func _enemy_close_behind(state: GameState, player_id: int, within: int) -> bool:
	for mine: PlayerPawn in state.pawns_of(player_id):
		if not mine.has_left_start or mine.is_finished:
			continue
		var my_distance: int = state.pawn_progress_distance(mine)
		for other: PlayerPawn in state.pawns:
			if other.owner_id == player_id or not other.has_left_start or other.is_finished:
				continue
			var gap: int = state.pawn_progress_distance(other) - my_distance
			if gap > 0 and gap <= within:
				return true
	return false


static func _charge_option(state: GameState, pawn: PlayerPawn) -> Dictionary:
	var path: Array[int] = PawnSkills.chariot_path(state, pawn)
	if path.is_empty():
		return {}
	var value: float = 0.0
	for leader: PlayerPawn in state.leaders_at(path.back()):
		if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
			value += pawn_progress(state, leader)
	if value <= 0.0:
		return {}
	return {"params": {}, "value": value}


static func _shoot_option(state: GameState, pawn: PlayerPawn) -> Dictionary:
	var best_value: float = 0.0
	var best_params: Dictionary = {}
	for step: int in SHOT_ANGLE_STEPS:
		var angle: float = TAU * float(step) / float(SHOT_ANGLE_STEPS)
		for power: float in SHOT_POWERS:
			var shot: Dictionary = PawnSkills.shot_result(state, pawn, angle, power)
			var value: float = 0.0
			for hit_id: int in shot["hits"]:
				value += pawn_progress(state, state.get_pawn(hit_id))
			if (shot["hits"] as Array).size() >= 2:
				value += 6.0
			if value > best_value:
				best_value = value
				best_params = {"angle": angle, "power": power}
	if best_params.is_empty():
		return {}
	return {"params": best_params, "value": best_value}


static func _warp_option(state: GameState, pawn: PlayerPawn) -> Dictionary:
	var best_value: float = -INF
	var best_tile: int = -1
	var current: int = state.pawn_progress_distance(pawn)
	for tile: int in PawnSkills.plane_targets(pawn):
		var value: float = float(current - state.board.distance_to_goal(tile, true))
		if state.board.get_tile(tile).tile_type == TileNode.TileType.BAKERY:
			value += 4.0
		for leader: PlayerPawn in state.leaders_at(tile):
			if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
				value += pawn_progress(state, leader)
		for attachment: TileAttachment in state.board.get_tile(tile).attachments:
			if attachment.attachment_id == "HOTEL" and attachment.owner_id != pawn.owner_id:
				value -= 15.0
		if value > best_value:
			best_value = value
			best_tile = tile
	if best_tile == -1:
		return {}
	return {"params": {"tile": best_tile}, "value": best_value}


## 모치고마 낙하: 출발선에 대기 중인 말이 있으면 보병 곁에 떨어뜨린다 (그 자리에 잡을 수 있는 적이 있으면 더 가치가 크다).
static func _drop_option(state: GameState, pawn: PlayerPawn) -> Dictionary:
	var partners: Array[PlayerPawn] = PawnSkills.drop_partners(state, pawn)
	var tile: int = PawnSkills.drop_tile(state, pawn)
	if partners.is_empty() or tile == -1:
		return {}
	var value: float = SKILL_USE_THRESHOLD + 1.5
	for leader: PlayerPawn in state.leaders_at(tile):
		if leader.owner_id != pawn.owner_id and leader.has_left_start and not MoveExecutor.is_capture_immune(state, leader):
			value += pawn_progress(state, leader)
	return {"params": {"partner": partners[0].entity_id}, "value": value}


## 캐슬링: 룩이 위험한 자리(바로 뒤에 적이 쫓아옴)에 있을 때, 더 안전한 자리의 아군 기물과 위치를 맞바꿔 피한다.
static func _castle_option(state: GameState, pawn: PlayerPawn) -> Dictionary:
	var danger_here: float = _threat_at(state, pawn)
	if danger_here <= 0.0:
		return {}
	var best_partner: PlayerPawn = null
	var best_gain: float = 0.0
	for partner: PlayerPawn in PawnSkills.rook_partners(state, pawn):
		var gain: float = danger_here - _threat_at(state, partner)
		if gain > best_gain:
			best_gain = gain
			best_partner = partner
	if best_partner == null:
		return {}
	return {"params": {"partner": best_partner.entity_id}, "value": SKILL_USE_THRESHOLD + best_gain}


## 이 기물 바로 뒤 1~6칸 안에서 쫓아오는 적 대표 말 수 x 이 기물의 전진도.
static func _threat_at(state: GameState, pawn: PlayerPawn) -> float:
	var mine: int = state.board.distance_to_goal(pawn.current_tile_idx, true)
	var chasers: int = 0
	for enemy: PlayerPawn in state.pawns:
		if enemy.owner_id == pawn.owner_id or enemy.is_finished or not enemy.has_left_start or enemy.carrier != null:
			continue
		var gap: int = state.board.distance_to_goal(enemy.current_tile_idx, true) - mine
		if gap >= 1 and gap <= 6:
			chasers += 1
	return float(chasers) * (2.0 + pawn_progress(state, pawn) * 0.3)


## 남이 깐 설치물의 정체를 아는가: 공개 설치물, 공개적으로 깔린 함정(지뢰밭 지뢰), 또는 함정 공개 규칙. 사람 화면과 같은 기준이다.
static func visible_trap(state: GameState, attachment: TileAttachment) -> bool:
	return not attachment.is_hidden_trap or attachment.always_revealed or MatchRules.trap_reveal(state)


## 보드 위 내 말 중 결승선까지 within칸 안에 든 말이 있는가 (피라 대출을 쓸 때).
static func _leader_near_goal(state: GameState, player_id: int, within: int) -> bool:
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.has_left_start and not pawn.is_finished and state.pawn_progress_distance(pawn) <= within:
			return true
	return false
