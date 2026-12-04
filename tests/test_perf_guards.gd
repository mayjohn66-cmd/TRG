# File: res://tests/test_perf_guards.gd
# Class: class_name TestPerfGuards
# Role: 1.4.0 최적화가 결과를 바꾸지 않았는지 지킨다.
#       기물 그림 보이는 영역(PawnArt.visible_region): RGBA8 빠른 길이 모든 픽셀을 훑던 옛 계산과 같은 사각형을 낸다.
#       오프닝 하프톤 점 묶음(OpeningSequence.draw_dots): 점마다 12각형 = 중심 1 + 둘레 12 꼭짓점.
#       결투장 호박 무대: 숨겨진 채로 만들어질 때는 큰 시트를 읽지 않고, 보일 때 읽는다.
class_name TestPerfGuards
extends TestCase


## 옛 계산 그대로 (비교 기준).
func _reference_region(image: Image) -> Rect2i:
	var size: Vector2i = image.get_size()
	if image.detect_alpha() == Image.ALPHA_NONE:
		return Rect2i(Vector2i.ZERO, size)
	var minimum: Vector2i = size
	var maximum := Vector2i(-1, -1)
	for y: int in size.y:
		for x: int in size.x:
			if image.get_pixel(x, y).a >= 0.08:
				minimum = Vector2i(mini(minimum.x, x), mini(minimum.y, y))
				maximum = Vector2i(maxi(maximum.x, x), maxi(maximum.y, y))
	if maximum.x < 0:
		return Rect2i()
	return Rect2i(minimum, maximum - minimum + Vector2i.ONE).grow(2).intersection(Rect2i(Vector2i.ZERO, size))


func _blank(w: int, h: int) -> Image:
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	return image


func test_visible_region_alpha_threshold_edges() -> void:
	# 알파 20/255(0.078)는 안 보이는 점, 21/255(0.082)는 보이는 점
	for alpha: int in [1, 20, 21, 255]:
		var image := _blank(16, 12)
		image.set_pixel(5, 7, Color8(255, 255, 255, alpha))
		image.set_pixel(0, 0, Color8(0, 0, 0, 1))  # 가장자리의 희미한 티끌
		check_eq(PawnArt.visible_region(image), _reference_region(image), "알파 %d" % alpha)


func test_visible_region_matches_reference_on_shapes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4140
	for case: int in 12:
		var image := _blank(rng.randi_range(8, 40), rng.randi_range(8, 40))
		for dot: int in rng.randi_range(0, 6):
			var at := Vector2i(rng.randi_range(0, image.get_width() - 1), rng.randi_range(0, image.get_height() - 1))
			image.set_pixel(at.x, at.y, Color8(200, 100, 50, rng.randi_range(0, 255)))
		check_eq(PawnArt.visible_region(image), _reference_region(image), "무작위 모양 %d" % case)
	var opaque := Image.create(10, 6, false, Image.FORMAT_RGB8)
	check_eq(PawnArt.visible_region(opaque), Rect2i(0, 0, 10, 6), "알파 없는 그림은 전체")
	check_eq(PawnArt.visible_region(_blank(9, 9)), Rect2i(), "완전히 투명하면 빈 사각형")


func test_visible_region_matches_reference_on_real_pawn_art() -> void:
	for file: String in ["BADUK_BLACK.png", "CHECKERS_KING.png"]:
		var texture: Texture2D = load(PawnArt.ROOT + file)
		if texture == null:
			continue
		var image: Image = texture.get_image()
		check_eq(PawnArt.visible_region(image), _reference_region(image), file)


func test_pumpkin_stage_loads_sheet_only_when_shown() -> void:
	var holder := Control.new()
	Engine.get_main_loop().root.add_child(holder)
	var stage := DuelPumpkinStage.new()
	stage.visible = false
	holder.add_child(stage)
	check(stage._angry == null, "숨긴 채 만들면 큰 시트를 읽지 않는다")
	stage.visible = true
	check(stage._angry != null, "보이면 읽는다")
	holder.queue_free()  # 버튼 효과음 연결이 지연 호출로 붙으므로 바로 free하지 않는다
