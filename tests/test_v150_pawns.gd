# File: res://tests/test_v150_pawns.gd
# Class: class_name TestV150Pawns
# Role: 1.5.0 M3 문방구(EVO_13)·캠핑(EVO_14) 기물 8종 (HANDOFF-101 · V1_5 4절) - 패시브·필살기·1~3라운드 보호·칸 한계·업기·봇·스냅샷·잠금.
class_name TestV150Pawns
extends TestCase

const REAL_DRAFT_SCHEDULE: bool = true  # 실제 일정(4라운드부터 증강·잡기)으로 본다
const Kind := GameEnums.PawnKind
const Sub := GameEnums.PawnSubType


## 실제 32칸 판 (코너 8·16·24 · 빵집 5·13·19·30 · 옷장 12·22 · 부스터 3·27). 5라운드 = 잡기 가능, 템포 업 전.
func _match(kind: GameEnums.PawnKind, enemy_kind: GameEnums.PawnKind = Kind.BASIC) -> GameState:
	BoardSpec.apply(32)
	var kinds: Dictionary = {}
	for entry: Array in [[1, kind], [2, enemy_kind]]:
		if entry[1] != Kind.BASIC:
			var loadout: Array = []
			for unit: int in [1, 2, 3, 4]:
				loadout.append(Vector2i(entry[1], unit))
			kinds[entry[0]] = loadout
	var state: GameState = make_state(2, 7, kinds)
	state.round_number = 5
	return state


func cleanup() -> void:
	BoardSpec.apply(24)
	super()


func _use(state: GameState, id: int, skill: StringName, target: int = -1) -> bool:
	return exec(state, V150SkillCommand.new(1, id, skill, target))


func _can(state: GameState, id: int, skill: StringName) -> bool:
	return V150SkillCommand.available(state, state.get_pawn(id), skill)


func _tack_on(state: GameState, tile: int) -> TileAttachment:
	for attachment: TileAttachment in state.board.get_tile(tile).attachments:
		if attachment.attachment_id == "TRP_TACK":
			return attachment
	return null


func test_sets_ids_and_release_gate() -> void:
	check_eq(int(Kind.STATIONERY), 13, "문방구 = EVO_13")
	check_eq(int(Kind.CAMPING), 14, "캠핑 = EVO_14")
	var saved: bool = ReleaseGate.preview
	for kind: GameEnums.PawnKind in [Kind.STATIONERY, Kind.CAMPING]:
		check_eq(str(ReleaseGate.PAWN_KIND_SINCE.get(int(kind), "")), "1.5.0", "1.5.0 공개")
		ReleaseGate.preview = true
		check(PawnCatalog.released_sets().has(kind), "개발판에서는 나온다")
		ReleaseGate.preview = false
		check(not PawnCatalog.released_sets().has(kind), "1.5.0 전에는 잠긴다")
		ReleaseGate.preview = saved
		var seen: Array = []
		for unit: int in [1, 2, 3, 4]:
			var sub: GameEnums.PawnSubType = PawnCatalog.sub_type_of(kind, unit)
			var skill: StringName = PawnCatalog.skill_of(sub)
			check(V150SkillCommand.SKILLS.has(skill) and not seen.has(skill), "필살기 하나씩: %s" % skill)
			seen.append(skill)
			for text: String in [PawnCatalog.unit_label(kind, unit), PawnCatalog.ability_text(kind, unit), PawnCatalog.skill_name(skill), PawnCatalog.skill_text(skill)]:
				check(text != "" and text != "능력 없음" and text != "기본", "이름·설명이 있다")
			for lang: String in ["ko", "en", "ja"]:
				var table: Dictionary = PawnCatalog.SUB_LETTERS if lang == "ko" else (PawnCatalog.LETTERS_BY_LANG[lang] as Array)[0]
				check(table.has(sub), "보드 글자 %s %s" % [lang, str(sub)])


func test_codex_lines_are_translated_one_by_one() -> void:
	for kind: GameEnums.PawnKind in PawnCatalog.SUB_TYPES:  # 도감은 상시 능력을 줄마다 따로 번역한다
		for unit: int in range(1, (PawnCatalog.SUB_TYPES[kind] as Array).size() + 1):
			for line: String in PawnCatalog.passive_lines(kind, unit).split("\n"):
				for lang: String in ["en", "ja"]:
					check(not L10n.has_hangul(L10n.translate_text(line, lang)), "%s 번역 없음: %s" % [lang, line])


# --- 문방구 ---------------------------------------------------------------

func test_eraser_wipes_the_first_enemy_trap_once_a_round() -> void:
	var state := _match(Kind.STATIONERY)
	var eraser: PlayerPawn = place(state, 11, 8, [7])
	state.place_attachment(10, TrapMine.new(2))
	state.place_attachment(11, TrapMine.new(2))
	var report: MoveReport = move(state, 11, 2)
	check(not state.board.get_tile(10).has_trap(), "멈춘 칸의 적 함정을 발동 없이 지운다")
	check(not eraser.has_left_start, "이어 간 +1칸의 다음 함정은 그대로 밟는다 (라운드당 1회)")
	check(report.path.has(11), "지우고 +1칸")
	var clean := _match(Kind.STATIONERY)
	eraser = place(clean, 11, 8, [7])
	clean.place_attachment(9, TrapMine.new(2))
	move(clean, 11, 2)
	check_eq(eraser.current_tile_idx, 11, "지나가던 칸의 함정도 지우고 눈금 +1칸")
	clean.place_attachment(14, TrapTack.new(1))
	clean.round_number = 6
	check_eq(move(clean, 11, 4).path.size(), 4, "내 함정은 지우지 않는다")
	clean.board.get_tile(17).add_attachment(Hotel.new(2))
	var toll: MoveReport = move(clean, 11, 3)
	check(toll.stopped_early and eraser.current_tile_idx == 17 and not toll.erase_bonus > 0, "호텔은 함정이 아니라 지우지 못하고 통행료를 낸다")
	clean.round_number = 7
	place(clean, 11, 18, [17])
	clean.place_attachment(20, TrapMimic.new(2))
	move(clean, 11, 2)
	check(eraser.current_tile_idx == 21 and not clean.board.get_tile(20).has_trap(), "미믹 상자도 지운다")


func test_eraser_preview_does_not_leak_hidden_traps() -> void:
	var state := _match(Kind.STATIONERY)
	place(state, 11, 8, [7])
	state.place_attachment(10, TrapMine.new(2))
	check_eq(MoveExecutor.preview_path(state, state.get_pawn(11), 2).size(), 2, "미리보기는 숨은 함정을 알려 주지 않는다")


func test_eraser_cover_captures_and_moves() -> void:
	var state := _match(Kind.STATIONERY)
	var eraser: PlayerPawn = place(state, 11, 8, [7])
	place(state, 21, 10, [9])
	state.place_attachment(9, TrapMine.new(2))
	check(_use(state, 11, &"erase_cover"), "지우개 따먹기")
	check(not state.get_pawn(21).has_left_start and eraser.current_tile_idx == 10, "덮어 처치하고 그 칸으로")
	check(state.board.get_tile(9).has_trap() and eraser.skill_used, "중간 함정은 건너뛴다 · 1회용")
	eraser.skill_used = false
	place(state, 21, 13, [12])
	check(not _use(state, 11, &"erase_cover"), "3칸 앞은 닿지 않는다")
	place(state, 21, 11, [10])
	state.round_number = 3
	check(not _can(state, 11, &"erase_cover"), "1~3라운드에는 쓸 수 없다")


func test_ddakji_charges_and_shows_a_card_once_a_round() -> void:
	var state := _match(Kind.STATIONERY)
	var ddakji: PlayerPawn = place(state, 12, 8, [7])
	state.hands[2] = [&"ACT_06"] as Array[StringName]
	var peeked: Array = []
	state.card_peeked.connect(func(by: int, victim: int, card: StringName) -> void: peeked.append([by, victim, card]))
	place(state, 21, 9, [8])
	place(state, 22, 11, [10])
	move(state, 12, 1)
	check_eq(ddakji.current_tile_idx, 11, "잡으면 +2칸")
	check(not state.get_pawn(21).has_left_start and not state.get_pawn(22).has_left_start, "추가 전진으로 또 잡을 수 있다")
	check_eq(peeked, [[1, 2, &"ACT_06"]], "손패 1장 공개는 한 번")
	check_eq((state.hands[2] as Array).size(), 1, "공개한 카드는 손에 남는다")
	place(state, 21, 14, [13])
	check_eq(move(state, 12, 3).path.size(), 3, "같은 라운드에는 다시 붙지 않는다")
	state.round_number = 6
	state.hands[2] = [] as Array[StringName]
	place(state, 21, 15, [14])
	move(state, 12, 1)
	check_eq(ddakji.current_tile_idx, 17, "다음 라운드에는 다시 +2칸 (손패가 없어도)")
	check_eq(peeked.size(), 1, "빈 손패는 공개하지 않는다")


func test_ddakji_slam_ignores_shields_but_not_immunity() -> void:
	var state := _match(Kind.STATIONERY)
	var ddakji: PlayerPawn = place(state, 12, 8, [7])
	var enemy: PlayerPawn = place(state, 21, 9, [8])
	enemy.ward = true
	check(_use(state, 12, &"ddakji_slam"), "풀스윙")
	check(not enemy.has_left_start and not enemy.ward and ddakji.current_tile_idx == 8, "보호막을 무시하고 사출 · 나는 제자리")
	check_eq(ddakji.ddakji_round, -1, "필살기 사출에는 패시브가 붙지 않는다")
	var entry: Dictionary = state.attack_log.back()
	state.undo_attack(entry)
	check(enemy.has_left_start and enemy.current_tile_idx == 9 and enemy.ward, "방어하면 말과 보호막이 돌아온다")
	ddakji.skill_used = false
	enemy.turn_guard = true
	check(_use(state, 12, &"ddakji_slam") and enemy.has_left_start, "기사의 맹세 같은 상시 면역은 막는다")
	ddakji.skill_used = false
	state.round_number = 2
	check(not _can(state, 12, &"ddakji_slam"), "1~3라운드에는 쓸 수 없다")


func test_magnet_pulls_the_ally_right_behind() -> void:
	var state := _match(Kind.STATIONERY)
	var magnet: PlayerPawn = place(state, 13, 8, [7])
	place(state, 14, 9, [8])
	var landing: TileAttachment = TrapMine.new(2)
	var report: MoveReport = move(state, 13, 2)
	check(magnet.current_tile_idx == 10 and state.get_pawn(14).carrier == magnet and state.get_pawn(14).current_tile_idx == 10, "뒤 1칸 아군이 내 칸으로 와서 업힌다")
	check_eq(report.magnet_pulled, [14] as Array[int], "보고서")
	var far := _match(Kind.STATIONERY)
	magnet = place(far, 13, 8, [7])
	place(far, 14, 11, [10])
	place(far, 12, 9, [8])
	landing.duration_turns = -1
	move(far, 13, 2)
	check(magnet.current_tile_idx == 10 and far.get_pawn(12).carrier == magnet and far.get_pawn(14).carrier == null, "끌어왔으면 앞칸 아군에게 끌려가지 않는다")
	var start := _match(Kind.STATIONERY)
	magnet = place(start, 13, 0, [], false)
	move(start, 13, 1)
	check(magnet.carried.is_empty(), "대기실의 말은 끌어오지 않는다")


func test_polarity_flip_pushes_everyone_outward() -> void:
	var state := _match(Kind.STATIONERY)
	place(state, 13, 10, [9])
	place(state, 21, 9, [8])
	place(state, 22, 12, [11])
	place(state, 23, 13, [12])
	place(state, 14, 11, [10])
	state.place_attachment(14, TrapSyrup.new(1))
	check(_use(state, 13, &"polarity_flip"), "극성 반전")
	check_eq([state.get_pawn(21).current_tile_idx, state.get_pawn(22).current_tile_idx, state.get_pawn(23).current_tile_idx, state.get_pawn(14).current_tile_idx], [7, 14, 13, 11], "앞은 앞으로 · 뒤는 뒤로 2칸, 3칸 밖과 아군은 그대로")
	check(not state.board.get_tile(14).has_trap(), "밀려난 칸의 함정은 밟는다")
	var edge := _match(Kind.STATIONERY)
	place(edge, 13, 30, [29])
	place(edge, 21, 31, [30])
	check(_use(edge, 13, &"polarity_flip") and edge.get_pawn(21).current_tile_idx == 31 and not edge.get_pawn(21).is_finished, "밀쳐서 완주시키지 않는다")
	var low := _match(Kind.STATIONERY)
	place(low, 13, 3, [2])
	place(low, 21, 2, [1])
	check(_use(low, 13, &"polarity_flip") and low.get_pawn(21).current_tile_idx == 1, "1번 칸 아래로는 밀리지 않는다")
	check(not _can(_lonely(), 13, &"polarity_flip"), "밀 말이 없으면 쓸 수 없다")


func _lonely() -> GameState:
	var state := _match(Kind.STATIONERY)
	place(state, 13, 10, [9])
	return state


func test_tack_leaves_a_one_round_trap() -> void:
	var state := _match(Kind.STATIONERY)
	place(state, 14, 9, [8])
	move(state, 14, 4)
	var tack: TileAttachment = _tack_on(state, 9)
	check(tack != null and tack.owner_id == 1 and tack.duration_turns == 1 and not tack.is_hidden_trap, "떠난 칸에 공개 미니 압정 (1라운드)")
	check_eq(state.owned_attachment_count(1, false), 0, "무한의 함정에는 세지 않는다")
	place(state, 13, 8, [7])
	check_eq(move(state, 13, 3).path.size(), 3, "내 말은 지나간다")
	place(state, 21, 8, [7])
	var report: MoveReport = move(state, 21, 4)
	check(report.stopped_early and state.get_pawn(21).current_tile_idx == 9, "적은 지나가다 멈춘다")
	check(_tack_on(state, 9) == null, "한 번 쓰면 사라진다")
	place(state, 14, 0, [], false)
	move(state, 14, 2)
	check(_tack_on(state, 0) == null, "출발선에는 남기지 않는다")
	place(state, 14, 13, [12])
	move(state, 14, 1)
	check(_tack_on(state, 13) == null, "상점 같은 특수 칸에는 남기지 않는다")
	place(state, 14, 20, [19])
	MoveExecutor.forced_advance(state, state.get_pawn(14), 1)
	check(_tack_on(state, 20) == null, "카드·밀기로 옮겨진 이동에는 남기지 않는다")


func test_paper_pin_slows_the_next_move_only() -> void:
	var state := _match(Kind.STATIONERY)
	place(state, 14, 8, [7])
	place(state, 21, 10, [9])
	place(state, 22, 20, [19])
	check_eq(V150SkillCommand.targets(state, state.get_pawn(14), &"paper_pin")[0].entity_id, 22, "앞선 적이 먼저")
	check(_use(state, 14, &"paper_pin", 21), "고른 적에게 건다")
	check_eq(MoveExecutor.preview_path(state, state.get_pawn(21), 5).size(), 2, "미리보기도 -3칸")
	check_eq(MoveExecutor.preview_path(state, state.get_pawn(21), 5).size(), 2, "미리보기는 표식을 쓰지 않는다")
	check_eq(move(state, 21, 1).path.size(), 1, "최소 1칸")
	check_eq(move(state, 21, 3).path.size(), 3, "한 번만")
	check(not _use(state, 14, &"paper_pin", 21), "필살기는 1회")


# --- 캠핑 -----------------------------------------------------------------

func test_campfire_embers_grow_while_resting() -> void:
	var state := _match(Kind.CAMPING)
	var fire: PlayerPawn = place(state, 11, 0, [], false)
	CampingPawns.mark_turn(state, 1)
	CampingPawns.tick_embers(state, 1)
	check_eq(fire.embers, 0, "대기실에서는 쌓이지 않는다")
	place(state, 11, 8, [7])
	for expected: int in [1, 2, 3, 3]:
		CampingPawns.mark_turn(state, 1)
		CampingPawns.tick_embers(state, 1)
		check_eq(fire.embers, expected, "움직이지 않은 차례마다 +1 (최대 3)")
	check_eq(MoveExecutor.preview_path(state, fire, 1).size(), 7, "미리보기 1 + 6칸")
	CampingPawns.mark_turn(state, 1)
	check_eq(move(state, 11, 1).path.size(), 7, "불씨마다 +2칸")
	CampingPawns.tick_embers(state, 1)
	check_eq(fire.embers, 0, "쓰면 꺼지고, 움직인 차례에는 쌓이지 않는다")
	fire.embers = 2
	state.send_to_start(fire, 2)
	check_eq(fire.embers, 0, "사출되면 꺼진다")


func test_campfire_leap_stops_before_the_goal() -> void:
	var state := _match(Kind.CAMPING)
	var fire: PlayerPawn = place(state, 11, 6, [5])
	fire.embers = 2
	state.place_attachment(7, TrapMine.new(2))
	place(state, 21, 9, [8])
	check(_use(state, 11, &"campfire_leap") and fire.current_tile_idx == 10, "함정·말을 무시하고 +4칸")
	check(state.get_pawn(21).has_left_start and fire.embers == 2, "지나친 말은 그대로 · 불씨도 그대로")
	fire.skill_used = false
	place(state, 11, 29, [28])
	check(_use(state, 11, &"campfire_leap") and fire.current_tile_idx == 31 and not fire.is_finished, "결승선 앞에서 멈춘다")
	fire.skill_used = false
	check(not _can(state, 11, &"campfire_leap"), "더 갈 칸이 없으면 쓸 수 없다")


func test_acorn_pouch_boosts_the_next_roll() -> void:
	var state := _match(Kind.CAMPING)
	var pouch: PlayerPawn = place(state, 12, 9, [8])
	move(state, 12, 4)
	check(pouch.acorn, "상점 자리(13번)에 멈추면 도토리 저장")
	check_eq(CampingPawns.take_acorns(state, 1), 2, "다음 굴림 +2칸")
	check(not pouch.acorn and CampingPawns.take_acorns(state, 1) == 0, "한 번 쓰면 비워진다")
	move(state, 12, 1)
	check(not pouch.acorn, "보통 칸에서는 담지 않는다")
	place(state, 12, 11, [10])
	place(state, 21, 13, [12])
	pouch.acorn = false
	check(_use(state, 12, &"acorn_throw") and state.get_pawn(21).current_tile_idx == 11, "앞 3칸의 적을 뒤로 2칸")
	pouch.skill_used = false
	place(state, 12, 1, [0])
	place(state, 21, 2, [1])
	check(_use(state, 12, &"acorn_throw") and state.get_pawn(21).current_tile_idx == 1 and state.get_pawn(21).has_left_start, "1번 칸까지만")
	pouch.skill_used = false
	place(state, 21, 5, [4])
	check(not _can(state, 12, &"acorn_throw"), "4칸 앞은 닿지 않는다")


func test_acorn_reaches_the_real_roll() -> void:
	BoardSpec.apply(32)
	var manager := TurnManager.new()
	manager.boost_gimmicks = false
	manager.draft_enabled = false
	tree.root.add_child(manager)
	manager.start_game([1, 2] as Array[int], 4242, {})
	var pawn: PlayerPawn = manager.state.get_pawn(11)
	pawn.evolve(Kind.CAMPING, 2)
	pawn.acorn = true
	var boosts: Array = []
	manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		if kind == &"roll_boosted": boosts.append(data))
	manager.act(&"proceed")
	manager.act(&"roll")
	check(boosts.size() == 1 and int(boosts[0]["acorn"]) == 2 and int(boosts[0]["to"]) == int(boosts[0]["from"]) + 2, "굴림에 +2칸 (%s)" % str(boosts))
	check(not pawn.acorn, "쓴 도토리는 사라진다")
	tree.root.remove_child(manager)
	manager.free()


func test_tent_shields_on_corners_and_calls_a_waiting_pawn() -> void:
	var state := _match(Kind.CAMPING)
	var tent: PlayerPawn = place(state, 13, 6, [5])
	move(state, 13, 1)
	check(not tent.ward, "코너가 아니면 없다")
	move(state, 13, 1)
	check(tent.ward, "8번 코너에 정확히 멈추면 보호막")
	place(state, 21, 7, [6])
	move(state, 21, 1)
	check(tent.has_left_start and not tent.ward, "잡기를 한 번 막는다")
	tent.ward = false
	place(state, 13, 15, [14])
	move(state, 13, 2)
	check(not tent.ward, "지나가기만 하면 없다")
	var waiting: PlayerPawn = place(state, 11, 0, [], false)
	waiting.revenge_boost = true
	state.place_attachment(17, TrapMine.new(2))
	check(_use(state, 13, &"camp_call", 11), "긴급 야영 소집")
	check(waiting.has_left_start and waiting.carrier == tent and waiting.current_tile_idx == 17, "대기 말이 바로 업힌다")
	check(state.board.get_tile(17).has_trap() and not waiting.revenge_boost, "서 있던 칸의 함정은 다시 밟지 않는다 · 리벤지 부스터는 쓴 것으로")
	var busy := _match(Kind.CAMPING)
	for id: int in [11, 12, 13, 14]:
		place(busy, id, 5 + id - 10, [4])
	check(not _can(busy, 13, &"camp_call"), "대기 말이 없으면 쓸 수 없다")


func test_boomerang_grazes_and_strikes_from_afar() -> void:
	var state := _match(Kind.CAMPING)
	var boomerang: PlayerPawn = place(state, 14, 8, [7])
	place(state, 21, 9, [8])
	place(state, 22, 10, [9])
	move(state, 14, 3)
	check_eq([state.get_pawn(21).move_penalty, state.get_pawn(22).move_penalty], [1, 0], "지나친 첫 적 말에게만 -1칸")
	place(state, 14, 14, [13])
	place(state, 22, 25, [24])
	check_eq(move(state, 21, 3).path.size(), 2, "그 적의 다음 이동 -1칸")
	place(state, 22, 17, [16])
	check(_use(state, 14, &"boomerang_orbit"), "부메랑 궤도")
	check(not state.get_pawn(22).has_left_start and boomerang.current_tile_idx == 14, "사출하고 제자리")
	boomerang.skill_used = false
	var guarded: PlayerPawn = place(state, 22, 16, [15])
	guarded.ward = true
	state.reset_stat(2, VictoryLaw.BLOCKS)
	check(_use(state, 14, &"boomerang_orbit") and guarded.has_left_start and not guarded.ward, "1회 보호막은 막는다")
	check_eq(state.stat(2, VictoryLaw.BLOCKS), 1, "5중 나생문 막기로 센다")
	boomerang.skill_used = false
	state.round_number = 3
	check(not _can(state, 14, &"boomerang_orbit") and not _use(state, 14, &"boomerang_orbit"), "1~3라운드에는 쓸 수 없다")


func test_early_rounds_never_capture_but_other_effects_work() -> void:
	var state := _match(Kind.STATIONERY)
	state.round_number = 2
	place(state, 12, 8, [7])
	place(state, 21, 9, [8])
	move(state, 12, 1)
	check(state.get_pawn(21).has_left_start and state.get_pawn(12).current_tile_idx == 9 and state.get_pawn(12).ddakji_round == -1, "초반 보호: 딱지도 잡지 않는다")
	check(_can(state, 14, &"paper_pin") and _can(state, 13, &"polarity_flip") == false, "종이 고정은 초반에도 쓸 수 있다")


func test_penalty_follows_a_stack_and_keeps_the_larger() -> void:
	var state := _match(Kind.CAMPING)
	var leader: PlayerPawn = place(state, 21, 8, [7])
	place(state, 22, 8, [7])
	StationeryPawns.slow(state.get_pawn(22), 1)
	StationeryPawns.slow(state.get_pawn(22), 3)
	StationeryPawns.slow(state.get_pawn(22), 1)
	state.stack_pawns(leader, state.get_pawn(22))
	check_eq(move(state, 21, 5).path.size(), 2, "업힌 말에 걸린 견제도 그대로 · 큰 쪽만")
	check_eq(StationeryPawns.penalty_of(leader), 0, "한 번 쓰면 풀린다")


func test_fields_survive_snapshot_and_undo() -> void:
	var state := _match(Kind.CAMPING)
	var pawn: PlayerPawn = state.get_pawn(11)
	pawn.embers = 2
	pawn.ember_from = 9
	pawn.acorn = true
	pawn.move_penalty = 3
	pawn.eraser_round = 4
	pawn.ddakji_round = 5
	var snapshot: TurnSnapshot = TurnSnapshot.capture(state)
	pawn.evolve(Kind.CAMPING, 1)
	pawn.move_penalty = 0
	snapshot.restore(state, true)
	check_eq([pawn.embers, pawn.ember_from, pawn.acorn, pawn.move_penalty, pawn.eraser_round, pawn.ddakji_round], [2, 9, true, 3, 4, 5], "스냅샷 복원")
	place(state, 11, 9, [8])
	state.begin_attack({"kind": &"capture", "attacker": 2})
	state.send_to_start(pawn, 2)
	state.end_attack()
	check(pawn.embers == 0 and not pawn.acorn and pawn.move_penalty == 0, "사출되면 초기화")
	state.undo_attack(state.attack_log.back())
	check(pawn.embers == 2 and pawn.acorn and pawn.move_penalty == 3, "방어하면 돌아온다")


func test_bot_uses_every_new_skill_when_it_helps() -> void:
	for case: Array in [
		[Kind.STATIONERY, 11, {21: 21}, 20], [Kind.STATIONERY, 12, {21: 21}, 20], [Kind.STATIONERY, 13, {21: 19}, 20],
		[Kind.STATIONERY, 14, {21: 25}, 10], [Kind.CAMPING, 11, {}, 10], [Kind.CAMPING, 12, {21: 22}, 20],
		[Kind.CAMPING, 13, {}, 10], [Kind.CAMPING, 14, {21: 23}, 20]]:
		var state := _match(case[0])
		place(state, case[1], case[3], [case[3] - 1])
		for enemy: int in case[2]:
			place(state, enemy, case[2][enemy], [int(case[2][enemy]) - 1])
		var plan: Dictionary = BotBrain.plan_skill(state, 1)
		var skill: StringName = PawnCatalog.skill_of(state.get_pawn(case[1]).sub_type())
		check(not plan.is_empty() and int(plan["pawn_id"]) == case[1], "봇이 %s을 쓴다" % skill)
		if not plan.is_empty():
			check(_use(state, case[1], skill, int((plan["params"] as Dictionary).get("target", -1))), "봇이 고른 대상으로 실행된다: %s" % skill)
