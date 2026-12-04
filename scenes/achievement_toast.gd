# File: res://scenes/achievement_toast.gd
# Class: class_name AchievementToast
# Role: 스팀식 도전과제 달성 토스트 (HANDOFF-073, V1_4 11.1 · UI_INTERACTION_SPEC 8.1).
#       360×84 · z_index 180 · 입력을 막지 않는 오버레이(MOUSE_FILTER_IGNORE). 짙은 남청 바탕 + 금테 + 왼쪽 58×58 아이콘 + 금색 "도전과제 달성!" + 업적명 + 조건 한 줄.
#       인게임(TOP)은 상단 중앙 y=14에서 위에서 내려오고, 허브·결과창(CORNER)은 우하단에서 아래에서 올라온다.
#       0.25초 등장 -> 3.2초 유지 -> 0.25초 퇴장. 동시에 여러 개면 FIFO로 하나씩. 장면이 바뀌어도 이어지게 트리 루트의 CanvasLayer에 붙는다.
#       판 결과로 정해지는 업적은 defer()로 모아 두었다가 결과 화면·허브가 flush_deferred()로 우하단에 띄운다.
class_name AchievementToast
extends CanvasLayer

enum Placement { TOP, CORNER }

const LAYER_NAME: String = "AchievementToastLayer"
const SIZE: Vector2 = Vector2(360, 84)
const TOP_Y: float = 14.0
const CORNER_MARGIN: Vector2 = Vector2(16, 14)  # 1366×768에서 (990, 670)
const IN_SECONDS: float = 0.25
const HOLD_SECONDS: float = 3.2
const OUT_SECONDS: float = 0.25
const NAVY: Color = Color("1f2a3a")
const GOLD: Color = Color("f4b81c")
const GOLD_PALE: Color = Color("ffe9a6")

## 결과 화면까지 미뤄 둔 업적 ID.
static var _deferred: Array[StringName] = []

var _queue: Array[Dictionary] = []
var _current: Control = null


## 토스트를 띄운다 (앞의 것이 끝나면 차례로).
static func show_ids(tree: SceneTree, ids: Array, placement: Placement) -> void:
	if tree == null or ids.is_empty():
		return
	var layer: AchievementToast = _layer(tree)
	for id: Variant in ids:
		layer._queue.append({"id": StringName(str(id)), "placement": placement})
	layer._pump()


## 판 결과로 정해진 업적: 결과 화면이 뜰 때까지 모아 둔다.
static func defer(ids: Array) -> void:
	for id: Variant in ids:
		var key: StringName = StringName(str(id))
		if not _deferred.has(key):
			_deferred.append(key)


static func deferred() -> Array[StringName]:
	return _deferred.duplicate()


## 모아 둔 업적을 우하단에 띄운다 (결과 화면이 뜬 뒤 · 허브에 돌아온 뒤).
static func flush_deferred(tree: SceneTree) -> void:
	if _deferred.is_empty():
		return
	var ids: Array = _deferred.duplicate()
	_deferred.clear()
	show_ids(tree, ids, Placement.CORNER)


## 지금 화면에 떠 있거나 기다리는 토스트 수 (검사용).
static func pending_count(tree: SceneTree) -> int:
	var layer: AchievementToast = tree.root.get_node_or_null(LAYER_NAME) as AchievementToast if tree != null else null
	if layer == null:
		return 0
	return layer._queue.size() + (1 if layer._current != null else 0)


static func _layer(tree: SceneTree) -> AchievementToast:
	var layer: AchievementToast = tree.root.get_node_or_null(LAYER_NAME) as AchievementToast
	if layer == null:
		layer = AchievementToast.new()
		layer.name = LAYER_NAME
		layer.layer = 90
		tree.root.add_child.call_deferred(layer)
	return layer


func _pump() -> void:
	if _current != null or _queue.is_empty():
		return
	if not is_inside_tree():
		ready.connect(_pump, CONNECT_ONE_SHOT)
		return
	var item: Dictionary = _queue.pop_front()
	_current = build_card(item["id"])
	add_child(_current)
	var view: Vector2 = get_viewport().get_visible_rect().size
	var rest: Vector2
	var start: Vector2
	if int(item["placement"]) == Placement.TOP:
		rest = Vector2((view.x - SIZE.x) / 2.0, TOP_Y)
		start = Vector2(rest.x, -SIZE.y - 6.0)
	else:
		rest = view - SIZE - CORNER_MARGIN
		start = Vector2(rest.x, view.y + 6.0)
	_current.position = start
	_current.set_meta("placement", int(item["placement"]))
	Sfx.play(&"achievement_unlock")
	var card: Control = _current
	var tween: Tween = card.create_tween()
	tween.tween_property(card, "position", rest, IN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(HOLD_SECONDS)
	tween.tween_property(card, "position", start, OUT_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		card.queue_free()
		_current = null
		_pump())


## 토스트 한 장 (입력은 전부 통과시킨다).
static func build_card(id: StringName) -> Control:
	var card := PanelContainer.new()
	card.name = "AchievementToast_%s" % id
	card.z_index = 180
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = SIZE
	card.size = SIZE
	var box: StyleBoxFlat = LobbyTheme.style(NAVY, GOLD, 3, 14, 6, 0)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	row.add_child(icon(id, true, 58))
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	column.add_child(_line("도전과제 달성!", 13, GOLD, "Head"))
	column.add_child(_line(AchievementCatalog.display_name(id, true), 19, Color.WHITE, "Name"))
	column.add_child(_line(AchievementCatalog.display_desc(id, true), 12, Color("d8deea"), "Desc"))
	return card


## Both toast and gallery use the same badge art/state renderer; symbols remain a missing-resource fallback.
static func icon(id: StringName, unlocked: bool, edge: float) -> Control:
	var art := AchievementArt.icon(id, unlocked, edge)
	if art != null: return art
	return _symbol_icon(id, unlocked, edge)

static func _symbol_icon(id: StringName, unlocked: bool, edge: float) -> Control:
	var panel := PanelContainer.new()
	panel.name = "Icon"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(edge, edge)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var glyph: String = "★"
	var fill: Color = GOLD_PALE
	var ink: Color = Color("b8860b")
	if not unlocked:
		if AchievementCatalog.is_hidden(id):
			glyph = "?"
			fill = Color("d9d2c3")
			ink = Color("6f6656")
		elif not AchievementCatalog.progress_of(id).is_empty():
			glyph = "◆"
			fill = Color("dff3f1")
			ink = Color("7a5a3a")
		else:
			glyph = "○"
			fill = Color("efe6d4")
			ink = Color("7a6a50")
	panel.add_theme_stylebox_override("panel", LobbyTheme.style(fill, ink.lerp(Color.WHITE, 0.35), 2, 10))
	var label := Label.new()
	label.text = glyph
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", int(edge * 0.5))
	label.add_theme_color_override("font_color", ink)
	panel.add_child(label)
	return panel


static func _line(text: String, size_px: int, color: Color, node_name: String) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label
