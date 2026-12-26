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
## 인형뽑기 (1.5.0): 오른쪽 선택 버튼 셋과, 상자 안 인형 위의 누르는 자리 셋.
var doll_cards: Array[Button] = []
var doll_hits: Array[Button] = []
var _pressed: Array = []
var _panel: Panel
var _title: Label
var _caption: Label
var _pill: ToolStatusPill  ## HANDOFF-091 결과 캡션 알약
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
var _input_audio := PresentationAudio.new()
var _ratchet_step := 0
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
## 꺼내기(1.4.0): 화면을 어둡게 가리지 않고 판 위(board_center)에 내려놓은 채로 다룬다.
var on_board := false
var board_center := Vector2(INF, INF)
## UX-10 (HANDOFF-096): 판 위의 악어·탄산은 [멈추고 이동 확정]을 이 자리(보드가 준 화면 가운데 아래 칸)에 둔다.
var stop_rect := Rect2()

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
	view = V150ToolView.new() if tool_id == &"DICE_CLAW" else V140ToolView.new()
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
	elif tool_id == &"DICE_CLAW":
		_input_size = _camera.size  # 크레인은 고를 때와 결과가 같은 시점이다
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
	_title.text = L10n.t({&"DICE_CROC":"악어 룰렛", &"DICE_FUKUBIKI":"후쿠비키 추첨기", &"DICE_SODA":"탄산캔 흔들어 따기", &"DICE_KARAOKE":"노래방 점수판", &"DICE_CLAW":"인형뽑기 크레인"}.get(tool_id, ""))
	_caption = _label(18)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.minimum_size_changed.connect(_layout.call_deferred)
	_pill = ToolStatusPill.new()
	_pill.visible = false
	_panel.add_child(_pill)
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
	if tool_id == &"DICE_CLAW":
		for i: int in ToolClaw.DOLLS.size():
			var spec: Array = ToolClaw.DOLLS[i]
			var steps: String = str(spec[2]) if spec[2] == spec[3] else "%d~%d" % [spec[2], spec[3]]
			var card := _button("", _commit.bind(&"roll", {"doll": i}))
			card.name = "DollCard%d" % i
			card.text = "%s\n%d%% · %s" % [L10n.t(ToolClaw.DOLL_NAMES[i]), spec[1], L10n.tf("%s칸", [steps])]
			card.add_theme_font_size_override("font_size", 17)
			doll_cards.append(card)
			doll_hits.append(_hit_button(L10n.t(ToolClaw.DOLL_NAMES[i]), _commit.bind(&"roll", {"doll": i})))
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
	if _stop_centered():
		_layout_stop_centered()
		return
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
	if tool_id == &"DICE_CLAW": _layout_dolls(x, controls_width)
	_place_pill()
	_place_teeth()
	_place_dolls()
	_place_prop_buttons()

## 치킨게임 도구(악어·탄산)를 판 위에서 다룰 때: 소품은 가운데, 그 아래 안내/알약, 맨 아래 가운데 [확정] (리볼버·해적과 같은 자리).
func _stop_centered() -> bool:
	return on_board and stop_rect.has_area() and tool_id in [&"DICE_CROC", &"DICE_SODA"]

func _layout_stop_centered() -> void:
	const TOP := 44.0
	const GAP := 10.0
	_panel.size = Vector2(minf(size.x - 24, 720), minf(stop_rect.end.y - 12, 500))
	_panel.position = Vector2(stop_rect.get_center().x - _panel.size.x / 2, stop_rect.end.y - _panel.size.y)
	var stop := Rect2(stop_rect.position - _panel.position, stop_rect.size)
	_title.position = Vector2(20, 4)
	_title.size = Vector2(_panel.size.x - 40, 38)
	_caption.position = Vector2(16, stop.position.y - GAP - 36)
	_caption.size = Vector2(_panel.size.x - 32, 32)
	var area := Vector2(_panel.size.x - 32, _caption.position.y - TOP - 4)
	var factor := minf(area.x / V140ToolView.SIZE.x, area.y / V140ToolView.SIZE.y)
	if tool_id == &"DICE_CROC" and not revealing:
		_input_size = 3.8  # 악어 머리 전체가 보이게
		_camera.size = _input_size
	view.scale = Vector2.ONE * factor
	view.position = Vector2(16, TOP) + (area - V140ToolView.SIZE * factor) / 2
	_stop.position = stop.position
	_stop.size = stop.size
	_turn.size = Vector2(170, stop.size.y)
	_turn.position = Vector2(stop.position.x - GAP - _turn.size.x, stop.position.y)
	_cancel.size = Vector2(120, stop.size.y)
	_cancel.position = Vector2(stop.end.x + GAP, stop.position.y)
	_place_pill()
	_place_teeth()
	_place_dolls()
	_place_prop_buttons()

## 결과 알약: 판 위 결과면 소품 바로 아래 가운데, 아니면 오른쪽 안내 칸 맨 위 (버튼과 겹치지 않는다).
func _place_pill() -> void:
	if _pill == null or not _pill.visible:
		return
	var column := Rect2(_caption.position, Vector2(_caption.size.x, ToolStatusPill.HEIGHT))
	var width: float = _pill.pill_width(column.size.x)
	_pill.custom_minimum_size = Vector2(width, ToolStatusPill.HEIGHT)
	_pill.size = Vector2(width, ToolStatusPill.HEIGHT)
	_pill.position = Vector2(column.position.x + (column.size.x - width) * 0.5, column.position.y + (0.0 if _stop_centered() else 4.0))


func pill() -> ToolStatusPill:
	return _pill


## 지금 보이는 결과 문구 (결과는 알약, 고르는 중에는 안내 캡션).
func result_text() -> String:
	return _pill.text if _pill != null and _pill.visible else _caption.text


## 오른쪽 칸: 안내 한 줄 · 인형 셋 · 취소. 낮은 화면에서는 버튼 높이를 줄여 서로 겹치지 않는다.
func _layout_dolls(x: float, width: float) -> void:
	if revealing: return
	_caption.position = Vector2(x, 52)
	_caption.size = Vector2(width, 44)
	const GAP := 8.0
	var top := 102.0
	var bottom := _panel.size.y - 14.0
	_cancel.size.y = 44
	_cancel.position = Vector2(x, bottom - _cancel.size.y)
	var height := minf(76.0, (_cancel.position.y - GAP - top) / 3.0 - GAP)
	for i: int in doll_cards.size():
		doll_cards[i].add_theme_font_size_override("font_size", 17 if height >= 60.0 else 13)  # 일본어 글꼴은 줄이 높아 두 줄이 버튼을 밀어낸다
		doll_cards[i].size = Vector2(width, height)
		doll_cards[i].position = Vector2(x, top + i * (height + GAP))

func _place_dolls() -> void:
	for i: int in doll_hits.size():
		var tall: float = V150ToolView.doll_top(i) * V140ToolView.SIZE.y / _input_size * view.scale.y
		doll_hits[i].size = Vector2(maxf(44.0, tall * 0.62), maxf(44.0, tall * 1.08))
		doll_hits[i].position = project(V150ToolView.doll_center(i)) - doll_hits[i].size / 2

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
	for button: Button in teeth + doll_cards + doll_hits: button.disabled = true
	if _prop_button != null: _prop_button.disabled = true
	if _tab_button != null: _tab_button.disabled = true
	if revealing:
		for button: Button in [_turn, _stop, _cancel] + doll_cards + doll_hits: button.hide()
		_layout()

func _unlock() -> void:
	if _pill != null: _pill.visible = false
	_input_audio.start(self)
	_ratchet_step=0
	committed = false
	revealing = false
	_return_clock = -1
	_cancel.disabled = false
	_cancel.show()
	_stop.visible = tool_id in [&"DICE_CROC", &"DICE_SODA"]
	_stop.disabled = _pressed.is_empty()
	_turn.visible = tool_id not in [&"DICE_CROC", &"DICE_CLAW"]
	for button: Button in doll_cards + doll_hits:
		button.disabled = false
		button.show()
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
		&"DICE_CROC": _caption.text = L10n.t("누를 이빨을 고르세요")
		&"DICE_FUKUBIKI": _caption.text = L10n.t("손잡이를 눌러 돌리세요.")
		&"DICE_SODA": _caption.text = L10n.tf("%d회 흔듦", [_shakes])
		&"DICE_KARAOKE": _caption.text = L10n.t("마이크를 눌러 노래하세요.")
		&"DICE_CLAW": _caption.text = L10n.t("뽑을 인형을 고르세요")
	if _title != null: _layout()  # 재선택 시 결과 라벨과 버튼 배치를 복원한다.


func start_result(result: Dictionary, pace: float = 1.0) -> void:
	committed = true
	revealing = true
	result_done = false
	_result = result.duplicate(true)
	_clock = 0
	_pace = 1.0 / maxf(pace, .1)
	_cashout = tool_id == &"DICE_CROC" and bool(result.get("details", {}).get("voluntary", false))
	_duration = .85 if _cashout else float(V150ToolView.NEW_TOTAL[tool_id] if tool_id == &"DICE_CLAW" else V140ToolView.TOTAL[tool_id]) + .35
	if tool_id == &"DICE_SODA" and bool(result.get("can_continue", false)): _duration = 1.3
	_lock()
	_caption.text = ""
	_pill.visible = false
	if not _cashout: view.begin(tool_id, result)
	var cues: Array[Dictionary] = []
	if _cashout: cues.append(PresentationAudio.cue(.1, &"good", -6))
	else:
		for entry: Array in (V150ToolView.sound_cues(tool_id, result) if tool_id == &"DICE_CLAW" else V140ToolView.sound_cues(tool_id, result)): cues.append(PresentationAudio.cue(entry[0], entry[1], entry[2],-1.0,float(entry[3]) if entry.size()>3 else 1.0))
	_input_audio.cancel()
	_duration=maxf(_duration,PresentationAudio.tail(cues,1.0/_pace)*_pace)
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
		_camera.size = lerpf(_input_size, _input_size if tool_id in [&"DICE_KARAOKE", &"DICE_CLAW"] else 4.2, p)
		if tool_id == &"DICE_CROC" and not _cashout:
			view._parts["jaw"].rotation.x = lerpf(-1, view._parts["jaw"].rotation.x, p)
		elif tool_id == &"DICE_FUKUBIKI":
			view._parts["drum"].rotation.z = lerpf(-_release_angle, -TAU * 2.5, smoothstep(.05, .8, _clock))
		if _cashout or view.settled:
			if not _pill.visible:
				_caption.text = ""
				_pill.text = V150ToolView.caption(tool_id, _result.get("details", {}), int(_result.get("steps", 0))) if tool_id == &"DICE_CLAW" else V140ToolView.caption(tool_id, _result.get("details", {}), int(_result.get("steps", 0)), bool(_result.get("can_continue", false)))
				_pill.set_kind(ToolStatusPill.kind_for(_result))
				_pill.visible = true
				_place_pill()
		_audio.advance(_clock)
		result_done = _clock >= _duration
	_place_teeth()
	_place_dolls()
	_place_prop_buttons()

func _input(event: InputEvent) -> void:
	if committed or revealing: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			canceled.emit()
		elif tool_id == &"DICE_CLAW":
			if event.keycode in [KEY_1, KEY_2, KEY_3]:  # 숫자 키로도 고른다 (스페이스로 아무거나 뽑히지 않게)
				get_viewport().set_input_as_handled()
				_commit(&"roll", {"doll": event.keycode - KEY_1})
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
		_ratchet_step = 0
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
	var step := int(_drag_angle/(TAU/12.0))
	if step>_ratchet_step:
		_input_audio.fire(&"fukubiki_spin",-12.0)
		_ratchet_step=step
	view._parts["drum"].rotation.z = -_drag_angle
	get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_input_audio.cancel()
		_audio.cancel()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _dragging:
		_input_audio.cancel()
		_dragging = false
		_pointer = -2
		_drag_angle = 0
		if view != null: view._parts["drum"].rotation.z = 0

func _exit_tree() -> void:
	_input_audio.cancel()
	_audio.cancel()
