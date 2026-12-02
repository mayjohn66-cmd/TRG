extends SceneTree
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var pawn:=PlayerPawn.new();pawn.kind=GameEnums.PawnKind.CHESS;pawn.unit_no=3
 var cutin:=V140PawnSkillCutin.new();cutin.setup_skill(PawnArt.sprite(pawn),Color.WHITE,&"castle");root.add_child(cutin)
 cutin.set_presentation_time(.28,1.3)
 var left:=cutin._sprite.position;var right:=cutin.partner.position
 assert(cutin._sprite.size==cutin.partner.size,"equal readability")
 assert(left.x<right.x,"separate starting seats")
 cutin.set_presentation_time(.92,1.3)
 assert(cutin._sprite.position.distance_to(right)<.01,"rook reaches partner seat")
 assert(cutin.partner.position.distance_to(left)<.01,"partner reaches rook seat")
 cutin.set_presentation_time(.26+.66*.45,1.3)
 assert(cutin.partner.position.y-cutin._sprite.position.y>45,"opposing arcs distinguish crossing pieces")
 var pose:=[cutin._sprite.position,cutin.partner.position]
 cutin.set_presentation_time(.1,1.3);cutin.set_presentation_time((.26+.66*.45)*2,2.6)
 assert(pose==[cutin._sprite.position,cutin.partner.position],"seek and pace preserve swap")
 cutin.set_presentation_time(1.3,1.3)
 assert(is_zero_approx(cutin._sprite.modulate.a) and is_zero_approx(cutin.partner.modulate.a),"both exit together")
 cutin.free();print("CASTLE_SWAP_OK: 7 checks");quit()
