## 1.4.0 카드·초증강 전용 컷인 (V140Cutin): 7종 모두 그려지고, 정해진 시간 뒤 스스로 끝나며, 효과음 큐가 길이 안에 있다.
extends SceneTree

var failures: Array[String] = []
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/art/v140_cards_icons_v01.json"))
	for item: Dictionary in manifest["assets"]:
		var image: Texture2D = TextureCache.fetch("res://" + str(item["path"]))
		expect(image != null and image.get_width() <= int(item["import_limit"]) and image.get_height() <= int(item["import_limit"]), "%s: installed and budgeted" % item["path"])
	for id: StringName in V140Cutin.CARD_ART.values():
		var art: Texture2D = TextureCache.fetch(CardSkin.art_path(id))
		expect(art != null and art.get_width() <= 640, "%s: shared card/detail art within web budget" % id)
	var board := MainBoard.new()
	board.state = GameState.new()
	board.state.setup([1, 2], 717)
	board.ai_mode = true
	board.local_player_id = 1
	var trap := TrapMimic.new(1)
	var original_rng := board.state.rng.state
	expect(not board._mimic_disguised(trap), "installer sees Eru")
	expect(board._trap_icon(trap).resource_path.ends_with("/TRP_12.png"), "installer gets Eru asset")
	board.local_player_id = 2
	expect(board._mimic_disguised(trap), "opponent retains supply disguise")
	expect(board._trap_icon(trap).resource_path.ends_with("/SUPPLY_BOX.png"), "opponent gets supply icon")
	board.ai_mode = false
	expect(board._mimic_disguised(trap), "shared screen conceals identity")
	expect(board.state.rng.state == original_rng, "art routing does not consume gameplay RNG")
	board.free()
	for kind: StringName in V140Cutin.DURATIONS:
		var cutin := V140Cutin.new()
		root.add_child(cutin)
		cutin.play(kind, "부가 글", 1.0)
		if V140Cutin.CARD_ART.has(kind):
			expect(cutin._art != null, "%s: illustrated cutin loaded" % kind)
		expect(not cutin.complete and cutin.visible, "%s: 재생 시작" % kind)
		expect(L10n.t(str(V140Cutin.TITLES[kind])) != "", "%s: 제목" % kind)
		for cue: Dictionary in V140Cutin.sound_cues(kind):
			expect(float(cue["at"]) < float(V140Cutin.DURATIONS[kind]), "%s: 효과음이 컷인 안에서 난다" % kind)
		for step: int in 8:
			cutin.seek(float(V140Cutin.DURATIONS[kind]) * step / 8.0)
			await process_frame
		cutin.seek(0.0)
		var frames := 0
		while not cutin.complete and frames < 400:
			await process_frame
			frames += 1
		expect(cutin.complete and not cutin.visible, "%s: 스스로 끝난다 (%d프레임)" % [kind, frames])
		cutin.queue_free()
	var cancelled := V140Cutin.new()
	root.add_child(cancelled)
	cancelled.play(&"trap_mimic", "", 0.5)
	cancelled.seek(0.2)
	cancelled.cancel()
	expect(cancelled.complete and not cancelled.visible and not cancelled.is_processing(), "skip cancels art and sound timeline")
	cancelled.play(&"emp")
	expect(cancelled.visible and not cancelled.complete, "replaying cancelled cutin resets visibility")
	cancelled.cancel()
	cancelled.queue_free()
	await process_frame
	for failure: String in failures:
		printerr("V140_CUTIN_FAIL ", failure)
	if failures.is_empty():
		print("V140_CUTIN_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)
