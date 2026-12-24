# File: res://scenes/fire_level_picker.gd
# Class: class_name FireLevelPicker
# Role: 놀이터 난이도 고르기 = 불닭 매운맛 지표 Fire Level 1~5. 위에는 표정이 바뀌는 사도 얼굴 + 1~5칸 불꽃 게이지(칸을 누르면 그 단계),
#       가운데에는 실제 3D 그릇 안에 담긴 볶음면: 소스가 떨어지면 면에 색이 입혀지고, 단계가 높아질수록 김이 강해진다.
#       얼굴은 생성한 표정 이미지와 등록된 대체 프레임. 한 개의 반응 시계만 써서 연속 선택에도 모션이 쌓이지 않고, 숨긴 화면은 애니메이션을 멈춘다.
#       아래에는 단계 설명(흐르는 글). 글은 원문 한국어로 두고 화면에서 번역된다. AI 수치는 BotTemper.LEVELS가 맡는다.
class_name FireLevelPicker
extends VBoxContainer

signal level_chosen(level: int)

## 단계별 소스 색은 3D 면발·소스와 같은 팔레트를 쓴다.
const SAUCE: Dictionary = preload("res://scenes/ramen_bowl_view.gd").COLORS
## 게이지 칸 색 (1칸부터 차오른다).
const CELL: Dictionary = {1: Color("ffd36b"), 2: Color("ffa04a"), 3: Color("f2552c"), 4: Color("b3123a"), 5: Color("ff0033")}
const CELL_EMPTY: Color = Color("dcdbe8")
## 단계 설명: 이름·수치 없이 어떤 느낌인지만 (수치는 BotTemper.LEVELS).
const NOTES: Dictionary = {
	1: "입문 추천! 특수 승리 없이 말 4개 완주로만 승부합니다",
	2: "가볍게 즐기기 좋아요. 내가 앞서 나갈 때만 견제해요",
	3: "봐주기 없는 정정당당한 승부! 1등을 먼저 노려요",
	4: "컴퓨터가 카드·함정·필살기를 아낌없이 써요",
	5: "공식 억까 모드! 컴퓨터들이 나만 집요하게 노려요",
	6: "최강 AI와 겨루는 극한 카오스 도전 모드!",
}
## 단계별 규칙 칩 3개 (HANDOFF-097). 실제 규칙은 MatchRules.for_difficulty이고, 둘이 어긋나지 않는지는 ui_playground_carousel_test가 본다.
const RULE_CHIPS: Dictionary = {
	1: [["함정 공개", &"open"], ["법전 0개 (완주전)", &"law"], ["입문 AI", &"ai"]],
	2: [["함정 공개", &"open"], ["법전 활성", &"law"], ["보통 AI", &"ai"]],
	3: [["함정 공개", &"open"], ["법전 활성", &"law"], ["표준 AI", &"ai"]],
	4: [["함정 비공개", &"hidden"], ["강화 AI", &"ai"], ["심리전", &"special"]],
	5: [["함정 비공개", &"hidden"], ["집중 AI", &"ai"], ["공식 억까", &"special"]],
	6: [["랜덤 도구", &"law"], ["함정 비공개", &"hidden"], ["초증강 2배", &"special"]],
}
const CHIP_TONES: Dictionary = {&"open": Color("2b8a60"), &"hidden": Color("5c4680"), &"law": Color("2f6fb3"), &"ai": Color("a8620a"), &"special": Color("c0392b")}
## 1.4.0 M6 놀이터 개편 (V1_4 9.7 · 10.8 O1~O2): 화살표 스텝퍼 + 미니 정복 칩 6개 (Lv.6 용암 포함). 1.4.0 전 빌드는 기존 불꽃 칸 5개.
const ARROW_SIZE: Vector2 = Vector2(54, 56)
const BADGE_SIZE: Vector2 = Vector2(78, 36)
const BANNER_FACE: Vector2 = Vector2(38, 38)
const RULE_CARD_HEIGHT: float = 86.0
const LAVA_TINT: Color = Color("ff7a3d")
const CELL_SIZE: Vector2 = Vector2(88, 80)
const BOWL_SIZE: Vector2 = Vector2(540, 154)
const RECORD_HEIGHT: float = 34.0

var level: int = BotTemper.DEFAULT_LEVEL
var _face: FireFace = null
var _cells: Dictionary = {}
## 단계별 정복 표시 (황금 왕관 / 회색 자물쇠)와 고른 단계의 전적 줄.
var _crowns: Dictionary = {}
var _record_icon: MetaIcon = null
var _record_label: Label = null
var _conquer_label: Label = null
var _bowl: RamenBowl = null
var _note: MarqueeLabel = null
var _carousel: bool = false
var _plate_label: Label = null
var _plate: PanelContainer = null
var _lock_hint: MarqueeLabel = null
var _rule_chips: HBoxContainer = null
var _record_line: ColorRect = null


static func create(start_level: int) -> FireLevelPicker:
	var picker := FireLevelPicker.new()
	picker.level = BotTemper.sanitize(start_level)
	picker._build()
	picker.set_level(picker.level, false)
	return picker


func _build() -> void:
	name = "FireLevelPicker"
	add_theme_constant_override("separation", 6)
	_carousel = ReleaseGate.is_open("1.4.0")
	if _carousel:
		_build_carousel()
		_build_footer()
		return
	var top := HBoxContainer.new()
	top.name = "FireGaugeRow"
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_theme_constant_override("separation", 8)
	add_child(top)
	_face = FireFace.new()
	_face.name = "FireFace"
	_face.custom_minimum_size = Vector2(64, 64)
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_face)
	var gauge := HBoxContainer.new()
	gauge.name = "DifficultyRow"  # 테스트·화면이 이 이름으로 찾는다 (칸 5개 = 버튼 5개)
	gauge.add_theme_constant_override("separation", 5)
	top.add_child(gauge)
	for step: int in BotTemper.ALL:
		var cell := Button.new()
		cell.name = "Difficulty_%d" % step
		cell.toggle_mode = true
		cell.focus_mode = Control.FOCUS_NONE
		cell.custom_minimum_size = CELL_SIZE
		cell.clip_contents = true
		cell.pressed.connect(_on_cell_pressed.bind(step))
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.set_anchors_preset(Control.PRESET_FULL_RECT)
		stack.add_theme_constant_override("separation", 0)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(stack)
		var flame := FlameIcon.new()
		flame.name = "Flame"
		flame.custom_minimum_size = Vector2(0, 28)
		flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(flame)
		var number := Label.new()
		number.name = "LevelNumber"
		number.text = "Lv.%d" % step
		number.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", MobileSupport.text_px(15))
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(number)
		var title: MarqueeLabel = MarqueeLabel.create(str(BotTemper.NAMES[step]), MobileSupport.text_px(14), Color.WHITE, Vector2(CELL_SIZE.x - 8, 22), HORIZONTAL_ALIGNMENT_CENTER, "LevelName")
		title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(title)
		gauge.add_child(cell)
		_cells[step] = cell
		var crown: MetaIcon = MetaIcon.create(&"lock", Vector2(20, 17))
		crown.name = "Crown"
		crown.position = Vector2(CELL_SIZE.x - 25.0, 5.0)
		cell.add_child(crown)
		_crowns[step] = crown
	_build_footer()


## 1.4.0: [<] (매운맛 얼굴) Lv.N 이름 [>] + 미니 정복 칩 6개 (클릭하면 그 단계). 칩은 왕관 = 정복, 글자만 = 미정복, 자물쇠 = 잠김 (HANDOFF-097).
func _build_carousel() -> void:
	var stepper := HBoxContainer.new()
	stepper.name = "FireStepper"
	stepper.add_theme_constant_override("separation", 8)
	add_child(stepper)
	var levels: Array[int] = BotTemper.training_levels()
	var prev := LobbyTheme.small_button("<", func() -> void: _step(-1), &"blue", 26)
	prev.name = "FirePrev"
	prev.custom_minimum_size = ARROW_SIZE
	stepper.add_child(prev)
	_plate = PanelContainer.new()
	_plate.name = "FirePlate"
	_plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plate.custom_minimum_size = Vector2(0, ARROW_SIZE.y)
	stepper.add_child(_plate)
	var banner := HBoxContainer.new()
	banner.name = "FireGaugeRow"
	banner.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.add_theme_constant_override("separation", 12)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(banner)
	_face = FireFace.new()
	_face.name = "FireFace"
	_face.custom_minimum_size = BANNER_FACE
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(_face)
	_plate_label = Label.new()
	_plate_label.name = "FirePlateText"
	_plate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_plate_label.add_theme_font_size_override("font_size", 24)
	banner.add_child(_plate_label)
	var next := LobbyTheme.small_button(">", func() -> void: _step(1), &"blue", 26)
	next.name = "FireNext"
	next.custom_minimum_size = ARROW_SIZE
	stepper.add_child(next)
	var badges := HBoxContainer.new()
	badges.name = "DifficultyRow"  # 테스트·화면이 이 이름으로 찾는다 (1.4.0: 미니 배지 6개)
	badges.alignment = BoxContainer.ALIGNMENT_CENTER
	badges.add_theme_constant_override("separation", 8)
	add_child(badges)
	for step: int in levels:
		var badge := Button.new()
		badge.name = "Difficulty_%d" % step
		badge.toggle_mode = true
		badge.focus_mode = Control.FOCUS_NONE
		badge.custom_minimum_size = Vector2(BADGE_SIZE.x, maxf(BADGE_SIZE.y, 44.0 if MobileSupport.touch_mode() else BADGE_SIZE.y))
		badge.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		badge.add_theme_constant_override("icon_max_width", 20)
		badge.add_theme_constant_override("h_separation", 4)
		badge.add_theme_font_size_override("font_size", FontSizes.snap(MobileSupport.text_px(14)))
		badge.pressed.connect(_on_cell_pressed.bind(step))
		badges.add_child(badge)
		_cells[step] = badge


## 화살표로 한 단계씩 (끝에서 끝으로 돌아간다).
func _step(delta: int) -> void:
	var levels: Array[int] = BotTemper.training_levels()
	var at: int = levels.find(level)
	var target: int = levels[posmod(at + delta, levels.size())]
	set_level(target)
	level_chosen.emit(target)


## Lv.6 용암을 지금 시작할 수 있는가 (Lv.5 핵불닭 정복 전이면 열람만 된다).
func can_start() -> bool:
	return level != BotTemper.LAVA or BotTemper.lava_unlocked()


func _build_footer() -> void:
	# 고른 단계의 전적 알약: (왕관) 클리어 · 최고 NR | 정복 M / 6, 못 깬 단계는 미정복 | 정복 M / 6 (영구 기록 PlayerSave)
	var pill := PanelContainer.new()
	pill.name = "DifficultyRecord"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.custom_minimum_size = Vector2(320, RECORD_HEIGHT)  # 글꼴(언어)마다 줄 높이가 달라도 칸 높이는 그대로
	var pill_skin: StyleBoxFlat = LobbyTheme.style(Color("fbf3dc"), Color("cdbb93"), 2, int(RECORD_HEIGHT / 2.0))
	pill_skin.content_margin_left = 16
	pill_skin.content_margin_right = 16
	pill_skin.content_margin_top = 0
	pill_skin.content_margin_bottom = 0
	pill.add_theme_stylebox_override("panel", pill_skin)
	add_child(pill)
	var record := HBoxContainer.new()
	record.alignment = BoxContainer.ALIGNMENT_CENTER
	record.add_theme_constant_override("separation", 8)
	record.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(record)
	_record_icon = MetaIcon.create(&"lock", Vector2(22, 19))
	_record_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	record.add_child(_record_icon)
	_record_label = _record_text("RecordText", Color("6b3d05"))
	record.add_child(_record_label)
	_record_line = ColorRect.new()
	_record_line.color = Color("cdbb93")
	_record_line.custom_minimum_size = Vector2(2, 18)
	_record_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_record_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	record.add_child(_record_line)
	_conquer_label = _record_text("ConquerCount", LobbyTheme.INK)
	record.add_child(_conquer_label)
	_bowl = RamenBowl.new()
	_bowl.name = "RamenBowl"
	_bowl.custom_minimum_size = BOWL_SIZE
	_bowl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bowl_area := CenterContainer.new()  # 남는 높이의 가운데에 그릇만 둔다
	bowl_area.name = "BowlArea"
	bowl_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bowl_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bowl_area.add_child(_bowl)
	add_child(bowl_area)
	# 규칙 요약 카드: 규칙 칩 3개 + 한 줄 설명 (잠긴 Lv.6이면 설명 대신 해금 안내)
	var card: PanelContainer = LobbyTheme.summary_card("RuleSummary", Vector2(BOWL_SIZE.x, RULE_CARD_HEIGHT))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	var summary := VBoxContainer.new()
	summary.alignment = BoxContainer.ALIGNMENT_CENTER
	summary.add_theme_constant_override("separation", 6)
	card.add_child(summary)
	_rule_chips = HBoxContainer.new()
	_rule_chips.name = "RuleChips"
	_rule_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	_rule_chips.add_theme_constant_override("separation", 10)
	summary.add_child(_rule_chips)
	_note = MarqueeLabel.create("", MobileSupport.text_px(16), LobbyTheme.INK, Vector2(516, 26), HORIZONTAL_ALIGNMENT_CENTER, "DifficultyNote").shrink_to_fit(12)
	summary.add_child(_note)
	_lock_hint = MarqueeLabel.create("", MobileSupport.text_px(16), Color("c92a2a"), Vector2(516, 26), HORIZONTAL_ALIGNMENT_CENTER, "LavaHint").shrink_to_fit(12)
	_lock_hint.visible = false
	summary.add_child(_lock_hint)


func _record_text(label_name: String, ink: Color) -> Label:
	var item: Label = LobbyTheme.label("", MobileSupport.text_px(16), ink)
	item.name = label_name
	item.custom_minimum_size = Vector2(0, RECORD_HEIGHT - 4.0)
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return item


## 고른 단계의 규칙 칩 3개와 한 줄 설명.
func _refresh_rules() -> void:
	for old: Node in _rule_chips.get_children():
		_rule_chips.remove_child(old)
		old.queue_free()
	for chip: Array in RULE_CHIPS[level]:
		var tone: Color = CHIP_TONES[chip[1]]
		_rule_chips.add_child(LobbyTheme.info_chip(str(chip[0]), tone, tone.darkened(0.35), Color.WHITE, Vector2(160, 32), "RuleChip%d" % _rule_chips.get_child_count()))
	_note.text = str(NOTES[level])
	var locked: bool = not can_start()
	_lock_hint.text = "Lv.5 핵불닭 정복 시 해금 · 배지를 눌러 바로 이동" if locked else ""
	_lock_hint.visible = locked
	_note.visible = not locked


## 그릇의 3D 셰이더를 미리 컴파일한다 (화면에 보이기 전에 한 번 그린다).
func prewarm() -> void:
	if _bowl != null:
		_bowl.prewarm()


func _on_cell_pressed(step: int) -> void:
	set_level(step)
	level_chosen.emit(step)


## 단계를 바꾼다. animate: 소스 투하·표정 튕김 연출 (처음 그릴 때는 끈다).
func set_level(value: int, animate: bool = true) -> void:
	level = BotTemper.sanitize(value)
	if _carousel:
		_refresh_carousel(animate)
		return
	for step: int in _cells:
		var cell: Button = _cells[step]
		var lit: bool = step <= level
		var chosen: bool = step == level
		cell.set_pressed_no_signal(chosen)
		var fill: Color = CELL[step] if lit else CELL_EMPTY
		var edge: Color = Color("3a1010") if chosen else fill.darkened(0.25)
		for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			var box: StyleBoxFlat = LobbyTheme.style(fill.lightened(0.08) if state_name.begins_with("hover") else fill, edge, 4 if chosen else 2, 14)
			cell.add_theme_stylebox_override(state_name, box)
		var ink: Color = Color("4a2b12") if (lit and step <= 2) else (Color.WHITE if lit else Color("7d7b90"))
		(cell.find_child("LevelNumber", true, false) as Label).add_theme_color_override("font_color", ink)
		((cell.find_child("LevelNameBox", true, false) as MarqueeLabel).label()).add_theme_color_override("font_color", ink)
		(cell.find_child("Flame", true, false) as FlameIcon).setup(lit, step)
	_face.set_level(level, animate)
	_bowl.set_level(level, animate)
	_refresh_rules()
	refresh_records()


## 영구 기록의 정복 표시를 다시 그린다 (판이 끝나 메뉴로 돌아오면 새 기록이 보인다).
func refresh_records() -> void:
	var conquered: int = 0
	for step: int in _cells:
		var cleared: bool = PlayerSave.buldak_cleared(step)
		if _crowns.has(step):
			(_crowns[step] as MetaIcon).set_kind(&"crown" if cleared else &"lock")
		elif _carousel:
			# 칩 3상태: 왕관 = 정복, 아이콘 없음 = 미정복, 자물쇠 = 잠김 (글자는 늘 Lv.N뿐)
			var badge_locked: bool = step == BotTemper.LAVA and not BotTemper.lava_unlocked()
			(_cells[step] as Button).icon = _chip_icon(DifficultyArt.CROWN) if cleared else (_chip_icon(DifficultyArt.LOCK) if badge_locked else null)
		if cleared:
			conquered += 1
	if _record_label == null:
		return
	var record: Dictionary = PlayerSave.buldak_record(level)
	var cleared_now: bool = int(record.get("clears", 0)) > 0
	_record_icon.set_kind(&"crown" if cleared_now else &"lock")
	_record_icon.visible = cleared_now
	# 원문 한국어를 넣으면 화면에서 번역된다 (언어를 바꿔도 따라 바뀐다)
	var best: int = int(record.get("best_round", 0))
	if not cleared_now:
		_record_label.text = "미정복"
	elif best > 0:
		_record_label.text = "클리어 · 최고 %dR" % best
	else:
		_record_label.text = "클리어"  # 짧은 코드·링크로 옮긴 기록에는 최단 라운드가 없다
	_conquer_label.text = "정복 %d / %d" % [conquered, _cells.size()]


## 왕관·자물쇠 그림에서 빈 여백을 뺀 칩 아이콘 (원본 텍스처를 함께 쓴다).
static var _chip_icons: Dictionary = {}
static func _chip_icon(source: Texture2D) -> AtlasTexture:
	if not _chip_icons.has(source):
		var art := AtlasTexture.new()
		art.atlas = source
		art.region = DifficultyArt.region(source)
		_chip_icons[source] = art
	return _chip_icons[source]


func _refresh_carousel(animate: bool) -> void:
	var lava: bool = level == BotTemper.LAVA
	_plate_label.text = BotTemper.label(level)  # 몇 번째인지는 아래 칩이 보여 준다
	var plate_fill: Color = Color("2b1a14") if lava else CELL[mini(level, 5)]
	_plate.add_theme_stylebox_override("panel", LobbyTheme.style(plate_fill, LAVA_TINT if lava else plate_fill.darkened(0.3), 3, 16))
	_plate_label.add_theme_color_override("font_color", Color("ffd43b") if lava else (Color("4a2b12") if level <= 2 else Color.WHITE))
	for step: int in _cells:
		var badge: Button = _cells[step]
		var chosen: bool = step == level
		badge.set_pressed_no_signal(chosen)
		var badge_locked: bool = step == BotTemper.LAVA and not BotTemper.lava_unlocked()
		badge.text = "Lv.%d" % step
		var fill: Color = Color("2b1a14") if step == BotTemper.LAVA else CELL[step]
		for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			var badge_box: StyleBoxFlat = LobbyTheme.style(fill.lightened(0.1) if state_name.begins_with("hover") else fill, Color("3a1010") if chosen else fill.darkened(0.3), 3 if chosen else 1, 10)
			badge_box.content_margin_left = 8  # 왕관·자물쇠가 테두리에 붙지 않게
			badge_box.content_margin_right = 8
			badge.add_theme_stylebox_override(state_name, badge_box)
		var ink: Color = (Color("b8aca4") if badge_locked else Color("ffd43b")) if step == BotTemper.LAVA else (Color("4a2b12") if step <= 2 else Color.WHITE)
		for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			badge.add_theme_color_override(color_name, ink)
	_face.set_level(mini(level, 5), animate)
	_bowl.set_level(mini(level, 5), animate)
	_bowl.modulate = Color(1.0, 0.62, 0.42) if lava else Color.WHITE  # 끓는 용암 그릇 (임시: 핵불닭 그릇에 용암 빛)
	_refresh_rules()
	refresh_records()


## Painted expression atlas. A single clock keeps blinks and selection pops in sync.
class FireFace:
	extends Control
	var level: int = 1
	var _time: float = 0.0
	var _reaction: float = 1.0

	func set_level(value: int, animate: bool) -> void:
		level = BotTemper.sanitize(value)
		_reaction = 0.0 if animate else 1.0
		queue_redraw()

	func _ready() -> void:
		set_process(is_visible_in_tree())

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED:
			set_process(is_visible_in_tree())

	func _process(delta: float) -> void:
		_time += delta
		_reaction = minf(1.0, _reaction + delta)
		queue_redraw()

	func alternate_frame() -> bool:
		if level in [1,3]:
			return fmod(_time,3.8)>3.64
		if level==2:
			return fmod(_time,2.0)>1.65
		return fmod(_time,0.64)>0.32

	func _draw() -> void:
		var unit: float = minf(size.x, size.y) / 64.0
		var pop: float = sin(minf(_reaction / 0.42, 1.0) * PI) * exp(-_reaction * 5.0)
		var bob: float = sin(_time * (3.2 if level < 4 else 5.0)) * (0.7 if level < 4 else 1.1)
		var wobble: float = sin(_time * 14.0) * 0.024 if level == 5 else 0.0
		var stretch := Vector2(1.0 + pop * 0.11, 1.0 - pop * 0.09)
		draw_set_transform(size * 0.5 + Vector2(0, bob * unit), wobble, stretch * unit)
		if level==5:
			for index: int in 3:
				var height := 18.0+sin(_time*7.0+index)*2.0
				var x := float(index-1)*14.0
				DifficultyArt.icon(self,DifficultyArt.FLAME,Rect2(x-8,-17-height,16,height))
		# Frame-local alpha bounds keep both animation rows at one size and centre.
		draw_texture_rect_region(DifficultyArt.FACES,Rect2(-26,-26,52,52),DifficultyArt.face_region(level,alternate_frame()))
		draw_set_transform(Vector2.ZERO)


## The approved flame artwork keeps its original colours when lit, muted lavender otherwise.
class FlameIcon:
	extends Control
	var lit: bool = false
	var step: int = 1
	var _time: float = 0.0

	func setup(is_lit: bool, value: int) -> void:
		lit = is_lit
		step = value
		material = null if lit else DifficultyArt.muted_material()
		set_process(lit and is_visible_in_tree())
		queue_redraw()

	func _ready() -> void:
		set_process(lit and is_visible_in_tree())

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		if size.x < 4.0 or size.y < 4.0:
			return
		var base := Vector2(size.x * 0.5, size.y - 2.0)
		var height: float = minf(size.y-2.0,size.y*(0.58+0.06*step)*(1.0+(0.08*sin(_time*9.0+step) if lit else 0.0)))
		var width: float = height*0.80
		DifficultyArt.icon(self,DifficultyArt.FLAME,Rect2(base-Vector2(width*0.5,height),Vector2(width,height)))

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED:
			set_process(lit and is_visible_in_tree())


## 실제 3D 그릇·면발. 기존 선택·소스 시간 API는 동일하게 유지한다.
class RamenBowl:
	extends "res://scenes/ramen_bowl_view.gd"
