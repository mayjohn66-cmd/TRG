## A small deterministic print atlas, drawn with the game's existing typography.
extends SceneTree
const OUT="res://assets/models/v140/labels/soda_wrap_v04.png"
class Print extends Control:
	const FONT=preload("res://assets/fonts/result/bangers.ttf")
	func _draw() -> void:
		draw_rect(Rect2(0,0,512,256),Color("087bac"))
		for x:int in 512:
			var k:=float(x)/511
			draw_line(Vector2(x,0),Vector2(x,256),Color("045687").lerp(Color("10b9ce"),0.5+0.5*sin(k*TAU)),1)
		var wave:=PackedVector2Array([Vector2(0,256),Vector2(512,256),Vector2(512,213)])
		for x:int in range(512,-1,-8):wave.append(Vector2(x,217+20*sin(x*0.017)))
		draw_colored_polygon(wave,Color("b8df3a"))
		for x:int in range(248,342,12):
			for y:int in range(58,205,15):draw_circle(Vector2(x,y),1.8+(y%3)*0.2,Color(0.85,1,0.95,0.52))
		var font:Font=FONT
		draw_set_transform(Vector2(68,163),-0.18)
		draw_string_outline(font,Vector2.ZERO,"SODA",HORIZONTAL_ALIGNMENT_LEFT,-1,62,4,Color("034e7d"))
		draw_string(font,Vector2.ZERO,"SODA",HORIZONTAL_ALIGNMENT_LEFT,-1,62,Color("fffdf1"))
		draw_set_transform(Vector2.ZERO)
		draw_string(font,Vector2(78,53),"MONATIUM",HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("e5f7ee"))
		draw_string(font,Vector2(80,193),"SPARKLING",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("e6ffc7"))
		# back panel: small quiet lines, never another raised object.
		for y:int in range(80,166,9):draw_line(Vector2(390,y),Vector2(460 if y%2==0 else 449,y),Color(0.65,0.9,0.95,0.65),1)
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var viewport:=SubViewport.new();viewport.size=Vector2i(512,256);viewport.transparent_bg=false;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport);var art:=Print.new();viewport.add_child(art)
	for i:int in 4:await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(OUT)
	quit()
