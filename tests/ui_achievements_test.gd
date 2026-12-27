# File: res://tests/ui_achievements_test.gd
# Class: (SceneTree 스크립트, class_name 없음)
# Role: 1.4.0 스팀식 도전과제 UI (HANDOFF-073) - PC(1366×768)·모바일(844×390) × 한·영·일:
#       허브 [★ 도전과제 N/전체] 버튼이 위쪽 줄 다른 버튼과 겹치지 않고 화면 안에 있다 · 오버레이 헤더/필터 6종/2열 카드/[기록 백업/복구]가 화면 안 ·
#       토스트 FIFO(한 번에 하나) · 인게임 상단 중앙 · 허브/결과 우하단 · 입력 비차단 · 1.3.x(게이트 닫힘)에는 버튼이 없다.
extends SceneTree

const PATH: String = "user://ui_achievements_save.json"

var failures: Array[String] = []
var checks: int = 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _inside(rect: Rect2, view: Vector2) -> bool:
	return rect.position.x >= -0.5 and rect.position.y >= -0.5 and rect.end.x <= view.x + 0.5 and rect.end.y <= view.y + 0.5


func run() -> void:
	L10n.install()
	PlayerSave.storage_path = PATH
	PlayerSave.use_browser = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	PlayerSave.set_value("player_tag", "AB23")
	PlayerSave.unlock_achievement(&"ACH_14")
	PlayerSave.add_achievement_counter(AchievementCatalog.KILLS, 14)
	GameSession.nickname = "에르핀"
	# 1.3.x: 게이트가 닫혀 있으면 허브에 버튼이 없다
	ReleaseGate.preview = false
	if not ReleaseGate.is_open("1.5.0"):
		# 1.5.0이 닫혀 있으면 오버레이는 1.4.0 30종 그대로다
		var before := AchievementOverlay.open(root)
		await process_frame
		expect((before.find_child("Cards", true, false) as GridContainer).get_child_count() == 30, "1.5.0 잠금: 카드 30장")
		expect((before.find_child("RateText", true, false) as Label).text == "1 / 30 (3%)", "1.5.0 잠금: 달성률은 30종 기준")
		before.queue_free()
		await process_frame
	if not ReleaseGate.is_open("1.4.0"):
		var closed: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
		closed.change_scene_enabled = false
		root.add_child(closed)
		await process_frame
		expect(closed.find_child("HubAchievements", true, false) == null, "1.3.x에는 도전과제 버튼이 없다")
		closed.queue_free()
		await process_frame
	ReleaseGate.preview = true
	for dimensions: Vector2i in [Vector2i(1366, 768), Vector2i(844, 390)]:
		for language: String in ["ko", "en", "ja"]:
			root.size = dimensions
			root.content_scale_size = Vector2i(1366, 768)
			L10n.set_language(language)
			await _check_hub(dimensions, language)
	L10n.set_language("ko")
	await _check_toasts()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	if failures.is_empty():
		print("UI_ACHIEVEMENTS_OK: %d checks" % checks)
	else:
		for failure: String in failures:
			push_error(failure)
		print("UI_ACHIEVEMENTS_FAIL: %d/%d" % [failures.size(), checks])
	quit(0 if failures.is_empty() else 1)


func _check_hub(dimensions: Vector2i, language: String) -> void:
	var tag: String = "%s %s" % [dimensions, language]
	var menu: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
	menu.change_scene_enabled = false
	root.add_child(menu)
	menu._show_step(2)
	for _i: int in 3:
		await process_frame
	var view: Vector2 = menu.get_viewport_rect().size
	var button: Button = menu.find_child("HubAchievements", true, false) as Button
	expect(button != null, "허브 도전과제 버튼 " + tag)
	if button != null:
		expect(button.text.contains("1/40"), "버튼에 N/40: %s (%s)" % [button.text, tag])
		var rect: Rect2 = button.get_global_rect()
		expect(_inside(rect, view) and rect.position.y < 80.0, "버튼은 위쪽 줄 화면 안 %s %s" % [rect, tag])
		for other: String in ["HubUpdates", "HubRules", "HubSettings"]:
			var node: Control = menu.find_child(other, true, false) as Control
			expect(node != null and not rect.intersects(node.get_global_rect()), "%s와 겹치지 않는다 %s" % [other, tag])
		expect(button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x <= rect.size.x - 8.0, "글자가 버튼 안에 들어간다: %s %s" % [button.text, tag])
	var overlay: AchievementOverlay = menu.open_achievements()
	for _i: int in 3:
		await process_frame
	var board: Control = overlay.find_child("Board", true, false) as Control
	expect(board != null and _inside(board.get_global_rect(), view), "오버레이 판이 화면 안 %s" % tag)
	var filters: Control = overlay.find_child("Filters", true, false) as Control
	expect(filters != null and filters.get_child_count() == 6, "카테고리 필터 6종 " + tag)
	if filters != null:
		var labels: Array[String] = []
		for child: Node in filters.get_children():
			labels.append((child as Button).text)
		expect(labels[0].contains("40") and labels[1].contains("7") and labels[2].contains("4") and labels[3].contains("9") and labels[4].contains("11"), "필터 개수: %s" % str(labels))
	var grid: GridContainer = overlay.find_child("Cards", true, false) as GridContainer
	expect(grid != null and grid.columns == 2 and grid.get_child_count() == 40, "2열 카드 40장 " + tag)
	expect(overlay.find_child("Backup", true, false) != null and (overlay.find_child("Backup", true, false) as Control).visible, "[기록 백업/복구] 버튼 " + tag)
	expect((overlay.find_child("RateText", true, false) as Label).text == "1 / 40 (3%)", "달성률 " + tag)
	overlay.set_filter(&"grind")
	await process_frame
	expect(grid.get_child_count() == 9, "누적·히든 필터 9장 " + tag)
	# 1.5.0 10종: 배지가 있고, 이름·조건이 카드 안에서 잘리지 않는다 (히든은 공용 자물쇠)
	overlay.set_filter(&"all")
	await process_frame
	for index: int in range(31, 41):
		var id := StringName("ACH_%02d" % index)
		var card: Control = grid.get_node_or_null("Card_%s" % id) as Control
		expect(card != null, "%s 카드 %s" % [id, tag])
		if card == null:
			continue
		var badge: AchievementArt.Badge = card.find_child("Icon", true, false) as AchievementArt.Badge
		expect(badge != null and badge.asset_path.ends_with("ACH_HIDDEN_LOCK.png" if id == &"ACH_40" else "%s.png" % id), "%s 배지 %s" % [id, tag])
		for part: String in ["Name", "Desc"]:
			var label: Label = card.find_child(part, true, false) as Label
			var width: float = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
			expect(width <= label.size.x + 0.5, "%s %s 글이 잘리지 않는다 (%.0f > %.0f) %s: %s" % [id, part, width, label.size.x, tag, label.text])
	overlay.close()
	menu.queue_free()
	await process_frame


func _check_toasts() -> void:
	root.size = Vector2i(1366, 768)
	root.content_scale_size = Vector2i(1366, 768)
	AchievementToast.show_ids(self, [&"ACH_02", &"ACH_04"], AchievementToast.Placement.TOP)
	for _i: int in 30:
		await process_frame
	var layer: AchievementToast = root.get_node_or_null(AchievementToast.LAYER_NAME) as AchievementToast
	expect(layer != null, "토스트 레이어는 트리 루트에 (장면이 바뀌어도 이어진다)")
	if layer == null:
		return
	var cards: Array[Node] = layer.get_children()
	expect(cards.size() == 1, "FIFO: 한 번에 하나만 (%d)" % cards.size())
	expect(AchievementToast.pending_count(self) == 2, "둘째는 기다린다")
	var first: Control = cards[0] as Control
	await create_timer(0.4).timeout
	var view: Vector2 = Vector2(1366, 768)
	expect(absf(first.position.y - AchievementToast.TOP_Y) < 1.0 and absf(first.position.x + first.size.x / 2.0 - view.x / 2.0) < 2.0, "인게임은 상단 중앙 y=14: %s" % first.position)
	expect(first.name.contains("ACH_02"), "먼저 들어온 것부터")
	await create_timer(AchievementToast.HOLD_SECONDS + AchievementToast.OUT_SECONDS + 0.4).timeout
	var second: Array[Node] = layer.get_children().filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	expect(second.size() == 1 and String(second[0].name).contains("ACH_04"), "앞의 것이 끝나면 다음 토스트")
	await create_timer(AchievementToast.HOLD_SECONDS + 1.0).timeout
	AchievementToast.defer([&"ACH_01", &"ACH_11"])
	expect(AchievementToast.deferred().size() == 2, "결과 업적은 결과 화면까지 모아 둔다")
	AchievementToast.flush_deferred(self)
	expect(AchievementToast.deferred().is_empty(), "결과 화면에서 꺼낸다")
	await create_timer(0.45).timeout
	var corner: Array[Node] = layer.get_children().filter(func(node: Node) -> bool: return not node.is_queued_for_deletion())
	expect(corner.size() == 1, "우하단도 한 번에 하나")
	if corner.size() == 1:
		var card: Control = corner[0] as Control
		expect(card.position.is_equal_approx(Vector2(990, 670)), "허브·결과창은 우하단 (990, 670): %s" % card.position)
		expect(card.mouse_filter == Control.MOUSE_FILTER_IGNORE and card.z_index == 180, "비차단 · z 180")
