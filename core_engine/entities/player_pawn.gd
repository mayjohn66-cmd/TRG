# File: res://core_engine/entities/player_pawn.gd
# Class: class_name PlayerPawn
# Role: 플레이어 소유 기물(윷말·체스·장기·미니카·바둑돌). 출발/완주/업기 상태와 기물 종류별 이동 예외를 보관한다.
class_name PlayerPawn
extends BoardEntity

## 기물 세트와 세트 안에서의 호기(1~4). 진화하지 않은 기본 말은 BASIC / 0이다.
var kind: GameEnums.PawnKind = GameEnums.PawnKind.BASIC
var unit_no: int = 0
## 1~4번 기물 슬롯.
var slot: int = 1
var has_left_start: bool = false
var is_finished: bool = false
## 출발선(0번)에서 뒤로 물러난 뒤 아직 0번을 다시 지나가지 않은 말. 역주행 상태가 아니면 이 말은 완주할 수 없다 (한 바퀴를 더 돌아야 함).
var retreated_run: bool = false
## 리벤지 부스터: 보드 위에서 출발선으로 사출된 말이 다음에 출발할 때 눈금에 +4칸이 붙는다 (1회 출발 시 소모).
var revenge_boost: bool = false
## 히든 페이싱(Lv.4~5): 잡혀서 다시 출발한 뒤 아직 반환점에 닿지 않은 말 (PacingDirector가 눈금을 몰래 보정한다). 화면에는 보이지 않는다.
var comeback_run: bool = false
## 업기: 나를 업고 있는 말(없으면 null) / 내가 업고 있는 말들.
var carrier: PlayerPawn = null
var carried: Array[PlayerPawn] = []
## TRP_02 나락: 앞으로 이 말을 움직일 수 없는 내 턴의 수. 내 턴이 시작될 때마다 1씩 줄고, 그 턴에는 선택할 수 없다.
var restrained_turns: int = 0
var blocked_this_turn: bool = false
## TRP_04 무인도: 짝수 눈금이 나올 때까지 갇혀 움직이지 못한다.
var is_imprisoned: bool = false
## 쇼기 나리(成り) 승급 상태: 반환점(BoardSpec.halfway_tile) 이상을 밟으면 영구히 켜진다 (잡혀서 출발선으로 가도 유지된다). 이동할 때마다 +2칸.
var promoted: bool = false
## 1회용 고유 필살기를 이미 썼는가 (게임당 기물별 1회, 잡혀서 출발선으로 가도 되살아나지 않는다).
var skill_used: bool = false
## 바둑 백돌 방어막: 잡기·함정을 한 번 막는다. 깨진 뒤 다음 증강 라운드까지 잡히지 않으면 다시 차오른다.
var shield: bool = false
## 방어막이 깨진 뒤 출발선으로 잡혀 간 적이 있는가 (그러면 다음 증강 라운드에 재충전되지 않는다).
var shield_broken_hit: bool = false
## [범용] 관심사도 지정 보호막: 잡기·함정을 한 번 막고 사라진다 (기물 종류와 상관없고, 진화해도 남는다).
var ward: bool = false
## 긴급 엄폐(ACT_22)로 택배 박스를 뒤집어쓴 방어막인가 (ward가 깨지면 함께 벗겨진다. 화면은 박스를 그린다).
var ward_box: bool = false
## 수은 가드(ACT_26) 보호막: 공격 카드에 의한 사출을 1회 막는다 (잡기·함정은 막지 않는다).
var mercury: bool = false
## 체스 나이트 [기사의 맹세]: 이번 차례가 끝날 때까지 잡기·함정 사출을 막는다 (막아도 사라지지 않는다).
var turn_guard: bool = false
## 괴상한 멜론 (v1.1): 함정을 먹고 커진 단계 (0~MELON_MAX). 최대면 모든 함정 면역 + 스친 적 처치. 출발선으로 가면 0으로.
var melon_size: int = 0
## TRPG 기물의 레벨 (처치할 때마다 +1, 잡히면 1로 돌아간다).
var trpg_level: int = 1
const TRPG_MAX_LEVEL: int = 5
## 1.4.0 간식 세트 (V1_4 4.3 · 10.3 C1~C7).
## 미니 도넛 설탕 코팅: 잡기·함정·스피키를 한 번 막는다 (공격 카드는 못 막는다). 출발선에 있으면 다시 입은 채로 출격한다.
var sugar_coat: bool = false
## 미니 푸딩: 출격한 라운드 (0 = 아직 출격 전) · 각성했는가 (각성하면 사출돼도 유지).
var pudding_round: int = 0
var pudding_awake: bool = false
## 젤리 곰: 짝수 라운드 잡기 방어를 쓴 라운드 · 홀수 라운드 +2칸을 쓴 차례 (GameState.turn_serial).
var jelly_guard_round: int = -1
var jelly_leap_turn: int = -1
## 마카롱: 아군 밀어주기를 쓴 차례 (GameState.turn_serial, 차례당 1회).
var macaron_push_turn: int = -1
## 미니 장난감 (1.4.0 M5): 피젯 스피너 이번 차례 굴림 이동 수 · 풀 스핀 예약(차례 번호) · 풀 스핀 카드 예약 · 탱탱볼 바운스(이동 번호) · 레고 따라오기 라운드·횟수
var spinner_turn: int = -1
var spinner_moves: int = 0
var full_spin_turn: int = -1
var spin_card_turn: int = -1
var lego_round: int = -1
var lego_follows: int = 0
## 1.5.0 M3 문방구·캠핑 (HANDOFF-101): 지우개·딱지가 패시브를 쓴 라운드 · 캠프파이어 불씨 수와 차례 시작 칸 · 도토리 저장 여부.
var eraser_round: int = -1
var ddakji_round: int = -1
var embers: int = 0
var ember_from: int = -1
var acorn: bool = false
## 이 말의 다음 이동에서 깎이는 칸 수 (압정 [종이 고정] 3 · 사냥 부메랑 스치기 1, 어떤 말이든 걸린다. 겹치면 큰 쪽).
var move_penalty: int = 0
const MELON_MAX: int = 3


## 이 말의 세부 기물 (호기에서 정해지며, 승진한 체스 퀸은 5번째 호기다).
func sub_type() -> GameEnums.PawnSubType:
	return PawnCatalog.sub_type_of(kind, unit_no)


## 체스 룩·장기 차의 고유 능력: 코너를 꺾지 않는 직진이면 +2칸.
func gets_straight_bonus() -> bool:
	var sub: GameEnums.PawnSubType = sub_type()
	return sub == GameEnums.PawnSubType.CHESS_ROOK or sub == GameEnums.PawnSubType.JANGGI_CHA


## 함정에 걸리지 않는 기물: 지뢰찾기 공병(항상), 스타 카트(이동 중 항상).
func is_trap_immune() -> bool:
	var sub: GameEnums.PawnSubType = sub_type()
	return sub == GameEnums.PawnSubType.MINESWEEPER_FLAG or sub == GameEnums.PawnSubType.KART_STAR or is_giant_melon()


## 괴상한 멜론이 다 자랐는가 (3단계: 함정 면역 + 지나가며 적 처치).
func is_giant_melon() -> bool:
	return sub_type() == GameEnums.PawnSubType.ODD_MELON and melon_size >= MELON_MAX


## TRPG 기물인가 (공통 패시브: 처치하면 레벨 업).
func is_trpg() -> bool:
	return kind == GameEnums.PawnKind.TRPG


## 처치 직후 곧바로 더 가는 칸수: 새 레벨마다 +1칸, 최대 +3칸.
func trpg_charge_steps() -> int:
	return mini(mini(trpg_level + 1, TRPG_MAX_LEVEL), 3) if is_trpg() else 0


## 체스 나이트(와 퀸)의 고유 능력: 중간 칸의 설치물(함정·호텔)을 무시하고 도착 칸만 판정한다 (나이트 점프).
func jumps_over_attachments() -> bool:
	return sub_type() == GameEnums.PawnSubType.CHESS_QUEEN


## 기본 말이 세트의 다음 호기로 영구 진화한다.
func evolve(new_kind: GameEnums.PawnKind, new_unit_no: int) -> void:
	kind = new_kind
	unit_no = new_unit_no
	shield = sub_type() == GameEnums.PawnSubType.BADUK_WHITE
	shield_broken_hit = false
	melon_size = 0
	trpg_level = 1
	sugar_coat = sub_type() == GameEnums.PawnSubType.SNACK_DONUT
	pudding_round = 0
	pudding_awake = false
	jelly_guard_round = -1
	jelly_leap_turn = -1
	macaron_push_turn = -1
	spinner_turn = -1
	spinner_moves = 0
	full_spin_turn = -1
	spin_card_turn = -1
	lego_round = -1
	lego_follows = 0
	eraser_round = -1
	ddakji_round = -1
	embers = 0
	ember_from = -1
	acorn = false


func display_label() -> String:
	return PawnCatalog.name_of_pawn(kind, unit_no, promoted)


## 보드·카드에 보이는 한 글자 라벨 (나리 승급한 쇼기 기물은 승급 글자).
func letter() -> String:
	return PawnCatalog.letter_of_pawn(kind, unit_no, promoted)


## 쇼기 기물 하나가 나리 승급했는가 (승급 이동 보너스 판정용).
func is_promoted_shogi() -> bool:
	return promoted and kind == GameEnums.PawnKind.SHOGI


func is_on_board() -> bool:
	return not is_finished


## 지금 완주 처리가 가능한가: 출발선에서 후퇴한 말은 역주행 상태가 아닌 한 0번을 한 번 더 지나가야 한다.
func can_finish(state: GameState) -> bool:
	return not retreated_run or (state != null and state.reverse_move_rounds_left > 0)


## 직접 선택해 움직일 수 있는 말인가 (업혀 있는 말은 업은 말만 움직인다).
func is_selectable() -> bool:
	return not is_finished and carrier == null and not blocked_this_turn


## 업기 (2026-10, 모든 기물): 내 말이 아군 말이 선 칸에 도착하면 합류할지 고르고, 합류하면 윷놀이처럼 하나로 합쳐 함께 움직인다.
func can_stack_with(other: PlayerPawn) -> bool:
	if other == self or other.is_finished or is_finished:
		return false
	return other.owner_id == owner_id


## 나(업은 말)와 내가 업은 모든 말.
func stack_members() -> Array[PlayerPawn]:
	var members: Array[PlayerPawn] = [self]
	members.append_array(carried)
	return members


func reset_to_start() -> void:
	reset_position()
	melon_size = 0  # 잡힌 멜론은 다시 작은 멜론으로
	trpg_level = 1
	has_left_start = false
	retreated_run = false
	is_imprisoned = false
	restrained_turns = 0
	blocked_this_turn = false
	carrier = null
	embers = 0  # 캠프파이어: 사출되면 불씨가 꺼진다
	ember_from = -1
	acorn = false
	move_penalty = 0
	sugar_coat = sub_type() == GameEnums.PawnSubType.SNACK_DONUT  # 도넛: 출발선에서 다시 코팅을 입고 출격한다 (C3)
	if not pudding_awake:
		pudding_round = 0  # 푸딩: 각성 전에 사출되면 숙성이 처음부터 (C5)
	carried.clear()
