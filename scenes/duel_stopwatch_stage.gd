## 일기토 : 5초의 심판 (ACT_09G, 1.4.0 M6 · V1_4 9.7 · 10.8 L1~L2) 결투장 무대.
## 가운데 대형 디지털 스톱워치: 0.00초부터 돌다가 2.00초에 ?.??로 가려진다. 각자 [멈춰!]·Space로 멈추고(9.99초 자동 정지),
## 엔진이 둘 다 받으면 두 기록을 동시에 공개한다. 이 무대는 보여 주기만 하고 판정은 DuelRules가 한다.
class_name DuelStopwatchStage
extends Control

const FONT: Font = preload("res://assets/fonts/game_ui_font.tres")
const GOLD := Color("ffd43b")
const LCD := Color("8ce99a")
const INK := Color("12161c")
var arena: DuelArena
var clock := -1.0
var stopped: Dictionary = {}  ## seat -> 멈춘 값(1/100초)
var result: Dictionary = {}
var body_art: Texture2D
var _blind_sound := false
var _active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_art = TextureCache.fetch("res://assets/ui/trickcal/duel/stopwatch/body.png")


func start() -> void:
	clock = 0.0
	_blind_sound = false
	_active = true
	stopped.clear()
	result = {}
	queue_redraw()


func sync_clock(at: float) -> void:
	if _active and at * 100.0 >= DuelRules.STOPWATCH_BLIND and not _blind_sound and result.is_empty():
		_blind_sound = true
		Sfx.play(&"stopwatch_hide", -13.0)
	clock = at
	queue_redraw()


func stop(seat: int, value: int) -> void:
	stopped[seat] = value
	Sfx.play(&"toy_click", -4.0)
	queue_redraw()


func show_result(data: Dictionary) -> void:
	_active = false
	result = data.duplicate(true)
	queue_redraw()


func cancel() -> void:
	_active = false
	clock = -1.0
	stopped.clear()
	result = {}


## 화면에 보이는 숫자: 2.00초까지만 보이고 그 뒤로는 ?.??
static func shown_text(clock_seconds: float) -> String:
	var value := clampi(int(clock_seconds * 100.0), 0, DuelRules.STOPWATCH_MAX)
	return DuelRules.stopwatch_text(value).trim_suffix("초") if value < DuelRules.STOPWATCH_BLIND else "?.??"


func _text(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string_outline(FONT, center - Vector2(width * 0.5, -font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color.BLACK)
	draw_string(FONT, center - Vector2(width * 0.5, -font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw() -> void:
	if arena == null:
		return
	var center := size * 0.5
	# Keep all text and the painted shell in a single aspect-preserving design space.
	var fit := minf(size.x / 800.0, size.y / 400.0)
	draw_set_transform(center, 0, Vector2.ONE * fit)
	center = Vector2.ZERO
	var body := Rect2(-245, -145, 490, 300)
	if body_art != null:
		draw_texture_rect_region(body_art, body, PaintedFx.region(body_art))
	var screen := Rect2(-174, -31, 348, 106)
	if not result.is_empty():
		var picks: Dictionary = result.get("picks", {})
		for index: int in 2:
			var seat: int = arena.challenger if index == 0 else arena.defender
			var value: int = int(picks.get(seat, -1))
			var at := Vector2(screen.position.x + screen.size.x * (0.27 + 0.46 * index), screen.get_center().y)
			var winner: bool = int(result.get("winner", -1)) == seat
			_text(DuelRules.stopwatch_text(value), at, 36, GOLD if winner else Color("ced4da"))
			_text(L10n.tf("오차 %.2f초", [absf(value - DuelRules.STOPWATCH_TARGET) / 100.0]) if value >= 0 else "", at + Vector2(0, 29), 14, Color.WHITE)
			_text(arena._seat_name(seat), at - Vector2(0, 32), 15, Color.WHITE)
		return
	var shown := shown_text(maxf(clock, 0.0))
	_text(shown, screen.get_center(), 92, LCD if shown != "?.??" else Color("ffa94d"))
	_text(L10n.t("목표 5.00초"), Vector2(center.x, body.end.y + 26), 20, GOLD)
	for index: int in 2:
		var seat: int = arena.challenger if index == 0 else arena.defender
		var at := Vector2(center.x + (index * 2 - 1) * 300, center.y)
		_text(arena._seat_name(seat), at - Vector2(0, 30), 18, Color.WHITE)
		_text(L10n.t("멈춤!") if stopped.has(seat) else "…", at + Vector2(0, 10), 26, GOLD if stopped.has(seat) else Color("868e96"))
