## Shared code-native settings graphics; cached once, with unchanged hit areas.
extends RefCounted
static var _icons: Dictionary = {}
static func _svg(key: String, body: String, extent: Vector2i) -> Texture2D:
	if not _icons.has(key):
		var image := Image.new()
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">%s</svg>' % [extent.x,extent.y,extent.x,extent.y,body], 2.0)
		image.generate_mipmaps()
		_icons[key] = ImageTexture.create_from_image(image)
	return _icons[key]

static func switch_icon(on: bool) -> Texture2D:
	var track := "#65ad78" if on else "#e8e5d6"
	var x := 38 if on else 14
	# Downsampled logical icon size stays 52x28, as in the existing switch.
	var body := '<rect x="1" y="1" width="50" height="26" rx="13" fill="%s" stroke="#6b8755" stroke-width="1.5"/><circle cx="%d" cy="14" r="10" fill="#fff8df" stroke="#567344" stroke-width="1.5"/>' % [track,x]
	var key := "switch_%s" % on
	if not _icons.has(key):
		var texture := _svg(key + "_hq",body,Vector2i(52,28))
		var image := texture.get_image()
		image.clear_mipmaps()
		image.resize(52,28,Image.INTERPOLATE_LANCZOS)
		_icons[key] = ImageTexture.create_from_image(image)
	return _icons[key]

static func knob(highlight: bool, muted:bool=false) -> Texture2D:
	var fill := ("#ebe9dc" if muted else "#ffdf80") if highlight else ("#f5f2e6" if muted else "#fff8df")
	var body := '<circle cx="10" cy="10" r="8" fill="%s" stroke="%s" stroke-width="2"/>' % [fill,"#7b8572" if muted else "#567344"]
	var key := "knob_%s_%s" % [highlight,muted]
	if not _icons.has(key):
		var texture := _svg(key + "_hq",body,Vector2i(20,20))
		var image := texture.get_image()
		image.clear_mipmaps()
		image.resize(20,20,Image.INTERPOLATE_LANCZOS)
		_icons[key] = ImageTexture.create_from_image(image)
	return _icons[key]

static func slider(item: HSlider, muted:bool=false) -> void:
	item.modulate=Color.WHITE
	item.set_meta("audio_muted",muted)
	for state: String in ["slider", "grabber_area", "grabber_area_highlight"]:
		var fill := Color("e3e7d6") if state == "slider" else (Color("b9c4b1") if muted else Color("70b77e"))
		if state == "grabber_area_highlight": fill = Color("cbd3c2") if muted else Color("84c78d")
		var box := UiSkin.surface(fill,Color("789565"),1,4)
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		item.add_theme_stylebox_override(state,box)
	item.add_theme_icon_override("grabber",knob(false,muted))
	item.add_theme_icon_override("grabber_highlight",knob(true,muted))
	item.add_theme_icon_override("grabber_disabled",knob(false,true))
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

static func mute(item: Button) -> void:
	selection_button(item,3)

## Shared persistent-selection face for mute toggles, tabs and ban filters.
static func selection_button(item: Button, vertical: float = 8) -> void:
	UiSkin.button(item,false,8,vertical)
	for state: String in ["pressed", "hover_pressed"]:
		var box := UiSkin.surface(Color("2f7354") if state == "pressed" else Color("357c5a"),Color("4b7145"),1,12,0,vertical)
		box.content_margin_left = 8
		box.content_margin_right = 8
		item.add_theme_stylebox_override(state,box)
	item.add_theme_color_override("font_pressed_color",Color("fff8df"))
	item.add_theme_color_override("font_hover_pressed_color",Color("fff8df"))

static func scrollbar(scroll: ScrollContainer) -> void:
	var bar := scroll.get_v_scroll_bar()
	var width := maxf(6,bar.get_combined_minimum_size().x)
	for state: String in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
		var fill := Color("e3e7d6") if state.begins_with("scroll") else Color("94b882")
		if state == "grabber_highlight": fill = Color("accd99")
		elif state == "grabber_pressed": fill = Color("6e995e")
		var face := UiSkin.surface(fill,Color("9ab189"),0,4)
		face.content_margin_left = width / 2
		face.content_margin_right = width / 2
		face.content_margin_top = 4
		face.content_margin_bottom = 4
		bar.add_theme_stylebox_override(state,face)
