# File: res://core_engine/bot_controller.gd
# Class: class_name BotController
# Role: AI 대전 모드의 봇 구동기. P2~P4(bot_players)의 차례에 TurnManager.act()로만 행동하며, 사람이 따라갈 수 있도록 단계마다 대기 시간을 둔다. 판단은 BotBrain이 맡는다
class_name BotController
extends Node

## 봇이 행동했다 (UI 로그·테스트용).
signal bot_acted(player_id: int, action: StringName, detail: Dictionary)

## 단계별 대기 시간(초). instant가 켜지면(헤드리스·ui_smoke) 모두 0초로 건너뛴다.
## 2026-10 템포 패치: 봇은 굴림·이동 연출(busy_check)이 끝나기를 이미 기다리므로 여기 대기는 '생각하는 척' 짧은 여운만 둔다.
## (예전 값 0.8/0.6/1.0/0.9에 연출 속도 1.7배가 곱해져 봇 한 턴에 약 6초가 대기로만 흘렀다.)
## 2026-10 터보 AI 턴: 대기를 다시 절반 이하로 줄였다 (봇 한 턴의 '생각하는 척' 합계 1.0초 -> 0.4초).
## 2026-10-26: 너무 빨라 따라가기 힘들다는 피드백 -> 행동 사이 0.25~0.35초 (한 턴 합계 약 1.25초).
const DELAY_TURN_START: float = 0.35  # 봇 턴 시작 -> 카드/함정 사용 판단
const DELAY_PRE_ROLL: float = 0.25   # 굴리기 직전
const DELAY_ROLL_RESULT: float = 0.35 # 굴림 연출 뒤 결과를 확인하는 호흡
const DELAY_MOVE: float = 0.3        # 이동할 말 선택 및 이동
const DELAY_WINDOW: float = 0.25      # 개입 창에서 봇이 결정하는 시간
const DELAY_COUNTER: float = 0.9      # 방어 카드를 든 봇이 맞았을 때 잠깐 고민하는 시간 (공격 카드를 본 뒤 [방어 발동!]까지 숨 돌릴 틈)
const DELAY_AUTO_PASS: float = 0.0    # 아무도 낼 카드가 없는 개입 창은 기다리지 않고 바로 넘긴다
const DELAY_DRAFT: float = 0.3      # 봇의 증강 선택 간격
const DELAY_DUEL_THINK: float = 0.4   # 봇이 결투 값을 내기까지의 시간 (사람이 상대일 때)
const DELAY_DUEL_RELAY: float = 0.6   # 봇끼리의 결투는 중앙 스테이지 중계를 볼 시간을 준다

var manager: TurnManager = null
var bot_players: Array[int] = [2, 3, 4]
var enabled: bool = false
var instant: bool = false
## true(AI 대전)면 증강 드래프트에서 사람이 먼저 고르고 그 뒤 봇이 고른다. false(온라인)면 봇은 기다리지 않고 바로 고른다.
var draft_waits_for_humans: bool = true
## true(기본)면 개입 창에서 사람이 낼 수 있는 카드를 들고 있는 동안 기다린다. false(자동 플레이 테스트)면 기다리지 않고 넘긴다.
var wait_for_human_windows: bool = true
## true를 돌려주면 봇은 잠시 기다린다 (화면의 굴림 연출 중 등).
var busy_check: Callable = Callable()
var rng := RandomNumberGenerator.new()
## 놀이터 난이도 Fire Level 1~5 (BotTemper.LEVELS). 기본은 보정 없는 BotTemper.RAW (온라인 빈자리 봇·테스트).
var difficulty: int = BotTemper.RAW

## 대기 시간 배율 (1.0이 기본 길이). 배속(1x/2x/3x)은 Engine.time_scale이 delta를 줄여 함께 빨라진다.
var pace: float = 1.0
var _wait: float = 0.0
var _seen_serial: int = -1
var _tried: Dictionary = {}
## 이미 필살기를 시도한 기물 ID (필살기는 게임당 1회라 같은 기물을 다시 시도하지 않는다).
var _tried_skills: Dictionary = {}
var _roulette_pull_target: int = 2
var _auto_pass_armed: bool = false
## 마지막으로 방어 여부를 고민하기 시작한 공격 기록 ID.
var _counter_seen: int = -1


func _init() -> void:
	rng.randomize()


## 봇을 켜거나 끈다. 켜는 즉시 지금 차례에 맞춰 행동하기 시작한다.
func set_enabled(value: bool) -> void:
	enabled = value
	_tried_skills.clear()
	_seen_serial = -1
	_wait = 0.0


## 봇이 아닌 자리 (사람). 억까 방지 보정이 이 사람들을 봐준다.
## 히든 페이싱이 사람으로 보는 자리(TurnManager.pacing_humans)도 사람으로 친다 (AI 대전에서는 같은 자리, 자동 진행 시뮬레이션도 같은 보정을 받는다).
func humans() -> Array[int]:
	var result: Array[int] = []
	if manager == null:
		return result
	for player_id: int in manager.player_order:
		if not is_bot(player_id) or manager.pacing_humans.has(player_id):
			result.append(player_id)
	return result


func is_bot(player_id: int) -> bool:
	return bot_players.has(player_id)


func _process(delta: float) -> void:
	tick(delta)


## 시간 delta만큼 진행한다 (테스트는 이 함수를 직접 부른다).
func tick(delta: float) -> void:
	if not enabled or manager == null or manager.state == null or manager.is_game_over:
		return
	if busy_check.is_valid() and bool(busy_check.call()):
		return
	if manager.phase_serial != _seen_serial:
		_seen_serial = manager.phase_serial
		_on_phase_entered()
	if _wait > 0.0:
		if instant:
			_wait = 0.0
		else:
			_wait -= delta
			if _wait > 0.0:
				return
	_step()


func _bot_turn() -> bool:
	return is_bot(manager.current_player_id())


## 대기 시간을 더한다 (이미 남은 대기가 있으면 그 뒤에 이어진다: 굴림 결과 확인 0.6초 -> 말 선택 0.5초).
func _delay(seconds: float) -> void:
	if not instant:
		_wait = maxf(_wait, 0.0) + seconds * pace  # 앞 대기에서 넘친 시간(음수)이 다음 대기를 깎아 먹지 않게


## 새 결정 지점에 들어왔다: 이번 단계에서 쓸 대기 시간과 기억을 초기화한다.
func _on_phase_entered() -> void:
	_tried.clear()
	_auto_pass_armed = false
	if manager.duel_pending():
		var duel: Dictionary = manager.pending_duel()
		var both_bots: bool = is_bot(int(duel["challenger"])) and is_bot(int(duel["defender"]))
		_delay(DELAY_DUEL_RELAY if both_bots else DELAY_DUEL_THINK)
		return
	match manager.current_state:
		TurnManager.State.PHASE_ROUND_START:
			_delay(DELAY_DRAFT)
		TurnManager.State.PHASE_TURN_BEGIN:
			_roulette_pull_target = rng.randi_range(2, 3)
			if _bot_turn():
				_delay(DELAY_TURN_START)
		TurnManager.State.PHASE_ROLL_WAIT:
			if _bot_turn():
				_delay(DELAY_PRE_ROLL)
		TurnManager.State.PHASE_INTERRUPT_ROLL, TurnManager.State.PHASE_RESOLUTION:
			_delay(DELAY_WINDOW)
		TurnManager.State.PHASE_SELECT_PAWN:
			if _bot_turn():
				_delay(DELAY_MOVE)


func _step() -> void:
	if manager.duel_pending():
		_step_duel()
		return
	if manager.counter_pending():
		_step_counter()
		return
	match manager.current_state:
		TurnManager.State.PHASE_ROUND_START: _step_draft()
		TurnManager.State.PHASE_TURN_BEGIN:
			if _bot_turn():
				_step_turn_begin()
		TurnManager.State.PHASE_ROLL_WAIT:
			if _bot_turn():
				_step_roll()
		TurnManager.State.PHASE_INTERRUPT_ROLL, TurnManager.State.PHASE_RESOLUTION: _step_window()
		TurnManager.State.PHASE_SELECT_PAWN:
			if _bot_turn():
				_step_select()


func _act(player_id: int, action: StringName, params: Dictionary = {}) -> void:
	var payload: Dictionary = params.duplicate()
	payload["player_id"] = player_id
	manager.act(action, payload)
	bot_acted.emit(player_id, action, params)


# ---------------------------------------------------------------------------
# 단계별 행동
# ---------------------------------------------------------------------------

## 방어 대기: 맞은 봇은 방어 카드를 고르거나 그냥 맞는다. 사람이 맞았으면 화면의 방어 팝업을 기다린다 (자동 플레이 테스트는 넘긴다).
func _step_counter() -> void:
	var offer: Dictionary = manager.pending_counter()
	var victim: int = int(offer["victim"])
	var key: int = int(offer["attack"])
	if _counter_seen != key:
		_counter_seen = key
		_delay(DELAY_COUNTER)
		if _wait > 0.0:
			return
	if not is_bot(victim):
		if not wait_for_human_windows:
			_act(victim, &"counter_pass")
		return
	var card_id: StringName = BotBrain.choose_counter(manager.state, victim, offer.get("cards", []), manager.state.get_attack(key), rng)
	if card_id != &"" and not manager.is_hack_turn(victim):
		_act(victim, &"play_card", {"card_id": card_id})
	else:
		_act(victim, &"counter_pass")


## ACT_09 데스매치: 봇은 종목에 맞는 값을 낸다 (순발력은 0.38~0.68초 반응, 컬링은 72~96%에 15% 실수, 스피키 룰렛은 자기 차례에 무작위 구멍).
## 사람 차례는 화면이 입력을 받는다. 승패가 나면 패자의 선두 말은 엔진이 바로 사출한다.
func _step_duel() -> void:
	var duel: Dictionary = manager.pending_duel()
	if duel["step"] != &"pick":
		return
	var game: int = int(duel["game"])
	var challenger: int = int(duel["challenger"])
	if not DuelRules.is_simultaneous(game):
		var seat: int = int(duel["turn"])
		if is_bot(seat):
			_act(seat, &"duel_pick", {"value": DuelRules.bot_input(game, duel["setup"], seat == challenger, rng, duel["opened"])})
		return
	for player_id: int in [challenger, int(duel["defender"])]:
		if is_bot(player_id) and not (duel["picks"] as Dictionary).has(player_id):
			_act(player_id, &"duel_pick", {"value": DuelRules.bot_input(game, duel["setup"], player_id == challenger, rng, [], difficulty if difficulty != BotTemper.RAW else 3)})
			return


## 증강 드래프트: 사람(P1)이 아직 고르는 중이면 기다리고, 다 고른 뒤 봇들이 차례로 고른다.
func _step_draft() -> void:
	if manager.review_pending():
		# 증강 확인: 봇은 바로 [확인]을 누른다 (사람은 직접 누르거나 시간이 다 되면 넘어간다)
		for player_id: int in manager.review_waiting_for():
			if is_bot(player_id):
				_act(player_id, &"review_done", {})
				_delay(DELAY_DRAFT)
				return
		return
	var pending: Array[int] = manager.draft_pending_players()
	if pending.is_empty():
		return
	var bot_id: int = -1
	for player_id: int in pending:
		if is_bot(player_id):
			if bot_id == -1:
				bot_id = player_id
		elif draft_waits_for_humans:
			return
	if bot_id == -1:
		return
	var offers: Array[StringName] = manager.draft_offers_for(bot_id)
	var index: int = BotTemper.choose_augment(manager.state, bot_id, offers, difficulty, rng)
	var params: Dictionary = {"index": index}
	var definition: AugmentDef = AugmentRegistry.get_def(offers[index])
	if definition.category == GameEnums.AugmentCategory.PAWN_EVOLUTION:
		params["pawn_id"] = BotBrain.choose_evolution_pawn(manager.state, bot_id)
	elif definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE and definition.payload == SuperAugments.AGITATE:
		params["target_player"] = SuperAugments.default_agitation_target(manager.state, bot_id)  # 결승에 가장 가까운 상대에게 모든 공격을 몰아 준다
	elif definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE and definition.payload == SuperAugments.NECKLACE:
		var front: PlayerPawn = manager.state.front_pawn_of(bot_id)  # 목걸이는 결승이 가까운 말에: 이번 라운드 안에 끝내지 못하면 터진다
		if front != null:
			params["pawn_id"] = front.entity_id
	_act(bot_id, &"pick_augment", params)
	_delay(DELAY_DRAFT)


## 턴 시작: 카드/함정 사용 판단 -> 굴리러 진행.
func _step_turn_begin() -> void:
	var player_id: int = manager.current_player_id()
	# 회유책 창: 봇은 늘 쓴다 (밴·스킵·해킹을 풀고 차례를 정상으로 진행)
	if manager.appease_pending():
		_act(player_id, &"play_card", {"card_id": &"ACT_25"})
		_delay(DELAY_TURN_START)
		return
	# 카드는 굴리기 전 턴당 1장만 쓸 수 있다.
	var plan: Dictionary = {} if manager.card_played_this_turn() or manager.is_hack_turn(player_id) else BotTemper.filter_card_plan(manager.state, player_id, BotTemper.plan_turn_card(manager.state, player_id, difficulty, _tried, rng), difficulty, humans(), rng)
	if not plan.is_empty():
		var params: Dictionary = (plan["params"] as Dictionary).duplicate()
		params["card_id"] = plan["card_id"]
		_act(player_id, &"play_card", params)
		_delay(DELAY_TURN_START)
		return
	# 강화 망치 (v1.1): +1에서 한 번 더 강화해 보고(70%), +2 이상이면 멈춘다. 호스트 RNG를 쓰지 않는 고정 규칙이다.
	if manager.hammer_pending(player_id):
		_act(player_id, &"hammer_up" if manager.hammer_level(player_id) < 2 else &"hammer_stop")
		_delay(DELAY_TURN_START)
		return
	# 1회용 필살기: 유리한 각이 나오면 주사위 대신(룩은 굴리기 전에) 쓴다.
	var skill: Dictionary = BotTemper.plan_skill(manager.state, player_id, difficulty)
	if not skill.is_empty() and not _tried_skills.has(skill["pawn_id"]) and manager.can_use_skill(player_id, int(skill["pawn_id"])):
		_tried_skills[skill["pawn_id"]] = true
		var skill_params: Dictionary = (skill["params"] as Dictionary).duplicate()
		skill_params["pawn_id"] = skill["pawn_id"]
		_act(player_id, &"use_skill", skill_params)
		_delay(DELAY_TURN_START)
		return
	_act(player_id, &"proceed")


## 1.4.0 이어 굴리기 도구의 멈춤 기준 (V1_4 10.2 B3): 악어 3번 · 탄산 2번, 쉬운 난이도(1~2단계)는 1번 적게. 나머지는 2~3번 그대로.
func _new_tool_target(tool: BaseJudgmentTool) -> int:
	var easy: int = 1 if difficulty >= BotTemper.LEVEL_MIN and difficulty <= BotTemper.EARLY_MERCY_MAX_LEVEL else 0
	if tool is ToolCrocRoulette:
		return 3 - easy
	if tool is ToolSodaShake:
		return 2 - easy
	return _roulette_pull_target


## 굴리기: 러시안 룰렛은 2~3번 당긴 뒤 멈추고, 야추는 고정·다시 굴리기, 블랙잭은 16 이하 히트·17 이상 스탠드, 나머지는 그냥 굴린다.
func _step_roll() -> void:
	var player_id: int = manager.current_player_id()
	var tool: BaseJudgmentTool = manager.state.tools[player_id]
	if BotBrain.should_stop_roulette(tool, _new_tool_target(tool)):
		_act(player_id, &"stop")
	elif tool is ToolYacht and tool.has_pending_state():
		# 야추: 가장 많이 겹친 눈금을 고정하고 1~2번 다시 굴린 뒤 확정한다.
		if BotBrain.should_stop_yacht(tool):
			_act(player_id, &"stop")
		else:
			_act(player_id, &"roll", _gauge({"keep": BotBrain.yacht_keep_mask((tool as ToolYacht).dice)}, player_id, tool))
	elif tool is ToolHoldem and tool.has_pending_state():
		# 홀덤 (1.3.1): 스트레이트 이상이면 그대로, 아니면 겹친 카드(없으면 같은 문양 4장, 그것도 없으면 높은 카드 2장)만 남기고 교환한다.
		if BotBrain.should_stand_holdem(tool):
			_act(player_id, &"stop")
		else:
			_act(player_id, &"roll", {"keep": BotBrain.holdem_keep_mask((tool as ToolHoldem).cards)})
	elif tool is ToolBlackjack and tool.has_pending_state():
		_act(player_id, &"roll" if BotBrain.should_hit_blackjack(tool) else &"stop")
	elif tool is ToolClaw:
		_act(player_id, &"roll", {"doll": BotBrain.choose_doll(manager.state, player_id)})
	else:
		_act(player_id, &"roll", _gauge({}, player_id, tool))
	_delay(DELAY_ROLL_RESULT)


## 풀 파워 (1.3.1): 증강을 가진 봇은 게이지를 모아 던진다. 빨간 끝을 맞히는 솜씨는 난이도를 따른다 (봇 자신의 난수, 결과는 행동 값으로 모두에게 같다).
func _gauge(params: Dictionary, player_id: int, tool: BaseJudgmentTool) -> Dictionary:
	if not bool(manager.state.full_power_players.get(player_id, false)) or not UtilityAugments.POWER_GAUGE_TOOLS.has(tool.tool_id):
		return params
	params["power"] = BotBrain.gauge_power(difficulty, rng)
	return params


## 이동할 말 선택: BotBrain의 점수가 가장 높은 말.
func _step_select() -> void:
	var player_id: int = manager.current_player_id()
	if manager.move_queue.is_empty():
		manager.force_timeout()
		return
	var pawn_id: int = BotTemper.choose_pawn(manager.state, player_id, manager.move_queue[0], difficulty, humans(), rng)
	if pawn_id == -1:
		manager.force_timeout()
		return
	var excluded: int = manager.split_excluded_pawn(player_id)
	if pawn_id == excluded:  # 그림자 분신술: 나머지는 다른 말로 (가장 앞선 다른 말)
		var others: Array[PlayerPawn] = []
		for other: PlayerPawn in manager.state.selectable_pawns(player_id, manager.move_queue[0]):
			if other.entity_id != excluded:
				others.append(other)
		others.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool: return manager.state.pawn_progress_distance(a) < manager.state.pawn_progress_distance(b))
		pawn_id = others[0].entity_id
	var pick: Dictionary = {"pawn_id": pawn_id}
	if manager.can_split_roll(player_id):
		pick["split"] = maxi(1, int(manager.move_queue[0]) / 2)  # 그림자 분신술: 반씩 나눈다
	_act(player_id, &"select_pawn", pick)


## 개입 창: 윷놀이 업기 선택은 [업기], 봇들은 낼 카드가 있으면 내고, 사람이 낼 카드가 없으면 0.8초 뒤 자동으로 넘긴다.
func _step_window() -> void:
	if manager.stack_offer_pending():
		if _bot_turn():
			_act(manager.current_player_id(), &"stack_choice", {"stack": true})
		return
	var phase: int = manager.current_state
	var roll_value: int = manager.move_queue.back() if not manager.move_queue.is_empty() else 0
	for player_id: int in manager.player_order:
		if not is_bot(player_id):
			continue
		var tried_for_bot: Dictionary = _tried.get(player_id, {})
		_tried[player_id] = tried_for_bot
		if manager.is_hack_turn(player_id):
			continue  # 해킹당한 턴에는 카드를 낼 수 없다 (엔진이 거절한다)
		var plan: Dictionary = BotBrain.plan_window_card(manager.state, player_id, phase, roll_value, _bot_turn(), manager.current_player_id(), tried_for_bot, rng)
		if not plan.is_empty():
			var params: Dictionary = (plan["params"] as Dictionary).duplicate()
			params["card_id"] = plan["card_id"]
			_act(player_id, &"play_card", params)
			_delay(DELAY_WINDOW)
			return
	if _human_can_intervene():
		return  # 사람이 [개입 카드 사용 / 패스]를 고르는 시간
	if DELAY_AUTO_PASS > 0.0 and not _auto_pass_armed:
		_auto_pass_armed = true
		_delay(DELAY_AUTO_PASS)
		if _wait > 0.0:
			return
	manager.force_timeout()


## 사람(봇이 아닌) 플레이어가 지금 개입 창에서 낼 수 있는 카드를 들고 있는가.
func _human_can_intervene() -> bool:
	if not wait_for_human_windows:
		return false
	for player_id: int in manager.player_order:
		if is_bot(player_id):
			continue
		for card_id: StringName in manager.state.hands[player_id]:
			var card: BaseCard = CardRegistry.get_card(card_id)
			if card.is_playable_in(manager.current_state) and card.could_play(manager.state, player_id):
				return true
	return false
