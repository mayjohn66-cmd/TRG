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
var _shakes := 0
var _prop_button: Button
var _tab_button: Button
const HINT_ART := {
	&"DICE_CROC": "press_tooth", &"DICE_FUKUBIKI": "turn_crank",
	&"DICE_SODA": "shake_can", &"DICE_KARAOKE": "sing_mic"}
var _hint_plate: Panel
var _hint_icon: TextureRect
## 꺼내기(1.4.0): 화면을 어둡게 가리지 않고 판 위(board_center)에 내려놓은 채로 다룬다.
var on_board := false
var board_center := Vector2(INF, INF)

func setup(id: StringName, pressed: Array = [], accumulated: int = 0, stage_state: Dictionary = {}) -> void:
	tool_id = id
	_shakes = int(stage_state.get("shakes", 0))
	_pressed = pressed.duplicate()
	set_meta("accumulated", accumulated)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if on_board:
		mouse_filter = Control.MOUSE_FILTER_IGNORE  # 판 위에 놓인 도구 밖은 그대로 보인다
	else:
		var dim := ColorRect.new()
		dim.color = JudgmentTableStyle.DIM
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dim)
	_panel = Panel.new()
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if on_board else JudgmentTableStyle.surface())  # 꺼낸 도구는 창 없이 판 위에 놓인다
	add_child(_panel)
	view = V140ToolView.new()
	_panel.add_child(view)
	view.begin(tool_id, {"details": {"teeth": _pressed, "shakes": _shakes}, "steps": 0, "can_continue": true})
	_camera = view._stage.get_camera_3d()
	_wide = _camera.transform
	if tool_id == &"DICE_CROC":
		_camera.position = Vector3(0, 6.5, 5)
		_camera.look_at(Vector3(0, .72, .75))
		_input_size = 1.4
		view._parts["jaw"].rotation.x = -1.0
		# Preview must not animate the last previously pressed tooth a second time.
		if not _pressed.is_empty(): view._parts["teeth"][_pressed.back()].position.y -= .22
	elif tool_id == &"DICE_FUKUBIKI":
		_camera.position = Vector3(0, 2.2, 7)
		_camera.look_at(Vector3(0, 1.58, .65))
		_input_size = 2.3
	else:
		_input_size = 4.2
		if tool_id == &"DICE_SODA":
			_camera.look_at(Vector3(0, 1.1, 0))
			_input_size = 3.4
		elif tool_id == &"DICE_KARAOKE":
			_camera.position = Vector3(.7, 2.6, 7)
			_camera.look_at(Vector3(.3, 1.3, 0))
			_input_size = 3.8
			_wide = _camera.transform
		_show_idle()
	_input_pose = _camera.transform
	_camera.size = _input_size
	_title = _label(24)
	_title.text = L10n.t({&"DICE_CROC":"악어 룰렛", &"DICE_FUKUBIKI":"후쿠비키 추첨기", &"DICE_SODA":"탄산캔 흔들어 따기", &"DICE_KARAOKE":"노래방 점수판"}.get(tool_id, ""))
	_caption = _label(18)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.minimum_size_changed.connect(_layout.call_deferred)
	_hint_plate = Panel.new()
	_hint_plate.name = "ToolInstruction"
	_hint_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_plate.add_theme_stylebox_override("panel", UiSkin.surface(Color("fff8e5"), Color("a9bc85"), 1, 16, 2, 12))
	_panel.add_child(_hint_plate)
	_panel.move_child(_hint_plate, _caption.get_index())
	_hint_icon = TextureRect.new()
	_hint_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_hint_icon.texture = TextureCache.fetch("res://assets/ui/trickcal/tool_controls_v01/%s.png" % HINT_ART[tool_id])
	_hint_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hint_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hint_plate.add_child(_hint_icon)
	_caption.add_theme_color_override("font_color", Color("285640"))
	_caption.add_theme_color_override("font_outline_color", Color("fff8e5"))
	_caption.add_theme_constant_override("outline_size", 1)
	_cancel = _button("취소", func() -> void:
		if not committed: canceled.emit())
	_stop = _button("멈추고 이동 확정", func() -> void: _commit(&"stop", {}))
	_turn = _button("손잡이 돌리기", func() -> void: _commit(&"roll", {}))
	if tool_id in [&"DICE_SODA", &"DICE_KARAOKE"]:
		_turn.text = L10n.t("흔들기" if tool_id == &"DICE_SODA" else "노래 부르기")
		_prop_button = _hit_button(_turn.text, func() -> void: _commit(&"roll", {}))
		if tool_id == &"DICE_SODA":
			_tab_button = _hit_button(L10n.t("따기"), func() -> void: _commit(&"stop", {}))
	if tool_id == &"DICE_CROC":
		for i: int in ToolCrocRoulette.TEETH:
			var button := Button.new()
			button.tooltip_text = L10n.tf("%d번 이빨", [i + 1])
			button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
			button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
			_style_hit_target(button)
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
	if on_board:
		_panel.size = Vector2(minf(size.x - 24, 720), minf(size.y - 24, 440))
		if board_center.is_finite():
			_panel.position = (board_center - _panel.size / 2).clamp(Vector2(12, 12), size - _panel.size - Vector2(12, 12))
	var controls_width := 220.0
	var centered := on_board and revealing  # 판 위 결과: 버튼 줄이 빠지니 소품과 문구를 가운데로 모은다
	var area := Vector2(_panel.size.x - (32.0 if centered else controls_width + 32), _panel.size.y - (124.0 if centered else 74.0))
	var factor := minf(area.x / V140ToolView.SIZE.x, area.y / V140ToolView.SIZE.y)
	if tool_id == &"DICE_CROC" and not revealing:
		_input_size = 3.8 if on_board else (2.15 if factor >= 1.3 else 1.4)  # 판 위에서는 악어 머리 전체가 보이게
		_camera.size = _input_size
	view.scale = Vector2.ONE * factor
	view.position = Vector2(16, 58) + (area - V140ToolView.SIZE * factor) / 2
	_title.position = Vector2(20, 12)
	_title.size = Vector2(_panel.size.x - 40, 38)
	var x := _panel.size.x - controls_width - 16
	_caption.position = Vector2(x, 64)
	_caption.size = Vector2(controls_width, maxf(72, _panel.size.y - 248))
	_turn.position = Vector2(x, _panel.size.y - 164)
	_stop.position = _turn.position
	if tool_id == &"DICE_SODA":
		_caption.size.y = maxf(48, _panel.size.y - 288)
		_turn.position.y = _panel.size.y - 204
		_stop.position.y = _panel.size.y - 140
	_cancel.position = Vector2(x, _panel.size.y - (76 if tool_id == &"DICE_SODA" else 88))
	if revealing: _caption.size.y = _panel.size.y - 84
	if centered:
		_caption.position = Vector2(16, view.position.y + V140ToolView.SIZE.y * factor + 4)
		_caption.size = Vector2(_panel.size.x - 32, 52)
	for button: Button in [_stop, _turn, _cancel]: button.size = Vector2(controls_width, 52)
	_layout_hint(x, controls_width)
	_place_teeth()
	_place_prop_buttons()

func _layout_hint(x: float, width: float) -> void:
	if _hint_plate == null: return
	_hint_plate.visible = not revealing
	_caption.add_theme_color_override("font_color", JudgmentTableStyle.TEXT if revealing else Color("285640"))
	_caption.add_theme_color_override("font_outline_color", Color.BLACK if revealing else Color("fff8e5"))
	_caption.add_theme_constant_override("outline_size", 4 if revealing else 1)
	if revealing: return
	# Keep the original panel, model and button rectangles. Only the existing
	# instruction column gets a backing and a compact, text-free action drawing.
	var height := maxf(60, _turn.position.y - 80)
	_hint_plate.position = Vector2(x, 64)
	_hint_plate.size = Vector2(width, height)
	_hint_icon.visible = height >= 112
	if not _hint_icon.visible:
		_caption.position = _hint_plate.position + Vector2(12, 8)
		_caption.size = Vector2(width - 24, height - 16)
		return
	var icon_side := minf(64, maxf(28, height - 88))
	var text_height := minf(height - icon_side - 28, 60)
	var group_height := icon_side + 12 + text_height
	var top := maxf(8, (height - group_height) / 2)
	_hint_icon.position = Vector2((width - icon_side) / 2, top)
	_hint_icon.size = Vector2.ONE * icon_side
	_caption.position = _hint_plate.position + Vector2(12, top + icon_side + 12)
	_caption.size = Vector2(width - 24, text_height)

func _style_hit_target(button: Button) -> void:
	var hover := UiSkin.surface(Color(1, .95, .65, .16), Color("d7bc6b"), 2, 22)
	var pressed := UiSkin.surface(Color(.18, .36, .22, .28), Color("426b40"), 2, 22)
	pressed.shadow_size = 3
	pressed.shadow_color = Color(0, 0, 0, .22)
	pressed.shadow_offset = Vector2(0, -1)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)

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

func _hit_button(tip: String, callback: Callable) -> Button:
	var button := Button.new()
	button.tooltip_text = tip
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	_style_hit_target(button)
	button.pressed.connect(callback)
	_panel.add_child(button)
	return button

func _place_prop_buttons() -> void:
	if _prop_button == null: return
	var center: Vector3 = view._parts["can"].to_global(Vector3(0,.72,0)) if tool_id == &"DICE_SODA" else view._parts["mic"].to_global(Vector3(0,.72,0))
	_prop_button.size = Vector2(72, 100) * maxf(.7, view.scale.x)
	_prop_button.position = project(center) - _prop_button.size / 2
	if _tab_button != null:
		_tab_button.size = Vector2(52,52)
		_tab_button.position = project(view._parts["tab_grip"].global_position) - _tab_button.size / 2

func _show_idle() -> void:
	if tool_id == &"DICE_SODA": view.apply_time(.45)
	elif tool_id == &"DICE_KARAOKE":
		view.apply_time(0)
		for wave: Node3D in view._parts["waves"]: wave.visible = false

func _commit(action: StringName, params: Dictionary) -> void:
	if committed or revealing: return
	if action == &"stop":
		if tool_id == &"DICE_SODA":
			if _shakes == 0:
				action = &"roll"
				params = {"open": true}
		elif tool_id != &"DICE_CROC" or _pressed.is_empty(): return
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
	if _prop_button != null: _prop_button.disabled = true
	if _tab_button != null: _tab_button.disabled = true
	if revealing:
		for button: Button in [_turn, _stop, _cancel]: button.hide()
		_layout()

func _unlock() -> void:
	committed = false
	revealing = false
	_return_clock = -1
	_cancel.disabled = false
	_cancel.show()
	_stop.visible = tool_id in [&"DICE_CROC", &"DICE_SODA"]
	_stop.disabled = _pressed.is_empty()
	_turn.visible = tool_id != &"DICE_CROC"
	_turn.disabled = false
	if _prop_button != null: _prop_button.disabled = false
	if _tab_button != null: _tab_button.disabled = false
	if tool_id == &"DICE_SODA":
		_stop.disabled = false
		_stop.text = L10n.tf("따기 (%d칸)", [ToolSodaShake.BASE_STEPS + ToolSodaShake.STEPS_PER_SHAKE * _shakes])
	for i: int in teeth.size():
		teeth[i].disabled = _pressed.has(i)
		teeth[i].visible = not _pressed.has(i)
	match tool_id:
		&"DICE_CROC": _caption.text = L10n.tf("이빨 선택 · 누적 %d칸", [int(get_meta("accumulated", 0))])
		&"DICE_FUKUBIKI": _caption.text = L10n.t("손잡이를 눌러 돌리세요.")
		&"DICE_SODA": _caption.text = L10n.tf("%d회 흔듦 · 누적 %d칸", [_shakes, ToolSodaShake.BASE_STEPS + ToolSodaShake.STEPS_PER_SHAKE * _shakes])
		&"DICE_KARAOKE": _caption.text = L10n.t("마이크를 눌러 노래하세요.")
	if _title != null: _layout()  # 입력으로 복귀하면 안내판·버튼과 결과 라벨 배치도 함께 복원한다.


func start_result(result: Dictionary, pace: float = 1.0) -> void:
	committed = true
	revealing = true
	result_done = false
	_result = result.duplicate(true)
	_clock = 0
	_pace = 1.0 / maxf(pace, .1)
	_cashout = tool_id == &"DICE_CROC" and bool(result.get("details", {}).get("voluntary", false))
	_duration = .85 if _cashout else float(V140ToolView.TOTAL[tool_id]) + .35
	if tool_id == &"DICE_SODA" and bool(result.get("can_continue", false)): _duration = 1.3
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
	_shakes = int(_result.get("details", {}).get("shakes", _shakes))
	_return_clock = 0

func _process(delta: float) -> void:
	if view == null: return
	if _return_clock >= 0:
		_return_clock += delta * _pace
		var p := smoothstep(0, .24, _return_clock)
		_camera.transform = _wide.interpolate_with(_input_pose, p)
		_camera.size = lerpf(4.2, _input_size, p)
		if tool_id == &"DICE_CROC": view._parts["jaw"].rotation.x = lerpf(-.4, -1, p)
		if p >= 1: _unlock()
	elif revealing and not result_done:
		_clock += delta * _pace
		if not _cashout: view.apply_time(_clock)
		var p := smoothstep(0, .25 if tool_id == &"DICE_CROC" else .8, _clock)
		_camera.transform = _input_pose.interpolate_with(_wide, p)
		_camera.size = lerpf(_input_size, _input_size if tool_id == &"DICE_KARAOKE" else 4.2, p)
		if tool_id == &"DICE_CROC" and not _cashout:
			view._parts["jaw"].rotation.x = lerpf(-1, view._parts["jaw"].rotation.x, p)
		elif tool_id == &"DICE_FUKUBIKI":
			view._parts["drum"].rotation.z = lerpf(-_release_angle, -TAU * 2.5, smoothstep(.05, .8, _clock))
		if _cashout or view.settled:
			_caption.text = V140ToolView.caption(tool_id, _result.get("details", {}), int(_result.get("steps", 0)), bool(_result.get("can_continue", false)))
		_audio.advance(_clock)
		result_done = _clock >= _duration
	_place_teeth()
	_place_prop_buttons()

func _input(event: InputEvent) -> void:
	if committed or revealing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			canceled.emit()
		elif tool_id != &"DICE_CROC" and event.keycode == KEY_SPACE:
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
