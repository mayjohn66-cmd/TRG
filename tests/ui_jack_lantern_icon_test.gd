## Shared law icon in draft, board-variant preview and rulebook detail.
extends SceneTree
const PATH="res://content_trickcal/illustrations/laws/LAW_02_JACK_O_LANTERN_V02.png"
var failures:Array[String]=[]
var checks:=0
func _initialize() -> void: run.call_deferred()
func expect(ok:bool,message:String) -> void:
	checks+=1
	if not ok:failures.append(message)
func run() -> void:
	L10n.install()
	ReleaseGate.preview=true
	GameSession.audio_muted=true
	BoardCatalog.apply(&"ghost_swamp")
	var definition:=AugmentRegistry.get_def(&"AUG_LAW_02")
	var art:=AugmentArt.load_first(AugmentArt.law_candidates("LAW_02"))
	expect(art!=null and art.resource_path==PATH,"ghost law selects illustrated v2")
	expect(art.get_size()==Vector2(512,512),"shared detail icon stays within 512px budget")
	var info:=MainBoard.augment_card_info(definition,null,1)
	expect(info.art==art and info.title=="잭 오 랜턴","draft uses new art and original law name")
	var book:=Rulebook.new()
	var entries:Array=book._ch_laws().entries
	var entry:Dictionary={}
	for item:Dictionary in entries:
		if item.get("law_id","")=="LAW_02":entry=item
	expect(entry.get("texture")==art,"rulebook detail shares the same icon")
	BoardCatalog.apply(&"classic")
	var preview:=Rulebook._card_info_for_tile(definition,{"variant_step":BoardCatalog.ids().find(&"ghost_swamp")})
	expect(preview.art==art,"board 5/5 preview from classic selects the new icon")
	expect(VictoryLaw.preview_board==&"","preview leaves no board override")
	expect(AugmentArt.load_first(AugmentArt.law_candidates("LAW_02")).resource_path.ends_with("/LAW_02.png"),"classic law keeps its existing ticket icon")
	BoardCatalog.apply(&"ghost_swamp")
	var output:=OS.get_environment("JACK_ICON_CAPTURE")
	if output!="":
		root.size=Vector2i(1366,768)
		var host:=Control.new()
		root.add_child(host)
		var bg:=ColorRect.new()
		bg.color=Color("fff8e6");bg.size=Vector2(1366,768);host.add_child(bg)
		CardSkin.label(host,"Title","잭 오 랜턴 · 공통 아이콘 적용",Rect2(40,30,1280,60),30,Color("334b3c"),true)
		var card:=MainBoard.make_augment_card(info,Callable(),1.0,true)
		host.add_child(card);card.position=Vector2(100,155)
		var tile:=book._picture_tile(entry,func():pass)
		host.add_child(tile);tile.position=Vector2(500,200)
		var detail:=book._detail_visual(entry,Color("ffd43b"))
		host.add_child(detail);detail.position=Vector2(875,195)
		for i:int in 10:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(output)
		host.queue_free()
		await process_frame
	book.free()
	for failure:String in failures:printerr("JACK_ICON_FAIL ",failure)
	print("JACK_ICON: %d checks, %d failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
