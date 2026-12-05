## Verify that the native ghost surface and full-track thumbnail reach real UI.
## Dummy audio; optional GHOST_BOARD_UI_CAPTURE uses a native GPU screenshot.
extends SceneTree
var checks := 0
var failures:Array[String]=[]
func _initialize() -> void: run.call_deferred()
func expect(ok:bool,message:String) -> void:
	checks+=1
	if not ok:failures.append(message)
func run() -> void:
	L10n.install()
	ReleaseGate.preview=true
	GameSession.audio_muted=true
	GameSession.set_board(&"ghost_swamp")
	BoardCatalog.apply(&"ghost_swamp")
	var board := BoardCatalog.current()
	expect(board.surface=="res://assets/board/ghost_swamp/board_surface_v3.png","catalog selects corrected board")
	expect(board.emblem=="res://assets/board/ghost_swamp/ghost_emblem_original.webp","emblem uses unchanged user original")
	var source:=load(board.emblem) as Texture2D
	expect(source.get_size()==Vector2(128,128),"original reference resolution retained")
	expect(FileAccess.get_sha256(board.emblem)=="9295e297edd136067a9d17f328f7385218fa1fc9460cf4cd4e559ab13f7d7642","reference pixels byte-identical to supplied image")
	expect(is_equal_approx(board.emblem_extent.y/board.emblem_extent.x,67.0/78.0),"reference crop aspect preserved")
	var face := BoardSkin.make_surface()
	var material := face.material as ShaderMaterial
	expect(material.get_shader_parameter("original_emblem")==true,"reference shader enabled for swamp")
	face.free()
	BoardCatalog.apply(&"classic")
	face=BoardSkin.make_surface()
	material=face.material as ShaderMaterial
	expect(material.get_shader_parameter("original_emblem")==false,"other boards keep original artwork path")
	face.free()
	BoardCatalog.apply(&"ghost_swamp")
	expect(BoardSpec.tile_count==32 and BoardSpec.shop_kind==&"pumpkin_patch" and BoardSpec.portal_kind==&"rift","existing 32-tile rules unchanged")
	var surface := BoardSkin.surface_texture()
	expect(surface!=null and surface.get_width()<=1024,"board art loaded within web texture limit")
	var preview:Texture2D=load("res://assets/ui/trickcal/board_preview/ghost_swamp.webp")
	expect(preview!=null and preview.get_size()==Vector2(888,572),"full-board thumbnail matches established preview size")
	var book := Rulebook.new()
	var entries:Array=book._ch_boards().entries
	var ghost_entries := entries.filter(func(entry:Dictionary) -> bool: return entry.get("board_id",&"")==&"ghost_swamp")
	expect(ghost_entries.size()==1 and ghost_entries[0].texture==preview,"rulebook uses the same updated preview")
	book.free()
	var menu := load("res://scenes/start_menu.tscn").instantiate() as StartMenu
	menu.change_scene_enabled=false
	root.add_child(menu)
	menu.open_training()
	for i:int in 8: await process_frame
	expect(menu._board_preview.texture==preview,"practice picker uses updated full-track preview")
	expect(menu._board_preview.is_visible_in_tree(),"selected ghost preview visible")
	var output := OS.get_environment("GHOST_BOARD_UI_CAPTURE")
	if output!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output)
	menu.queue_free()
	await process_frame
	for failure:String in failures:printerr("GHOST_BOARD_ART_FAIL ",failure)
	print("GHOST_BOARD_ART: %d checks, %d failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
