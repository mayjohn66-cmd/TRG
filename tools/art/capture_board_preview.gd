## 실제 판 그리기(BoardSkin)로 놀이터·도감의 보드 미리보기를 만든다. 말·UI 없이 판만 그린다.
## 실행: BOARD_ID=beast_forest godot --path . --rendering-driver opengl3 -s res://tools/art/capture_board_preview.gd
extends SceneTree
const SIZE := Vector2(888, 572)
const K := Vector2(480, 293)


func _initialize() -> void:
	run.call_deferred()


func project(point: Vector2) -> Vector2:
	var p := point - Vector2(0.5, 0.5)
	return Vector2(444, 278) + Vector2((p.x - p.y) * 0.70710678, (p.x + p.y) * 0.70710678) * K


func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	GameSession.audio_muted = true
	var id := StringName(OS.get_environment("BOARD_ID"))
	BoardCatalog.apply(id)
	root.size = Vector2i(SIZE * 2)
	root.content_scale_size = Vector2i(SIZE)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var stage := Control.new()
	stage.size = SIZE
	root.add_child(stage)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/match/wooden_study.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = SIZE
	stage.add_child(bg)
	var side := Polygon2D.new()
	side.polygon = BoardSkin.outline(project, Vector2(0, 7))
	side.color = (BoardSkin.palette()["edge"] as Color).darkened(0.15)
	stage.add_child(side)
	var surface := BoardSkin.make_surface()
	stage.add_child(surface)
	BoardSkin.update_surface(surface, project)
	for index: int in BoardSpec.tile_count:
		var tile := BoardSkin.Tile.new()
		tile.initialize(index)
		stage.add_child(tile)
		var footprint: Vector2 = tile.data.footprint
		tile.size = K * (footprint.x + footprint.y) * 0.70710678 + Vector2.ONE * 8
		var center := BoardSkin.track(BoardLayout.tile_norm(index))
		tile.position = project(center) - tile.size / 2
		tile.configure(project, center, 760, 1, BoardSkin.forward_world(index))
		tile.set_dash(BoardSpec.dash_tiles.has(index), project(BoardSkin.track(BoardLayout.tile_norm((index + 1) % BoardSpec.tile_count))) - project(center))
	for _frame: int in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(int(SIZE.x), int(SIZE.y), Image.INTERPOLATE_LANCZOS)
	var error := image.save_webp("res://assets/ui/trickcal/board_preview/%s.webp" % id, true, 0.82)
	stage.queue_free()
	await process_frame
	print("BOARD_PREVIEW %s %s" % [id, "OK" if error == OK else "FAIL"])
	quit(0 if error == OK else 1)
