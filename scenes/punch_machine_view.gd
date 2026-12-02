## 오락실 펀치 머신 (DICE_PUNCH, 1.4.0 M6 · V1_4 9.7) 결과 연출 — 임시 2D 무대 (정식 3D L급 모델은 아트 AI 담당, HANDOFF-045 K4).
## 다른 도구 보기와 같은 계약: begin(result) → apply_time(t) → settled. 시각 t만으로 모습이 정해진다 (난수·Timer 없음).
## 0.25초 펀치 → 펀치백이 뒤로 75° 훅 접힘(반동) → 0.55초 LED 카운트업 → 950점 이상이면 스파크·경고등 점멸.
class_name PunchMachineView
extends Control

const SIZE := Vector2(420, 300)
const HIT_AT := 0.25
const COUNT_TIME := 0.55
const SETTLE_AT := HIT_AT + COUNT_TIME + 0.05
const TOTAL := 1.55
const INK := Color("1b1b2f")

var settled := false
var total_time := TOTAL
var _score := 0
var _steps := 0
var _overload := false
var _power := 0.6
var _t := 0.0


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func caption(details: Dictionary, steps: int) -> String:
	if bool(details.get("overload", false)):
		return L10n.tf("★%03d점! 기계 과부하 %d칸!", [int(details.get("score", 0)), steps])
	return L10n.tf("%03d점 → %d칸", [int(details.get("score", 0)), steps])


## 효과음 시각 [시각, 소리, dB].
static func sound_cues(result: Dictionary) -> Array:
	var cues: Array = [[HIT_AT, &"slam", -2.0]]
	if bool(result.get("details", {}).get("overload", false)):
		cues.append([SETTLE_AT, &"hero_impact", -3.0])
	else:
		cues.append([SETTLE_AT, &"good", -6.0])
	return cues


## power: 파워 게이지 세기 (0~1, 반동 연출에만 쓴다 · 점수와 무관).
func begin(result: Dictionary, power: float = 0.6) -> void:
	var details: Dictionary = result.get("details", {})
	_score = int(details.get("score", 0))
	_overload = bool(details.get("overload", false))
	_steps = int(result.get("steps", 0))
	_power = clampf(power, 0.0, 1.0)
	settled = false
	apply_time(0.0)


func apply_time(t: float) -> void:
	_t = t
	settled = t >= SETTLE_AT
	queue_redraw()


func shown_score() -> int:
	return int(round(_score * clampf((_t - HIT_AT) / COUNT_TIME, 0.0, 1.0)))


func _draw() -> void:
	var cabinet := Rect2(Vector2(70, 30), Vector2(170, 250))
	draw_rect(cabinet, Color("e03131"))
	draw_rect(cabinet, INK, false, 5.0)
	draw_rect(Rect2(cabinet.position + Vector2(0, 220), Vector2(cabinet.size.x, 30)), Color("495057"))
	# LED 3자리
	var led := Rect2(cabinet.position + Vector2(14, 16), Vector2(cabinet.size.x - 28, 64))
	draw_rect(led, Color("101010"))
	draw_rect(led, INK, false, 3.0)
	var font: Font = ThemeDB.fallback_font
	var blink := _overload and _t >= SETTLE_AT and int(_t * 10.0) % 2 == 0
	var digits := "%03d" % shown_score()
	draw_string(font, led.position + Vector2(10, 52), digits, HORIZONTAL_ALIGNMENT_CENTER, led.size.x - 20, 48, Color("ffd43b") if blink else Color("ff6b35"))
	# 경고등
	var lamp_on := _overload and _t >= SETTLE_AT and int(_t * 8.0) % 2 == 0
	for i: int in 2:
		draw_circle(cabinet.position + Vector2(40 + i * 90, 110), 14.0, Color("ff2d2d") if lamp_on else Color("5c1a1a"))
	# 펀치백: 팔에 매달려 있다가 맞는 순간 뒤로 75° 접혔다 돌아온다
	var pivot := Vector2(cabinet.end.x + 70, 70)
	draw_line(Vector2(cabinet.end.x, 70), pivot, INK, 8.0)
	var swing := 0.0
	if _t >= HIT_AT:
		var k := _t - HIT_AT
		swing = deg_to_rad(75.0) * (0.6 + 0.4 * _power) * exp(-k * 3.2) * cos(k * 9.0)
	var bag_dir := Vector2(sin(swing), cos(swing))
	var bag_center := pivot + bag_dir * 70.0
	draw_line(pivot, pivot + bag_dir * 20.0, INK, 5.0)
	draw_set_transform(bag_center, -swing, Vector2.ONE)
	draw_rect(Rect2(Vector2(-34, -48), Vector2(68, 96)), Color("ff922b"))
	draw_rect(Rect2(Vector2(-34, -48), Vector2(68, 96)), INK, false, 4.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# 주먹: 맞기 전 다가오고 맞은 뒤 물러난다
	var reach := smoothstep(0.0, HIT_AT, _t) * (1.0 - smoothstep(HIT_AT + 0.1, HIT_AT + 0.4, _t))
	var fist := Vector2(lerpf(size.x + 40, bag_center.x + 46, reach), bag_center.y + 6)
	draw_circle(fist, 26.0, Color("fcc419"))
	draw_arc(fist, 26.0, 0.0, TAU, 24, INK, 4.0, true)
	if _t >= HIT_AT and _t < HIT_AT + 0.18:
		var burst := (_t - HIT_AT) / 0.18
		draw_arc(bag_center, 40.0 + 60.0 * burst, 0.0, TAU, 28, Color(1, 1, 1, 1.0 - burst), 6.0, true)
	if _overload and _t >= SETTLE_AT:  # 과부하 스파크
		for i: int in 8:
			var a := i * TAU / 8.0 + _t * 3.0
			var from := led.get_center() + Vector2(cos(a), sin(a)) * 50.0
			draw_line(from, from + Vector2(cos(a), sin(a)) * 26.0, Color("74c0fc"), 4.0)
