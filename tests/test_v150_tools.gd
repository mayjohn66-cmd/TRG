# File: res://tests/test_v150_tools.gd
# Class: class_name TestV150Tools
# Role: 1.5.0 판정 도구 3종 (V1_5_UPDATE_PLAN 3절) - 육각 연필(6면 균등·별 10칸+한 번 더) · 인형뽑기(인형 3종 선택·놓치면 1칸) · 낚싯대(100분율·황금 대어 한 번 더)
#       · 기대값 · 등록·잠금 · 파워 게이지 · 컴퓨터의 인형 고르기 · 굴림 행동 값.
class_name TestV150Tools
extends TestCase

const IDS: Array[StringName] = [&"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING"]


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_registry_and_release_gate() -> void:
	for id: StringName in IDS:
		var tool: BaseJudgmentTool = ToolRegistry.create(id)
		check(tool != null and tool.tool_id == id, "%s 생성" % id)
		check(ToolRegistry.ALL_IDS.has(id) and AugmentRegistry.SWAPPABLE_TOOLS.has(id), "%s는 도구 목록·교체 증강 풀에 있다" % id)
		check_eq(str(ReleaseGate.TOOL_SINCE.get(id, "")), "1.5.0", "%s는 1.5.0 공개" % id)
		check(ToolRegistry.spec_text(id) != "" and MainBoard.TOOL_CARDS.has(id) and MainBoard.TOOL_RULES.has(id), "%s 족보표·도구 카드·도감 표" % id)
		check(not ToolRegistry.ZERO_OUTCOME.has(id), "%s는 0칸이 없다" % id)
		check(not PacingDirector.REROLL_TOOLS.has(id), "%s는 사람·컴퓨터가 같은 확률표 (몰래 다시 굴리지 않는다)" % id)
	var was: bool = ReleaseGate.preview
	ReleaseGate.preview = false
	var locked: bool = ReleaseGate.compare(ReleaseGate.current_version(), "1.5.0") < 0
	for id: StringName in IDS:
		check_eq(ReleaseGate.tool_open(id), not locked, "%s는 1.5.0 전에는 잠겨 있다" % id)
	ReleaseGate.preview = was


func test_pencil_table() -> void:
	var tool := ToolPencil.new()
	var rng := _rng(21)
	var counts: Dictionary = {}
	var total: int = 0
	const RUNS: int = 30000
	for _run: int in RUNS:
		var result: RollResult = tool.roll(rng)
		var face: int = int(result.details["face"])
		counts[face] = int(counts.get(face, 0)) + 1
		total += result.steps
		if result.steps != (10 if face == 6 else face) or result.reroll != (face == 6) or result.ends_turn or result.can_continue:
			check(false, "연필 결과가 표와 다르다: %s" % str(result.to_dict()))
			return
	for face: int in range(1, 7):
		check(absf(float(counts.get(face, 0)) / RUNS - 1.0 / 6.0) < 0.01, "%d번 면 1/6 (%s)" % [face, str(counts)])
	check(absf(float(total) / RUNS - 25.0 / 6.0) < 0.06, "1회 EV 4.17 (%.2f)" % (float(total) / RUNS))


func test_fishing_table() -> void:
	var share: int = 0
	var ev: float = 0.0
	for entry: Array in ToolFishing.CATCHES:
		share += int(entry[2])
		ev += float(entry[1]) * float(entry[2]) / 100.0
	check_eq(share, 100, "확률 합 100%")
	check(is_equal_approx(ev, 5.20), "1회 EV 5.20 (%.2f)" % ev)
	var tool := ToolFishing.new()
	var rng := _rng(22)
	var counts: Dictionary = {}
	const RUNS: int = 30000
	for _run: int in RUNS:
		var result: RollResult = tool.roll(rng)
		counts[result.steps] = int(counts.get(result.steps, 0)) + 1
		if result.reroll != (result.steps == 12) or result.ends_turn or result.can_continue:
			check(false, "황금 대어만 한 번 더: %s" % str(result.to_dict()))
			return
	for entry: Array in ToolFishing.CATCHES:
		check(absf(float(counts.get(int(entry[1]), 0)) / RUNS - float(entry[2]) / 100.0) < 0.012, "%s %d%% (%s)" % [entry[0], entry[2], str(counts)])


func test_claw_three_dolls() -> void:
	var rng := _rng(23)
	var expected: Array[float] = [3.25, 5.20, 5.95]
	const RUNS: int = 20000
	for doll: int in 3:
		check(is_equal_approx(ToolClaw.expected(doll), expected[doll]), "%s EV %.2f" % [ToolClaw.DOLL_NAMES[doll], expected[doll]])
		var tool := ToolClaw.new()
		var wins: int = 0
		var seen: Dictionary = {}
		for _run: int in RUNS:
			tool.prefer_doll(doll)
			var result: RollResult = tool.roll(rng)
			if int(result.details["doll"]) != doll or result.reroll or result.ends_turn or result.can_continue:
				check(false, "고른 인형이 그대로, 한 번 더·턴 종료 없음: %s" % str(result.to_dict()))
				return
			if bool(result.details["success"]):
				wins += 1
				seen[result.steps] = true
			elif result.steps != 1:
				check(false, "놓치면 1칸")
				return
		check(absf(float(wins) / RUNS - float(ToolClaw.DOLLS[doll][1]) / 100.0) < 0.015, "%d번 인형 성공률 %.3f" % [doll, float(wins) / RUNS])
		check_eq(seen.keys().size(), int(ToolClaw.DOLLS[doll][3]) - int(ToolClaw.DOLLS[doll][2]) + 1, "범위의 칸이 모두 나온다 (%s)" % str(seen.keys()))
	var fresh := ToolClaw.new()
	fresh.prefer_doll(ToolClaw.LARGE)
	fresh.roll(rng)
	check_eq(int(fresh.roll(rng).details["doll"]), ToolClaw.MEDIUM, "고르지 않은 굴림은 중형 (매번 새로 고른다)")
	fresh.prefer_doll(9)
	check_eq(int(fresh.roll(rng).details["doll"]), ToolClaw.MEDIUM, "없는 인형 번호는 중형")


func _make_manager() -> TurnManager:
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.draft_enabled = false
	tree.root.add_child(manager)
	manager.start_game([1, 2] as Array[int], 4242, {})
	return manager


## 굴림 행동의 doll 값이 그대로 쓰이고, 이상한 값·값 없음은 중형이 된다.
func test_claw_choice_travels_with_the_roll_action() -> void:
	for entry: Array in [[{"doll": 0}, 0], [{"doll": 2}, 2], [{"doll": 2.0}, 2], [{"doll": "2"}, 1], [{}, 1]]:
		var manager: TurnManager = _make_manager()
		manager.state.tools[1] = ToolRegistry.create(&"DICE_CLAW")
		var seen: Array[Dictionary] = []
		manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
			if kind == &"roll_resolved": seen.append(data["result"]))
		manager.act(&"proceed")
		manager.act(&"roll", entry[0])
		check(seen.size() == 1 and int(seen[0]["details"]["doll"]) == int(entry[1]), "%s → 인형 %d (%s)" % [str(entry[0]), entry[1], str(seen)])
		tree.root.remove_child(manager)
		manager.free()


func test_power_gauge_only_matters_with_full_power() -> void:
	var state := make_state(2, 3)
	for id: StringName in [&"DICE_PENCIL", &"DICE_FISHING"]:
		check(UtilityAugments.POWER_GAUGE_TOOLS.has(id), "%s는 파워 게이지 도구" % id)
		state.full_power_players.erase(1)
		check_eq(UtilityAugments.full_power_bonus(state, 1, id, 0.95), 0, "증강이 없으면 세기는 연출일 뿐")
		state.full_power_players[1] = true
		check_eq(UtilityAugments.full_power_bonus(state, 1, id, 0.9), UtilityAugments.FULL_POWER_STEPS, "[풀 파워] 85% 이상이면 +2")
		check_eq(UtilityAugments.full_power_bonus(state, 1, id, 0.5), 0, "모자라면 0")
	check(not UtilityAugments.POWER_GAUGE_TOOLS.has(&"DICE_CLAW"), "인형뽑기는 게이지가 없다")
	var was: bool = ReleaseGate.preview
	for open: bool in [true, false]:
		ReleaseGate.preview = open
		var text: String = AugmentRegistry.get_def(UtilityAugments.FULL_POWER).describe(state, 1)
		check_eq(text.contains("연필·낚싯대"), open, "[풀 파워] 설명은 잠금이 풀린 판에서만 새 도구를 적는다: %s" % text)
		if open:
			for language: String in ["en", "ja"]:
				var shown: String = L10n.translate_text(text, language)
				check(not L10n.has_hangul(shown), "번역 %s: %s" % [language, shown])
	ReleaseGate.preview = was


## 완주각 → 소형, 추격각 → 중형·대형 (V1_5 3.2).
func test_bot_picks_a_doll() -> void:
	var state := make_state(2, 3)
	state.round_number = 5
	check_eq(BotBrain.choose_doll(state, 1), ToolClaw.MEDIUM, "아무 일도 없으면 표준인 중형")
	var mine: PlayerPawn = state.pawns_of(1)[0]
	var enemy: PlayerPawn = state.pawns_of(2)[0]
	for steps: Array in [[12, ToolClaw.LARGE], [7, ToolClaw.MEDIUM]]:
		place(state, mine.entity_id, 2)
		var path: Array[int] = MoveExecutor.preview_path(state, mine, int(steps[0]))
		place(state, enemy.entity_id, path.back())
		check_eq(BotBrain.choose_doll(state, 1), int(steps[1]), "%d칸 앞의 적을 노린다" % steps[0])
	place(state, enemy.entity_id, 3)
	for tile: int in range(1, BoardSpec.tile_count):
		if state.board.distance_to_goal(tile, true) == 3:
			place(state, mine.entity_id, tile)
			break
	check_eq(BotBrain.choose_doll(state, 1), ToolClaw.SMALL, "3칸이면 완주: 안전한 소형")


## 상태 알약·카운터의 대박 표시는 참/거짓 값만 본다: 다른 도구가 같은 이름으로 배열을 쓰면(복권의 gold) 오류가 난다.
func test_jackpot_flags_are_plain_booleans_for_every_tool() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var flags: Array[String] = ["full", "again"]
	flags.append_array(HeroStepCounter.JACKPOT_FLAGS)
	for id: StringName in ToolRegistry.ALL_IDS:
		var tool: BaseJudgmentTool = ToolRegistry.create(id)
		for _n: int in 60:
			var details: Dictionary = tool.roll(rng).to_dict()["details"]
			for flag: String in flags:
				check(not details.get(flag, false) is Array and not details.get(flag, false) is Dictionary, "%s: %s 값이 참/거짓이 아니다" % [id, flag])
	check_eq(ToolStatusPill.kind_for(ToolClaw.of_doll(2, true).to_dict()), ToolStatusPill.Kind.JACKPOT, "대형 황금 인형은 대박 색")
	check_eq(ToolStatusPill.kind_for(ToolClaw.of_doll(0, true).to_dict()), ToolStatusPill.Kind.NORMAL, "소형 인형은 평소 색")


func test_captions() -> void:
	check_eq(ToolPencil.caption(ToolPencil.of_face(6).details, 10), "★주관식 적중! 한 번 더!", "별 면")
	check_eq(ToolPencil.caption(ToolPencil.of_face(3).details, 3), "정답은 3번!", "숫자 면")
	check_eq(ToolClaw.caption(ToolClaw.of_doll(2, false).details, 1), "앗, 놓쳤다!", "놓침")
	check_eq(ToolClaw.caption(ToolClaw.of_doll(2, true).details, 12), "★대형 황금 인형 획득!", "황금 인형")
	check_eq(ToolFishing.caption(ToolFishing.of_catch(&"golden").details, 12), "★황금 대어! 한 번 더!", "황금 대어")
