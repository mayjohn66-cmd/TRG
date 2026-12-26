## Board tokens are transparent sprites; augment medallions live separately.
class_name PawnArt
extends RefCounted

const ROOT: String = "res://content_trickcal/illustrations/pawns/"
const BASIC_PATH: String = ROOT + "PAWN_DEFAULT.png"
## Approved pawn-shaped TRPG revision used by the evolution augments as well.
const TRPG_SPRITES: Dictionary = {
	"TRPG_WARRIOR": "res://content_trickcal/illustrations/augments/pawns/TRPG_WARRIOR_V02.png",
	"TRPG_MAGE": "res://content_trickcal/illustrations/augments/pawns/TRPG_MAGE_V02.png",
	"TRPG_ARCHER": "res://content_trickcal/illustrations/augments/pawns/TRPG_ARCHER_V02.png",
	"TRPG_ROGUE": "res://content_trickcal/illustrations/augments/pawns/TRPG_ROGUE_V02.png",
}
## Native generated 1.4 2D tokens; keep the original placeholders as fallbacks.
const V140_SPRITES: Dictionary = {
	"SNACK_JELLY_BEAR": ROOT + "SNACK_JELLY_BEAR_V01.png",
	"SNACK_DONUT": ROOT + "SNACK_DONUT_V01.png",
	"SNACK_PUDDING": ROOT + "SNACK_PUDDING_V01.png",
	"SNACK_MACARON": ROOT + "SNACK_MACARON_V01.png",
	"TOY_DOMINO": ROOT + "TOY_DOMINO_V01.png",
	"TOY_BALL": ROOT + "TOY_BALL_V01.png",
	"TOY_SPINNER": ROOT + "TOY_SPINNER_V01.png",
	"TOY_LEGO": ROOT + "TOY_LEGO_V01.png",
	# 1.5.0 M3 문방구·캠핑 (tools/art/v150_pawns/build.js)
	"STATION_ERASER": ROOT + "STATION_ERASER_V01.png",
	"STATION_DDAKJI": ROOT + "STATION_DDAKJI_V01.png",
	"STATION_MAGNET": ROOT + "STATION_MAGNET_V01.png",
	"STATION_TACK": ROOT + "STATION_TACK_V01.png",
	"CAMP_FIRE": ROOT + "CAMP_FIRE_V01.png",
	"CAMP_ACORN": ROOT + "CAMP_ACORN_V01.png",
	"CAMP_TENT": ROOT + "CAMP_TENT_V01.png",
	"CAMP_BOOMERANG": ROOT + "CAMP_BOOMERANG_V01.png",
}
static var _regions: Dictionary = {}


static func candidates(pawn: PlayerPawn) -> Array[String]:
	var paths: Array[String] = []
	if pawn.kind == GameEnums.PawnKind.BASIC:
		return [BASIC_PATH]
	var subtype: String = GameEnums.PawnSubType.keys()[pawn.sub_type()]
	if V140_SPRITES.has(subtype):
		paths.append(V140_SPRITES[subtype])
	if TRPG_SPRITES.has(subtype):
		paths.append(TRPG_SPRITES[subtype])
	if subtype == "MOB_KYUI":
		paths.append(ROOT + "MOB_KYUI_V01.png")  # Cuee character sprite; keep the original cucumber fallback intact.
	if subtype == "ODD_MELON":
		paths.append(ROOT + "ODD_MELON_V01.png")
	if pawn.is_promoted_shogi():
		paths.append(ROOT + subtype + "_NARI.png")
		paths.append(ROOT + "SHOGI_NARI.png")
	paths.append(ROOT + subtype + ".png")
	if pawn.kind == GameEnums.PawnKind.YUT:
		paths.append(ROOT + "YUT.png")
	if pawn.kind == GameEnums.PawnKind.SHOGI:
		paths.append(ROOT + "SHOGI_NORMAL.png")
	paths.append(ROOT + str(AugmentArt.PAWN_FILES.get(pawn.kind, "PAWN_DEFAULT")) + ".png")
	return paths


## 보드 위 말 토큰은 256px로 줄인 그림을 쓴다 (도감 상세 확대용으로 512px까지 불러온 증강 그림을 토큰마다 그대로 올리지 않게, 웹 메모리 상한).
const TOKEN_MAX_PX: int = 256
static var _token_cache: Dictionary = {}


## 토큰 그림의 원본 경로 (256px로 줄인 사본이면 줄이기 전 그림).
static func source_path(texture: Texture2D) -> String:
	return str(texture.get_meta("source_path", texture.resource_path)) if texture != null else ""


static func sprite(pawn: PlayerPawn) -> Dictionary:
	var art: Dictionary = load_sprite(candidates(pawn))
	if art.is_empty():
		return art
	var texture: Texture2D = art["texture"]
	if texture.get_width() <= TOKEN_MAX_PX and texture.get_height() <= TOKEN_MAX_PX:
		return art
	var key: String = texture.resource_path if texture.resource_path != "" else "id:%d" % texture.get_instance_id()
	if not _token_cache.has(key):
		var image: Image = texture.get_image()
		if image == null:
			return art
		image = image.duplicate()
		if image.is_compressed():
			image.decompress()
		var factor: float = float(TOKEN_MAX_PX) / float(maxi(image.get_width(), image.get_height()))
		var source_region: Rect2 = art["region"]
		image.resize(maxi(roundi(image.get_width() * factor), 1), maxi(roundi(image.get_height() * factor), 1), Image.INTERPOLATE_LANCZOS)
		image.generate_mipmaps()
		var small := ImageTexture.create_from_image(image)
		small.set_meta("source_path", key)  # 어느 원본 그림을 줄였는지 (시험·도감 대조용)
		_token_cache[key] = {"texture": small, "region": Rect2(source_region.position * factor, source_region.size * factor), "source": key}
	return _token_cache[key]


static func load_sprite(paths: Array[String]) -> Dictionary:
	var texture: Texture2D = AugmentArt.load_first(paths)
	if texture == null:
		return {}
	var path: String = texture.resource_path if texture.resource_path != "" else "id:%d" % texture.get_instance_id()  # TextureCache가 줄인 그림은 경로가 없다
	if not _regions.has(path):
		var image: Image = texture.get_image()
		if image == null:
			return {}
		_regions[path] = visible_region(image)
	var region: Rect2 = _regions[path]
	if region.size.x <= 0 or region.size.y <= 0:
		return {}
	return {"texture": texture, "region": region}


## Native cutouts can have 1/255 alpha specks far from the real silhouette.
## Measure visible pixels once, with 2 source-pixel AA padding; keep PNG intact.
## 최적화 (1.4.0): RGBA8 그림은 알파 바이트를 가장자리에서 안쪽으로만 훑는다 (위·아래 줄 → 그 사이 왼쪽·오른쪽 열).
## 모든 픽셀을 get_pixel로 훑던 것은 512px 그림 하나에 15ms 남짓 걸려, 증강으로 기물이 진화한 순간 프레임이 멈칫했다. 결과는 같다.
static func visible_region(image: Image) -> Rect2i:
	var size: Vector2i = image.get_size()
	if image.detect_alpha() == Image.ALPHA_NONE:
		return Rect2i(Vector2i.ZERO,size)
	if image.get_format() == Image.FORMAT_RGBA8:
		return _visible_region_rgba8(image)
	var minimum: Vector2i = size
	var maximum := Vector2i(-1,-1)
	for y: int in size.y:
		for x: int in size.x:
			if image.get_pixel(x,y).a >= 0.08:
				minimum = Vector2i(mini(minimum.x,x),mini(minimum.y,y))
				maximum = Vector2i(maxi(maximum.x,x),maxi(maximum.y,y))
	if maximum.x < 0:
		return Rect2i()
	return Rect2i(minimum,maximum-minimum+Vector2i.ONE).grow(2).intersection(Rect2i(Vector2i.ZERO,size))


## 알파 바이트 21 이상 = get_pixel().a >= 0.08 (20/255 = 0.078, 21/255 = 0.082).
const _ALPHA_MIN_BYTE: int = 21


static func _visible_region_rgba8(image: Image) -> Rect2i:
	var size: Vector2i = image.get_size()
	# 엔진이 알파 > 0 인 범위를 빠르게 구해 준다. 0.08 이상인 점은 반드시 이 안에 있으므로 이 안만 훑는다.
	var used: Rect2i = image.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return Rect2i()
	var data: PackedByteArray = image.get_data()
	var stride: int = size.x * 4
	var x0: int = used.position.x
	var x1: int = used.end.x
	var top: int = -1
	for y: int in range(used.position.y, used.end.y):
		if _row_visible(data, y * stride, x0, x1):
			top = y
			break
	if top < 0:
		return Rect2i()
	var bottom: int = top
	for y: int in range(used.end.y - 1, top, -1):
		if _row_visible(data, y * stride, x0, x1):
			bottom = y
			break
	var left: int = x0
	for x: int in range(x0, x1):
		if _column_visible(data, stride, x, top, bottom):
			left = x
			break
	var right: int = left
	for x: int in range(x1 - 1, left, -1):
		if _column_visible(data, stride, x, top, bottom):
			right = x
			break
	return Rect2i(Vector2i(left, top), Vector2i(right - left + 1, bottom - top + 1)).grow(2).intersection(Rect2i(Vector2i.ZERO,size))


static func _row_visible(data: PackedByteArray, row_start: int, from_x: int, to_x: int) -> bool:
	var i: int = row_start + from_x * 4 + 3
	var stop: int = row_start + to_x * 4
	while i < stop:
		if data[i] >= _ALPHA_MIN_BYTE:
			return true
		i += 4
	return false


static func _column_visible(data: PackedByteArray, stride: int, x: int, top: int, bottom: int) -> bool:
	var i: int = top * stride + x * 4 + 3
	var stop: int = bottom * stride + x * 4 + 3
	while i <= stop:
		if data[i] >= _ALPHA_MIN_BYTE:
			return true
		i += stride
	return false
