# File: res://scenes/hero_step_counter.gd
# Class: class_name HeroStepCounter
# Role: HANDOFF-091 누적·다단계 판정 도구 대형 칸수 카운터 (A안 — 우상단 플로팅 (876, 124) 188×106).
#       악어·탄산·리볼버·해적(치킨게임) · 블랙잭·야추(핸드 합계) · 윷·아이스크림(연쇄 재굴림) 8종이 굴리는 동안
#       지금 확보한 칸수를 큰 Bangers 숫자로 보여 준다. 진행 중(크림골드) / 0칸 실패(레드) / 확정·최대·한 번 더(황금) 3상태.
#       순수 표시: 엔진 결과(roll_resolved의 result)만 읽고 규칙·난수는 건드리지 않는다. 신규 비트맵 없음 (StyleBoxFlat + 기존 서체).
class_name HeroStepCounter
extends Control

const POSITION: Vector2 = Vector2(876, 124)
const SIZE: Vector2 = Vector2(188, 106)
const HEADER_HEIGHT: float = 24.0
## 이 카운터를 쓰는 도구 8종.
const TOOLS: Array[StringName] = [&"DICE_CROC", &"DICE_SODA", &"REVOLVER", &"DICE_PIRATE", &"DICE_BLACKJACK", &"DICE_YACHT", &"YUT", &"DICE_ICECREAM"]
## 재굴림으로 칸수가 이어 쌓이는 도구 (한 차례 안에서 합산).
## HANDOFF-092: 나머지 판정 도구는 결과 공개 때 한 번 팝인 (단발·확정형, 진행 점 없음). 29종 모두 기본 적용.
## 실기에서 어색한 도구는 여기에 한 줄로 넣어 뺀다 (그 도구는 예전 "N칸 전진" 글자로 돌아간다).
# 2026-12 실기 점검: 블랙잭·야추는 판 가운데 카드 매트가 자기 칸수를 보여 주는데, 카운터가 그 위(블랙잭 상태 글자·야추 고정 주사위 칸)를 가렸다.
# HANDOFF-095 (2026-12-10 안 A 확정): 홀덤(교환 창 z=80이 카운터 위·자체 족보 라벨 중복)·핀볼(핀볼대 우상단 모서리 겹침·구멍 숫자가 곧 칸수)·
# 기본 주사위(눈금이 곧 칸수: 매 턴 시선만 흩어진다)도 뺀다. 이 5종은 예전 자체 표기(주사위 위 "N칸 전진!"·족보+칸수·핀볼 캡션)로 돌아간다.
const HERO_COUNTER_EXCLUDED_TOOLS: Array[StringName] = [&"DICE_BLACKJACK", &"DICE_YACHT", &"HOLDEM", &"DICE_PINBALL", &"D6"]
## 대박 표시(금테 "대박! ★")로 보는 결과 표시
const JACKPOT_FLAGS: Array[String] = ["jackpot", "overload", "golden", "secret", "perfect", "bull", "world", "yakuman", "blackjack", "star", "gold_doll"]
## 합산 누적형 4종 (치킨게임): 멈출 때까지 하나의 총합. 나머지 "한 번 더!" 도구는 HANDOFF-093 선투척 스택(칩 큐)으로 보여 준다.
const SUM_TOOLS: Array[StringName] = [&"DICE_CROC", &"DICE_SODA", &"REVOLVER", &"DICE_PIRATE"]
const CHIP_HEIGHT: float = 17.0

enum Kind { PROGRESS, FAIL, GOLD }

const BG: Array[Color] = [Color("fff6d4"), Color("ffe3e8"), Color("fff1c2")]
const BORDER: Array[Color] = [Color("e89b1e"), Color("d92b4b"), Color("da9210")]
const HEADER_BG: Array[Color] = [Color("e89b1e"), Color("d92b4b"), Color("da9210")]
const NUMBER: Array[Color] = [Color("f2a516"), Color("d92b4b"), Color("f0b21b")]
const OUTLINE: Color = Color("3b2a1e")
const NUMBER_SIZE: int = 52
const UNIT_SIZE: int = 24

var kind: int = Kind.PROGRESS
var steps: int = 0
var header: String = ""
var unit: String = ""
var dots_total: int = 0
var dots_on: int = 0
var tool_id: StringName = &""
var player_id: int = -1
## HANDOFF-093 선투척 스택: 이번 차례에 쌓은 눈금 칩 (나온 순서)과 그 차례 표시 (player:turn).
## chip_index: 강조할 칩 (던지는 중에는 방금 쌓은 칩, 이동 중에는 지금 쓰는 칩, -1이면 없음). chips_used: 이미 쓴 칩 수 (흐리게).
var chips: Array[int] = []
var chip_index: int = -1
var chips_used: int = 0
var chain_key: String = ""
## 칩을 다 쓸 때까지 남아 이동을 따라가는 중인가 (투척이 끝난 스택).
var moving: bool = false
## 마지막으로 보여 준 결과가 끝난 결과(확정·실패)인가 — 곧 사라진다.
var _last_serial: int = -1
var settled: bool = false

var _face: Control
var _shake_tween: Tween
var _panel: Panel
var _style: StyleBoxFlat
var _header_panel: Panel
var _header_style: StyleBoxFlat
var _header_label: Label
var _row: HBoxContainer
var _number: Label
var _unit: Label
var _dots: Control
var _delta: Label
var _tween: Tween
var _delta_tween: Tween
var _fade_tween: Tween


func _init() -> void:
	name = "HeroStepCounter"
	position = POSITION
	size = SIZE
	custom_minimum_size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_face = Control.new()
	_face.name = "CounterFace"
	_face.size = SIZE
	_face.pivot_offset = SIZE*0.5
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_style = StyleBoxFlat.new()
	_style.set_corner_radius_all(16)
	_style.set_border_width_all(4)
	_style.shadow_color = Color(0.23, 0.14, 0.05, 0.28)
	_style.shadow_size = 5
	_style.shadow_offset = Vector2(0, 3)
	_panel = Panel.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.size = SIZE
	_panel.add_theme_stylebox_override("panel", _style)
	_face.add_child(_panel)
	_header_style = StyleBoxFlat.new()
	_header_style.corner_radius_top_left = 12
	_header_style.corner_radius_top_right = 12
	_header_style.border_width_bottom = 1
	_header_style.border_color = Color(OUTLINE,0.25)
	_header_panel = Panel.new()
	_header_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_panel.position = Vector2(4, 4)
	_header_panel.size = Vector2(SIZE.x - 8, HEADER_HEIGHT)
	_header_panel.add_theme_stylebox_override("panel", _header_style)
	_face.add_child(_header_panel)
	_header_label = _make_label(14, Color.WHITE)
	_header_label.add_theme_color_override("font_outline_color",OUTLINE)
	_header_label.add_theme_constant_override("outline_size",3)
	_header_label.position = _header_panel.position
	_header_label.size = _header_panel.size
	_header_label.clip_text = true
	_face.add_child(_header_label)
	_row = HBoxContainer.new()
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 14)
	_face.add_child(_row)
	_number = _make_label(NUMBER_SIZE, NUMBER[0])
	ResultTypography.apply(_number)
	_number.add_theme_color_override("font_outline_color", OUTLINE)
	_number.add_theme_constant_override("outline_size", 9)
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_row.add_child(_number)
	_unit = _make_label(UNIT_SIZE, OUTLINE)
	_unit.add_theme_constant_override("line_spacing", 0)
	_unit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_row.add_child(_unit)
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.position = Vector2(0, SIZE.y - 18)
	_dots.size = Vector2(SIZE.x, 12)
	_dots.draw.connect(_draw_dots)
	_face.add_child(_dots)
	_delta = _make_label(16, Color.WHITE)
	ResultTypography.apply(_delta,ResultTypography.NORMAL)
	_delta.add_theme_color_override("font_outline_color",OUTLINE)
	_delta.add_theme_constant_override("outline_size",4)
	_delta.size = Vector2(46, 24)
	_delta.visible = false
	_face.add_child(_delta)


func _make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


## 이 굴림 결과를 카운터 상태로 바꾼다 (순수 계산). previous: 같은 도구에서 직전에 보인 칸수, chips_before: 이번 차례에 앞서 쌓은 칩.
## 반환 {steps, kind, header, unit, dots_total, dots_on, delta, chips, chip_index, stacking}. 대상이 아니면 빈 사전.
## HANDOFF-093: "한 번 더!"(재굴림)·쌓인 칩이 있는 굴림은 합계가 아니라 이번 눈금 + 칩 큐 [4] [5] [2]로 보여 준다.
static func state_for(result: Dictionary, previous: int = 0, chips_before: Array = []) -> Dictionary:
	var id: StringName = StringName(result.get("tool_id", &""))
	if not shows(id):
		return {}
	var details: Dictionary = result.get("details", {})
	var value: int = int(result.get("steps", 0))
	var going: bool = bool(result.get("can_continue", false))
	var again: bool = bool(result.get("reroll", false))
	var out := {"steps": value, "kind": Kind.PROGRESS, "header": "현재 누적", "dots_total": 0, "dots_on": 0, "chips": [], "chip_index": -1, "stacking": false}
	var failed: bool = bool(result.get("ends_turn", false))
	var full: bool = bool(details.get("full", false))
	match id:
		&"DICE_CROC":
			out["dots_total"] = ToolCrocRoulette.MAX_PRESSES
			out["dots_on"] = int(details.get("presses", 0)) - (1 if bool(details.get("bitten", false)) else 0)
		&"DICE_SODA":
			out["dots_total"] = ToolSodaShake.MAX_SHAKES
			out["dots_on"] = int(details.get("shakes", 0)) - (1 if bool(details.get("burst", false)) else 0)
		&"REVOLVER":
			var pulls: int = ToolRussianRoulette.MAX_STEPS / ToolRussianRoulette.STEPS_PER_EMPTY
			out["dots_total"] = pulls
			out["dots_on"] = mini(pulls, int(details.get("accumulated", previous)) / ToolRussianRoulette.STEPS_PER_EMPTY)
			full = not failed and value >= ToolRussianRoulette.MAX_STEPS
		&"DICE_PIRATE":
			out["dots_total"] = ToolPirateRoulette.HOLES - 1
			out["dots_on"] = int(details.get("swords", 0)) - (1 if bool(details.get("popped", false)) else 0)
		&"DICE_BLACKJACK":
			failed = bool(details.get("bust", false))
			full = bool(details.get("blackjack", false))
			if going:
				out["header"] = "현재 칸수"
		&"DICE_YACHT":
			out["dots_total"] = ToolYacht.MAX_REROLLS
			out["dots_on"] = int(details.get("rerolls_left", 0))
			if going:
				value = int(details.get("preview_steps", value))
				out["header"] = "현재 예상"
	out["dots_on"] = maxi(int(out["dots_on"]), 0)
	# HANDOFF-093 선투척 스택: 한 번 더!로 쌓는 중이거나, 앞서 쌓은 칩이 있는 굴림 (투척 끝·보너스 실패)
	var kept: int = int(details.get("stack_kept", 0))
	if not going and not SUM_TOOLS.has(id) and (again or kept > 0 or not chips_before.is_empty()):
		var queue: Array = chips_before.duplicate()
		out["stacking"] = true
		out["dots_total"] = 0
		if kept > 0 or failed:
			out["kind"] = Kind.FAIL
			out["header"] = "0칸 · 투척 종료"
			out["steps"] = 0
			out["delta"] = 0
			out["chip_index"] = -1
		else:
			queue.append(value)
			out["kind"] = Kind.GOLD if again else Kind.PROGRESS
			out["header"] = "한 번 더! ★" if again and bool(details.get("stack_more", true)) else "이동 확정!"
			if id == &"DICE_BLACKJACK" and bool(details.get("blackjack", false)):
				out["header"] = "BLACKJACK ★"
			out["steps"] = value
			out["delta"] = 0
			out["chip_index"] = queue.size() - 1
		out["chips"] = queue
		out["unit"] = "칸!" if out["kind"] == Kind.FAIL else ("칸 ★" if out["kind"] == Kind.GOLD else "칸")
		return out
	var single: bool = not TOOLS.has(id)
	if single:
		if going and details.has("preview_steps"):
			value = int(details.get("preview_steps", value))  # 홀덤 교환 전: 지금 족보 칸수
			out["header"] = "현재 칸수"
		failed = not going and (failed or value <= 0)
		full = is_jackpot(id, details, value)
	if failed:
		out["kind"] = Kind.FAIL
		out["header"] = "실패! 턴 종료"
		# 사라진 칸수: 직전에 보인 누적 (윷의 lost는 날아간 눈금 개수라 칸수가 아니다)
		out["delta"] = -maxi(previous, int(details.get("lost", 0)))
		value = 0
	elif going:
		out["delta"] = value - previous
	else:
		out["kind"] = Kind.GOLD if (full or again) else Kind.PROGRESS
		out["header"] = "한 번 더! ★" if again else (("대박! ★" if single else "최대 누적 ★") if full else "이동 확정!")
		out["delta"] = 0
	if id == &"DICE_BLACKJACK" and full and not failed:
		out["header"] = "BLACKJACK ★"
	out["steps"] = value
	out["unit"] = "칸!" if out["kind"] == Kind.FAIL else ("칸 ★" if out["kind"] == Kind.GOLD else "칸")
	return out


## 이 도구 결과를 카운터에 띄우는가 (29종 기본, 제외 목록만 뺀다). 알 수 없는 도구는 띄우지 않는다.
static func shows(tool_id: StringName) -> bool:
	return (TOOLS.has(tool_id) or SINGLE_TOOLS.has(tool_id)) and not HERO_COUNTER_EXCLUDED_TOOLS.has(tool_id)


const SINGLE_TOOLS: Array[StringName] = [&"D6", &"CHINCHIRO", &"LIFE_ROULETTE", &"SLOT_777", &"DICE_STOCK", &"DICE_DARTS", &"DICE_OMIKUJI", &"DICE_COOKIE", &"DICE_CAPSULE", &"HOLDEM", &"DICE_HWATU", &"DICE_MAHJONG", &"DICE_TAROT", &"DICE_PINBALL", &"DICE_SCRATCH", &"DICE_FUKUBIKI", &"DICE_KARAOKE", &"DICE_PUNCH", &"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING"]


## 단발 도구의 대박(재굴림 아님): 표시 사전 + 주식 상한가·슬롯 777·핀볼 ★10·홀덤 스트레이트 플러시.
static func is_jackpot(tool_id: StringName, details: Dictionary, value: int) -> bool:
	for key: String in JACKPOT_FLAGS:
		if bool(details.get(key, false)):
			return true
	match tool_id:
		&"DICE_STOCK": return StringName(details.get("event", &"")) == ToolStockChart.EVENT_LIMIT_UP
		&"DICE_PINBALL": return int(details.get("value", 0)) == 10
		&"HOLDEM": return StringName(details.get("hand", &"")) == &"straight_flush"
		&"SLOT_777": return value >= 20
	return false


## 굴림 결과 하나를 보여 준다. pace: 연출 배속(1 = 보통, 클수록 느림). animate: 헤드리스·즉시 모드는 false.
## serial: 굴림 하나의 번호 (같은 굴림을 결과 글자 순간과 _reveal_roll에서 두 번 불러도 한 번만 센다). -1이면 매번 새 굴림.
func present(result: Dictionary, roller: int, key: String, pace: float = 1.0, animate: bool = true, serial: int = -1) -> void:
	var id: StringName = StringName(result.get("tool_id", &""))
	if not shows(id):
		hide_now()
		return
	if serial >= 0 and serial == _last_serial:
		return  # 결과 글자가 뜰 때 이미 띄웠다 (_reveal_roll에서 같은 굴림으로 다시 부름)
	_last_serial = serial
	var same: bool = visible and id == tool_id and roller == player_id and not settled
	var previous: int = steps if same else 0
	var chips_before: Array = chips.duplicate() if (chain_key == key and roller == player_id and not moving) else []
	var info: Dictionary = state_for(result, previous, chips_before)
	tool_id = id
	player_id = roller
	_kill(_fade_tween)
	chips.assign(info.get("chips", []))
	chip_index = int(info.get("chip_index", -1))
	chips_used = 0
	var stacking: bool = bool(info.get("stacking", false))
	chain_key = key if stacking else ""
	moving = false
	var was_settled: bool = settled
	_stop_motion()
	kind = int(info["kind"])
	steps = int(info["steps"])
	header = str(info["header"])
	unit = str(info["unit"])
	dots_total = int(info["dots_total"])
	dots_on = int(info["dots_on"])
	# 한 번 더!로 쌓는 중이거나 칩이 2개 이상 쌓인 스택은 남는다 (이동은 begin_moves / use_chip이 따라간다).
	var stacking_more: bool = stacking and bool(result.get("reroll", false)) and bool((result.get("details", {}) as Dictionary).get("stack_more", true))
	# 보너스 굴림이 실패했으면 지킨 칩이 하나뿐이어도 남겨 "이동 1/1"로 이어 준다 (실패했는데 왜 움직이는지 보이게).
	var kept: int = int((result.get("details", {}) as Dictionary).get("stack_kept", 0))
	settled = not bool(result.get("can_continue", false)) and not stacking_more and chips.size() < (1 if kept > 0 else 2)
	_paint()
	_kill(_fade_tween)
	modulate.a = 1.0
	var popping: bool = not visible
	visible = true
	if not animate:
		return
	var delta: int = int(info.get("delta", 0))
	if popping:
		_tween = create_tween()
		_face.scale = Vector2.ONE*0.7
		_tween.tween_property(_face,"scale",Vector2.ONE,0.14*pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif kind != Kind.FAIL and (delta != 0 or kind == Kind.GOLD or (settled and not was_settled)):
		_tween = create_tween()
		_tween.tween_property(_face,"scale",Vector2.ONE*1.24,0.07*pace).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_face,"scale",Vector2.ONE,0.11*pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if kind == Kind.FAIL:
		_shake_tween = create_tween()
		for i: int in 4:
			_shake_tween.tween_property(_face,"position",Vector2(8.0 if i%2 == 0 else -8.0,0),0.044*pace)
		_shake_tween.tween_property(_face,"position",Vector2.ZERO,0.044*pace)
	if delta != 0:
		_pop_delta(delta,pace)



## 칩 큐 모드인가 (선투척 스택이 2개 이상 쌓였다).
func chip_mode() -> bool:
	return visible and chips.size() >= 2


## 투척이 끝난 스택: hold초 뒤 첫 칩부터 "이동 1/N"으로 바꿔 이동을 따라간다. queue: 엔진의 실제 이동 대기열 (보너스가 붙은 눈금, 개수가 같을 때만 쓴다).
func begin_moves(queue: Array, hold: float, pace: float = 1.0) -> void:
	if chips.is_empty() or moving:
		return
	if queue.size() == chips.size():
		chips.assign(queue)
	moving = true
	_kill(_fade_tween)
	if hold <= 0.0:
		_show_chip(0)
		return
	_fade_tween = create_tween()
	_fade_tween.tween_interval(hold * pace)
	_fade_tween.tween_callback(_show_chip.bind(0))


## 방금 쌓은 칩을 버린다 (도박사 과열로 무효가 된 보너스 굴림). 앞서 쌓은 칩은 남긴다.
func drop_last_chip() -> void:
	if moving or chips.size() < 2:
		return
	chips.pop_back()
	chip_index = -1
	_paint()


## 칩 하나로 이동이 끝났다: 다음 칩을 강조하고, 다 썼으면 잠깐 뒤 사라진다.
func use_chip(hold: float, pace: float = 1.0) -> void:
	if not moving or chips.is_empty() or not visible:
		return
	_kill(_fade_tween)
	chips_used = mini(chips_used + 1, chips.size())
	if chips_used >= chips.size():
		chip_index = -1
		header = "이동 완료!"
		settled = true
		_paint()
		if hold <= 0.0:
			hide_now()
		else:
			fade_after(hold, pace)
		return
	_show_chip(chips_used)


## 그림자 분신술: 지금 칩을 first + rest 두 개로 나눈다.
func split_chip(first: int, rest: int) -> void:
	if not moving or chips_used >= chips.size():
		return
	chips[chips_used] = first
	chips.insert(chips_used + 1, rest)
	_show_chip(chips_used)


func _show_chip(index: int) -> void:
	_stop_motion()
	chips_used = index
	chip_index = index
	steps = chips[index]
	kind = Kind.PROGRESS
	header = L10n.t("이동 %d/%d") % [index + 1, chips.size()]
	unit = "칸"
	modulate.a = 1.0
	_paint()


## 끝난 결과(확정·실패)는 잠깐 보인 뒤 사라진다.
func fade_after(hold: float, pace: float = 1.0) -> void:
	_kill(_fade_tween)
	_fade_tween = create_tween()
	_fade_tween.tween_interval(hold * pace)
	_fade_tween.tween_property(self, "modulate:a", 0.0, 0.18 * pace)
	_fade_tween.tween_callback(hide_now)


func hide_now() -> void:
	_stop_motion()
	_kill(_fade_tween)
	visible = false
	settled = true
	scale = Vector2.ONE
	modulate.a = 1.0
	_delta.visible = false


## 차례가 바뀌는 등 다시 시작: 연쇄 합계까지 지운다.
func reset() -> void:
	hide_now()
	_last_serial = -1
	chips.clear()
	chip_index = -1
	chips_used = 0
	moving = false
	chain_key = ""
	tool_id = &""
	player_id = -1
	steps = 0


## Stop every visual clock and restore the face, never the layout anchor.
func _stop_motion() -> void:
	_kill(_tween)
	_kill(_shake_tween)
	_kill(_delta_tween)
	_tween = null
	_shake_tween = null
	_delta_tween = null
	scale = Vector2.ONE
	_face.position = Vector2.ZERO
	_face.scale = Vector2.ONE
	_delta.visible = false
	_delta.modulate.a = 1.0

func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _paint() -> void:
	_style.bg_color = BG[kind]
	_style.border_color = BORDER[kind]
	_header_style.bg_color = HEADER_BG[kind]
	_header_label.text = L10n.t(header)
	var head_size: int = 14
	var head_font: Font = _header_label.get_theme_font("font")
	while head_size > 10 and head_font.get_string_size(_header_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head_size).x > _header_panel.size.x - 10:
		head_size -= 1
	_header_label.add_theme_font_size_override("font_size", head_size)
	_number.text = str(steps)
	_number.add_theme_color_override("font_color", NUMBER[kind])
	_unit.text = L10n.t(unit)
	if _unit.text.begins_with("tile") and steps != 1:
		_unit.text = "tiles" + _unit.text.substr(4)  # 영어 복수형 (5 tiles / 1 tile)
	# 숫자 + 단위를 가운데에 한 줄로 놓는다 (넓으면 함께 줄인다).
	var top: float = 4.0 + HEADER_HEIGHT
	var bottom: float = SIZE.y - (18.0 if dots_total > 0 else (CHIP_HEIGHT + 7.0 if not chips.is_empty() else 6.0))
	var number_size: int = NUMBER_SIZE if chips.is_empty() else 40  # 칩 줄이 있으면 숫자 줄을 낮춘다
	var unit_size: int = UNIT_SIZE if chips.is_empty() else 20
	while true:
		_number.add_theme_font_size_override("font_size", number_size)
		_unit.add_theme_font_size_override("font_size", unit_size)
		var width: float = _number.get_minimum_size().x + _unit.get_minimum_size().x + 14.0
		if width <= SIZE.x - 18.0 or number_size <= 34:
			break
		number_size -= 2
		unit_size = maxi(16, unit_size - 1)
	_row.position = Vector2(6.0, top - 2.0)
	_row.size = Vector2(SIZE.x - 12.0, bottom - top + 2.0)
	_dots.visible = dots_total > 0 or not chips.is_empty()
	_dots.position = Vector2(0, SIZE.y - (CHIP_HEIGHT + 6.0 if not chips.is_empty() else 18.0))
	_dots.size = Vector2(SIZE.x, CHIP_HEIGHT if not chips.is_empty() else 12.0)
	_dots.queue_redraw()


func _draw_dots() -> void:
	if not chips.is_empty():
		_draw_chips()
		return
	if dots_total <= 0:
		return
	var gap: float = 14.0 if dots_total <= 5 else 11.0
	var radius: float = 4.5 if dots_total <= 5 else 3.8
	var start_x: float = SIZE.x * 0.5 - gap * (dots_total - 1) * 0.5
	for i: int in dots_total:
		var lit: bool = i < dots_on
		var center := Vector2(start_x + gap * i, 6.0)
		_dots.draw_circle(center,radius+0.8,Color(OUTLINE,0.55))
		_dots.draw_circle(center, radius, (BORDER[kind] if lit else Color(0.75, 0.72, 0.66)))
		if lit:
			_dots.draw_circle(center, radius * 0.45, Color(1, 1, 1, 0.55))


## 칩 큐 [4] [5] [2]: 강조 칩은 진한 테두리·흰 바탕, 쓴 칩은 흐리게.
func _draw_chips() -> void:
	var font: Font = _header_label.get_theme_font("font")
	var font_size: int = 13
	var widths: Array[float] = []
	var total: float = 0.0
	for value: int in chips:
		var w: float = maxf(font.get_string_size(str(value), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 12.0, 22.0)
		widths.append(w)
		total += w
	var gap: float = 5.0
	total += gap * (chips.size() - 1)
	var x: float = (SIZE.x - total) * 0.5
	for i: int in chips.size():
		var rect := Rect2(x, 0.0, widths[i], CHIP_HEIGHT)
		var used: bool = moving and i < chips_used
		var lit: bool = i == chip_index
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(6)
		box.bg_color = Color.WHITE if lit else (Color(0.86, 0.83, 0.78) if used else Color("fff1c2"))
		box.set_border_width_all(2 if lit else 1)
		box.border_color = BORDER[kind] if lit else (Color(0.7, 0.66, 0.6) if used else Color("da9210"))
		_dots.draw_style_box(box, rect)
		var text_w: float = font.get_string_size(str(chips[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_dots.draw_string(font, Vector2(x + (widths[i] - text_w) * 0.5, CHIP_HEIGHT * 0.5 + font_size * 0.36), str(chips[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.55, 0.5, 0.45) if used else OUTLINE)
		x += widths[i] + gap


func _pop_delta(delta: int, pace: float) -> void:
	_kill(_delta_tween)
	_delta.text = ("+%d" % delta) if delta > 0 else str(delta)
	var badge := StyleBoxFlat.new()
	badge.set_corner_radius_all(11)
	badge.bg_color = Color("2f9e60") if delta > 0 else Color("d92b4b")
	badge.set_border_width_all(2)
	badge.border_color = Color.WHITE
	_delta.add_theme_stylebox_override("normal", badge)
	_delta.position = Vector2(SIZE.x - 40, -12)
	_delta.modulate.a = 1.0
	_delta.visible = true
	_delta_tween = create_tween()
	_delta_tween.tween_property(_delta, "position:y", -30.0, 0.45 * pace).set_ease(Tween.EASE_OUT)
	_delta_tween.parallel().tween_property(_delta, "modulate:a", 0.0, 0.30 * pace).set_delay(0.15 * pace)
	_delta_tween.tween_callback(_hide_delta)

func _hide_delta() -> void:
	_delta.visible = false
