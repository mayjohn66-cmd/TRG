## Actual BoardSkin renderer, with no gameplay/UI overlay. Native GPU + Dummy audio.
## GHOST_BOARD_CAPTURE_OUT optionally receives a PNG for review.
extends SceneTree
const SIZE := Vector2(888,572)
const K := Vector2(480,293)
func _initialize() -> void: run.call_deferred()
func project(point:Vector2) -> Vector2:
	var p := point-Vector2(.5,.5)
	return Vector2(444,278)+Vector2((p.x-p.y)*.70710678,(p.x+p.y)*.70710678)*K
func run() -> void:
	L10n.install()
	ReleaseGate.preview=true
	GameSession.audio_muted=true
	BoardCatalog.apply(&"ghost_swamp")
	# Supersample the real tile renderer so diagonal outlines stay smooth in UI.
	root.size=Vector2i(SIZE*2)
	root.content_scale_size=Vector2i(SIZE)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var stage := Control.new()
	stage.size=SIZE
	root.add_child(stage)
	var bg := TextureRect.new()
	bg.texture=load("res://assets/backgrounds/match/wooden_study.webp")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size=SIZE
	stage.add_child(bg)
	var side := Polygon2D.new()
	side.polygon=BoardSkin.outline(project,Vector2(0,7))
	side.color=Color("465973")
	stage.add_child(side)
	var surface := BoardSkin.make_surface()
	stage.add_child(surface)
	BoardSkin.update_surface(surface,project)
	for i:int in BoardSpec.tile_count:
		var tile := BoardSkin.Tile.new()
		tile.initialize(i)
		stage.add_child(tile)
		var footprint:Vector2=tile.data.footprint
		tile.size=K*(footprint.x+footprint.y)*.70710678+Vector2.ONE*8
		var center := BoardSkin.track(BoardLayout.tile_norm(i))
		tile.position=project(center)-tile.size/2
		tile.configure(project,center,760,1,BoardSkin.forward_world(i))
		tile.set_dash(BoardSpec.dash_tiles.has(i),project(BoardSkin.track(BoardLayout.tile_norm((i+1)%BoardSpec.tile_count)))-project(center))
	for i:int in 8: await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(int(SIZE.x),int(SIZE.y),Image.INTERPOLATE_LANCZOS)
	var path := "res://assets/ui/trickcal/board_preview/ghost_swamp.webp"
	if image.save_webp(path,false,.94)!=OK:
		push_error("Could not save board preview")
		quit(1)
		return
	var out := OS.get_environment("GHOST_BOARD_CAPTURE_OUT")
	if out!="": image.save_png(out)
	stage.queue_free()
	await process_frame
	print("GHOST_BOARD_PREVIEW_OK: 32 real tiles, ",SIZE)
	quit()
