# File: res://scenes/hub_kit.gd
# Class: class_name HubKit
# Role: 시작 메뉴·대기방의 "마을 허브" 부품 모음. 원본 게임의 로비처럼 아래쪽 둥근 초록 메뉴 버튼 줄, 왼쪽 위 프로필 띠, 오른쪽 위 둥근 아이콘 버튼, 말풍선 팁 띠, 축제 등불 장식, 캐릭터 자리 카드를 모두 코드로 직접 그린다 (원작 그림은 쓰지 않는다)
class_name HubKit
extends RefCounted

const GREEN: Color = Color("86d94f")
const GREEN_EDGE: Color = Color("3f9a2b")
const GREEN_DARK: Color = Color("2c7a1f")
const GREEN_LIGHT: Color = Color("c4f08c")
const CREAM: Color = Color("fff6d6")
const INK: Color = Color("1f5a2a")
const GOLD: Color = Color("ffd34e")
const NAV_SIZE: Vector2 = Vector2(150.0, 156.0)


## 둥근 단색 글자 윤곽이 있는 라벨 (버튼 글씨·로고용).
static func outlined(text: String, size_px: int, color: Color = Color.WHITE, outline: Color = GREEN_DARK, outline_px: int = 6) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", size_px)
	item.add_theme_color_override("font_color", color)
	item.add_theme_color_override("font_outline_color", outline)
	item.add_theme_constant_override("outline_size", outline_px)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


## 윤곽 글자를 담은 고정 크기 한 줄 상자 (길면 흘러간다).
static func _marquee(text: String, size_px: int, color: Color, outline: Color, outline_px: int, label_name: String) -> MarqueeLabel:
	var box: MarqueeLabel = MarqueeLabel.create(text, size_px, color, Vector2.ZERO, HORIZONTAL_ALIGNMENT_LEFT, label_name)
	box.custom_minimum_size = Vector2.ZERO
	box.label().add_theme_color_override("font_outline_color", outline)
	box.label().add_theme_constant_override("outline_size", outline_px)
	return box


# ---------------------------------------------------------------------------
# 아이콘: 폰트에 이모지가 없어서 도형으로 직접 그린다
# ---------------------------------------------------------------------------

class Icon extends Control:
	var kind: StringName = &"star"
	var ink: Color = Color("2c7a1f")
	var accent: Color = Color("ffd34e")

	func _init(icon_kind: StringName = &"star", ink_color: Color = Color("2c7a1f"), accent_color: Color = Color("ffd34e")) -> void:
		kind = icon_kind
		ink = ink_color
		accent = accent_color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _line(points: PackedVector2Array, width: float, color: Color) -> void:
		draw_polyline(points, color, width, true)
		draw_circle(points[0], width / 2.0, color)
		draw_circle(points[points.size() - 1], width / 2.0, color)

	func _draw() -> void:
		var k: float = minf(size.x, size.y) / 64.0
		draw_set_transform(size / 2.0, 0.0, Vector2(k, k))
		match kind:
			&"sword":
				_line(PackedVector2Array([Vector2(-18, 18), Vector2(16, -16)]), 8.0, ink)
				_line(PackedVector2Array([Vector2(-18, 18), Vector2(16, -16)]), 3.5, Color.WHITE)
				_line(PackedVector2Array([Vector2(-10, 4), Vector2(-2, 12)]), 7.0, accent)
				_line(PackedVector2Array([Vector2(-20, 20), Vector2(-14, 14)]), 8.0, ink)
				draw_circle(Vector2(18, -18), 5.0, accent)
			&"dice":
				var box := StyleBoxFlat.new()
				box.bg_color = Color.WHITE
				box.border_color = ink
				box.set_border_width_all(4)
				box.set_corner_radius_all(9)
				draw_style_box(box, Rect2(-20, -20, 40, 40))
				for spot: Vector2 in [Vector2(-9, -9), Vector2(9, -9), Vector2(0, 0), Vector2(-9, 9), Vector2(9, 9)]:
					draw_circle(spot, 3.6, accent if spot == Vector2.ZERO else ink)
			&"key":
				draw_arc(Vector2(-10, -8), 11.0, 0.0, TAU, 28, ink, 7.0, true)
				draw_circle(Vector2(-10, -8), 4.0, accent)
				_line(PackedVector2Array([Vector2(-2, 0), Vector2(18, 20)]), 7.0, ink)
				_line(PackedVector2Array([Vector2(10, 12), Vector2(17, 5)]), 6.0, ink)
				_line(PackedVector2Array([Vector2(15, 17), Vector2(21, 11)]), 6.0, ink)
			&"face":
				draw_circle(Vector2.ZERO, 22.0, ink)
				draw_circle(Vector2.ZERO, 17.5, accent)
				draw_circle(Vector2(-7, -3), 3.2, ink)
				draw_circle(Vector2(7, -3), 3.2, ink)
				draw_arc(Vector2(0, 3), 9.0, 0.35, PI - 0.35, 14, ink, 3.5, true)
			&"book":
				var left := PackedVector2Array([Vector2(0, -16), Vector2(-22, -12), Vector2(-22, 16), Vector2(0, 20)])
				var right := PackedVector2Array([Vector2(0, -16), Vector2(22, -12), Vector2(22, 16), Vector2(0, 20)])
				draw_colored_polygon(left, accent)
				draw_colored_polygon(right, Color.WHITE)
				draw_polyline(PackedVector2Array([left[0], left[1], left[2], left[3], right[2], right[1], right[0], left[3]]), ink, 3.5, true)
				for row: int in 3:
					_line(PackedVector2Array([Vector2(5, -7 + row * 8), Vector2(16, -5 + row * 8)]), 2.6, ink)
			&"gear":
				for index: int in 8:
					var angle: float = float(index) * TAU / 8.0
					_line(PackedVector2Array([Vector2(cos(angle), sin(angle)) * 14.0, Vector2(cos(angle), sin(angle)) * 22.0]), 8.0, ink)
				draw_circle(Vector2.ZERO, 17.0, ink)
				draw_circle(Vector2.ZERO, 7.0, accent)
			&"play":
				draw_colored_polygon(PackedVector2Array([Vector2(-12, -18), Vector2(20, 0), Vector2(-12, 18)]), accent)
				draw_polyline(PackedVector2Array([Vector2(-12, -18), Vector2(20, 0), Vector2(-12, 18), Vector2(-12, -18)]), ink, 3.5, true)
			&"next":
				_line(PackedVector2Array([Vector2(-14, -12), Vector2(-2, 0), Vector2(-14, 12)]), 6.0, ink)
				_line(PackedVector2Array([Vector2(2, -12), Vector2(14, 0), Vector2(2, 12)]), 6.0, ink)
			&"leaf":
				draw_colored_polygon(PackedVector2Array([Vector2(-20, 16), Vector2(-14, -8), Vector2(2, -22), Vector2(20, -20), Vector2(16, 2), Vector2(2, 16)]), accent)
				_line(PackedVector2Array([Vector2(-18, 18), Vector2(10, -10)]), 3.5, ink)
			&"back":
				_line(PackedVector2Array([Vector2(10, -20), Vector2(-10, 0), Vector2(10, 20)]), 11.0, ink)
			&"forward":
				_line(PackedVector2Array([Vector2(-10, -20), Vector2(10, 0), Vector2(-10, 20)]), 11.0, ink)
			&"grid":
				for gx: int in 3:
					for gy: int in 3:
						var cell := Rect2(Vector2(-21 + gx * 15, -21 + gy * 15), Vector2(12, 12))
						draw_rect(cell, accent if (gx + gy) % 2 == 0 else Color.WHITE)
						draw_rect(cell, ink, false, 2.5)
			_:
				draw_circle(Vector2.ZERO, 14.0, accent)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------------------
# 부품
# ---------------------------------------------------------------------------

static func _bounce(node: Control, target: float, seconds: float = 0.12) -> void:
	if not node.is_inside_tree():
		return
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "scale", Vector2.ONE * target, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 동그란 캐릭터 판: 아바타 그림이 있으면 그것을, 없으면 색 원 위에 동글 웃는 얼굴을 그린다. 반환 Control의 크기는 diameter x diameter.
## 허브 전신 아바타의 숨쉬기 동작: 정지 그림 위에 idle/ 폴더의 프레임을 순서대로 돌려 보여 준다. 프레임이 없으면 정지 그림 그대로다.
## idle_hq.tres가 있으면 그 파일의 공통 영역 AtlasTexture 프레임을 우선 사용한다.
## 허브를 떠나 노드가 사라지면 프레임도 메모리에서 함께 내려간다.
class IdleLoop extends TextureRect:
	const FPS: float = 16.0
	var _frames: Array[Texture2D] = []
	var _clock: float = 0.0

	func setup(still: Texture2D, folder: String, high_quality: SpriteFrames = null) -> void:
		texture = still
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if high_quality != null and high_quality.has_animation(&"idle"):
			for index: int in high_quality.get_frame_count(&"idle"):
				_frames.append(high_quality.get_frame_texture(&"idle", index))
		else:
			var index: int = 0
			while ResourceLoader.exists("%s/idle_%02d.webp" % [folder, index]):
				var frame: Texture2D = load("%s/idle_%02d.webp" % [folder, index]) as Texture2D
				if frame == null:
					break
				_frames.append(frame)
				index += 1
		set_process(_frames.size() > 1)

	func _process(delta: float) -> void:
		# 노드가 트리에 들어가면 _process가 자동으로 켜지므로 setup의 set_process(false)만 믿지 않는다:
		# 웹에서 대기 프레임 묶음(AvatarPacks)을 받기 전에는 프레임이 없다 (0으로 나누면 웹 빌드가 멈춘다).
		if _frames.size() < 2:
			set_process(false)
			return
		_clock += delta
		var current: Texture2D = _frames[int(_clock * FPS) % _frames.size()]
		if texture != current:  # 프레임이 바뀔 때만 텍스처를 갈아 끼운다 (겹쳐 섞으면 가장자리가 겹쳐 깜빡이고 흐려진다)
			texture = current


## 로비 대기 애니메이션 파일: 설정의 화질대로 고화질(idle_hq, 1024px) 또는 저화질(idle_lq, 640px)을 먼저 보고, 없으면 다른 쪽, 둘 다 없으면 빈 글.
static func idle_frames_path(id: StringName) -> String:
	var folder: String = AvatarSlot.character_path(id)
	var order: Array[String] = ["idle_hq", "idle_lq"]
	if GameSession.low_quality:
		order = ["idle_lq", "idle_hq"]
	for name: String in order:
		var path: String = "%s/%s.tres" % [folder, name]
		if ResourceLoader.exists(path):
			return path
	return ""


## 허브 중앙의 전신 아바타. 고해상도 대기 프레임이 있으면 우선 사용하며, 에셋이 없으면 둥근 사각형 아바타로 대신한다.
static func avatar_full(id: StringName, color: Color, height: float) -> Control:
	var path: String = "%s/fullbody.png" % AvatarSlot.character_path(id)
	if not ResourceLoader.exists(path):
		return avatar_disc(id, color, minf(height, 220.0))
	var high_quality: SpriteFrames = null
	var high_quality_path: String = idle_frames_path(id)
	if high_quality_path != "":
		high_quality = load(high_quality_path) as SpriteFrames
	var texture: Texture2D = load(path) as Texture2D
	if high_quality != null and high_quality.has_animation(&"idle") and high_quality.get_frame_count(&"idle") > 0:
		texture = high_quality.get_frame_texture(&"idle", 0)
	var width: float = height * float(texture.get_width()) / float(texture.get_height())
	var holder := Control.new()
	holder.name = "AvatarFull"
	holder.custom_minimum_size = Vector2(width, height)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shadow := Panel.new()
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0.1, 0.3, 0.1, 0.14)
	shadow_style.set_corner_radius_all(100)
	shadow.add_theme_stylebox_override("panel", shadow_style)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.position = Vector2(width * 0.25, height - 22.0)
	shadow.size = Vector2(width * 0.5, 20.0)
	holder.add_child(shadow)
	var art := IdleLoop.new()
	art.setup(texture, AvatarSlot.character_path(id) + "/idle", high_quality)
	art.size = Vector2(width, height - 8.0)
	holder.add_child(art)
	return holder


static func avatar_disc(id: StringName, color: Color, diameter: float, ring: Color = Color.WHITE, ring_px: int = 6, prefer_icon: bool = false) -> Control:
	var holder := Panel.new()
	holder.custom_minimum_size = Vector2(diameter, diameter)
	holder.size = Vector2(diameter, diameter)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disc := StyleBoxFlat.new()
	disc.bg_color = color.lightened(0.45)
	disc.border_color = ring
	disc.set_border_width_all(ring_px)
	disc.set_corner_radius_all(int(diameter * 0.2))  # 둥근 사각형: 정사각형 그림이 원에 잘려 어색해 보이지 않게
	disc.shadow_color = Color(0, 0, 0, 0.22)
	disc.shadow_size = maxi(3, int(diameter / 30.0))
	holder.add_theme_stylebox_override("panel", disc)
	if AvatarSlot.has_assets(id):
		var avatar := AvatarSlot.new()
		avatar.prefer_icon = prefer_icon
		avatar.static_only = diameter >= 150.0  # 크게 보이는 아바타는 고해상도 정지 그림으로 (선명하게)
		avatar.setup(1, color, Vector2(diameter, diameter) - Vector2.ONE * ring_px * 2.0)
		avatar.set_character(id)
		avatar.position = Vector2.ONE * ring_px
		var mask := StyleBoxFlat.new()
		mask.bg_color = color.lightened(0.5)
		mask.set_corner_radius_all(int((diameter - ring_px * 2.0) * AvatarSlot.ART_RADIUS))
		avatar.add_theme_stylebox_override("panel", mask)
		holder.add_child(avatar)
	else:
		var face := Icon.new(&"face", color.darkened(0.45), Color.WHITE.lerp(color, 0.25))
		face.position = Vector2.ONE * diameter * 0.12
		face.size = Vector2.ONE * diameter * 0.76
		holder.add_child(face)
	return holder


## 오른쪽 대결 선택 카드(가로로 긴 큰 버튼): 왼쪽 동그란 아이콘, 큰 제목(CardTitle), 작은 설명(CardSub), 오른쪽 화살표. 올리면 통통 커진다.
static func mode_card(node_name: String, icon_kind: StringName, title_text: String, sub_text: String, callback: Callable, tone: StringName = &"green") -> Button:
	var palette: Array = {
		&"green": [Color("86d94f"), Color("3f9a2b"), Color("2c7a1f")],
		&"blue": [Color("7cc7f0"), Color("2f7fb8"), Color("1d5a8a")],
		&"pink": [Color("f5a0c0"), Color("c2457a"), Color("8f2d58")],
	}.get(tone, [GREEN, GREEN_EDGE, GREEN_DARK]) as Array
	var dark: Color = palette[2]
	var size := Vector2(640.0, 124.0)
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = size
	button.focus_mode = Control.FOCUS_NONE
	button.pivot_offset = size / 2.0
	HubArt.button(button, StringName("mode_" + String(tone)), 124)
	HubArt.clean_edge(button)
	button.resized.connect(func() -> void: button.pivot_offset = button.size / 2.0)
	var disc := Panel.new()
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.position = Vector2(22, 21)
	disc.size = Vector2(82, 82)
	disc.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	button.add_child(disc)
	var disc_art: TextureRect = HubArt.icon(&"icon_disc")
	disc_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disc.add_child(disc_art)
	var rim_tint: Color = {&"blue": Color("327ca7"), &"pink": Color("b65079")}.get(tone, Color.TRANSPARENT)
	HubArt.clean_edge(disc_art, 1.0, rim_tint)
	var role: StringName = {&"sword": &"practice", &"key": &"friend", &"dice": &"match"}[icon_kind]
	var icon: TextureRect = HubArt.icon(role)
	icon.position = Vector2(12, 12)
	icon.size = Vector2(58, 58)
	disc.add_child(icon)
	# 제목·부제는 칸 크기 고정: 번역이 길면 천천히 흘러간다 (카드 크기·글자 크기는 그대로)
	var title: MarqueeLabel = _marquee(title_text, 44, Color.WHITE, dark, 9, "CardTitle")
	title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title.offset_left = 126
	title.offset_right = -96
	title.offset_top = 16
	title.offset_bottom = 78
	button.add_child(title)
	var sub: MarqueeLabel = _marquee(sub_text, 19, Color("fffbe6"), dark, 5, "CardSub")
	sub.set_anchors_preset(Control.PRESET_TOP_WIDE)
	sub.offset_left = 128
	sub.offset_right = -96
	sub.offset_top = 80
	sub.offset_bottom = 108
	button.add_child(sub)
	var arrow: TextureRect = HubArt.icon(&"next")
	arrow.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	arrow.offset_left = -68
	arrow.offset_right = -24
	arrow.offset_top = 40
	arrow.offset_bottom = 84
	button.add_child(arrow)
	button.mouse_entered.connect(func() -> void: _bounce(button, 1.03))
	button.mouse_exited.connect(func() -> void: _bounce(button, 1.0))
	button.button_down.connect(func() -> void: _bounce(button, 0.97, 0.06))
	button.button_up.connect(func() -> void: _bounce(button, 1.03 if button.is_hovered() else 1.0, 0.1))
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


## 모드 카드의 강조 테두리 + 오른쪽 위 작은 배지 (빈 글자면 둘 다 끈다). 카드 크기·자리는 바뀌지 않는다.
static func set_mode_badge(card: Button, text: String) -> void:
	var ring: Panel = card.get_node_or_null("FocusRing") as Panel
	if ring == null:
		ring = Panel.new()
		ring.name = "FocusRing"
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var box: StyleBoxFlat = LobbyTheme.style(Color(0, 0, 0, 0), Color("ffd43b"), 5, 65, 0, 0)
		box.draw_center = false
		box.set_expand_margin_all(3.0)
		ring.add_theme_stylebox_override("panel", box)
		card.add_child(ring)
		var badge := Label.new()
		badge.name = "ModeBadge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_font_size_override("font_size", 15)
		badge.add_theme_color_override("font_color", Color("4a3200"))
		var plate: StyleBoxFlat = LobbyTheme.style(Color("ffd43b"), Color.WHITE, 2, 12, 0, 0)
		plate.content_margin_left = 12.0
		plate.content_margin_right = 12.0
		plate.content_margin_top = 2.0
		plate.content_margin_bottom = 2.0
		badge.add_theme_stylebox_override("normal", plate)
		badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge.offset_left = -26.0
		badge.offset_right = -26.0
		badge.offset_top = -11.0
		badge.offset_bottom = -11.0
		card.add_child(badge)
	ring.visible = text != ""
	var label: Label = card.get_node("ModeBadge") as Label
	label.visible = text != ""
	label.text = text


## 보조 버튼의 채도를 한 톤 낮춘다 (그림째로). 위에 얹는 [N] 배지는 그대로다.
static func soften(button: Button) -> void:
	var quiet := ShaderMaterial.new()
	quiet.shader = preload("res://scenes/desaturate.gdshader")
	button.material = quiet
	for child: Node in button.get_children():
		if child is TextureRect:
			(child as TextureRect).use_parent_material = true


## 오른쪽 위의 둥근 아이콘 버튼 (설정·규칙).
static func round_button(node_name: String, icon_kind: StringName, callback: Callable, diameter: float = 60.0) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = Vector2(diameter, diameter)
	button.focus_mode = Control.FOCUS_NONE
	button.pivot_offset = Vector2(diameter, diameter) / 2.0
	button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	HubArt.button(button, &"round_button", int(diameter))
	var role: StringName = &"notes" if icon_kind == &"notes" else (&"rules" if icon_kind == &"book" else &"settings")
	var icon: TextureRect = HubArt.icon(role)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 11
	icon.offset_top = 11
	icon.offset_right = -11
	icon.offset_bottom = -11
	button.add_child(icon)
	button.mouse_entered.connect(func() -> void: _bounce(button, 1.1))
	button.mouse_exited.connect(func() -> void: _bounce(button, 1.0))
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


## 왼쪽 위 프로필 띠: 둥근 아바타 + 초록 이름표 + 작은 직함. 눌러서 아바타 설정으로 간다. 반환: {"root", "name", "title", "avatar"}
static func profile_capsule(player_name: String, title_text: String, avatar_id: StringName, color: Color, callback: Callable) -> Dictionary:
	var root := Button.new()
	root.name = "ProfileCapsule"
	root.flat = true
	root.focus_mode = Control.FOCUS_NONE
	root.custom_minimum_size = Vector2(330, 92)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		root.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.position = Vector2(44, 14)
	plate.size = Vector2(286, 64)
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = Color("2fa63a")
	plate_style.border_color = Color("1f7a2a")
	plate_style.set_border_width_all(3)
	plate_style.set_corner_radius_all(20)
	plate_style.shadow_color = Color(0, 0, 0, 0.22)
	plate_style.shadow_size = 5
	plate.add_theme_stylebox_override("panel", plate_style)
	root.add_child(plate)
	var name_label := outlined(player_name, 24, Color.WHITE, Color("17591f"), 5)
	name_label.name = "ProfileName"
	name_label.position = Vector2(60, 4)
	name_label.size = Vector2(210, 34)
	name_label.clip_text = true
	plate.add_child(name_label)
	var title := outlined(title_text, 15, Color("d8ffc0"), Color("17591f"), 4)
	title.name = "ProfileTitle"
	title.position = Vector2(60, 36)
	title.size = Vector2(210, 22)
	plate.add_child(title)
	var avatar: Control = avatar_disc(avatar_id, color, 76.0, Color("2fa63a"), 4, true)
	avatar.position = Vector2(8, 8)
	root.add_child(avatar)
	if callback.is_valid():
		root.pressed.connect(callback)
	return {"root": root, "name": name_label, "title": title, "avatar": avatar}


## 언어별 투명 타이틀을 같은 영역에 비율 유지로 표시한다. 언어를 바꾸면 즉시 갱신한다.
static func logo(small_text: String, big_text: String, sub_text: String, width: float = 520.0) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = "HubLogo"
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art: TextureRect = preload("res://scenes/localized_title_logo.gd").new()
	art.name = "Logo"
	art.custom_minimum_size = Vector2(width, width / 2.0)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.tooltip_text = "%s %s" % [small_text, big_text]
	column.add_child(art)
	var sub: Label = outlined(sub_text, int(round(20.0 * width / 520.0)), Color.WHITE, Color("2c7a1f"), 5)
	sub.name = "LogoSubtitle"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	return column


## 왼쪽 위의 따뜻한 햇살 장식 (줄 등불은 없앴다). 클릭을 막지 않는다.
class FestivalDecor extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var glow_center := Vector2(w * 0.16, h * 0.04)
		for layer: int in 6:
			draw_circle(glow_center, (6 - layer) * 74.0, Color(1.0, 0.93, 0.62, 0.05))


## 대기방의 캐릭터 자리 카드 한 장(원본의 파티 편성 칸처럼 세로로 길다): 위 왕관, 큰 동그란 캐릭터, 이름표, 상태 줄, 아래 버튼 칸.
## 반환: {"root", "avatar", "name", "state", "actions"(버튼을 담는 VBox), "crown"}
static func _seat_icon(kind: StringName, color: Color) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := func(id: StringName) -> void:
		if id != AvatarPacks.UI_LOBBY or holder.get_child_count() > 0: return
		var art: Control = load(AvatarPacks.UI_LOBBY_DIR + "/seat_icon.gd").new(kind, color)
		holder.add_child(art)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if AvatarPacks.is_ready(AvatarPacks.UI_LOBBY): paint.call(AvatarPacks.UI_LOBBY)
	else:
		AvatarPacks.when_ready(holder, paint)
		AvatarPacks.request(AvatarPacks.UI_LOBBY, true)
	return holder

static func seat_card(seat: int, color: Color, empty: bool, avatar_id: StringName = &"default") -> Dictionary:
	var root := PanelContainer.new()
	root.custom_minimum_size = Vector2(172, 250)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.55) if empty else Color(1, 1, 1, 0.94)
	style.border_color = Color(color, 0.55 if empty else 1.0)
	style.set_border_width_all(4)
	style.set_corner_radius_all(26)
	style.shadow_color = Color(0, 0, 0, 0.14 if empty else 0.22)
	style.shadow_size = 6
	style.set_content_margin_all(10)
	root.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(column)
	var crown_row := Control.new()
	crown_row.custom_minimum_size = Vector2(0, 22)
	column.add_child(crown_row)
	var badge := outlined("P%d" % seat, 17, Color.WHITE, color.darkened(0.35), 5)
	badge.position = Vector2(2, -2)
	crown_row.add_child(badge)
	var crown := _seat_icon(&"crown", color)
	crown.position = Vector2(118, -4)
	crown.size = Vector2(30, 26)
	crown.visible = false
	crown_row.add_child(crown)
	var avatar_holder := CenterContainer.new()
	column.add_child(avatar_holder)
	var avatar: Control
	if empty:
		avatar = Control.new()
		avatar.custom_minimum_size = Vector2(108, 108)
		var wait := _seat_icon(&"hourglass", color)
		wait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		avatar.add_child(wait)
	else:
		avatar = avatar_disc(avatar_id, color, 108.0, color, 5, true)
	avatar_holder.add_child(avatar)
	var name_plate := PanelContainer.new()
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = color.darkened(0.1) if not empty else Color("9db7a8")
	plate_style.set_corner_radius_all(14)
	plate_style.set_content_margin_all(3)
	name_plate.add_theme_stylebox_override("panel", plate_style)
	column.add_child(name_plate)
	var name_label := Label.new()
	name_label.add_theme_font_size_override("font_size", 17)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.clip_text = true
	name_label.custom_minimum_size = Vector2(140, 0)
	name_plate.add_child(name_label)
	var state_label := Label.new()
	state_label.add_theme_font_size_override("font_size", 14)
	state_label.add_theme_color_override("font_color", Color("3d6b5c"))
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(state_label)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 4)
	actions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	actions.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(actions)
	return {"root": root, "avatar": avatar, "name": name_label, "state": state_label, "actions": actions, "crown": crown}


## 둥근 [업데이트 소식] 버튼 안의 그림: 접힌 모서리가 있는 소식지와 노란 별. 한 번만 그리고 다시 그리지 않는다.
class NotesIcon extends Control:
	func _init() -> void:
		name = "HubArt_notes"
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var unit: float = minf(size.x, size.y)
		var origin := Vector2((size.x - unit) * 0.5, (size.y - unit) * 0.5)
		var ink := Color("1f5f2a")
		var paper := Color("fff8e1")
		var left: float = origin.x + unit * 0.16
		var right: float = origin.x + unit * 0.80
		var top: float = origin.y + unit * 0.08
		var bottom: float = origin.y + unit * 0.92
		var fold: float = unit * 0.22
		var sheet := PackedVector2Array([Vector2(left, top), Vector2(right - fold, top), Vector2(right, top + fold), Vector2(right, bottom), Vector2(left, bottom)])
		draw_colored_polygon(sheet, paper)
		draw_polyline(PackedVector2Array([sheet[0], sheet[1], sheet[2], sheet[3], sheet[4], sheet[0]]), ink, maxf(unit * 0.05, 1.5), true)
		draw_polyline(PackedVector2Array([Vector2(right - fold, top), Vector2(right - fold, top + fold), Vector2(right, top + fold)]), ink, maxf(unit * 0.04, 1.2), true)
		for row: int in 3:
			var y: float = top + unit * (0.40 + 0.17 * row)
			draw_line(Vector2(left + unit * 0.10, y), Vector2(right - unit * (0.10 if row < 2 else 0.28), y), Color("5aa469"), maxf(unit * 0.05, 1.5), true)
		var star_center := Vector2(origin.x + unit * 0.72, origin.y + unit * 0.24)
		var points := PackedVector2Array()
		for index: int in 10:
			var radius: float = unit * (0.20 if index % 2 == 0 else 0.09)
			var angle: float = -PI / 2.0 + TAU * float(index) / 10.0
			points.append(star_center + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(points, Color("ffd43b"))
		draw_polyline(PackedVector2Array(points + PackedVector2Array([points[0]])), Color("b8860b"), maxf(unit * 0.03, 1.0), true)
