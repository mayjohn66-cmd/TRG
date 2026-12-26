## 1.4.0 M6 놀이터 개편 (V1_4 9.7 · 10.8 O1~O2, HANDOFF-097): 보드판 [<] 이름 [>] + 미니 점, 난이도 [<] 얼굴 Lv.N [>] + 미니 정복 칩 6개,
## Lv.6 용암은 잠긴 동안 열람만 되고 [게임 시작]이 잠긴다 (Lv.5 핵불닭을 정복하면 열린다).
extends SceneTree

const SAVE_PATH: String = "user://test_playground_carousel.json"
var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func run() -> void:
	ReleaseGate.preview = true
	L10n.install()
	var saved_path: String = PlayerSave.storage_path
	var saved_browser: bool = PlayerSave.use_browser
	PlayerSave.storage_path = SAVE_PATH
	PlayerSave.use_browser = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	PlayerSave.reset_cache()
	var menu: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
	menu.change_scene_enabled = false
	root.add_child(menu)
	for f: int in 5:
		await process_frame
	menu._show_step(3)
	await process_frame
	var boards: Array = BoardCatalog.available()
	expect(menu.find_child("BoardStepper", true, false) != null, "보드판 화살표 스텝퍼")
	var dots: Node = menu.find_child("BoardButtons", true, false)
	expect(dots != null and dots.get_child_count() == boards.size(), "보드마다 미니 점")
	GameSession.set_board(boards[0]["id"])
	menu._refresh_board_picker()
	(menu.find_child("BoardNext", true, false) as Button).pressed.emit()
	expect(GameSession.board_id() == boards[1]["id"], "[>]로 다음 보드")
	(menu.find_child("BoardPrev", true, false) as Button).pressed.emit()
	(menu.find_child("BoardPrev", true, false) as Button).pressed.emit()
	expect(GameSession.board_id() == boards[-1]["id"], "처음에서 [<]이면 마지막 보드로 돈다")
	(menu.find_child("Board_%s" % boards[0]["id"], true, false) as Button).pressed.emit()
	expect(GameSession.board_id() == boards[0]["id"], "점을 눌러 바로 이동")
	var plate: Label = menu.find_child("BoardPlateText", true, false)
	await check_boards(menu, boards, plate)
	expect(menu.find_child("Difficulty_6", true, false) != null and menu.find_child("DifficultyRow", true, false).get_child_count() == 6, "정복 배지 6개 (Lv.6 용암 포함)")
	(menu.find_child("Difficulty_6", true, false) as Button).pressed.emit()
	await process_frame
	expect(GameSession.bot_difficulty() == 6, "잠겨 있어도 Lv.6을 고를 수 있다 (열람)")
	expect(menu._train_start.disabled, "잠긴 Lv.6은 [게임 시작]이 잠긴다")
	expect((menu.find_child("LavaHint", true, false) as Label).text != "" and (menu.find_child("LavaHintBox", true, false) as Control).visible and not (menu.find_child("DifficultyNoteBox", true, false) as Control).visible, "잠긴 Lv.6은 설명 자리에 해금 안내")
	(menu.find_child("FireNext", true, false) as Button).pressed.emit()
	expect(GameSession.bot_difficulty() == 1 and not menu._train_start.disabled, "[>]로 Lv.1로 돈다 · 시작 가능")
	PlayerSave.record_buldak(5, 20)
	menu.set_difficulty(6)
	expect(not menu._train_start.disabled, "Lv.5를 정복하면 Lv.6 시작 가능")
	await check_levels(menu)
	await check_languages(menu, boards)
	menu.set_difficulty(2)
	menu.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	PlayerSave.storage_path = saved_path
	PlayerSave.use_browser = saved_browser
	PlayerSave.reset_cache()
	for failure: String in failures:
		printerr("PLAYGROUND_CAROUSEL_FAIL ", failure)
	if failures.is_empty():
		print("PLAYGROUND_CAROUSEL_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)


## 보드 이름판·점은 보드마다 다른 테마 색, 중복 (n / N) 없음, 기믹 칩 2개와 실제 특수 승리와 맞는 한 줄.
func check_boards(menu: StartMenu, boards: Array, plate: Label) -> void:
	var fills: Dictionary = {}
	for board: Dictionary in boards:
		GameSession.set_board(board["id"])
		menu._refresh_board_picker()
		await process_frame
		var colors: Dictionary = BoardCatalog.plate_of(board["id"])
		var skin: StyleBoxFlat = (menu.find_child("BoardPlate", true, false) as PanelContainer).get_theme_stylebox("panel")
		expect(plate.text == str(board["name"]), "이름판에는 보드 이름만 (%s)" % plate.text)
		expect(skin.bg_color == colors["fill"] and skin.border_color == colors["edge"], "%s 이름판은 보드 테마 색" % board["id"])
		fills[skin.bg_color] = true
		expect(contrast(colors["fill"], colors["ink"]) >= 4.5, "%s 이름판 글자가 또렷하다" % board["id"])
		expect(menu.find_child("BoardGimmicks", true, false).get_child_count() == 2, "%s 기믹 칩 2개" % board["id"])
		for text: String in board["gimmicks"] + [board["law_line"]]:
			expect(not text.contains("32칸") and L10n.translate_text(text, "en") != text and L10n.translate_text(text, "ja") != text, "%s 요약 문구 번역 (%s)" % [board["id"], text])
		var base: Array = VictoryLaw.DEFS["LAW_02"]
		var variant: Dictionary = BoardCatalog.law_variant(board["id"], "LAW_02")
		var law_name: String = str(variant.get("name", base[0]))
		var goal: int = int(variant.get("goal", base[2]))  # 수인 숲은 막타 2회
		expect(str(board["law_line"]).contains(law_name) and str(board["law_line"]).contains("%d회" % goal), "%s 특수 승리 이름·횟수가 규칙과 같다 (%s)" % [board["id"], board["law_line"]])
	expect(fills.size() == boards.size(), "보드마다 이름판 색이 다르다")
	var portals: Array = BoardCatalog.layout_of(&"classic")["portal_tiles"]
	expect(str(BoardCatalog.def_of(&"classic")["gimmicks"][1]).contains("%d ↔ %d" % [portals[0], portals[1]]), "옷장 칩의 칸 번호가 실제 배치와 같다")
	var new_board: Dictionary = BoardCatalog.plate_of(&"classic")
	expect(new_board.has_all(["fill", "edge", "ink"]), "테마 색 세 가지")
	GameSession.set_board(boards[0]["id"])
	menu._refresh_board_picker()


## 칩 3상태(왕관 / 글자만 / 자물쇠), 규칙 칩 3개가 실제 규칙과 같은가, 정복 알약, 마스코트 자리.
func check_levels(menu: StartMenu) -> void:
	var picker: FireLevelPicker = menu.find_child("FireLevelPicker", true, false)
	for level: int in BotTemper.training_levels():
		menu.set_difficulty(level)
		await process_frame
		await process_frame
		for step: int in picker._cells:
			expect((picker._cells[step] as Button).text == "Lv.%d" % step, "칩에는 Lv.N만 (%s)" % (picker._cells[step] as Button).text)
		expect((menu.find_child("FirePlateText", true, false) as Label).text == BotTemper.label(level), "난이도 배너에 중복 (n / 6)이 없다")
		var chips: Array = FireLevelPicker.RULE_CHIPS[level]
		var words: Array = chips.map(func(chip: Array) -> String: return str(chip[0]))
		var rules: Dictionary = MatchRules.for_difficulty(level)
		expect(menu.find_child("RuleChips", true, false).get_child_count() == 3 and chips.size() == 3, "Lv.%d 규칙 칩 3개" % level)
		expect(words.has("함정 공개") == bool(rules["trap_reveal"]) and words.has("함정 비공개") != bool(rules["trap_reveal"]), "Lv.%d 함정 칩이 규칙과 같다" % level)
		expect(words.has("법전 0개 (완주전)") == not bool(rules["laws"]) and not (words.has("법전 활성") and not bool(rules["laws"])), "Lv.%d 법전 칩이 규칙과 같다" % level)
		expect(words.has("랜덤 도구") == bool(rules.get("random_start_tool", false)) and words.has("초증강 2배") == (int(rules["super_freq"]) == 2), "Lv.%d 특수 규칙 칩이 규칙과 같다" % level)
		var plate_box: Rect2 = (menu.find_child("FirePlate", true, false) as Control).get_global_rect()
		var bowl_box: Rect2 = picker._bowl.get_global_rect()
		expect(plate_box.encloses(picker._face.get_global_rect()) and not bowl_box.intersects(picker._face.get_global_rect()), "마스코트는 배너 안, 라면 그릇과 겹치지 않는다")
		expect(not bowl_box.intersects((menu.find_child("DifficultyRecord", true, false) as Control).get_global_rect()) and not bowl_box.intersects((menu.find_child("RuleSummary", true, false) as Control).get_global_rect()), "그릇은 정복 알약·규칙 카드와 겹치지 않는다")
	# Lv.5만 정복한 기록
	var crown: Texture2D = (picker._cells[5] as Button).icon
	expect(crown is AtlasTexture and (crown as AtlasTexture).atlas == DifficultyArt.CROWN, "정복한 단계는 왕관 아이콘")
	expect((picker._cells[4] as Button).icon == null and (picker._cells[6] as Button).icon == null, "미정복 단계(해금된 Lv.6 포함)는 아이콘이 없다")


## 한·영·일, PC와 폰 배치에서 놀이터의 모든 글이 칸 안에 들어간다 (흐르거나 잘리지 않는다).
func check_languages(menu: StartMenu, boards: Array) -> void:
	var saved_lang: String = L10n.current_lang
	var touch_before: bool = MobileSupport.force_touch
	for touch: bool in [false, true]:
		MobileSupport.force_touch = touch
		var page: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
		page.change_scene_enabled = false
		root.add_child(page)
		page._show_step(3)
		for lang: String in ["ko", "en", "ja"]:
			L10n.set_language(lang)
			for index: int in 6:
				GameSession.set_board(boards[index % boards.size()]["id"])
				page._refresh_board_picker()
				page.set_difficulty(index + 1)
				for frame: int in 3:
					await process_frame
				var where: String = "%s Lv.%d %s" % [lang, index + 1, "폰" if touch else "PC"]
				for item: Node in page._train_page.find_children("*", "", true, false):
					if not (item is Control and (item as Control).is_visible_in_tree()):
						continue
					if item is MarqueeLabel:
						expect(not (item as MarqueeLabel).scrolling(), "글이 칸보다 길다: %s %s" % [where, (item as MarqueeLabel).text])
					elif item is Label and not item.get_parent() is MarqueeLabel:
						expect((item as Label).get_minimum_size().x <= (item as Label).size.x + 0.5, "글이 잘린다: %s %s" % [where, (item as Label).text])
				var row: Control = page.find_child("DifficultyRow", true, false)
				var end: float = -1.0
				for badge: Button in row.get_children():
					expect(badge.position.x >= end and badge.size.x <= FireLevelPicker.BADGE_SIZE.x + 0.5 + (12.0 if touch else 0.0), "칩이 겹치거나 늘어나지 않는다: %s %s %.0f" % [where, badge.text, badge.size.x])
					expect(not touch or badge.size.y >= 44.0, "폰에서는 칩 높이 44 이상")
					end = badge.position.x + badge.size.x
				var frame_box: Rect2 = page._train_page.get_global_rect()
				expect(frame_box.position.y >= LobbyTheme.bar_height() and frame_box.end.y <= page._fan_notice.get_global_rect().position.y, "놀이터 칸이 위 띠·아래 고지 문구를 덮지 않는다: %s" % where)
		page.queue_free()
		await process_frame
	MobileSupport.force_touch = touch_before
	L10n.set_language(saved_lang)


func contrast(a: Color, b: Color) -> float:
	var first: float = a.srgb_to_linear().get_luminance() + 0.05
	var second: float = b.srgb_to_linear().get_luminance() + 0.05
	return maxf(first, second) / minf(first, second)
