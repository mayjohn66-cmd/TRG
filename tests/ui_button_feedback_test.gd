extends SceneTree
## Real pointer input checks shared, custom, textured and child-painted buttons.
var failed:=false
var clicks:=0
var output:=OS.get_environment("BUTTON_CAPTURE_DIR")

func _initialize() -> void: run.call_deferred()
func settle() -> void:
	for i: int in 5: await process_frame
func expect(ok: bool, message: String) -> void:
	if not ok:
		failed=true
		push_error(message)
func move(at: Vector2) -> void:
	var event:=InputEventMouseMotion.new()
	event.position=at
	event.global_position=at
	root.push_input(event)
	await settle()
func press(at: Vector2, down: bool) -> void:
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=at
	event.global_position=at
	event.pressed=down
	root.push_input(event)
	await settle()
func capture(label: String) -> void:
	if output.is_empty(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join(label+".png"))
func run() -> void:
	root.size=Vector2i(1366,768)
	var page:=Control.new()
	root.add_child(page)
	var buttons: Array[Button]=[]
	for i: int in 4:
		var item:=Button.new()
		item.position=Vector2(40+i*230,150)
		item.size=Vector2(200,70)
		item.text=["Shared","Custom","Artwork","Child artwork"][i]
		item.pressed.connect(func() -> void: clicks+=1)
		if i==0: UiSkin.button(item)
		elif i==1:
			for state: String in ["normal","hover","pressed","disabled"]:
				item.add_theme_stylebox_override(state,UiSkin.surface(Color("79bdaa"),Color("315d50"),2,18,0,10))
		elif i==2:
			HubArt.button(item,&"round_button",70)
			item.size.x=70
		else:
			for state: String in ["normal","hover","pressed","disabled"]:
				item.add_theme_stylebox_override(state,StyleBoxEmpty.new())
			var art:=Panel.new()
			art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			art.mouse_filter=Control.MOUSE_FILTER_IGNORE
			art.add_theme_stylebox_override("panel",UiSkin.surface(Color("d8bcf0"),Color("62437f"),2,30))
			item.add_child(art)
			item.move_child(art,0)
		buttons.append(item)
		page.add_child(item)
	await settle()
	await move(Vector2(5,5))
	await capture("normal")
	for i: int in buttons.size():
		var item:=buttons[i]
		var geometry:=item.get_global_rect()
		var minimum:=item.get_combined_minimum_size()
		await move(geometry.get_center())
		expect(item.get_draw_mode()==BaseButton.DRAW_HOVER,"Pointer hover must activate")
		await capture("hover-%s"%i)
		await press(geometry.get_center(),true)
		expect(item.get_draw_mode()==BaseButton.DRAW_PRESSED,"Held pointer must press")
		expect(item.get_global_rect()==geometry and item.get_combined_minimum_size()==minimum,"Feedback must preserve layout and hitbox")
		await capture("pressed-%s"%i)
		await press(geometry.get_center(),false)
		expect(clicks==i+1,"Each click must execute exactly once")
		item.disabled=true
		await settle()
		if i==3: expect(item.modulate==Color.WHITE,"Disabled child artwork must clear hover tint")
		await press(geometry.get_center(),true)
		await press(geometry.get_center(),false)
		expect(clicks==i+1,"Disabled button cannot execute")
		item.disabled=false
	# Repeated selection/style refresh must not accumulate drivers or change normal art.
	var custom:=buttons[1]
	for i: int in 8:
		var face:=UiSkin.surface(Color("adcfe0"),Color("315d50"),2,18,0,10)
		custom.add_theme_stylebox_override("normal",face)
		await settle()
		expect(custom.get_theme_stylebox("normal")==face,"Selection face must stay intact")
	expect(custom.get_children().filter(func(node: Node) -> bool: return node.name=="ButtonFeedback").size()==1,"Dynamic reskin must retain one driver")
	# 1.3.1: 정사각에 가까운 네모 토글 단추(난이도 칸 88×80)는 제 모서리 둥글기 그대로 눌림을 그린다 (원형 그림자가 타원으로 떠 보이지 않게)
	var cell:=Button.new()
	cell.toggle_mode=true
	cell.position=Vector2(40,520)
	cell.size=Vector2(88,80)
	var flat:=StyleBoxFlat.new()
	flat.set_corner_radius_all(14)
	for state: String in ["normal","hover","pressed","hover_pressed"]:
		cell.add_theme_stylebox_override(state,flat)
	page.add_child(cell)
	cell.button_pressed=true
	await settle()
	var pressed_style:=cell.get_theme_stylebox("pressed")
	expect(pressed_style.get("radius")==14,"Near-square flat toggle keeps its own corner radius (%s)" % str(pressed_style.get("radius")))
	# 1.3.1 허브 언어 버튼 제보: 마우스를 올리면 안쪽 여백이 0이 되어 아이콘·글자가 왼쪽으로 쏠렸다
	var padded:=Button.new()
	padded.text="Padded"
	padded.size=Vector2(160,56)
	padded.position=Vector2(400,450)
	var padded_box:=StyleBoxFlat.new()
	padded_box.content_margin_left=16
	padded_box.content_margin_right=32
	padded_box.content_margin_top=8
	padded_box.content_margin_bottom=8
	for state: String in ["normal","hover","pressed"]:
		padded.add_theme_stylebox_override(state,padded_box)
	page.add_child(padded)
	await settle()
	var hover_style:=padded.get_theme_stylebox("hover")
	var down_style:=padded.get_theme_stylebox("pressed")
	expect(hover_style.get("shade")!=null and hover_style.get_margin(SIDE_LEFT)==16.0 and hover_style.get_margin(SIDE_RIGHT)==32.0 and hover_style.get_margin(SIDE_TOP)==8.0,"Hover keeps the skin's content margins (L%.0f R%.0f)" % [hover_style.get_margin(SIDE_LEFT),hover_style.get_margin(SIDE_RIGHT)])
	expect(down_style.get_margin(SIDE_LEFT)==16.0 and down_style.get_margin(SIDE_TOP)==10.0 and down_style.get_margin(SIDE_BOTTOM)==6.0,"Pressed keeps side margins and sinks 2px")
	# 둥근 단추를 누르면 테두리에 검은 점·끊긴 선이 생기던 제보: 반투명 그늘의 조각이 서로 겹치면 안 되고, 그림 단추에는 도형을 덧그리지 않는다
	for state: String in ["hover","pressed"]:
		var art_style:=buttons[2].get_theme_stylebox(state)
		expect(art_style.get("art") is StyleBoxTexture and art_style.get("shade")==null,"Artwork %s tints the art itself" % state)
	for shape: Array in [[Vector2(54,54),27.0],[Vector2(14,14),7.0],[Vector2(38,18),12.0],[Vector2(158,54),27.0],[Vector2(86,78),14.0],[Vector2(60,24),0.0]]:
		var shade: Object=down_style.get("shade")
		shade.set("radius",shape[1])
		var mesh: Dictionary=shade.call("build",Rect2(Vector2(3,5),shape[0]))
		var points: PackedVector2Array=mesh.points
		var indices: PackedInt32Array=mesh.indices
		var area:=0.0
		var flipped:=0
		for i: int in range(0,indices.size(),3):
			var piece:=(points[indices[i+1]]-points[indices[i]]).cross(points[indices[i+2]]-points[indices[i]])*.5
			area+=absf(piece)
			if piece < -0.001: flipped+=1
		var outline:=PackedVector2Array()
		for i: int in range(0,points.size()-1,3): outline.append(points[i])
		var whole:=0.0
		for i: int in outline.size(): whole+=outline[i].cross(outline[(i+1)%outline.size()])*.5
		expect(flipped==0 and absf(area-whole)<0.05,"Shade pieces must not overlap at %s r%.0f (%.2f / %.2f, flipped %d)" % [shape[0],shape[1],area,whole,flipped])
	page.queue_free()
	await settle()
	print("GLOBAL_BUTTON_FEEDBACK_OK" if not failed else "GLOBAL_BUTTON_FEEDBACK_FAILED")
	quit(1 if failed else 0)
