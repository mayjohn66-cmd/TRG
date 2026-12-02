## 1.4.0 M6 놀이터 개편 (V1_4 9.7 · 10.8 O1~O2): 보드판 [<] 이름 (n/N) [>] + 미니 점, 난이도 [<] Lv.N (n/6) [>] + 미니 정복 배지 6개,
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
	expect(plate != null and plate.text.contains("(1 / %d)" % boards.size()), "이름판에 (n / N) (%s)" % (plate.text if plate != null else "-"))
	expect(menu.find_child("Difficulty_6", true, false) != null and menu.find_child("DifficultyRow", true, false).get_child_count() == 6, "정복 배지 6개 (Lv.6 용암 포함)")
	(menu.find_child("Difficulty_6", true, false) as Button).pressed.emit()
	await process_frame
	expect(GameSession.bot_difficulty() == 6, "잠겨 있어도 Lv.6을 고를 수 있다 (열람)")
	expect(menu._train_start.disabled, "잠긴 Lv.6은 [게임 시작]이 잠긴다")
	expect((menu.find_child("LavaHint", true, false) as Label).text != "", "해금 안내")
	(menu.find_child("FireNext", true, false) as Button).pressed.emit()
	expect(GameSession.bot_difficulty() == 1 and not menu._train_start.disabled, "[>]로 Lv.1로 돈다 · 시작 가능")
	PlayerSave.record_buldak(5, 20)
	menu.set_difficulty(6)
	expect(not menu._train_start.disabled, "Lv.5를 정복하면 Lv.6 시작 가능")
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
