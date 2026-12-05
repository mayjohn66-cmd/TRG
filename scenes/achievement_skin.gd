## Reuse the rulebook's painted paper; slice corners rather than stretching them.
extends RefCounted
const PAPER = preload("res://scenes/rulebook_catalog_art.gd")
const INK = preload("res://scenes/rulebook_catalog_paper.gdshader")
static var _paper:Texture2D
static func paper() -> Texture2D:
	if _paper==null:
		var image:=PAPER.texture().get_image()
		image.clear_mipmaps()
		image.resize(192,roundi(192.0*image.get_height()/image.get_width()),Image.INTERPOLATE_LANCZOS)
		_paper=ImageTexture.create_from_image(image)
	return _paper
static func panel(node:PanelContainer,tone:Color,margin:float=12) -> void:
	var face:=StyleBoxTexture.new()
	face.texture=paper()
	face.set_texture_margin_all(18)
	face.set_content_margin_all(margin)
	node.add_theme_stylebox_override("panel",face)
	node.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var paint:=ShaderMaterial.new()
	paint.shader=INK
	paint.set_shader_parameter("category_ink",tone)
	node.material=paint
static func progress(bar:ProgressBar) -> void:
	bar.add_theme_stylebox_override("background",UiSkin.surface(Color("e5eddf"),Color("a4b59a"),1,5))
	bar.add_theme_stylebox_override("fill",UiSkin.surface(Color("78ad88"),Color("568d6f"),1,3))
