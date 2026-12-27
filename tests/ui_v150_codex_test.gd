# File: res://tests/ui_v150_codex_test.gd
# Class: (SceneTree 스크립트, class_name 없음)
# Role: 1.5.0 규칙 도감 전수 (HANDOFF-101 M5) - 잠금표(ReleaseGate)에 1.5.0으로 적힌 보드·도구·카드·초증강·법전·기물 8종이
#       버전이 열리면 도감에 빠짐없이 제 항목으로 있고(설명·그림 포함, 한·영·일 번역), 닫혀 있으면 이름조차 나오지 않는다.
#       항목 수 칩(도구·보드·초증강 N종)도 열린 것만 센다.
extends SceneTree

const SINCE: String = "1.5.0"
const CHAPTERS: int = 11

var failures: Array[String] = []
var checks: int = 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


## 잠금을 바꾸고 증강 목록을 다시 읽는다 (목록은 처음 읽을 때의 잠금으로 만들어진다).
func _gate(open: bool) -> void:
	ReleaseGate.preview = open
	AugmentRegistry.reload()


## 1.5.0에 새로 열리는 것의 이름 (표에서 읽으므로 나중에 더해도 따라온다).
func _new_names() -> Dictionary:
	var names: Dictionary = {}
	for board: Dictionary in BoardCatalog.BOARDS:
		if str(board.get("since", "")) == SINCE:
			names["보드 " + str(board["id"])] = str(board["name"])
	for id: StringName in ReleaseGate.TOOL_SINCE:
		if ReleaseGate.TOOL_SINCE[id] == SINCE:
			names["도구 " + id] = ToolRegistry.create(id).display_name
	for id: StringName in ReleaseGate.CARD_SINCE:
		if ReleaseGate.CARD_SINCE[id] == SINCE:
			names["카드 " + id] = CardRegistry.get_card(id).display_name
	for id: StringName in ReleaseGate.AUGMENT_SINCE:
		if ReleaseGate.AUGMENT_SINCE[id] == SINCE:
			var def: AugmentDef = AugmentRegistry.get_def(id)
			names["증강 " + id] = LawRegistry.create(String(id).trim_prefix("AUG_")).law_name if String(id).begins_with("AUG_LAW") else def.display_name.trim_prefix("[초증강] ")
	for kind: int in ReleaseGate.PAWN_KIND_SINCE:
		if ReleaseGate.PAWN_KIND_SINCE[kind] == SINCE:
			for unit_no: int in range(1, PawnCatalog.unit_count(kind) + 1):
				names["기물 %d-%d" % [kind, unit_no]] = PawnCatalog.unit_label(kind, unit_no).get_slice(":", 1)  # 도감 제목은 세트 이름 없이
	names["전용 법전 LAW_02:B"] = str(BoardCatalog.law_variant(&"beast_forest", "LAW_02").get("name", ""))
	return names


func run() -> void:
	L10n.install()
	PlayerSave.storage_path = "user://ui_v150_codex_save.json"
	PlayerSave.use_browser = false
	PlayerSave.reset_cache()
	_gate(true)
	var names: Dictionary = _new_names()
	print("V150_CODEX_NAMES ", names)
	expect(names.size() >= 19, "1.5.0 새 항목: 보드 1 · 도구 3 · 카드 3 · 초증강 2 · 법전 2 · 기물 8 (%d)" % names.size())
	var sizes: Dictionary = {}
	for open: bool in [false, true]:
		_gate(open)
		if not open and ReleaseGate.is_open(SINCE):
			continue  # 출시한 뒤에는 닫힌 상태가 없다
		var book := Rulebook.new()
		root.add_child(book)
		await process_frame
		var titles: Array[String] = []
		var all: String = ""
		for chapter: int in CHAPTERS:
			var data: Dictionary = book._chapter(chapter)
			all += str(data)
			for entry: Dictionary in data["entries"]:
				titles.append(str(entry.get("title", "")))
				if open:
					expect(str(entry.get("summary", "")) != "" or not (entry.get("points", []) as Array).is_empty() or not (entry.get("rows", []) as Array).is_empty(), "설명이 빈 항목: %d장 %s" % [chapter, entry.get("title", "")])
		# 보드 전용 법전은 LAW_02 카드의 [보드 N/N ▶] 넘기기로 본다: 열린 보드 수만큼 넘겨 본다
		var boards: int = BoardCatalog.ids().size()
		for step: int in boards:
			all += str(Rulebook._card_info_for_tile(AugmentRegistry.get_def(&"AUG_LAW_02"), {"variant_step": step}))
		sizes[open] = titles.size()
		for key: String in names:
			var found: bool = titles.any(func(title: String) -> bool: return title.contains(names[key]))
			if open:
				if key.begins_with("전용 법전"):
					found = all.contains(names[key])  # 넘겨 본 카드 안에 있다
				expect(found, "도감에 항목이 없다: %s 「%s」" % [key, names[key]])
			else:
				expect(not all.contains(names[key]), "닫혀 있는데 도감에 나온다: %s 「%s」" % [key, names[key]])
		var tools: int = AugmentRegistry.SWAPPABLE_TOOLS.filter(func(id: StringName) -> bool: return ReleaseGate.tool_open(id)).size() + 1
		expect(all.contains("\"%d종\"" % tools), "굴리는 도구 %d종 (열림 %s)" % [tools, open])
		var supers: int = AugmentRegistry.all().filter(func(def: AugmentDef) -> bool: return SuperAugments.ALL_IDS.has(def.augment_id) and ReleaseGate.augment_open(def)).size()
		var overview: Dictionary = book._chapter(CHAPTERS - 1)["overview"]
		expect((overview["chips"] as Array).has("%d종" % supers), "초증강 %d종 (열림 %s): %s" % [supers, open, overview["chips"]])
		book.queue_free()
		await process_frame
	if sizes.has(false):
		expect(int(sizes[true]) - int(sizes[false]) >= names.size() - 1, "열리면 새 항목만큼 늘어난다: %s" % sizes)
	# 번역: 새 이름은 영·일에서 한국어로 남지 않는다
	for language: String in ["en", "ja"]:
		L10n.set_language(language)
		for key: String in names:
			var text: String = L10n.t(names[key])
			expect(text != names[key] and not _has_hangul(text), "%s 번역이 없다: %s 「%s」" % [language, key, text])
	L10n.set_language("ko")
	if failures.is_empty():
		print("UI_V150_CODEX_OK: %d checks" % checks)
	else:
		for failure: String in failures:
			print("V150_CODEX_FAIL ", failure)
		print("UI_V150_CODEX: %d checks, %d failures" % [checks, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _has_hangul(text: String) -> bool:
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		if code >= 0xAC00 and code <= 0xD7A3:
			return true
	return false
