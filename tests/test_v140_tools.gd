# File: res://tests/test_v140_tools.gd
# Class: class_name TestV140Tools
# Role: 1.4.0 판정 도구 4종 (V1_4_UPDATE_PLAN 3절 · 10.2 B1~B5) - 악어 룰렛(함정 이빨·가속 누적·고른 이빨 판정) · 탄산캔(흔들기 폭발률·바로 따기·4회 자동)
#       · 노래방(8분할·한 번 더) · 후쿠비키(10분할·한 번 더) · 기대값 · 등록·잠금 · 컴퓨터 멈춤 기준.
class_name TestV140Tools
extends TestCase


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func test_registry_and_release_gate() -> void:
	for id: StringName in [&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE"]:
		var tool: BaseJudgmentTool = ToolRegistry.create(id)
		check(tool != null and tool.tool_id == id, "%s 생성" % id)
		check(ToolRegistry.ALL_IDS.has(id) and AugmentRegistry.SWAPPABLE_TOOLS.has(id), "%s는 도구 목록·교체 증강 풀에 있다" % id)
		check_eq(str(ReleaseGate.TOOL_SINCE.get(id, "")), "1.4.0", "%s는 1.4.0 공개" % id)
		check(ToolRegistry.spec_text(id) != "" and MainBoard.TOOL_CARDS.has(id) and MainBoard.TOOL_RULES.has(id), "%s 족보표·도구 카드·도감 표" % id)
	check(ToolRegistry.ZERO_OUTCOME.has(&"DICE_CROC") and ToolRegistry.ZERO_OUTCOME.has(&"DICE_SODA"), "악어·탄산은 0칸이 나올 수 있다")
	check(not ToolRegistry.ZERO_OUTCOME.has(&"DICE_KARAOKE") and not ToolRegistry.ZERO_OUTCOME.has(&"DICE_FUKUBIKI"), "노래방·후쿠비키는 0칸이 없다")


func test_croc_accelerates_and_bites_on_the_chosen_tooth() -> void:
	var croc := ToolCrocRoulette.new()
	croc.arm(5)
	var rng := _rng(1)
	var expected: Array[int] = [2, 5, 8]
	for press: int in 3:
		croc.prefer_tooth(press)
		var result: RollResult = croc.roll(rng)
		check(result.can_continue and result.steps == expected[press], "%d번째 이빨: 누적 %d칸" % [press + 1, expected[press]])
	var stop: RollResult = croc.cash_out()
	check(stop.steps == 8 and not stop.can_continue and not croc.has_pending_state(), "멈추면 누적 8칸 확정")
	croc.arm(2)
	croc.prefer_tooth(0)
	croc.roll(rng)
	croc.prefer_tooth(2)
	var bite: RollResult = croc.roll(rng)
	check(bite.ends_turn and bite.steps == 0 and bool(bite.details["bitten"]) and int(bite.details["lost"]) == 2, "고른 이빨이 함정이면 콰직, 0칸·턴 종료 (B1)")
	croc.arm(7)
	for press: int in 4:
		croc.prefer_tooth(press)
		var last: RollResult = croc.roll(rng)
		if press == 3:
			check(last.steps == 12 and not last.can_continue and bool(last.details["full"]), "4번째 이빨까지 무사하면 12칸 자동 확정")
	croc.arm(0, [3, 1, 2, 0, 4, 5, 6, 7])
	croc.prefer_tooth(3)
	croc.roll(rng)
	croc.prefer_tooth(3)
	croc.roll(rng)
	check(croc.pressed[0] != croc.pressed[1], "이미 누른 이빨은 다시 누르지 않는다")


func test_croc_expected_values() -> void:
	var rng := _rng(77)
	for target: int in [3, 4]:
		var total: int = 0
		var runs: int = 20000
		for _run: int in runs:
			var croc := ToolCrocRoulette.new()
			var result: RollResult = croc.roll(rng)
			while result.can_continue and croc.pressed.size() < target:
				result = croc.roll(rng)
			if result.can_continue:
				result = croc.cash_out()
			total += result.steps
		var ev: float = float(total) / runs
		check(absf(ev - (5.0 if target == 3 else 6.0)) < 0.15, "악어 %d번 정지 EV %.2f (기획 %.2f)" % [target, ev, 5.0 if target == 3 else 6.0])


func test_soda_shakes_bursts_and_opens() -> void:
	var soda := ToolSodaShake.new()
	soda.prefer_open()
	var plain: RollResult = soda.roll(_rng(1))
	check(plain.steps == 2 and not plain.can_continue, "흔들지 않고 바로 따기 = 2칸 (B4)")
	check(soda.open_now().steps == 2, "시간 초과·흔들기 전 따기도 2칸 (B3)")
	# 폭발률: 회차별 10·20·35·50%
	var rng := _rng(5)
	for shake: int in 4:
		var bursts: int = 0
		var runs: int = 20000
		for _run: int in runs:
			var can := ToolSodaShake.new()
			can.shakes = shake
			can._shaking = true
			if can.roll(rng).ends_turn:
				bursts += 1
		var share: float = float(bursts) / runs
		check(absf(share - ToolSodaShake.BURST_PERCENT[shake] / 100.0) < 0.015, "%d번째 흔들기 폭발 %.3f" % [shake + 1, share])
	var full := ToolSodaShake.new()
	full.shakes = 3
	full._shaking = true
	var auto: RollResult = null
	for seed_value: int in range(1, 200):
		full = ToolSodaShake.new()
		full.shakes = 3
		full._shaking = true
		auto = full.roll(_rng(seed_value))
		if not auto.ends_turn:
			break
	check(auto.steps == 14 and not auto.can_continue and bool(auto.details["full"]), "4번째 흔들기에 성공하면 14칸 자동 따기 (B4)")


func test_soda_expected_value_peaks_at_two_shakes() -> void:
	var rng := _rng(9)
	var evs: Array[float] = []
	for target: int in 5:
		var total: int = 0
		var runs: int = 20000
		for _run: int in runs:
			var soda := ToolSodaShake.new()
			var result: RollResult = null
			if target == 0:
				result = soda.open_now()
			else:
				result = soda.roll(rng)
				while result.can_continue and soda.shakes < target:
					result = soda.roll(rng)
				if result.can_continue:
					result = soda.cash_out()
			total += result.steps
		evs.append(float(total) / runs)
	check(absf(evs[2] - 5.76) < 0.15, "2번 흔들고 따기 EV %.2f (기획 5.76)" % evs[2])
	check(evs[2] >= evs[1] and evs[2] >= evs[3], "2번이 최적 (%s)" % str(evs))


func test_karaoke_and_fukubiki_tables() -> void:
	var rng := _rng(11)
	var karaoke := ToolKaraoke.new()
	var fukubiki := ToolFukubiki.new()
	var k_total: int = 0
	var f_total: int = 0
	var k_rerolls: int = 0
	var f_rerolls: int = 0
	var runs: int = 40000
	for _run: int in runs:
		var k: RollResult = karaoke.roll(rng)
		var f: RollResult = fukubiki.roll(rng)
		check(k.steps >= 1 and f.steps >= 2, "노래방 최소 1칸 · 후쿠비키 최소 2칸")
		k_total += k.steps
		f_total += f.steps
		k_rerolls += 1 if k.reroll else 0
		f_rerolls += 1 if f.reroll else 0
		if k.reroll:
			check(k.steps == 9 and int(k.details["score"]) == 100, "100점만 한 번 더")
		if f.reroll:
			check(f.steps == 11 and StringName(f.details["ball"]) == &"rainbow", "무지개만 한 번 더")
	check(absf(float(k_total) / runs - 5.0) < 0.08, "노래방 1회 EV 5.00 (%.2f)" % (float(k_total) / runs))
	check(absf(float(f_total) / runs - 5.0) < 0.08, "후쿠비키 1회 EV 5.00 (%.2f)" % (float(f_total) / runs))
	check(absf(float(k_rerolls) / runs - 0.125) < 0.01, "100점 1/8")
	check(absf(float(f_rerolls) / runs - 0.1) < 0.01, "무지개 1/10")


func test_bot_stop_targets() -> void:
	var croc := ToolCrocRoulette.new()
	croc.arm(7)
	var rng := _rng(3)
	croc.roll(rng)
	croc.roll(rng)
	check(not BotBrain.should_stop_roulette(croc, 3), "악어: 2번 눌렀으면 계속")
	croc.roll(rng)
	check(BotBrain.should_stop_roulette(croc, 3), "악어: 3번 누르면 멈춘다 (B3)")
	var soda := ToolSodaShake.new()
	soda.shakes = 2
	soda._shaking = true
	check(BotBrain.should_stop_roulette(soda, 2), "탄산: 2번 흔들면 딴다")
	soda.shakes = 1
	check(not BotBrain.should_stop_roulette(soda, 2) and BotBrain.should_stop_roulette(soda, 1), "쉬움은 1번")


## M6 (10.8 K1~K3): 펀치 머신 - 순수 확률표 20/35/25/15/5% · EV 5.10 · 실패·한 번 더 없음 · 파워 게이지 6번째 ([풀 파워] 85%+ → +2).
func test_punch_machine_table_and_gauge() -> void:
	check(ToolRegistry.create(&"DICE_PUNCH") is ToolPunch, "등록")
	check_eq(str(ReleaseGate.TOOL_SINCE.get(&"DICE_PUNCH", "")), "1.4.0", "1.4.0 공개")
	var ev: float = 0.0
	var share: int = 0
	for grade: Array in ToolPunch.GRADES:
		ev += float(grade[0]) * float(grade[1]) / 100.0
		share += int(grade[1])
	check_eq(share, 100, "확률 합 100%")
	check(is_equal_approx(ev, 5.10), "기댓값 5.10 (%.2f)" % ev)
	var tool := ToolPunch.new()
	var rng := _rng(11)
	var counts: Dictionary = {}
	for i: int in 4000:
		var result: RollResult = tool.roll(rng)
		check(result.steps >= 2 and not result.ends_turn and not result.reroll and not result.can_continue, "최소 2칸, 실패·한 번 더 없음")
		var score: int = int(result.details["score"])
		for grade: Array in ToolPunch.GRADES:
			if result.steps == int(grade[0]):
				check(score >= int(grade[2]) and score <= int(grade[3]), "점수가 구간 안 (%d칸 %d점)" % [result.steps, score])
		check_eq(bool(result.details["overload"]), score >= 950, "950점부터 과부하")
		counts[result.steps] = int(counts.get(result.steps, 0)) + 1
	check(absf(float(counts.get(12, 0)) / 4000.0 - 0.05) < 0.02 and absf(float(counts.get(4, 0)) / 4000.0 - 0.35) < 0.03, "확률표대로 나온다 (%s)" % str(counts))
	check(UtilityAugments.POWER_GAUGE_TOOLS.has(&"DICE_PUNCH"), "파워 게이지 도구")
	var state := make_state(2, 3)
	state.full_power_players[1] = true
	check_eq(UtilityAugments.full_power_bonus(state, 1, &"DICE_PUNCH", 0.9), UtilityAugments.FULL_POWER_STEPS, "[풀 파워] 85% 이상이면 +2")
	check_eq(UtilityAugments.full_power_bonus(state, 1, &"DICE_PUNCH", 0.5), 0, "게이지가 모자라면 0 (점수표는 그대로)")
