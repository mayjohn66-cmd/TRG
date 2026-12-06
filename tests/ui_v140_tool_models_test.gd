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
		for node:MeshInstance3D in view._root.find_children("*","MeshInstance3D",true,false):
			if not node.mesh is ArrayMesh:continue
			var arrays:Array=node.mesh.surface_get_arrays(0)
			var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
			var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
			var length:int=ids.size() if not ids.is_empty() else vertices.size()
			var correct:=true
			for k:int in range(0,length,3):
				var a:int=ids[k] if not ids.is_empty() else k
				var b:int=ids[k+1] if not ids.is_empty() else k+1
				var c:int=ids[k+2] if not ids.is_empty() else k+2
				var cross:Vector3=(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
				if cross.length_squared()>0.00000001 and cross.dot(normals[a]+normals[b]+normals[c])>0.00001:correct=false
			check(correct,"Custom mesh uses Godot clockwise front faces with outward normals: %s/%s" % [kind,node.name])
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
			var fixed_before:Array=[]
			for part:Node3D in view._parts.raffle_frame.get_children():fixed_before.append(part.transform)
			for moment:float in [0.0,0.2,0.4,0.6,0.8]:
				view.apply_time(moment)
				for part_index:int in fixed_before.size():check(fixed_before[part_index].is_equal_approx(view._parts.raffle_frame.get_child(part_index).transform),"A-frame and bearings stay fixed while the drum/crank turn")
			check(view._parts.crank_grip.get_parent()==view._parts.drum,"Crank grip stays attached to the same rotor as the drum")

			var tube:MeshInstance3D=view._parts.outlet_tube
			var tray:MeshInstance3D=view._parts.tray_floor
			check(not (tube.global_transform*tube.get_aabb()).intersects(tray.global_transform*tray.get_aabb()),"Outlet tube stays behind tray without cutting through its floor")
			check(tube.position.y+tube.get_aabb().size.z*0.5<1.58-0.89,"Fixed outlet stays below the rotating drum")

			view.apply_time(V140ToolView.BALL_OUT_AT-0.001);check(not view._parts.ball.visible,"Ball stays inside before outlet time")
			view.apply_time(V140ToolView.BALL_OUT_AT);check(view._parts.ball.position.is_equal_approx(view._parts.outlet),"Ball first appears inside the fixed outlet")
			view.apply_time(V140ToolView.BALL_OUT_AT+0.35);check(view._parts.ball.position.is_equal_approx(view._parts.tray),"Ball rolls into the tray center")
			var safe_path:=true
			for step:int in 21:
				view.apply_time(V140ToolView.BALL_OUT_AT+step*0.35/20)
				if view._parts.ball.position.y-0.15<tray.position.y+tray.get_aabb().end.y-0.00001:safe_path=false
			check(safe_path,"Ball remains above receiving tray floor throughout its roll")

		elif kind==&"DICE_SODA":
			view.apply_time(V140ToolView.POP_AT-0.001);check(not view._sprays[0].visible,"No foam before opening/burst")
			view.apply_time(V140ToolView.POP_AT+0.20);check(view._parts.lid.position.y>1.80,"Burst lifts lid off the can")
			check(is_equal_approx(view._parts.can.scale.x,1.14),"Four shakes swell can to 1.14")
			view.begin(kind,{"steps":8,"details":{"shakes":2}})
			view.apply_time(V140ToolView.POP_AT+0.20)
			check(view._parts.tab.rotation.x>1.0 and is_equal_approx(view._parts.lid.position.y,1.80),"Opening tilts pull tab without detaching lid")
			check(view._parts.jet.visible,"Opening creates foam from the lid outlet")
			var shell:MeshInstance3D=view._parts.can_shell
			check((shell.material_override as StandardMaterial3D).albedo_texture!=null and view._root.find_child("CitrusBadge",true,false)==null,"Can label is surface print, not a stack of attached shapes")
			var lid_faces:PackedVector3Array=view._parts.lid_plate.mesh.get_faces()
			var open_center:Vector3=Vector3(0,1,V140ToolView.SODA_OPENING_CENTER.y)
			var clear_hole:=true
			for k:int in range(0,lid_faces.size(),3):
				if Geometry3D.ray_intersects_triangle(open_center,Vector3.DOWN,lid_faces[k],lid_faces[k+1],lid_faces[k+2])!=null:clear_hole=false
			check(clear_hole,"Drink opening is a real hole through the lid, not a black disc")
			var hole:=PackedVector2Array()
			for k:int in 12:hole.append(V140ToolView.SODA_OPENING_CENTER+Vector2(cos(TAU*k/12)*V140ToolView.SODA_OPENING_RADII.x,sin(TAU*k/12)*V140ToolView.SODA_OPENING_RADII.y))
			var free_tab:=true
			for frame:int in 21:
				view.apply_time(V140ToolView.POP_AT-0.08+frame*0.01)
				for mesh:MeshInstance3D in view._parts.tab.find_children("*","MeshInstance3D",true,false):
					for vertex:Vector3 in mesh.mesh.get_faces():
						var p:Vector3=view._parts.lid.global_transform.affine_inverse()*(mesh.global_transform*vertex)
						if p.y<0.0175 and not Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),hole):free_tab=false
			check(free_tab,"Pull ring lifts upwards; any depressed front tab stays inside the scored opening")

			check(view._parts.jet.get_parent()==view._parts.can and view._parts.jet.global_position.distance_to(view._parts.opening.global_position)<0.03,"Foam column originates at the actual can opening after pressure swell")
		else:
			view.apply_time(1.21)
			var expected:Array=[0x06,0x3f,0x3f]
			for digit:int in 3:
				for segment:int in 7:
					var material:StandardMaterial3D=view._parts.digits[digit][segment].material_override
					check((material.emission!=Color.BLACK)==((expected[digit]&(1<<segment))!=0),"100 is unambiguously drawn by seven LED segments")  # 발광은 늘 켜 두고 색으로 켠다 (셰이더 전환 멈칫 방지)
			check(view._root.find_children("*","Label3D",true,false).is_empty(),"LED score uses geometry, not an enlarged font texture")
			var bezel:MeshInstance3D=view._parts.monitor_bezel
			var glass:MeshInstance3D=view._parts.monitor_glass
			var faces:PackedVector3Array=bezel.mesh.get_faces()
			var clear_center:=true
			for k:int in range(0,faces.size(),3):
				if Geometry3D.ray_intersects_triangle(Vector3(0,0,1),Vector3.FORWARD,faces[k],faces[k+1],faces[k+2])!=null:clear_center=false
			check(clear_center,"Monitor bezel leaves the display opening clear")
			for digit:Array in view._parts.digits:
				for segment:MeshInstance3D in digit:
					check(segment.position.z+segment.get_aabb().size.z*0.5<glass.position.z and glass.position.z<bezel.get_aabb().end.z,"LEDs stay under the glass and recessed inside the bezel")
			var base:MeshInstance3D=view._parts.monitor_base
			var neck:MeshInstance3D=view._parts.monitor_neck
			check(neck.position.y+neck.get_aabb().position.y<=base.position.y+base.get_aabb().end.y,"Monitor neck meets base without a floating gap")
			check(absf(neck.position.x)<0.001 and absf(view._parts.monitor_hinge.position.x)<0.001,"Neck and hinge remain centered under the monitor")

		view.queue_free();await process_frame
	for failure:String in failures:printerr("V140_MODEL_FAIL ",failure)
	print("V140_MODELS_OK: ",checks," checks" if failures.is_empty() else " failures="+str(failures.size()))
	quit(0 if failures.is_empty() else 1)
