## Runtime coverage of every registered stream, new tool outcomes, card/augment/skill cues,
## and the once-only blind-stopwatch transition. Audio device must be Dummy.
extends SceneTree
var checks := 0
var failures: Array[String] = []
var streams: Dictionary = {}
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, text: String) -> void:
	checks += 1
	if not ok: failures.append(text)
func sound(event: StringName) -> void:
	var canonical: StringName = Sfx.ALIASES.get(event, event)
	expect(Sfx.CURATED.FILES.has(canonical), "curated sound present: " + String(event))
	var stream := Sfx._stream_for(event)
	expect(stream is AudioStreamOggVorbis and stream.get_length() > 0, "nonempty OGG: " + String(event))
	if stream != null: streams[String(event)] = stream.get_length()
func cues(plan: Array) -> void:
	expect(not plan.is_empty(), "effect has sound cues")
	for entry: Variant in plan:
		sound(StringName(entry.event) if entry is Dictionary else StringName(entry[1]))
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	for event: StringName in Sfx.EVENTS: sound(event)
	for event: StringName in Sfx.SYNTH:
		# These two retired Jack-o-lantern effects intentionally have no playback call.
		if event not in [&"pumpkin_gather", &"lantern_burst"]:
			expect(Sfx.CURATED.FILES.has(event), "active synthesis has exported OGG: " + String(event))
	for kind: StringName in V140CardMotion.TIMES: cues(V140CardMotion.cues(kind))
	for kind: StringName in V140AugmentMotion.TIMES: cues(V140AugmentMotion.cues(kind))
	for kind: StringName in V140Cutin.DURATIONS: cues(V140Cutin.sound_cues(kind))
	for skill: StringName in V140PawnSkillCutin.SKILLS: cues(V140PawnSkillCutin.sound_cues(skill))
	for tool: StringName in [&"DICE_CROC", &"DICE_SODA", &"DICE_FUKUBIKI", &"DICE_KARAOKE"]:
		for exceptional: bool in [false, true]:
			cues(V140ToolView.sound_cues(tool, {"details": {"bitten": exceptional, "burst": exceptional, "jackpot": exceptional, "perfect": exceptional}, "can_continue": false}))
	for law: String in ["LAW_10", "LAW_11"]:
		cues(PresentationAudio.victory_plan(law, 0.0, -1.0, false))
	for broken: bool in [false, true]:
		var punch := PunchMachineView.sound_cues({"details": {"overload": broken}, "steps": 6})
		cues(punch)
		expect(punch[1][1] == (&"punch_fault" if broken else &"good"), "punch success and overload cues covered")
	var events: Array[StringName] = []
	Sfx.test_event_observer = func(event: StringName, _db: float) -> void: events.append(event)
	var stopwatch := DuelStopwatchStage.new()
	root.add_child(stopwatch)
	stopwatch.start()
	stopwatch.sync_clock(1.99)
	expect(events.is_empty(), "no blind cue before boundary")
	stopwatch.sync_clock(2.0)
	stopwatch.sync_clock(2.01)
	stopwatch.sync_clock(7.0)
	expect(events.count(&"stopwatch_hide") == 1, "blind cue once at 2s")
	stopwatch.show_result({"picks": {1: 500}})
	stopwatch.sync_clock(8.0)
	expect(events.count(&"stopwatch_hide") == 1, "no cue during result")
	stopwatch.start()
	stopwatch.sync_clock(2.0)
	expect(events.count(&"stopwatch_hide") == 2, "replay resets cue")
	stopwatch.cancel()
	stopwatch.sync_clock(2.5)
	stopwatch.sync_clock(3.0)
	expect(events.count(&"stopwatch_hide") == 2, "cancel suppresses late cue")
	stopwatch.queue_free()
	Sfx.test_event_observer = Callable()
	var report := {"registered": Sfx.EVENTS.size(), "streams": streams, "checks": checks, "failures": failures, "new_ogg": ["augment_snap", "mobilize_call", "stopwatch_hide"]}
	var target := OS.get_environment("V140_AUDIO_REPORT")
	if target != "":
		var file := FileAccess.open(target, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  "))
	for text: String in failures: printerr("V140_AUDIO_FAIL ", text)
	print("V140_AUDIO: %d checks, %d streams, %d failures" % [checks, streams.size(), failures.size()])
	quit(0 if failures.is_empty() else 1)
