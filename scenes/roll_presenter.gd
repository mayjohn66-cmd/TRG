# File: res://scenes/roll_presenter.gd
# Class: class_name RollPresenter
# Role: 판정 도구 결과 연출기. 확정된 결과를 D6의 실제 3D 굴림·윷 던지기·룰렛 감속·슬롯 순차 정지·카드 플립으로 표시한다. 연출만 담당하며 결과는 절대 바꾸지 않는다
#       네모난 팝업 상자 없이 보드판 위에 바로 그린다. 기본 주사위·친치로·윷은 던진 사람 프로필에서 보드 한가운데 마당으로 날아와
#       낮아지는 반동과 접지 파문을 남긴다. 눈금 확정 즉시 입력을 풀고 "N칸 전진!" 그림만 잠시 남긴다.
class_name RollPresenter
extends PanelContainer

## 연출이 끝났다 (취소 포함). play()는 이 시그널을 await 한다.
signal finished
## HANDOFF-092: 결과 글자(알약)가 처음 보인 순간 (MainBoard가 HeroStepCounter를 같은 순간 띄운다)
signal result_shown
var _shown_sent: bool = false

const SUPPORTED: Array[StringName] = [&"D6", &"CHINCHIRO", &"YUT", &"LIFE_ROULETTE", &"SLOT_777", &"HOLDEM", &"DICE_HWATU", &"DICE_MAHJONG", &"DICE_TAROT", &"REVOLVER", &"DICE_STOCK", &"DICE_DARTS", &"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE", &"DICE_PIRATE", &"DICE_SCRATCH", &"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE", &"DICE_PUNCH", &"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING"]
const YUT_NAMES: Dictionary = {0: "낙", 1: "도", 2: "개", 3: "걸", 4: "윷", 5: "모"}
const SLOT_SYMBOLS: Array[String] = ["체리", "레몬", "종", "BAR", "다이아", "7"]
const SUITS: Array[String] = ["♣", "◆", "♥", "♠"]
const RANKS: Array[String] = ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
## 연출 시간(초).
const CARD_FLIP_INTERVAL: float = 0.15
const CARD_FLIP_TIME: float = 0.12
const HOLD_TIME: float = 0.35
const CARD_DEAL_TIME: float = 0.20
const ART_CARD_FLIP_TIME: float = 0.22
const TAROT_FOCUS_TIME: float = 0.22
const CARD_RESULT_HOLD: float = 0.50
## 보드 위로 던지는 도구 (팝업 없이 프로필 → 보드 한가운데로 날아온다).
const TOSS_TOOLS: Array[StringName] = [&"D6", &"CHINCHIRO", &"YUT"]
## 주사위가 손을 떠나 착지·눈금 확정까지 (3D 굴림 1초를 이 시간으로 압축한다).
const TOSS_LAND_TIME: float = 0.72
const CHINCHIRO_LAND_TIME: float = 1.12
## 윷 3D 시간 배속: 네 가락이 모두 멈추는 1.12초가 0.8초가 된다.
const YUT_TIME_SCALE: float = 1.4
## 윷 묶음의 이동은 먼저 끝내고, 이후에는 가락별 3D 비행과 착지만 보여 준다.
const YUT_TRAVEL_TIME: float = 0.42
## 큰 비행 → 낮은 튀기 → 잔구름. 화면 이동과 3D 내부 도약을 중복하지 않는다.
const TOSS_HEIGHT: float = 150.0
const TOSS_CONTACTS: Array[float] = [0.60, 0.84, 1.0]
## 보드 위에 내려놓는 도구 (1.3.1): 굴린 사람 쪽에서 들고 와 보드 한가운데에 '탁' 내려놓는다 (바닥 그림자·먼지). 팝업이 아니라 판 위의 물건처럼.
const PLACE_TOOLS: Array[StringName] = [&"LIFE_ROULETTE", &"SLOT_777", &"REVOLVER", &"DICE_STOCK", &"DICE_DARTS", &"DICE_OMIKUJI", &"DICE_CAPSULE", &"DICE_PIRATE", &"DICE_COOKIE", &"DICE_ICECREAM"]  # 스크래치 복권은 카드 시점(판 위 계산대)에서 (MainBoard.CARD_TABLE_TOOLS)
## 들고 오는 시간과 내려놓은 뒤 눌렸다 펴지는 시간 (연출 시계는 멈추지 않는다: 결과 시각은 그대로).
const PLACE_TIME: float = 0.26
const PLACE_SETTLE: float = 0.16
const PLACE_LIFT: float = 70.0
## 꺼내기 도구 (1.3.1): 미리 놓여 있지 않다가 위에서 "쿵" 떨어져 판 위에 놓인다. 손으로 다루는 첫 장면(손 도구 창)도 같이 떨어진다.
const DROP_TOOLS: Array[StringName] = [&"SLOT_777", &"DICE_STOCK", &"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE", &"DICE_SCRATCH", &"DICE_DARTS", &"DICE_PIRATE", &"LIFE_ROULETTE", &"REVOLVER", &"DICE_CLAW", &"DICE_FISHING"]  # 마작은 카드 시점 매트에서 (1.3.1)
## 주식 차트는 태블릿처럼 아래에서 위로 꺼낸다 (떨어지지 않고 올라온다).
const RISE_TOOLS: Array[StringName] = [&"DICE_STOCK"]
const DROP_HEIGHT: float = 420.0
const DROP_TIME: float = 0.24
const DROP_SQUASH: float = 0.16
## 캡슐 기계는 내려앉은 뒤 이만큼 그대로 보였다가 레버 쪽으로 다가간다 (1.3.1).
const CAPSULE_LOOK_PAUSE: float = 0.5
## 나무 계산대가 놓이기를 기다렸다가 복권을 떨어뜨리는 시간 (CardMat 들고 오기와 맞춘다).
const PLACE_AFTER_COUNTER: float = 0.5
## 결과는 작은 반동만 준다. 입력은 결과 확정 즉시 풀린다.
const PUNCH_TIME: float = 0.14
const PUNCH_SCALE: float = 1.08
const LINGER_TIME: float = 0.5
## 1.3.1 뜸 들이기: 주사위·친치로가 멈춘 뒤 결과 글자가 뜨기까지 기다리는 시간 (멈춘 눈을 먼저 보게).
const RESULT_SUSPENSE: float = 0.55
const FADE_TIME: float = 0.2
## 투척은 보드 마당 한가운데(연출 패널 자리보다 조금 아래)에 떨어진다. 그림자는 주사위 밑면에 붙는다.
const TOSS_LAND_OFFSET: Vector2 = Vector2(0.0, 52.0)
## Dice camera projects its floor origin 44 px below the texture centre.
const SHADOW_DROP: float = 44.0
const SHADOW_SIZE: Vector2 = Vector2(128.0, 46.0)

## true면 모든 연출을 0초로 건너뛴다 (헤드리스 테스트·ui_smoke 자동 진행).
var instant: bool = false
## 연출이 끝난 뒤 화면에 남은 최종 표시 문자열 (테스트가 엔진 결과와 대조한다).
var last_display: String = ""
var active: bool = false
## 러시안 룰렛을 이어서 당길 수 있는 결과(생존)면 연출이 끝나도 리볼버를 화면에 남겨 둔다 (다음 당기기 사이에 깜빡이지 않게).
## MainBoard가 차례가 바뀌거나 멈추기로 확정되면 cancel()로 내린다. hold_owner는 그 리볼버를 쥔 사람.
var holding: bool = false
var hold_owner: int = -1
## 직접 조작 (1.3.1): 굴린 사람이 이 화면의 사람이면 MainBoard가 켠다. 슬롯은 릴을 직접 멈추고, 스크래치 복권은 직접 긁는다.
## 결과는 엔진이 정한 그대로이고, 손을 대지 않으면 저절로 진행한다 (SlotMachine3D.AUTO_STOP_AFTER, SCRATCH_AUTO_AFTER).
var interactive: bool = false
var _scratch_gate: bool = false
var _scratch_wait: float = 0.0
var _scratch_drag: bool = false
## 손으로 다루는 첫 장면 (1.3.1): 마작 패 꺼내기·과자통·아이스박스·오미쿠지 흔들기. 다 하면 원래 연출이 이어진다.
var _hand_gate: ToolHandGate = null
var _gate_wait: float = 0.0
const GATE_AUTO_AFTER: float = 8.0
## 캡슐 뽑기 레버 (1.3.1): 동전은 저절로 들어가고, 레버는 내가 끌어서 돌린다.
var _capsule_gate: bool = false
var _slot_lever_gate := false
var _slot_lever_wait := 0.0
var _slot_lever_drag := false
var _slot_lever_start := Vector2.ZERO
var _slot_lever_touch := -1
var _capsule_released: bool = false
var _capsule_progress: float = 0.0
var _capsule_clicks: int = 0
var _capsule_title: String = ""
var _scratch_released: bool = false
const SCRATCH_AUTO_AFTER: float = 6.0
var _hold_after: bool = false
## 연출 패널이 가운데 정렬될 화면 좌표 (창 비율에 따라 MainBoard가 갱신한다).
var center: Vector2 = Vector2(683.0, 308.0)
## 카드형 도구를 당겨 본 판 가운데에서 보여 줄 때의 배율 (MainBoard 카드 시점, 1.3.1). 1이면 평소 크기.
var table_scale: float = 1.0
## 투척 출발점: 굴린 사람 프로필의 화면 좌표 (MainBoard가 굴림마다 넣는다). 모르면 화면 아래쪽에서 던진다.
var toss_from: Vector2 = Vector2(INF, INF)
## Actual projected board outline, refreshed by MainBoard on layout/view changes.
var toss_board_outline := PackedVector2Array()
## 제자리 점프 (1.3.1): 보드 위에 놓여 있던 내 주사위 소품(ToolRestProp)에서 그대로 튀어 오른다. MainBoard가 굴림마다 넣고, 연출이 끝나면 지운다.
## hop_from = 소품 주사위 화면의 가운데(화면 좌표), hop_scale = 소품 크기 비율, hop_pose = 소품 주사위의 3D 자세(Transform3D).
var hop_from: Vector2 = Vector2(INF, INF)
## 꺼내기 (1.3.1): 판 위에 내려놓는 도구가 어디서 나오는가 (굴리기 버튼 위 내 도구 소품 자리). 비어 있으면 굴린 사람 쪽(toss_from).
var place_from: Vector2 = Vector2(INF, INF)
## 이미 판 위에 꺼내 놓은 물건으로 굴렸다 (내 과녁·해적 통): 다시 떨어뜨리지 않고 그 자리에서 이어 간다. MainBoard가 굴림마다 넣는다.
var skip_place: bool = false
## 꺼내 놓은 물건의 화면 가운데 (skip_place와 함께): 결과 연출의 그 물건 그림을 정확히 이 자리에 맞춘다 (던진 순간 과녁·통이 툭 옮겨 가지 않게).
var anchor_view_at: Vector2 = Vector2(INF, INF)
var hop_scale: float = 1.0
var hop_pose: Variant = null
var _hopping: bool = false
var _toss_base_scale: float = 1.0
## 제자리 점프가 내려앉는 자리 (튄 자리에서 살짝 앞으로).
const HOP_DRIFT: Vector2 = Vector2(0.0, 14.0)
## 제자리 점프 높이 (멀리서 던질 때 높이 TOSS_HEIGHT의 몇 배).
const HOP_HEIGHT: float = 0.55
## 지금(또는 방금 끝난) 연출이 보드 위 투척인가.
var tossing: bool = false
## 투척 중인 주사위가 바닥에서 떠 있는 높이 (화면 px, 테스트용).
var toss_height: float = 0.0

var _mode: StringName = &""
var _t: float = 0.0
var _total: float = 0.0
var _result: Dictionary = {}
var _kept_prop_count := 0
var _kept_prop_owner := -1
var _kept_prop_tool: StringName = &""
var _power: float = 0.5
var _root: VBoxContainer = null
var _title: Label = null
var _stage: Control = null
var _die_label: Label = null
var _wheel: RouletteSpin3D = null
var _reel_stopped: Array[bool] = [false, false, false]
var _cards: Array[PanelContainer] = []
var _card_labels: Array[Label] = []
var _card_faces: Array[String] = []
var _card_flipped: Array[bool] = []
## 카드 줄 연출 공통: 뒤집을 카드 표시(이미 앞면인 카드는 false), 앞면 배경색, 카드별 글자색.
var _card_flip_mask: Array[bool] = []
var _card_front: Color = Color("f8f9fa")
var _card_face_colors: Array[Color] = []
var _settled: bool = false
var _final_face: int = 0
var _dice_3d: DiceRoll3D = null
var _default_style: StyleBoxFlat
var _card_home: Array[Vector2] = []
var _card_result_caption: String = ""
var _mahjong_3d: MahjongSlam3D = null
var _mahjong_names: Array[Label] = []
var _yut_3d: YutThrow3D = null
var _slot_3d: SlotMachine3D = null
var _toy_gun: ToyFlagGun3D = null
## v1.1 판정 도구의 2D 결과 그림 (주식 차트·다트판).
var _stock_view: StockChartView = null
var _new_audio:=PresentationAudio.new()
var _dart_view: DartBoardView = null
var _omikuji_view: OmikujiView = null
var _icecream_view: IceCreamView = null
var _cookie_view: FortuneCookieView = null
## 1.4.0 판정 도구 4종 (악어·후쿠비키·탄산캔·노래방) 결과 무대 하나를 돌려 쓴다.
var _v140_view: V140ToolView = null
var _v150_view: V150ToolView = null  ## 육각 연필·인형뽑기·낚싯대 (1.5.0)
var _punch_view: PunchMachineView = null  ## 펀치 머신 (1.4.0 M6) 경량 3D 무대
var _capsule_view: CapsuleGachaView = null
var _pirate_view: PirateBarrelView = null
var _scratch_view: ScratchTicketView = null
var _gun_intro: float = 0.0
var _gun_pull_started: bool = false
## 3D 시간 배속 (투척 도구는 압축한다).
var _speed: float = 1.0
## 결과를 보여 준 뒤 남아 있는 시간 (-1이면 남아 있지 않다). 이 동안 입력은 이미 풀려 있다.
var _linger: float = -1.0
## 칸수 카운터와 함께 남는 시간 (MainBoard가 카운터와 같은 값으로 맞춘다). 이 시간 뒤 카운터와 함께 사라진다.
var result_hold_time: float = 1.1
var _result_hold: float = -1.0
var _augment_hold := 0.0
var _ground_shadow: GroundShadow = null
var _contact_fx: ContactFX = null
var _toss_view: Control = null
var _toss_start: Vector2 = Vector2.ZERO
var _last_contact: int = -1
## 내려놓기 연출 시각 (-1 = 하지 않는다). 테스트가 읽는다.
var placing_time: float = -1.0
## 다트 과녁 판이 던지는 순간 돌아가 있던 각도 (꺼내 놓은 과녁에서 이어 돈다, MainBoard가 정한다).
var dart_start_turn: float = 0.0
var _place_pause: float = 0.0  # 놓인 뒤 시계를 멈춰 두는 남은 시간 (캡슐 기계)
var _place_target: Vector2 = Vector2.ZERO
var _place_from: Vector2 = Vector2.ZERO
var _place_base: Vector2 = Vector2.ZERO
var _place_landed: bool = false
var _dropping: bool = false
var _rising: bool = false
var _place_scale: float = 1.0


## 투척하는 주사위 아래 바닥에 깔리는 반투명 타원 그림자 (높이 뜨면 작고 옅어진다).
class GroundShadow extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_level = true

	func _draw() -> void:
		PaintedFx.stamp(self,PaintedFx.SMOKE,size/2.0,size,Color(0.13,0.18,0.09,0.20))


## 접지한 자리에만 짧은 파문과 먼지를 남긴다. 물체와 함께 움직이지 않고 보드 바닥에 그린다.
class ContactFX extends Control:
	var marks: Array[Dictionary] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_level = true
		z_index = 1

	func _draw() -> void:
		for mark: Dictionary in marks:
			var age: float = mark["age"]
			var strength: float = mark["strength"]
			var progress: float = clampf(age / 0.20, 0.0, 1.0)
			var at: Vector2 = mark["at"]
			var radius: float = lerpf(12.0, 45.0, 1.0 - pow(1.0 - progress, 2.0)) * strength
			var ink := Color(1.0, 0.96, 0.77, (1.0 - progress) * 0.6)
			PaintedFx.stamp(self,PaintedFx.RIPPLE,at,Vector2(radius*2,radius*0.64),ink)
			PaintedFx.stamp(self,PaintedFx.DUST,at+Vector2(0,-progress*4),Vector2(radius*2.1,radius*0.48),Color(0.90,0.84,0.65,sin(progress*PI)*0.32*strength))
			for index: int in 4:
				var angle: float = PI * (0.15 + index * 0.57)
				var drift := Vector2(cos(angle), sin(angle) * 0.28) * radius
				drift.y -= sin(progress * PI) * 7.0 * strength
				PaintedFx.stamp(self,PaintedFx.FLECK,at+drift,Vector2(5,3)*(1-progress)*strength,ink,angle)


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101626")
	style.border_color = Color("ffd43b")
	style.set_border_width_all(4)
	style.set_corner_radius_all(20)
	style.set_content_margin_all(16)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 22
	_default_style = style
	add_theme_stylebox_override("panel", style)


static func supports(tool_id: StringName) -> bool:
	return SUPPORTED.has(tool_id)


## 3D 연출 시간이 화면에서 몇 배로 흐르는가 (투척 도구는 빠르게 압축한다).
static func speed_for(tool_id: StringName) -> float:
	match tool_id:
		&"D6": return DiceRoll3D.ROLL_TIME / TOSS_LAND_TIME
		&"CHINCHIRO": return DiceRoll3D.ROLL_TIME / CHINCHIRO_LAND_TIME
		&"YUT": return YUT_TIME_SCALE
	return 1.0


## 3D 연출의 시각(native)이 화면에서는 몇 초인가 (테스트가 윷 착지 시각 등을 맞출 때 쓴다).
static func real_time(tool_id: StringName, native: float) -> float:
	return native / speed_for(tool_id)


## 결과 연출을 재생한다. 끝나면(또는 cancel()되면) 돌아온다. instant면 아무것도 그리지 않고 바로 돌아온다.
## power: 0~1 파워 게이지 값 - 셔플 속도·회전 수·펀치 크기 같은 '연출'에만 쓰이고 결과(눈금)에는 영향이 없다.
func play(tool_id: StringName, result: Dictionary, power: float = 0.5, continues_chain: bool = false) -> void:
	_stop_playback()
	_shown_sent = false
	if not continues_chain or hold_owner != _kept_prop_owner or tool_id != _kept_prop_tool:
		_kept_prop_count = 0
		_kept_prop_owner = hold_owner
		_kept_prop_tool = tool_id
	modulate = Color.WHITE  # 도박사 과열로 그을린 색을 지운다
	if instant or not supports(tool_id):
		last_display = _final_text(tool_id, result)
		return
	_power = clampf(power, 0.0, 1.0)
	_result = result
	# 이어서 당길 리볼버는 다음 시도까지 그림을 남긴다. 해적 룰렛은 1.3.1부터 보드 위 대기 통(MainBoard._pirate_idle)이 칼을 꽂은 채 이어 받는다
	# (예전에는 이 그림을 남겨 둔 동안 [칼 꽂기] 버튼이 숨어 스페이스로만 꽂을 수 있었다 - 제보)
	_hold_after = tool_id == &"REVOLVER" and bool(result.get("can_continue", false))
	if tool_id in [&"HOLDEM", &"DICE_HWATU", &"DICE_TAROT", &"DICE_MAHJONG", &"YUT", &"LIFE_ROULETTE", &"SLOT_777", &"REVOLVER", &"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE", &"DICE_PIRATE", &"DICE_SCRATCH", &"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE", &"DICE_PUNCH", &"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING"]:
		last_display = ""
	_mode = tool_id
	_t = 0.0
	_settled = false
	_speed = speed_for(tool_id)
	tossing = TOSS_TOOLS.has(tool_id)
	_build(tool_id)
	_position_center()
	if anchor_view_at.is_finite() and skip_place:
		var held: Control = _dart_view if tool_id == &"DICE_DARTS" else (_pirate_view if tool_id == &"DICE_PIRATE" else (_v150_view if tool_id == &"DICE_FISHING" else null))
		if held != null:
			position = anchor_view_at - Vector2(size.x * 0.5, held.size.y * 0.5)  # 그림은 맨 위(이름표 숨김)라 세로 가운데는 그림 높이의 절반
	if not is_equal_approx(table_scale, 1.0) and not TOSS_TOOLS.has(tool_id):
		pivot_offset = size / 2.0
		scale = Vector2.ONE * table_scale
	if interactive and ToolHandGate.supports(tool_id):
		_hand_gate = ToolHandGate.new()
		_hand_gate.on_board = not is_equal_approx(table_scale, 1.0)  # 카드 시점(마작): 어두운 막·초록 판 없이 매트 위에
		var hand_details: Dictionary = (result.get("details", {}) as Dictionary).duplicate()
		hand_details["_kept_count"] = _kept_prop_count
		_hand_gate.setup(tool_id, hand_details)
		_hand_gate.set_result_caption(_card_result_caption)
		_hand_gate.interacted.connect(func() -> void: _gate_wait = 0.0)
		add_child(_hand_gate)
		_hand_gate.top_level = true
		_hand_gate.global_position = center  # 보드 한가운데
		_root.visible = false  # 손으로 다 꺼낼 때까지 원래 연출은 기다린다
		if DROP_TOOLS.has(tool_id) and not continues_chain:
			_drop_gate()
		_gate_wait = 0.0
	if tossing:
		_begin_toss()
	elif (PLACE_TOOLS.has(tool_id) or DROP_TOOLS.has(tool_id)) and _hand_gate == null and not continues_chain and not skip_place:
		_begin_place(DROP_TOOLS.has(tool_id))
	active = true
	visible = true
	var cues:Array[Dictionary]=[]
	if tool_id==&"DICE_DARTS":
		cues=[PresentationAudio.cue(0.02,&"dart_throw"),PresentationAudio.cue(DartBoardView.FLIGHT_TIME,&"dart_hit")]
		if bool(_result.get("details",{}).get("bull",false)):cues.append(PresentationAudio.cue(DartBoardView.FLIGHT_TIME+0.14,&"dart_bull"))
	elif tool_id==&"DICE_STOCK":
		var details:Dictionary=_result.get("details",{})
		var change:int=int(details.get("delta",0))
		cues.append(PresentationAudio.cue(StockChartView.BOOT_TIME*0.1,&"ui_click",-6.0))  # 태블릿 화면이 켜지는 딸깍
		if change!=0:cues.append(PresentationAudio.cue(StockChartView.LIVE_AT,&"stock_up" if change>0 else &"stock_down"))
		var event:StringName=StringName(details.get("event",&""))
		if event==ToolStockChart.EVENT_LIMIT_UP:cues.append(PresentationAudio.cue(StockChartView.STAMP_AT,&"stock_bull"))
		elif event==ToolStockChart.EVENT_DELISTED:cues.append(PresentationAudio.cue(StockChartView.STAMP_AT,&"stock_bear"))
	elif tool_id == &"DICE_OMIKUJI":
		for at: float in [0.27, 0.50, 0.72]:
			cues.append(PresentationAudio.cue(at, &"yut_clack", -8.0))
		cues.append(PresentationAudio.cue(OmikujiView.DRAW_AT, &"omikuji_draw", -6.0))
		cues.append(PresentationAudio.cue(OmikujiView.UNROLL_AT, &"paper_unfold", -8.0))
		cues.append(PresentationAudio.cue(OmikujiView.REVEAL_AT, &"card_pick", -5.0))
		var fortune: StringName = _result.get("details", {}).get("fortune", &"good")
		if fortune in [&"great", &"worst"]:
			cues.append(PresentationAudio.cue(OmikujiView.REVEAL_AT + 0.08, &"good" if fortune == &"great" else &"bad", -6.0))
		if fortune == &"great":
			cues.append(PresentationAudio.cue(OmikujiView.FOLD_AT, &"ticket_rustle", -10.0))
			cues.append(PresentationAudio.cue(OmikujiView.TIE_AT, &"ticket_rustle", -9.0))
	elif tool_id == &"DICE_CAPSULE":
		cues.append(PresentationAudio.cue((CapsuleGachaView.TURN_AT - 0.12) if interactive else (CapsuleGachaView.COIN_AT + 0.45), &"toy_click", -8.0))  # 동전이 들어가는 딸깍
		if not interactive:  # 내가 돌리는 레버는 돌린 만큼 딸깍 소리를 낸다 (_turn_capsule)
			for at: float in [0.95, 1.15, 1.35, 1.55]:
				cues.append(PresentationAudio.cue(at, &"yut_clack", -11.0))
		cues.append(PresentationAudio.cue(CapsuleGachaView.DROP_AT, &"card_throw", -8.0))
		cues.append(PresentationAudio.cue(CapsuleGachaView.OPEN_AT, &"icecream_snap", -5.0))
		cues.append(PresentationAudio.cue(CapsuleGachaView.REVEAL_AT, &"good" if bool(_result.get("details", {}).get("secret", false)) else &"card_pick", -6.0))
	elif tool_id == &"DICE_PIRATE":
		cues.append(PresentationAudio.cue(PirateBarrelView.STAB_END - 0.04, &"toy_click", -6.0))
		if bool(_result.get("details", {}).get("popped", false)):
			cues.append(PresentationAudio.cue(PirateBarrelView.POP_AT, &"bad", -4.0))
		elif not bool(_result.get("can_continue", false)):
			cues.append(PresentationAudio.cue(PirateBarrelView.THUNK_END, &"good", -6.0))
	elif tool_id == &"DICE_SCRATCH" and interactive:
		var manual_details: Dictionary = _result.get("details", {})
		cues.append(PresentationAudio.cue(ScratchTicketView.REVEAL_AT, &"good" if int(manual_details.get("matches", 0)) >= 2 or bool(manual_details.get("golden", false)) else &"card_pick", -6.0))
	elif tool_id == &"DICE_SCRATCH":
		for cell: int in 3:
			for stroke: int in 3:
				cues.append(PresentationAudio.cue(ScratchTicketView.SCRATCH_START + cell * ScratchTicketView.SCRATCH_EACH + stroke * 0.14, &"ticket_rustle", -12.0))
		var scratch_details: Dictionary = _result.get("details", {})
		cues.append(PresentationAudio.cue(ScratchTicketView.REVEAL_AT, &"good" if int(scratch_details.get("matches", 0)) >= 2 or bool(scratch_details.get("golden", false)) else (&"bad" if int(scratch_details.get("matches", 0)) == 0 else &"card_pick"), -6.0))
	elif tool_id == &"DICE_PUNCH":
		for cue: Array in PunchMachineView.sound_cues(_result):
			cues.append(PresentationAudio.cue(float(cue[0]), cue[1], float(cue[2]),-1.0,float(cue[3]) if cue.size()>3 else 1.0))
	elif V150ToolView.supports(tool_id):
		for cue: Array in V150ToolView.sound_cues(tool_id, _result):
			cues.append(PresentationAudio.cue(float(cue[0]), cue[1], float(cue[2]), -1.0, float(cue[3]) if cue.size() > 3 else 1.0))
	elif V140ToolView.KINDS.has(tool_id):
		for cue: Array in V140ToolView.sound_cues(tool_id, _result):
			cues.append(PresentationAudio.cue(float(cue[0]), cue[1], float(cue[2]),-1.0,float(cue[3]) if cue.size()>3 else 1.0))
	elif tool_id == &"DICE_COOKIE":
		cues.append(PresentationAudio.cue(0.18, &"toy_click", -9.0))
		for at: float in [0.55, 0.72, 0.88]:
			cues.append(PresentationAudio.cue(at, &"yut_clack", -12.0))
		cues.append(PresentationAudio.cue(FortuneCookieView.CRACK_AT, &"cookie_crack", -4.0))
		cues.append(PresentationAudio.cue(FortuneCookieView.UNFOLD_AT, &"paper_unfold", -9.0))
		cues.append(PresentationAudio.cue(FortuneCookieView.REVEAL_AT, &"good" if bool(_result.get("details", {}).get("jackpot", false)) else &"card_pick", -6.0))
	elif tool_id == &"DICE_ICECREAM":
		cues.append(PresentationAudio.cue(IceCreamView.BITE_AT, &"icecream_snap", -5.0))
		cues.append(PresentationAudio.cue(IceCreamView.REVEAL_AT, &"icecream_reveal", -7.0))
		if bool(_result.get("details", {}).get("again", false)):
			cues.append(PresentationAudio.cue(IceCreamView.STICK_LAND_AT, &"stick_land", -8.0))
			cues.append(PresentationAudio.cue(IceCreamView.REFILL_AT, &"good", -6.0))
	if V140ToolView.KINDS.has(tool_id) or V150ToolView.supports(tool_id) or tool_id == &"DICE_PUNCH":
		_total=maxf(_total,PresentationAudio.tail(cues))
	_new_audio.start(self,cues)
	await finished


## 진행 중인 연출을 즉시 끝내고 숨긴다 (새 게임 등).
func cancel() -> void:
	_kept_prop_count = 0
	_kept_prop_owner = -1
	_kept_prop_tool = &""
	_stop_playback()


func _stop_playback() -> void:
	_result_hold = -1.0
	_new_audio.cancel()
	_scratch_gate = false
	_scratch_drag = false
	_scratch_released = false
	if _hand_gate != null:
		_hand_gate.queue_free()
		_hand_gate = null
	_capsule_gate = false
	_slot_lever_gate = false
	_slot_lever_drag = false
	_slot_lever_touch = -1
	_capsule_released = false
	_capsule_progress = 0.0
	_capsule_clicks = 0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	holding = false
	_augment_hold = 0.0
	if has_meta("gambler_tint_owner"):
		remove_meta("gambler_tint_owner")
	modulate = Color.WHITE
	_end_linger()
	scale = Vector2.ONE
	rotation = 0.0
	placing_time = -1.0
	_place_pause = 0.0
	_hopping = false
	_toss_base_scale = 1.0
	if _contact_fx != null:
		_contact_fx.marks.clear()
		_contact_fx.hide()
	modulate.a = 1.0
	if _dice_3d != null:
		_dice_3d.stop_rendering()
	if _mahjong_3d != null:
		_mahjong_3d.stop_rendering()
	if _yut_3d != null:
		_yut_3d.stop_rendering()
	if _wheel != null:
		_wheel.stop_rendering()
	if _slot_3d != null:
		_slot_3d.stop_rendering()
	if _toy_gun != null:
		_toy_gun.stop_rendering()
	if not active:
		visible = false
		return
	active = false
	visible = false
	finished.emit()


## 화면 정중앙(보드 한가운데)으로 위치를 맞춘다.
func _position_center() -> void:
	reset_size()
	position = center - size / 2.0


## 투척 준비: 던진 사람 프로필에서 출발한다. 3D 판 안의 그림자 대신 보드 바닥에 타원 그림자를 깐다.
func _begin_toss() -> void:
	var dice: bool = _mode != &"YUT"
	_last_contact = -1
	_toss_view = _dice_3d if dice else _yut_3d
	if dice and _dice_3d.shadow != null:
		_dice_3d.shadow.visible = _mode == &"CHINCHIRO"
	_hopping = hop_from.is_finite() and _mode in [&"D6", &"CHINCHIRO", &"YUT"]
	_toss_base_scale = hop_scale if _hopping else 1.0
	_toss_start = hop_from if _hopping else (toss_from if toss_from.is_finite() else center + Vector2(0.0, 260.0))
	if _ground_shadow == null:
		_ground_shadow = GroundShadow.new()
		add_child(_ground_shadow)
	_ground_shadow.visible = _mode == &"D6"  # 친치로 그릇·윷은 3D 공간에서 깊이를 판정한다.
	# top_level은 형제 순서와 별개로 그려진다. 명시적인 z로 면 위에 그림자가 덮이지 않게 한다.
	_ground_shadow.z_index = 0
	_root.z_index = 2
	if _contact_fx == null:
		_contact_fx = ContactFX.new()
		add_child(_contact_fx)
	_contact_fx.visible = _mode != &"CHINCHIRO"
	# Result captions are screen-space overlays, not VBox layout participants.
	# Otherwise a text resize can move the label back into the die on the next sort.
	_die_label.reparent(self, false)
	_die_label.top_level = true
	_die_label.z_index = 3
	_die_label.pivot_offset = Vector2.ZERO
	if _mode == &"CHINCHIRO" and not _hopping:
		_dice_3d.set_bowl_entry(_toss_start - center - TOSS_LAND_OFFSET)
	if _hopping and hop_pose is Transform3D and dice:
		_dice_3d.start_from(hop_pose)  # 소품 주사위의 자세에서 이어서 돈다 (첫 프레임이 튀지 않게)
	if _hopping and hop_pose is Array and _mode == &"YUT":
		_yut_3d.start_from(hop_pose)  # 보드에 놓여 있던 윷가락 자세에서 그대로 위로 던져진다
	if _mode == &"YUT" and _yut_3d.result_value == 0 and not _hopping:
		_configure_yut_nak()
	modulate.a = 0.0
	_update_toss(0.0)


## 내려놓기 준비: 다 놓인 자리(지금 자리)를 기억하고, 굴린 사람 쪽에서 작게 들려 있는 모습으로 시작한다.
func _begin_place(drop: bool = false) -> void:
	_place_target = position
	_dropping = drop
	_place_scale = scale.x  # 카드 시점 배율(table_scale)이 걸려 있으면 그 크기로 놓인다
	var source: Vector2 = place_from if place_from.is_finite() else (toss_from if toss_from.is_finite() else center + Vector2(0.0, 260.0))
	_place_from = source - size / 2.0
	_rising = drop and RISE_TOOLS.has(_mode)
	if _rising:
		_place_from = _place_target + Vector2(0.0, DROP_HEIGHT)  # 태블릿처럼 아래에서 위로 꺼내 든다
	elif drop:
		_place_from = _place_target - Vector2(0.0, DROP_HEIGHT)  # 바로 위에서 떨어진다
	var stage_rect: Rect2 = _stage.get_global_rect() if _stage != null else Rect2(center - Vector2(80, 0), Vector2(160, 60))
	_place_base = Vector2(stage_rect.get_center().x, stage_rect.end.y - 6.0)
	if _ground_shadow == null:
		_ground_shadow = GroundShadow.new()
		add_child(_ground_shadow)
	_ground_shadow.z_index = 0
	_ground_shadow.set_meta("width", clampf(stage_rect.size.x * 0.78, 90.0, 420.0))
	_root.z_index = 2
	if _contact_fx == null:
		_contact_fx = ContactFX.new()
		add_child(_contact_fx)
	_contact_fx.marks.clear()
	_contact_fx.show()
	if is_equal_approx(_place_scale, 1.0):
		pivot_offset = _place_base - _place_target  # 바닥 가운데를 기준으로 눌렸다 펴진다 (카드 시점 배율이 걸렸으면 가운데 기준 그대로)
	# 스크래치 복권은 나무 계산대(CardMat)를 들고 와 내려놓은 다음에 복권이 떨어진다 (1.3.1)
	placing_time = -PLACE_AFTER_COUNTER if _mode == &"DICE_SCRATCH" and drop else 0.0
	_place_pause = CAPSULE_LOOK_PAUSE if _mode == &"DICE_CAPSULE" and drop else 0.0
	_place_landed = false
	_update_place(placing_time)


## 들고 와서(호를 그리며 커진다) 바닥에 닿으면 살짝 눌렸다 펴지고, 닿은 자리에 먼지가 인다. 그림자는 놓일 자리에 깔린 채 진해진다.
func _update_place(t: float) -> void:
	var land_at: float = DROP_TIME if _dropping else PLACE_TIME
	var u: float = clampf(t / land_at, 0.0, 1.0)
	var eased: float = (1.0 - pow(1.0 - u, 3.0)) if _rising else (u * u if _dropping else 1.0 - pow(1.0 - u, 3.0))  # 떨어질 때는 점점 빨라지고, 꺼내 들 때는 부드럽게 멈춘다
	position = _place_from.lerp(_place_target, eased) + (Vector2.ZERO if _dropping else Vector2(0.0, -sin(PI * u) * PLACE_LIFT))
	var settle: float = clampf((t - land_at) / PLACE_SETTLE, 0.0, 1.0)
	if u < 1.0:
		scale = Vector2.ONE * _place_scale * (1.0 if _dropping else lerpf(0.42, 1.0, eased))
		if _dropping:
			modulate.a = clampf(u * 6.0, 0.0, 1.0)
	else:
		modulate.a = 1.0
		var squash: float = sin(PI * settle) * (1.0 - settle) * (0.0 if _rising else (DROP_SQUASH if _dropping else 0.09))
		scale = Vector2(1.0 + squash, 1.0 - squash) * _place_scale
	if _ground_shadow != null:
		var width: float = float(_ground_shadow.get_meta("width", 200.0)) * lerpf(0.55, 1.0, eased)
		_ground_shadow.visible = not _rising and t >= 0.0  # 손에 든 태블릿은 바닥 그림자 없이, 떨어지기 전에는 그림자도 없이
		_ground_shadow.size = Vector2(width, width * 0.22)
		_ground_shadow.global_position = _place_base - _ground_shadow.size / 2.0
		_ground_shadow.modulate.a = lerpf(0.6, 2.4, eased)  # 기본 그림자(옅은 연기)를 판 위 물건 무게만큼 진하게
		if _mode==&"DICE_SCRATCH" and _scratch_view!=null:
			# A paper ticket rests on the wooden counter, rather than casting a
			# heavy floating-machine shadow below its transparent viewport margin.
			_ground_shadow.size=Vector2(width,width*.04)
			_ground_shadow.global_position=_scratch_view.get_global_transform()*(ScratchTicketView.SIZE*.5+Vector2(0,110))-_ground_shadow.size*.5
			_ground_shadow.modulate.a=.55*eased
	if _contact_fx != null:
		_contact_fx.marks.clear()
		var age: float = t - land_at
		if age >= 0.0 and age < 0.20 and not _rising:  # 들어 올린 태블릿은 바닥에 먼지를 일으키지 않는다
			_contact_fx.marks.append({"at": _place_base, "age": age, "strength": 1.4 if _dropping else 1.0})
		_contact_fx.queue_redraw()
	if t >= land_at and not _place_landed:
		_place_landed = true
		if _rising:
			Sfx.play(&"card_pick", -6.0)  # 태블릿을 들어 올린 딸깍
		else:
			Sfx.play(&"thud", -3.0 if _dropping else -9.0, 0.0, 0.8 if _dropping else 0.9)  # 쿵
	if t >= land_at + maxf(PLACE_SETTLE, 0.20):
		position = _place_target
		scale = Vector2.ONE * _place_scale
		modulate.a = 1.0
		placing_time = -1.0
		if _contact_fx != null:
			_contact_fx.marks.clear()
			_contact_fx.queue_redraw()


## 투척이 내려앉는 자리: 제자리 점프면 튄 자리 바로 앞, 아니면 보드 마당 한가운데.
## 손으로 다루는 첫 장면(과자 접시·아이스박스·오미쿠지 통·마작 패)도 위에서 쿵 떨어져 놓인다 (꺼내기).
func _drop_gate() -> void:
	if _hand_gate == null:
		return
	var gate: Control = _hand_gate
	var landed: Vector2 = gate.global_position
	gate.global_position = landed - Vector2(0.0, DROP_HEIGHT)
	gate.modulate.a = 0.0
	var fall := gate.create_tween()
	fall.tween_property(gate, "global_position", landed, DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(gate, "modulate:a", 1.0, DROP_TIME * 0.3)
	fall.tween_callback(func() -> void: Sfx.play(&"thud", -3.0, 0.0, 0.8))
	fall.tween_property(gate, "scale", Vector2(1.0 + DROP_SQUASH, 1.0 - DROP_SQUASH), 0.06)
	fall.tween_property(gate, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _toss_target() -> Vector2:
	if _hopping:
		return _toss_start + (HOP_DRIFT if _mode == &"D6" else Vector2.ZERO)  # 친치로 그릇은 제자리에 있고 주사위만 그 안에서 튄다
	return center + TOSS_LAND_OFFSET


func _configure_yut_nak() -> void:
	var origin: Vector2 = center+TOSS_LAND_OFFSET
	var direction := Vector2(1.0,0.60).normalized()
	var rim: Vector2 = origin+direction*300.0
	for index: int in toss_board_outline.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(origin,origin+direction*2000.0,toss_board_outline[index],toss_board_outline[(index+1)%toss_board_outline.size()])
		if hit != null:
			rim = hit
			break
	var end: Vector2 = rim+direction*110.0
	var start: Vector2 = origin+Vector2(YutThrow3D.FINAL_X[3]*YutThrow3D.VIEW_SIZE.y/YutThrow3D.CAMERA_SIZE,0)
	var fraction: float = start.distance_to(rim)/maxf(start.distance_to(end),1.0)
	_yut_3d.set_nak_exit(end-origin,fraction)


func _toss_ground(u: float) -> Vector2:
	var target: Vector2 = _toss_target()
	var direction: Vector2 = (target - _toss_start).normalized()
	var eased: float = 1.0 - pow(1.0 - u, 2.0)
	var curve: Vector2 = direction.orthogonal() * 18.0 * sin(PI * u) * (1.0 - u)
	return _toss_start.lerp(target, eased) + curve


## 실제 렌더 영역의 중심을 맞춘다. 결과 글자로 컨테이너 크기가 바뀌어도 착지한 물체는 움직이지 않는다.
func _place_toss_body(view_center: Vector2) -> void:
	pivot_offset = size / 2.0
	position = view_center - size / 2.0
	global_position += view_center - _toss_view.get_global_transform() * (_toss_view.size / 2.0)


func _update_contacts(t: float) -> void:
	_contact_fx.marks.clear()
	if _mode != &"YUT":
		for index: int in TOSS_CONTACTS.size():
			var contact: float = TOSS_CONTACTS[index]
			var age: float = t - contact * TOSS_LAND_TIME
			if age >= 0.0 and age < 0.20:
				_contact_fx.marks.append({"at": _toss_ground(contact) + Vector2(0, SHADOW_DROP), "age": age, "strength": [1.0, 0.65, 0.35][index]})
	else:
		for index: int in 4:
			var age: float = t - real_time(&"YUT", YutThrow3D.impact_time(index))
			if age >= 0.0 and age < 0.20:
				var pixel: Vector2 = _yut_3d.ground_pixel_at(index)
				var render_size := Vector2(_yut_3d.render_view.size)
				var fit: float = minf(_yut_3d.size.x / render_size.x, _yut_3d.size.y / render_size.y)
				var local: Vector2 = (_yut_3d.size - render_size * fit) / 2.0 + pixel * fit
				_contact_fx.marks.append({"at": _yut_3d.get_global_transform() * local, "age": age, "strength": 0.48})
	_contact_fx.queue_redraw()


## 포물선과 접지 시각을 공유한다. 남은 수평 속도로 조금 더 굴러간 뒤 멈춘다.
func _update_toss(t: float) -> void:
	if _mode == &"CHINCHIRO":
		_update_bowl_toss(t)
		return
	var travel: float = TOSS_LAND_TIME if _mode != &"YUT" else YUT_TRAVEL_TIME
	var u: float = clampf(t / travel, 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - u, 2.0)
	var ground: Vector2 = _toss_ground(u)
	var height: float = 0.0
	var compression: float = 0.0
	if _mode != &"YUT":
		var start: float = 0.0
		for index: int in TOSS_CONTACTS.size():
			var end: float = TOSS_CONTACTS[index]
			if u <= end:
				var arc: float = clampf((u - start) / (end - start), 0.0, 1.0)
				height = 4.0 * arc * (1.0 - arc) * TOSS_HEIGHT * lerpf(0.75, 1.05, _power) * [1.0, 0.24, 0.065][index]
				if _hopping:
					height *= HOP_HEIGHT  # 제자리 점프는 판 위에서 통통 튀는 정도로
				break
			start = end
		for contact: float in TOSS_CONTACTS:
			var since: float = t - contact * travel
			if since >= 0.0 and since < 0.055:
				compression = maxf(compression, sin(PI * since / 0.055) * 0.045)
	toss_height = height
	var lift: float = clampf(height / TOSS_HEIGHT, 0.0, 1.0)
	var grow: float = lerpf(0.68 if _mode != &"YUT" else 0.58, 1.0, eased)
	if _hopping:
		grow = _toss_base_scale * (1.0 + 0.14 * clampf(height / TOSS_HEIGHT, 0.0, 1.0))  # 제자리 점프: 소품 크기에서 떠오르는 만큼만 살짝 커진다
	scale = Vector2(1.0 + compression, 1.0 - compression) * grow
	var direction: Vector2 = (_toss_target() - _toss_start).normalized()
	rotation = direction.x * 0.10 * sin(PI * u) * (1.0 - u)
	_place_toss_body(ground + Vector2(0.0, -height))
	modulate.a = 1.0 if _hopping else clampf(u * 6.0, 0.0, 1.0)
	if _ground_shadow != null and _ground_shadow.visible:
		var shadow_size: Vector2 = SHADOW_SIZE * grow * (1.0 - 0.5 * lift)
		_ground_shadow.size = shadow_size
		_ground_shadow.position = ground + Vector2(0.0, SHADOW_DROP * grow) - shadow_size / 2.0
		_ground_shadow.modulate.a = 1.0 - 0.7 * lift
		_ground_shadow.queue_redraw()
	_place_toss_label(ground + Vector2(0.0, -height))
	_update_contacts(t)
	if _mode != &"YUT":
		for index: int in TOSS_CONTACTS.size():
			var since: float = t - TOSS_CONTACTS[index] * travel
			if since >= 0.0 and index > _last_contact:
				_last_contact = index
				if since < 0.10 and index < 2:
					Sfx.play(&"thud", -5.0 - index * 7.0, 0.0, 1.05 + index * 0.08)


func _update_bowl_toss(t: float) -> void:
	# The dish stays on the board; only the 3D die travels into its cavity.
	toss_height = 0.0
	scale = Vector2.ONE * _toss_base_scale
	rotation = 0.0
	var landed: Vector2 = _toss_target()
	_place_toss_body(landed)
	_place_toss_label(landed)
	modulate.a = clampf(t / 0.10, 0.0, 1.0)
	for index: int in DiceRoll3D.BOWL_CONTACTS.size():
		var since: float = t - DiceRoll3D.BOWL_CONTACTS[index] * CHINCHIRO_LAND_TIME
		if since >= 0.0 and index > _last_contact:
			_last_contact = index
			if since < 0.10:
				Sfx.play(&"mahjong_tap", -4.0-index*6.0, 0.0, 1.12+index*0.10)


## "N칸 전진!"은 주사위(윷 묶음) 바로 위에 뜬다.
func _place_toss_label(view_center: Vector2) -> void:
	if _die_label == null:
		return
	_die_label.reset_size()
	var above: float = (140.0 if _mode == &"CHINCHIRO" else (96.0 if _mode == &"YUT" else 82.0)) * scale.y
	_die_label.position = view_center + Vector2(-_die_label.size.x * _die_label.scale.x / 2.0, -above - _die_label.size.y * _die_label.scale.y)


## 결과 글자만 톡 띄우고 물체의 반동은 작게 마감한다. 입력은 이미 풀려 있다.
func _update_linger(t: float) -> void:
	var peak: float = PUNCH_SCALE if _mode == &"D6" else 1.0
	var p: float = clampf(t / PUNCH_TIME, 0.0, 1.0)
	var squash := Vector2(1.04, 0.97) if _mode == &"D6" else Vector2.ONE
	var k: Vector2
	if p < 0.3:
		k = Vector2.ONE.lerp(squash, p / 0.3)
	elif p < 0.65:
		k = squash.lerp(Vector2.ONE * peak, (p - 0.3) / 0.35)
	else:
		k = (Vector2.ONE * peak).lerp(Vector2.ONE, (p - 0.65) / 0.35)
	pivot_offset = size / 2.0
	scale = k
	rotation = 0.0
	var landed: Vector2 = _toss_target()
	k *= _toss_base_scale  # 제자리에서 튄 주사위는 보드 위 소품 크기 그대로 남는다
	_place_toss_body(landed - Vector2(0.0, SHADOW_DROP * (k.y - _toss_base_scale)))
	if _ground_shadow != null and _ground_shadow.visible:
		_ground_shadow.size = SHADOW_SIZE * k.x
		_ground_shadow.position = landed + Vector2(0.0, SHADOW_DROP * _toss_base_scale) - _ground_shadow.size / 2.0
		_ground_shadow.modulate.a = 1.0
	if _die_label != null:
		# 도장처럼 크게 떠서 쾅 내려찍고 살짝 튕긴다 (2배 → 1배).
		var pop: float = clampf(t / 0.18, 0.0, 1.0)
		_die_label.scale = Vector2.ONE * Tween.interpolate_value(2.0, -1.0, pop, 1.0, Tween.TRANS_BACK, Tween.EASE_OUT)
		_die_label.modulate.a = 1.0
	_place_toss_label(landed)
	if _mode != &"CHINCHIRO":
		_update_contacts(_total + t)
	var hold: float = result_hold_time if HeroStepCounter.shows(_mode) else LINGER_TIME  # 카운터와 같이 사라진다
	modulate.a = 1.0 if t < hold else clampf(1.0 - (t - hold) / FADE_TIME, 0.0, 1.0)
	if t >= hold + FADE_TIME:
		_end_linger()


func _end_linger() -> void:
	if _linger < 0.0:
		return
	_linger = -1.0
	scale = Vector2.ONE
	modulate.a = 1.0
	if not active:
		visible = false


## 보드 위로 던진 도구의 "N칸 전진!" 글자 크기 (도장 알림과 같은 결).
const RESULT_STAMP_PX: int = 52


func _outline(label: Label, width: int) -> void:
	label.add_theme_constant_override("outline_size", width)
	label.add_theme_color_override("font_outline_color", Color("1b1f2b"))


## Keep the settled, real face readable during a result augment; no new roll.
func hold_augmented_result(seconds: float, caption: String) -> void:
	if _linger>=0.0 and not active:
		_augment_hold = maxf(_augment_hold,seconds)
		if _die_label!=null:
			_die_label.text = caption
			_die_label.hide()  # The augment owns the result caption while it is held.
			last_display = caption

func _process(delta: float) -> void:
	_refresh_input_filter()
	if not _shown_sent and (active or _linger >= 0.0) and _die_label != null and is_instance_valid(_die_label) and _die_label.modulate.a >= 0.99:
		_shown_sent = true
		result_shown.emit()
	if _result_hold >= 0.0 and not active:
		_result_hold += delta
		modulate.a = clampf(1.0 - (_result_hold - result_hold_time) / FADE_TIME, 0.0, 1.0)
		if _result_hold >= result_hold_time + FADE_TIME:
			_result_hold = -1.0
			modulate.a = 1.0
			visible = false
		return
	if _linger >= 0.0 and not active:
		if _augment_hold>0.0:
			_augment_hold = maxf(_augment_hold-delta,0.0)
			_linger = maxf(_linger,PUNCH_TIME)
			_update_linger(_linger)
			return
		_linger += delta
		_update_linger(_linger)
		return
	if not active:
		return
	if _hand_gate != null:
		# 손으로 꺼내는 첫 장면: 다 꺼낼 때까지 연출 시계를 멈춘다. 오래 손대지 않으면 남은 것을 저절로 고른다.
		_gate_wait += delta
		if _gate_wait >= GATE_AUTO_AFTER and _hand_gate.waiting():
			_hand_gate.auto_finish()
		if not _hand_gate.complete():
			return
		# The interaction view has already revealed its own result in place.
		# Never restart the legacy drop/bite/shake/slam scene after it.
		_hand_gate.queue_free()
		_hand_gate = null
		last_display = _final_text(_mode,_result)
		if not bool(_result.get("reroll",false)): _kept_prop_count=0
		elif (_mode==&"DICE_OMIKUJI" and _result.get("details",{}).get("fortune")==&"great") or (_mode==&"DICE_ICECREAM" and bool(_result.get("details",{}).get("again",false))): _kept_prop_count+=1
		active=false
		if HeroStepCounter.shows(_mode): _result_hold=0.0  # 칸수 카운터가 뜰 동안 결과를 남겼다가 같이 사라진다
		else: visible=false
		finished.emit()
		return
	if placing_time != -1.0:  # 내려놓는 중 (계산대를 기다리는 동안은 음수)
		placing_time += delta
		_update_place(placing_time)
	if _slot_lever_gate:
		_slot_lever_wait+=delta
		if _slot_lever_wait>=12.0:
			pull_slot_lever(1.0)
		else:
			return # No drum motion/result timer until the handle is pulled.
	if _capsule_gate:
		# 캡슐 레버: 동전이 들어간 뒤 레버 앞에서 멈춘다. 끌어서 돌린 만큼 레버가 돌고, 한 바퀴 다 돌리면(또는 오래 두면) 캡슐이 떨어진다.
		_gate_wait += delta
		var span: float = CapsuleGachaView.TURN_END - CapsuleGachaView.TURN_AT
		if _capsule_progress >= 1.0 or _gate_wait >= SCRATCH_AUTO_AFTER:
			_capsule_gate = false
			_capsule_released = true
			_t = CapsuleGachaView.TURN_AT + clampf(_capsule_progress, 0.0, 1.0) * span
			_title.text = _capsule_title
			_title.visible = false
		else:
			_update(CapsuleGachaView.TURN_AT + _capsule_progress * span)
			return
	if _scratch_gate:
		# 직접 긁기: 다 긁을 때까지 동전 순서 앞에서 멈춰 기다린다. 다 긁으면 바로 공개, 너무 오래면 동전이 나머지를 긁는다.
		_scratch_wait += delta
		if _scratch_view == null or _scratch_view.manual_complete():
			_scratch_gate = false
			_scratch_released = true
			_t = ScratchTicketView.REVEAL_AT
		elif _scratch_wait >= SCRATCH_AUTO_AFTER:
			_scratch_gate = false
			_scratch_released = true
			_scratch_view.manual = false
		else:
			_update(_t)
			return
	if _mode in [&"SLOT_777", &"DICE_CAPSULE", &"DICE_STOCK"] and placing_time >= 0.0 and placing_time < DROP_TIME:
		_t = 0.0  # 슬롯머신은 떨어져 놓인 다음에 릴이 돌고, 캡슐 기계는 놓인 다음에, 태블릿은 다 꺼내 든 다음에 화면이 켜진다 (1.3.1)
	elif _place_pause > 0.0 and (placing_time == -1.0 or placing_time >= DROP_TIME):
		_place_pause -= delta  # 캡슐 기계: 내려앉고 잠깐 있다가 레버 쪽으로 다가간다
		_t = 0.0
	else:
		_t += delta
	if interactive and not _capsule_released and _mode == &"DICE_CAPSULE" and _t >= CapsuleGachaView.TURN_AT:
		_t = CapsuleGachaView.TURN_AT
		_capsule_gate = true
		_gate_wait = 0.0
		_capsule_title = _title.text
		_title.text = L10n.t("레버를 돌리세요!")
		_title.visible = true
	if interactive and not _scratch_released and _mode == &"DICE_SCRATCH" and _scratch_view != null and _scratch_view.manual and _t >= ScratchTicketView.SCRATCH_START:
		_t = ScratchTicketView.SCRATCH_START
		_scratch_gate = true
		_scratch_wait = 0.0
	_new_audio.advance(_t)
	_update(_t)
	if _mode == &"SLOT_777" and _slot_3d != null and _slot_3d.manual:
		var slot_total: float = _slot_3d.total_time()
		_total = slot_total if slot_total < INF else _t + 1.0
	if _t >= _total:
		if not bool(_result.get("reroll", false)):
			_kept_prop_count = 0
		elif (_mode == &"DICE_OMIKUJI" and _result.get("details", {}).get("fortune") == &"great") or (_mode == &"DICE_ICECREAM" and bool(_result.get("details", {}).get("again", false))):
			_kept_prop_count += 1
		active = false
		# 투척은 결과를 띄운 채 잠깐 남는다 (말 이동이 바로 시작된다). 그 밖의 연출은 바로 사라진다.
		if tossing:
			_linger = 0.0
			_update_linger(0.0)
		elif _hold_after:
			holding = true  # 이어서 당길 리볼버: 다음 당기기(play)나 차례 끝(cancel)까지 그대로 둔다
		elif HeroStepCounter.shows(_mode):
			_result_hold = 0.0  # HANDOFF-092 후속: 소품·결과 알약을 남긴 채 칸수 카운터를 더해 띄우고, 둘이 같이 사라진다
		else:
			visible = false
		if _dice_3d != null:
			_dice_3d.stop_rendering()
		if _mahjong_3d != null:
			_mahjong_3d.stop_rendering()
		if _yut_3d != null:
			_yut_3d.stop_rendering()
		if _wheel != null:
			_wheel.stop_rendering()
		if _slot_3d != null:
			_slot_3d.stop_rendering()
		if _toy_gun != null:
			_toy_gun.stop_rendering()
		finished.emit()


# ---------------------------------------------------------------------------
# 화면 구성
# ---------------------------------------------------------------------------

## 미리 그려 둔 도구 화면을 넘겨받는다 (ToolWarmup, 1.3.1). 그 도구 화면이 아직 없을 때만 받아 다음 굴림부터 그대로 쓴다.
func adopt_view(tool_id: StringName, view: Control) -> bool:
	if active or view == null:
		return false
	match tool_id:
		&"YUT":
			if _yut_3d != null: return false
			_yut_3d = view as YutThrow3D
		&"SLOT_777":
			if _slot_3d != null: return false
			_slot_3d = view as SlotMachine3D
		&"LIFE_ROULETTE":
			if _wheel != null: return false
			_wheel = view as RouletteSpin3D
		&"REVOLVER":
			if _toy_gun != null: return false
			_toy_gun = view as ToyFlagGun3D
		&"DICE_MAHJONG":
			if _mahjong_3d != null: return false
			_mahjong_3d = view as MahjongSlam3D
		&"DICE_DARTS":
			if _dart_view != null: return false
			_dart_view = view as DartBoardView
		&"DICE_CAPSULE":
			if _capsule_view != null: return false
			_capsule_view = view as CapsuleGachaView
		&"DICE_PIRATE":
			if _pirate_view != null: return false
			_pirate_view = view as PirateBarrelView
		&"DICE_COOKIE":
			if _cookie_view != null: return false
			_cookie_view = view as FortuneCookieView
		&"DICE_SCRATCH":
			if _scratch_view != null: return false
			_scratch_view = view as ScratchTicketView
		_:
			return false
	view.hide()
	view.reparent(self, false)  # 미리 그리던 작은 상자의 크기·투명도를 따라오지 않게
	view.modulate = Color.WHITE
	return true


## 판이 끝나면 다시 쓰던 도구 화면을 모두 지운다 (다음 판은 다시 미리 그린다). 기본 주사위는 남긴다.
func release_views() -> void:
	if active:
		return
	for view: Variant in [_yut_3d, _slot_3d, _wheel, _toy_gun, _mahjong_3d] + _reused_views():
		if view != null and is_instance_valid(view):
			(view as Node).queue_free()
	_yut_3d = null
	_slot_3d = null
	_wheel = null
	_toy_gun = null
	_mahjong_3d = null
	_dart_view = null
	_capsule_view = null
	_pirate_view = null
	_cookie_view = null
	_scratch_view = null
	_v140_view = null
	_v150_view = null
	_punch_view = null


## 다시 쓰는 소품 연출 화면 (만들어 둔 것만).
func _reused_views() -> Array:
	var views: Array = []
	for view: Variant in [_dart_view, _capsule_view, _pirate_view, _scratch_view, _cookie_view, _v140_view, _v150_view, _punch_view]:
		if view != null and is_instance_valid(view):
			views.append(view)
	return views


## 소품 연출 화면을 무대에 올린다 (처음이면 만들고, 있으면 다시 쓴다).
func _stage_view(view: Control) -> Control:
	if view.get_parent() == null:
		_stage.add_child(view)
	elif view.get_parent() != _stage:
		view.reparent(_stage)
	view.show()
	return view

func _clear() -> void:
	# Keep one viewport/mesh set across rolls; it does not render when idle.
	if _dice_3d != null:
		_dice_3d.stop_rendering()
		_dice_3d.hide()
		if _dice_3d.get_parent() != self:
			_dice_3d.reparent(self)
	if _mahjong_3d != null:
		_mahjong_3d.stop_rendering()
		_mahjong_3d.hide()
		if _mahjong_3d.get_parent() != self:
			_mahjong_3d.reparent(self)
	if _yut_3d != null:
		_yut_3d.stop_rendering()
		_yut_3d.hide()
		if _yut_3d.get_parent() != self:
			_yut_3d.reparent(self)
	if _wheel != null:
		_wheel.stop_rendering()
		_wheel.hide()
		if _wheel.get_parent() != self:
			_wheel.reparent(self)
	if _slot_3d != null:
		_slot_3d.stop_rendering()
		_slot_3d.hide()
		if _slot_3d.get_parent() != self:
			_slot_3d.reparent(self)
	if _toy_gun != null:
		_toy_gun.stop_rendering()
		_toy_gun.hide()
		if _toy_gun.get_parent() != self:
			_toy_gun.reparent(self)
	# 1.3.1: 3D·화면 안 화면(SubViewport)을 쓰는 소품 연출도 한 번 만든 것을 다시 쓴다 (굴릴 때마다 새로 만들며 멈칫하던 것)
	var reused: Array = _reused_views()
	for view: Variant in reused:
		(view as Control).hide()
		if (view as Node).get_parent() != self:
			(view as Node).reparent(self)
	for parked: Variant in [_mahjong_3d, _yut_3d, _wheel, _slot_3d, _toy_gun] + reused:
		if is_instance_valid(parked): preload("res://scenes/web_3d_budget.gd").park(parked)
	for child: Node in get_children():
		if child == _dice_3d or child == _mahjong_3d or child == _yut_3d or child == _wheel or child == _slot_3d or child == _toy_gun or child == _ground_shadow or child == _contact_fx or reused.has(child):
			continue
		remove_child(child)
		child.queue_free()
	_cards.clear()
	_card_labels.clear()
	_card_faces.clear()
	_card_flipped.clear()
	_card_flip_mask.clear()
	_card_face_colors.clear()
	_card_home.clear()
	_mahjong_names.clear()
	_reel_stopped = [false, false, false]


func _label(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _box(bg: Color, border: Color, radius: int, min_size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = min_size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return panel


func _build(tool_id: StringName) -> void:
	_clear()
	var cached: Dictionary = {&"YUT":_yut_3d, &"SLOT_777":_slot_3d, &"LIFE_ROULETTE":_wheel, &"REVOLVER":_toy_gun, &"DICE_MAHJONG":_mahjong_3d, &"DICE_DARTS":_dart_view, &"DICE_CAPSULE":_capsule_view, &"DICE_PIRATE":_pirate_view, &"DICE_COOKIE":_cookie_view, &"DICE_SCRATCH":_scratch_view}
	var selected: Variant = cached.get(tool_id)
	if is_instance_valid(selected): preload("res://scenes/web_3d_budget.gd").restore(selected)
	var illustrated: bool = tool_id in [&"HOLDEM", &"DICE_HWATU", &"DICE_TAROT", &"DICE_MAHJONG", &"YUT", &"LIFE_ROULETTE", &"SLOT_777", &"REVOLVER"]
	# 네모난 팝업 상자 없이 보드판 위에 바로 그린다 (글자는 굵은 외곽선으로 보드 위에서도 읽힌다)
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if _ground_shadow != null:
		_ground_shadow.visible = false
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 8)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_title = _label("", 14, Color("adb5bd"))
	if illustrated:
		_title.add_theme_font_size_override("font_size", 18)
		_title.add_theme_color_override("font_color", Color("fff3bf"))
	_outline(_title, 6)
	# 1.3.1 글 줄이기: 도구 이름표는 띄우지 않는다 (오른쪽 도구 패널이 이름을 보여 주고, 판 위에는 물건만). 안내가 필요할 때만 켠다 (캡슐 레버).
	_title.visible = false
	_root.add_child(_title)
	_stage = CenterContainer.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	match tool_id:
		&"D6", &"CHINCHIRO":
			_title.text = "기본 주사위" if tool_id == &"D6" else "지하노역장 친치로"
			_total = (CHINCHIRO_LAND_TIME if tool_id == &"CHINCHIRO" else TOSS_LAND_TIME) + RESULT_SUSPENSE  # 멈춘 뒤 뜸 들였다가 결과
			if _dice_3d == null:
				_dice_3d = DiceRoll3D.new()
				_stage.add_child(_dice_3d)
			else:
				_dice_3d.reparent(_stage)
			_dice_3d.show()
			var toss_details: Dictionary = _result.get("details", {})
			_final_face = int(toss_details.get("face", _result.get("steps", 1)))
			if tool_id == &"CHINCHIRO" and toss_details.has("dice"):
				# 친치로 (1.3.1 리워크): 엔진이 정한 사기 주사위 3개의 눈과 쇼벤(그릇 밖으로 나가는 주사위)을 그대로 보여 준다
				var thrown: Array[int] = []
				for value: Variant in toss_details["dice"]:
					thrown.append(int(value))
				_dice_3d.begin_chinchiro(thrown, int(toss_details.get("out_index", -1)), _power)
			else:
				_dice_3d.begin(_final_face, _power, tool_id)
			if HeroStepCounter.shows(tool_id):
				_die_label = ToolStatusPill.new()  # HANDOFF-092: 칸수는 우상단 카운터, 주사위 위에는 족보 알약만
				_die_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			else:
				_die_label = _label("", RESULT_STAMP_PX, Color("ffe066"))
				_outline(_die_label, 16)
			_die_label.modulate.a = 0.0  # 뜸 들이는 동안 숨겨 두고 끝날 때(잔상 시작) 쾅 찍는다
			_root.add_child(_die_label)
		&"YUT":
			_title.text = "전통 박달나무 윷"
			if _yut_3d == null:
				_yut_3d = YutThrow3D.new()
				_stage.add_child(_yut_3d)
			else:
				_yut_3d.reparent(_stage)
			_yut_3d.show()
			_yut_3d.set_mat_visible(false)  # 보드 마당이 곧 윷판이다
			var face: int = int((_result.get("details", {}) as Dictionary).get("face",_result.get("steps",1)))
			_total = real_time(&"YUT", YutThrow3D.result_time(face)) + 0.02
			_yut_3d.begin(face,_power)
			var yut_details: Dictionary = _result.get("details", {})
			var caption: String = ""
			if int(yut_details.get("stack_kept",0)) > 0:
				caption = "%s · 투척 종료" % YUT_NAMES[face]  # HANDOFF-093: 보너스 던지기 낙 → 쌓은 윷은 지키고 던지기만 끝
			elif bool(_result.get("ends_turn",false)) and int(yut_details.get("lost",0)) > 0:
				caption = "%s · 쌓인 윷이 모두 날아갔다 · 턴 종료" % YUT_NAMES[face]  # 낙: 쌓인 눈금도 사라진다
			elif HeroStepCounter.shows(&"YUT") and bool(_result.get("reroll",false)):
				caption = "%s · 쌓음!" % YUT_NAMES[face]  # HANDOFF-092: 쌓인 칸수·한 번 더는 우상단 카운터 (윷·모 캡션에 "한 번 더" 금지)
			elif HeroStepCounter.shows(&"YUT") and int(yut_details.get("stored",0)) > 0:
				caption = "%s · 이제 이동!" % YUT_NAMES[face]
			elif HeroStepCounter.shows(&"YUT"):
				caption = "%s · 턴 종료" % YUT_NAMES[face] if bool(_result.get("ends_turn",false)) else "%s!" % YUT_NAMES[face]
			elif bool(_result.get("reroll",false)):
				caption = "%s · %d칸 쌓음 · 한 번 더!" % [YUT_NAMES[face], int(_result.get("steps",0))]  # 윷·모는 바로 움직이지 않고 쌓는다
			elif int(yut_details.get("stored",0)) > 0:
				caption = "%s · %d칸 쌓음 · 이제 이동!" % [YUT_NAMES[face], int(_result.get("steps",0))]
			else:
				caption = "%s · %s" % [YUT_NAMES[face],"0칸, 턴 종료" if bool(_result.get("ends_turn",false)) else _card_move_text()]
				if not bool(_result.get("ends_turn",false)):
					caption += "!"  # 보드 위로 던진 윷: "걸 · 3칸 전진!"
			_make_card_result(caption)
		&"LIFE_ROULETTE":
			_title.text = "인생게임 회전 룰렛"
			_total = RouletteSpin3D.TOTAL_TIME
			if _wheel == null:
				_wheel = RouletteSpin3D.new()
				_stage.add_child(_wheel)
			else:
				_wheel.reparent(_stage)
			_wheel.show()
			_final_face = int((_result.get("details",{}) as Dictionary).get("face",_result.get("steps",1)))
			_wheel.begin(_final_face,_power)
			var caption: String = "%d · %s" % [_final_face,_card_move_text()]
			if bool(_result.get("reroll",false)):
				caption += " · 한 번 더"
			if HeroStepCounter.shows(&"LIFE_ROULETTE"):
				caption = "★%d!" % _final_face if bool(_result.get("reroll",false)) else ""  # 눈금이 곧 칸수: 알약 생략 (한 번 더는 카운터 머리글)
			_make_card_result(caption)
		&"REVOLVER":
			_title.text = "러시안 룰렛 · 폭죽 리볼버"
			var details: Dictionary = _result.get("details",{})
			var fired: bool = bool(details.get("fired",false))
			var progress: int = int(details.get("lost",0)) if fired else maxi(0,int(details.get("accumulated",0))-3)
			_gun_intro = ToyFlagGun3D.PREP_TIME if progress==0 and not instant else 0.0
			_gun_pull_started = _gun_intro==0.0
			_total = ToyFlagGun3D.total_time(fired)+_gun_intro
			if _toy_gun == null:
				_toy_gun = ToyFlagGun3D.new()
				_stage.add_child(_toy_gun)
			else:
				_toy_gun.reparent(_stage)
			_toy_gun.show()
			_toy_gun.begin(fired,int(details.get("accumulated",0)),int(details.get("lost",0)))
			if _gun_intro>0.0:
				_toy_gun.begin_preparation()
			_make_card_result(ToyFlagGun3D.result_caption(fired,int(details.get("accumulated",0)),int(details.get("lost",0)),bool(_result.get("can_continue",false))))
		&"SLOT_777":
			_title.text = "777 슬롯머신"
			_total = SlotMachine3D.TOTAL_TIME
			if _slot_3d == null:
				_slot_3d = SlotMachine3D.new()
				_stage.add_child(_slot_3d)
			else:
				_slot_3d.reparent(_stage)
			_slot_3d.show()
			_slot_3d.manual = interactive
			_slot_3d.begin((_result.get("details",{}) as Dictionary).get("reels",[0,0,0]),_power)
			_slot_lever_gate=interactive
			_slot_lever_wait=0.0
			_slot_lever_drag=false
			_slot_lever_touch=-1
			if _slot_lever_gate: _slot_3d.set_lever_pull(0.0)
			_make_card_result(_with_move(SlotMachine3D.result_title(_slot_3d.result_values)))
		&"HOLDEM":
			_build_holdem()
		&"DICE_HWATU": _build_hwatu()
		&"DICE_MAHJONG": _build_mahjong()
		&"DICE_TAROT": _build_tarot()
		&"DICE_STOCK":
			_title.text = "엘리아스 주식 차트"
			_total = StockChartView.TOTAL_TIME
			_stock_view = StockChartView.new()  # 화면 구성(_clear)이 지난 그림을 치우므로 매번 새로 만든다
			_stage.add_child(_stock_view)
			_stock_view.begin(_result.get("details", {}))
			_make_card_result(StockChartView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_DARTS":
			_title.text = "불스아이 다트 보드"
			_total = DartBoardView.TOTAL_TIME
			if _dart_view == null or not is_instance_valid(_dart_view):
				_dart_view = DartBoardView.new()
			_stage_view(_dart_view)
			_dart_view.begin(_result.get("details", {}), dart_start_turn)
			_make_card_result(DartBoardView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_OMIKUJI":
			_title.text = "오미쿠지 뽑기통"
			_total = OmikujiView.GREAT_TOTAL_TIME if _result.get("details", {}).get("fortune") == &"great" else OmikujiView.TOTAL_TIME
			_omikuji_view = OmikujiView.new()
			_stage.add_child(_omikuji_view)
			_omikuji_view.begin(_result.get("details", {}), _kept_prop_count)
			_make_card_result(OmikujiView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_CAPSULE":
			_title.text = "캡슐뽑기"
			_total = CapsuleGachaView.TOTAL_TIME
			if _capsule_view == null or not is_instance_valid(_capsule_view):
				_capsule_view = CapsuleGachaView.new()
			_stage_view(_capsule_view)
			var capsule_details: Dictionary = (_result.get("details", {}) as Dictionary).duplicate()
			capsule_details["steps"] = int(_result.get("steps", 0))
			_capsule_view.begin(capsule_details)
			_capsule_view.manual_lever=interactive
			_make_card_result(CapsuleGachaView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_PIRATE":
			_title.text = "해적 룰렛"
			if _pirate_view == null or not is_instance_valid(_pirate_view):
				_pirate_view = PirateBarrelView.new()
			_stage_view(_pirate_view)
			_pirate_view.begin(_result.get("details", {}))
			_total = _pirate_view.total_time
			_make_card_result(PirateBarrelView.caption(_result.get("details", {}), int(_result.get("steps", 0)), bool(_result.get("can_continue", false))))
		&"DICE_SCRATCH":
			_title.text = "스크래치 복권"
			_total = ScratchTicketView.TOTAL_TIME
			if _scratch_view == null or not is_instance_valid(_scratch_view):
				_scratch_view = ScratchTicketView.new()
			_stage_view(_scratch_view)
			_scratch_view.manual = interactive
			_scratch_view.begin(_result.get("details", {}))
			_make_card_result(ScratchTicketView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE":
			_title.text = {&"DICE_CROC": "악어 룰렛", &"DICE_FUKUBIKI": "후쿠비키", &"DICE_SODA": "탄산캔", &"DICE_KARAOKE": "노래방"}[tool_id]
			if _v140_view == null or not is_instance_valid(_v140_view):
				_v140_view = V140ToolView.new()
			_stage_view(_v140_view)
			_v140_view.begin(tool_id, _result)
			_total = _v140_view.total_time
			_make_card_result(V140ToolView.caption(tool_id, _result.get("details", {}), int(_result.get("steps", 0)), bool(_result.get("can_continue", false))))
		&"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING":
			_title.text = {&"DICE_PENCIL": "육각 연필", &"DICE_CLAW": "인형뽑기", &"DICE_FISHING": "강태공 낚싯대"}[tool_id]
			if _v150_view == null or not is_instance_valid(_v150_view):
				_v150_view = V150ToolView.new()
			_stage_view(_v150_view)
			_v150_view.begin(tool_id, _result, _power)
			_total = _v150_view.total_time
			_make_card_result(V150ToolView.caption(tool_id, _result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_PUNCH":
			_title.text = "펀치 머신"
			if _punch_view == null or not is_instance_valid(_punch_view):
				_punch_view = PunchMachineView.new()
			_stage_view(_punch_view)
			_punch_view.begin(_result, _power)
			_total = _punch_view.total_time
			_make_card_result(PunchMachineView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_COOKIE":
			_title.text = "포츈쿠키"
			_total = FortuneCookieView.TOTAL_TIME
			if _cookie_view == null or not is_instance_valid(_cookie_view):
				_cookie_view = FortuneCookieView.new()
			_stage_view(_cookie_view)
			var cookie_details: Dictionary = (_result.get("details", {}) as Dictionary).duplicate()
			cookie_details["steps"] = int(_result.get("steps", 0))
			_cookie_view.begin(cookie_details)
			_make_card_result(FortuneCookieView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
		&"DICE_ICECREAM":
			_title.text = "아이스크림"
			_total = IceCreamView.AGAIN_TOTAL_TIME if bool(_result.get("details", {}).get("again", false)) else IceCreamView.TOTAL_TIME
			_icecream_view = IceCreamView.new()
			_stage.add_child(_icecream_view)
			_icecream_view.begin(_result.get("details", {}), _kept_prop_count)
			_make_card_result(IceCreamView.caption(_result.get("details", {}), int(_result.get("steps", 0))))
	pivot_offset = Vector2.ZERO


## 홀덤: 엔진이 뽑은 다섯 장을 순서대로 공개한다.
func _build_holdem() -> void:
	_title.text = "텍사스 홀덤 딜러"
	var details: Dictionary = _result.get("details", {})
	var models: Array[Dictionary] = []
	var mask: Array[bool] = []
	# 1.3.1 교환: 처음 받은 5장은 모두 뒤집고, 교환한 뒤에는 바꾼 자리만 새로 뒤집는다 (남긴 카드는 앞면 그대로)
	var swapped: Array = details.get("exchanged", [])
	var final: bool = details.has("exchanged")
	var index: int = 0
	for card: Variant in details.get("cards", []):
		models.append(JudgmentCardArt.poker(int(card)))
		_card_faces.append(card_text(int(card)))
		mask.append(not final or swapped.has(index))
		index += 1
	_build_illustrated_row(models, mask, Vector2(96, 144))
	var hand_name: String = MainBoard.HAND_NAMES.get(details.get("hand", &"high_card"), "족보")
	if bool(_result.get("can_continue", false)):
		_make_card_result("%s · %s" % [hand_name, "바꿀 카드를 고르세요"])
	else:
		_make_card_result(_with_move(hand_name))


## 화투: 기존 공개 패는 그대로 두고 새 패만 뒤집는다.
func _build_hwatu() -> void:
	var details: Dictionary = _result["details"]
	var all_cards: Array = details.get("cards", [])
	var fresh: Array = details.get("new_cards", [])
	_title.text = "화투 패"
	var models: Array[Dictionary] = []
	var mask: Array[bool] = []
	for card: Variant in all_cards:
		models.append(JudgmentCardArt.hwatu(int(card)))
		_card_faces.append(ToolHwatu.card_name(int(card)))
		mask.append(fresh.has(card))
	_build_illustrated_row(models, mask, Vector2(104, 148))
	_make_card_result(_with_move(str(details.get("label", ""))))


## 마작: 고정된 세 패를 0.24초 간격으로 탁, 탁, 탁 내려놓는다.
func _build_mahjong() -> void:
	var details: Dictionary = _result["details"]
	_title.text = "리치 마작 만리장성"
	_total = MahjongSlam3D.TOTAL_TIME
	if _mahjong_3d == null:
		_mahjong_3d = MahjongSlam3D.new()
		_stage.add_child(_mahjong_3d)
	else:
		_mahjong_3d.reparent(_stage)
	_mahjong_3d.show()
	_mahjong_3d.begin(details.get("tiles", []))
	var names := HBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation",0)
	_root.add_child(names)
	for tile: Variant in details.get("tiles", []):
		_card_faces.append(ToolMahjong.tile_name(int(tile)))
		_card_flipped.append(false)
		var name_label: Label = _label("",16,UiSkin.INK)
		name_label.custom_minimum_size = Vector2(118,24)
		names.add_child(name_label)
		_mahjong_names.append(name_label)
	var caption: String = _with_move(str(details.get("label", "")))
	if bool(_result.get("reroll",false)):
		caption += " · 한 번 더"
	_make_card_result(caption)


static func _mahjong_color(tile: int) -> Color:
	if tile >= ToolMahjong.HONOR_START:
		return [Color("495057"), Color("2b8a3e"), Color("c92a2a")][tile - ToolMahjong.HONOR_START]
	return [Color("c92a2a"), Color("1c7ed6"), Color("2b8a3e")][tile / 9]


## 타로: 뒷면 카드 5장이 놓이고 그중 한 장만 뒤집혀 운명이 드러난다.
const TAROT_SHORT: Dictionary = {&"fool": "0\n광대", &"chariot": "VII\n전차", &"wheel": "X\n수레바퀴", &"hanged": "XII\n매달린 남자", &"world": "XXI\n세계"}


func _build_tarot() -> void:
	var details: Dictionary = _result["details"]
	_title.text = "점성술사의 타로 덱"
	var flipped: int = int(details.get("flipped", 0))
	var fate: StringName = details.get("fate", &"chariot")
	var models: Array[Dictionary] = []
	var mask: Array[bool] = []
	for index: int in 5:
		models.append(JudgmentCardArt.tarot(fate if index == flipped else &""))
		_card_faces.append(str(TAROT_SHORT[fate]) if index == flipped else "?")
		mask.append(index == flipped)
	_build_illustrated_row(models, mask, Vector2(96, 156), true)
	var text: String = "%s · %s" % [JudgmentCardArt.TAROT[fate][1], "0칸, 턴 종료" if bool(_result.get("ends_turn", false)) else _card_move_text()]
	if HeroStepCounter.shows(&"DICE_TAROT"):
		text = JudgmentCardArt.TAROT[fate][1] + (" · 턴 종료" if bool(_result.get("ends_turn", false)) else "!")
	if bool(_result.get("reroll", false)):
		text += " · 한 번 더"
	if details.has("blessing_booked"):
		text += " · 다음 굴림 +%d" % int(details.blessing_booked)
	_make_card_result(text)


## HANDOFF-092: 카운터가 칸수를 맡는 도구는 족보·사건 이름만, 제외 도구는 예전처럼 " · N칸 전진"을 붙인다.
func _with_move(head: String) -> String:
	if HeroStepCounter.shows(_mode):
		return head + ("!" if not head.ends_with("!") else "")
	return "%s · %s" % [head, _card_move_text()]


func _card_move_text() -> String:
	var steps: int = int(_result.get("steps", 0))
	if steps == 0:
		return "이동 없음"
	return "%d칸 전진" % maxi(steps, 0)


## HANDOFF-093: 보너스 굴림이 실패했지만 앞서 쌓은 칩을 지켰다 (이 굴림만 0칸, 투척 종료).
func _stack_kept() -> bool:
	return int((_result.get("details", {}) as Dictionary).get("stack_kept", 0)) > 0


func _make_card_result(caption: String) -> void:
	if _stack_kept() and caption != "" and not caption.ends_with("투척 종료"):
		caption = "0칸 · 투척 종료"
	_card_result_caption = caption
	if HeroStepCounter.shows(_mode) and _mode != &"REVOLVER":
		# HANDOFF-091: 소품 아래 반투명 상태 알약 (숫자는 HeroStepCounter가 맡는다)
		var pill := ToolStatusPill.new()
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_root.add_child(pill)
		pill.text = caption
		pill.set_kind(ToolStatusPill.kind_for(_result))
		pill.custom_minimum_size = Vector2(pill.pill_width(560.0), ToolStatusPill.HEIGHT)
		pill.text = ""
		pill.modulate.a = 0.0
		if caption == "":
			pill.visible = false  # 눈금이 곧 칸수인 도구(룰렛 등): 알약 생략
			pill.set_meta("empty", true)
		_die_label = pill
		return
	var px: int = RESULT_STAMP_PX - 8 if TOSS_TOOLS.has(_mode) else 22
	_die_label = _label("", px, Color("ffe066") if TOSS_TOOLS.has(_mode) else Color("fff3bf"))
	_outline(_die_label, 16 if TOSS_TOOLS.has(_mode) else 10)
	_root.add_child(_die_label)
	var font: Font = _die_label.get_theme_font("font")
	_die_label.custom_minimum_size = Vector2(font.get_string_size(L10n.t(caption), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 24.0, px + 14.0)
	_die_label.modulate.a = 0.0


func _build_illustrated_row(models: Array[Dictionary], mask: Array[bool], card_size: Vector2, hidden_rest: bool = false) -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var flips: int = 0
	for index: int in models.size():
		var card := JudgmentCard.new()
		card.configure(models[index], card_size)
		row.add_child(card)
		var already_front: bool = not mask[index] and not hidden_rest
		card.set_face_up(already_front)
		_cards.append(card)
		_card_flipped.append(already_front)
		_card_flip_mask.append(mask[index])
		_card_home.append(Vector2(index * (card_size.x + 8.0), 0.0))
		if mask[index]:
			flips += 1
	var stride: float = CARD_FLIP_INTERVAL * (1.0 if _mode == &"HOLDEM" else 2.0)
	_total = CARD_DEAL_TIME + (TAROT_FOCUS_TIME if hidden_rest else 0.0) + stride * maxi(flips - 1, 0) + ART_CARD_FLIP_TIME + CARD_RESULT_HOLD
	Sfx.play(&"card_throw")


## 카드 줄 한 벌을 만든다. mask가 true인 카드만 뒤집히고 false인 카드는 처음부터 앞면(faces)이다. hidden_rest면 false 카드는 뒷면 그대로 둔다.
func _build_flip_row(faces: Array[String], colors: Array[Color], mask: Array[bool], card_size: Vector2, back: Color, border: Color, font_px: int, hidden_rest: bool = false) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(row)
	var flips: int = 0
	for index: int in faces.size():
		var flips_now: bool = mask[index]
		var already_front: bool = not flips_now and not hidden_rest
		var card: PanelContainer = _box(_card_front if already_front else back, border, 10, card_size)
		var label: Label = _label(faces[index] if already_front else "?", font_px, colors[index] if already_front else Color("f8f9fa"))
		card.add_child(label)
		row.add_child(card)
		_cards.append(card)
		_card_labels.append(label)
		_card_flipped.append(already_front or hidden_rest and not flips_now)
		_card_faces.append(faces[index])
		_card_flip_mask.append(flips_now)
		_card_face_colors.append(colors[index])
		if flips_now:
			flips += 1
	_total = CARD_FLIP_INTERVAL * maxi(flips - 1, 0) * 2.0 + CARD_FLIP_TIME + HOLD_TIME + 0.35


## 카드 번호(0~51)의 표시 문자열: 문양 + 숫자 (예: ♠A).
static func card_text(card: int) -> String:
	return "%s%s" % [SUITS[card / 13], RANKS[card % 13]]


# ---------------------------------------------------------------------------
# 시간 경과에 따른 갱신
# ---------------------------------------------------------------------------

func _update(t: float) -> void:
	match _mode:
		&"D6", &"CHINCHIRO":
			_update_toss(t)
			# Snap the endpoint exactly; multiplying the shortened timeline can
			# otherwise leave native time a float epsilon below the result frame.
			_update_3d_die(DiceRoll3D.ROLL_TIME if t >= _total else t * _speed)
		&"YUT":
			_update_toss(t)
			_update_yut(t * _speed)
		&"LIFE_ROULETTE": _update_wheel(t)
		&"SLOT_777": _update_slot(t)
		&"REVOLVER":
			if t<_gun_intro:
				_toy_gun.apply_preparation(t)
				return
			if not _gun_pull_started:
				_gun_pull_started = true
				var details: Dictionary = _result.get("details",{})
				_toy_gun.begin(bool(details.get("fired",false)),int(details.get("accumulated",0)),int(details.get("lost",0)))
			_toy_gun.apply_time(t-_gun_intro)
			if _toy_gun.settled:
				_die_label.text = _card_result_caption
				_die_label.modulate.a = 1.0
				last_display = _final_text(_mode,_result)
		&"HOLDEM", &"DICE_HWATU", &"DICE_TAROT": _update_illustrated_cards(t)
		&"DICE_MAHJONG": _update_mahjong(t)
		&"DICE_STOCK": _update_2d(_stock_view, t)
		&"DICE_DARTS": _update_2d(_dart_view, t)
		&"DICE_OMIKUJI": _update_2d(_omikuji_view, t)
		&"DICE_ICECREAM": _update_2d(_icecream_view, t)
		&"DICE_COOKIE": _update_2d(_cookie_view, t)
		&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE": _update_2d(_v140_view, t)
		&"DICE_PUNCH": _update_2d(_punch_view, t)
		&"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING": _update_2d(_v150_view, t)
		&"DICE_CAPSULE": _update_2d(_capsule_view, t)
		&"DICE_PIRATE": _update_2d(_pirate_view, t)
		&"DICE_SCRATCH": _update_2d(_scratch_view, t)


## v1.1 2D 결과 그림: 같은 시계로 그리고, 결과가 정해지면 아래 글을 띄운다.
func _update_2d(view: Control, t: float) -> void:
	if view == null:
		return
	view.call("apply_time", t)
	if bool(view.get("settled")):
		_die_label.text = _card_result_caption
		_die_label.modulate.a = 1.0
		last_display = _final_text(_mode, _result)


func _update_3d_die(t: float) -> void:
	if _mode == &"CHINCHIRO":
		_dice_3d.apply_time(t)
	else:
		_dice_3d.apply_board_time(t, toss_height)
	if t >= DiceRoll3D.ROLL_TIME and not _settled:
		_settled = true
		var steps: int = int(_result.get("steps", _final_face))
		last_display = str(steps)
		var toss_details: Dictionary = _result.get("details", {})
		var oops: bool = bool(toss_details.get("shoben", false))
		if _die_label is ToolStatusPill:
			# HANDOFF-092: 친치로는 족보 이름만, D6은 알약 없음 (칸수는 HeroStepCounter)
			var pill := _die_label as ToolStatusPill
			var hand_text: String = ToolChinchiro.hand_name(toss_details) + ((" · 투척 종료" if _stack_kept() else " · 턴 종료") if oops else "") if _mode == &"CHINCHIRO" and toss_details.has("hand") else ""
			pill.show_status(hand_text, ToolStatusPill.kind_for(_result), 520.0)
		elif _mode == &"CHINCHIRO" and toss_details.has("hand"):
			# 족보 이름과 칸 (쇼벤은 0칸 · 턴 종료)
			_die_label.text = ToolChinchiro.hand_name(toss_details) + ("" if oops else " · %d칸 전진!" % steps)
		else:
			_die_label.text = "%d칸 전진!" % steps
		if oops and not _die_label is ToolStatusPill:
			_die_label.add_theme_color_override("font_color", Color("ff8787"))


func _update_yut(t: float) -> void:
	_yut_3d.apply_time(t)
	if _yut_3d.settled:
		_die_label.text = _card_result_caption
		_die_label.modulate.a = 1.0
		last_display = str(YUT_NAMES[_yut_3d.result_value])
		if _yut_3d.result_value == 0:
			_die_label.add_theme_color_override("font_color",Color("ff8787"))


## The same physical rotor is used by the direct pad and this remote reveal.
func _update_wheel(t: float) -> void:
	_wheel.apply_time(t)
	if _wheel.settled:
		_die_label.text = _card_result_caption
		_die_label.modulate.a = 1.0
		last_display = str(_final_face)


## Three textured cylinders brake and lock one by one on the actual symbols.
func _update_slot(t: float) -> void:
	_slot_3d.apply_time(t)
	_reel_stopped = _slot_3d.stopped.duplicate()
	if _slot_3d.settled:
		_die_label.text = _card_result_caption
		_die_label.modulate.a = 1.0
		last_display = _final_text(_mode,_result)


func _update_illustrated_cards(t: float) -> void:
	var order: int = 0
	var complete: bool = true
	var is_tarot: bool = _mode == &"DICE_TAROT"
	var stride: float = CARD_FLIP_INTERVAL * (1.0 if _mode == &"HOLDEM" else 2.0)
	for index: int in _cards.size():
		var card: JudgmentCard = _cards[index] as JudgmentCard
		var dealing: float = clampf(t / CARD_DEAL_TIME, 0.0, 1.0)
		if _mode == &"DICE_HWATU" and not _card_flip_mask[index]:
			dealing = 1.0
		var remaining: float = pow(1.0 - dealing, 3.0)
		card.position = _card_home[index] + Vector2(((_cards.size() - 1) * 0.5 - index) * card.size.x * 0.7, 18.0) * remaining
		card.pivot_offset = card.size / 2.0
		card.rotation = (index - (_cards.size() - 1) * 0.5) * 0.08 * remaining
		card.modulate.a = clampf(dealing * 2.0, 0.0, 1.0)
		if not _card_flip_mask[index]:
			if is_tarot and t >= CARD_DEAL_TIME:
				card.modulate = Color(0.85, 0.85, 0.85, 1.0)
			continue
		var start: float = CARD_DEAL_TIME + (TAROT_FOCUS_TIME if is_tarot else 0.0) + order * stride
		order += 1
		if is_tarot:
			card.position.y -= 8.0 * clampf((t - CARD_DEAL_TIME) / TAROT_FOCUS_TIME, 0.0, 1.0)
		var phase: float = clampf((t - start) / ART_CARD_FLIP_TIME, 0.0, 1.0)
		card.scale.x = maxf(absf(cos(phase * PI)), 0.015)
		card.position.y -= sin(phase * PI) * 6.0
		if phase >= 0.5 and not _card_flipped[index]:
			_card_flipped[index] = true
			card.set_face_up(true)
			Sfx.play(&"card_pick")
		if phase < 1.0:
			complete = false
	if complete:
		_die_label.text = _card_result_caption
		_die_label.modulate.a = 1.0
		last_display = _final_text(_mode, _result)


func _update_mahjong(t: float) -> void:
	_mahjong_3d.apply_time(t)
	for index: int in 3:
		_card_flipped[index] = _mahjong_3d.landed[index]
		if _card_flipped[index]:
			_mahjong_names[index].text = _card_faces[index]
	if t >= MahjongSlam3D.RESULT_TIME:
		_die_label.text = _card_result_caption
		_die_label.modulate.a = 1.0
		last_display = _final_text(_mode,_result)


## Legacy flat flip renderer; current judgment tools use their own presenters.
func _update_cards(t: float) -> void:
	var order: int = 0
	for index: int in _cards.size():
		var card: PanelContainer = _cards[index]
		card.pivot_offset = card.size / 2.0
		if index < _card_flip_mask.size() and not _card_flip_mask[index]:
			continue
		var start: float = order * CARD_FLIP_INTERVAL * (2.0 if _mode != &"HOLDEM" else 1.0)
		order += 1
		if t < start:
			card.scale.x = 1.0
			continue
		var phase: float = clampf((t - start) / CARD_FLIP_TIME, 0.0, 1.0)
		if phase < 0.5:
			card.scale.x = 1.0 - phase * 2.0
		else:
			if not _card_flipped[index]:
				_card_flipped[index] = true
				_card_labels[index].text = _card_faces[index]
				var red: bool = _card_faces[index].begins_with("♥") or _card_faces[index].begins_with("◆")
				if index < _card_face_colors.size() and _mode != &"HOLDEM":
					_card_labels[index].add_theme_color_override("font_color", _card_face_colors[index])
				else:
					_card_labels[index].add_theme_color_override("font_color", Color("e03131") if red else Color("212529"))
				var style := StyleBoxFlat.new()
				style.bg_color = _card_front
				style.border_color = Color("adb5bd")
				style.set_border_width_all(3)
				style.set_corner_radius_all(10)
				style.set_content_margin_all(4)
				card.add_theme_stylebox_override("panel", style)
			card.scale.x = (phase - 0.5) * 2.0
	# 족보·결과 이름은 모든 패가 뒤집힌 뒤에야 보인다 (뒤집히기 전에 결과를 미리 알려 주지 않는다).
	var all_flipped: bool = true
	for flipped: bool in _card_flipped:
		all_flipped = all_flipped and flipped
	if all_flipped and _die_label != null and _mode in [&"DICE_HWATU", &"DICE_MAHJONG", &"DICE_TAROT"]:
		_die_label.modulate.a = 1.0
	last_display = " ".join(PackedStringArray(_card_faces)) if _mode == &"HOLDEM" else _final_text(_mode, _result)


## 연출을 건너뛰었을 때 last_display에 담을 최종 표시 문자열.
func _final_text(tool_id: StringName, result: Dictionary) -> String:
	var details: Dictionary = result.get("details", {})
	match tool_id:
		&"D6", &"CHINCHIRO": return str(int(result.get("steps", 0)))
		&"YUT": return str(YUT_NAMES.get(int(details.get("face", result.get("steps", 0))), "?"))
		&"LIFE_ROULETTE": return str(int(details.get("face", result.get("steps", 0))))
		&"REVOLVER": return "뿅!" if bool(details.get("fired",false)) else "찰칵"
		&"SLOT_777":
			var reels: Array = details.get("reels", [0, 0, 0])
			return "|".join(PackedStringArray([SLOT_SYMBOLS[int(reels[0])], SLOT_SYMBOLS[int(reels[1])], SLOT_SYMBOLS[int(reels[2])]]))
		&"HOLDEM":
			var faces: Array[String] = []
			for card: Variant in details.get("cards", []):
				faces.append(card_text(int(card)))
			return " ".join(PackedStringArray(faces))
		&"DICE_HWATU":
			var names: Array[String] = []
			for card: Variant in details.get("cards", []):
				names.append(ToolHwatu.card_name(int(card)))
			return " ".join(PackedStringArray(names))
		&"DICE_MAHJONG":
			var tile_names: Array[String] = []
			for tile: Variant in details.get("tiles", []):
				tile_names.append(ToolMahjong.tile_name(int(tile)))
			return " ".join(PackedStringArray(tile_names))
		&"DICE_TAROT": return str(details.get("name", ""))
		&"DICE_STOCK": return StockChartView.caption(details, int(result.get("steps", 0)))
		&"DICE_DARTS": return ToolDarts.hit_text(details, int(result.get("steps", 0)))
		&"DICE_OMIKUJI": return OmikujiView.caption(details, int(result.get("steps", 0)))
		&"DICE_ICECREAM": return IceCreamView.caption(details, int(result.get("steps", 0)))
		&"DICE_COOKIE": return FortuneCookieView.caption(details, int(result.get("steps", 0)))
		&"DICE_PUNCH": return PunchMachineView.caption(details, int(result.get("steps", 0)))
		&"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING": return V150ToolView.caption(tool_id, details, int(result.get("steps", 0)))
		&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE": return V140ToolView.caption(tool_id, details, int(result.get("steps", 0)), bool(result.get("can_continue", false)))
		&"DICE_CAPSULE": return CapsuleGachaView.caption(details, int(result.get("steps", 0)))
		&"DICE_PIRATE": return PirateBarrelView.caption(details, int(result.get("steps", 0)), bool(result.get("can_continue", false)))
		&"DICE_SCRATCH": return ScratchTicketView.caption(details, int(result.get("steps", 0)))
	return ""


# ---------------------------------------------------------------------------
# 직접 조작 (1.3.1)
# ---------------------------------------------------------------------------

## 지금 직접 조작을 받는 중인가 (슬롯 릴 멈추기·복권 긁기).
func awaiting_input() -> bool:
	if not active or not interactive:
		return false
	if _mode == &"SLOT_777":
		return _slot_3d != null and (_slot_lever_gate or _slot_3d.awaiting_stop())
	if _mode == &"DICE_SCRATCH":
		return _scratch_view != null and _scratch_view.manual and not _scratch_released
	return _hand_gate != null or _capsule_gate


## 손으로 다루는 첫 장면 (테스트용).
func hand_gate() -> ToolHandGate:
	return _hand_gate


## 캡슐 레버를 돌린다 (0~1 = 한 바퀴). 돌린 만큼 딸깍 소리를 낸다.
func turn_capsule(amount: float) -> void:
	if not _capsule_gate:
		return
	_capsule_progress = clampf(_capsule_progress + amount, 0.0, 1.0)
	var clicks: int = int(_capsule_progress * 4.0)
	while _capsule_clicks < clicks:
		_capsule_clicks += 1
		Sfx.play(&"yut_clack", -11.0)


func capsule_gate_open() -> bool:
	return _capsule_gate


## 스페이스·탭 한 번: 슬롯은 다음 릴을 멈춘다. 받아들였으면 true.
func manual_tap() -> bool:
	if not awaiting_input():
		return false
	if _slot_lever_gate:
		pull_slot_lever(1.0) # Keyboard/accessibility equivalent of a complete pull.
		return true
	if _hand_gate != null:
		_hand_gate.key_press()  # 스페이스: 마작 다음 패 · 오미쿠지 뽑기 · 쿠키/아이스크림 가운데 것
		return true
	if _capsule_gate:
		turn_capsule(0.25)  # 스페이스 한 번에 레버 1/4 바퀴
		return true
	if _mode != &"SLOT_777":
		return false
	return _slot_3d.request_stop()


## 복권 위를 문질렀다 (presenter 좌표). 테스트도 이 길로 긁는다.
func manual_scratch(local_point: Vector2, distance: float) -> void:
	if _mode != &"DICE_SCRATCH" or _scratch_view == null or not _scratch_view.manual:
		return
	var view_point: Vector2 = _scratch_view.get_global_transform().affine_inverse() * (get_global_transform() * local_point)
	_scratch_view.scratch_at(view_point, distance)


func pull_slot_lever(amount: float) -> void:
	if not _slot_lever_gate: return
	_slot_3d.set_lever_pull(amount)
	if amount>=1.0:
		_slot_lever_gate=false
		_slot_lever_drag=false
		_slot_lever_touch=-1
		_t=0.0
		Sfx.play(&"toy_click",-6.0)


func _slot_lever_input(event: InputEvent) -> void:
	var point:=Vector2.ZERO
	var down:=false
	var release:=false
	var moving:=false
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if _slot_lever_touch>=0: return
		point=event.position
		down=event.pressed
		release=not event.pressed
	elif event is InputEventMouseMotion and _slot_lever_touch<0:
		point=event.position
		moving=true
	elif event is InputEventScreenTouch:
		if _slot_lever_touch>=0 and event.index!=_slot_lever_touch: return
		point=event.position
		down=event.pressed
		release=not event.pressed
		if down: _slot_lever_touch=event.index
	elif event is InputEventScreenDrag and event.index==_slot_lever_touch:
		point=event.position
		moving=true
	else: return
	var local:=_slot_3d.get_global_transform().affine_inverse()*(get_global_transform()*point)
	if down:
		if local.distance_to(_slot_3d.lever_grip_position())<=36.0:
			_slot_lever_start=local
			_slot_lever_drag=true
			accept_event()
	elif moving and _slot_lever_drag:
		pull_slot_lever(clampf((local.y-_slot_lever_start.y)/70.0,0.0,1.0))
		accept_event()
	elif release:
		_slot_lever_drag=false
		_slot_lever_touch=-1
		pull_slot_lever(0.0) # Incomplete pulls return without starting the spin.


func _gui_input(event: InputEvent) -> void:
	if not awaiting_input():
		return
	if _slot_lever_gate:
		_slot_lever_input(event)
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if _capsule_gate:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if button != null and button.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			_scratch_drag = button.pressed
		elif motion != null and _scratch_drag:
			accept_event()
			turn_capsule(motion.relative.length() / 320.0)
		elif drag != null:
			accept_event()
			turn_capsule(drag.relative.length() / 260.0)
		return
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _mode == &"SLOT_777":
			if button.pressed:
				manual_tap()
		else:
			_scratch_drag = button.pressed
			if button.pressed:
				manual_scratch(button.position, 6.0)
	elif motion != null and _scratch_drag:
		accept_event()
		manual_scratch(motion.position, motion.relative.length())


func _refresh_input_filter() -> void:
	var waiting: bool = awaiting_input()
	mouse_filter = Control.MOUSE_FILTER_STOP if waiting else Control.MOUSE_FILTER_IGNORE
	if waiting and _die_label != null and _mode in [&"SLOT_777", &"DICE_SCRATCH"] and placing_time == -1.0:
		_die_label.text = L10n.t("눌러서 릴을 멈추세요! (스페이스)") if _mode == &"SLOT_777" else L10n.t("손가락으로 은박을 긁으세요!")
		if _slot_lever_gate: _die_label.text=L10n.t("레버를 아래로 당기세요! (스페이스)")
		_die_label.modulate.a = 1.0

