# File: res://core_engine/move_executor.gd
# Class: class_name MoveExecutor
# Role: 호스트 전용 이동 실행기. 한 칸 단위 프리미티브(begin/apply_step/finalize)로 설치물·결승 바운스·워프·잡기·업기를 판정하며, 동기 실행(execute)과 TurnManager의 비동기 한 칸씩 이동이 같은 규칙을 공유한다
class_name MoveExecutor
extends RefCounted

## 코너에 정확히 도착했을 때 받는 다음 굴림 보너스 칸수.
const CORNER_BUFF_STEPS: int = 1
## 나리 승급한 쇼기 기물의 이동 보너스 (이동할 때마다).
const NARI_BONUS: int = 2

## 한 걸음을 밟은 결과.
enum StepOutcome {
	CONTINUE, # 계속 이동
	HALTED,   # 함정 등으로 이동이 중단됨 (현재 타일에서 도착 처리)
	TRAPPED,  # 함정이 말을 출발선으로 돌려보냄
	FINISHED, # 결승선 완주
}


## mover를 ctx.dice_value * ctx.direction 만큼 동기적으로 움직인다. 모든 중간 변화는 GameState 시그널로 방송된다.
## (비동기 연출이 필요한 이동은 TurnManager.execute_step_by_step_move가 같은 프리미티브를 await와 함께 호출한다.)
static func execute(state: GameState, mover: PlayerPawn, ctx: RuleContext) -> MoveReport:
	var report: MoveReport = begin(state, mover, ctx)
	if report.canceled:
		return report
	var path: Array[int] = plan_path(state, mover, ctx, report)
	announce_passives(state, mover, report)
	var outcome: StepOutcome = StepOutcome.CONTINUE
	for index: int in path.size():
		outcome = apply_step(state, mover, ctx, path[index], index == path.size() - 1, index == 0, report)
		if outcome != StepOutcome.CONTINUE:
			break
	finalize(state, mover, ctx, report, outcome)
	return report


## 이 말이 눈금 dice_value로 움직일 때의 예상 경로 (UI 미리보기·AI 평가용). 법전(ON_MOVE_CALC)을 Dry-Run으로 통과시키고
## 기물 능력까지 반영한다. 이동이 취소되면 빈 배열이다. 게임 상태는 바뀌지 않는다.
static func preview_path(state: GameState, pawn: PlayerPawn, dice_value: int) -> Array[int]:
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = pawn.owner_id
	ctx.dice_value = dice_value
	ctx.raw_roll = dice_value
	ctx.direction = state.movement_direction()
	ctx.pawn = pawn
	ctx.is_preview = true
	ctx.trigger_timing = RuleContext.ON_MOVE_CALC
	ctx = state.rulebook.process_context(ctx)
	if ctx.is_canceled:
		return [] as Array[int]
	var report := MoveReport.new()
	var path: Array[int] = plan_path(state, pawn, ctx, report)
	if report.leapfrog_pending > 0 and not path.is_empty():
		# 실제로는 도착 칸에서 처치를 먼저 판정한 뒤 점프 부스트만큼 더 가지만, 미리보기는 최종 도착 칸까지 보여 준다.
		path = state.board.calculate_path(pawn, path.size() + report.leapfrog_pending, ctx)
	return path


## 기물 능력을 반영한 이동 경로를 계산한다. 동기 실행(execute)과 TurnManager 비동기 이동이 공유한다.
## 역주행 라운드에는 모든 추가 칸도 뒤로 붙는다.
## 세부 기물: 퀸 +2칸, 룩·비차 직진 +2칸, 각행 코너 +2칸(용마 +3), 비숍 코너 진입 +1칸, 포 +3칸(경로 중간에 말), 마·상 +2칸(바로 앞 칸이 비면), 스타 카트 추가 이동 +2칸, 루도 복수자 리벤지 부스터 발동 시 +4칸.
static func plan_path(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> Array[int]:
	# 후퇴는 없다: 눈금이 음수여도 0칸으로 본다.
	var steps: int = maxi(ctx.dice_value, 0)
	var sign_dir: int = 1
	if steps == 0:
		return [] as Array[int]
	if ctx.charge_depth == 0:
		# 역주행 라운드 (SUPER_22, 1.5.0): 굴림 이동은 뒤로. 출발선에서 나가는 이동과 카드·필살기로 미는 이동은 그대로 앞으로 간다
		var forced: bool = bool(ctx.metadata.get("forced", false)) or StringName(ctx.metadata.get("skill", &"")) != &""
		ctx.metadata["heading"] = -1 if SuperStatus.reverse_active(state) and mover.has_left_start and not forced else 1
	var way: int = int(ctx.metadata.get("heading", 1))
	report.backward = way < 0
	# 점프 부스트로 이어 가는 추가 이동은 그 칸수만 그대로 간다 (기물 능력·부스트를 다시 붙이지 않는다).
	if is_leap_follow_up(ctx):
		return _route(state, mover, steps, ctx)
	# 사출 목걸이: 목걸이를 찬 말은 이동 거리가 2배 (미리보기도 같은 길을 보여 준다).
	if ctx.charge_depth == 0 and SuperStatus.is_necklace(state, mover):
		steps *= SuperStatus.NECKLACE_MOVE_MULTIPLIER
		report.ability_notes.append("사출 목걸이 x%d" % SuperStatus.NECKLACE_MOVE_MULTIPLIER)
	# 리벤지 부스터: 사출된 말이 출발선에서 다시 나갈 때 눈금에 +4칸 (루도 복수자는 발동 시 +4칸 더).
	if state.boost_gimmicks and mover.revenge_boost and not mover.has_left_start and revenge_bonus_of(mover, state) > 0:
		var revenge: int = revenge_bonus_of(mover, state)
		steps += revenge
		report.revenge_bonus = revenge
		report.ability_notes.append("복수 부스터 +%d칸" % revenge)
		if mover.sub_type() == GameEnums.PawnSubType.LUDO_AVENGER:
			report.passives.append(&"ludo_revenge")
	var sub: GameEnums.PawnSubType = mover.sub_type()
	var rolled: bool = ctx.charge_depth == 0 and not bool(ctx.metadata.get("forced", false))
	# 캠프파이어 (1.5.0 M3): 쌓인 불씨마다 +2칸. 실제로 첫 칸을 밟을 때 쓴다 (_consume_marks)
	if rolled and sub == GameEnums.PawnSubType.CAMP_FIRE and mover.embers > 0:
		steps += mover.embers * CampingPawns.EMBER_STEPS
		report.ability_notes.append("캠프파이어 불씨 +%d칸" % (mover.embers * CampingPawns.EMBER_STEPS))
		report.passives.append(&"ember_dash")
	# 견제 (1.5.0 M3): 압정 [종이 고정] -3 · 사냥 부메랑 스치기 -1. 최소 1칸은 간다
	if rolled and StationeryPawns.penalty_of(mover) > 0:
		var penalty: int = StationeryPawns.penalty_of(mover)
		var slowed: int = maxi(steps - penalty, 1)
		if slowed != steps:
			report.ability_notes.append("견제 -%d칸" % (steps - slowed))
			report.passives.append(&"paper_pinned" if penalty >= StationeryPawns.PIN_STEPS else &"boomerang_slow")
			steps = slowed
	if rolled and not ctx.is_preview:
		ctx.metadata["spend_marks"] = true
	# 미니 푸딩 (1.4.0, C5): 각성 전 숙성 중이면 굴림 이동마다 -1칸 (최소 1칸), 3라운드차 각성 뒤 영구 +2칸
	if sub == GameEnums.PawnSubType.SNACK_PUDDING and ctx.charge_depth == 0:
		var aged: int = SnackPawns.adjusted_steps(state, mover, steps)
		if aged != steps:
			report.ability_notes.append(("푸딩 각성 +%d칸" % (aged - steps)) if aged > steps else "푸딩 숙성 -1칸")
			report.passives.append(&"pudding_awake" if aged > steps else &"pudding_aging")
			steps = aged
	# 피젯 스피너 (1.4.0 M5, G7·G8): 같은 차례 자기 굴림 이동 2번째 +1칸, 3번째부터 +2칸. 풀 스핀 예약이면 이번 굴림 +2칸
	if sub == GameEnums.PawnSubType.TOY_SPINNER and ctx.charge_depth == 0 and not bool(ctx.metadata.get("forced", false)):
		var spun: int = ToyPawns.spinner_bonus(state, mover, not ctx.is_preview)
		if spun > 0:
			steps += spun
			report.ability_notes.append("피젯 스피너 가속 +%d칸" % spun)
			report.passives.append(&"spinner_boost")
	# 스타 카트: 발판·돌진 같은 추가 이동은 모두 +2칸.
	if sub == GameEnums.PawnSubType.KART_STAR and ctx.charge_depth > 0:
		steps += KART_FOLLOW_UP_BONUS
		report.ability_notes.append("스타 카트 추가 이동 +%d칸" % KART_FOLLOW_UP_BONUS)
		report.passives.append(&"kart_follow")
	if sub == GameEnums.PawnSubType.CHESS_QUEEN:
		steps += 2 * sign_dir
		report.ability_notes.append("퀸 +2칸")
		report.passives.append(&"queen_bonus")
	# 흑돌: 홀수 눈금으로 전진하면 +1칸 (추가 이동에는 붙지 않는다).
	if sub == GameEnums.PawnSubType.BADUK_BLACK and ctx.charge_depth == 0 and posmod(ctx.dice_value, 2) == 1:
		steps += sign_dir
		report.ability_notes.append("흑돌 홀수 +1칸")
		report.passives.append(&"black_odd")
	# 나리 승급한 쇼기 기물은 이동할 때마다 +2칸 (쇼기 기물의 패시브는 반환점 승급 하나로 통일, 2026-10-28).
	if mover.kind == GameEnums.PawnKind.SHOGI and mover.promoted:
		steps += NARI_BONUS * sign_dir
		report.ability_notes.append("나리 승급 +%d칸" % NARI_BONUS)
		report.passives.append(&"nari_bonus")
	var path: Array[int] = _route(state, mover, steps, ctx)
	# 이동 1단계(리벤지 부스터 선행 전진) 칸은 판정하지 않는다: 경로를 보는 기물 능력·점프 부스트는 2단계(눈금 이동) 구간만 본다.
	var lead: int = report.revenge_bonus
	# 룩·차: 코너를 꺾지 않는 직진(중간 칸에 코너가 없음)이면 +2칸.
	if mover.gets_straight_bonus() and is_straight(dice_segment(path, lead)):
		steps += 2 * sign_dir
		path = _route(state, mover, steps, ctx)
		report.ability_notes.append(("차" if sub == GameEnums.PawnSubType.JANGGI_CHA else "룩") + " 직진 +2칸")
		report.passives.append(&"straight_cha" if sub == GameEnums.PawnSubType.JANGGI_CHA else &"straight_rook")
	# 비숍: 코너 바로 앞 칸에 멈추게 되면 +1칸 더 가서 코너에 들어간다.
	if sub == GameEnums.PawnSubType.CHESS_BISHOP and not path.is_empty() and BoardSpec.bonus_corner_tiles.has(posmod(path.back() + way, BoardSpec.tile_count)):
		steps += sign_dir
		path = _route(state, mover, steps, ctx)
		report.ability_notes.append("비숍 코너 진입 +1칸")
		report.passives.append(&"bishop_corner")
	# 나이트: 코너 바로 앞 칸에 멈추게 되면 +2칸 (코너를 넘어 한 칸 더).
	if sub == GameEnums.PawnSubType.CHESS_KNIGHT and not path.is_empty() and BoardSpec.bonus_corner_tiles.has(posmod(path.back() + way, BoardSpec.tile_count)):
		steps += 2 * sign_dir
		path = _route(state, mover, steps, ctx)
		report.ability_notes.append("나이트 코너 도약 +2칸")
		report.passives.append(&"knight_corner")
	match sub:
		GameEnums.PawnSubType.JANGGI_PO:
			if _path_jumps_over_pawn(state, mover, dice_segment(path, lead), true):
				path = _route(state, mover, steps + 3 * sign_dir, ctx)
				report.cannon_bonus = true
				report.ability_notes.append("포 넘기 +3칸")
				report.passives.append(&"po_jump")
		GameEnums.PawnSubType.JANGGI_MA:
			var first: Array[int] = dice_segment(path, lead)
			if not first.is_empty() and not _tile_has_other_pawn(state, mover, first[0]):
				path = _route(state, mover, steps + 2 * sign_dir, ctx)
				report.ability_notes.append("마 +2칸")
				report.passives.append(&"ma_leap")
		GameEnums.PawnSubType.JANGGI_SANG:
			var first: Array[int] = dice_segment(path, lead)
			if not first.is_empty() and not _tile_has_other_pawn(state, mover, first[0]):
				path = _route(state, mover, steps + 2 * sign_dir, ctx)
				report.ability_notes.append("상 도약 +2칸")
				report.passives.append(&"sang_leap")
	# [범용] 관성 드리프트 (v1.1): 굴림 이동이 코너를 지나갈(도착 칸 제외) 때마다 +2칸. 늘어난 길이 또 코너를 지나면 그것도 센다.
	if ctx.charge_depth == 0 and bool(state.drift_players.get(mover.owner_id, false)):
		var counted: int = 0
		for i: int in 3:
			var corners: int = drift_corners(path)
			if corners <= counted:
				break
			steps += (corners - counted) * UtilityAugments.DRIFT_STEPS
			counted = corners
			path = _route(state, mover, steps, ctx)
		if counted > 0:
			report.ability_notes.append("관성 드리프트 +%d칸" % (counted * UtilityAugments.DRIFT_STEPS))
			report.passives.append(&"drift")
	# 말 밟고 점프하기: 경로 중간에 서 있는 말(아군·적군 무관)마다 +1칸 (최대 3칸). 경로를 무시하는 기물은 제외.
	# 경로에 합치지 않는다: 눈금 이동으로 도착한 칸에서 처치를 먼저 판정한 뒤, 그 자리에서 추가 이동으로 이어 간다 (finalize).
	if ctx.charge_depth == 0:
		var leap: int = leapfrog_bonus(state, mover, dice_segment(path, lead))
		if leap > 0:
			report.leapfrog_pending = leap
			report.ability_notes.append("점프 부스트! (+%d칸)" % leap)
	# 탱탱볼 (1.4.0 M5, G5): 이번 이동이 코너(0번 제외)를 지나가거나 멈추면 +2칸 (이동당 1회)
	if sub == GameEnums.PawnSubType.TOY_BALL and not path.is_empty() and dice_segment(path, lead).any(func(tile: int) -> bool: return BoardSpec.bonus_corner_tiles.has(tile)):
		steps += ToyPawns.BALL_BOUNCE
		path = _route(state, mover, steps, ctx)
		report.ability_notes.append("탱탱볼 바운스 +%d칸" % ToyPawns.BALL_BOUNCE)
		report.passives.append(&"ball_bounce")
	# 젤리 곰 쫀득 탄력 (1.4.0, C1): 홀수 라운드, 도착할 칸 바로 다음 칸이 비어 있으면 +2칸 (차례당 1회)
	if ctx.charge_depth == 0 and not path.is_empty() and path.back() != GameEnums.GOAL_TILE and SnackPawns.jelly_leap_ready(state, mover) \
			and not _tile_has_other_pawn(state, mover, posmod(path.back() + way, BoardSpec.tile_count)):
		steps += SnackPawns.JELLY_LEAP
		path = _route(state, mover, steps, ctx)
		report.ability_notes.append("젤리 곰 탄력 +%d칸" % SnackPawns.JELLY_LEAP)
		report.passives.append(&"jelly_leap")
		if not ctx.is_preview:
			mover.jelly_leap_turn = state.turn_serial
	if report.revenge_bonus > 0:
		report.revenge_total = path.size()
	if not ctx.is_preview:
		ctx.metadata["planned_steps"] = path.size()  # 역주행 표지판(TRP_11)이 남은 칸수를 센다
	return path


## 지금 향한 방향으로 steps칸의 경로. 역주행 라운드에는 한 칸씩 뒤로 가되 1번 칸에서 멈춘다 (출발선·결승선으로 넘어가지 않는다).
static func _route(state: GameState, mover: PlayerPawn, steps: int, ctx: RuleContext) -> Array[int]:
	if int(ctx.metadata.get("heading", 1)) > 0:
		return state.board.calculate_path(mover, steps, ctx)
	var path: Array[int] = []
	var tile: int = mover.current_tile_idx
	for _i: int in maxi(steps, 0):
		if tile <= 1:
			break
		tile -= 1
		path.append(tile)
	return path


## 경로 계산에서 발동한 기물 능력을 보드 뱃지용으로 알린다 (실제 이동이 시작될 때 한 번).
static func announce_passives(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	for passive: StringName in report.passives:
		state.passive_triggered.emit(mover.entity_id, passive)
	report.passives.clear()


## 이 칸에 상대가 설치한 함정이 있는가 (나이트·계마가 뛰어넘을 때 [함정 관통!]을 알린다).
static func _has_hostile_trap(state: GameState, mover: PlayerPawn, tile_index: int) -> bool:
	for attachment: TileAttachment in state.board.get_tile(tile_index).attachments:
		if attachment.attachment_id.begins_with("TRP") and attachment.owner_id != mover.owner_id:
			return true
	return false


## 관성 드리프트: 경로에서 지나간(마지막 칸 제외) 코너 수.
static func drift_corners(path: Array[int]) -> int:
	var count: int = 0
	for index: int in range(0, path.size() - 1):
		if BoardSpec.bonus_corner_tiles.has(path[index]):
			count += 1
	return count


## 이동 2단계(눈금 이동) 구간: 경로에서 리벤지 부스터 선행 전진 칸(lead)을 뺀 나머지.
static func dice_segment(path: Array[int], lead: int) -> Array[int]:
	if lead <= 0:
		return path
	return path.slice(mini(lead, path.size()))


## 경로 중간(도착 칸 제외)에 서 있는 말 수만큼의 추가 칸수 (최대 LEAPFROG_MAX). 나이트·퀸·포·마·상은 경로를 무시하므로 0.
static func leapfrog_bonus(state: GameState, mover: PlayerPawn, path: Array[int]) -> int:
	if not state.boost_gimmicks or not mover.has_left_start or mover.jumps_over_attachments():
		return 0
	var sub: GameEnums.PawnSubType = mover.sub_type()
	if sub == GameEnums.PawnSubType.JANGGI_PO or sub == GameEnums.PawnSubType.JANGGI_MA or sub == GameEnums.PawnSubType.JANGGI_SANG:
		return 0
	var count: int = 0
	for index: int in range(path.size() - 1):
		if _tile_has_other_pawn(state, mover, path[index]):
			count += 1
	return mini(count * GameData.leapfrog_per_pawn(), GameData.leapfrog_max())


## 효과(카드·초증강·결투)로 말을 앞으로 steps칸 날려 보낸다. 평소 이동처럼 설치물·잡기·발판을 모두 판정한다.
static func forced_advance(state: GameState, pawn: PlayerPawn, steps: int) -> MoveReport:
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = pawn.owner_id
	ctx.pawn = pawn
	ctx.dice_value = steps
	ctx.raw_roll = steps
	ctx.direction = 1
	ctx.metadata["forced"] = true  # 굴림 이동이 아니다 (피젯 스피너 가속·레고 따라오기에 세지 않는다)
	return execute(state, pawn, ctx)


## 설치물·잡기 판정 없이 말을 앞으로 steps칸 날린다 (스프링 대포 함정). 지난 타일들을 반환한다. 도착 판정은 호출한 이동이 이어서 한다.
static func fling(state: GameState, pawn: PlayerPawn, steps: int) -> Array[int]:
	var path: Array[int] = state.board.calculate_path(pawn, steps, RuleContext.new())
	for destination: int in path:
		var from_tile: int = pawn.current_tile_idx
		state.board.commit_step(pawn, destination)
		state.sync_stack_position(pawn)
		state.pawn_stepped.emit(pawn.entity_id, from_tile, destination)
	return path


const KART_FOLLOW_UP_BONUS: int = 2
## 8번 공: 적을 처치하면 그 자리에서 +3칸 더 굴러간다.
const EIGHT_BALL_CHARGE: int = 3


## 이 말의 리벤지 부스터 칸 수. 루도 복수자는 발동할 때 augments_table.csv EVO_7_2 param_1(기본 4)칸을 더 간다.
## 템포 업이 오르면 리벤지 부스터가 커진다 (8R 6칸, 15R 8칸). 규칙이 꺼져 있으면 그대로 0.
static func revenge_bonus_of(mover: PlayerPawn, state: GameState = null) -> int:
	var tempo: int = TempoUp.revenge_bonus(state.round_number) if state != null else 0
	var base: int = GameData.revenge_bonus()
	var bonus: int = maxi(base, tempo) if base > 0 else 0
	if bonus > 0 and state != null and MatchRules.is_speed(state):
		bonus += MatchRules.SPEED_REVENGE_EXTRA  # 스피드전: 초반부터 리벤지 부스터가 크다
	if bonus > 0 and mover.sub_type() == GameEnums.PawnSubType.LUDO_AVENGER:
		bonus += GameData.param("augments", "EVO_7_2", 1, 4)
	return bonus


## 룩·비차 직진 판정: 경로의 중간 칸(도착 칸 제외)에 코너가 없다.
static func is_straight(path: Array[int]) -> bool:
	if path.is_empty():
		return false
	for index: int in range(path.size() - 1):
		if BoardSpec.corner_tiles.has(path[index]):
			return false
	return true


## 경로가 보너스 코너(BoardSpec.bonus_corner_tiles)를 밟거나 스치는가.
static func _path_touches_bonus_corner(path: Array[int]) -> bool:
	for tile: int in path:
		if BoardSpec.bonus_corner_tiles.has(tile):
			return true
	return false


## 이 타일에 (이동자 본인과 업은 말을 뺀) 출발한 말이 서 있는가. 출발선 대기 말은 보드 위에 없는 것으로 본다.
static func _tile_has_other_pawn(state: GameState, mover: PlayerPawn, tile: int) -> bool:
	if tile == GameEnums.GOAL_TILE:
		return false
	for other: PlayerPawn in state.leaders_at(tile):
		if other != mover and other.has_left_start:
			return true
	return false


## 경로의 '중간 칸'(도착 칸 제외)에 이동자 본인·업은 말이 아닌 말(아군·적군 모두)이 서 있는가.
## own_only: 내 말만 센다 (장기 포는 경로에 내 말이 있어야 넘는다, 2026-10-28).
static func _path_jumps_over_pawn(state: GameState, mover: PlayerPawn, path: Array[int], own_only: bool = false) -> bool:
	for index: int in range(path.size() - 1):
		if own_only:
			for other: PlayerPawn in state.pawns_of(mover.owner_id):
				if other != mover and other.carrier != mover and other.has_left_start and not other.is_finished and other.current_tile_idx == path[index]:
					return true
		elif _tile_has_other_pawn(state, mover, path[index]):
			return true
	return false


## 이동 준비: ON_MOVE_CALC 법전 파이프라인을 통과시켜 지름길/업기/결승 바운스 플래그를 확정한다.
## 교칙이 이동을 취소하면 report.canceled가 true다. 돌진(charge_depth > 0) 이동은 플래그를 물려받으므로 건너뛴다.
static func begin(state: GameState, mover: PlayerPawn, ctx: RuleContext) -> MoveReport:
	var report := MoveReport.new()
	report.pawn_id = mover.entity_id
	ctx.pawn = mover
	if ctx.charge_depth == 0:
		ctx.trigger_timing = RuleContext.ON_MOVE_CALC
		var processed: RuleContext = state.rulebook.process_context(ctx)
		if processed.is_canceled:
			processed.is_canceled = false
			report.canceled = true
		elif mover.is_imprisoned:
			# 무인도(TRP_C01): 짝수 눈금이 나오거나 손패 1장을 내면 탈출하고, 둘 다 안 되면 이번 이동은 헛수고가 된다.
			if absi(ctx.dice_value) % 2 == 0:
				mover.is_imprisoned = false
				report.released = true
			elif not ctx.is_preview and state.discard_random_card(mover.owner_id, state.rng) != &"":
				mover.is_imprisoned = false
				report.released = true
				report.paid_bail = true
			else:
				report.canceled = true
				report.jailed = true
	return report


## 기물을 destination 타일로 정확히 한 칸 옮기고 그 칸의 설치물·결승선을 판정한다.
## is_last: 경로의 마지막 걸음인가 / is_first: 이동의 첫 걸음인가.
static func apply_step(
		state: GameState,
		mover: PlayerPawn,
		ctx: RuleContext,
		destination: int,
		is_last: bool,
		is_first: bool,
		report: MoveReport) -> StepOutcome:
	var from_tile: int = mover.current_tile_idx
	if is_first and bool(ctx.metadata.get("spend_marks", false)):
		_spend_marks(mover, ctx, from_tile)
	var is_forward: bool = state.board.commit_step(mover, destination)
	if is_forward and from_tile == GameEnums.GOAL_TILE:
		mover.retreated_run = false
	if not mover.has_left_start:
		if is_first and mover.revenge_boost and state.boost_gimmicks:
			ctx.metadata["revenge_event"] = state.revenge_event_id(mover)  # 배로 갚아준다! (LAW_13, 1.5.0): 이 출발 이동의 처치는 한 사건
		SnackPawns.on_sortie(state, mover)  # 간식: 푸딩 숙성 시작 · 도넛 설탕 코팅 (1.4.0)
		mover.revenge_boost = false  # 복수 부스터는 출발할 때 한 번 쓰이고 사라진다
		if is_first and report.revenge_bonus > 0:
			state.revenge_boost_fired.emit(mover.entity_id, maxi(ctx.dice_value, 0), report.revenge_bonus, report.revenge_total)
	mover.has_left_start = true
	state.sync_stack_position(mover)
	report.path.append(destination)
	ctx.path_nodes.append(destination)
	state.pawn_stepped.emit(mover.entity_id, from_tile, destination)
	_promote_pawns(state, mover, report)
	# 마카롱 (1.4.0, C6): 아군 말이 있는 칸을 지나가거나 멈추면 그 아군 덩어리를 +2칸 밀어 준다 (차례당 1회)
	if mover.sub_type() == GameEnums.PawnSubType.SNACK_MACARON and mover.macaron_push_turn != state.turn_serial and destination != GameEnums.GOAL_TILE:
		_macaron_push(state, mover, destination, report)
	if not is_last and (mover.sub_type() == GameEnums.PawnSubType.CHECKERS_KING or mover.is_giant_melon()):
		_checkers_jump(state, mover, ctx, destination, report)  # 다 자란 괴상한 멜론도 굴러가며 스친 적을 처치한다
	if not is_last:
		# 강아지: 특수 발판(빵집·옷장 자리의 칸: 빵집·편의점·마녀 상점·옷장·자판기·가마솥·정령 칸)을 지나가기만 해도 카드 1장 (1.3.1, 모든 보드)
		if mover.sub_type() == GameEnums.PawnSubType.MONO_DOG and is_special_pad(state, destination):
			var sniffed: StringName = state.draw_card_from_pawn(mover.owner_id, mover.entity_id)
			if sniffed != &"":
				report.dog_cards += 1
				state.passive_triggered.emit(mover.entity_id, &"dog_pad")
				if report.drawn_card == &"":
					report.drawn_card = sniffed

	# 증기선: 이동 중 처음 만나는 상대 설치물은 효과 없이 파괴한다 (이동 한 번에 한 칸)
	if mover.sub_type() == GameEnums.PawnSubType.MONO_SHIP and not bool(ctx.metadata.get("ship_used", false)):
		if _sink_hostile_attachments(state, mover, destination, report):
			ctx.metadata["ship_used"] = true
			state.passive_triggered.emit(mover.entity_id, &"ship_sink")

	# 지우개 (1.5.0 M3): 길에서 만난 첫 적 함정을 발동 없이 지우고, 이동이 끝나면 +1칸 (라운드당 1회)
	if mover.sub_type() == GameEnums.PawnSubType.STATION_ERASER and mover.eraser_round != state.round_number and _primary_move(ctx):
		_erase_trap(state, mover, destination, report)
	# 사냥 부메랑 (1.5.0 M3): 지나친 첫 적 말의 다음 이동 -1칸 (이동당 1번)
	if not is_last and mover.sub_type() == GameEnums.PawnSubType.CAMP_BOOMERANG and _primary_move(ctx) and not bool(ctx.metadata.get("grazed", false)):
		if CampingPawns.graze(state, mover, destination):
			ctx.metadata["grazed"] = true

	# 나이트 점프: 중간 칸의 설치물은 무시하고 도착 칸의 설치물만 판정한다.
	var skip_attachments: bool = not is_last and mover.jumps_over_attachments()
	if skip_attachments and _has_hostile_trap(state, mover, destination):
		state.passive_triggered.emit(mover.entity_id, &"queen_pass")
	if not skip_attachments and _trigger_attachments(state, mover, ctx, destination, is_last, report):
		if not mover.has_left_start:
			# 함정이 말을 출발선으로 돌려보냈다 (send_to_start가 출발 상태를 초기화한다).
			report.trapped = true
			return StepOutcome.TRAPPED
		report.stopped_early = true
		if int(ctx.metadata.get("reverse_left", 0)) > 0:
			_reverse_onward(state, mover, ctx, report)  # 역주행 표지판: 남은 칸수만큼 반대로
			if mover.is_finished:
				return StepOutcome.FINISHED  # 역주행 라운드에 다시 앞으로 뒤집혀 결승선을 넘었다
			return StepOutcome.TRAPPED if not mover.has_left_start else StepOutcome.HALTED
		# 스프링 대포에 실려 결승선까지 날아갔다.
		if destination != GameEnums.GOAL_TILE and mover.current_tile_idx == GameEnums.GOAL_TILE and mover.can_finish(state):
			_finish(state, mover, report)
			return StepOutcome.FINISHED
		return StepOutcome.HALTED

	# 정령산 땅 정령: 지나가기만 해도 그 칸에서 멈춘다 (멈춘 칸에서 평소 도착 정산을 한다)
	if not is_last and (is_forward or report.backward) and _primary_move(ctx) and state.board.get_tile(destination).tile_type == TileNode.TileType.SPIRIT \
			and MountainSpirits.at(state, destination) == MountainSpirits.EARTH and not mover.is_finished:
		report.stopped_early = true
		report.spirit = MountainSpirits.EARTH
		report.spirit_tile = destination
		state.spirit_triggered.emit(mover.entity_id, destination, MountainSpirits.EARTH)
		return StepOutcome.HALTED

	if is_forward and (destination == GameEnums.GOAL_TILE or TempoUp.in_zone_for(state, destination)) and mover.can_finish(state):
		if not is_last and ctx.exact_goal_required:
			report.bounced = true
			return StepOutcome.CONTINUE
		_finish(state, mover, report)
		return StepOutcome.FINISHED
	return StepOutcome.CONTINUE


## 굴림 이동의 첫 칸에서 이번 이동에 쓴 표식(캠프파이어 불씨·견제)을 지우고 떠난 칸을 적어 둔다 (압정이 finalize에서 쓴다).
static func _spend_marks(mover: PlayerPawn, ctx: RuleContext, from_tile: int) -> void:
	ctx.metadata.erase("spend_marks")
	ctx.metadata["left_tile"] = from_tile
	StationeryPawns.clear_penalty(mover)
	if mover.sub_type() == GameEnums.PawnSubType.CAMP_FIRE:
		mover.embers = 0


## 지우개: 이 칸의 적 함정 하나를 발동 없이 지운다.
static func _erase_trap(state: GameState, mover: PlayerPawn, tile_index: int, report: MoveReport) -> void:
	var tile: TileNode = state.board.get_tile(tile_index)
	for attachment: TileAttachment in tile.attachments.duplicate():
		if attachment.owner_id == mover.owner_id or not attachment.attachment_id.begins_with("TRP"):
			continue
		tile.remove_attachment(attachment)
		mover.eraser_round = state.round_number
		report.erase_bonus = StationeryPawns.ERASE_BONUS
		report.destroyed_attachments.append({"tile": tile_index, "attachment_id": attachment.attachment_id})
		state.passive_triggered.emit(mover.entity_id, &"erase_trap")
		return


## 지우개가 함정을 지운 이동의 이어지는 +1칸 (도착 정산은 이어 간 칸에서 한다).
static func _erase_onward(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> void:
	var follow: RuleContext = ctx.make_follow_up(report.erase_bonus)
	report.erase_bonus = 0
	follow.metadata["leap_follow_up"] = true
	report.merge(execute(state, mover, follow))


## 역주행 표지판(TRP_11): 남은 칸수만큼 지금 향한 방향의 반대로 걷는다. 평소에는 뒤로(1번 칸 하한), 역주행 라운드에는 다시 앞으로(결승선 완주 가능).
## 밟는 칸의 함정은 평소처럼 판정하고, 다른 표지판은 다시 뒤집지 않는다.
static func _reverse_onward(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> void:
	var left: int = int(ctx.metadata["reverse_left"])
	ctx.metadata.erase("reverse_left")
	ctx.metadata["reversed"] = true
	report.reversed_steps = 0
	if int(ctx.metadata.get("heading", 1)) < 0:
		ctx.metadata["heading"] = 1
		report.backward = false
		var onward: Array[int] = state.board.calculate_path(mover, left, ctx)
		for index: int in onward.size():
			report.reversed_steps += 1
			if apply_step(state, mover, ctx, onward[index], index == onward.size() - 1, false, report) != StepOutcome.CONTINUE or not mover.has_left_start:
				break
		return
	var back: Array[int] = state.board.calculate_path(mover, -left, ctx)
	for index: int in back.size():
		if back[index] == GameEnums.GOAL_TILE or back[index] < 1:
			break  # 1번 칸 하한: 출발선(결승선)으로는 넘어가지 않는다
		report.reversed_steps += 1
		var outcome: StepOutcome = apply_step(state, mover, ctx, back[index], index == back.size() - 1, false, report)
		if outcome != StepOutcome.CONTINUE or not mover.has_left_start:
			break
		if back.size() > index + 1 and back[index + 1] == GameEnums.GOAL_TILE:
			break


## 마카롱 밀어주기: 이 칸의 아군(다른 덩어리) 하나를 +2칸 보낸다. 밀려난 쪽은 평소 이동처럼 함정·잡기·도착 칸을 판정하고, 결승선 완주도 된다.
static func _macaron_push(state: GameState, mover: PlayerPawn, tile: int, report: MoveReport) -> void:
	for ally: PlayerPawn in state.leaders_at(tile):
		if ally == mover or ally.owner_id != mover.owner_id or ally.carrier == mover or mover.carrier == ally \
				or not ally.has_left_start or ally.is_finished:
			continue
		for own: PlayerPawn in state.pawns_of(mover.owner_id):  # 연쇄도 같은 차례당 1회 제한
			own.macaron_push_turn = state.turn_serial
		state.passive_triggered.emit(mover.entity_id, &"macaron_push")
		report.macaron_pushed = ally.entity_id
		forced_advance(state, ally, SnackPawns.MACARON_PUSH)
		return


## 발동하지 않은 함정의 피해 기록을 지운다.
static func _forget_attack(state: GameState, serial: int, victim: int) -> void:
	for index: int in range(state.attack_log.size() - 1, -1, -1):
		var entry: Dictionary = state.attack_log[index]
		if int(entry["serial"]) == serial and int(entry["victim"]) == victim and (entry["stats"] as Dictionary).is_empty():
			state.attack_log.remove_at(index)


## 체커 킹: 지나가는 칸의 적 대표 말을 모두 뛰어넘으며 잡는다 (백돌 방어막은 막는다).
static func _checkers_jump(state: GameState, mover: PlayerPawn, ctx: RuleContext, tile: int, report: MoveReport) -> void:
	if tile == GameEnums.GOAL_TILE or MatchPhase.blocks_move_capture(state):
		return  # HANDOFF-087 초반 보호: 스침 처치도 1~3라운드에는 없다
	state.begin_attack(_capture_source(mover, ctx, tile))
	_checkers_jump_at(state, mover, tile, report)
	state.end_attack()


static func _checkers_jump_at(state: GameState, mover: PlayerPawn, tile: int, report: MoveReport) -> void:
	for enemy: PlayerPawn in state.leaders_at(tile):
		if enemy.owner_id == mover.owner_id or not enemy.has_left_start:
			continue
		if state.break_shield(enemy):
			continue
		for member: PlayerPawn in enemy.stack_members():
			report.captured_pawn_ids.append(member.entity_id)
		state.passive_triggered.emit(mover.entity_id, &"melon_roll" if mover.is_giant_melon() else &"checker_slide")
		state.pawn_captured.emit(mover.entity_id, enemy.entity_id)
		state.send_to_start(enemy, mover.owner_id)


## 이동 마무리: 정상 도착(CONTINUE/HALTED)이면 도착 처리(빵집·워프·잡기·업기·후속 효과)를 수행한다.
static func finalize(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport, outcome: StepOutcome) -> void:
	# 압정 (1.5.0 M3): 굴림 이동으로 떠난 칸에 미니 압정을 남긴다 (함정에 걸려 출발선으로 돌아갔으면 남기지 않는다)
	if mover.sub_type() == GameEnums.PawnSubType.STATION_TACK and outcome != StepOutcome.TRAPPED and ctx.metadata.has("left_tile"):
		StationeryPawns.leave_tack(state, mover, int(ctx.metadata["left_tile"]))
		ctx.metadata.erase("left_tile")
	if report.backward and report.path.is_empty() and ctx.charge_depth == 0:
		return  # 역주행 라운드: 이미 1번 칸이라 움직이지 않았다 (도착 정산도 없다)
	if outcome == StepOutcome.CONTINUE and report.leapfrog_pending > 0 and ctx.charge_depth == 0 and _leap_onward(state, mover, ctx, report):
		return
	if outcome == StepOutcome.CONTINUE and report.erase_bonus > 0 and _primary_move(ctx):
		_erase_onward(state, mover, ctx, report)
		return
	if outcome == StepOutcome.CONTINUE or outcome == StepOutcome.HALTED:
		_resolve_landing(state, mover, ctx, report)
		_grant_corner_buff(state, mover, report)
	# 레고 브릭 (1.4.0 M5, G9·G10): 다른 내 말의 굴림 이동이 끝나면 +1칸 따라온다 (카드·밀기 같은 강제 이동 뒤에는 따라오지 않는다)
	if ctx.charge_depth == 0 and not ctx.is_preview and not bool(ctx.metadata.get("forced", false)) and not is_leap_follow_up(ctx):
		ToyPawns.lego_follow(state, mover, report)


## 점프 부스트(Step 4): 눈금 이동이 끝난 칸은 경유지다. 그 칸의 적만 먼저 처치 판정하고(Step 3), 그 자리에서 점프 부스트 칸수만큼 더 간다.
## 발판·빵집·코너 버프 같은 도착 정산은 최종 도착 칸에서만 한다. 처치 판정으로 말이 다른 곳으로 옮겨졌으면(8번 공 돌진 등) 이어 가지 않는다. 이어 갔으면 true.
static func _leap_onward(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> bool:
	var waypoint: int = mover.current_tile_idx
	var leap: int = report.leapfrog_pending
	report.leapfrog_pending = 0
	_resolve_captures(state, mover, ctx, report)
	if mover.is_finished or mover.is_imprisoned or not mover.has_left_start:
		return true
	if mover.current_tile_idx != waypoint:
		return true  # 처치 효과로 이미 더 움직였다
	report.leapfrog_bonus += leap
	state.leapfrog_boosted.emit(mover.entity_id, waypoint, leap)
	var follow: RuleContext = ctx.make_follow_up(leap + report.erase_bonus)  # 지우개가 함정을 지웠으면 그 +1칸도 이어서
	report.erase_bonus = 0
	follow.metadata["leap_follow_up"] = true
	report.merge(execute(state, mover, follow))
	return true


## 점프 부스트로 이어 가는 추가 이동인가 (도착 정산은 첫 이동처럼 한다).
static func is_leap_follow_up(ctx: RuleContext) -> bool:
	return bool(ctx.metadata.get("leap_follow_up", false))


## 이 이동이 굴림에서 나온 본 이동(또는 그 점프 부스트 연장)인가: 빵집·부스터 발판·8번 공 돌진은 본 이동의 도착에서만 일어난다.
static func _primary_move(ctx: RuleContext) -> bool:
	return ctx.charge_depth == 0 or is_leap_follow_up(ctx)


## 코너에 정확히 멈추면 다음 굴림 결과에 +1 (함정이 있던 칸이면 버프 대신 함정이 발동한 것으로 끝난다). 워프·잡기로 자리를 옮겼으면 받지 못한다.
static func _grant_corner_buff(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	if mover.is_finished or mover.is_imprisoned or report.trap_at_landing or report.warped:
		return
	if not BoardSpec.bonus_corner_tiles.has(mover.current_tile_idx) or report.path.is_empty() or int(report.path.back()) != mover.current_tile_idx:
		return
	state.corner_buff[mover.owner_id] = CORNER_BUFF_STEPS  # 겹쳐 쌓이지 않는다
	report.corner_buff = CORNER_BUFF_STEPS
	CampingPawns.pitch_tent(state, mover)  # 캠핑 텐트 (1.5.0 M3): 1회 보호막


## 모노폴리 비행기: 반환점(BoardSpec.halfway_tile)을 지나거나 밟을 때마다 손패에 생떼 카드 1장을 보충한다 (1.3.1, 전에는 미니카 패시브).
static func _pay_salary(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	if mover.sub_type() != GameEnums.PawnSubType.MONO_PLANE or mover.current_tile_idx != BoardSpec.halfway_tile:
		return
	if state.draw_card_from_pawn(mover.owner_id, mover.entity_id) != &"":
		report.salary_cards += 1
		state.passive_triggered.emit(mover.entity_id, &"plane_halfway")


## 강아지가 카드를 받는 특수 발판: 빵집·옷장 자리에 선 칸이면 보드 종류와 상관없이 (부스터 발판·코너는 아니다).
static func is_special_pad(state: GameState, tile_index: int) -> bool:
	var tile: TileNode = state.board.get_tile(tile_index)
	return tile != null and tile.tile_type != TileNode.TileType.NORMAL and tile.tile_type != TileNode.TileType.START_GOAL


static func _finish(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	state.finish_stack(mover)
	report.finished = true


## 이 칸의 설치물을 차례로 발동시킨다. 함정이 이동을 중단시켜야 하면 true를 반환한다.
static func _trigger_attachments(
		state: GameState,
		mover: PlayerPawn,
		ctx: RuleContext,
		tile_index: int,
		is_landing: bool,
		report: MoveReport) -> bool:
	var tile: TileNode = state.board.get_tile(tile_index)
	ctx.metadata["is_landing"] = is_landing
	for attachment: TileAttachment in tile.attachments.duplicate():
		ctx.metadata.erase("cutscene_id")
		var is_trap: bool = attachment.attachment_id.begins_with("TRP")
		if is_trap and is_landing:
			report.trap_at_landing = true
		if is_trap and mover.is_trap_immune():
			# 지뢰찾기 공병: 적 함정은 해체하고 카드 1장. 스타 카트·공병은 어떤 함정에도 걸리지 않는다.
			if mover.sub_type() == GameEnums.PawnSubType.MINESWEEPER_FLAG and attachment.owner_id != mover.owner_id:
				tile.remove_attachment(attachment)
				state.trap_defused.emit(tile_index, attachment.attachment_id, mover.entity_id)
				if state.draw_card_from_pawn(mover.owner_id, mover.entity_id) != &"":
					report.defused_cards += 1
			elif attachment.owner_id != mover.owner_id:
				state.passive_triggered.emit(mover.entity_id, &"melon_immune" if mover.is_giant_melon() else &"kart_immune")
			continue
		# 괴상한 멜론: 적 함정을 밟으면 죽지 않고 함정을 먹어 치우며 한 단계 커진다 (3단계면 위의 면역)
		if is_trap and attachment.owner_id != mover.owner_id and mover.sub_type() == GameEnums.PawnSubType.ODD_MELON:
			tile.remove_attachment(attachment)
			mover.melon_size = mini(mover.melon_size + 1, PlayerPawn.MELON_MAX)
			state.trap_defused.emit(tile_index, attachment.attachment_id, mover.entity_id)
			state.passive_triggered.emit(mover.entity_id, &"melon_grow")
			continue
		if is_trap and attachment.owner_id != mover.owner_id and state.break_shield(mover):
			tile.remove_attachment(attachment)  # 백돌 방어막이 함정을 막고 함께 부서진다
			continue
		# 남의 함정은 방어 카드(싸이크론·포고령·도굴꾼)의 대상이 되도록 피해 직전 상태를 기록한다.
		var hostile: bool = is_trap and attachment.owner_id != mover.owner_id
		var hand_before: int = (state.hands.get(mover.owner_id, []) as Array).size()
		if hostile:
			state.begin_attack({"kind": &"trap", "attacker": attachment.owner_id, "trap_id": attachment.attachment_id, "trap_tile": tile_index, "trap_data": attachment.serialize()})
			state.record_hit(mover)
		var before: Dictionary = state.pawn_state(mover)
		var halted: bool = attachment.on_step_trigger(mover, ctx)
		if hostile:
			var hurt: bool = halted or state.pawn_state(mover) != before or (state.hands.get(mover.owner_id, []) as Array).size() != hand_before
			if not hurt:
				_forget_attack(state, int(state.attack_source["serial"]), mover.owner_id)
			state.end_attack()
		if halted:
			var cutscene_id: StringName = ctx.metadata.get("cutscene_id", &"")
			state.attachment_triggered.emit(tile_index, attachment.attachment_id, mover.entity_id, cutscene_id)
			report.attachment_events.append({
				"tile": tile_index,
				"attachment_id": attachment.attachment_id,
				"pawn_id": mover.entity_id,
				"cutscene_id": cutscene_id,
			})
		if attachment.is_expired():
			tile.remove_attachment(attachment)
		if halted:
			_chain_forced_arrival(state, mover, ctx, tile_index, report)
			return true
	return false


## 한 이동에서 함정이 말을 다른 칸으로 옮긴 뒤(바나나 미끄러짐·소원빌기 점프·환승 포탈) 도착 칸의 함정을 이어서 판정하는 최대 횟수.
const MAX_TRAP_CHAIN: int = 3


## 함정이 말을 다른 칸으로 옮겼다면 그 도착 칸의 설치물도 발동시킨다 (연쇄는 MAX_TRAP_CHAIN번까지: 무한 루프 방지).
static func _chain_forced_arrival(state: GameState, mover: PlayerPawn, ctx: RuleContext, from_tile: int, report: MoveReport) -> void:
	var landed: int = mover.current_tile_idx
	if landed == from_tile or landed == GameEnums.GOAL_TILE or not mover.has_left_start or mover.is_finished:
		return
	var depth: int = int(ctx.metadata.get("trap_chain", 0))
	if depth >= MAX_TRAP_CHAIN:
		return
	ctx.metadata["trap_chain"] = depth + 1
	_trigger_attachments(state, mover, ctx, landed, true, report)


## 끌려가거나 밀려나 이미 자리 잡은 말이 그 칸의 설치물(함정·지뢰·도미노·호텔)에 걸리게 한다 (ACT_09 결투 후퇴 등).
## 함정이 말을 출발선으로 돌려보내면 report.trapped가 true다.
static func resolve_forced_arrival(state: GameState, mover: PlayerPawn) -> MoveReport:
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = mover.owner_id
	ctx.pawn = mover
	var report := MoveReport.new()
	report.pawn_id = mover.entity_id
	if _trigger_attachments(state, mover, ctx, mover.current_tile_idx, true, report):
		report.stopped_early = true
		if not mover.has_left_start:
			report.trapped = true
	return report


## 도착(마지막 칸) 처리: 빵집 → 옷장 워프 → 잡기 → 업기 → 이동 완료 훅.
static func _resolve_landing(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> void:
	var tile: TileNode = state.board.get_tile(mover.current_tile_idx)
	# 점프 코너(BoardSpec.jump_corner_targets)와 옷장 포탈(BoardSpec.portal_warp_targets)은 정확히 멈췄을 때만 작동하고 LAW_01 중에는 멈춘다. 워프 뒤 도착 칸은 다시 워프하지 않는다.
	if ctx.allow_shortcut and not mover.is_imprisoned and not bool(ctx.metadata.get("no_warp_chain", false)):
		var warp_target: int = -1
		if BoardSpec.jump_corner_targets.has(mover.current_tile_idx):
			warp_target = BoardSpec.jump_corner_targets[mover.current_tile_idx]
		elif tile.tile_type == TileNode.TileType.PORTAL:
			warp_target = BoardSpec.portal_warp_targets[mover.current_tile_idx]
		if warp_target != -1:
			if not _warp_to(state, mover, ctx, report, warp_target):
				return
			tile = state.board.get_tile(mover.current_tile_idx)
	if tile.tile_type == TileNode.TileType.BAKERY and _primary_move(ctx) and GhostSwamp.spiky_at(state, mover.current_tile_idx) and not mover.is_finished:
		# 유령 늪 숨은 스피키 (V1_4 2.2·10.1): 딱 멈추면 튀어나와 업힌 말까지 출발선으로 사출. 공격이 아니라 방어 팝업은 없고,
		# 1회 보호막·사출 면역 라운드만 막는다 (send_to_start가 판정). 카드·LAW_02 기록은 없다. 스피키는 쉬러 들어간다.
		report.spiky_tile = mover.current_tile_idx
		GhostSwamp.spring_spiky(state)
		var riders: Array[PlayerPawn] = mover.stack_members()
		var spiky_info: Dictionary = {"blocked": false}  # 화면은 재생할 때 읽는다 (막혔는지는 아래 사출 판정 뒤에 정해진다)
		state.tile_event.emit(mover.entity_id, mover.current_tile_idx, &"spiky", spiky_info)
		state.note_ejection_cause(mover, &"spiky")
		state.send_to_start(mover, -1)
		spiky_info["blocked"] = mover.has_left_start
		if mover.has_left_start:
			report.spiky_blocked = true
			state.ejection_causes.clear()
		else:
			for rider: PlayerPawn in riders:
				report.spiky_ejected.append(rider.entity_id)
			report.trapped = true
			report.stopped_early = true
			return
	elif tile.tile_type == TileNode.TileType.BAKERY and _primary_move(ctx) and BeastForest.active():
		BeastForest.visit_feast(state, mover, report)  # 수인 숲 잔칫상: 공용 게이지 4칸, 막타가 큰 보상을 받는다
	elif tile.tile_type == TileNode.TileType.BAKERY and _primary_move(ctx):
		state.stat_tile = mover.current_tile_idx
		state.add_stat(mover.owner_id, VictoryLaw.BAKERY)  # 봉인된 에르핀의 식권: 빵집 방문 횟수
		state.stat_tile = -1
		var card_id: StringName = state.draw_card(mover.owner_id)
		if card_id != &"":
			report.drawn_card = card_id
	if _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned:
		CampingPawns.store_acorn(state, mover, tile)  # 도토리 주머니 (1.5.0 M3)
	var soda_steps: int = 0
	if tile.tile_type == TileNode.TileType.VENDING and _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned:
		var drink: StringName = VendingDrinks.pick(state)  # 모나티엄 도시 자판기: 딱 멈추면 음료수 한 캔 (랜덤 버프)
		VendingDrinks.apply(state, mover, drink, report)
		state.tile_event.emit(mover.entity_id, mover.current_tile_idx, &"vending", {"drink": drink})
		if drink == &"soda":
			soda_steps = VendingDrinks.SODA_STEPS
	var spirit_steps: int = 0  # 정령산 정령의 이어지는 이동: +1 = 바람(앞으로), -1 = 불(뒤로)
	if tile.tile_type == TileNode.TileType.SPIRIT and _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned:
		var spirit: StringName = MountainSpirits.at(state, mover.current_tile_idx)
		if spirit != &"":
			# 정령 원기옥(LAW_02의 정령산판): 정령 칸에 멈춘 횟수 (빵집 방문과 같은 기록). 땅 정령에 막혀 멈춘 것도 센다
			state.stat_tile = mover.current_tile_idx
			state.add_stat(mover.owner_id, VictoryLaw.BAKERY)
			state.stat_tile = -1
		if spirit != &"" and report.spirit == &"":  # 땅 정령에 막혀 멈춘 경우는 이미 받았다
			report.spirit = spirit
			report.spirit_tile = mover.current_tile_idx
			state.spirit_triggered.emit(mover.entity_id, mover.current_tile_idx, spirit)
			match spirit:
				MountainSpirits.WATER:
					var spirit_card: StringName = state.draw_card(mover.owner_id)
					if spirit_card != &"":
						report.drawn_card = spirit_card
				MountainSpirits.FIRE:
					spirit_steps = -MountainSpirits.FIRE_STEPS
				MountainSpirits.WIND:
					spirit_steps = MountainSpirits.WIND_STEPS
	if tile.tile_type == TileNode.TileType.RIFT and _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned and not bool(ctx.metadata.get("no_warp_chain", false)):
		# 유령 늪 차원문: 워프·말 교체로 도착한 차원문은 다시 열리지 않는다 (무한 루프 방지, V1_4 2.4)
		if not _open_rift(state, mover, ctx, report):
			return
		tile = state.board.get_tile(mover.current_tile_idx)
	var plaza_steps: int = 0  # 수인 숲 광장 티그: 바로 앞으로 +3칸
	if tile.tile_type == TileNode.TileType.PLAZA and _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned and not BeastForest.plaza_spent(state, mover):
		plaza_steps = BeastForest.visit_plaza(state, mover, report)
	var potion_steps: int = 0  # 가마솥 물약의 이어지는 이동: +N = 앞으로(신속), -N = 뒤로(폭발)
	if tile.tile_type == TileNode.TileType.CAULDRON and _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned:
		var potion: StringName = WitchPotions.pick(state)  # 벨라티엔 왕국 마녀의 가마솥: 딱 멈추면 물약이 끓는다 (좋은 것 3종 + 나쁜 것 2종)
		WitchPotions.apply(state, mover, potion, report)
		state.tile_event.emit(mover.entity_id, mover.current_tile_idx, &"cauldron", {"potion": potion})
		potion_steps = WitchPotions.follow_up_steps(potion)
	_resolve_captures(state, mover, ctx, report)
	if mover.is_finished:
		return
	_resolve_stacking(state, mover, ctx, report)
	if soda_steps > 0 and not mover.is_finished and not mover.is_imprisoned:  # 탄산음료: 바로 앞으로 +2칸 (부스터 발판처럼 이어서 도착 정산)
		report.merge(execute(state, mover, ctx.make_follow_up(soda_steps)))
		return
	if plaza_steps > 0 and not mover.is_finished and not mover.is_imprisoned:  # 티그: 이 칸의 잡기·업기를 마친 뒤 이어서 돌진 (도착 정산은 평소대로)
		report.merge(execute(state, mover, ctx.make_follow_up(plaza_steps)))
		return
	if potion_steps > 0 and not mover.is_finished and not mover.is_imprisoned:  # 신속의 물약: 바로 앞으로 +2칸 (탄산음료처럼 이어서 도착 정산)
		report.merge(execute(state, mover, ctx.make_follow_up(potion_steps)))
		return
	if spirit_steps > 0 and not mover.is_finished and not mover.is_imprisoned:  # 바람 정령: 바로 앞으로 1칸 (이어서 도착 정산)
		report.merge(execute(state, mover, ctx.make_follow_up(spirit_steps)))
		return
	if spirit_steps < 0 and not mover.is_finished and not mover.is_imprisoned:  # 불 정령: 1칸 뒤로 밀려 그 칸에서 평소 도착처럼 판정
		teleport_to(state, mover, ctx.make_follow_up(0), report, maxi(mover.current_tile_idx + spirit_steps, 1))
		return
	if potion_steps < 0 and not mover.is_finished and not mover.is_imprisoned:  # 폭발 물약: 펑! 뒤로 2칸 날아가 그 칸에서 평소 도착처럼 판정 (방해령 베루의 뒤로 밀기와 같은 방식)
		var back_to: int = maxi(mover.current_tile_idx + potion_steps, 1)
		teleport_to(state, mover, ctx.make_follow_up(0), report, back_to)
		return
	# 부스터 발판: 멈춘 자리가 발판이면 곧바로 앞으로 3칸 더 날아간다 (뒤따르는 이동이 도착 정산을 이어서 한다).
	if state.boost_gimmicks and GameData.dash_steps() > 0 and BoardSpec.dash_tiles.has(mover.current_tile_idx) and _primary_move(ctx) and not mover.is_finished and not mover.is_imprisoned:
		report.dash_tiles.append(mover.current_tile_idx)
		state.dash_pad_triggered.emit(mover.entity_id, mover.current_tile_idx)
		# 미니카: 부스터 발판을 밟으면 카드 1장 (1.3.1)
		if mover.sub_type() == GameEnums.PawnSubType.MONO_CAR and state.draw_card_from_pawn(mover.owner_id, mover.entity_id) != &"":
			report.booster_cards += 1
			state.passive_triggered.emit(mover.entity_id, &"car_booster")
		report.merge(execute(state, mover, ctx.make_follow_up(GameData.dash_steps())))
		return
	ctx.trigger_timing = RuleContext.ON_TURN_END
	ctx = state.rulebook.process_context(ctx)
	ctx.is_canceled = false
	for command: GameCommand in ctx.effects:
		command.bind_state(state)
		if command.can_execute(ctx):
			command.execute()
			report.effect_names.append(command.command_name)
	ctx.effects.clear()


## 유령 늪 차원문 (V1_4 2.2·10.1 A5~A8): 50% 셰이디 / 50% 림, 각 3종 균등. 반환: 이어서 이 칸의 도착 정산(잡기·업기)을 계속할지
## (말 교체·워프는 새 칸에서 따로 정산을 끝내므로 false).
static func _open_rift(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> bool:
	var roll: Array = GhostSwamp.roll_rift(state, mover)
	report.rift_tile = mover.current_tile_idx
	report.rift_side = roll[0]
	report.rift_effect = roll[1]
	match report.rift_effect:
		GhostSwamp.TURN_END:
			report.end_turn_now = true  # TurnManager가 남은 굴림·쌓인 눈금을 모두 지운다 (A7)
		GhostSwamp.HAND_SWAP:
			# Announce before draw signals so the portal/suction precedes real replacement cards.
			report.rift_detail = {"cards": 0 if SharedHand.active(state) else (state.hands[mover.owner_id] as Array).size()}
			_rift_opened(state, mover, report)
			var old_source := state.draw_source_pawn
			state.draw_source_pawn = mover.entity_id
			report.rift_detail = {"cards": GhostSwamp.swap_hand(state, mover.owner_id).size()}
			state.draw_source_pawn = old_source
			return true
		GhostSwamp.PAWN_SWAP:
			var target: PlayerPawn = GhostSwamp.swap_target(state, mover)
			if target == null:
				report.rift_detail = {"target": -1}  # 트랙 위 적 말이 없으면 무효 (A5)
				_rift_opened(state, mover, report)
				return true
			report.rift_detail = {"target": target.entity_id, "from": mover.current_tile_idx, "to": target.current_tile_idx}
			_rift_opened(state, mover, report)  # 원인 먼저: 말을 바꾸기 전에 화면에 차원문을 연다
			state.swap_stacks(mover, target)
			resolve_forced_arrival(state, target)  # 차원문으로 끌려온 쪽은 이 칸의 함정만 판정 (차원문은 다시 열리지 않는다)
			# 내 말은 상대가 있던 칸에 도착한 것으로 판정한다 (함정 → 잡기·업기, 차원문 재발동 없음)
			var follow: RuleContext = ctx.make_follow_up(0)
			if _trigger_attachments(state, mover, follow, mover.current_tile_idx, true, report):
				if not mover.has_left_start:
					report.trapped = true
				return false
			teleport_to(state, mover, follow, report, mover.current_tile_idx)
			return false
		GhostSwamp.WARP:
			var other: int = GhostSwamp.other_rift(mover.current_tile_idx)
			if other == -1:
				_rift_opened(state, mover, report)
				return true
			report.rift_detail = {"to": other}
			_rift_opened(state, mover, report)  # 원인 먼저: 워프하기 전에 화면에 차원문을 연다
			teleport_to(state, mover, ctx.make_follow_up(0), report, other)  # 옷장 워프와 같은 도착 판정 (A8)
			return false
		GhostSwamp.CARDS:
			_rift_opened(state, mover, report)
			var old_source := state.draw_source_pawn
			state.draw_source_pawn = mover.entity_id
			var got: int = 0
			for _index: int in GhostSwamp.RIM_CARDS:
				if state.draw_card(mover.owner_id) != &"":
					got += 1
			report.rift_detail = {"cards": got}
			state.draw_source_pawn = old_source
			return true
		GhostSwamp.SHIELD:
			mover.ward = true  # 1회 보호막 (잡기·함정·스피키를 한 번 막는다, 긴급 엄폐·보호의 물약과 같은 보호막)
	_rift_opened(state, mover, report)
	return true


## 차원문이 열린 순간을 화면에 알린다 (말을 옮기는 효과는 옮기기 직전, 나머지는 효과를 적용한 뒤에).
static func _rift_opened(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	state.tile_event.emit(mover.entity_id, report.rift_tile, &"rift", {"side": report.rift_side, "effect": report.rift_effect, "detail": report.rift_detail.duplicate()})


## 필살기 순간이동(비행기 워프·알까기로 날아간 흑돌의 안착): 기물을 destination에 놓고 도착 칸의 설치물·빵집·잡기·업기를 평소 도착처럼 판정한다.
## 도착 칸의 함정에 걸려 출발선으로 돌아가면 report.trapped가 true가 된다.
static func teleport_to(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport, destination: int) -> void:
	if mover.current_tile_idx != destination:
		if not _warp_to(state, mover, ctx, report, destination):
			return
	# 필살기 도착은 점프 코너·옷장을 다시 타지 않는다.
	ctx.metadata["no_warp_chain"] = true
	_resolve_landing(state, mover, ctx, report)
	ctx.metadata.erase("no_warp_chain")


## 점프 코너·옷장(PORTAL)에 멈추면 destination에 도착해 멈춘 것으로 판정한다.
## 워프 도착 칸의 함정에 걸려 출발선으로 돌아가면 false를 반환한다.
static func _warp_to(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport, destination: int) -> bool:
	var from_tile: int = mover.current_tile_idx
	mover.current_tile_idx = destination
	mover.push_step(destination)
	state.sync_stack_position(mover)
	report.warped = true
	report.path.append(destination)
	ctx.path_nodes.append(destination)
	state.pawn_warped.emit(mover.entity_id, from_tile, destination)
	_promote_pawns(state, mover, report)
	if _trigger_attachments(state, mover, ctx, destination, true, report) and not mover.has_left_start:
		report.trapped = true
		return false
	return true


## 체스 폰: 반환점(BoardSpec.halfway_tile) 이상 타일을 밟거나 지나가는 순간 영구히 퀸으로 승진한다 (업고 있는 폰도 함께).
static func _promote_pawns(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	_pay_salary(state, mover, report)
	_promote_shogi(state, mover, report)
	if not BoardSpec.promotion_tiles.has(mover.current_tile_idx):
		return
	for member: PlayerPawn in mover.stack_members():
		if member.sub_type() == GameEnums.PawnSubType.CHESS_PAWN:
			member.unit_no = GameEnums.CHESS_QUEEN_UNIT
			report.promoted_pawn_ids.append(member.entity_id)
			state.pawn_promoted.emit(member.entity_id)


## 쇼기 나리 승급: 반환점(BoardSpec.halfway_tile) 이상 타일을 밟는 순간 영구히 승급한다 (업고 있는 말도 함께). 경로를 스치기만 해도 밟은 것으로 본다.
static func _promote_shogi(state: GameState, mover: PlayerPawn, report: MoveReport) -> void:
	if not BoardSpec.promotion_tiles.has(mover.current_tile_idx):
		return
	for member: PlayerPawn in mover.stack_members():
		if member.kind == GameEnums.PawnKind.SHOGI and not member.promoted:
			member.promoted = true
			report.promoted_pawn_ids.append(member.entity_id)
			report.ability_notes.append("%s 나리 승급!" % PawnCatalog.unit_label(member.kind, member.unit_no))
			state.pawn_promoted.emit(member.entity_id)


## 증기선: 이 타일의 상대 설치물을 효과 없이 파괴한다. 파괴했으면 true.
static func _sink_hostile_attachments(state: GameState, mover: PlayerPawn, tile_index: int, report: MoveReport) -> bool:
	var tile: TileNode = state.board.get_tile(tile_index)
	var destroyed: bool = false
	for attachment: TileAttachment in tile.attachments.duplicate():
		if attachment.owner_id == mover.owner_id:
			continue
		report.destroyed_attachments.append({"tile": tile_index, "attachment_id": attachment.attachment_id})
		tile.remove_attachment(attachment)
		destroyed = true
	return destroyed


static func _resolve_captures(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> void:
	if mover.current_tile_idx == GameEnums.GOAL_TILE:
		return
	if SuperStatus.pacifist_active(state, mover.owner_id):
		return  # 평화주의자: 아무도 잡을 수 없다 (같은 칸에 함께 선다)
	if MatchPhase.blocks_move_capture(state) and StringName(ctx.metadata.get("skill", &"")) == &"":
		return  # HANDOFF-087 초반 보호(1~3라운드): 이동 중에는 아무도 잡지 않고 같은 칸에 함께 선다 (필살기 이동은 막지 않는다)
	var blind: bool = SuperStatus.blind_active(state)  # 눈먼 자의 도시: 같은 편 말도 잡는다
	var enemies: Array[PlayerPawn] = []
	for leader: PlayerPawn in state.leaders_at(mover.current_tile_idx):
		if leader.owner_id != mover.owner_id or (blind and leader != mover and leader.has_left_start):
			enemies.append(leader)
	if enemies.is_empty():
		return
	# 잡기 면역(바둑 백돌 본인, 백돌과 같은 칸의 아군)인 말은 잡을 수 없다. 잡을 수 있는 말이 하나도 없으면 이동한 말이 한 칸 밀려난다.
	var vulnerable: Array[PlayerPawn] = []
	for enemy: PlayerPawn in enemies:
		if state.break_shield(enemy, &"capture"):
			continue  # 백돌 방어막(젤리 곰 말랑 쿠션·도넛 설탕 코팅 포함)이 이번 잡기를 막았다
		if not is_capture_immune(state, enemy):
			vulnerable.append(enemy)
	if vulnerable.is_empty():
		return  # 잡을 수 없는 말과는 한 칸에 함께 선다 (뒤로 밀려나지 않는다)
	# 개별 피격: 업히지 않고 따로 서 있는 말들은 주인마다 1개(ID가 앞선 말)만 잡힌다. 업힌 말은 하나의 대표 말이라 전원이 함께 잡힌다.
	var victims: Array[PlayerPawn] = pick_capture_victims(vulnerable)
	ctx.capturer = mover
	ctx.captured_pawns = victims
	# 잡기 추가 턴: 윷놀이 기물의 고유 능력 [신명나는 사냥].
	ctx.capture_extra_turn = grants_capture_extra_turn(state, mover)
	ctx.capture_charge_steps = EIGHT_BALL_CHARGE if mover.sub_type() == GameEnums.PawnSubType.POOL_8BALL else 0
	if mover.is_trpg():
		ctx.capture_charge_steps = mover.trpg_charge_steps()  # TRPG 공통 패시브: 처치 → 레벨 업 → 추가 전진
	if ctx.metadata.get("skill", &"") == &"keima_jump":
		ctx.capture_charge_steps = PawnSkills.KEIMA_CAPTURE_STEPS  # 계마 도약: 처치하면 한 칸 더
	var bounty_pawn: int = int(state.bounties.get(mover.owner_id, -1))
	ctx.trigger_timing = RuleContext.ON_CAPTURE
	ctx = state.rulebook.process_context(ctx)
	if ctx.is_canceled:
		ctx.is_canceled = false
		return
	state.begin_attack(_capture_source(mover, ctx, mover.current_tile_idx))
	_apply_capture_effects(state, mover, victims, report)
	state.end_attack()
	# [범용] 현상금 수배서 (v1.1): 수배된 말을 잡으면 그 자리에서 +10칸 더 간다 (8번 공 돌진과 같은 추가 이동)
	if bounty_pawn != -1 and _primary_move(ctx) and victims.any(func(victim: PlayerPawn) -> bool: return victim.stack_members().any(func(member: PlayerPawn) -> bool: return member.entity_id == bounty_pawn)):
		var bounty_victim: PlayerPawn = state.get_pawn(bounty_pawn)
		if bounty_victim != null and not bounty_victim.has_left_start:
			state.bounties.erase(mover.owner_id)
			ctx.capture_charge_steps += UtilityAugments.BOUNTY_STEPS
			state.bounty_claimed.emit(mover.owner_id, bounty_pawn, UtilityAugments.BOUNTY_STEPS)
	# 딱지 (1.5.0 M3): 잡으면 +2칸 더 가고 잡힌 사람의 손패 1장 공개 (라운드당 1회, 필살기·추가 이동의 처치에는 붙지 않는다)
	if mover.sub_type() == GameEnums.PawnSubType.STATION_DDAKJI and mover.ddakji_round != state.round_number and _primary_move(ctx) and not victims[0].has_left_start:
		mover.ddakji_round = state.round_number
		ctx.capture_charge_steps += StationeryPawns.DDAKJI_CHARGE
		state.passive_triggered.emit(mover.entity_id, &"ddakji_flip")
		StationeryPawns.peek_card(state, mover.owner_id, victims[0].owner_id)
	if ctx.capture_extra_turn:
		report.extra_turn = true
		if mover.kind == GameEnums.PawnKind.YUT:
			state.passive_triggered.emit(mover.entity_id, &"yut_reroll")
	if ctx.capture_charge_steps > 0 and _primary_move(ctx):
		state.capture_charge_started.emit(mover.entity_id, ctx.capture_charge_steps)
		var charge_ctx: RuleContext = ctx.make_follow_up(ctx.capture_charge_steps)
		var charge_report: MoveReport = execute(state, mover, charge_ctx)
		report.merge(charge_report)


## 잡기 공격의 출처. 리벤지 부스터로 나온 출발 이동이면 그 사건 번호를 붙인다 (LAW_13 배로 갚아준다!).
static func _capture_source(mover: PlayerPawn, ctx: RuleContext, tile: int) -> Dictionary:
	var source: Dictionary = {"kind": &"capture", "attacker": mover.owner_id, "attacker_pawn": mover.entity_id, "tile": tile}
	if ctx.metadata.has("revenge_event"):
		source["revenge_event"] = ctx.metadata["revenge_event"]
	return source


## 잡힌 대표 말(과 업힌 말)을 기록하고 출발선으로 보낸다.
static func _apply_capture_effects(state: GameState, mover: PlayerPawn, victims: Array[PlayerPawn], report: MoveReport) -> void:
	for victim: PlayerPawn in victims:
		for member: PlayerPawn in victim.stack_members():
			report.captured_pawn_ids.append(member.entity_id)
		state.pawn_captured.emit(mover.entity_id, victim.entity_id)
		state.send_to_start(victim, mover.owner_id)
	if mover.sub_type() == GameEnums.PawnSubType.TOY_DOMINO and not victims.is_empty():
		ToyPawns.domino_chain(state, mover, report)  # 도미노 블록 (1.4.0 M5, G1~G3): 앞 1~2칸의 가장 가까운 적 1개도 잡기로 연쇄 사출


## 이 말이 상대를 잡았을 때 추가 굴림 기회를 얻는가: 윷놀이 기물만 얻는다.
static func grants_capture_extra_turn(_state: GameState, mover: PlayerPawn) -> bool:
	return mover.kind == GameEnums.PawnKind.YUT


## 같은 타일의 적 대표 말들 중 실제로 잡히는 말: 주인마다 ID가 가장 앞선 대표 말 1개 (업힌 말은 대표 말과 함께).
static func pick_capture_victims(enemies: Array[PlayerPawn]) -> Array[PlayerPawn]:
	var picked: Dictionary = {}
	for enemy: PlayerPawn in enemies:
		var current: PlayerPawn = picked.get(enemy.owner_id)
		if current == null or enemy.entity_id < current.entity_id:
			picked[enemy.owner_id] = enemy
	var result: Array[PlayerPawn] = []
	for enemy: PlayerPawn in enemies:
		if picked[enemy.owner_id] == enemy:
			result.append(enemy)
	return result


## 잡기 면역(미리보기·AI용): 방어막이 남아 있는 바둑 백돌 또는 관심사도 지정 보호막. 실제 잡기에서는 방어막이 깨지며 한 번 막는다 (GameState.break_shield).
static func is_capture_immune(_state: GameState, pawn: PlayerPawn) -> bool:
	return (_state != null and _state.amnesia_active()) or SuperStatus.pawn_protected(_state, pawn) or pawn.ward or pawn.turn_guard or (pawn.shield and pawn.sub_type() == GameEnums.PawnSubType.BADUK_WHITE)


## 업기 자석 범위: 굴림 이동이 끝난 칸의 바로 앞/뒤 이 칸 수 안에 내 말이 있으면 당겨 붙어 합류한다 (2026-10-27).
const STACK_MAGNET_RANGE: int = 1


static func _stack_partners(state: GameState, mover: PlayerPawn, tile: int) -> Array[PlayerPawn]:
	var partners: Array[PlayerPawn] = []
	for other: PlayerPawn in state.leaders_at(tile):
		if other != mover and mover.can_stack_with(other):
			partners.append(other)
	return partners


## 업기 자석이 당겨 붙을 칸 (-1 = 없음). 앞칸을 먼저 본다. 출발선·결승 칸과 상대 설치물이 있는 칸은 고르지 않는다.
static func magnet_target(state: GameState, mover: PlayerPawn) -> int:
	if mover.is_imprisoned or mover.is_finished or not mover.has_left_start:
		return -1
	return magnet_target_from(state, mover, mover.current_tile_idx)


## from_tile에 멈췄다고 볼 때 업기 자석이 당겨 붙을 칸 (AI 미리보기에도 쓴다).
static func magnet_target_from(state: GameState, mover: PlayerPawn, from_tile: int) -> int:
	for offset: int in [STACK_MAGNET_RANGE, -STACK_MAGNET_RANGE]:
		var tile_idx: int = from_tile + offset
		if tile_idx <= GameEnums.GOAL_TILE or tile_idx >= BoardSpec.tile_count or TempoUp.in_zone_for(state, tile_idx):
			continue
		if _stack_partners(state, mover, tile_idx).is_empty():
			continue
		var safe: bool = true
		for attachment: TileAttachment in state.board.get_tile(tile_idx).attachments:
			if attachment.owner_id != mover.owner_id:
				safe = false
				break
		if safe:
			return tile_idx
	return -1


## 업기: 모든 아군 말끼리 합칠 수 있다 (법전 allow_stacking이 우선). 출발선(0번)에서는 업지 않는다.
## ctx.defer_stack_choice가 켜져 있으면 정확히 같은 칸에 도착했을 때는 즉시 합치지 않고 report.stack_offer로 플레이어의 선택을 요청한다.
## 같은 칸에 아군이 없으면 업기 자석(magnet_target)으로 앞/뒤 1칸의 아군에게 당겨 붙어 자동으로 합류한다.
static func _resolve_stacking(state: GameState, mover: PlayerPawn, ctx: RuleContext, report: MoveReport) -> void:
	if not ctx.allow_stacking or mover.current_tile_idx == GameEnums.GOAL_TILE:
		return
	# 말굽 자석 (1.5.0 M3): 바로 뒤 1칸의 내 말을 이 칸으로 끌어와 업는다 (끌려온 말은 이 칸의 함정을 다시 밟지 않는다)
	var pulled: PlayerPawn = StationeryPawns.magnet_partner(state, mover) if _primary_move(ctx) and not bool(ctx.metadata.get("no_warp_chain", false)) else null
	if pulled != null:
		var pulled_from: int = pulled.current_tile_idx
		pulled.current_tile_idx = mover.current_tile_idx
		pulled.push_step(mover.current_tile_idx)
		state.sync_stack_position(pulled)
		state.passive_triggered.emit(mover.entity_id, &"magnet_pull")
		state.pawn_stepped.emit(pulled.entity_id, pulled_from, mover.current_tile_idx)
		for member: PlayerPawn in pulled.stack_members():
			report.magnet_pulled.append(member.entity_id)
			report.stacked_pawn_ids.append(member.entity_id)
		state.stack_pawns(mover, pulled)
	var partners: Array[PlayerPawn] = _stack_partners(state, mover, mover.current_tile_idx)
	var magnet: bool = false
	if partners.is_empty():
		if pulled != null:
			return  # 끌어왔으면 앞칸으로 당겨 붙지 않는다
		var target: int = magnet_target(state, mover) if _primary_move(ctx) and not bool(ctx.metadata.get("no_warp_chain", false)) else -1  # 굴림 이동만 (필살기·순간이동 착지는 아님)
		if target == -1:
			return
		# 업기 자석: 바로 앞/뒤 1칸의 내 말에게 한 칸 당겨 자동으로 합류한다 (선택 없이)
		var from_tile: int = mover.current_tile_idx
		mover.current_tile_idx = target
		mover.push_step(target)
		state.sync_stack_position(mover)
		report.path.append(target)
		ctx.path_nodes.append(target)
		state.pawn_stepped.emit(mover.entity_id, from_tile, target)
		state.passive_triggered.emit(mover.entity_id, &"stack_magnet")
		partners = _stack_partners(state, mover, target)
		magnet = true
	if ctx.defer_stack_choice and not magnet:
		var ids: Array[int] = []
		for partner: PlayerPawn in partners:
			ids.append(partner.entity_id)
		report.stack_offer = {"mover": mover.entity_id, "others": ids}
		return
	for other: PlayerPawn in partners:
		state.stack_pawns(mover, other)
	for member: PlayerPawn in mover.stack_members():
		if not report.stacked_pawn_ids.has(member.entity_id):
			report.stacked_pawn_ids.append(member.entity_id)
