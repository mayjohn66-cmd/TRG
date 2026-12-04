## Shared achievement badge rendering for the 72px gallery and 58px toast.
## Hidden locked achievements resolve the common seal BEFORE loading any real badge.
class_name AchievementArt
extends RefCounted
const DIRECTORY := "res://assets/ui/trickcal/achievement_runtime/"
const FRAME := DIRECTORY + "frame.png"
const LOCKED := preload("res://scenes/achievement_locked.gdshader")

class Badge extends Control:
	var texture: Texture2D
	var frame: Texture2D
	var unlocked := false
	var asset_path := ""
	func _draw() -> void:
		if texture == null: return
		# 176px authored center under the shared 256px frame; no stretching of the outline.
		draw_texture_rect(texture, Rect2(size * (40.0 / 256.0), size * (176.0 / 256.0)), false)
		draw_texture_rect(frame, Rect2(Vector2.ZERO, size), false)
		if unlocked:
			var extent := size * 0.8
			var rect := Rect2((size - extent) * 0.5, extent)
			var rim := StyleBoxFlat.new()
			rim.draw_center = false
			rim.border_color = Color("f2b626")
			rim.set_border_width_all(1)
			rim.set_corner_radius_all(int(extent.x * 0.18))
			draw_style_box(rim, rect)

static func path_for(id: StringName, unlocked: bool) -> String:
	if not unlocked and AchievementCatalog.is_hidden(id):
		return DIRECTORY + "ACH_HIDDEN_LOCK.png"
	return DIRECTORY + String(id) + ".png"

static func icon(id: StringName, unlocked: bool, edge: float) -> Control:
	var path := path_for(id, unlocked)
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(FRAME): return null
	var texture := TextureCache.fetch(path)
	if texture == null: return null
	var badge := Badge.new()
	badge.name = "Icon"
	badge.texture = texture
	badge.frame = TextureCache.fetch(FRAME)
	badge.asset_path = path
	badge.unlocked = unlocked
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.custom_minimum_size = Vector2.ONE * edge
	badge.size = Vector2.ONE * edge
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not unlocked:
		var desaturated := ShaderMaterial.new()
		desaturated.shader = LOCKED
		desaturated.set_shader_parameter("saturation", 0.0)
		desaturated.set_shader_parameter("brightness", 0.82)
		desaturated.set_shader_parameter("opacity", 0.78)
		badge.material = desaturated
	return badge
