## Texture compilation only: preserve originals, share the repeated frame.
extends SceneTree
func _initialize() -> void:
	var target := "res://assets/ui/trickcal/achievement_runtime/"
	DirAccess.make_dir_recursive_absolute(target)
	var ids: Array[String] = ["ACH_HIDDEN_LOCK"]
	for index: int in range(1, 31): ids.append("ACH_%02d" % index)
	for id: String in ids:
		var image := Image.load_from_file("res://assets/ui/trickcal/achievements/%s.png" % id)
		if image == null:
			push_error("Missing badge " + id)
			quit(1)
			return
		image.convert(Image.FORMAT_RGBA8)
		image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		var center := image.get_region(Rect2i(40, 40, 176, 176))
		# The visible center is only 40/50px in the toast/gallery. 150px preserves >3x sampling.
		center.resize(150, 150, Image.INTERPOLATE_LANCZOS)
		center.save_png(target + id + ".png")
	print("ACHIEVEMENT_COMPILE_OK: 31 separate centers; hidden badges remain individually lazy-loaded")
	quit()
