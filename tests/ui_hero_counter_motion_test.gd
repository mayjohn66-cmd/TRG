## Counter animation must never move its layout anchor or survive a reset.
extends SceneTree
var checks := 0
var failures: Array[String] = []

func _initialize() -> void: run.call_deferred()
func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok: failures.append(note)

func advance(counter: HeroStepCounter, seconds: float) -> void:
	for clock: Tween in [counter._tween,counter._shake_tween,counter._delta_tween]:
		if clock != null and clock.is_valid():
			clock.pause()
			clock.custom_step(seconds)

func result(value: int, fail: bool = false, full: bool = false) -> Dictionary:
	return {"tool_id":&"DICE_SODA","steps":value,"details":{"shakes":2,"burst":fail,"lost":8 if fail else 0,"full":full},"can_continue":not fail and not full,"ends_turn":fail}

func run() -> void:
	var counter := HeroStepCounter.new()
	root.add_child(counter)
	for pace: float in [0.5,1.0,2.0]:
		counter.reset()
		counter.position = HeroStepCounter.POSITION
		counter.present(result(8),1,"a",pace,false)
		counter.present(result(0,true),1,"a",pace,true)
		advance(counter,0.05*pace)
		check(counter.position == HeroStepCounter.POSITION,"failure never changes the layout anchor")
		check(not counter._face.position.is_equal_approx(Vector2.ZERO),"failure visibly shakes the face")
		counter.hide_now()
		check(counter._face.position == Vector2.ZERO and counter._face.scale == Vector2.ONE,"interrupted failure restores its face")
		check(counter.position == HeroStepCounter.POSITION,"hiding cannot leave a shifted counter")
		counter.present(result(3),1,"b",pace,true)
		advance(counter,0.05*pace)
		var old := counter._tween
		counter.present(result(6),1,"b",pace,false)
		check(old == null or not old.is_valid(),"instant result cancels previous animation")
		check(counter.steps == 6 and counter._number.text == "6","resolved value is displayed immediately")
		check(counter._face.scale == Vector2.ONE and not counter._delta.visible,"instant result has no stale scale or delta")
		await process_frame
		await process_frame
		check(counter._face.scale == Vector2.ONE,"old animation cannot restart on later frames")
		counter.present(result(0,true),1,"b",pace,true)
		advance(counter,0.05*pace)
		counter.position = Vector2(910,110)
		advance(counter,0.4*pace)
		check(counter.position == Vector2(910,110) and counter._face.position == Vector2.ZERO,"relayout during a shake retains the new anchor")
		counter.reset()
		counter.present(result(0,true),1,"c",pace,true)
		advance(counter,0.05*pace)
		check(counter._face.position != Vector2.ZERO,"first visible failure also shakes")
		advance(counter,0.39*pace)
		check(counter._delta.visible,"loss badge remains readable before its endpoint")
		advance(counter,0.02*pace)
		check(not counter._delta.visible,"delta finishes within the specified 0.45 seconds")
		counter.reset()
		counter.present(result(14),1,"d",pace,false)
		counter.present(result(14,false,true),1,"d",pace,true)
		advance(counter,0.07*pace)
		check(counter.steps == 14 and counter._face.scale.x > 1.0,"maximum confirmation reacts even with zero numeric delta")
		advance(counter,0.2*pace)
		check(counter._face.scale.is_equal_approx(Vector2.ONE),"confirmation returns to normal scale")
		counter.reset()
		counter.present(result(3),1,"e",pace,true,100)
		advance(counter,0.05*pace)
		var scale_before := counter._face.scale
		counter.present(result(3),1,"e",pace,true,100)
		check(counter._face.scale == scale_before,"duplicate serial cannot restart the pop")
	counter.reset()
	var again := {"tool_id":&"YUT","steps":4,"details":{"face":4},"reroll":true}
	counter.present(again,1,"repeat",1.0,false,201)
	counter.present(again,1,"repeat",1.0,true,202)
	advance(counter,0.07)
	check(counter.steps == 4 and counter.chips == [4,4] and counter._face.scale.x>1.0,"same-valued bonus roll still visibly acknowledges its new result")
	counter.free()
	for failure: String in failures: printerr("HERO_COUNTER_MOTION_FAIL ",failure)
	if failures.is_empty(): print("HERO_COUNTER_MOTION_OK ",checks)
	quit(0 if failures.is_empty() else 1)
