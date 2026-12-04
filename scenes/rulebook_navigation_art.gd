## Painted navigation keeps its complete silhouette; never nine-slice circular art.
extends RefCounted

const SOURCES := {
	&"back": preload("res://assets/ui/trickcal/rulebook/v08_navigation/back.png"),
	&"page_next": preload("res://assets/ui/trickcal/rulebook/v08_navigation/page_next.png"),
	&"close": preload("res://assets/ui/trickcal/rulebook/v08_navigation/close.png"),
	&"photo_corner": preload("res://assets/ui/trickcal/rulebook/v06/photo_corner.png"),
}
const REGIONS := {
	&"back": Rect2(117.0/1254,131.0/1254,1002.0/1254,1002.0/1254),
	&"page_next": Rect2(294.0/1254,146.0/1254,660.0/1254,971.0/1254),
	&"close": Rect2(108.25/1254,126.75/1254,1013.5/1254,1013.5/1254),
	&"photo_corner": Rect2(179.0/1263,179.0/1245,889.0/1263,873.0/1245),
}
static var _textures: Dictionary = {}
const ROUND_CLIP := preload("res://scenes/navigation_round_clip.gdshader")

static func texture(role: StringName) -> AtlasTexture:
	if not _textures.has(role):
		var source: Texture2D = SOURCES[role]
		var crop: Rect2 = REGIONS[role]
		var atlas := AtlasTexture.new()
		atlas.atlas = source
		atlas.region = Rect2(crop.position * source.get_size(), crop.size * source.get_size())
		atlas.filter_clip = true
		_textures[role] = atlas
	return _textures[role]

static func button(item: Button, role: StringName, flip: bool = false) -> void:
	item.text = ""
	item.set_meta("rulebook_painted_navigation", role)
	for state: String in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		item.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var image := TextureRect.new()
	image.name = "PaintedNavigation"
	image.texture = texture(role)
	image.flip_h = flip
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if role in [&"back", &"close"]:
		var clip := ShaderMaterial.new()
		clip.shader = ROUND_CLIP
		var region: Rect2 = REGIONS[role]
		clip.set_shader_parameter("art_region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
		image.material = clip
	item.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Existing global feedback provides hover/pressed shading; the art also settles.
	item.button_down.connect(func() -> void: image.position.y = 2.0)
	item.button_up.connect(func() -> void: image.position.y = 0.0)
	Sfx.bind_button(item)
