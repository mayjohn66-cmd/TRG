## Direct input and result share one viewport. The engine alone chooses outcomes.
class_name V140DirectControl
extends Control

signal action_requested(action: StringName, params: Dictionary)
signal canceled

var tool_id: StringName
var turn_key := ""
var committed := false
var revealing := false
var result_done := false
var view: V140ToolView
var teeth: Array[Button] = []
var _pressed: Array = []
var _panel: Panel
var _title: Label
var _caption: Label
var _stop: Button
var _cancel: Button
var _turn: Button
var _camera: Camera3D
var _wide: Transform3D
var _input_pose: Transform3D
var _input_size := 1.6
var _clock := 0.0
var _duration := 1.3
var _pace := 1.0
var _result: Dictionary
var _audio := PresentationAudio.new()
var _dragging := false
var _pointer := -2
var _start := Vector2.ZERO
var _last_angle := 0.0
var _drag_angle := 0.0
var _release_angle := 0.0
var _cashout := false
var _return_clock := -1.0

func setup(id: StringName, pressed: Array = [], accumulated: int = 0) -> void:
	tool_id = id
	_pressed = pressed.duplicate()
	set_meta("accumulated", accumulated)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = JudgmentTableStyle.DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", JudgmentTableStyle.surface())
	add_child(_panel)
	view = V140ToolView.new()
	_panel.add_child(view)
	view.begin(tool_id, {"details": {"teeth": _pressed}, "steps": 0})
	_camera = view._stage.get_camera_3d()
	_wide = _camera.transform
	if tool_id == &"DICE_CROC":
		_camera.position = Vector3(0, 6.5, 5)
		_camera.look_at(Vector3(0, .72, .75))
		_input_size = 1.4
		view._parts["jaw"].rotation.x = -1.0
		# Preview must not animate the last previously pressed tooth a second time.
		if not _pressed.is_empty(): view._parts["teeth"][_pressed.back()].position.y -= .22
	else:
		_camera.position = Vector3(0, 2.2, 7)
		_camera.look_at(Vector3(0, 1.58, .65))
		_input_size = 2.3
	_input_pose = _camera.transform
	_camera.size = _input_size
	_title = _label(24)
	_title.text = L10n.t("악어 룰렛" if tool_id == &"DICE_CROC" else "후쿠비키 추첨기")
	_caption = _label(18)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.minimum_size_changed.connect(_layout.call_deferred)
	_cancel = _button("취소", func() -> void:
		if not committed: canceled.emit())
	_stop = _button("멈추고 이동 확정", func() -> void: _commit(&"stop", {}))
	_turn = _button("손잡이 돌리기", func() -> void: _commit(&"roll", {}))
	if tool_id == &"DICE_CROC":
		for i: int in ToolCrocRoulette.TEETH:
			var button := Button.new()
			button.tooltip_text = L10n.tf("%d번 이빨", [i + 1])
			button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
			var ring := UiSkin.surface(Color(1,1,1,.10), JudgmentTableStyle.EDGE, 2, 10)
			for style: String in ["hover", "pressed", "focus"]: button.add_theme_stylebox_override(style, ring)
			button.pressed.connect(_commit.bind(&"roll", {"tooth": i}))
			_panel.add_child(button)
			teeth.append(button)
	_unlock()
	resized.connect(_layout)
	_layout()

func _label(font_size: int) -> Label:
	var item := Label.new()
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", JudgmentTableStyle.TEXT)
	item.add_theme_color_override("font_outline_color", Color.BLACK)
	item.add_theme_constant_override("outline_size", 4)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(item)
	return item

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = L10n.t(text)
	JudgmentTableStyle.button(button, 0)
	button.pressed.connect(callback)
	_panel.add_child(button)
	return button

func _layout() -> void:
	if view == null: return
	_panel.size = Vector2(minf(size.x - 24, 960), minf(size.y - 24, 580))
	_panel.position = (size - _panel.size) / 2
	var controls_width := 220.0
	var area := Vector2(_panel.size.x - controls_width - 32, _panel.size.y - 74)
	var factor := minf(area.x / V140ToolView.SIZE.x, area.y / V140ToolView.SIZE.y)
	if tool_id == &"DICE_CROC" and not revealing:
		_input_size = 2.15 if factor >= 1.3 else 1.4
		_camera.size = _input_size
	view.scale = Vector2.ONE * factor
	view.position = Vector2(16, 58) + (area - V140ToolView.SIZE * factor) / 2
	_title.position = Vector2(20, 12)
	_title.size = Vector2(_panel.size.x - 40, 38)
	var x := _panel.size.x - controls_width - 16
	_caption.position = Vector2(x, 64)
	_caption.size = Vector2(controls_width, maxf(72, _panel.size.y - 248))
	_stop.position = Vector2(x, _panel.size.y - 164)
	_turn.position = _stop.position
	_cancel.position = Vector2(x, _panel.size.y - 88)
	for button: Button in [_stop, _turn, _cancel]: button.size = Vector2(controls_width, 52)
	_place_teeth()

func project(point: Vector3) -> Vector2:
	return view.position + _camera.unproject_position(point) / Vector2(view._stage.size) * V140ToolView.SIZE * view.scale

func _place_teeth() -> void:
	var centers: Array[Vector2] = []
	for i: int in teeth.size(): centers.append(project(view._parts["teeth"][i].global_position))
	for i: int in teeth.size():
		var half := 26.0
		for j: int in teeth.size():
			if i == j or _pressed.has(j): continue
			var delta := (centers[i] - centers[j]).abs()
			half = minf(half, maxf(delta.x, delta.y) * .47)
		teeth[i].size = Vector2.ONE * half * 2
		teeth[i].position = centers[i] - teeth[i].size / 2

func _commit(action: StringName, params: Dictionary) -> void:
	if committed or revealing: return
	if action == &"stop" and (tool_id != &"DICE_CROC" or _pressed.is_empty()): return
	if params.has("tooth") and _pressed.has(int(params.tooth)): return
	committed = true
	_dragging = false
	_release_angle = _drag_angle
	_lock()
	action_requested.emit(action, params)

func _lock() -> void:
	_cancel.disabled = true
	_stop.disabled = true
	_turn.disabled = true
	for button: Button in teeth: button.disabled = true

func _unlock() -> void:
	committed = false
	revealing = false
	_return_clock = -1
	_cancel.disabled = false
	_stop.visible = tool_id == &"DICE_CROC"
	_stop.disabled = _pressed.is_empty()
	_turn.visible = tool_id == &"DICE_FUKUBIKI"
	_turn.disabled = false
	for i: int in teeth.size():
		teeth[i].disabled = _pressed.has(i)
		teeth[i].visible = not _pressed.has(i)
	_caption.text = L10n.tf("이빨을 누르세요. 누적 %d칸", [int(get_meta("accumulated", 0))]) if tool_id == &"DICE_CROC" else L10n.t("손잡이를 누르거나 시계 방향으로 돌리세요.")

func start_result(result: Dictionary, pace: float = 1.0) -> void:
	committed = true
	revealing = true
	result_done = false
	_result = result.duplicate(true)
	_clock = 0
	_pace = 1.0 / maxf(pace, .1)
	_cashout = bool(result.get("details", {}).get("voluntary", false))
	_duration = .85 if _cashout else float(V140ToolView.TOTAL[tool_id]) + .35
	_lock()
	_caption.text = ""
	if not _cashout: view.begin(tool_id, result)
	var cues: Array[Dictionary] = []
	if _cashout: cues.append(PresentationAudio.cue(.1, &"good", -6))
	else:
		for entry: Array in V140ToolView.sound_cues(tool_id, result): cues.append(PresentationAudio.cue(entry[0], entry[1], entry[2]))
	_audio.start(self, cues)

func resume_choice() -> void:
	_pressed = _result.get("details", {}).get("teeth", []).duplicate()
	set_meta("accumulated", int(_result.get("steps", 0)))
	_return_clock = 0

func _process(delta: float) -> void:
	if view == null: return
	if _return_clock >= 0:
		_return_clock += delta * _pace
		var p := smoothstep(0, .24, _return_clock)
		_camera.transform = _wide.interpolate_with(_input_pose, p)
		_camera.size = lerpf(4.2, _input_size, p)
		view._parts["jaw"].rotation.x = lerpf(-.4, -1, p)
		if p >= 1: _unlock()
	elif revealing and not result_done:
		_clock += delta * _pace
		if not _cashout: view.apply_time(_clock)
		var p := smoothstep(0, .25 if tool_id == &"DICE_CROC" else .8, _clock)
		_camera.transform = _input_pose.interpolate_with(_wide, p)
		_camera.size = lerpf(_input_size, 4.2, p)
		if tool_id == &"DICE_CROC" and not _cashout:
			view._parts["jaw"].rotation.x = lerpf(-1, view._parts["jaw"].rotation.x, p)
		elif tool_id == &"DICE_FUKUBIKI":
			view._parts["drum"].rotation.z = lerpf(-_release_angle, -TAU * 2.5, smoothstep(.05, .8, _clock))
		if _cashout or view.settled:
			_caption.text = V140ToolView.caption(tool_id, _result.get("details", {}), int(_result.get("steps", 0)), bool(_result.get("can_continue", false)))
		_audio.advance(_clock)
		result_done = _clock >= _duration
	_place_teeth()

func _input(event: InputEvent) -> void:
	if committed or revealing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			canceled.emit()
		elif tool_id == &"DICE_FUKUBIKI" and event.keycode == KEY_SPACE:
			get_viewport().set_input_as_handled()
			_commit(&"roll", {})
	if tool_id != &"DICE_FUKUBIKI": return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer_press(event.position, event.pressed, -1)
	elif event is InputEventScreenTouch:
		_pointer_press(event.position, event.pressed, event.index)
	elif event is InputEventMouseMotion and _pointer == -1:
		_pointer_move(event.position)
	elif event is InputEventScreenDrag and event.index == _pointer:
		_pointer_move(event.position)

func _pointer_press(global_point: Vector2, down: bool, id: int) -> void:
	var point := _panel.get_global_transform_with_canvas().affine_inverse() * global_point
	if down:
		if _dragging or point.distance_to(project(view._parts["crank_grip"].global_position)) > 40: return
		_dragging = true
		_pointer = id
		_start = point
		_last_angle = (point - project(Vector3(0, 1.58, 1.33))).angle()
		_drag_angle = 0
	elif _dragging and _pointer == id:
		_dragging = false
		_pointer = -2
		if point.distance_to(_start) < 12 or _drag_angle > .35:
			_commit(&"roll", {})
		else:
			_drag_angle = 0
			view._parts["drum"].rotation.z = 0
	else: return
	get_viewport().set_input_as_handled()

func _pointer_move(global_point: Vector2) -> void:
	if not _dragging: return
	var point := _panel.get_global_transform_with_canvas().affine_inverse() * global_point
	var angle := (point - project(Vector3(0, 1.58, 1.33))).angle()
	_drag_angle = clampf(_drag_angle + wrapf(angle - _last_angle, -PI, PI), 0, TAU)
	_last_angle = angle
	view._parts["drum"].rotation.z = -_drag_angle
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _dragging:
		_dragging = false
		_pointer = -2
		_drag_angle = 0
		if view != null: view._parts["drum"].rotation.z = 0

func _exit_tree() -> void:
	_audio.cancel()
