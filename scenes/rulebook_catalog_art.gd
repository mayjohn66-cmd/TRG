## A single painted paper face contains the category/selection rim inside the hitbox.
extends RefCounted
const SOURCE:Texture2D=preload("res://assets/ui/trickcal/rulebook/v07/catalog_panel.png")
const SHADER:Shader=preload("res://scenes/rulebook_catalog_paper.gdshader")
static var _texture:AtlasTexture
static func texture() -> AtlasTexture:
	if _texture==null:
		_texture=AtlasTexture.new()
		_texture.atlas=SOURCE
		_texture.region=PaintedFx.region(SOURCE)
		_texture.filter_clip=true
	return _texture
static func apply(button:Button,tone:Color) -> void:
	for state:String in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		button.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var paper:=TextureRect.new()
	paper.name="PaintedCardPaper"
	paper.texture=texture()
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode=TextureRect.STRETCH_SCALE
	paper.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var ink:=ShaderMaterial.new()
	ink.shader=SHADER
	ink.set_shader_parameter("category_ink",tone)
	paper.material=ink
	button.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.bind_button(button)
static func select(button:Button,selected:bool,color:Color) -> void:
	if not is_instance_valid(button) or not button.has_node("PaintedCardPaper"):return
	var paper:=button.get_node("PaintedCardPaper") as TextureRect
	(paper.material as ShaderMaterial).set_shader_parameter("selected",selected)
	(paper.material as ShaderMaterial).set_shader_parameter("selected_ink",color)
