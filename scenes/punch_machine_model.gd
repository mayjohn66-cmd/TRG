## Low-poly arcade cabinet. No textures, CSG, imported GLBs or gameplay state.
extends RefCounted
const GEO=preload("res://scenes/v140_tool_geometry.gd")
static func part(parent:Node3D,label:String,mesh:Mesh,color:String,at:Vector3) -> MeshInstance3D:
 var n:=MeshInstance3D.new();n.name=label;n.mesh=mesh;n.position=at
 var m:=StandardMaterial3D.new();m.albedo_color=Color(color);m.roughness=.4
 if color=="ced4da":m.metallic=.65;m.roughness=.26
 n.material_override=m;parent.add_child(n);return n
static func box(parent:Node3D,label:String,dim:Vector3,color:String,at:Vector3) -> MeshInstance3D:
 return part(parent,label,GEO.round_box(dim,.07),color,at)
static func ball(parent:Node3D,label:String,radius:float,color:String,at:Vector3) -> MeshInstance3D:
 var mesh:=SphereMesh.new();mesh.radius=radius;mesh.height=radius*2;mesh.radial_segments=12;mesh.rings=6
 return part(parent,label,mesh,color,at)
static func build(root:Node3D) -> Dictionary:
 var p:Dictionary={}
 box(root,"RubberFoot",Vector3(1.85,.13,1.15),"253039",Vector3(0,.08,0))
 box(root,"CreamBase",Vector3(1.72,.25,1.02),"f5e6bb",Vector3(0,.25,0))
 box(root,"Cabinet",Vector3(.95,1.66,.72),"b32b39",Vector3(-.36,1.17,-.12))
 box(root,"FrontTrim",Vector3(.84,1.38,.04),"f3dba7",Vector3(-.36,1.19,.26))
 box(root,"LowerFront",Vector3(.73,.62,.055),"d74045",Vector3(-.36,.79,.29))
 box(root,"CoinSlotFrame",Vector3(.28,.12,.055),"ced4da",Vector3(-.36,.96,.33))
 box(root,"CoinSlot",Vector3(.19,.025,.014),"171e29",Vector3(-.36,.97,.365))
 for i:int in 4:box(root,"Vent%d"%i,Vector3(.36,.025,.018),"602734",Vector3(-.36,.53+i*.075,.33))
 box(root,"Canopy",Vector3(1.8,.27,.9),"d74045",Vector3(.02,2.12,-.03))
 box(root,"CanopyTrim",Vector3(1.79,.055,.92),"f3dba7",Vector3(.02,1.99,-.03))
 box(root,"LEDBezel",Vector3(.81,.43,.085),"253039",Vector3(-.36,1.67,.31))
 box(root,"LEDGlass",Vector3(.72,.34,.02),"101b22",Vector3(-.36,1.67,.36))
 var led:=Label3D.new();led.name="ScoreLED";led.text="000";led.font_size=72;led.pixel_size=.0033
 led.position=Vector3(-.36,1.67,.381);led.modulate=Color("ffcf62");led.outline_size=0;led.no_depth_test=false
 root.add_child(led);p.led=led
 var lamps:Array[MeshInstance3D]=[]
 for i:int in 2:
  box(root,"LampSocket%d"%i,Vector3(.18,.12,.09),"253039",Vector3(-.62+i*.52,1.32,.34))
  var lamp:=ball(root,"WarningLamp%d"%i,.067,"782833",Vector3(-.62+i*.52,1.32,.41));lamps.append(lamp)
 p.lamps=lamps
 box(root,"FixedHingeMount",Vector3(.10,.16,.10),"ced4da",Vector3(.56,1.91,.03))
 var hinge:=Node3D.new();hinge.name="BagHinge";hinge.position=Vector3(.56,1.83,.03);root.add_child(hinge);p.hinge=hinge
 box(hinge,"Hanger",Vector3(.07,.22,.07),"ced4da",Vector3(0,-.10,0))
 var profile:=PackedVector2Array([Vector2(.035,-.15),Vector2(.09,-.19),Vector2(.20,-.32),Vector2(.25,-.48),Vector2(.22,-.64),Vector2(.12,-.71),Vector2(0,-.73)])
 part(hinge,"LeatherBag",GEO.lathe_uv(profile,16),"292d3b",Vector3.ZERO)
 var band:=PackedVector2Array([Vector2(.242,-.43),Vector2(.254,-.48),Vector2(.246,-.53)])
 part(hinge,"BagGoldBand",GEO.lathe_uv(band,16),"f3bc53",Vector3.ZERO)
 var glove:=Node3D.new();glove.name="PunchGlove";root.add_child(glove);p.glove=glove
 var fist:=ball(glove,"GloveKnuckles",.22,"d74045",Vector3.ZERO);fist.scale=Vector3(1,.90,1.23)
 ball(glove,"GloveThumb",.105,"b32b39",Vector3(-.17,-.04,0))
 box(glove,"GloveCuff",Vector3(.27,.22,.23),"f3dba7",Vector3(0,-.06,.24))
 var sparks:=Node3D.new();sparks.name="OverloadElectricity";root.add_child(sparks);p.sparks=sparks
 for i:int in 6:
  var bolt:=Node3D.new();sparks.add_child(bolt);bolt.position=Vector3(-.36,1.67,.41);bolt.rotation.z=i*TAU/6
  var a:=box(bolt,"BoltA",Vector3(.032,.19,.025),"80deed",Vector3(0,.31,0));a.rotation.z=.4
  var b:=box(bolt,"BoltB",Vector3(.032,.15,.025),"fff1ae",Vector3(-.04,.45,0));b.rotation.z=-.45
 return p
