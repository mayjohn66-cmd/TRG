# File: res://core_engine/achievement_tracker.gd
# Class: class_name AchievementTracker
# Role: 한 판 동안 로컬 플레이어의 도전과제를 관측한다 (HANDOFF-073, V1_4 11.1~11.2). 순수 관측 전용: 게임 상태·RNG·락스텝 해시를 바꾸지 않는다.
#       입력은 TurnManager 이벤트(on_event)와 GameState.pawn_sent_to_start 신호, 그리고 판 통계(사출 tally_kills · 방어 blocks)의 증가분.
#       판 안에서 달성한 것은 pending에 모았다가 commit()에서 PlayerSave에 한 번에 저장한다 (내 순위 확정 · 결과 화면 · 판을 나갈 때).
#       제외(Q4·Q5): 디버그 패널을 한 번이라도 켠 판은 taint()로 그 판 전체를 버린다 (켜기 전 달성분 포함). 한 화면 핫시트 판은 만들지 않는다(부르는 쪽).
#       온라인 AI 대타(takeover_check가 true) 동안의 행동은 세지 않는다 (통계 기준선은 계속 따라간다).
class_name AchievementTracker
extends RefCounted

## 판 결과로 정해지는 업적: 결과 화면이 뜬 뒤 우하단 토스트 (Q8). 나머지는 그 사건의 연출 뒤 상단 중앙.
const RESULT_IDS: Array[StringName] = [&"ACH_01", &"ACH_06", &"ACH_07", &"ACH_08", &"ACH_09", &"ACH_10", &"ACH_11", &"ACH_12", &"ACH_13", &"ACH_14", &"ACH_15", &"ACH_16", &"ACH_24", &"ACH_31", &"ACH_32", &"ACH_33", &"ACH_34"]
## 놀이터 불닭 단계 -> 정복 업적.
const CONQUER_LEVELS: Dictionary = {3: &"ACH_07", 5: &"ACH_08", 6: &"ACH_09"}
const LAW_ACHIEVEMENTS: Dictionary = {"LAW_10": &"ACH_13", "LAW_11": &"ACH_14", "LAW_05": &"ACH_15", "LAW_12": &"ACH_33", "LAW_13": &"ACH_34"}
## 수인 숲의 전용 법전 「수인 마을 대잔치」 (보드 id 대신 이 데이터로 그 보드를 알아본다: ACH_31·32).
const BEAST_LAW: String = "LAW_02:B"
const STOPWATCH_TOLERANCE: int = 5  # 센티초 (0.05초)
const BAD_ROLLS_GOAL: int = 3
const MATCH_KILLS_GOAL: int = 3
const PLAN_CARDS: int = 3

var state: GameState = null
var me: int = -1
var board_id: StringName = &""
## 놀이터 불닭 단계 (놀이터가 아니면 0).
var training_level: int = 0
## false면 PlayerSave에 쓰지 않는다 (검사·에디터 실행).
var persist: bool = true
## 온라인 AI 대타 중인가 (true인 동안 세지 않는다).
var takeover_check: Callable = Callable()

var tainted: bool = false
var pending: Array[StringName] = []
var counter_delta: Dictionary = {}
var toured: bool = false
var law_board: String = ""
## 이 판에서 내 말이 수인 마을 광장에서 만난 사람 (ACH_38).
var plaza_met: Array[StringName] = []
var match_kills: int = 0
var bad_rolls: int = 0

var _fresh: Array[StringName] = []
var _base_kills: int = 0
var _base_blocks: int = 0
var _mimic_victims: Dictionary = {}
## 역주행 라운드에 뒤로 달리다 잡은 적 말 (ACH_40: 사출이 확정되면 인정).
var _reverse_victims: Dictionary = {}
var _plan_hand: int = -1


func begin(game: GameState, local_player: int, board: StringName) -> void:
	state = game
	me = local_player
	board_id = board
	_base_kills = state.stat(me, GameState.TALLY_KILLS)
	_base_blocks = state.stat(me, VictoryLaw.BLOCKS)
	if not state.pawn_sent_to_start.is_connected(_on_sent_to_start):
		state.pawn_sent_to_start.connect(_on_sent_to_start)
	if not state.tile_event.is_connected(_on_tile_event):
		state.tile_event.connect(_on_tile_event)


## 세는 중인가 (디버그로 오염되지 않았고, AI 대타 중이 아님).
func active() -> bool:
	if state == null or me < 1 or tainted:
		return false
	return not (takeover_check.is_valid() and bool(takeover_check.call()))


## 디버그 패널을 켰다: 이 판의 달성은 모두 버리고 더 세지 않는다.
func taint() -> void:
	tainted = true
	pending.clear()
	_fresh.clear()
	counter_delta.clear()
	toured = false
	law_board = ""
	plaza_met.clear()


func is_unlocked(id: StringName) -> bool:
	return pending.has(id) or PlayerSave.has_achievement(id)


## 지난번 이후 새로 달성한 업적 (토스트용). 부르면 비운다.
func take_fresh() -> Array[StringName]:
	var result: Array[StringName] = _fresh.duplicate()
	_fresh.clear()
	return result


func counter_value(key: String) -> int:
	return mini(PlayerSave.achievement_counter(key) + int(counter_delta.get(key, 0)), int(AchievementCatalog.COUNTER_GOALS.get(key, 0)))


func on_event(kind: StringName, data: Dictionary) -> void:
	if state == null:
		return
	if active():
		_handle(kind, data)
	_poll_stats()


func _handle(kind: StringName, data: Dictionary) -> void:
	match kind:
		&"roll_resolved":
			if int(data.get("player_id", -1)) == me:
				_on_roll(data.get("result", {}) as Dictionary)
		&"roll_boosted":
			if int(data.get("player_id", -1)) == me and int(data.get("gauge", 0)) > 0:
				_bump(AchievementCatalog.FULL_POWER, 1, &"ACH_23")
		&"move_resolved":
			var mover: PlayerPawn = state.get_pawn(int(data.get("pawn_id", -1)))
			if mover != null and mover.owner_id == me and _own_count(data.get("stacked_pawn_ids", [])) >= 1:
				_grant(&"ACH_03")
			if mover != null and mover.owner_id == me and bool(data.get("backward", false)):
				for id: Variant in data.get("captured", []):
					var caught: PlayerPawn = state.get_pawn(int(id))
					if caught != null and caught.owner_id != me:
						_reverse_victims[int(id)] = true
		&"skill_used":
			if int(data.get("player_id", -1)) == me and V150SkillCommand.SKILLS.has(StringName(str(data.get("skill", "")))):
				_bump(AchievementCatalog.V150_SKILLS, 1, &"ACH_39")
		&"stack_resolved":
			if int(data.get("player_id", -1)) == me and bool(data.get("stacked", false)) and _own_count(data.get("members", [])) >= 2:
				_grant(&"ACH_03")
		&"card_played":
			if int(data.get("player_id", -1)) == me and bool(data.get("counter", false)) and StringName(str(data.get("card_id", ""))) == &"CNT_16":
				_plan_hand = state.hands.get(me, []).size()
		&"counter_resolved":
			if int(data.get("victim", -1)) == me:
				if StringName(str(data.get("card_id", ""))) == &"CNT_16":
					if _plan_hand >= 0 and state.hands.get(me, []).size() - (_plan_hand - 1) >= PLAN_CARDS:
						_grant(&"ACH_20")
					_plan_hand = -1
				else:
					_grant(&"ACH_04")
		&"duel_resolved":
			if int(data.get("winner", -1)) == me:
				_grant(&"ACH_05")
		&"duel_revealed":
			if int(data.get("game", -1)) == DuelRules.Game.STOPWATCH:
				var picks: Dictionary = data.get("picks", {})
				var mine: Variant = picks.get(me, picks.get(str(me), null))
				if mine != null and absi(int(mine) - DuelRules.STOPWATCH_TARGET) <= STOPWATCH_TOLERANCE:
					_grant(&"ACH_18")
		&"augment_picked":
			if int(data.get("player_id", -1)) == me and StringName(str(data.get("augment_id", ""))) == SuperAugments.FINGER_SNAP:
				_grant(&"ACH_22")
		&"npc_phase_resolved":
			for report: Variant in data.get("reports", []):
				if not report is Dictionary or StringName(str(report.get("display_id", ""))) != NpcSweep.TRUCK_ID:
					continue
				var gifted: Dictionary = report.get("gifted", {})
				if int(gifted.get(me, gifted.get(str(me), 0))) > 0:
					_grant(&"ACH_29")
		&"player_ranked":
			if int(data.get("player_id", -1)) == me:
				_on_ranked(int(data.get("rank", 0)), str(data.get("reason", "")))
		&"game_over":
			toured = AchievementCatalog.tour_boards().has(board_id)
			var boards: Array = PlayerSave.toured_boards()
			if toured and not boards.has(str(board_id)):
				boards.append(str(board_id))
			if boards.size() >= AchievementCatalog.tour_boards().size():
				_grant(&"ACH_06")


func _on_roll(result: Dictionary) -> void:
	var tool_id: StringName = StringName(str(result.get("tool_id", "")))
	var details: Dictionary = result.get("details", {})
	if tool_id == &"DICE_PUNCH" and bool(details.get("overload", false)):
		_grant(&"ACH_17")
	if (tool_id == &"DICE_CROC" or tool_id == &"DICE_SODA") and bool(details.get("full", false)) and not bool(details.get("bitten", false)) and not bool(details.get("burst", false)):
		_grant(&"ACH_19")
	if tool_id == &"DICE_PENCIL" and bool(details.get("star", false)):
		_grant(&"ACH_35")
	if tool_id == &"DICE_FISHING" and bool(details.get("golden", false)):
		_grant(&"ACH_36")
	if tool_id == &"DICE_CLAW" and bool(details.get("gold_doll", false)):
		_grant(&"ACH_37")
	# Q6: 도구 이름 대신 결과로 판단한다 (0칸 + 그 굴림으로 차례 끝)
	if int(result.get("steps", -1)) == 0 and bool(result.get("ends_turn", false)):
		bad_rolls += 1
		if bad_rolls >= BAD_ROLLS_GOAL:
			_grant(&"ACH_30")


func _on_ranked(rank: int, reason: String) -> void:
	var law: bool = LawRegistry.ALL_IDS.has(reason)
	if rank == 1:
		_grant(&"ACH_01")
		if CONQUER_LEVELS.has(training_level):
			_grant(CONQUER_LEVELS[training_level])
		if reason == String(VictoryChecker.ALL_HOME):
			_grant(&"ACH_10")
		if law and _finished_at_graduation() == 0:
			_grant(&"ACH_24")
		if _board_law_key("LAW_02") == BEAST_LAW:
			_grant(&"ACH_31")
	if not law:
		return
	_grant(&"ACH_11")
	if LAW_ACHIEVEMENTS.has(reason):
		_grant(LAW_ACHIEVEMENTS[reason])
	var key: String = _board_law_key(reason)
	if key != "":
		law_board = key
		if key == "LAW_02:G":
			_grant(&"ACH_12")
		if key == BEAST_LAW:
			_grant(&"ACH_32")
	var laws: Array = PlayerSave.cleared_laws()
	if not laws.has(reason):
		laws.append(reason)
	if laws.size() >= LawRegistry.open_ids().size():
		_grant(&"ACH_16")


## 지금 보드판의 그 법전 판 이름 (예: "LAW_02:G", 보드판이 따로 없는 법전은 "").
func _board_law_key(law_id: String) -> String:
	return str(BoardCatalog.law_variant(board_id, law_id).get("geometry_key", ""))


## 졸업 직전에 완주해 있던 내 말 수 (졸업하면 말을 보드에서 철수시키므로 졸업 기록을 본다).
func _finished_at_graduation() -> int:
	var record: Dictionary = state.rank_stats.get(me, {})
	if not record.has("pawns"):
		return state.finished_count(me)
	var total: int = 0
	for pawn: Variant in record["pawns"]:
		if pawn is Dictionary and bool(pawn.get("finished", false)):
			total += 1
	return total


## 판 통계의 증가분: 사출(공격 확정 뒤 tally_kills)과 방어(blocks: 방어 카드·보호막·수은 등).
func _poll_stats() -> void:
	var kills: int = state.stat(me, GameState.TALLY_KILLS)
	var blocks: int = state.stat(me, VictoryLaw.BLOCKS)
	var new_kills: int = maxi(kills - _base_kills, 0)
	var new_blocks: int = maxi(blocks - _base_blocks, 0)
	_base_kills = kills
	_base_blocks = blocks
	if not active():
		_mimic_victims.clear()
		_reverse_victims.clear()
		return
	if new_kills > 0:
		match_kills += new_kills
		_grant(&"ACH_02")
		_bump(AchievementCatalog.KILLS, new_kills, &"ACH_25")
		if match_kills >= MATCH_KILLS_GOAL:
			_grant(&"ACH_27")
		for pawn_id: int in _mimic_victims.keys():
			var victim: PlayerPawn = state.get_pawn(pawn_id)
			if victim != null and not victim.has_left_start:
				_grant(&"ACH_21")
		_mimic_victims.clear()
		for pawn_id: int in _reverse_victims.keys():
			var caught: PlayerPawn = state.get_pawn(pawn_id)
			if caught != null and not caught.has_left_start:
				_grant(&"ACH_40")
		_reverse_victims.clear()
	if new_blocks > 0:
		_bump(AchievementCatalog.DEFENSES, new_blocks, &"ACH_26")
	# 방어로 되돌아온 미믹 피해는 잊는다
	for pawn_id: int in _mimic_victims.keys():
		var pawn: PlayerPawn = state.get_pawn(pawn_id)
		if pawn == null or pawn.has_left_start:
			_mimic_victims.erase(pawn_id)
	for pawn_id: int in _reverse_victims.keys():
		var back: PlayerPawn = state.get_pawn(pawn_id)
		if back == null or back.has_left_start:
			_reverse_victims.erase(pawn_id)


func _on_sent_to_start(pawn_id: int, by_player: int) -> void:
	if not active():
		return
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null:
		return
	var cause: StringName = StringName(str(state.ejection_causes.get(pawn_id, "")))
	if cause == &"spiky" and pawn.owner_id == me:
		_grant(&"ACH_28")
	elif cause == &"TRP_12" and by_player == me and pawn.owner_id != me:
		_mimic_victims[pawn_id] = true


## 수인 마을 광장: 내 말이 만난 사람을 모은다 (4명 모두 = ACH_38).
func _on_tile_event(pawn_id: int, _tile: int, kind: StringName, info: Dictionary) -> void:
	if kind != &"plaza" or not active():
		return
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	var host: StringName = StringName(str(info.get("host", "")))
	if pawn == null or pawn.owner_id != me or not BeastForest.HOSTS.has(host) or plaza_met.has(host):
		return
	plaza_met.append(host)
	var known: Array = PlayerSave.plaza_hosts()
	for met: StringName in plaza_met:
		if not known.has(String(met)):
			known.append(String(met))
	if known.size() >= BeastForest.HOSTS.size():
		_grant(&"ACH_38")


func _own_count(ids: Variant) -> int:
	var total: int = 0
	if not ids is Array:
		return 0
	for id: Variant in ids:
		var pawn: PlayerPawn = state.get_pawn(int(id))
		if pawn != null and pawn.owner_id == me:
			total += 1
	return total


func _bump(key: String, amount: int, goal_id: StringName) -> void:
	counter_delta[key] = int(counter_delta.get(key, 0)) + amount
	if counter_value(key) >= int(AchievementCatalog.COUNTER_GOALS.get(key, 0)):
		_grant(goal_id)


func _grant(id: StringName) -> bool:
	if tainted or not AchievementCatalog.is_open_id(id) or is_unlocked(id):
		return false
	pending.append(id)
	_fresh.append(id)
	return true


## 이 판의 달성·카운터·보드 기록을 PlayerSave에 저장한다 (여러 번 불러도 된다). 오염된 판은 저장하지 않는다.
func commit() -> void:
	if tainted or state == null or me < 1:
		return
	if not persist:
		return
	var changed: bool = false
	for id: StringName in pending:
		changed = PlayerSave.unlock_achievement(id, false) or changed
	for key: String in counter_delta:
		if int(counter_delta[key]) > 0:
			PlayerSave.add_achievement_counter(key, int(counter_delta[key]), false)
			changed = true
	if toured:
		changed = PlayerSave.mark_toured_board(board_id, false) or changed
	if law_board != "":
		changed = PlayerSave.mark_law_board(law_board, false) or changed
	for host: StringName in plaza_met:
		changed = PlayerSave.mark_plaza_host(host, false) or changed
	pending.clear()
	counter_delta.clear()
	toured = false
	law_board = ""
	plaza_met.clear()
	if changed:
		PlayerSave.save()
