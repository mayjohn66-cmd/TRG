## Reuse the same optimized meshes/builders as the actual tool presentations.
## Only cosmetic result state is applied here; no RNG or game state is read.
class_name RollTrophyModels
extends RefCounted

const TOOLS: Array[StringName] = [&"REVOLVER", &"DICE_SCRATCH", &"DICE_SODA", &"DICE_FUKUBIKI", &"DICE_CAPSULE", &"DICE_FISHING"]
const CAPSULE = preload("res://assets/models/optimized/v4/capsule_gacha/capsule.scn")
const TICKET = preload("res://assets/models/optimized/v4/scratch_lottery/scratch_ticket.scn")
const CYLINDER = preload("res://assets/models/optimized/v4/revolver/cylinder_v03.scn")
static var _templates: Dictionary = {}
static var _support_vertices: Dictionary = {}

static func make(tool: StringName, print_texture: Texture2D = null) -> Node3D:
	if not _templates.has(tool):
		var raw := _source(tool)
		_own(raw, raw)
		var packed := PackedScene.new()
		packed.pack(raw)
		_templates[tool] = packed
		raw.free()
	var model := (_templates[tool] as PackedScene).instantiate() as Node3D
	if tool == &"DICE_SCRATCH":
		var print_face := MeshInstance3D.new()
		print_face.name = "RevealedWinningPrint"
		var quad := QuadMesh.new()
		quad.size = ScratchTicketView.PRINT_EXTENT
		print_face.mesh = quad
		var ink := StandardMaterial3D.new()
		ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_texture = print_texture
		print_face.material_override = ink
		print_face.position.z = 0.040  # In front of the paper's +0.031 surface.
		model.add_child(print_face)
	# A normalized parent preserves source transforms and leaves resources shared.
	var facing := Node3D.new()
	facing.name = "SourceModel"
	facing.add_child(model)
	match tool:
		&"REVOLVER": facing.rotation = Vector3(0.12, 1.18, -0.08)
		&"DICE_SCRATCH": facing.rotation = Vector3.ZERO
		&"DICE_SODA": facing.rotation = Vector3(0.30, -0.24, 0)
		&"DICE_FISHING": facing.rotation = Vector3(0.18, -0.20, 0)
		&"DICE_CAPSULE": facing.rotation = Vector3(0.32, -0.20, 0)
	var bounds := bounds_of(facing)
	var extent := maxf(maxf(bounds.size.x, bounds.size.y), 0.01)
	var normalized := Node3D.new()
	normalized.name = "ReusedTrophyModel"
	normalized.set_meta("source_tool", tool)
	normalized.add_child(facing)
	facing.position = -bounds.get_center() / extent
	if tool == &"DICE_CAPSULE":
		# Broad, shallow halves sit on the tray instead of floating in a square slot.
		facing.position.y = -bounds.position.y / extent - 0.5
	facing.scale = Vector3.ONE / extent
	return normalized

static func _own(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = root
		_own(child, root)

static func _clear_owners(node: Node) -> void:
	node.owner = null
	for child: Node in node.get_children(): _clear_owners(child)

## Exact mesh support, not a rotated bounding-box corner below the real surface.
static func lowest_world_y(root: Node3D) -> float:
	var lowest := INF
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		var mesh := instance.mesh
		var points := vertices_of(mesh)
		var pose := instance.global_transform
		var plane := Vector3(pose.basis.x.y, pose.basis.y.y, pose.basis.z.y)
		for vertex: Vector3 in points:
			lowest = minf(lowest, plane.dot(vertex) + pose.origin.y)
	return lowest

static func vertices_of(mesh: Mesh) -> PackedVector3Array:
	if not _support_vertices.has(mesh):
		var unique := {}
		for vertex: Vector3 in mesh.get_faces(): unique[vertex] = true
		_support_vertices[mesh] = PackedVector3Array(unique.keys())
	return _support_vertices[mesh]

## Tight world bounds for validation; rotated local AABBs overestimate spheres.
static func world_bounds_of(root: Node3D) -> AABB:
	var minimum := Vector3(INF,INF,INF)
	var maximum := Vector3(-INF,-INF,-INF)
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		for vertex: Vector3 in vertices_of(instance.mesh):
			var point := instance.global_transform * vertex
			minimum = minimum.min(point)
			maximum = maximum.max(point)
	return AABB(minimum,maximum-minimum)

static func bounds_of(root: Node3D) -> AABB:
	var bounds := AABB()
	var first := true
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var pose := mesh.transform
		var parent := mesh.get_parent()
		while parent is Node3D:
			pose = (parent as Node3D).transform * pose
			if parent == root: break
			parent = parent.get_parent()
		var box := pose * mesh.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	return bounds

static func _source(tool: StringName) -> Node3D:
	match tool:
		&"DICE_CAPSULE":
			var capsule := CAPSULE.instantiate() as Node3D
			_clear_owners(capsule)
			var lid := capsule.find_child("ClearLid", true, false) as Node3D
			# Keep the two physical shells separate so each can fall on its own.
			capsule.remove_child(lid)
			var body_parts := capsule.get_children()
			var cup_half := Node3D.new()
			cup_half.name = "CupHalf"
			capsule.add_child(cup_half)
			for child: Node in body_parts:
				capsule.remove_child(child)
				cup_half.add_child(child)
			var lid_half := Node3D.new()
			lid_half.name = "LidHalf"
			capsule.add_child(lid_half)
			lid_half.add_child(lid)
			lid.rotation = Vector3(PI + 0.12, 0, -0.12)
			cup_half.position = Vector3(-0.42, 0, 0.03)
			lid_half.position = Vector3(0.44, 0, -0.06)
			for name: String in ["CupShell", "CupLip"]:
				var mesh := capsule.find_child(name, true, false) as MeshInstance3D
				var gold := mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
				gold.albedo_color = Color("e8b747") if name == "CupShell" else Color("ba862c")
				gold.metallic = 0.38
				mesh.set_surface_override_material(0, gold)
			return capsule
		&"DICE_SCRATCH": return TICKET.instantiate() as Node3D
		&"DICE_SODA":
			# Use the main soda scene's builder, including its wrap, rim and pull-tab.
			var builder := V140ToolView.new()
			builder._root = Node3D.new()
			builder._build_soda()
			var can: Node3D = builder._parts["can"]
			var jet: Node3D = builder._parts["jet"]
			can.remove_child(jet)
			jet.free()
			(builder._parts["tab"] as Node3D).rotation.x = 1.15
			builder._root.remove_child(can)
			builder._root.free()
			builder.free()
			return can
		&"DICE_FISHING":
			# 낚싯대 무대의 황금 대어를 그대로 받침대에 얹은 트로피
			var angler := V150ToolView.new()
			var trophy := Node3D.new()
			var fish: Node3D = angler.fish_model(&"golden")
			fish.position = Vector3(-0.66, 0.80, 0)  # 가로로 눕혀 머리가 왼쪽을 본다
			fish.rotation = Vector3(0, 0, PI / 2.0)
			trophy.add_child(fish)
			angler._part(trophy, V140ToolView._cyl(0.07, 0.13, 0.36, 10), Color("e0a52a"), Vector3(0, 0.32, 0))
			angler._part(trophy, V140ToolGeometry.round_box(Vector3(1.10, 0.18, 0.60), 0.06), Color("6b3f24"), Vector3(0, 0.08, 0))
			angler.free()
			return trophy
		&"DICE_FUKUBIKI":
			var ball := MeshInstance3D.new()
			ball.mesh = V140ToolView._ball(0.15)
			var material := ShaderMaterial.new()
			material.shader = preload("res://scenes/roll_trophy_rainbow.gdshader")
			ball.material_override = material
			var holder := Node3D.new()
			holder.add_child(ball)
			return holder
		&"REVOLVER":
			var source := CYLINDER.instantiate() as Node3D
			var casing := source.find_child("SingleLoadedCartridge", true, false) as Node3D
			casing.get_parent().remove_child(casing)
			casing.position = Vector3.ZERO
			source.free()
			return casing
	return Node3D.new()
