# File: res://scenes/event_announcer.gd
# Class: class_name EventAnnouncer
# Role: 자동으로 일어나는 일(법 제정·카드 사용·설치물 발동 등)을 보드 한가운데에 큼직한 카드로 한 건씩 보여 주는 대기열 연출기. 연출만 담당하며 클릭하면 건너뛴다
class_name EventAnnouncer
extends PanelContainer

## 대기열이 모두 비었다 (마지막 알림이 끝났다).
signal drained
## 알림 한 건이 끝났다 (serial은 announce()가 돌려준 번호). 보드가 [카드가 끝난 뒤 말이 움직이는] 연출을 이어 붙이는 데 쓴다.
signal entry_finished(serial: int)
## 알림 한 건이 화면에 나타났다 (보드가 같은 자리의 굴림 결과 띠를 걷어 중앙 문구가 겹치지 않게 한다).
signal entry_started(serial: int)

const FADE_IN: float = 0.12
const FADE_OUT: float = 0.18
const MAX_QUEUE: int = 6
## 이 태그의 알림은 라운드 시작용으로 헤드라인을 크게 그린다.
const BIG_TAG: String = "라운드"
## 이 태그는 공격 카드 경보: 헤드라인을 크게 그리고 등장할 때 크게 튀어나온다.
const ATTACK_TAG: String = "공격"
## 이 태그는 템포 업 경고: 헤드라인을 크게 그리고 붉은 경고 띠를 위아래에 두른다.
const WARNING_TAG: String = "템포 업"
## 도장 알림: 문장 대신 큰 글자(또는 assets/fx/stamp/<key>.png 그림) 하나가 쾅 찍혔다 사라진다.
const STAMP_DIR: String = "res://assets/fx/stamp/"
const STAMP_FONT_PX: int = 84
const STAMP_SLAM: float = 0.16  ## 크게 떠 있다가 내려찍히는 시간 (초)
const STAMP_SETTLE: float = 0.12  ## 내려찍힌 뒤 살짝 튕겨 제자리로 오는 시간 (초)
const STAMP_TILT_DEG: float = -4.0
const STAMP_MAX_WIDTH: float = 640.0  ## 도장 글자가 이보다 넓으면 글자 크기를 줄인다 (긴 카드·함정 이름)

## true면 알림을 모두 건너뛴다 (헤드리스 테스트·ui_smoke 자동 진행).
var instant: bool = false
## 화면 중앙 좌표 (패널은 이 점에 가운데 정렬된다).
var center: Vector2 = Vector2(683, 330)
## 지금 알림이 떠 있거나 대기 중이다. 입력 잠금 판정에 쓴다.
var active: bool = false
## 지금까지 띄운 알림 헤드라인 (테스트 확인용).
var history: Array[String] = []

## 화면 가운데가 다른 연출에 쓰이고 있는가 (보드가 넣어 준다): 0 비었음, 1 잠깐 쓰는 중(처치 컷인·주사위 결과·결투장·증강 확인 등, 최대 CENTER_WAIT_CAP초 기다림), 2 사람이 고르는 창(방어 팝업: 닫힐 때까지 기다림).
## 다음 알림은 가운데가 빌 때까지 기다렸다가 뜬다 (알림이 다른 연출 위에 겹쳐 뜨지 않게).
var center_busy: Callable = Callable()
const CENTER_WAIT_CAP: float = 3.0
var _center_wait: bool = false
var _center_waited: float = 0.0

## 이 시각(msec)이 지나기 전에는 다음 알림을 띄우지 않는다 (앞선 알림 뒤에 이어진 말 움직임 연출이 끝나기를 기다림).
var hold_until_msec: int = 0

var _serial: int = 0
var _waiting: bool = false
var _queue: Array[Dictionary] = []
var _current: Dictionary = {}
var _t: float = 0.0
var _root: VBoxContainer = null
var _timer_bar: ColorRect = null
var _parked: Node = null


func _init() -> void:
	visible = false
	z_index = 40
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_gui_input)


## 알림 한 건을 대기열에 넣는다. extra는 헤드라인 아래에 붙일 임의의 Control(카드 프레임·법전 목록 등)이다.
## 알림 번호를 돌려준다 (건너뛰면 -1).
## blocking=false는 띄워만 두는 알림(차례·라운드 안내 등)이다: holding()이 참이 되지 않아 굴림·이동·봇이 기다리지 않는다.
## 뒤에 기다려야 하는 알림이 들어오면 지금 떠 있는 띄워만 두는 알림은 바로 사라지기 시작한다.
## stamp가 비어 있지 않으면 도장 알림이다: {"key": 그림 파일 이름(없으면 글자), "sub": 도장 아래 작은 한 줄}. body는 쓰지 않는다.
func announce(tag: String, headline: String, body: String, color: Color, extra: Control = null, duration: float = 1.5, blocking: bool = true, stamp: Dictionary = {}) -> int:
	history.append(headline)
	if instant:
		if extra != null:
			extra.free()
		return -1
	if _queue.size() >= MAX_QUEUE:
		var dropped: Dictionary = _queue.pop_front()
		if dropped["extra"] != null:
			(dropped["extra"] as Control).free()
	_serial += 1
	_queue.append({"tag": tag, "headline": headline, "body": body, "color": color, "extra": extra, "duration": duration, "serial": _serial, "blocking": blocking, "stamp": stamp})
	_park(extra)
	active = true
	if blocking and not _current.is_empty() and not bool(_current.get("blocking", true)):
		_t = maxf(_t, float(_current["duration"]) - FADE_OUT)
	if _current.is_empty() and not _waiting:
		_start_next()
	return _serial


## 게임 진행(굴림·이동·봇·입력)이 이 알림을 기다려야 하는가: 지금 떠 있거나 줄 서 있는 알림 중 하나라도 blocking이면 참.
func holding() -> bool:
	if not active:
		return false
	if not _current.is_empty() and bool(_current.get("blocking", true)):
		return true
	for entry: Dictionary in _queue:
		if bool(entry.get("blocking", true)):
			return true
	return false


## 띄워만 두는 알림(차례·라운드 안내 등)을 치운다: 떠 있는 것은 바로 페이드아웃하고, 줄 서 있는 것은 버린다.
## 굴림 연출이 시작될 때 부른다 (판 한가운데에 배너와 주사위가 겹치지 않게). 기다려야 하는 알림은 건드리지 않는다.
func dismiss_soft() -> void:
	for index: int in range(_queue.size() - 1, -1, -1):
		var entry: Dictionary = _queue[index]
		if not bool(entry.get("blocking", true)):
			if entry["extra"] != null:
				(entry["extra"] as Control).free()
			_queue.remove_at(index)
	if not _current.is_empty() and not bool(_current.get("blocking", true)):
		_t = maxf(_t, float(_current["duration"]) - FADE_OUT)
	elif _current.is_empty() and _queue.is_empty() and not _waiting:
		active = false


## 대기 중인 알림까지 모두 지운다 (새 게임·테스트).
func cancel() -> void:
	for entry: Dictionary in _queue:
		if entry["extra"] != null:
			(entry["extra"] as Control).free()
	_queue.clear()
	_current = {}
	_waiting = false
	_center_wait = false
	_center_waited = 0.0
	_clear()
	visible = false
	var was_active: bool = active
	active = false
	if was_active:
		drained.emit()


## 지금 떠 있는 알림이 이 글(headline)뿐이고 줄 선 알림이 없으면 바로 치운다 (알림이 필요 없어진 경우: 증강 선택이 알림 중에 끝난 판 등). 치웠으면 true.
func cancel_if_only(headline: String) -> bool:
	if _current.is_empty() or not _queue.is_empty() or str(_current.get("headline", "")) != headline:
		return false
	cancel()
	return true


func skip_current() -> void:
	if _current.is_empty():
		return
	_t = maxf(_t, float(_current["duration"]))


func _start_next() -> void:
	_clear()
	if _queue.is_empty():
		_current = {}
		visible = false
		active = false
		_center_wait = false
		drained.emit()
		return
	if _center_blocked():
		_current = {}
		visible = false
		_center_wait = true
		return
	_center_wait = false
	_center_waited = 0.0
	_current = _queue.pop_front()
	_t = 0.0
	entry_started.emit(int(_current.get("serial", -1)))
	var color: Color = _current["color"]
	if not (_current.get("stamp", {}) as Dictionary).is_empty():
		_build_stamp(color)
		return
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101626")
	style.border_color = color
	style.set_border_width_all(4)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(16)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 24
	add_theme_stylebox_override("panel", style)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 6)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	# 작은 꼬리표 글자(턴·라운드 등)는 그리지 않는다: 테두리 색과 헤드라인이 같은 말을 한다.
	var warning: bool = str(_current["tag"]) == WARNING_TAG
	var big: bool = str(_current["tag"]) == BIG_TAG or warning or str(_current["tag"]) == ATTACK_TAG
	if warning:
		style.bg_color = Color("2a0a0a")
		style.set_border_width_all(8)
		_root.add_child(_label("!!  WARNING  !!  WARNING  !!  WARNING  !!", 18, Color("ffd43b")))
	var headline: Label = _label(str(_current["headline"]), 64 if big else 26, color.lightened(0.3) if big else Color("f8f9fa"))
	if big:
		headline.add_theme_color_override("font_outline_color", color.darkened(0.6))
		headline.add_theme_constant_override("outline_size", 10)
	_root.add_child(headline)
	if EmojiText.has_marker(str(_current["body"])):
		_root.add_child(EmojiText.build(str(_current["body"]), 20 if big else 14, Color("ced4da")))
	elif str(_current["body"]) != "":
		var body: Label = _label(str(_current["body"]), 20 if big else 14, Color("ced4da"))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(380, 0)
		_root.add_child(body)
	if _current["extra"] != null:
		var shown: Control = _current["extra"]
		if shown.get_parent() != null:
			shown.get_parent().remove_child(shown)
		shown.show()
		_root.add_child(shown)
	if warning:
		_root.add_child(_label("!!  WARNING  !!  WARNING  !!  WARNING  !!", 18, Color("ffd43b")))
	if not big:
		# "(클릭하면 넘어갑니다)" 글자 대신 줄어드는 시간 막대: 곧 사라진다는 것(클릭하면 바로 넘어간다)을 보여 준다.
		var track := Control.new()
		track.custom_minimum_size = Vector2(0, 4)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_timer_bar = ColorRect.new()
		_timer_bar.color = color
		_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(_timer_bar)
		_root.add_child(track)
	modulate = Color(1, 1, 1, 0)
	visible = true
	reset_size()
	_place()
	call_deferred("_place")


## 도장 알림: 패널 없이 큰 외곽선 글자(또는 그림)와 작은 한 줄만. extra(기물 컷씬 그림 등)는 도장 위에 놓는다.
func _build_stamp(color: Color) -> void:
	var options_early: Dictionary = _current["stamp"]
	add_theme_stylebox_override("panel", ribbon_style(color) if bool(options_early.get("ribbon", false)) else StyleBoxEmpty.new())
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 0)
	_root.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var options: Dictionary = _current["stamp"]
	var below: bool = bool(options.get("extra_below", false))  # 법전 표처럼 큰 그림은 도장 아래에
	if _current["extra"] != null and not below:
		_add_stamp_extra()
	var picture: Texture2D = stamp_texture(str(options.get("key", "")))
	if picture != null:
		var art := TextureRect.new()
		art.texture = picture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(picture.get_width() * 170.0 / maxf(picture.get_height(), 1.0), 170.0)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(art)
	else:
		_root.add_child(stamp_label(str(_current["headline"]), STAMP_FONT_PX, color))
	if str(options.get("sub", "")) != "":
		if EmojiText.has_marker(str(options["sub"])):  # {e:이름} 표식은 이모지 그림으로 (글꼴이 아니라 그림이라 웹·모바일에서 깨지지 않는다)
			_root.add_child(EmojiText.build(str(options["sub"]), 26, color.lightened(0.45), 8, color.darkened(0.72), STAMP_MAX_WIDTH))
		else:
			_root.add_child(stamp_label(str(options["sub"]), 26, color, 8))
	if _current["extra"] != null and below:
		_add_stamp_extra()
	modulate = Color(1, 1, 1, 0)
	visible = true
	var sound: StringName = options.get("sound", &"")
	if not sound.is_empty():
		PresentationAudio.one_shot(_root, sound, -6.0)
	Sfx.play_voice(str(options.get("voice_path", "")))
	reset_size()
	_place()
	call_deferred("_place")


func _add_stamp_extra() -> void:
	var shown: Control = _current["extra"]
	if shown.get_parent() != null:
		shown.get_parent().remove_child(shown)
	shown.show()
	shown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_root.add_child(shown)


## HUD-03 (HANDOFF-059): 턴 배너 뒤에 까는 얇은 크림 띠 (위아래 청록 줄). 글자가 보드 가운데 문양과 겹쳐도 읽힌다.
## 띠는 글자보다 양옆으로 길게 뻗는다 (expand margin). 플레이어 색은 글자가 이미 띠므로 띠는 공통 색.
static func ribbon_style(_color: Color) -> StyleBoxFlat:
	var ribbon := StyleBoxFlat.new()
	ribbon.bg_color = Color(0.984, 0.957, 0.875, 0.9)  # #FBF4DF
	ribbon.border_color = Color("2a8c8c")
	ribbon.border_width_top = 4
	ribbon.border_width_bottom = 4
	ribbon.set_corner_radius_all(6)
	ribbon.expand_margin_left = 90.0
	ribbon.expand_margin_right = 90.0
	ribbon.content_margin_top = 0.0
	ribbon.content_margin_bottom = 0.0
	ribbon.shadow_color = Color(0.16, 0.09, 0.03, 0.25)
	ribbon.shadow_size = 6
	ribbon.shadow_offset = Vector2(0, 3)
	return ribbon


## 도장 그림이 있으면 그 그림 (assets/fx/stamp/<key>.png), 없으면 null (글자 도장으로 대신한다).
static func stamp_texture(key: String) -> Texture2D:
	if key == "":
		return null
	var path: String = STAMP_DIR + key + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## 도장 글자: 밝은 글자 + 진한 외곽선 + 아래로 떨어진 그림자.
static func stamp_label(text: String, size_px: int, color: Color, outline: int = 18) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color.lightened(0.45))
	label.add_theme_color_override("font_outline_color", color.darkened(0.72))
	label.add_theme_constant_override("outline_size", outline)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	label.add_theme_constant_override("shadow_offset_x", 0)
	label.add_theme_constant_override("shadow_offset_y", maxi(size_px / 14, 3))
	label.add_theme_constant_override("shadow_outline_size", outline)
	# 긴 글자(카드·함정 이름)는 한 줄에 들어가게 글자 크기를 줄인다 (번역된 글자 기준).
	var font: Font = label.get_theme_font("font")
	if font != null:
		var width: float = font.get_string_size(L10n.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + outline * 2.0
		if width > STAMP_MAX_WIDTH:
			label.add_theme_font_size_override("font_size", maxi(int(size_px * STAMP_MAX_WIDTH / width), 30))
	return label


## 도장 알림의 크기·기울기·투명도: 크게 떠서 쾅 내려찍고(살짝 튕김) 머물다가 부풀며 사라진다.
static func stamp_pose(t: float, duration: float) -> Dictionary:
	var k: float = 1.0
	if t < STAMP_SLAM:
		var p: float = t / STAMP_SLAM
		k = lerpf(2.3, 0.9, p * p)
	elif t < STAMP_SLAM + STAMP_SETTLE:
		var q: float = (t - STAMP_SLAM) / STAMP_SETTLE
		k = lerpf(0.9, 1.0, 1.0 - pow(1.0 - q, 2.0))
	var alpha: float = clampf(t / (STAMP_SLAM * 0.6), 0.0, 1.0)
	if t > duration - FADE_OUT:
		var r: float = clampf((duration - t) / FADE_OUT, 0.0, 1.0)
		alpha = minf(alpha, r)
		k *= lerpf(1.12, 1.0, r)
	return {"scale": k, "alpha": alpha, "tilt": deg_to_rad(STAMP_TILT_DEG) * clampf(t / STAMP_SLAM, 0.0, 1.0)}


## Skill strip: quick entrance, still hold, directional exit; no whole-panel slam.
static func skill_cutin_pose(t: float, duration: float) -> Dictionary:
	t = t * 1.3 / maxf(duration, 0.001)
	duration = 1.3
	var intro := clampf((t - 0.035) / 0.065, 0.0, 1.0)
	var outro := clampf((duration - t) / 0.18, 0.0, 1.0)
	return {"scale": 1.0, "alpha": minf(intro, outro), "tilt": deg_to_rad(-2.0)}


## 줄 서 있는 알림의 미리보기(카드 프레임 등)는 숨긴 채 보관해 둔다: 트리에 붙어 있어야 고아 노드로 남지 않는다.
func _park(extra: Control) -> void:
	if extra == null:
		return
	if _parked == null:
		_parked = Node.new()
		_parked.name = "ParkedExtras"
		add_child(_parked)
	if extra.get_parent() != null:
		extra.get_parent().remove_child(extra)
	extra.hide()
	_parked.add_child(extra)


func _place() -> void:
	reset_size()
	position = center - size / 2.0
	pivot_offset = size / 2.0


func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _clear() -> void:
	if _root != null:
		remove_child(_root)
		_root.queue_free()
		_root = null
		_timer_bar = null


func _center_blocked() -> bool:
	if instant or not center_busy.is_valid():
		return false
	var level: int = int(center_busy.call())
	return level >= 2 or (level == 1 and _center_waited < CENTER_WAIT_CAP)


func _process(delta: float) -> void:
	if _current.is_empty():
		if _center_wait:
			_center_waited += delta
			if not _center_blocked():
				_start_next()
			return
		if _waiting and Time.get_ticks_msec() >= hold_until_msec:
			_waiting = false
			_start_next()
		return
	_t += delta
	var duration: float = float(_current["duration"])
	if not (_current.get("stamp", {}) as Dictionary).is_empty():
		var cinematic := bool((_current["stamp"] as Dictionary).get("cinematic", false))
		var extra: Control = _current.get("extra")
		if cinematic and is_instance_valid(extra) and extra.has_method("set_presentation_time"):
			extra.call("set_presentation_time", _t, duration)
		var pose: Dictionary = skill_cutin_pose(_t, duration) if cinematic else stamp_pose(_t, duration)
		modulate = Color(1, 1, 1, float(pose["alpha"]))
		scale = Vector2.ONE * float(pose["scale"])
		rotation = float(pose["tilt"])
		if _t >= duration:
			_finish_current()
		return
	var alpha: float = 1.0
	if _t < FADE_IN:
		alpha = _t / FADE_IN
	elif _t > duration - FADE_OUT:
		alpha = clampf((duration - _t) / FADE_OUT, 0.0, 1.0)
	modulate = Color(1, 1, 1, alpha)
	if is_instance_valid(_timer_bar):
		var track: Control = _timer_bar.get_parent()
		_timer_bar.size = Vector2(track.size.x * clampf(1.0 - _t / maxf(duration, 0.01), 0.0, 1.0), track.size.y)
	# 등장할 때 살짝 커지며 튀어나온다 (0.88배 -> 1.0배).
	var pop: float = clampf(_t / (FADE_IN * 2.0), 0.0, 1.0)
	var start_scale: float = 1.45 if str(_current.get("tag", "")) == ATTACK_TAG else 0.88  # 공격 경보는 크게 쾅 내려앉는다
	scale = Vector2.ONE * lerpf(start_scale, 1.0, 1.0 - pow(1.0 - pop, 3.0))
	if _t >= duration:
		_finish_current()


## 지금 알림을 마치고 (보드가 연출을 붙일 틈을 준 뒤) 다음 알림으로 넘어간다.
func _finish_current() -> void:
	var finished_serial: int = int(_current.get("serial", -1))
	rotation = 0.0
	_clear()
	_current = {}
	visible = false
	entry_finished.emit(finished_serial)
	if _queue.is_empty():
		active = false
		drained.emit()
	elif Time.get_ticks_msec() < hold_until_msec:
		_waiting = true
	else:
		_start_next()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		skip_current()
