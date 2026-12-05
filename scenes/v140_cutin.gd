## 1.4.0 카드·초증강 컷인. 카드·도감과 같은 삽화를 사용하고 연출 시각만으로 재생한다.
## 결정론적: 보이는 모습은 시각 t만으로 정해진다 (seek). play()는 스스로 시계를 돌리고 다 끝나면 complete가 된다.
## kind: mimic(변신!) · rollback(서버 롤백) · shadow(그림자 분신술) · planned(계획대로) · reverse(역주행 표지판) · shared(전원 공용 손패) · snap(핑거 스냅)
class_name V140Cutin
extends Control

const DURATIONS: Dictionary = {&"mimic": 1.05, &"rollback": 1.05, &"shadow": 0.95, &"planned": 1.25, &"reverse": 0.95, &"shared": 1.15, &"snap": 1.15, &"trap_mimic": 1.05, &"emp": 0.95, &"nuke_warning": 0.95, &"truck": 0.95}
const TITLES: Dictionary = {&"mimic": "변신!", &"rollback": "서버 롤백", &"shadow": "그림자 분신술", &"planned": "계획대로…", &"reverse": "역주행 표지판", &"shared": "공용 손패!", &"snap": "딱!", &"trap_mimic": "미믹이었다!", &"emp": "전기자석파", &"nuke_warning": "핵폭탄이 감지되었습니다", &"truck": "이세계 트럭"}
const CARD_ART: Dictionary = {&"mimic": &"ACT_28", &"rollback": &"ACT_31", &"shadow": &"ACT_32", &"planned": &"CNT_16", &"reverse": &"TRP_11", &"trap_mimic": &"TRP_12", &"emp": &"TRP_13", &"nuke_warning": &"ACT_36", &"truck": &"SUM_05"}
const INK := Color("1b1420")
const FONT: Font = preload("res://assets/fonts/game_ui_font.tres")

var kind: StringName = &"mimic"
## 부가 글 (따라 한 카드 이름 등)
var caption: String = ""
var elapsed := 0.0
var duration := 1.0
var complete := false
var _audio := PresentationAudio.new()
var _art: Texture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	z_index = 85


static func sound_cues(effect: StringName) -> Array[Dictionary]:
	var cues: Array[Dictionary] = []
	match effect:
		&"mimic":
			cues.append(PresentationAudio.cue(0.05, &"card_pick", -6.0))
			cues.append(PresentationAudio.cue(0.35, &"copy_morph", -6.0))
		&"rollback":
			cues.append(PresentationAudio.cue(0.05, &"toy_click", -8.0))
			cues.append(PresentationAudio.cue(0.39, &"rollback_glitch", -7.0))
			cues.append(PresentationAudio.cue(0.55, &"card_throw", -7.0))
		&"shadow":
			cues.append(PresentationAudio.cue(0.08, &"shadow_poof", -9.0))
			cues.append(PresentationAudio.cue(0.30, &"shadow_poof", -12.0))
		&"planned":
			cues.append(PresentationAudio.cue(0.15, &"good", -6.0))
			for k: int in 3:
				cues.append(PresentationAudio.cue(0.70 + 0.10 * k, &"card_pick", -8.0))
		&"reverse":
			cues.append(PresentationAudio.cue(0.10, &"hop", -4.0))
			cues.append(PresentationAudio.cue(0.40, &"reverse_flip", -6.0))
		&"shared":
			cues.append(PresentationAudio.cue(0.10, &"card_throw", -6.0))
			cues.append(PresentationAudio.cue(0.60, &"ticket_join", -5.0))
		&"snap":
			cues.append(PresentationAudio.cue(0.18, &"augment_snap", -3.0))
		&"trap_mimic":
			cues.append(PresentationAudio.cue(0.28, &"cover_rip", -7.0))
			cues.append(PresentationAudio.cue(0.42, &"mimic_chomp", -7.0))
		&"emp":
			cues.append(PresentationAudio.cue(0.12, &"emp_pulse", -7.0))
		&"nuke_warning":
			cues.append(PresentationAudio.cue(0.15, &"target_lock", -7.0))
		&"truck":
			cues.append(PresentationAudio.cue(0.18, &"truck_horn", -8.0))
	return cues


func play(effect: StringName, text: String = "", pace: float = 1.0) -> void:
	kind = effect
	_art = TextureCache.fetch(CardSkin.art_path(CARD_ART[effect])) if CARD_ART.has(effect) else null
	caption = text
	duration = float(DURATIONS.get(effect, 1.0)) * maxf(pace, 0.1)
	elapsed = 0.0
	complete = false
	show()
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
	if _art != null:
		_draw_illustrated(center, p, fade, unit)
		return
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


## Shared source pixels; only framing, reveal timing and small accents differ by card.
func _draw_illustrated(center: Vector2, p: float, alpha: float, u: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.05, 0.08, 0.58 * alpha))
	var enter := 1.0 - pow(1.0 - smoothstep(0.0, 0.19, p), 3.0)
	var offset := Vector2(-24.0 * (1.0 - enter), 0.0)
	if kind == &"rollback":
		var hit := 1.0 - smoothstep(0.37, 0.56, p)
		if p >= 0.37:
			offset += Vector2(sin(p * 140.0) * 5.0, cos(p * 113.0) * 3.0) * hit
	elif kind == &"truck":
		offset.x += lerpf(-36.0, 0.0, smoothstep(0.0, 0.65, p))
	var box := Rect2(center + (Vector2(-414, -159) + offset) * u, Vector2(424, 318) * u)
	var frame := CardSkin.style(Color("fff8e7"), Color("5c414b"), maxi(1, roundi(3 * u)), roundi(14 * u))
	frame.bg_color.a = alpha
	frame.border_color.a = alpha
	draw_style_box(frame, box.grow(6 * u))
	if kind == &"shadow":
		# Original first, then the two already painted clones emerge; no duplicate full cards.
		for section: int in 3:
			var start: float = [0.12, 0.0, 0.24][section]
			var reveal := smoothstep(start, start + 0.18, p)
			var x0: float = [0.0, 0.29, 0.71][section]
			var x1: float = [0.29, 0.71, 1.0][section]
			draw_texture_rect_region(_art, Rect2(box.position + Vector2(box.size.x * x0, 0), Vector2(box.size.x * (x1 - x0), box.size.y)), Rect2(Vector2(_art.get_width() * x0, 0), Vector2(_art.get_width() * (x1 - x0), _art.get_height())), Color(1, 1, 1, alpha * reveal))
	else:
		var reveal := smoothstep(0.20, 0.42, p) if kind == &"trap_mimic" else 1.0
		draw_texture_rect(_art, box, false, Color(1, 1, 1, alpha * reveal))
	if kind == &"mimic":
		# A brief pencil-like diagonal reveal travels across the copied card, not a jelly morph.
		var stroke := smoothstep(0.18, 0.55, p)
		var tip := box.position + box.size * Vector2(0.40 + 0.15 * stroke, 0.78)
		draw_line(tip - Vector2(16, -3) * u, tip, Color(1, 0.93, 0.72, alpha * sin(stroke * PI)), 3 * u, true)
	elif kind == &"planned":
		var shine := sin(smoothstep(0.15, 0.42, p) * PI) * alpha
		for eye: Vector2 in [Vector2(0.33, 0.61), Vector2(0.58, 0.53)]:
			var at := box.position + box.size * eye
			draw_line(at - Vector2(10, 0) * u, at + Vector2(10, 0) * u, Color(1, 1, 1, shine), 2 * u, true)
			draw_line(at - Vector2(0, 8) * u, at + Vector2(0, 8) * u, Color(1, 1, 1, shine), 2 * u, true)
	elif kind == &"trap_mimic" and p < 0.42:
		var reveal := smoothstep(0.20, 0.42, p)
		var prop := TextureCache.fetch("res://assets/board/traps/SUPPLY_BOX.png")
		if prop != null:
			draw_texture_rect(prop, Rect2(box.get_center() - Vector2(70, 70) * u, Vector2(140, 140) * u), false, Color(1, 1, 1, alpha * (1.0 - reveal)))
	elif kind == &"emp":
		for side: int in [-1, 1]:
			var wave := smoothstep(0.12, 0.65, p)
			var points := PackedVector2Array()
			for i: int in 8:
				points.append(box.get_center() + Vector2(side * (72 + i * 17) * wave, sin(i * 2.3) * 12) * u)
			draw_polyline(points, Color(0.7, 1, 1, alpha * (1.0 - wave)), 3 * u, true)
	var right := center + Vector2(43, -54) * u
	var title := L10n.t(str(TITLES[kind]))
	_draw_copy(title, right, 370 * u, 44 * u, Color(1, 1, 1, alpha), u)
	if caption != "":
		_draw_copy(caption, right + Vector2(0, 100) * u, 370 * u, 28 * u, Color(1, 0.95, 0.74, alpha), u)


func _draw_copy(text: String, at: Vector2, width: float, font_px: float, tint: Color, u: float) -> void:
	var px := maxi(12, roundi(font_px))
	var line := ""
	var y := at.y
	for word: String in text.split(" "):
		var candidate := (line + " " + word) if line != "" else word
		if line != "" and FONT.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
			_ink_line(line, Vector2(at.x, y), px, tint, u)
			y += px * 1.25
			line = ""
		if line != "": line += " "
		for ch: String in word:
			if line != "" and FONT.get_string_size(line + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
				_ink_line(line, Vector2(at.x, y), px, tint, u)
				y += px * 1.25
				line = ""
			line += ch
	_ink_line(line, Vector2(at.x, y), px, tint, u)


func _ink_line(text: String, at: Vector2, px: int, tint: Color, u: float) -> void:
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(2, roundi(8 * u)), Color(INK, tint.a))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)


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
