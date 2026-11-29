class_name TestDiceRoll3D
extends TestCase
const Bowl = preload("res://scenes/chinchiro_bowl_model.gd")


func test_chinchiro_bowl_has_a_solid_wall_open_cavity_and_no_degenerate_faces() -> void:
	var mesh: ArrayMesh = Bowl.make_mesh()
	var arrays: Array = mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var edges: Dictionary = {}
	for index: int in range(0, points.size(), 3):
		var a: Vector3 = points[index]
		var b: Vector3 = points[index+1]
		var c: Vector3 = points[index+2]
		check((b-a).cross(c-a).length_squared()>0.000000001,"bowl has no zero-area triangles")
		for vertex: int in range(index,index+3):
			check(points[vertex].is_finite() and normals[vertex].is_finite(),"finite ceramic geometry and normals")
			var next: int = index+(vertex-index+1)%3
			var p: Vector3 = (points[vertex]*10000.0).round()
			var q: Vector3 = (points[next]*10000.0).round()
			var key: String = "%s|%s"%[str(p),str(q)] if str(p)<str(q) else "%s|%s"%[str(q),str(p)]
			edges[key] = int(edges.get(key,0))+1
	for count: int in edges.values():
		check(count==2,"ceramic shell is watertight, including the foot and lip")
	check(mesh.get_aabb().size.y>2.1,"rice bowl has visible depth")
	check(is_equal_approx(Bowl.floor_height(0),Bowl.FLOOR_Y) and Bowl.floor_height(3.1)>2.0,"low central cavity rises into a curved wall")


func test_chinchiro_bounces_stay_inside_the_bowl_and_keep_every_loaded_result() -> void:
	var vertices: PackedVector3Array = DiceRoll3D._make_body_mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for entry: Vector2 in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
		for face: int in range(1,7):
			for power: float in [0.0,1.0]:
				for time: float in [0.42,0.55,0.70,0.85,1.0]:
					var pose: Transform3D = DiceRoll3D.bowl_pose_at(time,face,power,entry)
					check(absf(pose.basis.determinant()-pow(Bowl.DIE_SCALE,3))<0.0001,"die stays rigid inside the bowl")
					for vertex: int in range(0,vertices.size(),32):
						var point: Vector3 = pose*vertices[vertex]
						check(point.y>=Bowl.floor_height(Vector2(point.x,point.z).length())-0.002,"rounded die does not penetrate the ceramic")
				var final: Transform3D = DiceRoll3D.bowl_pose_at(1.0,face,power,entry)
				check_eq(DiceRoll3D.top_face(final.basis.orthonormalized().get_rotation_quaternion()),face,"loaded die result is preserved")
				check(final.is_equal_approx(DiceRoll3D.bowl_pose_at(3.0,face,power,entry)),"result remains still in the bowl")
	# 1.3.1: 주사위 3개는 각자 자리에 멈추고 서로 겹치지 않는다. 쇼벤 주사위는 테두리를 넘어 그릇 밖 바닥에 멈춘다.
	for index: int in 3:
		var rest: Vector2 = DiceRoll3D.BOWL_RESTS[index]
		for time: float in [0.55, 0.70, 0.85, 1.0]:
			var pose: Transform3D = DiceRoll3D.bowl_pose_at(time, 5, 0.5, Vector2(1, 1), rest)
			for vertex: int in range(0, vertices.size(), 32):
				var point: Vector3 = pose * vertices[vertex]
				check(point.y >= Bowl.floor_height(Vector2(point.x, point.z).length()) - 0.002, "every die stays above the ceramic")
		for other: int in range(index + 1, 3):
			check(rest.distance_to(DiceRoll3D.BOWL_RESTS[other]) > 2.0 * Bowl.DIE_SCALE * 0.95, "resting dice do not overlap")
	for entry: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
		for face: int in [1, 3, 5]:
			var out: Transform3D = DiceRoll3D.bowl_pose_at(1.0, face, 0.5, entry, Vector2.ZERO, true)
			check(Vector2(out.origin.x, out.origin.z).length() > 3.5, "shoben die lands outside the bowl rim")
			check_eq(DiceRoll3D.top_face(out.basis.orthonormalized().get_rotation_quaternion()), face, "shoben die still shows its engine face")
			var mid: Transform3D = DiceRoll3D.bowl_pose_at(0.62, face, 0.5, entry, Vector2.ZERO, true)
			check(mid.origin.y > 2.2, "shoben die clears the rim on its way out")
			check(DiceRoll3D.bowl_pose_at(DiceRoll3D.BOWL_CONTACTS[0] - 0.00001, face, 0.5, entry, Vector2.ZERO, true).origin.distance_to(DiceRoll3D.bowl_pose_at(DiceRoll3D.BOWL_CONTACTS[0] + 0.00001, face, 0.5, entry, Vector2.ZERO, true).origin) < 0.01, "leaving the bowl starts from the wall contact")
	for contact: float in DiceRoll3D.BOWL_CONTACTS:
		var before: Transform3D = DiceRoll3D.bowl_pose_at(contact-0.00001,3,0.75,Vector2(1,1))
		var after: Transform3D = DiceRoll3D.bowl_pose_at(contact+0.00001,3,0.75,Vector2(1,1))
		check(before.origin.distance_to(after.origin)<0.003,"wall and floor contacts are continuous")


func test_yacht_results_face_the_camera_without_moving_after_settle() -> void:
	for face: int in range(1, 7):
		for index: int in 5:
			var pose: Transform3D = YachtRoll3D.pose_at(YachtRoll3D.TOTAL_TIME, face, index)
			check((pose.basis * DiceRoll3D.FACE_NORMALS[face - 1]).is_equal_approx(Vector3.BACK), "all six results face the viewer squarely in every slot")
			check(pose.is_equal_approx(YachtRoll3D.pose_at(8.0, face, index)), "held result remains completely still")
			check(is_equal_approx(pose.origin.x, (index - 2) * YachtRoll3D.GAP) and is_equal_approx(pose.origin.y, YachtRoll3D.FELT_Y), "five results settle into one row on the felt")


func test_all_six_results_show_the_correct_physical_top_face() -> void:
	for face: int in range(1, 7):
		for power: float in [0.0, 0.5, 1.0]:
			var pose: Transform3D = DiceRoll3D.pose_at(DiceRoll3D.ROLL_TIME, face, power)
			check_eq(DiceRoll3D.top_face(pose.basis.get_rotation_quaternion()), face, "final top face matches the engine result")
			check((pose.basis * DiceRoll3D.FACE_NORMALS[face - 1]).is_equal_approx(Vector3.UP), "result face rests flat, not on an edge")
			check(pose.origin.is_equal_approx(Vector3.UP), "die comes to rest on the table")
			check(pose.is_equal_approx(DiceRoll3D.pose_at(3.0, face, power)), "held result cannot keep rotating")


func test_six_faces_have_real_distinct_pips_and_opposite_faces_sum_to_seven() -> void:
	for face: int in range(1, 7):
		var pips: Array[Vector2] = DiceRoll3D.pip_positions(face)
		check_eq(pips.size(), face, "physical pip count")
		check(DiceRoll3D.FACE_NORMALS[face - 1].is_equal_approx(-DiceRoll3D.FACE_NORMALS[6 - face]), "opposite pair adds to seven")
		for i: int in pips.size():
			check(absf(pips[i].x) + DiceRoll3D.PIP_RADIUS < 1.0 - DiceRoll3D.ROUND_RADIUS, "pip stays on flat face")
			for j: int in range(i + 1, pips.size()):
				check(pips[i].distance_to(pips[j]) > 2.0 * DiceRoll3D.PIP_RADIUS, "pips do not overlap")


func test_tumbling_corners_never_pass_below_the_table() -> void:
	for face: int in range(1, 7):
		for power: float in [0.0, 1.0]:
			for step: int in range(1, 121):
				var pose: Transform3D = DiceRoll3D.pose_at(float(step) / 120.0, face, power)
				var rotation: Quaternion = pose.basis.get_rotation_quaternion()
				check(pose.origin.y + 0.00001 >= DiceRoll3D.support_height(rotation), "rotating rounded cube stays above the table")
				check(absf(pose.basis.determinant() - 1.0) < 0.0001, "roll never squashes the cube")
			for contact: float in [0.48, 0.78, 1.0]:
				var before: Transform3D = DiceRoll3D.pose_at(contact - 0.00001, face, power)
				var after: Transform3D = DiceRoll3D.pose_at(contact + 0.00001, face, power)
				check(before.origin.distance_to(after.origin) < 0.002, "bounce contacts never teleport the die")


func test_chinchiro_faces_are_the_kaiji_four_five_six() -> void:
	var values: Array[int] = DiceRoll3D.face_values(&"CHINCHIRO")
	check_eq(values, [4, 4, 5, 5, 6, 6] as Array[int], "loaded dice show only 4·4·5·5·6·6 (no 1~3 pips)")
	for physical_side: int in range(1, 7):
		check_eq(DiceRoll3D.pip_positions(values[physical_side - 1]).size(), values[physical_side - 1], "every loaded side has its painted pip count")
	for value: int in [4, 5, 6]:
		var sides: Dictionary = {}
		for index: int in 3:
			var side: int = DiceRoll3D.physical_face_for_die(value, index)
			check_eq(values[side - 1], value, "each die selects a matching physical side")
			sides[side] = true
		check(sides.size() == 2, "the two matching sides alternate between dice")
	check_eq(DiceRoll3D.face_values(&"D6"), [1, 2, 3, 4, 5, 6] as Array[int], "ordinary D6 keeps its original faces")


## 1.3.1 (기획서 PRESENTATION 2.3 · HANDOFF-008): 야추 컵은 케이스에서 떼어 낸 가동 소품이고, 기울어진 입구에서 주사위가 나온다.
func test_yacht_cup_is_a_separate_prop_that_pours_from_its_mouth() -> void:
	var split: Dictionary = YachtCase3D.split_model()
	var cup: ArrayMesh = split["cup"]
	var case_mesh: ArrayMesh = split["case"]
	check(cup.get_surface_count() >= 2, "cup keeps its leather and lining")
	for surface: int in case_mesh.get_surface_count():
		check(not YachtCase3D.CUP_MATERIALS.has(case_mesh.surface_get_material(surface).resource_name), "the case no longer contains the cup")
	var rest: Transform3D = YachtRoll3D.cup_pose_at(YachtRoll3D.TOTAL_TIME)
	check(rest.basis.is_equal_approx(Basis()) and rest.origin.is_equal_approx(YachtRoll3D.cup_home), "after pouring the cup stands back in its holder")
	var pouring: Transform3D = YachtRoll3D.cup_pose_at(YachtRoll3D.CUP_LEAD)
	check((pouring.basis * Vector3.BACK).x < -0.8, "while pouring the mouth faces the felt on the left")
	var shaking: Array[Transform3D] = [YachtRoll3D.cup_pose_at(0.05), YachtRoll3D.cup_pose_at(0.15)]
	check(not shaking[0].is_equal_approx(shaking[1]), "the cup shakes before it tilts")
	for index: int in 5:
		var start: Transform3D = YachtRoll3D.pose_at(YachtRoll3D.STAGGER * index, 3, index)
		check(start.origin.distance_to(YachtRoll3D.cup_mouth()) < 0.3, "die %d leaves from the cup mouth" % index)


## HANDOFF-017 (PRESENTATION 2.4 기하 비겹침): 친치로 3주사위는 날아들 때·튈 때·멈춘 뒤 모두 겹치지 않는다.
func test_chinchiro_three_dice_never_overlap() -> void:
	var side: float = 2.0 * Bowl.DIE_SCALE
	var diagonal: float = side * sqrt(2.0)
	check(absf(side - 1.04) < 0.001, "chinchiro die side is 1.04")
	for a: int in 3:
		check(DiceRoll3D.BOWL_RESTS[a].length() + 0.0 <= Bowl.FLOOR_RADIUS, "rest spot sits on the flat floor")
		for b: int in range(a + 1, 3):
			check(DiceRoll3D.BOWL_RESTS[a].distance_to(DiceRoll3D.BOWL_RESTS[b]) >= 1.62 - 0.001, "rest spots are at least 1.62 apart")
	var vertices: PackedVector3Array = DiceRoll3D._make_body_mesh().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var end: float = DiceRoll3D.ROLL_TIME + DiceRoll3D.DIE_STAGGER * 2.0
	for entry: Vector2 in [Vector2(0.8, 0.6), Vector2(-0.8, 0.6), Vector2(0.2, -1.0), Vector2(-1, -1)]:
		for out_index: int in [-1, 0, 1, 2]:
			for power: float in [0.0, 1.0]:
				var faces: Array[int] = [4, 5, 6]
				var steps: int = 60
				for step: int in steps + 1:
					var seconds: float = end * float(step) / steps
					var poses: Array[Transform3D] = DiceRoll3D.bowl_layout_at(seconds, faces, power, entry.normalized(), out_index)
					for a: int in 3:
						for b: int in range(a + 1, 3):
							if a == out_index or b == out_index:
								continue  # 쇼벤 주사위는 그릇 밖으로 따로 튄다 (아래에서 따로 본다)
							check(poses[a].origin.distance_to(poses[b].origin) >= side - 0.001, "flying and bouncing dice keep a die's width apart")
					for index: int in 3:
						if index == out_index:
							continue
						for vertex: int in range(0, vertices.size(), 48):
							var point: Vector3 = poses[index] * vertices[vertex]
							var radius: float = Vector2(point.x, point.z).length()
							if radius < 3.0:  # 테두리 바깥 위를 나는 중은 도자기가 없다
								check(point.y >= Bowl.floor_height(radius) - 0.002, "separated dice never sink into the ceramic (%.2fs, die %d, r %.2f, %.3f < %.3f)" % [seconds, index, radius, point.y, Bowl.floor_height(radius)])
				var final: Array[Transform3D] = DiceRoll3D.bowl_layout_at(end, faces, power, entry.normalized(), out_index)
				for a: int in 3:
					if a == out_index:
						check(Vector2(final[a].origin.x, final[a].origin.z).length() > 3.5, "shoben die rests outside the bowl")
						continue
					check(Vector2(final[a].origin.x, final[a].origin.z).length() <= Bowl.FLOOR_RADIUS, "settled die stays on the flat floor")
					check_eq(DiceRoll3D.top_face(final[a].basis.orthonormalized().get_rotation_quaternion()), faces[a], "separation keeps the loaded face")
					for b: int in range(a + 1, 3):
						if b != out_index:
							check(final[a].origin.distance_to(final[b].origin) > diagonal, "settled dice sit further apart than a die's diagonal")


## HANDOFF-017: 야추 5주사위(펠트 줄·고정 줄)와 윷 4가락은 멈춘 자리에서 겹치지 않는다.
func test_yacht_and_yut_rest_rows_do_not_overlap() -> void:
	for index: int in 4:
		var a: Transform3D = YachtRoll3D.pose_at(YachtRoll3D.TOTAL_TIME, 1 + index, index)
		var b: Transform3D = YachtRoll3D.pose_at(YachtRoll3D.TOTAL_TIME, 2 + index, index + 1)
		check(a.origin.distance_to(b.origin) > 2.0, "yacht felt row keeps dice apart")
	check(YachtRoll3D.GAP > 2.0, "yacht keep row uses the same spacing")
	check(absf(YachtRoll3D.MOUTH_SPREAD - 0.26) < 0.001 and absf(YachtRoll3D.STAGGER - 0.065) < 0.001, "yacht dice leave the cup mouth spread out and staggered")
	check(Sfx.SYNTH.has(&"yacht_cup_shake"), "yacht cup shake has its rattle sound")
	for value: int in [1, 2, 3, 4, 5]:
		var spans: Array[Vector2] = []
		for index: int in 4:
			var pose: Transform3D = YutThrow3D.pose_at(YutThrow3D.TOTAL_TIME, index, value, 0.5)
			var axis: Vector3 = pose.basis.orthonormalized() * Vector3.FORWARD
			var yaw: float = rad_to_deg(atan2(axis.x, -axis.z))
			yaw = fposmod(yaw + 90.0, 180.0) - 90.0
			check(absf(yaw) <= 14.0 + 0.01, "yut stick %d lies within 14 degrees (%.1f)" % [index, yaw])
			var half: float = YutThrow3D.RADIUS * cos(deg_to_rad(yaw)) + YutThrow3D.HALF_LENGTH * absf(sin(deg_to_rad(yaw)))
			spans.append(Vector2(pose.origin.x - half, pose.origin.x + half))
		for index: int in 3:
			check(spans[index].y < spans[index + 1].x, "yut stick lanes do not overlap (value %d)" % value)
