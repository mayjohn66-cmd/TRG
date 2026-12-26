# File: res://core_engine/turn_snapshot.gd
# Class: class_name TurnSnapshot
# Role: 턴 시작 시점의 보드 상태(기물 위치·업기·생존, 타일 설치물, 법전 큐)를 직렬화(깊은 복사)해 보관하고 즉시 복원한다 (ACT_05 롤백 / 클라이언트 동기화)
class_name TurnSnapshot
extends RefCounted

## 순수 데이터(Dictionary/Array/int/bool/StringName)만 담으므로 그대로 RPC로 전송할 수 있다.
var data: Dictionary = {}


static func capture(state: GameState) -> TurnSnapshot:
	var snapshot := TurnSnapshot.new()
	var pawn_data: Dictionary = {}
	for pawn: PlayerPawn in state.pawns:
		var carried_ids: Array[int] = []
		for carried_pawn: PlayerPawn in pawn.carried:
			carried_ids.append(carried_pawn.entity_id)
		pawn_data[pawn.entity_id] = {
			"tile": pawn.current_tile_idx,
			"history": pawn.step_history.duplicate(),
			"started": pawn.has_left_start,
			"finished": pawn.is_finished,
			"retreated_run": pawn.retreated_run,
			"revenge": pawn.revenge_boost,
			"comeback": pawn.comeback_run,
			"kind": pawn.kind,
			"unit": pawn.unit_no,
			"restrained": pawn.restrained_turns,
			"blocked": pawn.blocked_this_turn,
			"imprisoned": pawn.is_imprisoned,
			"skill_used": pawn.skill_used,
			"promoted": pawn.promoted,
			"shield": pawn.shield,
			"ward": pawn.ward,
			"ward_box": pawn.ward_box,
			"mercury": pawn.mercury,
			"turn_guard": pawn.turn_guard,
			"melon": pawn.melon_size,
			"trpg_level": pawn.trpg_level,
			"sugar_coat": pawn.sugar_coat,
			"pudding_round": pawn.pudding_round,
			"pudding_awake": pawn.pudding_awake,
			"jelly_guard_round": pawn.jelly_guard_round,
			"jelly_leap_turn": pawn.jelly_leap_turn,
			"macaron_push_turn": pawn.macaron_push_turn,
			"spinner_turn": pawn.spinner_turn,
			"spinner_moves": pawn.spinner_moves,
			"full_spin_turn": pawn.full_spin_turn,
			"spin_card_turn": pawn.spin_card_turn,
			"lego_round": pawn.lego_round,
			"lego_follows": pawn.lego_follows,
			"eraser_round": pawn.eraser_round,
			"ddakji_round": pawn.ddakji_round,
			"embers": pawn.embers,
			"ember_from": pawn.ember_from,
			"acorn": pawn.acorn,
			"move_penalty": pawn.move_penalty,
			"shield_hit": pawn.shield_broken_hit,
			"carrier": pawn.carrier.entity_id if pawn.carrier != null else -1,
			"carried": carried_ids,
		}
	var npc_data: Array[Dictionary] = []
	for npc: NeutralNPC in state.npcs:
		npc_data.append({
			"id": npc.entity_id,
			"owner": npc.owner_id,
			"tile": npc.current_tile_idx,
			"history": npc.step_history.duplicate(),
			"behavior": npc.behavior,
			"display_id": npc.display_id,
			"rounds_left": npc.rounds_left,
			"hits": npc.hits,
		})
	var attachment_data: Dictionary = {}
	for tile: TileNode in state.board.tiles:
		if not tile.attachments.is_empty():
			attachment_data[tile.tile_id] = tile.serialize_attachments()
	snapshot.data = {
		"pawns": pawn_data,
		"npcs": npc_data,
		"attachments": attachment_data,
		"laws": state.rulebook.law_ids(),
		"personal_laws": state.rulebook.personal_entries(),
		"law_stats": state.law_stats.duplicate(true),
		"attack_log": state.attack_log.duplicate(true),
		"banned": state.banned_turns.duplicate(),
		"tool_tricks": state.tool_tricks.duplicate(),
		"mass_pending": state.mass_pending.duplicate(true),
		"bonds": state.bonds.duplicate(),
		"forced_roll": state.forced_roll.duplicate(),
		"extra_turns": state.extra_turns.duplicate(),
		"utility": {"hand_bonus": state.hand_bonus.duplicate(), "lucky": state.lucky_dice.duplicate(), "revive": state.revive_charges.duplicate(),
			"move_plus": state.utility_move_plus.duplicate(), "permanent_roll": state.permanent_roll_bonus.duplicate(), "goal_shrink": state.goal_shrink_bonus, "reshuffle": state.reshuffle_round,
			"drift": state.drift_players.duplicate(), "bounties": state.bounties.duplicate(), "full_power": state.full_power_players.duplicate()},
		"rankings": state.rankings.duplicate(),
		"rank_reasons": state.rank_reasons.duplicate(),
		"rank_stats": state.rank_stats.duplicate(true),
		"diagnostic_before_graduation":state.diagnostic_before_graduation.duplicate(true),
		"meta": {
			"current_player": state.current_player,
			"reverse_move_rounds_left": state.reverse_move_rounds_left,
			"roll_bonus": state.roll_bonus,
			"corner_buff": state.corner_buff.duplicate(),
			"round_number": state.round_number,
			"amnesia_round": state.amnesia_round,
			"hammer_pending": state.hammer_pending.duplicate(),
			"hammer_bonus": state.hammer_bonus.duplicate(),
			"roll_penalty": state.roll_penalty.duplicate(),
			"loan_debt": state.loan_debt.duplicate(),
			"loan_fresh": state.loan_fresh.duplicate(),
			"appease_offer": state.appease_offer.duplicate(),
			"haunt_boost": state.haunt_boost.duplicate(),
			"hacked_turns": state.hacked_turns.duplicate(),
			"auto_law_preview": state.auto_law_preview,
			"super_status": state.super_status.duplicate(true),
			"spirits": state.spirits.duplicate(true),
			"spiky_tile": state.spiky_tile,
			"spiky_wake_round": state.spiky_wake_round,
			"feast_stack": state.feast_stack,
			"plaza_turns": state.plaza_turns.duplicate(),
			"nukes": state.nukes.duplicate(true),
			"instant_log": state.instant_log.duplicate(true),
			"shadow_clone": state.shadow_clone.duplicate(),
			"shadow_first": state.shadow_first.duplicate(),
			"turn_serial": state.turn_serial,
		},
	}
	return snapshot


static func from_dict(source: Dictionary) -> TurnSnapshot:
	var snapshot := TurnSnapshot.new()
	snapshot.data = source.duplicate(true)
	return snapshot


func to_dict() -> Dictionary:
	return data.duplicate(true)


## 스냅샷을 상태에 즉시 복원한다. 손패는 스냅샷 대상이 아니므로 그대로 유지된다
## (이번 턴 도중 소모된 개입 카드와 발동한 ACT_05 자체는 복구되지 않는다).
## restore_meta가 true면 현재 플레이어·진행 방향 등 턴 메타도 함께 되돌린다 (커맨드 undo용).
func restore(state: GameState, restore_meta: bool = false) -> void:
	var pawn_data: Dictionary = data["pawns"]
	for pawn: PlayerPawn in state.pawns:
		var entry: Dictionary = pawn_data[pawn.entity_id]
		pawn.current_tile_idx = int(entry["tile"])
		pawn.step_history.assign(entry["history"])
		pawn.has_left_start = bool(entry["started"])
		pawn.is_finished = bool(entry["finished"])
		pawn.retreated_run = bool(entry.get("retreated_run", false))
		pawn.revenge_boost = bool(entry.get("revenge", false))
		pawn.comeback_run = bool(entry.get("comeback", false))
		pawn.kind = entry["kind"]
		pawn.unit_no = int(entry["unit"])
		pawn.restrained_turns = int(entry["restrained"])
		pawn.blocked_this_turn = bool(entry["blocked"])
		pawn.is_imprisoned = bool(entry["imprisoned"])
		pawn.skill_used = bool(entry.get("skill_used", false))
		pawn.promoted = bool(entry.get("promoted", false))
		pawn.shield = bool(entry.get("shield", false))
		pawn.ward = bool(entry.get("ward", false))
		pawn.ward_box = bool(entry.get("ward_box", false))
		pawn.mercury = bool(entry.get("mercury", false))
		pawn.turn_guard = bool(entry.get("turn_guard", false))
		pawn.melon_size = int(entry.get("melon", 0))
		pawn.trpg_level = int(entry.get("trpg_level", 1))
		pawn.sugar_coat = bool(entry.get("sugar_coat", false))
		pawn.pudding_round = int(entry.get("pudding_round", 0))
		pawn.pudding_awake = bool(entry.get("pudding_awake", false))
		pawn.jelly_guard_round = int(entry.get("jelly_guard_round", -1))
		pawn.jelly_leap_turn = int(entry.get("jelly_leap_turn", -1))
		pawn.macaron_push_turn = int(entry.get("macaron_push_turn", -1))
		pawn.spinner_turn = int(entry.get("spinner_turn", -1))
		pawn.spinner_moves = int(entry.get("spinner_moves", 0))
		pawn.full_spin_turn = int(entry.get("full_spin_turn", -1))
		pawn.spin_card_turn = int(entry.get("spin_card_turn", -1))
		pawn.lego_round = int(entry.get("lego_round", -1))
		pawn.lego_follows = int(entry.get("lego_follows", 0))
		pawn.eraser_round = int(entry.get("eraser_round", -1))
		pawn.ddakji_round = int(entry.get("ddakji_round", -1))
		pawn.embers = int(entry.get("embers", 0))
		pawn.ember_from = int(entry.get("ember_from", -1))
		pawn.acorn = bool(entry.get("acorn", false))
		pawn.move_penalty = int(entry.get("move_penalty", 0))
		pawn.shield_broken_hit = bool(entry.get("shield_hit", false))
		pawn.carrier = null
		pawn.carried.clear()
	for pawn: PlayerPawn in state.pawns:
		var entry: Dictionary = pawn_data[pawn.entity_id]
		var carrier_id: int = int(entry["carrier"])
		if carrier_id != -1:
			pawn.carrier = state.get_pawn(carrier_id)
		for carried_id: Variant in entry["carried"]:
			var carried_pawn: PlayerPawn = state.get_pawn(int(carried_id))
			if carried_pawn != null:
				pawn.carried.append(carried_pawn)

	state.clear_npcs()
	for entry: Dictionary in data["npcs"]:
		var npc := NeutralNPC.new()
		npc.entity_id = int(entry["id"])
		npc.owner_id = int(entry["owner"])
		npc.current_tile_idx = int(entry["tile"])
		npc.step_history.assign(entry["history"])
		npc.behavior = entry["behavior"]
		npc.display_id = entry["display_id"]
		npc.rounds_left = int(entry.get("rounds_left", 0))
		npc.hits = int(entry.get("hits", 0))
		state.npcs.append(npc)

	for tile: TileNode in state.board.tiles:
		tile.clear_attachments()
	var attachment_data: Dictionary = data["attachments"]
	for tile_key: Variant in attachment_data.keys():
		for attachment_entry: Dictionary in attachment_data[tile_key]:
			var attachment: TileAttachment = AttachmentRegistry.from_dict(attachment_entry)
			if attachment != null:
				state.board.get_tile(int(tile_key)).add_attachment(attachment)

	state.rulebook.set_laws_from_ids(data["laws"])
	state.rulebook.set_personal_from(data.get("personal_laws", []))
	if data.has("law_stats"):
		state.law_stats = (data["law_stats"] as Dictionary).duplicate(true)
	state.attack_log.assign((data.get("attack_log", []) as Array).duplicate(true))
	state.banned_turns = (data.get("banned", {}) as Dictionary).duplicate()
	state.tool_tricks = (data.get("tool_tricks", {}) as Dictionary).duplicate()
	state.mass_pending = (data.get("mass_pending", {}) as Dictionary).duplicate(true)
	state.bonds = (data.get("bonds", {}) as Dictionary).duplicate()
	state.forced_roll = (data.get("forced_roll", {}) as Dictionary).duplicate()
	state.extra_turns = (data.get("extra_turns", {}) as Dictionary).duplicate()
	if data.has("utility"):
		var utility: Dictionary = data["utility"]
		state.hand_bonus = (utility.get("hand_bonus", {}) as Dictionary).duplicate()
		state.lucky_dice = (utility.get("lucky", {}) as Dictionary).duplicate()
		state.revive_charges = (utility.get("revive", {}) as Dictionary).duplicate()
		state.utility_move_plus = (utility.get("move_plus", {}) as Dictionary).duplicate()
		state.permanent_roll_bonus = (utility.get("permanent_roll", {}) as Dictionary).duplicate()
		state.goal_shrink_bonus = int(utility.get("goal_shrink", 0))
		state.reshuffle_round = int(utility.get("reshuffle", -1))
		state.drift_players = (utility.get("drift", {}) as Dictionary).duplicate()
		state.bounties = (utility.get("bounties", {}) as Dictionary).duplicate()
		state.full_power_players = (utility.get("full_power", {}) as Dictionary).duplicate()
	if data.has("rankings"):
		state.rankings.assign(data["rankings"])
		state.rank_reasons = (data.get("rank_reasons", {}) as Dictionary).duplicate()
		state.rank_stats = (data.get("rank_stats", {}) as Dictionary).duplicate(true)
		state.diagnostic_before_graduation=(data.get("diagnostic_before_graduation",{}) as Dictionary).duplicate(true)

	if restore_meta:
		var meta: Dictionary = data["meta"]
		state.current_player = int(meta["current_player"])
		state.reverse_move_rounds_left = int(meta["reverse_move_rounds_left"])
		state.roll_bonus = int(meta.get("roll_bonus", 0))
		state.corner_buff = (meta.get("corner_buff", {}) as Dictionary).duplicate()
		state.round_number = int(meta["round_number"])
		state.amnesia_round = int(meta.get("amnesia_round", -1))
		state.super_status = (meta.get("super_status", {}) as Dictionary).duplicate(true)
		state.spirits = (meta.get("spirits", {}) as Dictionary).duplicate(true)
		state.spiky_tile = int(meta.get("spiky_tile", -1))
		state.spiky_wake_round = int(meta.get("spiky_wake_round", 0))
		state.feast_stack = int(meta.get("feast_stack", 0))
		state.plaza_turns = (meta.get("plaza_turns", {}) as Dictionary).duplicate()
		state.nukes.assign(meta.get("nukes", []))
		state.instant_log.assign(meta.get("instant_log", state.instant_log))
		state.shadow_clone = (meta.get("shadow_clone", {}) as Dictionary).duplicate()
		state.shadow_first = (meta.get("shadow_first", {}) as Dictionary).duplicate()
		state.turn_serial = int(meta.get("turn_serial", state.turn_serial))
		state.hammer_pending = (meta.get("hammer_pending", {}) as Dictionary).duplicate()
		state.hammer_bonus = (meta.get("hammer_bonus", {}) as Dictionary).duplicate()
		state.roll_penalty = (meta.get("roll_penalty", {}) as Dictionary).duplicate()
		state.loan_debt = (meta.get("loan_debt", {}) as Dictionary).duplicate()
		state.loan_fresh = (meta.get("loan_fresh", {}) as Dictionary).duplicate()
		state.appease_offer = (meta.get("appease_offer", {}) as Dictionary).duplicate()
		state.haunt_boost = (meta.get("haunt_boost", {}) as Dictionary).duplicate()
		state.hacked_turns = (meta.get("hacked_turns", {}) as Dictionary).duplicate()
		state.auto_law_preview = str(meta.get("auto_law_preview", ""))
	state.snapshot_restored.emit()
