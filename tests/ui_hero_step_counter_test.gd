# File: res://tests/ui_hero_step_counter_test.gd
# Role: HANDOFF-091 누적·다단계 판정 도구 대형 칸수 카운터(HeroStepCounter) 검증.
#       8종 상태 계산(진행 중 누적·0칸 실패·확정/최대/한 번 더), 연쇄 합산(윷·아이스크림), 우상단 고정 자리·HUD 비겹침,
#       실제 판에서 결과 공개 시 표시 · 다른 도구는 숨김 · 되감기/차례 넘김 정리, 한·영·일 글자 맞춤.
extends SceneTree

const Kind := HeroStepCounter.Kind
var failures: Array[String] = []
var checks: int = 0
var frames: int = 0
var board: MainBoard


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 1:
		_pure()
		board = load("res://scenes/main_board.tscn").instantiate()
		board.instant_roll_for_test = true
		root.add_child(board)
	if frames == 4:
		_board_checks()
	if frames == 7 and board.hero_counter() != null:
		_mobile_checks()
	return false


## HANDOFF-095: 모바일(844×390)에서도 카드 매트 4종 카운터가 화면 안 8px · 상단 HUD 아래 · 우상단 프로필과 비겹침.
func _mobile_checks() -> void:
	var view: Rect2 = board._hero_counter_view_rect()
	for id: StringName in board.HERO_COUNTER_MAT_TOOLS:
		var spot := Rect2(board.hero_counter_spot(id), HeroStepCounter.SIZE)
		expect(spot.position.y >= 74.0 and view.grow(-8.0).encloses(spot), "%s 모바일 카운터 화면 안 (%s / %s)" % [id, spot, view])
		for panel: Rect2 in board._hero_counter_top_right_panels(view):
			expect(not spot.intersects(panel), "%s 모바일 카운터가 우상단 프로필 %s와 겹치지 않는다" % [id, panel])
		expect(spot.end.y <= 184.0, "%s 모바일 카운터가 매트 카드 행보다 위 (%s)" % [id, spot])
	await _real_throw_checks(board.hero_counter())
	_finish()


static func _res(id: StringName, steps: int, details: Dictionary, going: bool = false, ends: bool = false, again: bool = false) -> Dictionary:
	return {"tool_id": id, "steps": steps, "details": details, "can_continue": going, "ends_turn": ends, "reroll": again}


func _pure() -> void:
	var s: Dictionary
	# 악어: 이빨 2개 안전(5칸) → 물림 0칸! (-5)
	s = HeroStepCounter.state_for(_res(&"DICE_CROC", 5, {"bitten": false, "accumulated": 5, "presses": 2}, true), 2)
	expect(s.kind == Kind.PROGRESS and s.steps == 5 and s.delta == 3 and s.dots_total == 4 and s.dots_on == 2 and s.header == "현재 누적" and s.unit == "칸", "악어 진행 중: 5칸 +3, 도트 2/4 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"DICE_CROC", 0, {"bitten": true, "lost": 5, "presses": 3}, false, true), 5)
	expect(s.kind == Kind.FAIL and s.steps == 0 and s.delta == -5 and s.unit == "칸!" and s.header == "실패! 턴 종료" and s.dots_on == 2, "악어 물림: 0칸! -5 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"DICE_CROC", 12, {"bitten": false, "accumulated": 12, "presses": 4, "full": true}), 8)
	expect(s.kind == Kind.GOLD and s.steps == 12 and s.header == "최대 누적 ★" and s.unit == "칸 ★", "악어 4회 전부: 12칸 ★ 최대 누적 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"DICE_CROC", 5, {"bitten": false, "accumulated": 5, "presses": 2, "voluntary": true}), 5)
	expect(s.kind == Kind.PROGRESS and s.header == "이동 확정!" and s.delta == 0, "악어 멈추고 확정 (%s)" % s)
	# 탄산캔: 흔들기 진행 / 폭발 / 4회 만점
	s = HeroStepCounter.state_for(_res(&"DICE_SODA", 8, {"burst": false, "accumulated": 8, "shakes": 2}, true), 5)
	expect(s.steps == 8 and s.delta == 3 and s.dots_on == 2 and s.dots_total == 4, "탄산 2회 흔들기 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"DICE_SODA", 0, {"burst": true, "lost": 8, "shakes": 3}, false, true), 8)
	expect(s.kind == Kind.FAIL and s.delta == -8 and s.dots_on == 2, "탄산 폭발 (%s)" % s)
	# 리볼버: 빈 약실 누적 / 발사
	s = HeroStepCounter.state_for(_res(&"REVOLVER", 6, {"fired": false, "accumulated": 6}, true), 3)
	expect(s.steps == 6 and s.dots_total == 5 and s.dots_on == 2, "리볼버 2발 생존 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"REVOLVER", 0, {"fired": true, "lost": 6}, false, true), 6)
	expect(s.kind == Kind.FAIL and s.delta == -6, "리볼버 발사 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"REVOLVER", 15, {"fired": false, "accumulated": 15}), 12)
	expect(s.kind == Kind.GOLD and s.header == "최대 누적 ★", "리볼버 최대 (%s)" % s)
	# 해적: 칼 진행 / 해적 탈출
	s = HeroStepCounter.state_for(_res(&"DICE_PIRATE", 6, {"popped": false, "accumulated": 6, "swords": 3}, true), 4)
	expect(s.steps == 6 and s.dots_total == 7 and s.dots_on == 3, "해적 칼 3개 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"DICE_PIRATE", 0, {"popped": true, "lost": 6, "swords": 4}, false, true), 6)
	expect(s.kind == Kind.FAIL and s.dots_on == 3, "해적 탈출 (%s)" % s)
	# 블랙잭·야추: 카드 매트가 칸수를 직접 보여 주므로 카운터 상태를 만들지 않는다 (2026-12 실기 점검)
	expect(HeroStepCounter.state_for(_res(&"DICE_BLACKJACK", 6, {"total": 16, "preview_steps": 6}, true), 3).is_empty(), "블랙잭은 카운터 상태 없음")
	expect(HeroStepCounter.state_for(_res(&"DICE_YACHT", 7, {"preview_steps": 7, "rerolls_left": 1}, true), 5).is_empty(), "야추는 카운터 상태 없음")
	# HANDOFF-095: 홀덤·핀볼·기본 주사위도 카운터 상태를 만들지 않는다 (자체 표기로 복귀)
	expect(HeroStepCounter.state_for(_res(&"HOLDEM", 0, {"preview_steps": 8}, true)).is_empty(), "홀덤은 카운터 상태 없음")
	expect(HeroStepCounter.state_for(_res(&"DICE_PINBALL", 6, {})).is_empty(), "핀볼은 카운터 상태 없음")
	expect(HeroStepCounter.state_for(_res(&"D6", 4, {})).is_empty(), "기본 주사위는 카운터 상태 없음")
	# 윷: 윷(4) → 모(5) 쌓기 → 개(2) 확정 = 11칸 / 낙이면 0칸!
	# HANDOFF-093 선투척 스택: 합계 대신 이번 눈금 + 칩 큐 [4] [5] [2]
	s = HeroStepCounter.state_for(_res(&"YUT", 4, {"face": 4, "stack_more": true}, false, false, true), 0, [])
	expect(s.kind == Kind.GOLD and s.steps == 4 and s.chips == [4] and s.chip_index == 0 and s.header == "한 번 더! ★" and s.stacking, "윷 한 번 더: 칩 [4] (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"YUT", 5, {"face": 5, "stored": 1, "stack_more": true}, false, false, true), 4, [4])
	expect(s.steps == 5 and s.chips == [4, 5] and s.chip_index == 1, "모: 합산 9칸이 아니라 지금 눈금 5 + 칩 [4] [5] (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"YUT", 2, {"face": 2, "stored": 2}), 5, [4, 5])
	expect(s.steps == 2 and s.chips == [4, 5, 2] and s.header == "이동 확정!" and s.kind == Kind.PROGRESS, "개로 투척 끝: 칩 [4] [5] [2] (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"YUT", 0, {"face": 0, "stored": 2, "stack_kept": 2}), 5, [4, 5])
	expect(s.kind == Kind.FAIL and s.steps == 0 and s.chips == [4, 5] and s.header == "0칸 · 투척 종료" and s.chip_index == -1, "보너스 낙: 0칸 · 투척 종료, 칩 [4] [5] 보존 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"LIFE_ROULETTE", 7, {"stack_more": false}, false, false, true), 0, [3, 3, 3])
	expect(s.chips == [3, 3, 3, 7] and s.header == "이동 확정!", "4칩 상한: 한 번 더!여도 더 굴리지 않으면 이동 확정 (%s)" % s)
	# 아이스크림: ★한번 더 3칸 → 4칸 = 칩 [3] [4]
	s = HeroStepCounter.state_for(_res(&"DICE_ICECREAM", 3, {"spaces": 3, "again": true}, false, false, true), 0, [])
	expect(s.kind == Kind.GOLD and s.chips == [3], "아이스크림 한 번 더 (%s)" % s)
	s = HeroStepCounter.state_for(_res(&"DICE_ICECREAM", 4, {"spaces": 4, "again": false, "stored": 1}), 3, [3])
	expect(s.steps == 4 and s.chips == [3, 4] and s.header == "이동 확정!", "아이스크림 칩 [3] [4] (%s)" % s)
	# 합산 누적형 4종은 칩 큐를 쓰지 않는다
	expect(not HeroStepCounter.state_for(_res(&"DICE_CROC", 5, {"accumulated": 5, "presses": 2}), 2, [9]).stacking, "악어는 단일 총합")
	# HANDOFF-092 단발 18종: 일반 확정 · 0칸 실패 · 한 번 더 · 대박
	for id: StringName in HeroStepCounter.SINGLE_TOOLS:
		if HeroStepCounter.HERO_COUNTER_EXCLUDED_TOOLS.has(id):
			continue  # HANDOFF-095 제외 도구는 아래에서 따로 본다
		var plain: Dictionary = HeroStepCounter.state_for(_res(id, 5, {}))
		expect(plain.steps == 5 and plain.kind == Kind.PROGRESS and plain.header == "이동 확정!" and plain.dots_total == 0 and plain.delta == 0, "%s 일반 확정 5칸 (%s)" % [id, plain])
		var zero: Dictionary = HeroStepCounter.state_for(_res(id, 0, {}, false, true))
		expect(zero.steps == 0 and zero.kind == Kind.FAIL and zero.header == "실패! 턴 종료" and zero.unit == "칸!", "%s 0칸 실패 (%s)" % [id, zero])
		var again: Dictionary = HeroStepCounter.state_for(_res(id, 6, {}, false, false, true))
		expect(again.kind == Kind.GOLD and again.header == "한 번 더! ★" and again.unit == "칸 ★", "%s 한 번 더 (%s)" % [id, again])
	expect(HeroStepCounter.state_for(_res(&"DICE_PUNCH", 9, {"overload": true})).header == "대박! ★", "펀치 과부하는 대박")
	expect(HeroStepCounter.state_for(_res(&"DICE_STOCK", 10, {"event": ToolStockChart.EVENT_LIMIT_UP})).header == "대박! ★", "주식 상한가는 대박")
	expect(HeroStepCounter.state_for(_res(&"CHINCHIRO", 0, {"shoben": true}, false, true)).kind == Kind.FAIL, "친치로 쇼벤 0칸!")
	expect(HeroStepCounter.SINGLE_TOOLS.size() + HeroStepCounter.TOOLS.size() == 29, "29종 전수 (%d)" % (HeroStepCounter.SINGLE_TOOLS.size() + HeroStepCounter.TOOLS.size()))
	var excluded: Array[StringName] = [&"DICE_BLACKJACK", &"DICE_YACHT", &"HOLDEM", &"DICE_PINBALL", &"D6"]
	expect(HeroStepCounter.HERO_COUNTER_EXCLUDED_TOOLS == excluded and not HeroStepCounter.shows(&"UNKNOWN_TOOL"), "HANDOFF-095 확정 제외 5종 · 모르는 도구는 안 띄움 (%s)" % [HeroStepCounter.HERO_COUNTER_EXCLUDED_TOOLS])
	var kept: int = 0
	for id: StringName in HeroStepCounter.SINGLE_TOOLS + HeroStepCounter.TOOLS:
		if excluded.has(id):
			expect(not HeroStepCounter.shows(id) and HeroStepCounter.state_for(_res(id, 5, {})).is_empty(), "%s 제외: shows()=false · state_for()={}" % id)
		else:
			kept += 1
			expect(HeroStepCounter.shows(id) and not HeroStepCounter.state_for(_res(id, 5, {})).is_empty(), "%s 유지: 카운터 상태 있음" % id)
	expect(kept == 24, "유지 24종 (%d)" % kept)
	expect(HeroStepCounter.TOOLS.size() == 8, "8종 공통 적용")


func _board_checks() -> void:
	var counter: HeroStepCounter = board.hero_counter()
	expect(counter != null and not counter.visible, "판 시작에는 카운터가 숨어 있다")
	if counter == null:
		_finish()
		return
	# 자리: (876, 124) 188×106 — 상단 라운드 바·우상단 프로필·우측 도구 카드와 비겹침
	expect(counter.position == Vector2(876, 124) and counter.size == Vector2(188, 106), "우상단 (876,124) 188×106")
	var rect := Rect2(counter.position, counter.size)
	expect(rect.position.y >= 69.0 + 50.0, "상단 라운드 바(y≤69)와 55px 이격")
	expect(rect.end.x <= 1124.0 - 50.0, "우상단 프로필(x≥1124)과 60px 이격")
	expect(rect.end.y <= 326.0 - 90.0, "우측 도구 카드(y≥326)와 96px 이격")
	if board._phase_badge != null:
		expect(not rect.intersects(Rect2(board._phase_badge.position, board._phase_badge.size)), "매치 단계 배지와 겹치지 않는다")
	# HANDOFF-095: 카드 매트 4종은 매트 우상단 바깥 안전 영역 (상단 HUD 아래·우상단 프로필 왼쪽·화면 안 8px)
	for id: StringName in board.HERO_COUNTER_MAT_TOOLS:
		var spot := Rect2(board.hero_counter_spot(id), HeroStepCounter.SIZE)
		var view: Rect2 = board._hero_counter_view_rect()
		expect(spot.position.y >= 74.0 and spot.end.x <= 1112.0, "%s 카운터 PC 안전 영역 (%s)" % [id, spot])
		expect(view.grow(-8.0).encloses(spot), "%s 카운터가 화면 안 8px (%s / %s)" % [id, spot, view])
		for panel: Rect2 in board._hero_counter_top_right_panels(view):
			expect(not spot.intersects(panel), "%s 카운터가 우상단 프로필 %s와 겹치지 않는다" % [id, panel])
		expect(spot.position.y + spot.size.y <= 184.0, "%s 카운터가 매트 카드 행(y≥190)보다 위 (%s)" % [id, spot])
	for id: StringName in [&"DICE_STOCK", &"YUT", &"DICE_CROC", &"CHINCHIRO"]:
		expect(board.hero_counter_spot(id) == HeroStepCounter.POSITION, "%s 카운터는 기본 자리 (876,124) 유지" % id)
	expect(counter.mouse_filter == Control.MOUSE_FILTER_IGNORE, "카운터는 입력을 막지 않는다 (소품 클릭 영역 0% 간섭)")
	var pid: int = board.manager.current_player_id()
	# 결과 공개 경로로 진행 → 실패 → 정리
	board._hero_counter_present({"player_id": pid, "_history_turn": 1, "result": _res(&"DICE_CROC", 2, {"bitten": false, "accumulated": 2, "presses": 1}, true)})
	expect(counter.visible and counter.steps == 2 and counter.kind == Kind.PROGRESS and counter._number.text == "2", "악어 첫 성공: 2칸 표시")
	board._hero_counter_present({"player_id": pid, "_history_turn": 1, "result": _res(&"DICE_CROC", 5, {"bitten": false, "accumulated": 5, "presses": 2}, true)})
	expect(counter.steps == 5 and counter.dots_on == 2 and not counter.settled, "이빨 2개: 5칸 · 도트 2")
	board._hero_counter_present({"player_id": pid, "_history_turn": 1, "result": _res(&"DICE_CROC", 0, {"bitten": true, "lost": 5, "presses": 3}, false, true)})
	expect(counter.kind == Kind.FAIL and counter._number.text == "0" and counter._unit.text == "칸!" and counter.settled, "물림: 0칸!")
	# 친치로 결과는 새 단발 표시로 바뀐다 (이동 확정 3칸)
	board._hero_counter_present({"player_id": pid, "_history_turn": 1, "result": _res(&"CHINCHIRO", 3, {})})
	expect(counter.kind == Kind.PROGRESS and counter.steps == 3 and counter.header == "이동 확정!" and counter.settled and not counter._dots.visible, "친치로: 이동 확정 3칸 (점 없음)")
	# HANDOFF-095: 제외 5종 결과는 카운터를 띄우지 않는다 (앞 표시는 그대로 두고 새로 그리지 않음)
	counter.reset()
	for id: StringName in [&"D6", &"HOLDEM", &"DICE_PINBALL", &"DICE_BLACKJACK", &"DICE_YACHT"]:
		board._hero_counter_present({"player_id": pid, "_history_turn": 2, "result": _res(id, 4, {})})
		expect(not counter.visible, "%s 결과에 카운터가 뜨지 않는다" % id)
	# 되감기·연출 초기화로 지운다
	board._reset_presentation()
	expect(not counter.visible, "연출 초기화(세대 전환) 때 잔류 0건")
	# HANDOFF-093 윷 선투척 스택: 칩 큐 → 이동 1/N → 칩을 쓸 때마다 다음 칩 → 다 쓰면 사라짐
	board._hero_counter_present({"player_id": pid, "_history_turn": 7, "result": _res(&"YUT", 4, {"face": 4, "stack_more": true}, false, false, true)})
	expect(counter.visible and not counter.settled and counter.chips == [4] and counter._dots.visible, "윷: 칩 [4]을 쌓고 남는다")
	board._hero_counter_present({"player_id": pid, "_history_turn": 7, "result": _res(&"YUT", 3, {"face": 3, "stored": 1})})
	expect(counter.chips == [4, 3] and counter.moving and counter.header == "이동 1/2" and counter.steps == 4 and counter.chip_index == 0, "투척 끝: 첫 칩 4칸부터 '이동 1/2' (%s %s)" % [counter.header, counter.chips])
	board._hero_counter_use_chip()
	expect(counter.header == "이동 2/2" and counter.steps == 3 and counter.chip_index == 1 and counter.chips_used == 1, "첫 칩을 쓰면 다음 칩 3칸")
	board._hero_counter_use_chip()
	expect(not counter.visible, "칩을 다 쓰면 사라진다 (즉시 모드)")
	board._hero_counter_present({"player_id": pid, "_history_turn": 8, "result": _res(&"YUT", 2, {"face": 2})})
	expect(counter.steps == 2 and counter.chips.is_empty(), "다음 차례 윷은 새로 센다 (%d)" % counter.steps)
	# 보너스 실패: 앞선 칩을 지킨 채 이동으로
	board._hero_counter_present({"player_id": pid, "_history_turn": 10, "result": _res(&"CHINCHIRO", 12, {"stack_more": true}, false, false, true)})
	board._hero_counter_present({"player_id": pid, "_history_turn": 10, "result": _res(&"CHINCHIRO", 5, {"stack_more": true, "stored": 1}, false, false, true)})
	board._hero_counter_present({"player_id": pid, "_history_turn": 10, "result": _res(&"CHINCHIRO", 0, {"shoben": true, "stored": 2, "stack_kept": 2})})
	expect(counter.chips == [12, 5] and counter.moving and counter.header == "이동 1/2", "쇼벤 보너스 실패 뒤 칩 [12] [5]로 이동 (%s %s)" % [counter.header, counter.chips])
	counter.reset()
	# 진행 중인데 차례가 다른 사람에게 넘어가면 치운다
	board._hero_counter_present({"player_id": pid, "_history_turn": 9, "result": _res(&"REVOLVER", 3, {"fired": false, "accumulated": 3}, true)})
	board._hero_counter_sync(pid % 4 + 1)
	expect(not counter.visible, "차례가 넘어가면 진행 중 카운터를 치운다")
	# 3개 언어 글자 맞춤: 상단 띠·숫자+단위가 상자 안에 들어간다
	for lang: String in ["ko", "en", "ja"]:
		L10n.set_language(lang)
		for header: String in ["현재 누적", "실패! 턴 종료", "최대 누적 ★", "한 번 더! ★", "이동 확정!", "현재 예상", "현재 칸수", "BLACKJACK ★", "0칸 · 투척 종료", "이동 완료!"]:
			counter.header = header
			counter.steps = 12
			counter.unit = "칸 ★"
			counter._paint()
			var head_font: Font = counter._header_label.get_theme_font("font")
			var head_size: int = counter._header_label.get_theme_font_size("font_size")
			expect(head_font.get_string_size(counter._header_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head_size).x <= counter._header_panel.size.x, "%s 상단 띠 '%s' 맞춤" % [lang, counter._header_label.text])
			expect(counter._row.position.x + counter._unit.position.x + counter._unit.get_minimum_size().x <= HeroStepCounter.SIZE.x - 4.0 and counter._number.get_minimum_size().x + counter._unit.get_minimum_size().x + 14.0 <= counter._row.size.x, "%s 숫자+단위 '%s' 상자 안" % [lang, counter._unit.text])
		expect(L10n.t("실패! 턴 종료") != "실패! 턴 종료" or lang == "ko", "%s 번역 있음" % lang)
		expect((L10n.t("0칸 · 투척 종료") != "0칸 · 투척 종료" and L10n.t("이동 %d/%d") != "이동 %d/%d") or lang == "ko", "%s HANDOFF-093 번역 있음" % lang)
		# 칩 큐 4개 (두 자리 눈금)도 상자 폭 안
		counter.chips.assign([12, 24, 10, 8])
		counter.chip_index = 1
		counter._paint()
		var chip_font: Font = counter._header_label.get_theme_font("font")
		var chip_w: float = 0.0
		for v: int in counter.chips:
			chip_w += maxf(chip_font.get_string_size(str(v), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0, 22.0)
		expect(chip_w + 15.0 <= HeroStepCounter.SIZE.x - 8.0 and counter._dots.position.y + counter._dots.size.y <= HeroStepCounter.SIZE.y, "%s 칩 4개가 상자 안" % lang)
		expect(counter._number.get_theme_font_size("font_size") <= 40 and counter._dots.position.y >= counter._row.position.y + 50.0, "%s 칩 줄이 있으면 숫자를 줄이고 칩은 숫자 아래" % lang)
		counter.chips.clear()
	L10n.set_language("ko")
	_pill_checks()
	root.size = Vector2i(844, 390)  # 다음 프레임들에서 모바일 배치를 본다


## 손으로 만든 사건이 아니라 엔진이 실제로 진행하는 길로 확인한다 (제보: 윷이 실패해도 쌓여 있다 — 다시 던질 때마다 칩 표시가 지워져 왜 움직이는지 보이지 않았다).
func _throw_yut(face: int) -> void:
	board.manager._apply_roll_result(_res_roll(face))


func _res_roll(face: int) -> RollResult:
	var result: RollResult = RollResult.make(&"YUT", face, {"face": face, "nak": face == 0})
	result.reroll = face >= 4
	result.ends_turn = face == 0
	return result


func _move_first() -> void:
	var pid: int = board.manager.current_player_id()
	var pawn: PlayerPawn = board.state.selectable_pawns(pid, board.manager.move_queue[0])[0]
	board.manager._handle_select_pawn(pid, {"pawn_id": pawn.entity_id})
	var start: int = Time.get_ticks_msec()
	while board.manager.current_state == TurnManager.State.PHASE_MOVING_STEP and Time.get_ticks_msec() - start < 10000:
		await process_frame  # 말은 한 칸씩 걷는다


func _real_throw_checks(counter: HeroStepCounter) -> void:
	counter.reset()
	board.manager._begin_turn()
	var before: int = board._roll_turn_serial
	var take_out: String = board._take_out_key()
	_throw_yut(4)
	expect(counter.visible and counter.chips == [4], "실제 진행: 윷 → 칩 [4] (%s)" % [counter.chips])
	expect(board._roll_turn_serial == before and board._take_out_key() != take_out, "이어 던지기는 같은 투척 묶음, [꺼내기]는 새로")
	_throw_yut(0)
	expect(counter.visible and counter.chips == [4] and counter.moving and counter.header == "이동 1/1" and counter.steps == 4, "실제 진행: 보너스 낙 → 지킨 칩 [4]로 '이동 1/1' (%s %s)" % [counter.header, counter.chips])
	expect(board._roll_history.entries.map(func(e: Dictionary) -> String: return e.text) == ["윷", "낙"], "연속 기록도 윷 → 낙으로 이어진다")
	expect(board._roll_history._rows.get_children().filter(func(row: Control) -> bool: return row.visible).size() == 1, "기록판에는 윷 도장만 보인다 (낙 글자판 없음)")
	await _move_first()
	expect(not counter.visible, "칩을 다 쓰면 사라진다")
	board.manager._begin_turn()
	expect(board._roll_turn_serial > before, "새 차례는 새 투척 묶음")
	_throw_yut(0)
	expect(counter.chips.is_empty() and counter.kind == Kind.FAIL and board.manager.move_queue.is_empty(), "첫 던지기 낙: 칩 없이 턴 종료")
	board.manager._begin_turn()
	for face: int in [5, 4, 2]:
		_throw_yut(face)
	expect(counter.chips == [5, 4, 2] and counter.header == "이동 1/3", "실제 진행: 모·윷·개 → [5][4][2] (%s %s)" % [counter.header, counter.chips])
	counter.reset()


## HANDOFF-091 ToolStatusPill: 색 종류·문구 압축(누적 숫자 없음)·3개 언어 폭.
func _pill_checks() -> void:
	expect(ToolStatusPill.kind_for(_res(&"DICE_CROC", 0, {"bitten": true}, false, true)) == ToolStatusPill.Kind.FAIL, "알약: 함정 이빨은 실패색")
	expect(ToolStatusPill.kind_for(_res(&"DICE_CROC", 12, {"full": true})) == ToolStatusPill.Kind.JACKPOT, "알약: 4개 무사는 대박색")
	expect(ToolStatusPill.kind_for(_res(&"DICE_ICECREAM", 3, {"again": true}, false, false, true)) == ToolStatusPill.Kind.JACKPOT, "알약: 한번 더는 대박색")
	expect(ToolStatusPill.kind_for(_res(&"DICE_CROC", 5, {"presses": 2}, true)) == ToolStatusPill.Kind.NORMAL, "알약: 진행 중은 평소색")
	expect(ToolStatusPill.style_for(ToolStatusPill.Kind.NORMAL).bg_color.is_equal_approx(Color("2c221a", 0.82)), "알약 평소 #2C221A α0.82")
	expect(ToolStatusPill.style_for(ToolStatusPill.Kind.FAIL).bg_color.is_equal_approx(Color("8e1a2c", 0.90)), "알약 실패 #8E1A2C α0.90")
	expect(ToolStatusPill.style_for(ToolStatusPill.Kind.JACKPOT).bg_color.is_equal_approx(Color("3a2a10", 0.88)), "알약 대박 #3A2A10 α0.88")
	var captions: Array[String] = [
		ToolCrocRoulette.caption({"presses": 2}, 5, true), ToolCrocRoulette.caption({"bitten": true, "lost": 5}, 0), ToolCrocRoulette.caption({"full": true}, 12), ToolCrocRoulette.caption({"voluntary": true}, 5),
		ToolSodaShake.caption({"shakes": 2}, 8, true), ToolSodaShake.caption({"burst": true, "lost": 8}, 0), ToolSodaShake.caption({"full": true}, 14), ToolSodaShake.caption({}, 5),
		ToolPirateRoulette.caption({"swords": 3}, 6, true), ToolPirateRoulette.caption({"popped": true, "lost": 6}, 0), ToolPirateRoulette.caption({"full": true}, 14), ToolPirateRoulette.caption({}, 6),
		ToolIceCream.caption({"again": true, "spaces": 3}, 3),
		# HANDOFF-092 단발 도구
		ToolFortuneCookie.caption({"jackpot": true}, 9), ToolFortuneCookie.caption({}, 5), ToolCapsuleGacha.caption({"name": "곰"}, 5),
		ToolScratchLottery.caption({"matches": 0}, 0), ToolScratchLottery.caption({"matches": 2}, 5), StockChartView.caption({"event": ToolStockChart.EVENT_LIMIT_UP}, 10),
		ToolDarts.hit_text({"bull": true}, 10), ToolFukubiki.caption({"ball": "gold"}, 5), ToolKaraoke.caption({"score": 87}, 5), ToolPunch.caption({"score": 512}, 5), ToolPunch.caption({"score": 999, "overload": true}, 12)]
	for text: String in captions:
		expect(not text.contains("누적") and not text.contains("%d칸" % 5) and not text.contains("→") and not text.contains("사라짐"), "알약 문구에 칸수 없음: %s" % text)
	var pill := ToolStatusPill.new()
	root.add_child(pill)
	for lang: String in ["ko", "en", "ja"]:
		L10n.set_language(lang)
		for text: String in captions:
			pill.text = text
			pill.add_theme_font_size_override("font_size", ToolStatusPill.FONT_SIZE)
			var width: float = pill.pill_width(300.0)
			expect(width <= 300.0 and pill.get_theme_font_size("font_size") >= 14, "%s 알약 '%s' 폭 %.0f" % [lang, L10n.t(text), width])
			expect(L10n.t(text) != text or lang == "ko", "%s 알약 번역 있음: %s" % [lang, text])
	L10n.set_language("ko")
	pill.queue_free()
	# 판정 연출(RollPresenter): 악어 결과 글자가 알약으로 뜬다
	var presenter := RollPresenter.new()
	root.add_child(presenter)
	presenter.play(&"DICE_CROC", _res(&"DICE_CROC", 0, {"bitten": true, "lost": 5, "presses": 3, "teeth": [0, 1, 2]}, false, true), 1.0)
	expect(presenter._die_label is ToolStatusPill and (presenter._die_label as ToolStatusPill).kind == ToolStatusPill.Kind.FAIL, "연출: 악어 실패 캡션은 빨간 알약")
	expect(presenter._die_label.custom_minimum_size.y == ToolStatusPill.HEIGHT, "연출: 알약 높이 %d" % int(ToolStatusPill.HEIGHT))
	presenter.queue_free()


func _finish() -> void:
	for failure: String in failures:
		printerr("HERO_COUNTER_FAIL ", failure)
	print("HERO_COUNTER: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)
