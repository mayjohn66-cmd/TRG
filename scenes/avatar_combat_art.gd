class_name AvatarCombatArt
extends RefCounted

const ROOT: String = "res://content_trickcal/avatars"
static var _cache: Dictionary = {}

## Identity-preserving fallback: never substitute another character's pose.
## 게임 묶음(game.pck)을 붙인 뒤 GamePack이 부른다: 묶음 전에 없던 그림 대신 골라 둔 것을 잊는다.
static func clear_cache() -> void:
	_cache.clear()


static func texture(avatar: StringName, pose: StringName) -> Texture2D:
	avatar = AvatarCatalog.sanitize(avatar)
	if pose != &"attack" and pose != &"hit" and pose != &"victory":
		return null
	var key: String = "%s/%s" % [avatar, pose]
	if _cache.has(key):
		return _cache[key]
	var candidates: Array[String] = [String(pose) + ".png", "fullbody.png", "portrait.png"]
	if pose == &"victory":
		candidates.push_front("victory_v02.webp")
	for file: String in candidates:
		var path: String = "%s/%s/%s" % [ROOT, avatar, file]
		if ResourceLoader.exists(path):
			var loaded: Texture2D = TextureCache.fetch(path)
			if loaded != null:
				_cache[key] = loaded
				return loaded
	return null


## 이번 판에 앉은 사도의 자세 그림만 남긴다 (다른 판의 사도 그림이 계속 쌓이지 않게).
static func retain(avatars: Array) -> void:
	var keep: Array = avatars.map(func(id: Variant) -> StringName: return AvatarCatalog.sanitize(StringName(str(id))))
	for key: String in _cache.keys():
		if not keep.has(StringName(key.get_slice("/", 0))):
			_cache.erase(key)


static func has_pose(avatar: StringName, pose: StringName) -> bool:
	if pose == &"victory":
		return ResourceLoader.exists("%s/%s/victory_v02.webp" % [ROOT, AvatarCatalog.sanitize(avatar)])
	return ResourceLoader.exists("%s/%s/%s.png" % [ROOT, AvatarCatalog.sanitize(avatar), pose])


## 이번 판에 앉은 사도들의 전투 자세 중 아직 읽지 않은 것 [사도, 자세] 목록 (MainBoard가 한가할 때 하나씩 읽는다).
static func pending(avatars: Array) -> Array:
	var out: Array = []
	for pose: StringName in [&"attack", &"hit"]:
		for id: Variant in avatars:
			var entry: Array = [AvatarCatalog.sanitize(StringName(str(id))), pose]
			if not _cache.has("%s/%s" % entry) and not out.has(entry):
				out.append(entry)
	return out


## Normalized points align a weapon/fist with the opponent's cheek.
static func contact(avatar: StringName, pose: StringName) -> Vector2:
	if pose == &"hit":
		match avatar:
			&"avatar_01": return Vector2(0.40, 0.34)
			&"avatar_02": return Vector2(0.37, 0.33)
			&"avatar_03": return Vector2(0.43, 0.29)
			&"avatar_04": return Vector2(0.40, 0.34)
			&"avatar_05": return Vector2(0.40, 0.33)
			&"avatar_06": return Vector2(0.40, 0.33)
			&"avatar_07": return Vector2(0.41, 0.33)
			&"avatar_08": return Vector2(0.40, 0.33)
		return Vector2(0.40, 0.33)
	match avatar:
		&"avatar_01": return Vector2(0.94, 0.45)
		&"avatar_02": return Vector2(0.94, 0.36)
		&"avatar_03": return Vector2(0.95, 0.40)
		&"avatar_04": return Vector2(0.95, 0.43)
		&"avatar_05": return Vector2(0.97, 0.40)
		&"avatar_06": return Vector2(0.96, 0.44)
		&"avatar_07": return Vector2(0.97, 0.50)
		&"avatar_08": return Vector2(0.95, 0.38)
	return Vector2(0.94, 0.43)


static func pose_scale(avatar: StringName, pose: StringName) -> float:
	if pose == &"attack" and (avatar == &"avatar_06" or avatar == &"avatar_07"):
		return 1.12
	return 1.0
