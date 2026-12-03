extends SceneTree
const Web3DBudget=preload("res://scenes/web_3d_budget.gd")
var checks:=0
var failures:Array[String]=[]
func expect(ok:bool,note:String) -> void:
 checks+=1
 if not ok:failures.append(note)
func _initialize() -> void:run.call_deferred()
func run() -> void:
 L10n.install();ReleaseGate.preview=true
 var view:=PunchMachineView.new();root.add_child(view)
 for score:int in [40,500,900,999]:
  var result:Dictionary={"steps":12 if score==999 else 4,"details":{"score":score,"overload":score==999}}
  var before:=result.duplicate(true)
  view.begin(result,1)
  expect(view._stage.size==Vector2i(630,450),"viewport stays within1.5x")
  expect(view._stage.msaa_3d==Viewport.MSAA_2X,"MSAA capped")
  view.apply_time(PunchMachineView.HIT_AT-.01)
  expect(is_zero_approx(view._parts.hinge.rotation.x),"bag stays hung before contact")
  expect(not view.settled and view.shown_score()==0,"score hidden before punch")
  view.apply_time(PunchMachineView.HIT_AT)
  expect(absf(view._parts.hinge.rotation.x-deg_to_rad(75))<.001,"full power swings bag75degrees backward")
  var bag:=view._parts.hinge.get_node("LeatherBag") as MeshInstance3D
  var top:float=0
  for vertex:Vector3 in bag.mesh.get_faces():
   var point:Vector3=bag.global_transform*vertex
   top=maxf(top,point.y)
  expect(top<1.99,"swinging bag stays below canopy")
  view.apply_time(PunchMachineView.SETTLE_AT)
  expect(view.settled and view.shown_score()==score,"LED finishes at actual score")
  expect(view._parts.led.text=="%03d"%score,"three digit readable LED")
  expect(view._parts.sparks.visible==(score==999),"overload electricity only for jackpot")
  var pose:Transform3D=view._parts.hinge.transform
  view.apply_time(.1);view.apply_time(PunchMachineView.SETTLE_AT)
  expect(view._parts.hinge.transform==pose,"reverse seek restores hinge")
  expect(result==before,"presentation never changes result")
 view.begin({"steps":12,"details":{"score":999,"overload":true}},1)
 view.apply_time(PunchMachineView.SETTLE_AT+.04)
 var first:Array=[]
 for node:Node3D in view._parts.sparks.get_children():first.append(node.visible)
 expect(first.count(true)==1,"fault sparks fire at a single irregular source")
 view.apply_time(PunchMachineView.SETTLE_AT+.19)
 var gap:=0
 for node:Node3D in view._parts.sparks.get_children():gap+=int(node.visible)
 expect(gap==0,"fault bursts have uneven silent gaps")
 view.apply_time(PunchMachineView.SETTLE_AT+.27)
 var later:Array=[]
 for node:Node3D in view._parts.sparks.get_children():later.append(node.visible)
 expect(later!=first and later.count(true)==1,"next spark uses a different cabinet seam")
 expect(view._parts.smoke.visible,"overload emits rising smoke")
 var puff:Node3D=view._parts.smoke.get_child(0)
 var smoke_pose:=puff.transform
 view.apply_time(PunchMachineView.SETTLE_AT+.45)
 expect(puff.position.y>smoke_pose.origin.y,"smoke rises from cabinet")
 view.apply_time(.1);view.apply_time(PunchMachineView.SETTLE_AT+.27)
 expect(puff.transform==smoke_pose,"reverse seek restores smoke and bursts")
 view.begin({"steps":4,"details":{"score":400,"overload":false}},1)
 view.apply_time(1.2)
 expect(not view._parts.smoke.visible and not view._parts.sparks.visible,"regular result resets all fault effects")
 view.begin({"steps":12,"details":{"score":999,"overload":true}},1)
 view.apply_time(PunchMachineView.SETTLE_AT+.10)
 expect(view._parts.led_cuts.visible,"overload briefly breaks digit signal")
 expect(view._parts.led.text=="999","glitch preserves actual score digits")
 var broken_x:float=view._parts.led_cuts.position.x
 expect(is_equal_approx(broken_x,-.36),"first fault touches only middle digit")
 expect((view._parts.led_cuts.get_child(0) as MeshInstance3D).get_aabb().size.x<.13,"missing stroke remains within one digit")
 view.apply_time(PunchMachineView.SETTLE_AT+.37)
 expect(view._parts.led_cuts.position.x<broken_x,"later fault touches only one different digit")
 view.apply_time(PunchMachineView.SETTLE_AT+.10)
 var glitch_pose:Vector3=view._parts.led.position
 view.apply_time(PunchMachineView.SETTLE_AT+.15)
 expect(not view._parts.led_cuts.visible,"LED recovers between brief glitches")
 view.apply_time(.1);view.apply_time(PunchMachineView.SETTLE_AT+.10)
 expect(view._parts.led.position==glitch_pose,"digit glitch reverse seeks deterministically")
 view.begin({"steps":4,"details":{"score":500,"overload":false}},1);view.apply_time(PunchMachineView.SETTLE_AT+.10)
 expect(not view._parts.led_cuts.visible,"normal scores have no display fault")
 for name:String in ["SculptedLeatherShell","FoldedThumb","PaddedWristBand","WristPiping","LeatherSeam0"]:
  expect(view._parts.glove.has_node(name),"glove silhouette and construction includes "+name)
 var tris:=0
 for node:Node in view._root.find_children("*","MeshInstance3D",true,false):tris+=(node as MeshInstance3D).mesh.get_faces().size()/3
 expect(tris<=6000,"model fits L6000 triangle budget")
 view.apply_time(1.3);expect(not view._parts.glove.visible,"glove clears after impact")
 Web3DBudget.park(view);expect(view._stage.size==Vector2i(32,32),"inactive 3D viewport parks")
 Web3DBudget.restore(view);expect(view._stage.size==Vector2i(630,450),"cached viewport restores")
 view.free()
 var presenter:=RollPresenter.new();root.add_child(presenter)
 presenter.play(&"DICE_PUNCH",{"steps":12,"details":{"score":999,"overload":true}});presenter.set_process(false)
 presenter._update(.2);expect(presenter._punch_view!=null,"actual presenter uses3D view")
 presenter._update(1.0);expect(presenter._punch_view.shown_score()==999,"presenter publishes same score")
 presenter.cancel();presenter.release_views();presenter.queue_free();await process_frame
 for failure:String in failures:printerr("PUNCH_3D_FAIL ",failure)
 if failures.is_empty():print("PUNCH_3D_OK ",checks," checks; ",tris," triangles")
 quit(0 if failures.is_empty() else 1)
