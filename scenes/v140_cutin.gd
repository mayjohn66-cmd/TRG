## 1.4.0 생떼 카드·초증강 전용 컷인 (V1_4 9.4 · 9.5). 화면 한가운데에 짧게 (0.9~1.3초) 떴다 사라진다. 그림 파일 없이 도형·글자로 그린다.
## 결정론적: 보이는 모습은 시각 t만으로 정해진다 (seek). play()는 스스로 시계를 돌리고 다 끝나면 complete가 된다.
## kind: mimic(변신!) · rollback(서버 롤백) · shadow(그림자 분신술) · planned(계획대로) · reverse(역주행 표지판) · shared(전원 공용 손패) · snap(핑거 스냅)
class_name V140Cutin
extends Control

const DURATIONS: Dictionary = {&"mimic": 1.05, &"rollback": 1.05, &"shadow": 0.95, &"planned": 1.25, &"reverse": 0.95, &"shared": 1.15, &"snap": 1.15}
const TITLES: Dictionary = {&"mimic": "변신!", &"rollback": "롤백 중…", &"shadow": "그림자 분신술!", &"planned": "계획대로…", &"reverse": "띠용!", &"shared": "공용 손패!", &"snap": "딱!"}
const INK := Color("1b1420")
const FONT: Font = preload("res://assets/fonts/game_ui_font.tres")

var kind: StringName = &"mimic"
## 부가 글 (따라 한 카드 이름 등)
var caption: String = ""
var elapsed := 0.0
var duration := 1.0
var complete := false
var _audio := PresentationAudio.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 85


static func sound_cues(effect: StringName) -> Array[Dictionary]:
	var cues: Array[Dictionary] = []
	match effect:
		&"mimic":
			cues.append(PresentationAudio.cue(0.05, &"card_pick", -6.0))
			cues.append(PresentationAudio.cue(0.35, &"warp", -6.0))
		&"rollback":
			cues.append(PresentationAudio.cue(0.05, &"toy_click", -8.0))
			cues.append(PresentationAudio.cue(0.55, &"warp", -5.0))
		&"shadow":
			cues.append(PresentationAudio.cue(0.08, &"slam", -9.0))
			cues.append(PresentationAudio.cue(0.22, &"slam", -9.0))
		&"planned":
			cues.append(PresentationAudio.cue(0.15, &"good", -6.0))
			for k: int in 3:
				cues.append(PresentationAudio.cue(0.70 + 0.10 * k, &"card_pick", -8.0))
		&"reverse":
			cues.append(PresentationAudio.cue(0.10, &"hop", -4.0))
			cues.append(PresentationAudio.cue(0.40, &"toy_click", -6.0))
		&"shared":
			cues.append(PresentationAudio.cue(0.10, &"card_throw", -6.0))
			cues.append(PresentationAudio.cue(0.60, &"ticket_join", -5.0))
		&"snap":
			cues.append(PresentationAudio.cue(0.18, &"slam", -3.0))
	return cues


func play(effect: StringName, text: String = "", pace: float = 1.0) -> void:
	kind = effect
	caption = text
	duration = float(DURATIONS.get(effect, 1.0)) * maxf(pace, 0.1)
	elapsed = 0.0
	complete = false
	_audio.start(self, sound_cues(effect))
	set_process(true)
	queue_redraw()


func seek(t: float) -> void:
	elapsed = t
	queue_redraw()


func _process(delta: float) -> void:
	elapsed += delta
	_audio.advance(elapsed / maxf(duration / float(DURATIONS.get(kind, 1.0)), 0.01))
	if elapsed >= duration:
		cancel()
	else:
		queue_redraw()


func cancel() -> void:
	_audio.cancel()
	complete = true
	hide()
	set_process(false)


func _exit_tree() -> void:
	_audio.cancel()


## 0~1 진행도 (페이스와 무관한 연출 시각).
func progress() -> float:
	return clampf(elapsed / maxf(duration, 0.01), 0.0, 1.0)


func _draw() -> void:
	if complete:
		return
	var p := progress()
	var fade := smoothstep(0.0, 0.08, p) * (1.0 - smoothstep(0.85, 1.0, p))
	var center := size * 0.5
	var unit := minf(size.x / 1366.0, size.y / 768.0)
	# 띠: 화면을 가로지르는 색 띠 (카드 종류 색)
	var band_color: Color = {&"mimic": Color("f783ac"), &"rollback": Color("15aabf"), &"shadow": Color("495057"), &"planned": Color("212529"),
		&"reverse": Color("845ef7"), &"shared": Color("f59f00"), &"snap": Color("7048e8")}.get(kind, Color.GRAY)
	if kind == &"planned":
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55 * fade * (1.0 - smoothstep(0.12, 0.3, p) * 0.5)))
	if kind == &"snap":
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.85 * (smoothstep(0.15, 0.2, p) - smoothstep(0.2, 0.45, p))))
	var band_h := 190.0 * unit
	draw_rect(Rect2(0, center.y - band_h * 0.5, size.x, band_h), Color(band_color, 0.82 * fade))
	draw_rect(Rect2(0, center.y - band_h * 0.5, size.x, 6 * unit), Color(1, 1, 1, 0.6 * fade))
	draw_rect(Rect2(0, center.y + band_h * 0.5 - 6 * unit, size.x, 6 * unit), Color(1, 1, 1, 0.6 * fade))
	var emblem := center + Vector2(-260, 0) * unit
	match kind:
		&"mimic": _draw_mimic(emblem, p, fade, unit)
		&"rollback": _draw_rollback(emblem, p, fade, unit)
		&"shadow": _draw_shadow(emblem, p, fade, unit)
		&"planned": _draw_planned(emblem, p, fade, unit)
		&"reverse": _draw_reverse(emblem, p, fade, unit)
		&"shared": _draw_shared(center, p, fade, unit)
		&"snap": _draw_snap(emblem, p, fade, unit)
	# 제목 (도장처럼 살짝 커졌다 자리 잡는다)
	var pop := 1.0 + 0.25 * (1.0 - smoothstep(0.05, 0.25, p))
	var title: String = L10n.t(str(TITLES.get(kind, "")))
	var px := int(64 * unit * pop)
	var title_pos := center + Vector2(-40, 18) * unit
	draw_string_outline(FONT, title_pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, int(14 * unit), Color(INK, fade))
	draw_string(FONT, title_pos, title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, fade))
	if caption != "":
		var sub_pos := center + Vector2(-36, 66) * unit
		draw_string_outline(FONT, sub_pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * unit), int(8 * unit), Color(INK, fade))
		draw_string(FONT, sub_pos, caption, HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * unit), Color("fff3bf", fade))


func _card(at: Vector2, w: float, rotation: float, fill: Color, alpha: float) -> void:
	var h := w * 1.4
	var points := PackedVector2Array()
	for corner: Vector2 in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]:
		points.append(at + (corner * 0.5).rotated(rotation))
	draw_colored_polygon(points, Color(fill, alpha))
	points.append(points[0])
	draw_polyline(points, Color(INK, alpha), 3.0, true)


## 변신!: 카드가 분홍 젤리로 물컹 변하며 점 눈 (· ‿ ·)
func _draw_mimic(at: Vector2, p: float, alpha: float, unit: float) -> void:
	var morph := smoothstep(0.2, 0.55, p)
	_card(at, 90 * unit, 0.0, Color("fff9db"), alpha * (1.0 - morph))
	var wobble := 1.0 + 0.12 * sin(p * 28.0) * (1.0 - smoothstep(0.55, 0.9, p))
	var blob := PackedVector2Array()
	for k: int in 28:
		var a := k * TAU / 28.0
		var r := 70.0 * unit * morph * (1.0 + 0.08 * sin(a * 5.0 + p * 20.0))
		blob.append(at + Vector2(cos(a) * r * wobble, sin(a) * r / wobble))
	if morph > 0.05:
		draw_colored_polygon(blob, Color("f783ac", alpha))
		for side: int in [-1, 1]:
			draw_circle(at + Vector2(side * 22, -8) * unit, 5 * unit, Color(INK, alpha))
		draw_arc(at + Vector2(0, 6) * unit, 14 * unit, 0.3, PI - 0.3, 12, Color(INK, alpha), 3.0)
	draw_arc(at, 110 * unit * smoothstep(0.3, 0.7, p), 0, TAU, 40, Color(1, 0.8, 0.9, alpha * (1.0 - smoothstep(0.5, 0.8, p))), 6.0)


## 서버 롤백: 점검 로딩 링이 돌고 카드가 지지직 거꾸로 빨려 사라진다
func _draw_rollback(at: Vector2, p: float, alpha: float, unit: float) -> void:
	var gone := smoothstep(0.5, 0.75, p)
	var glitch := 8.0 * unit * sin(p * 90.0) * (1.0 - gone)
	_card(at + Vector2(glitch - 160 * unit * gone, 0), 80 * unit * (1.0 - 0.6 * gone), -0.6 * gone, Color("e7f5ff"), alpha * (1.0 - gone))
	var spin := p * TAU * 2.5
	draw_arc(at, 70 * unit, spin, spin + PI * 1.4, 32, Color(1, 1, 1, alpha), 9.0 * unit)
	for k: int in 4:
		var y := at.y + (k - 1.5) * 26 * unit + sin(p * 40 + k) * 6
		draw_rect(Rect2(at.x - 90 * unit, y, 180 * unit, 5 * unit), Color(0.2, 1, 0.9, 0.35 * alpha * (1.0 - gone)))


## 그림자 분신술: 연기 두 덩이가 펑, 양쪽으로 갈라지는 실루엣
func _draw_shadow(at: Vector2, p: float, alpha: float, unit: float) -> void:
	for side: int in [-1, 1]:
		var poof := smoothstep(0.0, 0.25, p - (0.0 if side < 0 else 0.12))
		var c := at + Vector2(side * 70 * unit * (0.4 + poof), 0)
		for k: int in 6:
			var a := k * TAU / 6.0
			draw_circle(c + Vector2(cos(a), sin(a) * 0.7) * 34 * unit * poof, 26 * unit * poof, Color(0.95, 0.95, 0.95, alpha * (1.0 - smoothstep(0.4, 0.8, p))))
		var run := smoothstep(0.25, 0.8, p)
		var body := c + Vector2(side * 50 * unit * run, 10 * unit)
		draw_circle(body + Vector2(0, -50) * unit, 16 * unit, Color(Color("343a40"), alpha * run))
		draw_rect(Rect2(body + Vector2(-14, -34) * unit, Vector2(28, 50) * unit), Color(Color("343a40"), alpha * run))


## 계획대로: 안경이 번쩍, 카드 3장이 빠르게 손으로
func _draw_planned(at: Vector2, p: float, alpha: float, unit: float) -> void:
	var glint := smoothstep(0.1, 0.2, p) * (1.0 - smoothstep(0.35, 0.5, p))
	for side: int in [-1, 1]:
		var lens := at + Vector2(side * 46, 0) * unit
		draw_arc(lens, 34 * unit, 0, TAU, 32, Color(Color("dee2e6"), alpha), 6.0 * unit)
		draw_circle(lens, 31 * unit, Color(1, 1, 1, 0.25 * alpha + 0.7 * glint * alpha))
	draw_line(at + Vector2(-12, 0) * unit, at + Vector2(12, 0) * unit, Color(Color("dee2e6"), alpha), 6.0 * unit)
	if glint > 0.0:
		draw_line(at + Vector2(-90, -60) * unit, at + Vector2(90, 60) * unit, Color(1, 1, 1, glint * alpha), 4.0 * unit)
	for k: int in 3:
		var fly := smoothstep(0.62 + 0.1 * k, 0.78 + 0.1 * k, p)
		if fly > 0.0 and fly < 1.0:
			_card(at + Vector2(-140 + 300 * fly, 90 - 30 * k) * unit, 42 * unit, -0.3 + 0.3 * k, Color("4c6ef5"), alpha)


## 역주행 표지판: 고양이 귀 표지판이 튀어 오르고 화살표가 180° 뒤집힌다
func _draw_reverse(at: Vector2, p: float, alpha: float, unit: float) -> void:
	var rise := 1.0 - pow(1.0 - smoothstep(0.0, 0.25, p), 3.0)
	var sign := at + Vector2(0, 40 * (1.0 - rise)) * unit
	draw_rect(Rect2(sign + Vector2(-6, 0) * unit, Vector2(12, 90) * unit), Color(Color("adb5bd"), alpha))
	var plate := PackedVector2Array()
	for k: int in 8:
		var a := k * TAU / 8.0 + TAU / 16.0
		plate.append(sign + Vector2(cos(a), sin(a)) * 62 * unit + Vector2(0, -40) * unit)
	draw_colored_polygon(plate, Color(Color("fa5252"), alpha))
	for side: int in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([sign + Vector2(side * 40, -95) * unit, sign + Vector2(side * 22, -130) * unit, sign + Vector2(side * 8, -100) * unit]), Color(Color("343a40"), alpha))
	var flip := smoothstep(0.35, 0.55, p) * PI
	var arrow_c := sign + Vector2(0, -40) * unit
	var pts := PackedVector2Array([Vector2(36, 0), Vector2(0, -26), Vector2(0, -10), Vector2(-34, -10), Vector2(-34, 10), Vector2(0, 10), Vector2(0, 26)])
	var drawn := PackedVector2Array()
	for point: Vector2 in pts:
		drawn.append(arrow_c + point.rotated(flip) * unit)
	draw_colored_polygon(drawn, Color(1, 1, 1, alpha))


## 전원 공용 손패: 네 방향에서 카드가 날아와 가운데 금빛 더미로
func _draw_shared(center: Vector2, p: float, alpha: float, unit: float) -> void:
	var colors := [Color("ff6b6b"), Color("4dabf7"), Color("69db7c"), Color("ffd43b")]
	var gather := smoothstep(0.05, 0.6, p)
	for k: int in 4:
		var from := center + Vector2([-1, 1, -1, 1][k] * 420, [-1, -1, 1, 1][k] * 220) * unit
		var to := center + Vector2(-260 + 6 * k, -4 * k) * unit
		_card(from.lerp(to, gather), 46 * unit, (1.0 - gather) * 1.2 * ([-1, 1, -1, 1][k]), colors[k], alpha)
	var glow := smoothstep(0.55, 0.7, p)
	draw_circle(center + Vector2(-252, -6) * unit, 80 * unit * glow, Color(1, 0.85, 0.3, 0.35 * glow * alpha))


## 핑거 스냅: 건틀릿 손가락이 딱, 카드가 재로 흩어진다
func _draw_snap(at: Vector2, p: float, alpha: float, unit: float) -> void:
	var gold := Color("fab005")
	draw_rect(Rect2(at + Vector2(-50, -10) * unit, Vector2(90, 100) * unit), Color(gold, alpha))
	var snap := smoothstep(0.12, 0.18, p)
	for k: int in 4:
		var bend := (0.9 if k == 1 else 0.0) * snap
		var base := at + Vector2(-44 + k * 24, -10) * unit
		var tip := base + Vector2(0, -60).rotated(-bend) * unit
		draw_line(base, tip, Color(gold.darkened(0.1), alpha), 18 * unit)
	draw_arc(at + Vector2(-20, -70) * unit, 30 * unit * snap, 0, TAU, 20, Color(1, 1, 1, alpha * (1.0 - smoothstep(0.2, 0.5, p))), 4.0)
	var ash := smoothstep(0.25, 1.0, p)
	for k: int in 24:
		var a := k * 0.7
		var drift := Vector2(120 + 260 * ash + 20 * sin(k * 1.7), -40 + 18 * k % 80 - 60 * ash) * unit
		draw_circle(at + Vector2(60, -60) * unit + drift.rotated(a * 0.02), (5 - 3 * ash) * unit, Color(Color("adb5bd") if k % 3 else Color("ffa94d"), alpha * (1.0 - ash) * smoothstep(0.2, 0.3, p)))
