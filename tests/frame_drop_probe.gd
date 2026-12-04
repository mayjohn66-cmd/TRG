## 갑작스러운 프레임 드랍 찾기 (CI에서 돌리지 않는다, 1.4.0 점검).
## 컴퓨터 4명이 연출을 켠 판을 두며, 직전 30프레임 중앙값의 2.5배(그리고 50ms)를 넘는 프레임을 드랍으로 적는다.
## 드랍마다 직전 사건 3개와 그 프레임에 새로 붙은 노드 종류(무엇을 만들다 멈췄는지)를 함께 찍는다.
##   그리기 포함: SECS=240 xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --path . -s res://tests/frame_drop_probe.gd
##   코드만:     ABS=40 SECS=200 godot --headless --audio-driver Dummy --path . -s res://tests/frame_drop_probe.gd   (ABS=절대 기준 ms)
extends SceneTree
var board: MainBoard
var events: Array[String] = []
var added: Dictionary = {}
var hist: Array[float] = []
var drops: Array = []
var last := 0
var start := 0
var frames := 0
var limit_ms := maxi(int(OS.get_environment("SECS")), 30) * 1000
var abs_ms := float(OS.get_environment("ABS"))
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	root.size = Vector2i(1366, 768)
	board = (load("res://scenes/main_board.tscn") as PackedScene).instantiate()
	root.add_child(board)
	await process_frame
	board._bot.bot_players.assign([1, 2, 3, 4] as Array[int])
	board._bot.set_enabled(true)
	board.ai_mode = true
	Engine.time_scale = 2.0
	board.manager.event_received.connect(func(kind: StringName, data: Dictionary) -> void:
		var extra := ""
		if data.has("card_id"): extra = ":" + str(data["card_id"])
		elif data.has("result"): extra = ":" + str((data["result"] as Dictionary).get("tool_id", ""))
		elif data.has("augment_id"): extra = ":" + str(data["augment_id"])
		events.append(str(kind) + extra)
		if events.size() > 3: events.pop_front())
	node_added.connect(func(n: Node) -> void:
		var sc: Script = n.get_script()
		var key: String = sc.resource_path.get_file().get_basename() if sc != null and sc.resource_path != "" else n.get_class()
		added[key] = int(added.get(key, 0)) + 1
		if n is PanelContainer and n.get_parent() != null and board != null and board.is_ancestor_of(n):
			var p: Node = n.get_parent()
			var chain: Array = []
			while p != null and p != board and chain.size() < 4:
				chain.append(str(p.name) + "(" + (p.get_script().resource_path.get_file() if p.get_script() else p.get_class()) + ")")
				p = p.get_parent()
			added["@" + "/".join(PackedStringArray(chain))] = int(added.get("@" + "/".join(PackedStringArray(chain)), 0)) + 1)
	start = Time.get_ticks_msec()
	last = Time.get_ticks_usec()
func _process(_d: float) -> bool:
	if board == null: return false
	var now := Time.get_ticks_usec()
	var dt := (now - last) / 1000.0
	last = now
	frames += 1
	if frames > 30:
		var sorted := hist.duplicate(); sorted.sort()
		var med: float = sorted[sorted.size() / 2]
		if (abs_ms > 0.0 and dt > abs_ms) or (abs_ms <= 0.0 and dt > med * 2.5 and dt > 50.0):
			var top := added.keys(); top.sort_custom(func(a, b): return added[a] > added[b])
			var parts: Array = []
			for k in top.slice(0, 9): parts.append("%s×%d" % [k, added[k]])
			drops.append({"ms": dt, "med": med, "r": board.state.round_number if board.state else 0, "ev": " > ".join(PackedStringArray(events)), "new": ", ".join(PackedStringArray(parts)), "f": frames})
	hist.append(dt)
	if hist.size() > 30: hist.pop_front()
	added.clear()
	if board.manager.is_game_over or Time.get_ticks_msec() - start > limit_ms:
		drops.sort_custom(func(a, b): return a.ms > b.ms)
		print("DROPS ", drops.size(), " frames=", frames)
		for d in drops.slice(0, 30):
			print("DROP %dms (med %d) f%d R%d | %s | new: %s" % [d.ms, d.med, d.f, d.r, d.ev, d.new])
		return true
	return false
