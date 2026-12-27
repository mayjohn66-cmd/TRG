# File: res://tests/test_achievements.gd
# Class: class_name TestAchievements
# Role: 1.4.0 스팀식 도전과제 (HANDOFF-073) 검사 - 30종 + 1.5.0 10종 카탈로그 · 달성 마스크/누적 카운터 기록 코드 왕복 · 구형 코드 하위 호환 ·
#       소급(ACH_12 제외) · 판 안 추적(트리거·치트/대타 제외·누적) · 토스트 FIFO/배치/비차단 · 오버레이 카드 상태.
class_name TestAchievements
extends TestCase

const PATH: String = "user://test_achievements_save.json"

var _saved_path: String = ""
var _saved_browser: bool = false
var _saved_preview: bool = ReleaseGate.preview


func setup() -> void:
	_saved_preview = ReleaseGate.preview
	_saved_path = PlayerSave.storage_path
	_saved_browser = PlayerSave.use_browser
	PlayerSave.storage_path = PATH
	PlayerSave.use_browser = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	PlayerSave.set_value("player_tag", "AB23")


func cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.storage_path = _saved_path
	PlayerSave.use_browser = _saved_browser
	ReleaseGate.preview = _saved_preview
	PlayerSave.reset_cache()
	super()


func _tracker(state: GameState, me: int = 1) -> AchievementTracker:
	var tracker := AchievementTracker.new()
	tracker.begin(state, me, &"classic")
	return tracker


func test_catalog_counts_follow_the_release_gate() -> void:
	setup()
	# 1.5.0이 닫혀 있으면 1.4.0 30종 그대로, 열리면 40종
	for open: bool in [false, true]:
		ReleaseGate.preview = open
		var tag: String = "1.5.0 열림" if open else "1.5.0 닫힘"
		check_eq(AchievementCatalog.count(), 40 if open else 30, "도전과제 수 " + tag)
		check_eq(AchievementCatalog.ids().size(), 40 if open else 30, "id 수 " + tag)
		var expected: Dictionary = {&"all": 40, &"intro": 7, &"conquer": 4, &"law": 9, &"scene": 11, &"grind": 9} if open else {&"all": 30, &"intro": 6, &"conquer": 4, &"law": 6, &"scene": 8, &"grind": 6}
		for key: StringName in expected:
			check_eq(AchievementCatalog.filter_count(key), int(expected[key]), "필터 %s %s" % [key, tag])
		var hidden: int = AchievementCatalog.open_defs().filter(func(def: Dictionary) -> bool: return bool(def.get("hidden", false))).size()
		check_eq(hidden, 4 if open else 3, "히든 수 " + tag)
		check_eq(AchievementCatalog.is_open_id(&"ACH_31"), open, "ACH_31 잠금 " + tag)
		check_eq(AchievementCatalog.display_desc(&"ACH_16", false), "특수 승리 법전 %d종 전체 수집" % (13 if open else 11), "법전왕 조건 글 = 지금 열린 법전 수 " + tag)
		check_eq(int(AchievementCatalog.progress_of(&"ACH_16")["goal"]), 13 if open else 11, "법전왕 목표 " + tag)
	cleanup()


func test_catalog_order_is_the_code_bit_order() -> void:
	for index: int in AchievementCatalog.DEFS.size():
		check_eq(AchievementCatalog.DEFS[index]["id"], StringName("ACH_%02d" % (index + 1)), "비트 %d" % index)
	check_eq(AchievementCatalog.ids()[0], &"ACH_01", "비트 0 = ACH_01")
	check_eq(AchievementCatalog.ids()[29], &"ACH_30", "비트 29 = ACH_30")
	check(not AchievementCatalog.is_retro(&"ACH_12"), "Q1: 잭 오 랜턴은 소급 불가")
	check_eq(AchievementCatalog.tour_boards(), [&"classic", &"monatium", &"belatien", &"spirit_mountain", &"ghost_swamp"] as Array[StringName], "엘리아스 일주 5종")
	check_eq(AchievementCatalog.display_name(&"ACH_28", false), "???", "히든은 달성 전 ???")
	check(AchievementCatalog.display_name(&"ACH_28", true) != "???", "달성하면 이름 공개")


func test_short_code_unchanged_without_achievements() -> void:
	setup()
	PlayerSave.mark_law("LAW_01")
	var code: String = PlayerSave.short_code()
	check(not code.contains("-") or code.count("-") == 1, "업적이 없으면 예전 형식 그대로: " + code)
	check_eq(code, "AB23-0100", "법전 1개 = 예전 코드")
	cleanup()


func test_achievement_suffix_round_trip() -> void:
	setup()
	PlayerSave.unlock_achievement(&"ACH_02")
	PlayerSave.unlock_achievement(&"ACH_30")
	PlayerSave.add_achievement_counter(AchievementCatalog.KILLS, 14)
	PlayerSave.add_achievement_counter(AchievementCatalog.DEFENSES, 99)  # 목표치 20에서 멈춘다
	PlayerSave.add_achievement_counter(AchievementCatalog.FULL_POWER, 6)
	PlayerSave.mark_toured_board(&"belatien")
	check_eq(PlayerSave.achievement_counter(AchievementCatalog.DEFENSES), 20, "카운터는 목표치에서 멈춘다")
	var code: String = PlayerSave.short_code()
	var parts: PackedStringArray = code.split("-")
	check_eq(parts.size(), 3, "업적이 있으면 꼬리가 붙는다: " + code)
	check_eq(parts[2].length(), 10, "꼬리는 base32 10글자")
	var bits: int = PlayerSave.achievement_bits()
	check_eq(PlayerSave.decode_achievement_bits(PlayerSave.encode_achievement_bits(bits)), bits, "base32 왕복")
	check_eq(PlayerSave.decode_achievement_bits(parts[2].to_lower()), bits, "소문자도 읽는다")
	check_eq(PlayerSave.decode_achievement_bits("ILOU000000"), -1, "base32에 없는 글자는 거절")
	# 새 브라우저에서 코드로 복구
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	check(PlayerSave.import_short(code), "꼬리 달린 코드를 불러온다")
	check(PlayerSave.has_achievement(&"ACH_02") and PlayerSave.has_achievement(&"ACH_30"), "업적 비트 복구")
	check_eq(PlayerSave.achievement_counter(AchievementCatalog.KILLS), 14, "사출 카운터 복구")
	check_eq(PlayerSave.achievement_counter(AchievementCatalog.DEFENSES), 20, "방어 카운터 복구")
	check_eq(PlayerSave.achievement_counter(AchievementCatalog.FULL_POWER), 6, "풀 파워 카운터 복구")
	check_eq(PlayerSave.toured_boards(), ["belatien"], "일주 보드 복구")
	check(PlayerSave.parse_short("AB23-0000-ZZZZZZZZZZ").is_empty(), "49비트를 넘는 꼬리는 거절")
	check(PlayerSave.parse_short("AB23-0000-12345").is_empty(), "꼬리 길이가 틀리면 거절")
	cleanup()


## HANDOFF-101 M5: ACH_31~40은 꼬리 끝 2글자(10비트). 하나도 없으면 1.4.0 코드와 똑같고, 구형 코드는 미달성(0)으로 읽는다.
func test_v150_code_extension_is_backward_compatible() -> void:
	setup()
	PlayerSave.unlock_achievement(&"ACH_02")
	PlayerSave.unlock_achievement(&"ACH_30")
	PlayerSave.add_achievement_counter(AchievementCatalog.KILLS, 14)
	PlayerSave.mark_law("LAW_01")
	PlayerSave.apply_retroactive()  # 법전 개척자 등 소급분까지 채운 기록
	var old_code: String = PlayerSave.short_code()
	check_eq(old_code.length(), "AB23-0100-".length() + 10, "신규 업적이 없으면 1.4.0 코드 그대로: " + old_code)
	PlayerSave.unlock_achievement(&"ACH_31")
	PlayerSave.unlock_achievement(&"ACH_40")
	var new_code: String = PlayerSave.short_code()
	var parts: PackedStringArray = new_code.split("-")
	check_eq(parts[1], "010000", "확장 코드는 셋째 바이트를 항상 넣는다: " + new_code)
	check_eq(parts[2].length(), 12, "꼬리 10글자 + 확장 2글자")
	check_eq(parts[2].left(10), old_code.split("-")[2], "앞 10글자는 1.4.0 꼬리와 같다")
	for typed: String in [new_code, new_code.to_lower(), new_code.replace("-", ""), " %s " % new_code.replace("-", " - ")]:
		check_eq(PlayerSave.tidy_short(typed), new_code, "다듬기 [%s]" % typed)
	# 새 브라우저: 확장 코드 → 전부 복구
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	check(PlayerSave.import_any(new_code), "확장 코드를 불러온다")
	for id: String in ["ACH_02", "ACH_30", "ACH_31", "ACH_40"]:
		check(PlayerSave.has_achievement(id), "확장 코드 복구: " + id)
	check(not PlayerSave.has_achievement("ACH_32"), "없는 것은 채우지 않는다")
	check_eq(PlayerSave.achievement_counter(AchievementCatalog.KILLS), 14, "카운터도 그대로")
	check_eq(PlayerSave.short_code(), new_code, "다시 내보내도 같은 코드")
	# 새 브라우저: 구형 코드 → 1.4.0 기록 100% + 신규는 0
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	check(PlayerSave.import_any(old_code), "1.4.0 코드를 불러온다")
	check(PlayerSave.has_achievement("ACH_02") and PlayerSave.has_achievement("ACH_30"), "1.4.0 업적 100% 복구")
	check_eq(PlayerSave.achievement_extra_bits(), 0, "ACH_31~40은 미달성")
	check_eq(PlayerSave.short_code(), old_code, "구형 코드는 그대로 왕복")
	# 구형 코드를 지금 기록 위에 불러와도 신규 업적은 지워지지 않는다
	PlayerSave.unlock_achievement(&"ACH_36")
	check(PlayerSave.import_any(old_code) and PlayerSave.has_achievement("ACH_36"), "합치기: 이미 딴 신규 업적 유지")
	check(PlayerSave.parse_short("AB23-010000-0000000000UU").is_empty(), "확장에 없는 글자는 거절")
	check(PlayerSave.parse_short("AB23-010000-00000000001").is_empty(), "확장 1글자는 거절")
	cleanup()


## 비트 전수: 1.4.0 꼬리 30비트와 확장 10비트가 하나씩 정확히 왕복한다.
func test_every_achievement_bit_round_trips() -> void:
	setup()
	for def: Dictionary in AchievementCatalog.DEFS:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
		PlayerSave.reset_cache()
		PlayerSave.set_value("player_tag", "AB23")
		PlayerSave.unlock_achievement(def["id"], false)
		var code: String = PlayerSave.short_code()
		PlayerSave.reset_cache()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
		check(PlayerSave.import_short(code), "%s 코드 %s" % [def["id"], code])
		check_eq(PlayerSave.achievements(), [str(def["id"])], "%s만 복구" % def["id"])
	cleanup()


func test_legacy_code_restores_with_silent_retro() -> void:
	setup()
	# 1.3.x 코드: 법전 LAW_02·LAW_05 + 불닭 Lv.3·Lv.5 (업적 꼬리 없음)
	var laws: int = (1 << 1) | (1 << 4)
	var buldak: int = (1 << 2) | (1 << 4)
	var legacy: String = "CD45-%02X%02X" % [laws, buldak]
	check(PlayerSave.import_short(legacy), "구형 코드 100% 복구")
	for id: String in ["ACH_01", "ACH_07", "ACH_08", "ACH_11", "ACH_15"]:
		check(PlayerSave.has_achievement(id), "소급: " + id)
	check(not PlayerSave.has_achievement("ACH_12"), "Q1: LAW_02가 있어도 잭 오 랜턴은 소급하지 않는다")
	check(not PlayerSave.has_achievement("ACH_09"), "용암 미정복")
	check(not PlayerSave.has_achievement("ACH_16"), "법전 전체 미수집")
	# 긴 코드(TRG1.)도 업적을 통째로 담는다
	var long_code: String = PlayerSave.export_code()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	check(PlayerSave.import_code(long_code), "긴 코드 복구")
	check(PlayerSave.has_achievement("ACH_15"), "긴 코드에 업적 포함")
	cleanup()


func test_first_load_backfills_from_existing_records() -> void:
	setup()
	PlayerSave.mark_law("LAW_10")
	PlayerSave.mark_law("LAW_11")
	PlayerSave.record_buldak(BotTemper.LAVA, 20)
	PlayerSave.reset_cache()  # 1.4.0으로 처음 켰다
	for id: String in ["ACH_01", "ACH_09", "ACH_11", "ACH_13", "ACH_14"]:
		check(PlayerSave.has_achievement(id), "최초 로드 소급: " + id)
	cleanup()


func test_merge_unions_achievements_and_keeps_bigger_counters() -> void:
	var a: Dictionary = PlayerSave.blank()
	var b: Dictionary = PlayerSave.blank()
	a["achievements"] = ["ACH_02", "NOPE"]
	b["achievements"] = ["ACH_05"]
	a["ach_counts"] = {"kills": 3, "defenses": 50}
	b["ach_counts"] = {"kills": 9, "bogus": 4}
	a["toured_boards"] = ["classic", "moon"]
	b["law_boards"] = ["LAW_02:G"]
	var merged: Dictionary = PlayerSave.merge(a, b)
	check_eq(merged["achievements"], ["ACH_02", "ACH_05"], "합집합 · 모르는 ID 제외")
	check_eq(merged["ach_counts"], {"kills": 9, "defenses": 20}, "큰 쪽 · 목표치에서 멈춤 · 모르는 키 제외")
	check_eq(merged["toured_boards"], ["classic"], "모르는 보드 제외")
	check_eq(merged["law_boards"], ["LAW_02:G"], "보드별 법전 유지")


func test_tracker_ejections_mimic_and_spiky() -> void:
	setup()
	var state: GameState = make_state(2)
	var tracker: AchievementTracker = _tracker(state)
	tracker.persist = false
	var enemy: PlayerPawn = place(state, state.pawns_of(2)[0].entity_id, 6)
	state.note_ejection_cause(enemy, &"TRP_12")
	state.send_to_start(enemy, 1)
	tracker.on_event(&"move_resolved", {})
	var fresh: Array[StringName] = tracker.take_fresh()
	check(fresh.has(&"ACH_02"), "첫 사출")
	check(fresh.has(&"ACH_21"), "내 미믹 상자로 사출")
	for i: int in 2:
		var other: PlayerPawn = place(state, state.pawns_of(2)[i + 1].entity_id, 8 + i)
		state.send_to_start(other, 1)
	tracker.on_event(&"move_resolved", {})
	check(tracker.take_fresh().has(&"ACH_27"), "한 판 3회 사출 = 무쌍 난무")
	check_eq(tracker.counter_value(AchievementCatalog.KILLS), 3, "누적 사출 3")
	var mine: PlayerPawn = place(state, state.pawns_of(1)[0].entity_id, 10)
	state.note_ejection_cause(mine, &"spiky")
	state.send_to_start(mine, -1)
	check(tracker.take_fresh().has(&"ACH_28"), "숨은 스피키에게 사출당함 (히든)")
	cleanup()


func test_tracker_roll_and_card_triggers() -> void:
	setup()
	var state: GameState = make_state(2)
	var tracker: AchievementTracker = _tracker(state)
	tracker.persist = false
	tracker.on_event(&"roll_resolved", {"player_id": 1, "result": {"tool_id": &"DICE_PUNCH", "steps": 6, "ends_turn": false, "details": {"score": 960, "overload": true}}})
	tracker.on_event(&"roll_resolved", {"player_id": 1, "result": {"tool_id": &"DICE_CROC", "steps": 12, "details": {"full": true, "bitten": false}}})
	tracker.on_event(&"roll_resolved", {"player_id": 2, "result": {"tool_id": &"DICE_PUNCH", "steps": 6, "details": {"overload": true}}})
	var fresh: Array[StringName] = tracker.take_fresh()
	check(fresh.has(&"ACH_17") and fresh.has(&"ACH_19"), "펀치 과부하 · 악어 4회 성공")
	check_eq(fresh.size(), 2, "다른 사람 굴림은 세지 않는다")
	for i: int in 3:
		tracker.on_event(&"roll_resolved", {"player_id": 1, "result": {"tool_id": &"DICE_SODA", "steps": 0, "ends_turn": true, "details": {"burst": true}}})
	check(tracker.take_fresh().has(&"ACH_30"), "Q6: 0칸 + 턴 종료 3회 = 대흉")
	for i: int in 10:
		tracker.on_event(&"roll_boosted", {"player_id": 1, "gauge": 2})
	check(tracker.take_fresh().has(&"ACH_23"), "풀 파워 10회")
	tracker.on_event(&"augment_picked", {"player_id": 1, "augment_id": &"SUPER_21"})
	tracker.on_event(&"duel_resolved", {"winner": 1, "loser": 2})
	tracker.on_event(&"duel_revealed", {"game": DuelRules.Game.STOPWATCH, "picks": {1: 504, 2: 470}})
	tracker.on_event(&"npc_phase_resolved", {"reports": [{"display_id": &"SUM_05", "gifted": {1: 1}}]})
	tracker.on_event(&"counter_resolved", {"victim": 1, "card_id": &"CNT_01"})
	fresh = tracker.take_fresh()
	for id: StringName in [&"ACH_22", &"ACH_05", &"ACH_18", &"ACH_29", &"ACH_04"]:
		check(fresh.has(id), "트리거: %s" % id)
	# 계획대로: 카드 3장을 실제로 받았을 때만
	state.hands[1] = [&"CNT_16"] as Array[StringName]
	tracker.on_event(&"card_played", {"player_id": 1, "card_id": &"CNT_16", "counter": true})
	state.hands[1] = [&"ATK_01", &"ATK_02", &"ATK_03"] as Array[StringName]
	tracker.on_event(&"counter_resolved", {"victim": 1, "card_id": &"CNT_16"})
	check(tracker.take_fresh().has(&"ACH_20"), "계획대로 카드 3장")
	cleanup()


func test_tracker_rank_results_and_law_boards() -> void:
	setup()
	var state: GameState = make_state(2)
	var tracker := AchievementTracker.new()
	tracker.training_level = 5
	tracker.begin(state, 1, &"ghost_swamp")
	state.rank_stats[1] = {"pawns": [{"finished": false}, {"finished": false}, {"finished": false}, {"finished": false}]}
	tracker.on_event(&"player_ranked", {"player_id": 1, "rank": 1, "reason": "LAW_02"})
	var fresh: Array[StringName] = tracker.take_fresh()
	for id: StringName in [&"ACH_01", &"ACH_08", &"ACH_11", &"ACH_12", &"ACH_24"]:
		check(fresh.has(id), "판 결과: %s" % id)
	check(not fresh.has(&"ACH_10"), "특수 승리는 정석 레이서가 아니다")
	for id: StringName in fresh:
		check(AchievementTracker.RESULT_IDS.has(id), "결과 업적은 결과 화면 뒤 우하단: %s" % id)
	tracker.on_event(&"game_over", {})
	tracker.commit()
	check(PlayerSave.has_achievement(&"ACH_12"), "저장됨")
	check_eq(PlayerSave.law_boards(), ["LAW_02:G"], "1.4.0부터 보드별 법전 저장")
	check_eq(PlayerSave.toured_boards(), ["ghost_swamp"], "결과 화면까지 간 보드")
	cleanup()


func test_v150_tool_and_skill_triggers() -> void:
	setup()
	ReleaseGate.preview = true
	var state: GameState = make_state(2)
	var tracker: AchievementTracker = _tracker(state)
	var hits: Array = [[&"DICE_PENCIL", {"star": true}, &"ACH_35"], [&"DICE_FISHING", {"golden": true}, &"ACH_36"], [&"DICE_CLAW", {"gold_doll": true}, &"ACH_37"]]
	for hit: Array in hits:
		for key: String in hit[1]:
			tracker.on_event(&"roll_resolved", {"player_id": 1, "result": {"tool_id": hit[0], "steps": 3, "details": {key: false}}})
		tracker.on_event(&"roll_resolved", {"player_id": 2, "result": {"tool_id": hit[0], "steps": 12, "details": hit[1]}})
		check(tracker.take_fresh().is_empty(), "%s: 보통 결과·남의 굴림은 세지 않는다" % hit[0])
		tracker.on_event(&"roll_resolved", {"player_id": 1, "result": {"tool_id": hit[0], "steps": 12, "details": hit[1]}})
		check_eq(tracker.take_fresh(), [hit[2]] as Array[StringName], "%s 대박" % hit[0])
	for skill: StringName in [&"knight_guard", &"erase_cover", &"campfire_leap", &"camp_call", &"paper_pin"]:
		tracker.on_event(&"skill_used", {"player_id": 1, "skill": skill})
	tracker.on_event(&"skill_used", {"player_id": 2, "skill": &"erase_cover"})
	check(tracker.take_fresh().is_empty(), "신규 기물 필살기 4회 (나이트·남의 필살기 제외)")
	tracker.on_event(&"skill_used", {"player_id": 1, "skill": &"boomerang_orbit"})
	check(tracker.take_fresh().has(&"ACH_39"), "신규 기물 필살기 5회")
	cleanup()


func test_v150_plaza_hosts_accumulate_across_matches() -> void:
	setup()
	ReleaseGate.preview = true
	var state: GameState = make_state(2)
	var tracker: AchievementTracker = _tracker(state)
	var mine: int = state.pawns_of(1)[0].entity_id
	var enemy: int = state.pawns_of(2)[0].entity_id
	for host: StringName in [BeastForest.TIG, BeastForest.TIG, BeastForest.BENNY]:
		state.tile_event.emit(mine, 10, &"plaza", {"host": host})
	state.tile_event.emit(enemy, 10, &"plaza", {"host": BeastForest.LUPO})
	tracker.commit()
	check_eq(PlayerSave.plaza_hosts().size(), 2, "같은 사람은 한 번 · 남의 말은 제외")
	check_eq(AchievementCatalog.progress_of(&"ACH_38"), {"value": 2, "goal": 4}, "진행 2/4")
	var later: GameState = make_state(2)
	var second: AchievementTracker = _tracker(later)
	var pawn: int = later.pawns_of(1)[0].entity_id
	later.tile_event.emit(pawn, 10, &"plaza", {"host": BeastForest.LUPO})
	check(second.take_fresh().is_empty(), "3명째")
	later.tile_event.emit(pawn, 10, &"plaza", {"host": BeastForest.DIANA})
	check(second.take_fresh().has(&"ACH_38"), "다음 판까지 이어서 4명 = 인싸")
	second.commit()
	check_eq(PlayerSave.plaza_hosts().size(), 4, "4명 저장")
	var merged: Dictionary = PlayerSave.merge({"plaza_hosts": ["tig", "nobody"]}, {"plaza_hosts": ["diana"]})
	check_eq(merged["plaza_hosts"], ["diana", "tig"], "합집합 · 모르는 사람 제외")
	cleanup()


func test_v150_laws_and_board_win() -> void:
	setup()
	ReleaseGate.preview = true
	var state: GameState = make_state(2)
	var tracker := AchievementTracker.new()
	tracker.begin(state, 1, &"beast_forest")
	tracker.on_event(&"player_ranked", {"player_id": 1, "rank": 1, "reason": "LAW_02"})
	var fresh: Array[StringName] = tracker.take_fresh()
	check(fresh.has(&"ACH_31") and fresh.has(&"ACH_32"), "수인 숲 1위 · 수인 마을 대잔치: %s" % str(fresh))
	check(not fresh.has(&"ACH_12"), "잭 오 랜턴과는 별개")
	for pair: Array in [["LAW_12", &"ACH_33"], ["LAW_13", &"ACH_34"]]:
		var other: AchievementTracker = _tracker(make_state(2))
		other.on_event(&"player_ranked", {"player_id": 1, "rank": 2, "reason": pair[0]})
		fresh = other.take_fresh()
		check(fresh.has(pair[1]) and not fresh.has(&"ACH_31"), "공용 법전 %s" % pair[0])
		for id: StringName in fresh:
			check(AchievementTracker.RESULT_IDS.has(id), "결과 업적은 결과 화면 뒤: %s" % id)
	cleanup()


func test_v150_reverse_round_kill_uses_the_real_move() -> void:
	setup()
	ReleaseGate.preview = true
	for reverse: bool in [true, false]:
		var state: GameState = make_state(2)
		state.round_number = 8
		var tracker: AchievementTracker = _tracker(state)
		if reverse:
			state.super_status["reverse"] = state.round_number
		var mover: PlayerPawn = place(state, state.pawns_of(1)[0].entity_id, 18 if reverse else 12)
		var victim: PlayerPawn = place(state, state.pawns_of(2)[0].entity_id, 15)
		var report: MoveReport = move(state, mover.entity_id, 3)
		check(not victim.has_left_start, "적 말이 잡혔다 (역주행 %s)" % reverse)
		tracker.on_event(&"move_resolved", report.to_dict())
		var fresh: Array[StringName] = tracker.take_fresh()
		check(fresh.has(&"ACH_02"), "사출 인정")
		check_eq(fresh.has(&"ACH_40"), reverse, "역주행 무법자는 뒤로 달려 잡을 때만 (역주행 %s)" % reverse)
	cleanup()


func test_v150_achievements_stay_locked_before_release() -> void:
	setup()
	ReleaseGate.preview = false
	var state: GameState = make_state(2)
	var tracker: AchievementTracker = _tracker(state)
	tracker.on_event(&"roll_resolved", {"player_id": 1, "result": {"tool_id": &"DICE_PENCIL", "steps": 10, "details": {"star": true}}})
	for i: int in 5:
		tracker.on_event(&"skill_used", {"player_id": 1, "skill": &"erase_cover"})
	check(tracker.take_fresh().is_empty(), "닫혀 있으면 달성되지 않는다")
	PlayerSave.unlock_achievement(&"ACH_01")
	PlayerSave.unlock_achievement(&"ACH_31")
	check_eq(PlayerSave.achievement_count(), 1, "미리 열린 기록은 받아 두되 세지 않는다")
	check_eq(AchievementOverlay.rate_text(), "1 / 30 (3%)", "달성률은 30종 기준")
	cleanup()


func test_tracker_excludes_debug_and_takeover() -> void:
	setup()
	var state: GameState = make_state(2)
	var tracker: AchievementTracker = _tracker(state)
	tracker.on_event(&"duel_resolved", {"winner": 1})
	check(tracker.pending.has(&"ACH_05"), "디버그 전 달성")
	tracker.taint()
	tracker.on_event(&"augment_picked", {"player_id": 1, "augment_id": &"SUPER_21"})
	tracker.commit()
	check(not PlayerSave.has_achievement(&"ACH_05"), "Q4: 디버그를 켠 판은 켜기 전 달성분도 저장하지 않는다")
	check(not PlayerSave.has_achievement(&"ACH_22"), "Q4: 켠 뒤도 세지 않는다")
	var other: GameState = make_state(2)
	var taken: Array[bool] = [true]  # 람다는 값을 복사해 잡으므로 배열로 넘긴다
	var online: AchievementTracker = _tracker(other)
	online.takeover_check = func() -> bool: return taken[0]
	var enemy: PlayerPawn = place(other, other.pawns_of(2)[0].entity_id, 5)
	other.send_to_start(enemy, 1)
	online.on_event(&"move_resolved", {})
	check(online.take_fresh().is_empty(), "Q5: AI 대타 중 사출은 세지 않는다")
	taken[0] = false
	online.on_event(&"move_resolved", {})
	check(online.take_fresh().is_empty(), "대타 중 기준선을 따라가서 복귀 뒤에 몰아서 세지도 않는다")
	online.on_event(&"duel_resolved", {"winner": 1})
	check(online.take_fresh().has(&"ACH_05"), "복귀 뒤는 인정")
	cleanup()


func test_toast_card_is_non_blocking_and_sized() -> void:
	var card: Control = AchievementToast.build_card(&"ACH_14")
	check_eq(card.custom_minimum_size, AchievementToast.SIZE, "360×84")
	check_eq(card.z_index, 180, "z 180")
	var blocking: Array[String] = []
	var stack: Array[Node] = [card]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is Control and (node as Control).mouse_filter != Control.MOUSE_FILTER_IGNORE:
			blocking.append(String(node.name))
		stack.append_array(node.get_children())
	check(blocking.is_empty(), "입력을 막지 않는다: %s" % ", ".join(blocking))
	check_eq((card.find_child("Head", true, false) as Label).text, "도전과제 달성!", "금색 헤더")
	card.free()


func test_overlay_cards_reflect_states() -> void:
	setup()
	PlayerSave.unlock_achievement(&"ACH_14")
	PlayerSave.add_achievement_counter(AchievementCatalog.KILLS, 14)
	var unlocked: Control = AchievementOverlay.build_card(&"ACH_14")
	var progress: Control = AchievementOverlay.build_card(&"ACH_25")
	var locked: Control = AchievementOverlay.build_card(&"ACH_16")
	var hidden: Control = AchievementOverlay.build_card(&"ACH_29")
	check_eq(unlocked.get_meta("state"), &"unlocked", "달성 완료 카드")
	check_eq(progress.get_meta("state"), &"progress", "누적 진행 카드")
	check_eq((progress.find_child("ProgressText", true, false) as Label).text, "14 / 30", "진행 14/30")
	check_eq(locked.get_meta("state"), &"progress", "법전 전체 수집은 진행 바")
	check_eq(hidden.get_meta("state"), &"hidden", "히든 카드")
	check_eq((hidden.find_child("Name", true, false) as Label).text, "???", "히든 이름 ???")
	check_eq(AchievementOverlay.rate_text(), "1 / %d (3%%)" % AchievementCatalog.count(), "달성률")
	for card: Control in [unlocked, progress, locked, hidden]:
		card.free()
	cleanup()
