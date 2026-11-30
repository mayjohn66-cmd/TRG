## 1.4 procedural presentation: physical causality, deterministic seeks and web mesh budgets.
extends SceneTree
var failures:Array[String]=[]
var checks:=0
func _initialize() -> void: run.call_deferred()
func check(value:bool,message:String) -> void:
	checks+=1
	if not value:failures.append(message)
func triangles(node:Node) -> int:
	var total:=0
	if node is MeshInstance3D:total=(node as MeshInstance3D).mesh.get_faces().size()/3
	for child:Node in node.get_children():total+=triangles(child)
	return total
func run() -> void:
	var cases:Dictionary={
		&"DICE_CROC":{"steps":0,"details":{"teeth":[1,3],"bitten":true}},
		&"DICE_FUKUBIKI":{"steps":11,"details":{"ball":"rainbow","jackpot":true}},
		&"DICE_SODA":{"steps":0,"details":{"shakes":4,"burst":true}},
		&"DICE_KARAOKE":{"steps":9,"details":{"score":100,"perfect":true}}}
	var limits:Dictionary={&"DICE_CROC":3500,&"DICE_FUKUBIKI":5500,&"DICE_SODA":1500,&"DICE_KARAOKE":3200}
	for kind:StringName in cases:
		var view:=V140ToolView.new();root.add_child(view);view.begin(kind,cases[kind])
		var count:=triangles(view._root)
		check(count<=limits[kind],"Triangle budget: %s %d/%d" % [kind,count,limits[kind]])
		print("V140_MESH ",kind," triangles=",count," limit=",limits[kind])
		view.apply_time(1.10)
		var states:Array=[]
		for child:Node in view._root.find_children("*","Node3D",true,false):states.append((child as Node3D).transform)
		view.apply_time(0.05);view.apply_time(1.10)
		var index:=0
		for child:Node in view._root.find_children("*","Node3D",true,false):
			check(states[index].is_equal_approx((child as Node3D).transform),"Seeking backwards preserves %s part %d" % [kind,index]);index+=1
		if kind==&"DICE_CROC":
			view.apply_time(V140ToolView.PRESS_AT)
			check(is_equal_approx(view._parts.teeth[3].position.y,view._parts.tooth_rest[3].y-0.22),"Selected tooth descends the full press distance")
			var teeth:Array=view._parts.teeth
			for i:int in teeth.size():
				for j:int in range(i+1,teeth.size()):
					var a:Vector3=view._parts.tooth_rest[i];var b:Vector3=view._parts.tooth_rest[j]
					check(Vector2(a.x,a.z).distance_to(Vector2(b.x,b.z))>=0.22*1.35,"Eight tooth centers exceed 1.35 widths")
			view.apply_time(V140ToolView.SNAP_AT+0.12)
			check(is_zero_approx(view._parts.jaw.rotation.x),"Bite closes around the rear hinge")
			var shell:MeshInstance3D=view._parts.jaw_shell
			var jaw_bounds: AABB=shell.get_aabb()
			check(jaw_bounds.size.z>jaw_bounds.size.x*1.25,"Croc muzzle stays longer than its width instead of becoming a round frog face")
			for eye:MeshInstance3D in view._parts.jaw.find_children("CrocEye*","MeshInstance3D",false,false):
				check(eye.position.z<shell.position.z+jaw_bounds.get_center().z,"Eyes stay on rear crown behind the long muzzle")
				check(eye.position.y<jaw_bounds.end.y+eye.get_aabb().size.y,"Eyes remain low and attached to the head")
			var lower_face:float=(shell.global_transform*shell.get_aabb().position).y
			for tooth:MeshInstance3D in teeth:
				check(tooth.global_position.y+tooth.get_aabb().size.y*0.5<lower_face,"Closed jaw shell never cuts through lower teeth")
			for upper:MeshInstance3D in view._parts.jaw.find_children("UpperTooth*","MeshInstance3D",false,false):
				var lowest:float=upper.global_position.y-upper.get_aabb().size.y*0.5
				for tooth:MeshInstance3D in teeth:
					check(lowest>tooth.global_position.y+tooth.get_aabb().size.y*0.5,"Upper and lower toy teeth remain separated at full closure")
		elif kind==&"DICE_FUKUBIKI":
			var previous:=0.0
			for k:int in 81:
				view.apply_time(k*0.01)
				var angle:float=view._parts.drum.rotation.z
				check(angle<=previous+0.0001,"Crank never unwinds during deceleration");previous=angle
			check(is_equal_approx(previous,-TAU*2.5),"Crank completes exactly 2.5 turns")
			view.apply_time(V140ToolView.BALL_OUT_AT-0.001);check(not view._parts.ball.visible,"Ball stays inside before outlet time")
			view.apply_time(V140ToolView.BALL_OUT_AT);check(view._parts.ball.position.is_equal_approx(view._parts.outlet),"Ball first appears inside the fixed outlet")
			view.apply_time(V140ToolView.BALL_OUT_AT+0.35);check(view._parts.ball.position.is_equal_approx(view._parts.tray),"Ball rolls into the tray center")
		elif kind==&"DICE_SODA":
			view.apply_time(V140ToolView.POP_AT-0.001);check(not view._sprays[0].visible,"No foam before opening/burst")
			view.apply_time(V140ToolView.POP_AT+0.20);check(view._parts.lid.position.y>1.80,"Burst lifts lid off the can")
			check(is_equal_approx(view._parts.can.scale.x,1.14),"Four shakes swell can to 1.14")
			view.begin(kind,{"steps":8,"details":{"shakes":2}})
			view.apply_time(V140ToolView.POP_AT+0.20)
			check(view._parts.tab.rotation.x< -1.0 and is_equal_approx(view._parts.lid.position.y,1.80),"Opening tilts pull tab without detaching lid")
			check(view._parts.jet.visible,"Opening creates foam from the lid outlet")
			check(view._parts.jet.get_parent()==view._parts.can and view._parts.jet.global_position.distance_to(view._parts.opening.global_position)<0.03,"Foam column originates at the actual can opening after pressure swell")
		else:
			view.apply_time(1.21)
			var expected:Array=[0x06,0x3f,0x3f]
			for digit:int in 3:
				for segment:int in 7:
					var material:StandardMaterial3D=view._parts.digits[digit][segment].material_override
					check(material.emission_enabled==((expected[digit]&(1<<segment))!=0),"100 is unambiguously drawn by seven LED segments")
			check(view._root.find_children("*","Label3D",true,false).is_empty(),"LED score uses geometry, not an enlarged font texture")
		view.queue_free();await process_frame
	for failure:String in failures:printerr("V140_MODEL_FAIL ",failure)
	print("V140_MODELS_OK: ",checks," checks" if failures.is_empty() else " failures="+str(failures.size()))
	quit(0 if failures.is_empty() else 1)
