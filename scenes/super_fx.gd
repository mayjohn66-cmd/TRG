# File: res://scenes/super_fx.gd
# Class: class_name SuperFX
# Role: 초증강 전용 보드 연출. 로그를 읽지 않아도 보드만 보고 "이 초증강 때문에 이렇게 됐구나"를 알 수 있게, 초증강마다 고유한 장면을 보여 준다.
#       엔진은 증강을 고르는 순간 이미 결과를 정했다. MainBoard가 그 사이 엔진이 낸 변화(움직인 말·지뢰 칸·빼앗긴 카드·묶인 말·질주 길)를
#       기록해 넘기면(play의 changes), 여기서 그 결과를 연출로 보여 준다. 말 그림은 연출이 끝날 때까지 제자리에 붙잡혀 있다.
#       기존 리소스·코드 메시·트윈으로 각 효과의 과정과 결과를 보여 준다.
#       폭주 기관차(SUPER_11)는 RunawayTrainStage가 따로 보여 준다.
class_name SuperFX
extends RefCounted

const REDISTRIBUTION_STAGE = preload("res://scenes/redistribution_stage.gd")
const REDISTRIBUTION_ART = preload("res://scenes/redistribution_art.gd")
const REDISTRIBUTION_SIREN = preload("res://assets/fx/redistribution_siren.gdshader")
const DEVIL_STAGE = preload("res://scenes/devil_contract_stage.gd")
const MINEFIELD_STAGE = preload("res://scenes/minefield_stage.gd")
const RAID_STAGE = preload("res://scenes/raid_stage.gd")
const GAMBLER_STAGE = preload("res://scenes/gambler_fx.gd")
const PROFILE_AURA = preload("res://scenes/profile_super_aura.gd")
const BUFF_GAMBLER:int=1
const BUFF_DEVIL:int=2
const BUFF_VOLT:int=4
const CASTLING_STAGE = preload("res://scenes/castling_stage.gd")
const BAKERY_STAGE = preload("res://scenes/bakery_stage.gd")
const SNIPER_STAGE = preload("res://scenes/sniper_stage.gd")
const BOND_STAGE = preload("res://scenes/bond_stage.gd")
const BOND_CUFF = preload("res://scenes/bond_cuff.gd")
const NITRO_STAGE = preload("res://scenes/nitro_stage.gd")
const FATE_COIN = preload("res://scenes/fate_coin_3d.gd")
const STAGE_SPOTLIGHT = preload("res://scenes/pawn_stage_spotlight.gd")
const AGITATION_MARK = preload("res://scenes/agitation_mark.gd")

const GOLD: Color = Color("ffd43b")
const RED: Color = Color("ff3b30")
const DEVIL_RED: Color = Color("c2255c")
const DEVIL_PURPLE: Color = Color("7b2cbf")
const NEON: Color = Color("3bc9db")
const NEON_HOT: Color = Color("f783ac")
const CHAIN: Color = Color("ff4d4d")
const BREAD: Color = Color("d9a05b")
const MINT: Color = Color("9af6cb")
const COLLAR: Color = Color("ffbb5d")
const STATUS_EFFECTS: Array[StringName] = [
	SuperAugments.PACIFIST, SuperAugments.AGITATE, SuperAugments.BLIND_CITY, SuperAugments.NECKLACE, SuperAugments.REVERSE_ROUND,
]

var board: MainBoard
var _generation: int = 0


func _init(owner: MainBoard) -> void:
	board = owner


## 이 초증강이 연출을 갖고 있는가 (폭주 기관차는 기관차 무대가 맡는다).
static func handles(effect: StringName) -> bool:
	return is_status_effect(effect) or effect in [SuperAugments.FLIP, SuperAugments.REDISTRIBUTE, SuperAugments.DEVIL, SuperAugments.MINEFIELD, SuperAugments.RAID,
		SuperAugments.GAMBLER, SuperAugments.CASTLING, SuperAugments.BAKERY, SuperAugments.SNIPER, SuperAugments.NITRO, SuperAugments.GUARANTEE, SuperAugments.BOARD_SHUFFLE]


static func is_status_effect(effect: StringName) -> bool:
	return STATUS_EFFECTS.has(effect)


## 초증강 하나의 연출을 재생하고 끝날 때까지 기다린다. changes: [{"kind": "teleport"|"start"|"finish"|"place"|"steal"|"bond"|"nitro"|"castle", ...}]
func play(effect: StringName, player_id: int, changes: Array) -> void:
	_generation = board._fx_generation
	if not is_status_effect(effect):
		_title(effect, player_id)
	match effect:
		SuperAugments.FLIP: await _flip(player_id, changes)
		SuperAugments.REDISTRIBUTE: await _redistribute(player_id, changes)
		SuperAugments.DEVIL: await _devil(player_id, changes)
		SuperAugments.MINEFIELD: await _minefield(player_id, changes)
		SuperAugments.RAID: await _raid(player_id, changes)
		SuperAugments.GAMBLER: await _gambler(player_id)
		SuperAugments.CASTLING: await _castling(changes)
		SuperAugments.BAKERY: await _bakery(player_id, changes)
		SuperAugments.SNIPER: await _sniper(player_id, changes)
		SuperAugments.NITRO: await _nitro(changes)
		SuperAugments.GUARANTEE: await _guarantee(changes)
		SuperAugments.BOARD_SHUFFLE: await _shuffle(_first(changes, "shuffle"))
		SuperAugments.REVERSE_ROUND: await _reverse_round(player_id)
		SuperAugments.PACIFIST: await _pacifist(player_id)
		SuperAugments.AGITATE: await _agitate(player_id, _first(changes, "status_pick"))
		SuperAugments.BLIND_CITY: await _blind_city(player_id)
		SuperAugments.NECKLACE: await _necklace(player_id, _first(changes, "status_pick"))


## 역주행 라운드 (SUPER_22, 1.5.0 M4): 길을 거꾸로 훑는 화살 물결 → 단계 배지가 [역주행]으로 바뀐다.
func _reverse_round(player_id: int) -> void:
	var stage := V150BoardFX.new()
	stage.setup(board, &"reverse", board._motion_pace())
	stage.title = L10n.t("역주행 라운드!")
	stage.tint = Color("ff6b5e")
	stage.arrow = -1
	var track: Array[Vector2] = []
	for index: int in range(BoardSpec.tile_count - 1, 0, -1):
		track.append(board._tile_center(index))
	stage.set_track(track)
	await board._play_board_fx(stage)
	if _alive():
		board._reveal_super_status(player_id, SuperAugments.REVERSE_ROUND)
		board._refresh_augment_timeline()


## 보드 대환장 셔플 (SUPER_23, 1.5.0 M4): 말과 함정이 한꺼번에 소용돌이로 떠올라 새 자리로 내려앉는다.
func _shuffle(change: Dictionary) -> void:
	if change.is_empty():
		return
	var stage := V150BoardFX.new()
	stage.setup(board, &"shuffle", board._motion_pace())
	for stop: Dictionary in change["stops"]:
		var view := _view(int(stop["pawn"]))
		if view != null:
			board._kill_fx(view)
			stage.add_pawn(int(stop["pawn"]), view, stop["to"], float(stop["scale"]))
	for trap: Dictionary in change["traps"]:
		stage.add_trap(trap["from"], trap["to"], trap["texture"])
	await board._play_board_fx(stage)
	if _alive():
		for tile: int in change["tiles"]:
			board._trap_pending.erase(tile)
		board._refresh_tiles()


func _pacifist(player_id: int) -> void:
	var pace: float = board._motion_pace()
	var source: Vector2 = board._profile_center(player_id)
	if source.is_finite():
		_ring(_local(source), MINT, 64.0, 2.0, 0.55 * pace)
	Sfx.play(&"good", -6.0)
	for pawn: PlayerPawn in SuperAugments.board_leaders(board.state, player_id):
		var view := _view(pawn.entity_id)
		if view == null or not view.visible:
			continue
		var wave := _status_visual(&"peace", view.position)
		_run_status_visual(wave, 0.60 * pace)
	await _wait(0.60 * pace)


func _agitate(player_id: int, details: Dictionary) -> void:
	var target: int = int(details.get("target", -1))
	if target < 0:
		return
	var pace: float = board._motion_pace()
	var source: Vector2 = board._profile_center(player_id)
	var center: Vector2 = board._board_center()
	if source.is_finite():
		var discarded: int = int(details.get("discarded", 0))
		for index: int in discarded:
			var spread := float(index) - float(discarded - 1) * 0.5
			_card_back_flight(source, center + Vector2(spread * 18.0, 38.0), 0.22 * pace, minf(index * 0.055, 0.25) * pace, true)
		if discarded > 0:
			Sfx.play(&"card_get", -9.0)
			await _wait(minf(0.24 + (discarded - 1) * 0.055, 0.48) * pace)
			if not _alive():
				return
	var portrait: Vector2 = board._profile_center(target)
	if portrait.is_finite():
		_run_status_visual(_status_visual(&"target", _local(portrait)), 0.60 * pace)
	if not board._blind_board_visible():
		for pawn: PlayerPawn in SuperAugments.board_leaders(board.state, target):
			var view := _view(pawn.entity_id)
			if view != null and view.visible:
				_run_status_visual(_status_visual(&"target", view.position - Vector2(0.0, 22.0)), 0.60 * pace)
	Sfx.play(&"attack_alert", -7.0)
	await _wait(0.60 * pace)


func _blind_city(player_id: int) -> void:
	var pace: float = board._motion_pace()
	var rect: Rect2 = board._board_rect()
	var veil := _status_visual(&"fog", _local(rect.get_center()))
	veil.z_index = 0
	_layer().move_child(veil, 0)
	veil.extent = rect.size
	_run_status_visual(veil, 0.90 * pace)
	await _wait(0.41 * pace)
	if not _alive():
		return
	board._reveal_super_status(player_id, SuperAugments.BLIND_CITY)
	await _wait(0.49 * pace)


func _necklace(player_id: int, details: Dictionary) -> void:
	var view := _view(int(details.get("pawn", -1)))
	if view == null or not view.visible:
		return
	var token := view.get_node("Bounce/Token") as PawnToken
	var pace: float = board._motion_pace()
	token.necklace_offset = -38.0
	board._reveal_super_status(player_id, SuperAugments.NECKLACE)
	var drop := token.create_tween()
	drop.tween_property(token, "necklace_offset", 0.0, 0.36 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_callback(func() -> void:
		if _alive():
			Sfx.play(&"toy_click", -5.0))
	await _wait(0.66 * pace)


func necklace_blast(pawn_id: int, tile: int) -> void:
	var generation: int = board._fx_generation
	var pace: float = board._motion_pace()
	var view := _view(pawn_id)
	var at: Vector2 = view.position if view != null and view.visible else board._tile_center(tile)
	var token: PawnToken = view.get_node("Bounce/Token") if view != null and view.visible else null
	if token != null:
		var blink := token.create_tween()
		token.necklace_warning = 0.25
		blink.tween_property(token, "necklace_warning", 1.0, 0.10 * pace)
		blink.tween_property(token, "necklace_warning", 0.25, 0.07 * pace)
		blink.tween_property(token, "necklace_warning", 1.0, 0.10 * pace)
		blink.tween_property(token, "necklace_warning", 0.0, 0.09 * pace)
	Sfx.play(&"charge", -8.0)
	await _wait(0.36 * pace)
	if not is_instance_valid(board) or generation != board._fx_generation:
		return
	if is_instance_valid(token):
		token.necklace_equipped = false
	_run_status_visual(_status_visual(&"blast", at - Vector2(0.0, 24.0)), 0.30 * pace)
	_ring(at, COLLAR, 88.0, 4.0, 0.34 * pace)
	board._burst_shards(at - Vector2(0.0, 22.0), COLLAR, 14)
	board.screen_shake(7.0, 0.22)
	Sfx.play(&"slam", -3.0)
	await _wait(0.15 * pace)


func _status_visual(kind: StringName, at: Vector2) -> StatusVisual:
	var visual := StatusVisual.new()
	visual.name = "SuperStatus_%s" % kind
	visual.kind = kind
	visual.position = at
	visual.z_index = 65
	_layer().add_child(visual)
	return visual


func _run_status_visual(visual: StatusVisual, duration: float) -> void:
	board._mark_oneshot(visual, duration)
	var tween := visual.create_tween()
	tween.tween_property(visual, "progress", 1.0, duration)
	tween.tween_callback(visual.queue_free)


class StatusVisual extends Node2D:
	var kind: StringName
	var extent := Vector2.ZERO
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _draw() -> void:
		var opacity := smoothstep(0.0, 0.17, progress) * (1.0 - smoothstep(0.69, 1.0, progress))
		match kind:
			&"peace":
				var radius := lerpf(17.0, 68.0, ease(progress, 0.5))
				var light := Color(MINT, opacity)
				PaintedFx.stamp(self, PaintedFx.RIPPLE, Vector2.ZERO, Vector2(radius * 2.0, radius), light)
				var canopy := Color(MINT, opacity * 0.52)
				PaintedFx.stamp(self, PaintedFx.IMPACT, Vector2(0.0, -22.0), Vector2(62.0, 76.0), canopy, PI * 0.25)
				for index: int in 7:
					var angle := TAU * index / 7.0 + progress
					var point := Vector2.from_angle(angle) * Vector2(radius, radius * 0.4) - Vector2(0.0, progress * 49.0)
					PaintedFx.stamp(self, PaintedFx.FLECK, point, Vector2(19.0, 9.0), light, angle)
			&"target":
				var radius := lerpf(67.0, 31.0, ease(minf(progress * 1.8, 1.0), 0.36))
				AGITATION_MARK.draw_mark(self, Vector2.ZERO, radius, opacity)
			&"fog":
				var alpha := smoothstep(0.0, 0.34, progress) * (1.0 - smoothstep(0.53, 1.0, progress))
				for index: int in 7:
					var row := float(index % 3) - 1.0
					var drift := (progress - 0.5) * (0.87 + index * 0.05)
					var point := extent * Vector2(drift + (index - 3.0) * 0.12, row * 0.20)
					var size := extent * Vector2(0.62 + 0.04 * (index % 2), 0.48)
					var tint := Color(Color("a9adc7"), alpha * 0.35) if index % 2 == 0 else Color(Color("f0edf7"), alpha * 0.30)
					PaintedFx.stamp(self, PaintedFx.SMOKE, point, size, tint, row * 0.15)
			&"blast":
				var expansion := ease(progress, 0.36)
				var flash := 1.0 - smoothstep(0.08, 0.98, progress)
				for index: int in 6:
					var angle := TAU * index / 6.0 - PI * 0.12
					var ray := Vector2.from_angle(angle)
					PaintedFx.flame(self, ray * 5.0, ray, (35.0 + 48.0 * expansion) * (1.0 - index % 2 * 0.20), 11.0, Color(COLLAR, flash), angle)
				var size := 40.0 + 56.0 * expansion
				PaintedFx.stamp(self, PaintedFx.IMPACT, Vector2.ZERO, Vector2.ONE * size, Color(Color("fff4c8"), flash))


# ---------------------------------------------------------------------------
# 1. 판 뒤집기: 스포트라이트 → 코인 토스 → 성공(황금 로켓으로 결승) / 실패(붉은 낙뢰 → 출발선으로)
# ---------------------------------------------------------------------------

func _flip(player_id: int, changes: Array) -> void:
	var finished: Dictionary = _first(changes, "finish")
	var sent: Dictionary = _first(changes, "start")
	var success: bool = not finished.is_empty()
	var pawn_id: int = int(finished.get("pawn", sent.get("pawn", -1)))
	var view: Node2D = _view(pawn_id)
	if view == null:
		return
	var at: Vector2 = view.position
	_spotlight(view, Color(1.0, 0.97, 0.75),1.35*board._motion_pace())
	Sfx.play(&"charge")
	await _wait(0.25)
	if not _alive():
		return
	# The result is already authoritative. A real two-sided coin shows that result
	# after its rising spin, slower descent and a short, readable result hold.
	var coin := FATE_COIN.new()
	coin.position = _local(board._board_center())+Vector2(0,-32)
	_layer().add_child(coin)
	Sfx.play(&"toy_click")
	coin.play(success,board._motion_pace())
	while _alive() and is_instance_valid(coin) and not coin.settled:
		await board.get_tree().process_frame
	if not _alive() or not is_instance_valid(coin):
		if is_instance_valid(coin):
			coin.queue_free()
		return
	Sfx.play(&"good" if success else &"bad")
	await _wait(0.28*board._motion_pace())
	if not _alive() or not is_instance_valid(coin):
		if is_instance_valid(coin):
			coin.queue_free()
		return
	_fade_out(coin,0.0,0.25*board._motion_pace())
	var pawn: PlayerPawn = board.state.get_pawn(pawn_id)
	if success:
		# 황금빛으로 터지며 결승선으로 로켓처럼 직행
		board._burst_shards(at, GOLD, 22)
		_ring(at, GOLD, 70.0, 5.0, 0.35)
		Sfx.play(&"rocket")
		var goal: Vector2 = board._pawn_position(pawn) if pawn != null else board._tile_center(GameEnums.GOAL_TILE)
		await _rocket(view, goal, 0.42, GOLD)
		if not _alive(): return
		_ring(goal, GOLD, 60.0, 5.0, 0.3)
		board._floating_badge(_screen(goal) + Vector2(0, -40), "완주!", GOLD, 34)
		await _wait(0.15)
	else:
		# 붉은 낙뢰가 내리꽂히고 출발선으로 튕겨 난다
		_bolt(at + Vector2(-16, -280.0), at, RED)
		_flash(at, Color(1.0, 0.85, 0.85), 60.0)
		view.modulate = Color(2.0, 0.6, 0.6)
		view.create_tween().tween_property(view, "modulate", Color.WHITE, 0.3)
		board.screen_shake(11.0, 0.25)
		Sfx.play(&"slam")
		await _wait(0.2)
		await _eject_now(pawn_id, player_id)


# ---------------------------------------------------------------------------
# 2. 공산주의 재분배: 붉은 사이렌 → '재분배' 도장 쾅 → 모든 말이 꼴찌 자리로 끌려감 → 손패가 가운데로 모였다 흩어짐(덱 연출)
# ---------------------------------------------------------------------------

func _redistribute(_player_id: int, changes: Array) -> void:
	var siren := Siren.new()
	siren.z_index = 70
	board.add_child(siren)
	siren.size = board.size
	var blink: Tween = siren.create_tween()
	for i: int in 2:
		blink.tween_property(siren, "modulate:a", 1.0, 0.09)
		blink.tween_property(siren, "modulate:a", 0.15, 0.13)
	blink.tween_property(siren, "modulate:a", 0.0, 0.15)
	blink.tween_callback(siren.queue_free)
	siren.modulate.a = 0.0
	Sfx.play(&"attack_alert")
	await _wait(0.18)
	_redistribution_stamp(Vector2(0,-70))
	await _wait(0.22)
	if not _alive():
		return
	var stage := REDISTRIBUTION_STAGE.new()
	board.add_child(stage)
	stage.play(board,changes,board._motion_pace())
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()
	if _alive():
		for change: Dictionary in changes:
			if change.kind=="teleport":
				board._fx_hints.erase(int(change.pawn))
		Sfx.play(&"card_get",-6.0)
	# The existing reserved draw queue now deals once from the real table-side deck.


# ---------------------------------------------------------------------------
# 3. 악마의 계약: 완주 말 봉헌 → 봉인에 흡수 → 계약의 힘이 프로필로 이동 → 영구 가속 점화
# ---------------------------------------------------------------------------

func _devil(player_id: int, changes: Array) -> void:
	var sent: Dictionary = _first(changes, "start")
	var pawn_id: int = int(sent.get("pawn", -1))
	if _view(pawn_id)==null:
		return
	var stage := DEVIL_STAGE.new()
	board.add_child(stage)
	stage.play(board,player_id,pawn_id,board._motion_pace(),sent)
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()
	if _alive():
		board._fx_hints.erase(pawn_id)


# ---------------------------------------------------------------------------
# 4. 광란의 지뢰밭: 칸마다 붉은 경고 깜빡 → 위에서 지뢰가 다다닥 떨어져 꽂힘 → 쿵
# ---------------------------------------------------------------------------

func _minefield(_player_id: int, changes: Array) -> void:
	var tiles: Array[int] = []
	for change: Dictionary in changes:
		if change.get("kind")=="place" and change.get("id")=="TRP_03":
			tiles.append(int(change["tile"]))
	if tiles.is_empty():
		return
	var stage := MINEFIELD_STAGE.new()
	board.add_child(stage)
	stage.play(board,tiles,board._motion_pace())
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


# ---------------------------------------------------------------------------
# 5. 도적단 대습격: 대각선 컷인·분할 퇴장 → 지원 카드 → 상대 프로필 강탈·손패 배달
# ---------------------------------------------------------------------------

func _raid(player_id: int, changes: Array) -> void:
	var receipt := _first(changes,"raid_rewards")
	var jobs: Array[Dictionary] = []
	jobs.assign(receipt.get("jobs",[]))
	var stage := RAID_STAGE.new()
	board.add_child(stage)
	stage.play(board,player_id,jobs,board._motion_pace())
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


# ---------------------------------------------------------------------------
# 6. 주사위 도박사의 영혼: 프로필과 주사위 UI에 이글거리는 황금 화염 (굴릴 때 x배수 / 과열은 MainBoard가 주사위 위에 띄운다)
# ---------------------------------------------------------------------------

func _gambler(player_id: int) -> void:
	var stage := GAMBLER_STAGE.new()
	board.add_child(stage)
	stage.play(board,&"activate",player_id,{},Vector2.ZERO,null,board._motion_pace())
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


func gambler_boost(at_screen: Vector2, multiplier: int, values: Dictionary = {}, target: Control = null) -> void:
	var data := values.duplicate()
	data["multiplier"] = multiplier
	_gambler_result(&"boost",at_screen,target,data)


func gambler_overheat(at_screen: Vector2, presenter: Control, values: Dictionary = {}) -> void:
	_gambler_result(&"overheat",at_screen,presenter,values)


func _gambler_result(mode: StringName, at_screen: Vector2, target: Control, values: Dictionary) -> void:
	var previous: Node2D = board.get_node_or_null("GamblerResult")
	if previous!=null:
		previous.cancel()
		previous.name = "RetiredGamblerResult"
	var stage := GAMBLER_STAGE.new()
	board.add_child(stage)
	stage.play(board,mode,-1,values,at_screen,target,board._motion_pace())


# ---------------------------------------------------------------------------
# 7. 강제 캐슬링 룰렛: 모든 말이 보드 가운데 공중으로 떠올라 원을 그리며 섞인 뒤 새 자리로 일제히 낙하
# ---------------------------------------------------------------------------

func _castling(changes: Array) -> void:
	var stage := CASTLING_STAGE.new()
	board.add_child(stage)
	stage.play(board,changes,board._motion_pace())
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


# ---------------------------------------------------------------------------
# 8. 에르핀의 빵집 털이: 빵집 강조 → 대기 말 출격 → 에르핀의 빵 챙기기 → 실제 보상을 손패로 전달
# ---------------------------------------------------------------------------

func _bakery(player_id: int, changes: Array) -> void:
	var stage := BAKERY_STAGE.new()
	board.add_child(stage)
	stage.play(board,player_id,changes,board._motion_pace())
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


# ---------------------------------------------------------------------------
# 9. 저격수의 표적: 붉은 조준경이 크게 떴다 0.4초 만에 줄어들며 록온 → 섬광·탄흔 → 출발선으로 회전하며 날아감
# ---------------------------------------------------------------------------

func _sniper(player_id: int, changes: Array) -> void:
	var target := _first(changes,"start")
	var target_id := int(target.get("pawn",-1))
	var stage := SNIPER_STAGE.new()
	board.add_child(stage)
	stage.play(board,player_id,target_id,board._motion_pace(),target)
	while _alive() and is_instance_valid(stage) and not stage._complete:
		await board.get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()
	if _alive():
		await _eject_now(target_id,player_id)


# ---------------------------------------------------------------------------
# 10. 아우토반 니트로: 선두 말에서 다음 코너까지 네온 부스터 라인과 화살표가 쫙 깔린다 (이어서 잔상을 남기며 질주)
# ---------------------------------------------------------------------------

func _nitro(changes: Array) -> void:
	await board._play_nitro_stage(_first(changes,"nitro"))


## Shared rocket helper; NitroStage renders its own pawn-shaped afterimages.
func ghost(view: Node2D, color: Color) -> void:
	if view == null or not is_instance_valid(view):
		return
	var token: PawnToken = view.get_node_or_null("Bounce/Token") as PawnToken
	if token != null and not token.artwork.is_empty():
		board._pawn_trail_sample(token, color.lightened(0.25))


# ---------------------------------------------------------------------------
# 12. 강제 연대책임: 선두 말과 꼴찌 말 사이에 붉은 에너지 사슬이 철컥! 연결되어 팽팽해진다 (발밑 고리는 묶여 있는 내내 남는다)
# ---------------------------------------------------------------------------

func _guarantee(changes: Array) -> void:
	await board._play_bond_stage(_first(changes,"bond"))


# ---------------------------------------------------------------------------
# 지속 표시: 악마의 계약·도박사의 영혼 UI 외곽선, 연대책임 발밑 고리
# ---------------------------------------------------------------------------

## Existing UI silhouette takes the buff color; empty colors restore its normal border.
static func set_flame(host: Control, flame_name: String, colors: Array[Color], _profile: bool = false, effects:int=0) -> void:
	if host == null:
		return
	var flame: Control = host.get_node_or_null(flame_name) as Control
	if colors.is_empty():
		if flame != null:
			host.remove_child(flame)
			flame.queue_free()
		return
	if flame == null:
		flame = PROFILE_AURA.new()
		flame.name = flame_name
		host.add_child(flame)
	flame.colors = colors
	flame.effects = effects


## 연대책임 지속 표시: 금속 족쇄와 맞물린 두 고리가 함께 맥동한다.
static func set_bond_ring(view: Node2D, bonded: bool) -> void:
	var ring: Node2D = view.get_node_or_null("BondRing") as Node2D
	if not bonded:
		if ring!=null:
			ring.queue_free()
		return
	if ring!=null:
		return
	ring = BOND_CUFF.new()
	ring.name = "BondRing"
	ring.z_index = -1
	view.add_child(ring)
	view.move_child(ring,0)


# ---------------------------------------------------------------------------
# 공용 조각
# ---------------------------------------------------------------------------

## 화면 위 큰 제목 (어떤 초증강인지): 보드 위쪽에 잠깐.
func _title(effect: StringName, player_id: int) -> void:
	var name: String = SuperAugments.display_name(effect)
	var at: Vector2 = board._board_center() + Vector2(0.0, -150.0)
	board._floating_badge(at, "%s %s" % [board._player_name(player_id), name], Color("e599f7"), 28)


## 주변은 어둡게, 선택된 말에는 위에서 내려오는 무대 조명.
func _spotlight(view: Node2D, color: Color, hold_time: float = 0.6) -> void:
	var light := STAGE_SPOTLIGHT.new()
	board.add_child(light)
	light.illuminate(board,view,color,hold_time)


## 가운데가 빈 붓결 압력파.
func _ring(at: Vector2, color: Color, radius: float, _width: float, duration: float) -> void:
	var ring := PaintedFx.sprite(PaintedFx.RIPPLE)
	ring.name = "PaintedPressure"
	ring.position = at
	var shape := Vector2(1,0.65) * 2.0 / ring.region_rect.size.x
	ring.scale = shape * 8.0
	ring.modulate = color
	ring.z_index = 0
	_layer().add_child(ring)
	_layer().move_child(ring,0)
	board._mark_oneshot(ring,duration)
	var grow: Tween = ring.create_tween().set_parallel(true)
	grow.tween_property(ring, "scale", shape * radius, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	grow.tween_property(ring, "modulate:a", 0.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	grow.chain().tween_callback(ring.queue_free)


## 작은 섬광 중심과 비정형 빛결이 짧게 퍼진다.
func _flash(at: Vector2, color: Color, radius: float) -> void:
	var burst := PaintedFx.sprite(PaintedFx.IMPACT)
	burst.name = "PaintedFlipContact"
	burst.modulate = color
	burst.position = at
	var extent := Vector2.ONE * radius * 2 / burst.region_rect.size
	burst.scale = extent * 0.3
	burst.z_index = 31
	_layer().add_child(burst)
	board._mark_oneshot(burst,0.22)
	var pop: Tween = burst.create_tween().set_parallel(true)
	pop.tween_property(burst, "scale", extent, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_property(burst, "modulate:a", 0.0, 0.22)
	pop.chain().tween_callback(burst.queue_free)


## 가지가 갈라지는 실제 번개 그림. 밝은 중심선의 양 끝을 발사점·착지점에 맞춘다.
func _bolt(from: Vector2, to: Vector2, color: Color) -> void:
	var bolt := PaintedFx.lightning(from,to,color)
	bolt.name = "PaintedLightning"
	bolt.z_index = 32
	_layer().add_child(bolt)
	board._mark_oneshot(bolt,0.35)
	var strike: Tween = bolt.create_tween()
	strike.tween_property(bolt, "modulate:a", 0.2, 0.05)
	strike.tween_property(bolt, "modulate:a", 1.0, 0.05)
	strike.tween_property(bolt, "modulate:a", 0.0, 0.25)
	strike.tween_callback(bolt.queue_free)


## 로켓 비행: 잔불을 남기며 날아간다.
func _rocket(view: Node2D, to: Vector2, duration: float, color: Color) -> void:
	board._kill_fx(view)
	var from: Vector2 = view.position
	var source: WeakRef = weakref(view)
	var sample := {"position":from, "step":-1}
	board._fx_trail(view,duration,color)
	var travel: Callable = func(t: float) -> void:
		var pawn_view: Node2D = source.get_ref()
		if not _alive() or not is_instance_valid(pawn_view):
			return
		pawn_view.position = from.lerp(to, t) + Vector2(0.0, -60.0 * sin(t * PI))
		var step := int(t * 15.0)
		if step != sample.step:
			board._rocket_puff(pawn_view.position,pawn_view.position.direction_to(sample.position),color)
			sample.step = step
		sample.position = pawn_view.position
	var flight: Tween = view.create_tween()
	flight.tween_method(travel, 0.0, 1.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await _wait(duration)


## 사이렌 비네팅: 화면 가장자리가 붉게 물든다.
class Siren extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var veil := ColorRect.new()
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ink := ShaderMaterial.new()
		ink.shader = REDISTRIBUTION_SIREN
		veil.material = ink
		add_child(veil)


## 큰 도장: 크게 떨어지며 쾅 찍히고 잠깐 남는다.
func _redistribution_stamp(offset: Vector2 = Vector2.ZERO) -> void:
	var stamp := TextureRect.new()
	stamp.name = "RedistributionStamp"
	var localized := REDISTRIBUTION_ART.stamp_for_language()
	var texture := AtlasTexture.new()
	texture.atlas = localized.texture
	texture.region = REDISTRIBUTION_ART.region(localized.texture,localized.region)
	stamp.texture = texture
	stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stamp.size = Vector2(localized.width,localized.width*texture.region.size.y/texture.region.size.x)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.z_index = 72
	board.add_child(stamp)
	stamp.pivot_offset = stamp.size / 2.0
	stamp.position = board._board_center()+offset-stamp.size/2.0
	stamp.rotation = -0.32
	stamp.scale = Vector2.ONE * 2.6
	stamp.modulate.a = 0.0
	var slam: Tween = stamp.create_tween()
	slam.tween_property(stamp, "modulate:a", 1.0, 0.06)
	slam.parallel().tween_property(stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slam.parallel().tween_property(stamp, "rotation", -0.14, 0.16)
	slam.tween_callback(func() -> void:
		board.screen_shake(12.0, 0.25)
		Sfx.play(&"slam"))
	slam.tween_property(stamp, "scale", Vector2.ONE * 1.06, 0.06)
	slam.tween_property(stamp, "scale", Vector2.ONE, 0.06)
	slam.tween_interval(0.5)
	slam.tween_property(stamp, "modulate:a", 0.0, 0.2)
	slam.tween_callback(stamp.queue_free)


## 끌려가는 궤적 (옅은 선이 금방 사라진다).
func _pull_line(from: Vector2, to: Vector2, color: Color) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 3.0
	line.default_color = Color(color, 0.6)
	line.z_index = 12
	_layer().add_child(line)
	_fade_out(line, 0.15, 0.3)


## 카드 뒷면 한 장이 화면 좌표 from에서 to로 날아간다 (fade_end면 도착하며 사라진다).
func _card_back_flight(from: Vector2, to: Vector2, duration: float, delay: float, fade_end: bool) -> void:
	var card := CardDrawFX.CardBack.new()
	card.size = Vector2(42.0, 59.0)
	card.pivot_offset = card.size / 2.0
	card.position = from - card.size / 2.0
	card.z_index = 65
	card.modulate.a = 0.0
	board.add_child(card)
	var bend: Vector2 = from.lerp(to, 0.5) + Vector2(0.0, -70.0)
	var arc: Callable = func(u: float) -> void:
		if is_instance_valid(card):
			card.position = from * (1.0 - u) * (1.0 - u) + bend * 2.0 * (1.0 - u) * u + to * u * u - card.size / 2.0
			card.rotation = u * TAU * 0.5
	var fly: Tween = card.create_tween()
	fly.tween_interval(delay)
	fly.tween_property(card, "modulate:a", 1.0, 0.04)
	fly.tween_method(arc, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if fade_end:
		fly.tween_property(card, "modulate:a", 0.0, 0.08)
	fly.tween_callback(card.queue_free)


## 검붉은 오라: 겹겹이 퍼지는 고리 + 위로 피어오르는 보라 불티.
func _aura(at: Vector2, duration: float) -> void:
	for i: int in 3:
		var timer: SceneTreeTimer = board.get_tree().create_timer(i * 0.14)
		timer.timeout.connect(_ring.bind(at, DEVIL_RED if i % 2 == 0 else DEVIL_PURPLE, 56.0, 6.0, 0.4))
	var embers := CPUParticles2D.new()
	embers.position = at
	embers.z_index = 33
	embers.amount = 26
	embers.lifetime = 0.6
	embers.one_shot = true
	embers.explosiveness = 0.3
	embers.direction = Vector2.UP
	embers.spread = 40.0
	embers.initial_velocity_min = 60.0
	embers.initial_velocity_max = 140.0
	embers.gravity = Vector2(0.0, -80.0)
	embers.scale_amount_min = 3.0
	embers.scale_amount_max = 6.0
	embers.color = DEVIL_PURPLE.lightened(0.2)
	embers.emitting = true
	_layer().add_child(embers)
	board._mark_oneshot(embers, duration + 0.7)
	board.get_tree().create_timer(duration + 0.7).timeout.connect(embers.queue_free)


## 황금 화염이 확 피어오른다.
func _flame_burst(at: Vector2, color: Color) -> void:
	var fire := CPUParticles2D.new()
	fire.position = at
	fire.z_index = 33
	fire.amount = 30  # 한 번에 터지는 파티클은 30개 이하
	fire.lifetime = 0.55
	fire.one_shot = true
	fire.explosiveness = 0.6
	fire.direction = Vector2.UP
	fire.spread = 55.0
	fire.initial_velocity_min = 90.0
	fire.initial_velocity_max = 200.0
	fire.gravity = Vector2(0.0, -120.0)
	fire.scale_amount_min = 4.0
	fire.scale_amount_max = 8.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.6))
	ramp.set_color(1, Color(color.darkened(0.3), 0.0))
	fire.color_ramp = ramp
	fire.emitting = true
	_layer().add_child(fire)
	board._mark_oneshot(fire, 1.2)
	board.get_tree().create_timer(1.2).timeout.connect(fire.queue_free)
	_ring(at, color, 70.0, 5.0, 0.35)


## 빵 파티클: 갈색 둥근 빵 조각이 튀어 오른다.
func _bread_burst(at: Vector2) -> void:
	var bread := CPUParticles2D.new()
	bread.position = at
	bread.z_index = 33
	bread.amount = 14
	bread.lifetime = 0.7
	bread.one_shot = true
	bread.explosiveness = 0.9
	bread.direction = Vector2.UP
	bread.spread = 70.0
	bread.initial_velocity_min = 120.0
	bread.initial_velocity_max = 220.0
	bread.gravity = Vector2(0.0, 420.0)
	bread.scale_amount_min = 5.0
	bread.scale_amount_max = 9.0
	bread.color = BREAD
	bread.emitting = true
	_layer().add_child(bread)
	board._mark_oneshot(bread, 1.0)
	board.get_tree().create_timer(1.0).timeout.connect(bread.queue_free)


## 조준경: 원 두 개 + 십자선 + 가운데 점.
func _crosshair() -> Node2D:
	var scope := Node2D.new()
	scope.z_index = 34
	for radius: float in [34.0, 20.0]:
		var ring := Line2D.new()
		ring.points = _circle(radius, 36)
		ring.closed = true
		ring.width = 3.5 if radius > 30.0 else 2.0
		ring.default_color = RED
		scope.add_child(ring)
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var hair := Line2D.new()
		hair.points = PackedVector2Array([direction * 12.0, direction * 46.0])
		hair.width = 3.0
		hair.default_color = RED
		scope.add_child(hair)
	var dot := FlatPolygon.new()
	dot.polygon = _circle(3.0, 10)
	dot.color = RED
	scope.add_child(dot)
	return scope


## 탄흔: 검은 구멍 + 금 간 자국 (잠깐 남는다).
func _bullet_hole(at: Vector2) -> void:
	var hole := Node2D.new()
	hole.position = at + Vector2(0.0, 6.0)
	hole.z_index = 11
	var pit := FlatPolygon.new()
	pit.polygon = _circle(7.0, 12)
	pit.color = Color(0.08, 0.06, 0.06, 0.9)
	hole.add_child(pit)
	for i: int in 6:
		var crack := Line2D.new()
		var direction: Vector2 = Vector2.from_angle(TAU * i / 6 + randf() * 0.4)
		crack.points = PackedVector2Array([direction * 6.0, direction * (14.0 + randf() * 8.0)])
		crack.width = 2.0
		crack.default_color = Color(0.1, 0.08, 0.08, 0.8)
		hole.add_child(crack)
	_layer().add_child(hole)
	_fade_out(hole, 0.9, 0.4)


## 앞쪽을 가리키는 네온 화살표.
func _chevron(direction: Vector2) -> Node2D:
	var arrow := Line2D.new()
	arrow.points = PackedVector2Array([Vector2(-6, -8), Vector2(4, 0), Vector2(-6, 8)])
	arrow.width = 4.0
	arrow.default_color = Color.WHITE.lerp(NEON, 0.4)
	arrow.rotation = direction.angle()
	arrow.z_index = 15
	return arrow


## 꺾은선의 앞쪽 t만큼만 (0~1).
static func _partial(points: PackedVector2Array, t: float) -> PackedVector2Array:
	if points.size() < 2 or t >= 1.0:
		return points
	var total: float = 0.0
	for i: int in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	var want: float = total * t
	var out := PackedVector2Array([points[0]])
	for i: int in range(1, points.size()):
		var length: float = points[i - 1].distance_to(points[i])
		if want <= length:
			out.append(points[i - 1].lerp(points[i], want / maxf(length, 0.001)))
			return out
		want -= length
		out.append(points[i])
	return out


## 그 자리에서 바로 장외 사출 연출(처치 기록 포함)을 재생한다: 늦게 붙는 처치 단계를 꺼내 와 이 연출 순서 안에서 보여 준다.
func _eject_now(pawn_id: int, by_player: int) -> void:
	var pawn: PlayerPawn = board.state.get_pawn(pawn_id)
	if pawn == null or not _alive():
		return
	board._take_late_steps_for(pawn_id)
	if board._ejection_confirmed(pawn_id):
		board._record_ejection(pawn_id, by_player, true)
		await board._play_capture_eject(pawn_id, by_player, pawn.owner_id, false)


func _first(changes: Array, kind: String) -> Dictionary:
	for change: Dictionary in changes:
		if change["kind"] == kind:
			return change
	return {}


func _view(pawn_id: int) -> Node2D:
	var view: Node2D = board._pawn_views.get(pawn_id)
	return view if view != null and is_instance_valid(view) else null


func _layer() -> Node2D:
	return board._pawn_layer


## 화면 좌표 -> 말 층 좌표.
func _local(screen: Vector2) -> Vector2:
	return board._pawn_layer.get_global_transform().affine_inverse() * screen


## 말 층 좌표 -> 화면 좌표.
func _screen(local: Vector2) -> Vector2:
	return board._pawn_layer.get_global_transform() * local


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color("1b1f2b"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## 라벨을 부모 원점 가운데에 놓는다.
func _center_label(label: Label) -> void:
	label.reset_size()
	label.position = -label.size / 2.0
	label.pivot_offset = label.size / 2.0


func _fade_out(node: CanvasItem, delay: float, duration: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var fade: Tween = node.create_tween()
	fade.tween_interval(delay)
	fade.tween_property(node, "modulate:a", 0.0, duration)
	fade.tween_callback(node.queue_free)


static func _circle(radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _wait(seconds: float) -> void:
	await board.get_tree().create_timer(seconds).timeout


## 판이 초기화(새 게임·되감기)되지 않았는가.
func _alive() -> bool:
	return board != null and is_instance_valid(board) and board._fx_generation == _generation
