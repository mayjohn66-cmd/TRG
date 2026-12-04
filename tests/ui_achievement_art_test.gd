extends SceneTree
var checks := 0
var failures: Array[String] = []
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text)
func run() -> void:
	L10n.install()
	for index: int in range(28, 31):
		var id := StringName("ACH_%02d" % index)
		var hidden := AchievementArt.icon(id, false, 72) as AchievementArt.Badge
		expect(hidden != null and hidden.asset_path.ends_with("ACH_HIDDEN_LOCK.png"), "hidden uses common seal")
		expect(not TextureCache._texture_cache.has(AchievementArt.DIRECTORY + String(id) + ".png"), "hidden artwork never loaded before unlock")
		hidden.free()
	var runtime_bytes := 0
	for index: int in range(1, 32):
		var id := StringName("ACH_%02d" % index if index <= 30 else "ACH_HIDDEN_LOCK")
		var path := AchievementArt.DIRECTORY + String(id) + ".png"
		var texture := load(path) as Texture2D
		expect(texture != null and texture.get_size() == Vector2(150, 150), "compiled center preserves >3x UI sampling")
		var config := ConfigFile.new()
		expect(config.load(path + ".import") == OK, "import metadata available")
		for compiled: String in config.get_value("deps", "dest_files", []):
			var file := FileAccess.open(compiled, FileAccess.READ)
			runtime_bytes += file.get_length()
		if index > 30: continue
		var full := AchievementToast.icon(id, true, 72) as AchievementArt.Badge
		var toast := AchievementToast.icon(id, true, 58) as AchievementArt.Badge
		expect(full != null and toast != null, "gallery/toast use real image")
		expect(full.texture == toast.texture and full.frame == toast.frame, "gallery/toast share cached resources")
		expect(full.size == Vector2(72, 72) and toast.size == Vector2(58, 58), "UI edge contracts preserved")
		expect(full.material == null, "unlocked stays full color")
		full.free()
		toast.free()
		if index < 28:
			var locked := AchievementArt.icon(id, false, 72) as AchievementArt.Badge
			expect(locked.material is ShaderMaterial, "locked shares grayscale shader")
			expect(locked.material.get_shader_parameter("saturation") == 0.0, "no extra grayscale image")
			locked.free()
	var frame_config := ConfigFile.new()
	frame_config.load(AchievementArt.FRAME + ".import")
	for compiled: String in frame_config.get_value("deps", "dest_files", []):
		var file := FileAccess.open(compiled, FileAccess.READ)
		runtime_bytes += file.get_length()
	expect(runtime_bytes <= 500000, "31 icons + shared frame stay below 500KB")
	var fallback := AchievementToast.icon(&"ACH_MISSING", true, 58)
	expect(fallback != null and not fallback is AchievementArt.Badge, "missing image keeps existing symbol fallback")
	fallback.free()
	for text: String in failures: printerr("ACHIEVEMENT_ART_FAIL ", text)
	print("ACHIEVEMENT_ART: %d checks, %d runtime bytes, %d failures" % [checks, runtime_bytes, failures.size()])
	quit(0 if failures.is_empty() else 1)
