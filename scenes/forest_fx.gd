## 수인 숲(1.5.0) 연출 소품: 잔칫상 게이지 · 고기 떨어짐 · 광장에 나온 사도. 재생 시각만 읽고 게임 상태·RNG는 건드리지 않는다.
## 그림은 임시본(tools/art/build_beast_forest_placeholders.py)이며 같은 경로에 정식 원화를 덮어쓰면 그대로 바뀐다.
extends RefCounted

const ROOT := "res://assets/fx/beast_v150/"
const MEAT := ROOT + "meat.webp"
const TONES: Dictionary = {&"tig": Color("f0932b"), &"benny": Color("ff7a6b"), &"lupo": Color("a58be8"), &"diana": Color("8cc267")}


static func host_art(host: StringName) -> Texture2D:
	return TextureCache.fetch(ROOT + "host_%s.webp" % host)


## 잔칫상 칸 바깥쪽 판 테두리에 눕혀 늘 보이는 게이지: 고기 자리 4개 중 찬 만큼 색이 들어온다. 3개면 막타 차례라 주황으로 바뀐다.
## 판 안쪽은 굴리기 버튼·판정 무대가 덮으므로 쓰지 않는다.
class FeastGauge extends Node2D:
	const SLOT := 18.0
	var stack := 0:
		set(value):
			if stack == value: return
			stack = value
			queue_redraw()
	## 판 가장자리가 화면에서 뻗는 방향 (왼쪽에서 오른쪽으로).
	var along := Vector2.RIGHT:
		set(value):
			along = value
			queue_redraw()

	func _draw() -> void:
		var hot := stack >= BeastForest.FEAST_GOAL - 1
		var reach := along * SLOT * (BeastForest.FEAST_GOAL - 1) * 0.5
		_capsule(reach, 26.0, Color("e07a2f") if hot else Color("5e452a"))
		_capsule(reach, 20.0 if hot else 22.0, Color("fff0cf") if hot else Color("f7f2dd"))
		var art := TextureCache.fetch(MEAT)
		if art == null: return
		for slot: int in BeastForest.FEAST_GOAL:
			var at := along * (slot - (BeastForest.FEAST_GOAL - 1) * 0.5) * SLOT
			if slot < stack:
				draw_texture_rect(art, Rect2(at - Vector2.ONE * 11.0, Vector2.ONE * 22.0), false)
			else:
				draw_circle(at, 4.0, Color("5e452a", 0.32), true, -1.0, true)

	func _capsule(reach: Vector2, width: float, color: Color) -> void:
		draw_line(-reach, reach, color, width, true)
		for end: Vector2 in [-reach, reach]:
			draw_circle(end, width * 0.5, color, true, -1.0, true)


## 잔칫상에 고기 한 덩이가 떨어진다. 막타면 네 덩이가 터지듯 튀어 오르고 금빛 고리가 퍼진다.
class MeatDrop extends Node2D:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var final := false

	func _ready() -> void: add_to_group("v140_swamp_motion")

	func _draw() -> void:
		var art := TextureCache.fetch(MEAT)
		if art == null: return
		var p := clampf(progress, 0, 1)
		var land := 0.36
		var fall := clampf(p / land, 0, 1)
		var after := clampf((p - land) / (1.0 - land), 0, 1)
		var fade := 1.0 - smoothstep(0.66, 1.0, after)
		if after > 0.0:
			PaintedFx.stamp(self, PaintedFx.RIPPLE, Vector2(0, 4), Vector2(130, 64) * lerpf(0.4, 1.35 if final else 1.0, after), Color(1.0, 0.78, 0.36, 1.0 - after))
		if final and after > 0.0:
			for index: int in BeastForest.FEAST_GOAL:
				var spread := (index - 1.5) * 46.0
				var at := Vector2(spread * after, -170.0 * after + 210.0 * after * after - 18.0)
				PaintedFx.stamp(self, art, at, Vector2(50, 42), Color(1, 1, 1, fade), spread * 0.012 * after)
			return
		var bounce := sin(smoothstep(0.0, 0.35, after) * PI) * 10.0
		PaintedFx.stamp(self, art, Vector2(0, -150.0 * (1.0 - fall * fall) - 16.0 - bounce), Vector2(54, 45), Color(1, 1, 1, smoothstep(0, 0.2, fall) * fade), -0.5 * (1.0 - fall))


## 광장에 나온 사도: 가운데에 문장이 튀어나와 이름과 효과를 알리고, 효과가 닿을 곳으로 움직인다.
class HostCall extends Control:
	var progress := 0.0:
		set(value):
			progress = value
			_pose()
			queue_redraw()
	var host: StringName
	var target := Vector2.ZERO  ## 효과가 닿을 곳 (돌진할 말 · 빼앗길 사람 · 꿀밤 맞을 말 · 보호막을 받을 말)
	var shield := false  ## 디아나가 사출 대신 보호막을 줬거나, 보호막이 꿀밤을 막았다
	var title := ""
	var effect := ""
	var _art: Texture2D
	var _title: Label
	var _effect: Label

	func _ready() -> void:
		add_to_group("v140_swamp_motion")
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art = TextureCache.fetch(ROOT + "host_%s.webp" % host)
		_title = _line(title, 40, TONES.get(host, Color.WHITE).lightened(0.35))
		_title.name = "HostName"
		_effect = _line(effect, 28, Color("fff3bf"))
		_effect.name = "HostEffect"
		_pose()

	func _line(text: String, px: int, color: Color) -> Label:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", px)
		label.add_theme_color_override("font_color", color)
		label.add_theme_color_override("font_outline_color", Color("2a1a0c"))
		label.add_theme_constant_override("outline_size", 10)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		return label

	func _center() -> Vector2:
		return size * Vector2(0.5, 0.40)

	func _pose() -> void:
		if _title == null: return
		var p := clampf(progress, 0, 1)
		var fade := smoothstep(0.10, 0.22, p) * (1.0 - smoothstep(0.86, 1.0, p))
		var c := _center()
		for pair: Array in [[_title, 96.0], [_effect, 148.0]]:
			var label: Label = pair[0]
			label.size = Vector2(size.x, 0)
			label.position = Vector2(0, c.y + float(pair[1]))
			label.modulate.a = fade

	func _draw() -> void:
		if _art == null: return
		var p := clampf(progress, 0, 1)
		var c := _center()
		var tone: Color = TONES.get(host, Color.WHITE)
		var fade := smoothstep(0, 0.10, p) * (1.0 - smoothstep(0.86, 1, p))
		var pop := smoothstep(0, 0.16, p)
		var over := sin(smoothstep(0.0, 0.26, p) * PI) * 0.16
		var act := smoothstep(0.52, 0.76, p)
		PaintedFx.stamp(self, PaintedFx.SMOKE, c, Vector2(330, 230) * pop, Color(tone, fade * 0.42), p * 0.3)
		PaintedFx.stamp(self, PaintedFx.RIPPLE, c + Vector2(0, 66), Vector2(290, 96) * pop, Color(tone, fade * 0.8))
		var at := c
		var turn := 0.0
		var grow := 1.0
		match host:
			&"tig":  # 포효하며 떨다가 말 쪽으로 돌진
				turn = sin(p * 90.0) * 0.05 * smoothstep(0.22, 0.32, p) * (1.0 - smoothstep(0.46, 0.54, p))
				at = c.lerp(target, act)
				grow = lerpf(1.0, 0.45, act)
				for k: int in 3:
					PaintedFx.streak(self, c.lerp(target, act * 0.25) + Vector2(0, (k - 1) * 26), at + Vector2(0, (k - 1) * 14), 16, Color(tone, sin(act * PI) * 0.8))
			&"benny":  # 꼬치를 흔들어 나눠 준다
				turn = sin(smoothstep(0.24, 0.76, p) * TAU * 2.0) * 0.16
			&"lupo":  # 상대 쪽으로 쓱 다녀온다
				var go := sin(smoothstep(0.34, 0.80, p) * PI)
				at = c.lerp(target, go * 0.92)
				grow = lerpf(1.0, 0.55, go)
				turn = go * 0.2
			&"diana":
				if shield and act > 0.0:
					PaintedFx.stamp(self, PaintedFx.RIPPLE, target, Vector2(124, 96) * lerpf(1.4, 0.8, act), Color(0.55, 1.0, 0.82, fade * act), p * 2)
				at = c.lerp(target + Vector2(0, -34), act * act)
				grow = lerpf(1.0, 0.5, act)
				if p >= 0.76:
					PaintedFx.stamp(self, PaintedFx.IMPACT, target, Vector2(150, 92), Color(1, 0.86, 0.4, 1.0 - smoothstep(0.76, 0.94, p)))
		var alpha := fade * smoothstep(0, 0.1, p)
		PaintedFx.stamp(self, _art, at, Vector2.ONE * 176.0 * lerpf(0.4, 1.0, pop) * (1.0 + over) * grow, Color(1, 1, 1, alpha), turn)
