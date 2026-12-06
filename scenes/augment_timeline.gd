# File: res://scenes/augment_timeline.gd
# Class: class_name AugmentTimeline
# Role: 라운드별 칸을 한 줄에 표시한다. 증강 숫자는 노랑, 칸 테두리(지금 칸은 채움)는 그 라운드의 매치 단계 색이다 (HANDOFF-087:
#       준비 민트 · 개전 골드 · 과열 주황 · 광기 진홍 · 대붕괴 보라). 단계가 바뀌는 라운드(4·8·14·20R) 칩 위 오른쪽에 작은 전환 태그.
class_name AugmentTimeline
extends Control

## 가운데 현재 라운드, 양옆에 지난 두 라운드와 다음 두 라운드.
const CHIP_COUNT := 5
const CURRENT_SLOT := 2
const CHIP_WIDTH := 53.0
const CHIP_HEIGHT := 42.0
const CHIP_GAP := 11.0
const SIDE_MARGIN := 8.0
const CURRENT_SCALE := 1.32
const TRACK_HEIGHT := 57.0
const SLIDE_SECONDS := 0.20

# HUD-01 (2026-12 크림 톤): 지난·다음 라운드는 크림 알약, 현재 라운드는 청록 알약. 판의 처음·끝 범위 밖 칸은 숨긴다.
const COLOR_GOLD := Color("ffd951")
const COLOR_GOLD_OUTLINE := Color("8a5a00")
const COLOR_INK := Color("5a4630")
const COLOR_EDGE := Color("c9a56b")
const COLOR_TEMPO := Color("ff535e")
const COLOR_CHIP := Color("fbf4df")
const COLOR_CURRENT := Color("2a8c8c")
const COLOR_EMPTY := Color(0, 0, 0, 0)
const COLOR_EMPTY_EDGE := Color(0, 0, 0, 0)

var rounds: Array[Dictionary] = []
var caption_kind: StringName = &"none"
var caption_rounds: int = 0
var _numbers: Array[Label] = []
## 칩마다 붙는 전환 태그 (칩의 자식이라 슬라이드·확대를 함께 따라간다).
const TAG_FONT_SIZE := 11
const TAG_HEIGHT := 14.0
var _spare: Label
var _slide: Tween
var _current_round := 0
var _key: String = ""


## 증강(드래프트)이 나오는 라운드인가.
static func is_draft_round(round_number: int) -> bool:
	return GameEnums.is_draft_round(round_number)


## 고급 증강(법전·초증강)이 후보에 섞이는 증강 라운드인가 (템포 업 1단계부터).
static func is_super_round(round_number: int) -> bool:
	return GameEnums.is_draft_round(round_number) and TempoUp.level(round_number) >= 1


## 이 증강 라운드에서 새로 풀에 합류하는 증강 묶음 이름 (앞 증강 라운드보다 템포 단계가 올랐을 때만). 없으면 빈 문자열.
static func pool_news(round_number: int) -> String:
	if not GameEnums.is_draft_round(round_number):
		return ""
	var tempo: int = TempoUp.level(round_number)
	if tempo >= 1 and TempoUp.level(round_number - GameEnums.DRAFT_INTERVAL) < tempo:
		return TempoUp.pool_join_text(tempo)
	return ""


## after 다음(after는 포함하지 않음)에 오는 첫 증강 라운드. cap 안에 없으면 -1.
static func next_draft_after(after: int, cap: int) -> int:
	for round_number: int in range(maxi(after, 0) + 1, cap + 1):
		if GameEnums.is_draft_round(round_number):
			return round_number
	return -1


## 현재 라운드를 가운데 고정한다. 판의 처음과 끝에서는 범위 밖 칸을 비운다.
static func entries(current: int, cap: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in CHIP_COUNT:
		var round_number := current + index - CURRENT_SLOT
		var available := round_number >= 1 and round_number <= cap
		result.append({
			"round": round_number,
			"available": available,
			"current": index == CURRENT_SLOT,
			"draft": available and is_draft_round(round_number),
			"super": available and is_super_round(round_number),
		})
	return result


## 증강 안내의 종류와 남은 라운드. kind: now / soon / later / none.
## pending_now: 지금 라운드가 증강 라운드이고 선택이 아직 끝나지 않았다.
static func caption_for(current: int, pending_now: bool, cap: int) -> Dictionary:
	if pending_now and is_draft_round(current):
		return {"kind": &"now", "rounds": 0}
	var next_round: int = next_draft_after(current, cap)
	if next_round == -1:
		return {"kind": &"none", "rounds": 0}
	var distance: int = next_round - current
	return {"kind": &"soon" if distance == 1 else &"later", "rounds": distance}


## 다음 라운드가 증강 라운드라서 라운드 시작 연출에 사전 예고를 붙여야 하는가.
static func warns_next_round(current: int, cap: int) -> bool:
	return current + 1 <= cap and is_draft_round(current + 1)


func _init() -> void:
	name = "AugmentTimeline"
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	custom_minimum_size = Vector2(CHIP_COUNT * CHIP_WIDTH + (CHIP_COUNT - 1) * CHIP_GAP + SIDE_MARGIN * 2.0, TRACK_HEIGHT)
	size = custom_minimum_size
	# Keep one extra chip for the outgoing edge during a slide.
	for index: int in CHIP_COUNT + 1:
		var number := Label.new()
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 24)
		number.size = Vector2(CHIP_WIDTH, CHIP_HEIGHT)
		number.pivot_offset = number.size * 0.5
		var tile := StyleBoxFlat.new()
		tile.set_corner_radius_all(int(CHIP_HEIGHT * 0.5))
		tile.shadow_color = Color(0.2, 0.12, 0.04, 0.25)
		tile.shadow_size = 3
		tile.shadow_offset = Vector2(0, 2)
		number.add_theme_stylebox_override("normal", tile)
		var tag := Label.new()
		tag.name = "PhaseTag"
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.add_theme_font_size_override("font_size", TAG_FONT_SIZE)
		tag.add_theme_color_override("font_color", Color.WHITE)
		var tag_box := StyleBoxFlat.new()
		tag_box.set_corner_radius_all(int(TAG_HEIGHT * 0.5))
		tag_box.content_margin_left = 4
		tag_box.content_margin_right = 4
		tag.add_theme_stylebox_override("normal", tag_box)
		tag.hide()
		number.add_child(tag)
		number.hide()
		add_child(number)
		_numbers.append(number)
	_spare = _numbers.pop_back()


## 화면을 현재 상태로 맞춘다 (바뀐 게 없으면 다시 그리지 않는다).
func refresh(current: int, pending_now: bool, cap: int, animate: bool = true) -> void:
	var key: String = "%d:%s:%d:%s:%s" % [current, str(pending_now), cap, L10n.current_lang, str(TempoUp.stage_rounds)]
	if key == _key:
		return
	_key = key
	rounds = entries(current, cap)
	if current != _current_round:
		var advances := animate and _current_round > 0 and current == _current_round + 1 and is_visible_in_tree()
		_reposition(advances)
		_current_round = current
	var caption: Dictionary = caption_for(current, pending_now, cap)
	caption_kind = caption["kind"]
	caption_rounds = int(caption["rounds"])

	for index: int in _numbers.size():
		var number := _numbers[index]
		var entry := rounds[index]
		var available: bool = entry["available"]
		number.visible = available  # 1라운드 앞·마지막 라운드 뒤의 빈 칸은 그리지 않는다
		number.text = "%dR" % int(entry["round"]) if available else ""
		var on_teal: bool = entry["current"]
		number.add_theme_color_override("font_color", COLOR_GOLD if entry["draft"] else (Color.WHITE if on_teal else COLOR_INK))
		number.add_theme_color_override("font_outline_color", COLOR_GOLD_OUTLINE)
		number.add_theme_constant_override("outline_size", 5 if entry["draft"] else 0)
		var phase_color: Color = MatchPhase.COLORS[MatchPhase.phase(int(entry["round"]))] if available else COLOR_EMPTY_EDGE
		var tile := number.get_theme_stylebox("normal") as StyleBoxFlat
		tile.bg_color = phase_color if entry["current"] else (COLOR_CHIP if available else COLOR_EMPTY)
		tile.border_color = phase_color.darkened(0.2) if entry["current"] else phase_color
		tile.set_border_width_all(3)
		_paint_tag(number.get_node("PhaseTag") as Label, int(entry["round"]) if available else 0)

	var notice: String
	match caption_kind:
		&"now":
			notice = L10n.t("이번 라운드 증강!")
		&"soon":
			notice = L10n.t("다음 라운드 증강!")
		&"later":
			notice = L10n.t("다음 증강까지 %d라운드") % caption_rounds
		_:
			notice = L10n.t("남은 증강 없음")
	var schedule: Array[String] = []
	for row: Array in MatchPhase.schedule():
		schedule.append("%s %s" % [row[0], L10n.t(str(row[1]))])
	tooltip_text = notice + "\n" + L10n.t("노란 숫자는 증강 라운드, 칸 테두리 색은 매치 단계(준비·개전·과열·광기·대붕괴)를 뜻합니다. 과열부터 고급 증강(법전 등), 광기부터 초증강도 증강 선택지에 합류합니다.") + "\n" + "\n".join(PackedStringArray(schedule))


## 단계가 바뀌는 라운드 칩 위 오른쪽의 미니 전환 태그. 칩 폭을 넘으면 마지막 단계 이름 하나로 줄인다 (툴팁에 동시 시작 표기).
func _paint_tag(tag: Label, round_number: int) -> void:
	var starts: Array[int] = MatchPhase.starts_at(round_number) if round_number > 1 else ([] as Array[int])
	if starts.is_empty():
		tag.hide()
		return
	var names: Array[String] = []
	for stage: int in starts:
		names.append(L10n.t(MatchPhase.NAMES[stage]))
	var font: Font = tag.get_theme_font("font")
	var text: String = "·".join(PackedStringArray(names))
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_FONT_SIZE).x + 8.0 > CHIP_WIDTH:
		text = names.back()
	var font_size: int = TAG_FONT_SIZE
	while font_size > 7 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0 > CHIP_WIDTH:
		font_size -= 1  # 긴 번역(オーバーヒート 등)은 글자를 줄여 칩 폭 안에 둔다
	tag.add_theme_font_size_override("font_size", font_size)
	tag.text = text
	var width: float = minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 8.0, CHIP_WIDTH)
	tag.size = Vector2(width, TAG_HEIGHT)
	tag.position = Vector2(CHIP_WIDTH - width + 2.0, -1.0)  # 확대된 현재 칸도 타임라인 위쪽에서 잘리지 않게
	(tag.get_theme_stylebox("normal") as StyleBoxFlat).bg_color = MatchPhase.COLORS[starts.back()]
	tag.show()


func _chip_position(index: int) -> Vector2:
	return Vector2(SIDE_MARGIN + index * (CHIP_WIDTH + CHIP_GAP), (size.y - CHIP_HEIGHT) * 0.5)


func _reposition(advances: bool) -> void:
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_spare.hide()
	if not advances:
		for index: int in CHIP_COUNT:
			_numbers[index].position = _chip_position(index)
			_numbers[index].scale = Vector2.ONE * (CURRENT_SCALE if index == CURRENT_SLOT else 1.0)
		return

	var leaving: Label = _numbers.pop_front()
	_numbers.append(_spare)
	_spare = leaving
	_spare.position = _chip_position(0)
	_spare.show()
	_slide = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_slide.tween_property(_spare, "position", _chip_position(-1), SLIDE_SECONDS)
	for index: int in CHIP_COUNT:
		_numbers[index].position = _chip_position(index + 1)
		_slide.tween_property(_numbers[index], "position", _chip_position(index), SLIDE_SECONDS)
		var target_scale := Vector2.ONE * (CURRENT_SCALE if index == CURRENT_SLOT else 1.0)
		_slide.tween_property(_numbers[index], "scale", target_scale, SLIDE_SECONDS)
	_slide.chain().tween_callback(_spare.hide)
