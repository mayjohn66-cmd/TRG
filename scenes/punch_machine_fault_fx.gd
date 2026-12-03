## Authored irregular bursts, seekable smoke. No timers, random state or particles.
extends RefCounted
const SMOKE=preload("res://scenes/punch_fault_smoke.gdshader")
const BURSTS=[.025,.11,.245,.315,.48,.605]
const DURATIONS=[.045,.055,.035,.065,.045,.055]
const SOURCES=[Vector3(-.76,1.80,.42),Vector3(.04,1.52,.42),Vector3(-.56,.78,.37),Vector3(.06,1.91,.42),Vector3(-.72,1.35,.43)]
static func bolt_mesh(index:int) -> ArrayMesh:
 var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var points:=PackedVector2Array([Vector2.ZERO,Vector2(.035,.07),Vector2(-.025,.11),Vector2(.06,.18),Vector2(.02,.24)])
 if index%2==0:points[2].x=.08;points[3].x=.015
 for i:int in points.size()-1:
  var a:=points[i];var b:=points[i+1];var side:Vector2=(b-a).orthogonal().normalized()*.009
  for p:Vector2 in [a-side,a+side,b+side,a-side,b+side,b-side]:
   tool.set_normal(Vector3(0,0,1));tool.add_vertex(Vector3(p.x,p.y,0))
 return tool.commit()
static func build(root:Node3D) -> Dictionary:
 var sparks:=Node3D.new();sparks.name="OverloadElectricity";root.add_child(sparks)
 for i:int in SOURCES.size():
  var bolt:=MeshInstance3D.new();bolt.name="FaultArc%d"%i;bolt.mesh=bolt_mesh(i);bolt.position=SOURCES[i]
  var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  material.cull_mode=BaseMaterial3D.CULL_DISABLED;material.albedo_color=Color("fff0a1");material.emission_enabled=true;material.emission=Color("ffb52b")
  bolt.material_override=material;sparks.add_child(bolt)
 var smoke:=Node3D.new();smoke.name="CabinetFaultSmoke";root.add_child(smoke)
 for i:int in 6:
  var puff:=MeshInstance3D.new();puff.name="SmokeWisp%d"%i
  var quad:=QuadMesh.new();quad.size=Vector2.ONE;puff.mesh=quad
  var material:=ShaderMaterial.new();material.shader=SMOKE;puff.material_override=material
  puff.rotation.y=.34;puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;smoke.add_child(puff)
 return {"sparks":sparks,"smoke":smoke}
static func apply(parts:Dictionary,time:float,active:bool) -> void:
 parts.sparks.visible=active;parts.smoke.visible=active
 for index:int in parts.sparks.get_child_count():
  var arc:=parts.sparks.get_child(index) as MeshInstance3D;arc.visible=false
  for burst:int in BURSTS.size():
   var age:float=time-float(BURSTS[burst])
   if age>=0 and age<float(DURATIONS[burst]) and (burst*3+1)%5==index:
    arc.visible=active;arc.rotation.z=-1.8+burst*.83
    arc.scale=Vector3.ONE*(.75+.22*(burst%3));arc.position=SOURCES[index]+Vector3(sin(burst*7)*.025,0,0)
 for index:int in parts.smoke.get_child_count():
  var puff:=parts.smoke.get_child(index) as MeshInstance3D
  var age:float=time-.015-index*.075
  var life:=clampf(age/.68,0,1)
  puff.visible=active and age>0 and life<1
  var origin:Vector3=Vector3(.07,1.88,.39) if index%2==0 else Vector3(-.16,.88,.39)
  puff.position=origin+Vector3(.22*life+sin(life*5+index)*.035,life*1.10,.12*life)
  puff.scale=Vector3.ONE*lerpf(.16,.62,life)
  (puff.material_override as ShaderMaterial).set_shader_parameter("opacity",sin(life*PI)*.68 if active else 0.0)
  (puff.material_override as ShaderMaterial).set_shader_parameter("phase",time*1.5+index)
