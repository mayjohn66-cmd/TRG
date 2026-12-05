## Sound timing, outcome identity, manual crank feedback and cancellation; silent Dummy driver.
extends SceneTree
var checks := 0
var failures:Array[String]=[]
func _initialize() -> void: run.call_deferred()
func expect(ok:bool,message:String) -> void:
	checks+=1
	if not ok: failures.append(message)
func run() -> void:
	L10n.install()
	ReleaseGate.preview=true
	var low := V140ToolView.sound_cues(&"DICE_KARAOKE",{"details":{"score":65}})
	expect(low[2][1]==&"karaoke_fail","low score descending cue")
	var perfect := V140ToolView.sound_cues(&"DICE_KARAOKE",{"details":{"score":100,"perfect":true}})
	expect(perfect[2][1]==&"karaoke_100","perfect score fanfare")
	for stage:int in range(1,5):
		var tooth := V140ToolView.sound_cues(&"DICE_CROC",{"details":{"presses":stage},"can_continue":true})
		expect(is_equal_approx(tooth[0][3],1.0+.07*(stage-1)),"tooth pitch rises with pressure")
		var soda := V140ToolView.sound_cues(&"DICE_SODA",{"details":{"shakes":stage},"can_continue":true})
		expect(soda.size()==1 and soda[0][1]==&"soda_shake","pending soda has no opening sound")
		expect(is_equal_approx(soda[0][3],1.0+.06*(stage-1)),"shake pitch rises")
	var opened := V140ToolView.sound_cues(&"DICE_SODA",{"details":{"voluntary":true}})
	expect(opened.size()==1 and opened[0][1]==&"soda_open","cashout opens without shaking")
	var jackpot := V140ToolView.sound_cues(&"DICE_FUKUBIKI",{"details":{"jackpot":true}})
	var rings := 0
	for cue:Array in jackpot:
		if cue[1]==&"fukubiki_bell": rings+=1
	expect(rings==3,"rainbow jackpot rings handbell three times")
	var last_variants := Sfx._last_variant.duplicate()
	seed(85379)
	var expected_random := randi()
	seed(85379)
	var probe:Array[Dictionary]=[PresentationAudio.cue(.2,&"fukubiki_spin")]
	PresentationAudio.tail(probe)
	expect(randi()==expected_random,"tail measurement consumes no global RNG")
	expect(Sfx._last_variant==last_variants,"tail measurement does not change last-played variant")
	var previous:AudioStream=Sfx._stream_for(&"fukubiki_spin")
	for i:int in 8:
		PresentationAudio.tail(probe)
		var current:AudioStream=Sfx._stream_for(&"fukubiki_spin")
		expect(current!=previous,"tail inspection preserves nonrepeating recordings")
		previous=current
	root.size=Vector2i(1366,768)
	root.content_scale_size=root.size
	var events:Array[StringName]=[]
	Sfx.test_event_observer=func(event:StringName,_db:float) -> void: events.append(event)
	var raffle := V140DirectControl.new()
	raffle.setup(&"DICE_FUKUBIKI")
	root.add_child(raffle)
	for i:int in 3: await process_frame
	raffle.set_process(false)
	expect(events.is_empty(),"idle stage is silent")
	var transform := raffle._panel.get_global_transform_with_canvas()
	var grip := transform*raffle.project(raffle.view._parts["crank_grip"].global_position)
	var pivot := transform*raffle.project(Vector3(0,1.58,1.33))
	raffle._pointer_press(grip,true,-1)
	raffle._pointer_move(grip)
	expect(events.is_empty(),"stationary input is silent")
	var end := pivot+(grip-pivot).rotated(.7)
	raffle._pointer_move(end)
	raffle._pointer_move(end)
	expect(events==[&"fukubiki_spin"],"one ratchet sound per crossed step, no stationary repeat")
	raffle._pointer_press(end,false,-1)
	raffle.start_result({"steps":20,"details":{"ball":"rainbow","jackpot":true}},.25)
	expect(raffle._input_audio._cues.is_empty() and raffle._input_audio._players.is_empty(),"release cancels manual audio before result")
	var final_sound:AudioStream=Sfx._stream_for(&"fukubiki_bell")
	expect(raffle._duration/raffle._pace>=1.85/raffle._pace+final_sound.get_length(),"fast result waits for last bell tail")
	raffle.hide()
	expect(raffle._audio._cues.is_empty(),"hiding cancels pending result sounds")
	raffle.queue_free()
	await process_frame
	var motion := V140CardMotion.new()
	root.add_child(motion)
	motion.play(&"copy",Vector2.ZERO,Vector2.ONE,.1)
	expect(motion.duration>=PresentationAudio.tail(V140CardMotion.cues(&"copy"),.1),"fast card playback retains effect tail")
	motion.cancel()
	expect(motion._audio._cues.is_empty(),"card skip cancels remaining cues")
	motion.queue_free()
	await process_frame
	Sfx.test_event_observer=Callable()
	for failure:String in failures: printerr("V140_AUDIO_INTERACTION_FAIL ",failure)
	print("V140_AUDIO_INTERACTION: %d checks, %d failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
