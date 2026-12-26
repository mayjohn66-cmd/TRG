# File: res://core_engine/special_victory.gd
# Class: class_name SpecialVictory
# Role: 🏆 중앙 법전의 특수 승리 교칙 판정과 기록 갱신. 조건을 달성한 사람은 다음 순위로 졸업하고, 달성된 교칙은 법전에서 사라진다
class_name SpecialVictory
extends RefCounted

## 사도 포위망: 경보 뒤 한 바퀴를 버텨야 하는 교칙 (update_siege).
const SIEGE_LAW: String = "LAW_05"
## 방해령 허리케인 포스!!: 방해령 3종을 손패에 모은 채로 '내 차례를 끝낼 때'만 달성된다 (남의 차례 끝·라운드 끝 판정에서는 세지 않는다).
const HURRICANE_LAW: String = "LAW_09"
## 천원돌파 (1.4.0 M6): 일반 완주(4/4)보다 먼저 인정한다 (10.8 P4).
const GIGA_LAW: String = "LAW_11"
## 완벽한 균형 (1.5.0 M4): 내 차례가 끝나는 순간에 센다 (note_balance).
const BALANCE_LAW: String = "LAW_12"


## 이 플레이어가 지금 법전의 특수 승리 조건 하나를 달성했다면 그 교칙 ID(법전 순서로 첫 번째), 아니면 빈 값.
static func achieved_by(state: GameState, player_id: int) -> StringName:
	for law: LawResource in state.rulebook.active_laws_queue:
		if law is VictoryLaw and (law as VictoryLaw).achieved(state, player_id):
			if law.law_id == SIEGE_LAW and not state.siege_ready.has(player_id):
				continue  # 사도 포위망은 경보 뒤 한 바퀴를 버텨야 졸업한다
			if law.law_id == HURRICANE_LAW and (state.judge_turn_player != player_id or SharedHand.active(state)):
				continue  # 방해령 허리케인 포스!!는 내 차례를 끝내는 순간에만 판정한다 · 공용 손패 동안은 판정을 미룬다 (1.4.0 026-⑥)
			return StringName(law.law_id)
	return &""


## 천원돌파가 법전에 있고 이 사람이 이미 달성했는가 (일반 완주 졸업을 미루고 차례 끝에 LAW_11로 졸업시킨다).
static func giga_pending(state: GameState, player_id: int) -> bool:
	for law: LawResource in state.rulebook.active_laws_queue:
		if law is VictoryLaw and law.law_id == GIGA_LAW and (law as VictoryLaw).achieved(state, player_id):
			return true
	return false


## 천원돌파를 누군가 아직 이룰 수 있는가: 졸업하지 않은 사람 중 남은(완주 안 한) 말이 3개 이상인 사람이 있다 (10.8 P1).
static func giga_possible(state: GameState) -> bool:
	for player_id: int in state.player_ids:
		if state.is_graduated(player_id):
			continue
		if state.pawns_of(player_id).filter(func(pawn: PlayerPawn) -> bool: return not pawn.is_finished).size() >= 3:
			return true
	return false


## 완벽한 균형을 누군가 아직 이룰 수 있는가: 졸업하지 않은 사람 중 남은(완주 안 한) 말이 2개 이상인 사람이 있다.
static func balance_possible(state: GameState) -> bool:
	for player_id: int in state.player_ids:
		if state.is_graduated(player_id):
			continue
		if state.pawns_of(player_id).filter(func(pawn: PlayerPawn) -> bool: return not pawn.is_finished).size() >= 2:
			return true
	return false


## 이 교칙이 지금 판에서 나올 만한가 (증강 드래프트·자동 법전 공통).
static func law_possible(state: GameState, law_id: String) -> bool:
	match law_id:
		GIGA_LAW: return giga_possible(state)
		BALANCE_LAW: return balance_possible(state)
	return true


## 완벽한 균형: turn_player의 차례가 끝날 때 16칸 간격인 말 한 쌍이 있으면 +1 (두 쌍이어도 +1, 같은 자리를 지켜도 다음 차례에 또 센다).
## 법전에 걸려 있을 때만 센다. 셌으면 그 한 쌍 [뒤 말 id, 앞 말 id].
static func note_balance(state: GameState, turn_player: int) -> Array[int]:
	if turn_player < 1 or state.is_graduated(turn_player) or not state.rulebook.has_law(BALANCE_LAW):
		return [] as Array[int]
	var pair: Array[int] = VictoryLaw.balance_pair(state, turn_player)
	if not pair.is_empty():
		state.add_stat(turn_player, VictoryLaw.BALANCE)
	return pair


## 법전에 걸린 이 교칙의 목표 수치 (없으면 교칙 기본값).
static func goal_of(state: GameState, law_id: String) -> int:
	for law: LawResource in state.rulebook.active_laws_queue:
		if law is VictoryLaw and law.law_id == law_id:
			return (law as VictoryLaw).goal()
	var fresh: LawResource = LawRegistry.create(law_id)
	return (fresh as VictoryLaw).goal() if fresh is VictoryLaw else 0


## 달성까지 딱 한 걸음 남았나 (1.01 리치 사이렌): 세는 기록은 1 남음. 카이지(한 차례 누적 칸 수 최고 기록)는 쌓이는 기록이 아니라 제외.
static func is_reach(state: GameState, law: VictoryLaw, player_id: int) -> bool:
	if law.stat_key == VictoryLaw.BEST_MOVE or state.is_graduated(player_id):
		return false
	return law.goal() - law.progress(state, player_id) == 1


## 사도 포위망 경보를 갱신한다 (특수 승리 판정 직전). 기습 승리를 막기 위해 포위망은 두 번에 걸쳐 판정한다:
## 1) 자기 차례 끝에 처음 완성하면 경보(armed)만 울린다. 2) 다음 자기 차례가 끝날 때도 유지하고 있으면 졸업 자격(ready).
## 그 사이 누구의 판정에서든 포위망이 깨지면(처치·사출·업기 등) 경보가 풀린다. turn_player가 -1이면(라운드 끝 판정) 깨짐만 본다.
## {"armed": [새로 경보가 울린 사람], "broken": [경보가 풀린 사람]}
static func update_siege(state: GameState, turn_player: int) -> Dictionary:
	var result: Dictionary = {"armed": [], "broken": []}
	state.siege_ready.clear()
	var law: VictoryLaw = null
	for entry: LawResource in state.rulebook.active_laws_queue:
		if entry is VictoryLaw and entry.law_id == SIEGE_LAW:
			law = entry
	if law == null:
		state.siege_armed.clear()
		return result
	for player_id: int in state.player_ids:
		if state.is_graduated(player_id):
			state.siege_armed.erase(player_id)
			continue
		if not law.achieved(state, player_id):
			if state.siege_armed.has(player_id):
				state.siege_armed.erase(player_id)
				(result["broken"] as Array).append(player_id)
			continue
		if player_id != turn_player:
			continue
		if state.siege_armed.has(player_id):
			state.siege_ready[player_id] = true
		else:
			state.siege_armed[player_id] = state.round_number
			(result["armed"] as Array).append(player_id)
	return result


## 사도 포위망 경보가 울린 상태인가 (화면 표시·봇 견제용).
static func siege_armed(state: GameState, player_id: int) -> bool:
	return state.siege_armed.has(player_id)


## 누군가 졸업했다: 특수 승리로 졸업했으면 그 교칙을 법전에서 지운다.
static func on_graduated(state: GameState, _player_id: int, reason: StringName) -> void:
	if VictoryLaw.is_victory_id(String(reason)):
		state.rulebook.remove_law_by_id(String(reason))


## 순간 기록을 갱신한다: 그 교칙이 법전에 있을 때만 센다.
static func note_session(state: GameState, player_id: int, key: StringName, value: int) -> void:
	for law: LawResource in state.rulebook.active_laws_queue:
		if law is VictoryLaw and (law as VictoryLaw).stat_key == key:
			state.max_stat(player_id, key, value)
			return


## 교칙이 새로 제정되면 그 교칙의 기록은 모두 제정한 시점부터 0에서 새로 센다 (이미 쌓인 처치·빵집·사출 기록이나 깔려 있던 설치물 때문에 제정하자마자 달성되는 것을 막는다).
## 지금 판 상태로 정해지는 기록(사도 포위망·방해령 손패)은 경보·내 차례 끝 판정으로 따로 막는다.
static func on_law_enacted(state: GameState, law: LawResource) -> void:
	if not (law is VictoryLaw):
		return
	var victory: VictoryLaw = law
	if victory.stat_key == VictoryLaw.ESTATE:
		state.exempt_existing_attachments()
		return
	for player_id: int in state.player_ids:
		state.reset_stat(player_id, victory.stat_key)


## 아직 방어 여부가 정해지지 않은 공격이 올린 이 사람의 기록. 화면은 이만큼 빼고 보여 준다 (방어하면 되돌아갈 처치를 미리 '달성'으로 보이지 않게).
## - 피해자가 막을 방어 카드를 들고 있던 공격은 처음부터 기록에 넣지 않는다(stats_committed=false): 뺄 것이 없다.
## - 이미 기록에 들어간 공격(막을 카드가 없었다)은 확정이라 빼지 않는다. 단 지금 방어 창이 떠 있는 공격(pending_attack)이거나,
##   아직 묻지 않았는데 피해자가 그 뒤에 막을 카드를 쥐게 된 공격은 빼 둔다.
## 2026-11-24 제보(일본어): 확정된 처치까지 빼서, 처치 순간 화면은 9/10인데 실제 기록은 10이라 '한 걸음 남았는데' 특수 승리가 났다.
static func undecided_stat(state: GameState, player_id: int, key: StringName, pending_attack: int = -1) -> int:
	var total: int = 0
	for entry: Dictionary in state.attack_log:
		if not bool(entry.get("stats_committed", true)) or bool(entry["countered"]):
			continue
		var open: bool = int(entry["id"]) == pending_attack
		if not open and not bool(entry["offered"]):
			open = _victim_can_answer(state, entry)
		if not open:
			continue
		var owner: int = int(entry["victim"]) if key == VictoryLaw.EJECTED else int(entry.get("attacker", -1))
		if owner == player_id:
			total += int((entry["stats"] as Dictionary).get(key, 0))
	return total


static func _victim_can_answer(state: GameState, entry: Dictionary) -> bool:
	var victim: int = int(entry["victim"])
	if state.is_banned(victim):
		return false
	for card_id: StringName in state.hands.get(victim, []):
		if CardCounter.answers(state, card_id, entry):
			return true
	return false


## 화면에 보여 줄 진행도: 방어 여부가 정해지지 않은 공격의 기록은 뺀다.
static func shown_progress(state: GameState, law: VictoryLaw, player_id: int, pending_attack: int = -1) -> int:
	return law.progress(state, player_id) - undecided_stat(state, player_id, law.stat_key, pending_attack)


## 툴팁용 진행도: [{player, value, goal, danger, done}]
static func progress_rows(state: GameState, law: VictoryLaw) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for player_id: int in state.player_ids:
		rows.append({"player": player_id, "value": law.progress(state, player_id), "goal": law.goal(),
			"danger": law.is_danger(state, player_id), "done": state.is_graduated(player_id)})
	return rows
