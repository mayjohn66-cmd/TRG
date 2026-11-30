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
	for kind: StringName in V140Cutin.DURATIONS:
		var cutin := V140Cutin.new()
		root.add_child(cutin)
		cutin.play(kind, "부가 글", 1.0)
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
	await process_frame
	for failure: String in failures:
		printerr("V140_CUTIN_FAIL ", failure)
	if failures.is_empty():
		print("V140_CUTIN_OK: %d checks" % checks)
	quit(0 if failures.is_empty() else 1)
