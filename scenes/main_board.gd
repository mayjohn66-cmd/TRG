# File: res://scenes/main_board.gd
# Class: class_name MainBoard
# Role: 로컬 핫시트 플레이 화면. 32칸 사각 보드·4인 말·중앙 법전·손패·증강 드래프트·타일 선택 모드·결과창을 기본 도형으로 그리고, TurnManager의 시그널만 구독하며 act()로만 행동을 보낸다
class_name MainBoard
extends Control

const MATCH_BACKGROUND_SCRIPT: Script = preload("res://scenes/match_background.gd")
const ROLL_BUTTON_SKIN:Script=preload("res://scenes/roll_button_skin.gd")
const COMMON_SHOCKWAVE: Texture2D = preload("res://assets/fx/common/shockwave_v01.png")
const COMMON_FLECK: Texture2D = preload("res://assets/fx/common/spark_fleck_v01.png")
const PAWN_SILHOUETTE: Shader = preload("res://assets/fx/common/pawn_silhouette.gdshader")
const AGITATION_MARK = preload("res://scenes/agitation_mark.gd")

const PLAYER_IDS: Array[int] = [1, 2, 3, 4]
const PLAYER_COLORS: Dictionary = {
	1: Color("e5484d"),
	2: Color("3e8bff"),
	3: Color("30a46c"),
	4: Color("f5b700"),
}
## 보드판(큼직하게): 받침 판 584x584 안에 520x520 타일 영역. 모바일 가로 화면에서도 보드가 화면 높이의 대부분을 차지한다.
const PLATE_POS: Vector2 = Vector2(391, 68)
const PLATE_SIZE: Vector2 = Vector2(584, 584)
const BOARD_ORIGIN: Vector2 = Vector2(423, 75)
const BOARD_SIZE: float = 520.0
## 보드 시점. TOP: 완전 탑뷰, TILT: 테이블에 앉아 비스듬히 내려다보는 기울인 탑뷰(세로 압축 + 위쪽이 멀어 보이는 원근 + 서 있는 말과 그림자).
## 보드는 한 변 BoardSpec.side칸의 정사각 트랙을 45도 돌려 마름모로 세운다 (0번 출발선이 아래 꼭짓점, 반시계로 오른쪽 -> 위 -> 왼쪽 꼭짓점).
const TOOL_CARD_CENTER_Y: float = 384.0  ## 판정 도구 카드의 세로 중심 (우측 중앙)
## 판정 도구 카드가 머무는 세로 안전 구역 (HANDOFF-098): 우상단 프로필 아래 8px ~ 접힌 손패 위 8px. 터치는 손패 누르는 영역이 40px 위까지라 더 짧다.
const TOOL_CARD_TOP: float = 172.0
const TOOL_CARD_BOTTOM: float = 656.0
const TOOL_CARD_BOTTOM_TOUCH: float = 616.0
const DIAMOND_KX: float = 520.0        ## 회전한 평면 좌표 1.0당 가로 픽셀
const DIAMOND_KY: float = 330.0        ## 회전한 평면 좌표 1.0당 세로 픽셀 (눌러서 마름모 비율을 만든다)
enum ViewMode { TOP, TILT }
const TILT_SQUASH: float = 0.90        ## 검토된 시안 v0.9: 과도한 세로 압축 완화
const TILT_FAR_SCALE: float = 0.90
const TILT_TILE_SQUASH: float = 0.90
const TILT_PAWN_LIFT: float = 2.0      ## 토큰 받침대의 접지 보정(px)
const TILT_MARGIN: float = 0.11        ## 보드 받침이 타일 바깥으로 나오는 정도(정규화 좌표)
const TILT_ZOOM: float = 1.05          ## 세로를 눌러 남는 공간만큼 보드를 키운다
const TILE_SIZE: float = 48.0
const PAWN_RADIUS: float = 10.0
const STEP_DELAY: float = 0.22
## 엔진이 한 칸 걸을 때마다 기다리는 시간 (연출 속도 배율을 곱하지 않는다). 장거리면 TurnManager.MOVE_TIME_CAP이 칸당 시간을 더 줄인다.
## 2026-10-26: "타다다닥"이 아니라 "탁 탁 탁"으로 한 칸씩 세며 보이게 0.12 -> 0.28초 (점프 0.2초 + 착지 쉼).
const MOVE_STEP_SECONDS: float = 0.28
## 굴림 결과 칸수 배지가 뜬 뒤 말이 출발하기까지의 틈 (예전 0.3초 x 연출 속도 1.7 + 잠금 0.5초 -> 0.12초, 배지는 이동과 함께 떠 있다).
const ROLL_SUMMARY_LEAD: float = 0.4  ## 2026-10 여운 패치: 0.12 -> 0.25 ("N칸 전진!"을 읽을 틈)
## 리벤지 부스터 배너가 뜬 뒤 말이 날아가기까지의 틈.
const REVENGE_LAUNCH_LEAD: float = 0.4
## 리벤지 부스터 착지 뒤 눈금 이동 전에 쉬는 시간(초): [눈금 N칸] 배지를 읽고 나서 걷기 시작한다.
const REVENGE_REST: float = 0.6
## 카드·함정·필살기 발동 카드(뒤이어 효과가 이어지는 [문] 알림)의 최대 길이(초, 연출 속도 배율 전).
const GATE_MAX_SECONDS: float = 1.1  ## 2026-10 여운 패치: 0.8 -> 1.1
## 한 칸 점프: 걸리는 시간(초)과 솟구치는 높이(px). 도착 직후 납작하게 찌그러졌다가 탱글하게 돌아온다.
const ONE_CLICK_POWER: float = 0.75  ## 원클릭 굴림의 연출 세기 (파워 게이지를 없앴다)
const NPC_ANNOUNCE_BODY: String = "사료스탕스는 정방향, 와구와구 유령은 역방향으로 1~3칸 이동 · 적을 잡으면 퇴장"
const NPC_TIP_ROBBER: String = "라운드가 끝날 때마다 정방향으로 1~3칸 이동 · 적 말을 만나면 출발선으로 날리고 퇴장"
const NPC_TIP_GHOST: String = "라운드가 끝날 때마다 역방향으로 1~3칸 이동 · 적 말을 만나면 출발선으로 날리고 퇴장"
const HOP_SECONDS: float = 0.20
## 한 칸 점프 뒤 다음 점프까지 착지해 멈춰 있는 틈 (칸 시간의 이 비율, 상한 HOP_REST_MAX초).
const HOP_REST_RATIO: float = 0.3
const HOP_REST_MAX: float = 0.09
const HOP_HEIGHT: float = 20.0
const SLAM_HEIGHT: float = 45.0
const CELL_OFFSETS: Array[Vector2] = [Vector2(-11, -8), Vector2(11, -8), Vector2(-11, 8), Vector2(11, 8)]
const CARD_SIZE: Vector2 = Vector2(80, 110)
const PROFILE_SIZE: Vector2 = Vector2(230, 112)
## 현재 턴이 아닌 프로필은 이 색으로 가라앉고, 현재 턴 프로필은 환하게 밝아진다 (스포트라이트).
const PROFILE_DIM: Color = Color(1, 1, 1, 1)  # HUD-01: 비활성 턴에도 닉네임·말 명도를 떨어뜨리지 않는다 (테두리 강조만 낮춘다)
const PROFILE_RANKED: Color = Color(1, 1, 1, 1)
const PROFILE_LIT: Color = Color(1.1, 1.1, 1.1, 1.0)
const PROFILE_TURN_SCALE: float = 1.05  ## 차례인 사람의 프로필 크기 배율
const PAWN_SLOT_SIZE: float = 38.0
## 좌석 앵커(네 모서리): me=나(우하단, 크게) / right=다음 순서(우상단) / top=맞은편(좌하단) / left=이전 순서(좌상단).
const SEAT_ME: StringName = &"me"
const SEAT_RIGHT: StringName = &"right"
const SEAT_TOP: StringName = &"top"
const SEAT_LEFT: StringName = &"left"
const SEAT_POSITIONS: Dictionary = {
	&"me": Vector2(1000, 598),
	&"right": Vector2(1124, 52),
	&"top": Vector2(12, 644),
	&"left": Vector2(12, 52),
}
## 내 프로필은 다른 사람보다 크다: 큰 아바타 + 기물 4칸 한 줄 + 칸마다 필살기 버튼.
const ME_PROFILE_SIZE: Vector2 = Vector2(340, 164)
const ME_SLOT_SIZE: float = 48.0
const AVATAR_SIZE: Vector2 = Vector2(78, 78)  # HUD-01: 머리띠 아래 줄(말 칸 2x2 높이)에 맞춘다
const ME_AVATAR_SIZE: Vector2 = Vector2(118, 118)
## 카드 독 안에서 카드가 놓이는 기준 y (호버 시 15px 솟아오른다).
const DOCK_CARD_Y: float = 6.0
## 손패 카드는 한 장 전체 일러스트(140x196)가 따로 있고, 화면 아래로 반쯤 가려진 채 부채꼴로 펼쳐진다. 호버하면 전체가 올라와 보인다.
const HAND_CARD_SIZE: Vector2 = Vector2(140, 196)
## 알림용 카드(이름·그림만) 높이: 손패 카드에서 효과 칸 위까지 (CardSkin: 효과 칸은 138px부터).
const CARD_ART_ONLY_HEIGHT: float = 140.0
const HAND_FAN_DEGREES: float = 5.0
## 접힌 손패: 우측 하단에 작은 카드(풀 카드의 50%)를 일렬로 겹쳐 놓는다. 누르면 부채꼴로 펼쳐진다.
const HAND_MINI_SCALE: float = 0.5
const HAND_MINI_SIZE: Vector2 = Vector2(70, 98)
## UX-10 (HANDOFF-096): 리볼버·해적·악어·탄산의 [멈추고 이동 확정]이 놓이는 한 자리. 소품·상태 알약 아래, 기물 독(y 606, 터치 575) 위.
const STOP_SPOT: Rect2 = Rect2(573, 516, 220, 48)
const HAND_STACK_POS: Vector2 = Vector2(1000, 664)
const HAND_STACK_SIZE: Vector2 = Vector2(352, 100)
## 터치 화면(모바일): 접힌 손패의 누르는 영역을 위로 넓히고, 기물 독을 키운다 (캔버스가 폰 화면에 맞게 줄어들어 손가락으로 누르기 쉽게).
const HAND_STACK_TOUCH_PAD: float = 40.0
const PAWN_BAR_TOUCH_SCALE: float = 1.2
## 피해 되돌리기 팝업이 자동으로 넘어가기까지의 시간(초).
const REACTION_SECONDS: float = 6.0
## 행동 사이의 호흡(초): 이동이 끝난 뒤 멈춤 / [P2 차례] 알림 길이.
## 증강 선택지 앞에 뜨는 [증강 선택!] 도장 알림의 길이(초, 1배속 기준).
const DRAFT_STAMP_SECONDS: float = 1.2
const DRAFT_OPEN_BEAT: float = 0.45  ## 증강 창이 열리기 전 여운 (0.12 -> 0.3)
const BEAT_AFTER_MOVE: float = 0.45  ## 2026-11 납득 보강 0.3 -> 0.45. 이동 뒤 여운 (0.8 -> 0.12 -> 0.3 -> 0.5 -> 2026-10-27 플레이 시간 단축 0.3: 도착 결과를 잠깐 보여 준 뒤 다음 턴·증강 창으로)
## 차례 배너는 짧게 막는다: 누구 차례인지 보여 준 뒤에야 카드 선언·굴리기가 열린다 (봇도 배너가 끝난 뒤 움직인다).
const TURN_BANNER_SECONDS: float = 0.85
## 터보 AI 턴: AI 차례의 연출 시간 배율 (보통 속도 대비 50% 단축, 2026-10 여운 패치 전에는 65%). 사람 말을 잡거나 특수 승리·법전이 움직인 턴은 보통 속도로 보여 준다.
const TURBO_PACE_SCALE: float = 0.75  ## 2026-11 납득 보강: 0.5 -> 0.75 ("뭘 본 거지?" 제보). 이전: 2026-10-26: 0.5(2배속) -> 0.8, 2026-10-27: 평균 플레이 10분 목표로 다시 0.5 (라운드당 -27%, 6.99)
## AI 차례 배너는 더 짧게 (사람 차례 배너는 그대로).
const TURBO_TURN_BANNER_SECONDS: float = 0.45
## 연출 여운: 화면에 무언가를 보여 준 연출 단계(움직임·컷인·배너·여운이 있던 단계)가 끝난 뒤 다음 단계로 넘어가기 전에 결과를 보여 주는 시간(초).
## 기록 줄처럼 그 자리에서 끝나는 단계에는 붙지 않는다. AI 터보 턴에는 절반.
const STEP_LINGER_SECONDS: float = 0.5  ## 2026-11 납득 보강 0.35 -> 0.5. 2026-10-26: 0.35 -> 0.55, 2026-10-27: 플레이 시간 단축으로 다시 0.35 (연출 단계 사이 인터벌)
## 이보다 오래 걸린 단계를 '보여 준 단계'로 본다 (밀리초).
const STEP_LINGER_MIN_MSEC: int = 60
## 처치 확정 대기의 최대 시간(초): 방어 결정이 이보다 오래 걸리면(연결 끊김 등) 연출을 계속한다.
const COUNTER_GATE_LIMIT: float = 30.0
## 상대를 해치는 공격 카드: 카드를 공개하기 전에 [공격 카드 발동!] 경보를 먼저 띄운다.
const ATTACK_CARDS: Array[StringName] = [&"ACT_02", &"ACT_03", &"ACT_07", &"ACT_08", &"ACT_09", &"ACT_09A", &"ACT_09B", &"ACT_09C", &"ACT_09D", &"ACT_09E", &"ACT_09F", &"ACT_09G", &"ACT_10", &"ACT_21", &"ACT_23", &"ACT_31", &"ACT_36", &"ACT_29", &"ACT_34"]  # 1.4.0 서버 롤백 / 1.3.1: 이의 있음·밴·스킵은 너프 발동으로
const ATTACK_TAG: String = "공격"
const HAND_RAISED_Y: float = -92.0
## 우측 하단 기물 독에서 기물 슬롯이 놓이는 기준 y (필살기 버튼 줄 아래).
const SLOT_BASE_Y: float = 50.0
const AUGMENT_CARD_SIZE: Vector2 = Vector2(260, 390)
## 도감용 낮은 증강 카드 높이 (390의 72%: 아래 빈 공간 없이 그림·제목·조건만).
const AUGMENT_COMPACT_HEIGHT: float = 280.0
const AUGMENT_HOVER_SCALE: float = 1.06
## 증강 카드를 고른 뒤 다음 단계로 넘어가기 전에 선택 연출을 보여 주는 시간(초).
const AUGMENT_PICK_SECONDS: float = 0.4  # 2026-11 온보딩 개선: 0.9 -> 0.4 (선택 완료 연출을 절반 이하로, 조작 템포가 끊기지 않게)
const SLOT_SIZE: Vector2 = Vector2(76, 88)
## 슬링샷 조준: 이 거리(px)만큼 당기면 파워 100%.
## 호버 툴팁이 뜨기까지 커서를 가만히 대고 있어야 하는 시간(초).
const TIP_DELAY: float = 0.35
const COLOR_BG: Color = Color("0d1018")
const COLOR_PANEL: Color = Color("1a2030")
const COLOR_PANEL_EDGE: Color = Color("39435c")
const COLOR_GOLD: Color = Color("ffd43b")
## 카드 배경색은 카드의 속성(카테고리)을 알려 준다: 발동 주황 / 함정 보라 / 소환 청록.
const CARD_BG_COLORS: Dictionary = CardSkin.FILLS
const CARD_CATEGORY_NAMES: Dictionary = {
	GameEnums.CardCategory.INSTANT: "발동",  # 1.3.1: 즉발 -> 발동 (모든 카드가 굴리기 전에 쓰므로 "즉시"는 뺐다)
	GameEnums.CardCategory.TRAP: "함정",
	GameEnums.CardCategory.SUMMON: "소환",
	GameEnums.CardCategory.COUNTER: "방어",
}
## 카드 모서리 분류 이름 (방어 카드도 [방어]: 잡기·공격·함정 분류는 설명 머리표 [잡기 방어] 등에 적는다).
static func category_label(card: BaseCard) -> String:
	return str(CARD_CATEGORY_NAMES[card.category])


## 발동 카드의 세부 종류 (카드 설명 머리표 [공격 발동]·[버프 발동]·[너프 발동]·[기타 발동]과 같다, 1.3.1).
## 공격 발동 = 공격 경보가 뜨고 공격 방어로 막을 수 있는 카드(ATTACK_CARDS) / 버프 = 나를 돕는다 / 너프 = 상대를 약하게 하지만 공격은 아니다 / 기타 = 모두에게 걸리거나 상태를 푼다.
const ACTIVATE_KINDS: Dictionary = {
	&"ACT_04": "버프 발동", &"ACT_11": "버프 발동", &"ACT_12": "버프 발동", &"ACT_13": "버프 발동", &"ACT_17": "버프 발동",
	&"ACT_19": "버프 발동", &"ACT_22": "버프 발동", &"ACT_24": "버프 발동", &"ACT_26": "버프 발동", &"ACT_32": "버프 발동",
	&"ACT_30": "너프 발동",  # 1.5.0 트릭: 너프지만 공격 방어·만능 방어로 막을 수 있다
	&"ACT_18": "너프 발동", &"ACT_20": "너프 발동", &"ACT_06": "너프 발동", &"ACT_14": "너프 발동", &"ACT_15": "너프 발동",
	&"ACT_16": "기타 발동", &"ACT_25": "기타 발동", &"ACT_28": "기타 발동",
}


static func activate_kind(card_id: StringName) -> String:
	return "공격 발동" if ATTACK_CARDS.has(card_id) else str(ACTIVATE_KINDS.get(card_id, "기타 발동"))


## 작은 손패 카드에 보여 주는 1줄 핵심 요약 (15자 이내). 자세한 규칙은 클릭해서 확대할 때 CARD_SUMMARIES로 본다.
const CARD_SHORT: Dictionary = {
	&"CNT_01": "되감고 턴 종료",
	&"CNT_02": "공격해 온 적 말 사출",
	&"CNT_03": "공격 카드 반사",
	&"CNT_04": "공격 카드 1회 회피",
	&"CNT_08": "잡기 1회 회피",
	&"CNT_09": "잡기 막고 카드 1장",
	&"CNT_10": "공격 막고 카드 1장",
	&"CNT_11": "공격 막고 그 카드 획득",
	&"CNT_16": "그대로 맞고 카드 3장",
	&"ACT_24": "이번 +9 · 3턴 -3",
	&"ACT_25": "밴·스킵·해킹 해제",
	&"ACT_26": "공격 카드 1회 방어",
	&"TRP_10": "눈금 4+ 적 정지",
	&"TRP_C05": "지날 때마다 카드 소각",
	&"ACT_21": "펭귄 발사로 적 날리기",
	&"ACT_22": "내 말 박스로 1회 방어",
	&"ACT_23": "대상 한 턴 자동 진행",
	&"TRP_09": "밟은 모두 강제 정지",
	&"SUM_04": "가까운 적 쫓는 팽이",
	&"SUM_05": "3칸 질주·사출+카드",
	&"CNT_05": "함정 파괴 +3칸",
	&"CNT_06": "함정 무효+강탈",
	&"CNT_07": "함정 카드 획득",
	&"ACT_02": "적 선두 말 사출",
	&"ACT_03": "폭탄 패스 & +4칸",
	&"ACT_04": "이번 굴림 +4",
	&"ACT_06": "승리 기록 초기화",
	&"ACT_07": "한 변 설치물 파괴",
	&"ACT_08": "꼴찌 ↔ 선두 교환",
	&"ACT_09": "승자 +3칸·패자 사출",
	&"ACT_09A": "승자 +3칸·패자 사출",
	&"ACT_09B": "승자 +3칸·패자 사출",
	&"ACT_09C": "승자 +3칸·패자 사출",
	&"ACT_09D": "승자 +3칸·패자 사출",
	&"ACT_09E": "승자 +3칸·패자 사출",
	&"ACT_09F": "승자 +3칸·패자 사출",
	&"ACT_09G": "승자 +3칸·패자 사출",
	&"ACT_10": "앞 3칸 적 사출",
	&"ACT_11": "굴림 결과 지정",
	&"ACT_12": "한 턴 더",
	&"ACT_13": "반환점까지 순간이동",
	&"ACT_14": "2턴 카드·스킬 금지",
	&"ACT_15": "상대 턴 건너뛰기",
	&"ACT_18": "적 말 뒤로 1칸",
	&"ACT_19": "내 말 앞으로 1칸",
	&"ACT_20": "적 다음 눈금 -1",
	&"TRP_02": "눈금 4+ 적 사출",
	&"TRP_03": "반경 2칸 폭파",
	&"TRP_05": "반경 함정 연쇄",
	&"TRP_06": "미끄러짐+카드 강탈",
	&"TRP_07": "지나가면 정지",
	&"TRP_08": "꼴찌와 자리 교환",
	&"TRP_C01": "코너 감옥화",
	&"TRP_C02": "내 편 점프·적 사출",
	&"TRP_C03": "카드 상납 or 정지",
	&"TRP_C04": "주변 적 끌어오기",
	&"SUM_01": "정방향 질주 사출",
	&"SUM_02": "역방향 질주 사출",
	&"SUM_03": "빛 기둥 사출 질주",
}
## 카드 확대 보기에서 읽는 개조식 요약 (키워드 + 명사형 종결). cards_table.csv의 desc가 있으면 그것이 우선이다.
const CARD_SUMMARIES: Dictionary = {
	&"CNT_01": "[만능 방어] 공격을 무효화하고 이번 턴을 통째로 되감은 뒤 공격자의 턴 종료",
	&"CNT_02": "[잡기 방어] 잡기를 막고 공격해 온 적 말을 출발선으로 사출",
	&"CNT_03": "[공격 방어] 공격 카드를 막고 반사: 공격자 선두 말을 출발선으로 사출 (해킹은 그대로 반사)",
	&"CNT_04": "[공격 방어] 공격 카드 효과를 1회 회피 (잡기는 못 막음)",
	&"CNT_05": "[함정 방어] 걸린 함정을 파괴하고 내 말 +3칸 전진",
	&"CNT_06": "[함정 방어] 걸린 함정을 무효화·제거하고 설치자에게서 카드 1장 강탈",
	&"CNT_07": "[함정 방어] 걸린 함정을 발동시키지 않고 제거 · 그 함정 카드를 내 손패로 획득",
	&"CNT_08": "[잡기 방어] 잡기를 1회 회피하고 공격 말과 같은 칸에 함께 선다",
	&"CNT_09": "[잡기 방어] 잡기를 막고 카드 1장 획득",
	&"CNT_10": "[공격 방어] 공격 카드를 막고 카드 1장 획득",
	&"CNT_11": "[공격 방어] 공격 카드를 막고 상대가 쓴 그 카드를 내 손패로 획득",
	&"CNT_16": "[기타 방어] 공격·잡기·함정을 막지 않고 그대로 받는 대신 카드 3장 획득",
	&"ACT_24": "[버프 발동] 이번 굴림 +9칸 · 대신 다음 내 턴 3번 동안 첫 굴림 -3칸",
	&"ACT_25": "[기타 발동] 밴·스킵·해킹이 걸린 채 내 턴이 오면 모두 해제 (밴 중에도 사용 가능)",
	&"ACT_26": "[버프 발동] 내 말 하나에 수은 보호막 · 공격 카드로 출발선으로 사출되는 것을 1회 막음",
	&"TRP_10": "눈금 4+ 로 지나가는 적 말 그 칸에 강제 정지",
	&"TRP_C05": "[코너·3R·여러 번] 지나가는 적 말 주인의 카드 1장 소각 (덱 맨 밑으로)",
	&"ACT_21": "[공격 발동] 내 말 하나에서 펭귄을 발사 · 알까기처럼 날아가 부딪힌 적 말을 모두 출발선으로 사출",
	&"ACT_22": "[버프 발동] 내 말 하나에 택배 박스를 씌움 · 잡기·함정을 1회 막고 벗겨짐",
	&"ACT_23": "[공격 발동] 대상의 다음 한 턴이 자동 진행 (무작위 말 이동 · 카드·필살기 사용 불가)",
	&"TRP_09": "[3턴] 밟은 모든 말(내 말도) 그 칸에서 강제 정지 · 한 번 걸려도 사라지지 않음",
	&"SUM_04": "[상단 코너] 팽이 소환 · 라운드마다 가장 가까운 적 말 쪽으로 1칸 · 부딪힌 칸의 모든 말을 출발선으로 사출하고 소멸",
	&"SUM_05": "[상단 코너] 트럭 소환 · 라운드마다 정방향 3칸 질주 · 부딪힌 적 말을 출발선으로 사출하고 그 상대에게 카드 1장 · 2번 부딪히면 퇴장",
	&"ACT_02": "[공격 발동] 상대 선두 말을 출발선으로 장외 사출",
	&"ACT_29": "[공격 발동] 보드 위 모든 말을 앞 또는 뒤로 1칸 · 겹치면 내 말이 남고 상대 말은 출발선으로 사출",
	&"ACT_30": "[너프 발동] 상대 1명의 다음 턴 판정 도구를 무작위 다른 도구로 교체",
	&"ACT_34": "[공격 발동] 고른 코너 앞뒤 3칸의 모든 말을 그 코너로 소집 · 내 말(없으면 가장 가까웠던 말)만 남고 나머지는 사출",
	&"ACT_03": "[공격 발동] 다음 플레이어의 선두 말을 출발선으로 사출 + 내 선두 말 +4칸 전진",
	&"ACT_04": "[버프 발동] 이번 굴림 +4칸",
	&"ACT_06": "[너프 발동] 지정한 플레이어의 특수 승리 기록 1개를 0으로 초기화",
	&"ACT_07": "[공격 발동] 고른 한 변의 설치물 전부 붕괴",
	&"ACT_08": "[공격 발동] 내 꼴찌 말 ↔ 1등 적 선두 말 위치 교환",
	&"ACT_09": "[공격 발동] 적 1명과 7종 랜덤 미니게임 데스매치! 승자 말 +3칸, 패자 선두 말 사출",
	&"ACT_10": "[공격 발동] 내 선두 말 앞 3칸의 적 사출 + 설치물 파괴",
	&"ACT_11": "[버프 발동] 이번 굴림 결과를 1~6칸 중 직접 지정",
	&"ACT_12": "[버프 발동] 이번 턴이 끝나면 한 턴 더",
	&"ACT_13": "[버프 발동] 내 선두 말을 반환점까지의 빈 칸 중 고른 칸으로 순간이동",
	&"ACT_14": "[너프 발동] 상대 1명 2턴 동안 카드·필살기·방어 카드·재굴림 금지",
	&"ACT_15": "[너프 발동] 상대 1명의 다음 턴 건너뛰기",
	&"ACT_18": "[너프 발동] 적 말 1개를 뒤로 1칸 (도착 칸이 비어 있을 때)",
	&"ACT_19": "[버프 발동] 내 말 1개를 앞으로 1칸 (도착 칸이 비어 있을 때)",
	&"ACT_20": "[너프 발동] 적 1명의 다음 이동 눈금 -1 (최소 1칸)",
	&"TRP_02": "눈금 4+ 로 지나가는 적 말 출발선 사출",
	&"TRP_03": "밟으면 반경 2칸 내 모든 말(내 말 포함)을 출발선으로 사출",
	&"TRP_05": "밟은 말은 멈추고, 반경 2칸 안의 함정이 전부 연쇄 발동",
	&"TRP_06": "밟은 적 말 +3칸 미끄러져 전진 + 그 주인에게서 카드 1장 강탈",
	&"TRP_07": "지나가던 적 말을 그 칸에 강제 정지",
	&"TRP_08": "밟은 적 말 ↔ 보드 꼴찌 말 위치 교환",
	&"TRP_C01": "[코너·3R·1회] 멈춘 적 말 감금",
	&"TRP_C02": "[코너·3R·1회] 내 말 +5칸 점프 / 적 말 출발선 사출",
	&"TRP_C03": "[코너·3R·1회] 지나가는 상대에게서 카드 1장 강탈, 없으면 그 적 말을 강제 정지",
	&"TRP_C04": "[코너·3R·1회] 밟은 적 정지 + 코너 2칸 안의 적 말 끌어오기",
	&"SUM_01": "[상단 코너] 소환 · 라운드마다 정방향 1~3칸 · 적을 잡으면 처치하고 퇴장",
	&"SUM_02": "[상단 코너] 소환 · 라운드마다 역방향 1~3칸 · 적을 잡으면 처치하고 퇴장",
	&"SUM_03": "[상단 코너] 빛 기둥 소환 · 라운드마다 무작위 방향 3~5칸 · 지나는 칸의 말·함정 전부 소각 · 3라운드 뒤 소멸",
}


## 카드 확대 요약: cards_table.csv의 desc({p1}·{p2}는 param 값으로 바뀜), 비어 있으면 위 CARD_SUMMARIES 기본 문구.
static func card_summary(card_id: StringName) -> String:
	var text: String = GameData.text("cards", card_id, "desc", str(CARD_SUMMARIES.get(card_id, "")))
	return text.replace("{p1}", str(GameData.param("cards", card_id, 1, 0))).replace("{p2}", str(GameData.param("cards", card_id, 2, 0)))


## 비어 있는 법전 슬롯에 그리는 어두운 점선 테두리.
class DashedBorder extends Control:
	var line_color: Color = Color("4a5368")

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var area := Rect2(Vector2(3, 3), size - Vector2(6, 6))
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
		for index: int in 4:
			draw_dashed_line(corners[index], corners[(index + 1) % 4], line_color, 2.0, 6.0)


## 페이즈 이름의 화면 문구 키 (content_trickcal/data/ui_strings.csv, tr_ui로 꺼낸다).
const PHASE_KEYS: Dictionary = {
	TurnManager.State.PHASE_ROUND_START: "phase.round_start",
	TurnManager.State.PHASE_TURN_BEGIN: "phase.turn_begin",
	TurnManager.State.PHASE_ROLL_WAIT: "phase.roll_wait",
	TurnManager.State.PHASE_INTERRUPT_ROLL: "phase.interrupt",
	TurnManager.State.PHASE_SELECT_PAWN: "phase.select_pawn",
	TurnManager.State.PHASE_MOVING_STEP: "phase.moving",
	TurnManager.State.PHASE_RESOLUTION: "phase.resolution",
	TurnManager.State.PHASE_NEUTRAL_NPC: "phase.npc",
}
const YUT_NAMES: Dictionary = {0: "낙", 1: "도", 2: "개", 3: "걸", 4: "윷", 5: "모"}
const HAND_NAMES: Dictionary = {
	&"high_card": "노페어", &"one_pair": "원페어", &"two_pair": "투페어", &"three_kind": "트리플",
	&"straight": "스트레이트", &"flush": "플러시", &"full_house": "풀하우스", &"four_kind": "포카드",
	&"straight_flush": "스트레이트 플러시",
}
const SLOT_SYMBOLS: Array[String] = ["체리", "레몬", "종", "BAR", "다이아", "7"]
const REJECT_REASONS: Dictionary = {
	&"wrong_phase": "지금은 할 수 없는 행동입니다",
	&"not_playable_now": "지금 단계에서는 쓸 수 없는 카드입니다",
	&"not_your_turn": "내 턴이 아닙니다",
	&"card_not_in_hand": "손패에 없는 카드입니다",
	&"invalid_target": "대상이 올바르지 않거나 조건을 만족하지 않습니다",
	&"invalid_pawn": "선택할 수 없는 말입니다",
	&"invalid_index": "올바르지 않은 선택입니다",
	&"nothing_to_cash_out": "확정할 누적치가 없습니다",
	&"game_over": "게임이 끝났습니다",
	&"ambiguous_pair": "교환할 체스 기물 두 개를 골라야 합니다",
	&"reroll_used": "이미 리롤한 카드입니다",
	&"card_limit": "카드는 굴리기 전에 턴당 1장만 쓸 수 있습니다",
	&"no_candidate": "바꿀 수 있는 다른 증강이 없습니다",
}
## 법전(교칙 제정)은 가장 드문 증강이라 크리스탈 청록 + 무지개빛 후광(HOLO), 초증강은 보라 네온 + 황금 테두리(PRISMA)로 구분한다.
## 13px 이하 작은 글자에 쓰는 또렷한 고딕 (ONE Mobile POP은 작게 쓰면 획이 뭉개져 흐릿하고 찌그러져 보인다).
const SMALL_FONT: Font = preload("res://assets/fonts/game_small_font.tres")
const SMALL_TEXT_MAX: int = 13
const PAWN_SKILL_COLOR: Color = Color("ffc078")
const LAW_COLOR: Color = Color("66e3f5")
const SUPER_COLOR: Color = Color("cc5de8")
const HOLO_GLOW: Array[Color] = [Color(0.4, 0.89, 0.96, 0.9), Color(0.93, 0.45, 0.95, 0.9), Color(1.0, 0.85, 0.35, 0.9)]

## 이 화면을 보는 플레이어. 이 플레이어의 프로필·기물 독이 우측 하단에 놓인다 (멀티플레이에서 P2~P4로 접속해도 본인이 우측 하단).
var local_player_id: int = 1
## 이 판에 참여하는 좌석 (컴퓨터 대전/핫시트는 4명 전부, 온라인 대전은 로비에서 정한 2~4명).
var _player_ids: Array[int] = PLAYER_IDS.duplicate()
## 플레이어 -> 앉은 자리 앵커 (SEAT_*). 참가 인원과 내 자리로 정해진다.
var _seat_anchor: Dictionary = {}
## 온라인 대전(락스텝) 동기화. 온라인이 아니면 null.
var net: NetGame = null
## 이번 AI 턴에 사람 말 처치·특수 승리·법전 변화가 있었다: 이 턴의 연출은 보통 속도로 (주목 구간).
var _spotlight_turn: bool = false
## 행동 처리 묶음 안에서 화면 갱신 요청이 있었다 / 묶음 깊이 (_refresh_all 묶음).
var _refresh_queued: bool = false
var _refresh_batch: int = 0
## 화면 전체 갱신을 실제로 그린 횟수 (테스트용).
var refresh_count: int = 0
var _game_seed: int = 0
var _net_lost_overlay: Control = null
var _net_status_label: Label = null
var _silent_seats: Dictionary = {}
var manager: TurnManager = null
var state: GameState = null

var _board_layer: Control = null
var _pawn_layer: Node2D = null
## 1.01 특수 승리 시각 피드백 (구슬·카운트 배너·타겟 마커·사이렌).
var _law_fx: LawFeedback = null
## 법전 졸업 컷신에 쓰는 원인 칸: "플레이어:법전ID" -> 마지막으로 기록이 오른 칸들.
var _law_cause_tiles: Dictionary = {}
## 특수 승리 판정 순간의 진행도·원인 칸 (졸업하면 말이 철수하고 법전이 지워지므로 미리 잡아 둔다): 플레이어 -> {value, tiles}
var _law_win_detail: Dictionary = {}
var _tile_views: Dictionary = {}
var _highlights: Dictionary = {}
var _pick_marks: Dictionary = {}
var _tile_marks: Dictionary = {}
## 함정 카드를 보여 주는 동안은 발판을 보라색으로 칠하지 않는다 (카드 알림이 끝난 뒤에 나타난다).
var _trap_pending: Dictionary = {}
var _trap_tiles: Array[int] = []
var _trap_clock: float = 0.0
## 중립 NPC 습격 예고: 타일 번호 -> {"level": 1(NPC가 지나는 길)/2(말이 서 있으면 잡히는 위험 타일), "dir": 화면 방향}.
var _npc_danger: Dictionary = {}
var _danger_clock: float = 0.0
var _danger_label: Label = null
var _hover_danger_tile: int = -1
var _pawn_views: Dictionary = {}
var _npc_views: Dictionary = {}
var _beam_victims:Dictionary={}
var _beam_trap_hold:Dictionary={}
var _flash_law_ids: Dictionary = {}

var _toast_label: Label = null
## 사건 자막 (2026-11 납득 보강): 연출이 지나가도 최근 사건 두 줄을 위쪽 가운데에 크게 남긴다.
var _caption: EventCaption = null
## 중요한 사건 줄이 나온 뒤 다음 연출 전에 읽을 틈(초, 배율 전).
const IMPORTANT_BEAT_SECONDS: float = 0.45
## 사건 자막에서 강조(금테 + 읽을 틈)하는 사건의 낱말.
## 사건 자막(화면 위쪽)에 올릴 만한 큰 사건의 낱말. 나머지 줄은 액션 로그에만 남는다 (2026-11: 위쪽이 지저분하다는 제보).
const CAPTION_WORDS: Array[String] = ["처치", "사출", "법전", "확정", "포위망", "결투", "게임 종료"]
const IMPORTANT_WORDS: Array[String] = ["처치", "사출", "밟음", "방어", "발동", "사용!", "필살기", "법전", "확정", "포위망", "결투", "과열", "되감", "게임 종료", "연대책임"]
var _phase_label: Label = null
## 화면 위쪽 가운데 [증강 타임라인]: 증강이 나오는 라운드(1·4·7…)를 미리 보여 준다 (2026-11 제보 "증강이 언제 나오는지 알려주면 좋겠음").
var _augment_timeline: AugmentTimeline = null
var _phase_badge: PhaseBadge = null  ## HANDOFF-087 상단 매치 단계 배지 (320, 12)
var _hero_pending: Dictionary = {}  ## HANDOFF-092 연출 중인 굴림 (결과 글자가 뜨는 순간 카운터를 띄운다)
var _hero_roll_serial: int = 0
var _hero_counter: HeroStepCounter = null  ## HANDOFF-091 누적·다단계 도구 대형 칸수 카운터 (876, 124)
var _phase_open_announced: bool = false  ## 4R 개전! 배너는 판마다 한 번
var _queue_label: Label = null
var _pick_banner: Label = null
var _pick_cancel: Button = null
var _tag_labels: Dictionary = {}
var _board_hover_pawn: int = -1
var _profiles: Dictionary = {}
var _law_slots: Array[PanelContainer] = []
var _law_labels: Array[Label] = []
var _law_descs: Array[Label] = []
var _law_badges: Array[PanelContainer] = []
var _law_badge_labels: Array[Label] = []
var _law_dashes: Array[Control] = []
## 법전 슬롯 오른쪽 위 [달성 임박!] 배지와 그 깜빡임 (누군가 1칸/1회 남았을 때).
var _law_near: Array[Label] = []
var _law_near_tweens: Array[Tween] = []
## 법전 슬롯 오른쪽의 내 달성도 배지 [ 4 / 6 킬 ] (실시간).
var _law_progress: Array[Label] = []
## 슬롯 배지 상태: 0 없음 / 1 누군가 달성 임박 / 2 내가 조건 충족 (이번 턴이 끝나면 졸업)
var _law_badge_state: Array[int] = []
## 법전 진행도 배지의 단위 (VictoryLaw 단위와 다르게 보여 줄 것만).
const LAW_PROGRESS_UNITS: Dictionary = {"LAW_01": "킬", "LAW_08": "킬", "LAW_05": "구역", "LAW_09": "종"}
## 결과 1쪽 좌상단에 찍는 법전별 팝아트 타이틀 (영문 두 줄, 모든 언어 공통).
const POPART_TITLES: Dictionary = {"LAW_09": "HURRICANE\nFORCE!!"}
## 방해령 삼총사 카드 확대 보기 하단의 작은 힌트.
const HAUNT_HINT: String = "(베루·사리·메죵을 모두 손패에 모으면 무언가 일어날지도...?)"
## 특수 승리 달성 하이라이트(법전 카드가 가운데로 날아와 도장이 찍힘)가 화면을 붙잡는 시간(초). 그 뒤에 순위 배너가 뜬다.
const LAW_ACHIEVED_SECONDS: float = 1.6
## 승리 장면 소리 간격: 순위 확정 배너(졸업 팡파르)를 보여 주는 시간과 그 뒤 쉼, 결과 창 시상대 팡파르 뒤 첫 순위 공개까지의 뜸.
const RANK_BANNER_SECONDS: float = 2.0
const RANK_BEAT_SECONDS: float = 1.8
const PODIUM_INTRO_SECONDS: float = 1.2
const RANK_ROW_SECONDS: float = 0.8
const FIRST_PLACE_DRUMROLL_SECONDS: float = 1.4
var _roll_button: Button = null
## 굴리기 버튼 아래의 필살기 안내 (쓸 수 있는 필살기가 있을 때만): [필살기명!] 버튼 + 한 줄 효과.
var _skill_hint: PanelContainer = null
var _skill_hint_key: String = ""
## 안내에 한 번에 보여 줄 필살기 수.
## 위쪽 [필살기·카드 사용 가능] 알림의 세로 위치 (사건 자막 두 줄 바로 아래, 위험 경고 위).
const READY_NOTICE_Y: float = 72.0
var _stop_button: Button = null
const GUN_FIRE_HEIGHT: float = 52.0
var _gun_row: VBoxContainer = null  ## 러시안 룰렛 전용 [발사]·[정지] 두 버튼 (위아래)
var _fire_button: Button = null
var _skip_button: Button = null
var _new_game_button: Button = null
var _hint_label: Label = null
var _pawn_bar: Panel = null
var _dock_agitation_mark: Node2D
var _pawn_buttons: Array[Button] = []
var _pawn_slot_parts: Array[Dictionary] = []
## 필살기 버튼: 내 프로필(큰 카드)의 칸 아래 버튼들. 수동 4인 모드에서는 기물 독의 버튼(_dock_skill_buttons)이 대신한다.
var _skill_buttons: Array[Button] = []
## 필살기 버튼 상태 (_skin_skill_button).
const SKILL_BUTTON_READY: int = 0
const SKILL_BUTTON_WAIT: int = 1
const SKILL_BUTTON_USED: int = 2
var _dock_skill_buttons: Array[Button] = []
var _tile_pick_skill_pawn: int = -1
var _aim_pawn: int = -1
var _aim_angle: float = 0.0
## 펭짱 8호(ACT_21): 알까기 조준을 카드 사용으로 마칠 때 쓰는 카드 ID와 사용자 (비어 있으면 흑돌 필살기 조준).
var _aim_card: StringName = &""
var _aim_card_player: int = -1
var _aim_power: float = 0.0
var _alkkagi: AlkkagiStage = null
var _train_stage: RunawayTrainStage
var _train_controlled: Dictionary = {}
## 템포 업 경고음 반복 횟수와 간격(초). 경고음 한 번이 약 0.53초라 0.6초 간격이면 소리가 겹치지 않고 이어진다.
const TEMPO_WARNING_REPEATS: int = 4
const TEMPO_WARNING_GAP: float = 0.6
var _train_trap_hold: Dictionary = {}
var _train_camera_weight := 0.0
var _alkkagi_camera := 0.0
var _alkkagi_camera_tween: Tween
var _alkkagi_saved_view := -1
var _alkkagi_controlled: Dictionary = {}
var _alkkagi_skip_primary_warp := false
var _alkkagi_actor_offset := Vector2.ZERO
var _tool_board: PanelContainer = null
var _tool_title: Label = null
var _tool_icon: PanelContainer = null
var _tool_icon_label: Label = null
var _tool_icon_art: TextureRect = null
var _tool_main: Label = null
var _tool_sub: Label = null
var _tool_rules: VBoxContainer = null
var _tool_note: Label = null
var _tool_scroll: ScrollContainer = null  ## 족보 본문(_tool_rules + _tool_note). 카드가 안전 구역보다 커질 때만 이 안에서 스크롤한다
var _tool_body: VBoxContainer = null
var _tool_toggle: Button = null
## 판정 도구 카드의 상세 족보를 펼쳤는가 (처음에는 한두 줄 요약만 보인다).
var _tool_expanded: bool = false
var _tool_rules_key: String = ""
var _tool_board_key: String = ""
var _status_strip: HBoxContainer = null
var _tip_panel: PanelContainer = null
var _tip_title: Label = null
var _tip_ability: Label = null
var _tip_skill: Label = null
var _tip_rule: ColorRect = null
var _tip_source: Variant = null
var _tip_provider: Callable = Callable()
var _tip_clock: float = 0.0
## 기물 설명은 클릭으로 연다(고정): 같은 기물을 다시 누르거나 다른 곳을 누르면 닫힌다. 고정된 설명은 커서를 따라가지 않는다.
var _tip_pinned: bool = false
var _tip_anchor: Vector2 = Vector2.ZERO
var _zoom_view: PanelContainer = null
var _pinball_ready_key: String = ""
## 손패 카드·접힌 손패를 마지막으로 만든 조건 (같으면 다시 만들지 않는다, 최적화 1.4.0).
var _hand_view_key: Array = []
var _hand_stack_key: Array = []
var _hold_card: PanelContainer = null  ## 포인터가 영역 안에 있어 올라온 채 유지 중인 손패 카드
var _zoom_key: String = ""
var _drag_press: Dictionary = {}
var _drag_active: bool = false
var _drag_ghost: PanelContainer = null
var _drop_zone: PanelContainer = null
var _drop_label: Label = null
var _dock: Control = null
## 손패는 평소 우측 하단에 작은 카드 일렬로 접혀 있고, 누르면 아래 _dock(부채꼴 큰 카드)이 펼쳐진다 (2026-11 배치 개편).
var _hand_stack: Control = null
var _hand_open: bool = false
var _augment_hand_hold := false
var _rift_exchange_targets: Dictionary = {}
var _hand_prev_count: int = 0
var _dock_player: int = -1
var _debug_toggle: Button = null
## 이 판의 [매치 완료]를 이미 보냈다 (판마다 한 번).
var _match_complete_sent: bool = false
## 플레이어 의도 수행 지표(투표·피드백 웹후크용): 플레이어 ID -> {"stacks", "skills", "cards", "law_pct"}. 판마다 새로 센다.
var _behavior: Dictionary = {}
## 통계: 이 판이 이 사람의 몇 번째 판인지, 언제 시작했는지, 내가 고른 증강 이름들.
var _match_number: int = 0
var _match_started_msec: int = 0
var _my_augments: Array[String] = []
var _pressure_serial: int = -1
var _pressure_second: int = -1
var _pressure_left: float = 0.0
var _emote_row: HBoxContainer = null
var _emote_ready_msec: int = 0
## 치트/디버그 메뉴 노출 여부: 평소에는 숨긴다. 게임 메뉴를 연 채로 비밀 입력(CHEAT_SEQUENCE)을 끝까지 쳐야 켜지고 꺼진다.
## (개발용 실행 인자 --debug로도 켤 수 있다. 웹 주소로는 켤 수 없다.)
var _debug_enabled: bool = false
## 메뉴를 연 채로 친 키 (비밀 입력 판정용)와 마지막 키 시각.
var _cheat_keys: Array[int] = []
var _cheat_key_msec: int = 0
var _log_toggle: Button = null
var _debug_box: PanelContainer = null
var _log_panel: PanelContainer = null
var _tool_option: OptionButton = null
var _card_option: OptionButton = null
var _timer_check: CheckBox = null
var _log: RichTextLabel = null
var _center_banner: PanelContainer = null
var _center_label: Label = null
## 연출 대기 시간(await)을 0초로 건너뛰는 플래그 (헤드리스·ui_smoke 자동 진행용).
var instant_roll_for_test: bool = false:
	set(value):
		instant_roll_for_test = value
		if manager != null:
			manager.review_enabled = not value  # 연출을 켠 판에서만 증강 확인 단계를 둔다 (모든 참가자가 같은 값이어야 한다)
var _presenter: RollPresenter = null
## 카드 획득 연출: 보드 한가운데 덱에서 카드가 뽑혀 손패·프로필로 날아간다.
var _draw_fx: CardDrawFX = null
## 초증강 전용 보드 연출.
var _super_fx: SuperFX = null
## 드래프트에서 지금 처리 중인 증강 선택의 번호: 그 선택이 만든 연출 단계에 붙여, 초증강 연출을 그 단계들 바로 앞에 끼운다.
var _pick_serial: int = 0
## 이번 증강 선택 동안 엔진이 낸 변화 (초증강 연출이 무엇을 보여 줄지 정한다).
var _super_changes: Array[Dictionary] = []
var _necklace_blast_tiles: Dictionary = {}
## UX-02: 방어 카드(수은 보호막)를 쥐고도 막지 못한 사출의 이유 (말 ID → reason). 그 말의 사출 연출 직전에 말 위에 한 줄로 띄운다.
var _undefended_reasons: Dictionary = {}
## UX-02: 방어 불가 이유 → 말 위 한 줄.
const UNDEFENDED_TEXT: Dictionary = {
	&"ban": "밴 중이라 방어 카드를 낼 수 없어요",
	&"mercury": "수은 가드는 공격 카드만 막아요",
	&"neutral": "중립 기물의 공격은 방어 불가",
	&"domino": "도미노 연쇄는 방어 불가",
	&"super": "초증강 효과는 방어 불가",
	&"nerf": "너프 카드는 공격이 아니라 방어 대상이 아니에요",
}
## 카드를 빼앗긴 사람: 바로 뒤에 오는 카드 획득은 그 사람 프로필에서 날아온다.
var _steal_from: int = -1
## 도박사의 영혼: 이번 굴림이 배수가 됐거나(배수) 과열됐다(-1) - 굴림 결과가 나올 때 주사위 위에 보여 준다.
var _gambler_flash: Dictionary = {}
var _announcer: EventAnnouncer = null
var _pending_power: float = 0.5
## 파워 게이지 (1.3.1 부활): 주사위·윷·친치로·야추·핀볼은 굴리기 버튼(또는 스페이스)을 꾹 누르는 동안 게이지가 0~100%를 왕복하고,
## 손을 떼는 순간의 값이 굴림 연출 세기가 된다 (던지는 힘·회전·핀볼 스프링). 결과(눈금)에는 영향이 없다.
const GAUGE_TOOLS: Array[StringName] = UtilityAugments.POWER_GAUGE_TOOLS
const GAUGE_SPEED: float = 1.6
var _power_gauge: Control = null
var _power_bar: ProgressBar = null
var _power_label: Label = null
var _charging: bool = false
var _charge_by_key: bool = false
var _charge_clock: float = 0.0
var _charge_value: float = 0.0
var _charge_anchor: Control = null
## 굴리기 전 내 판정 도구 소품 (1.3.1): 굴리기 버튼 위 보드에 놓여 있다 (ToolRestProp).
var _rest_prop: ToolRestProp = null
## 소품이 마지막으로 보였던 모습 (굴리기를 누르면 버튼이 잠겨 소품이 먼저 숨으므로, 결과가 오면 이 자리에서 주사위가 튄다).
var _rest_prop_seen: Dictionary = {}
var _fx_busy: bool = false
var _capture_cutin: CaptureCutin = null
var _capture_marks: Dictionary = {}
## 처치 확정 대기: 잡기·공격으로 말이 날아가기 전에, 맞은 사람이 방어 카드를 낼지 정할 때까지 처치 연출을 멈춰 둔다 (연출 큐의 한 단계가 기다리는 중).
var _counter_gate_waiting: bool = false
## 방어 카드로 막아 낸 말: 처치 연출 대신 방어 이펙트를 한 번 보여 준다 (pawn_id -> true).
var _defended_shown: Dictionary = {}
var _capture_epoch: int = 0
## 말 움직임 연출(PawnFx): 이 시각(msec)까지는 입력·봇을 잠가 움직임이 끝나기를 기다린다.
var _fx_until_msec: int = 0
## 말 id -> 다음 이동 연출에 쓸 힌트 {delay, arc, peak, spin, dur, drop, t(만든 시각)}. 이벤트가 어떻게 움직일지 미리 알려 준다.
var _fx_hints: Dictionary = {}
## [문]으로 등록된 알림 번호들과, 문이 열렸는지(카드가 끝나 말이 움직일 수 있는지).
var _fx_gates: Array[int] = []
var _fx_gate_open: bool = false
var _motion_retry: bool = false
var _shown_turn: int = -1
## 게임 시작 오프닝: 진행 중이면 증강 선택 창·봇·입력을 잠근다 (테스트용 즉시 모드에서는 켜져 있지 않은 것으로 본다).
var _intro_pending: bool = false
var _opening: OpeningSequence = null
## 오프닝 직후 첫 증강 창은 아래에서 위로 솟아오르며 나타난다.
var _draft_entrance: bool = false
var _draft_banner_round: int = 0
## 이번 라운드에 [증강 선택!] 도장 알림을 이미 띄웠는가 (선택지는 그 알림이 끝난 뒤에 올라온다).
var _draft_stamp_round: int = 0
var _draft_stamp_serial: int = -1
## 이번 드래프트에서 고른 증강 모음 (끝나면 한 장으로 공개).
var _draft_summary: Array[Dictionary] = []
## 드래프트 중에 생긴 효과 연출: 증강 공개 카드 뒤로 미뤄 둔다 ({"step", "pawn"}).
## 지금 재생 중인 연출 단계의 함수 이름 (템포 계측기 tests/turn_tempo_probe.gd가 어디서 시간이 드는지 나눠 본다).
var presentation_label: String = ""
var _draft_deferred: Array[Dictionary] = []
## 여러 단계를 한꺼번에 세우는 중 (_enqueue_batch): 다 세울 때까지 재생을 시작하지 않는다.
var _enqueue_batching: bool = false
## 마지막으로 누른 증강 리롤 버튼 번호 (거절되면 그 버튼에 이유를 적는다).
var _last_reroll_index: int = -1
var _last_reroll_player: int = -1
## 지난 프레임에 굴리기 화면을 띄울 수 있었는가 (바뀌는 순간에만 화면을 다시 맞춘다).
var _last_roll_view: bool = false
## 직전 프레임의 _ui_busy(). 시간으로 풀리는 잠금(연출 박자·도박사 x2 결과 등)이 끝나는 순간에도 버튼을 다시 맞추려고 둔다.
var _last_ui_busy: bool = false
## 드래프트 창이 열렸다 (augment_offers 이후). 이때부터 생긴 연출만 [선택한 증강] 공개 뒤로 미룬다.
var _draft_open: bool = false
## 게임 필: 화면 흔들림, 말 id -> 이동 연출을 필살기 스크립트가 맡는 중(걸음 무시), 차 돌진 중 잡힌 말이 나는 시점을 늦추는 값(초).
var _shake_tween: Tween = null
var _shake_origin: Vector2 = Vector2.ZERO
var _shake_active: bool = false
var _fx_skip_steps: Dictionary = {}
var _nitro_skips: Dictionary = {}
var _nitro_victims: Dictionary = {}
## 롤링 양성자빔이 태울 말: 빔이 그 칸에 닿을 때까지 제자리에 붙잡아 두었다가 불타며 날아간다. {말 ID: {"tile", "position", "visible"}}
var _fx_hint_bonus: float = 0.0
var _fx_generation: int = 0
## 단일 연출 큐(FIFO): 말 걸음·발판 팝업·처치 컷인·배너·워프·출발선 사출이 이 줄에서 한 번에 하나씩만 재생된다.
## 엔진은 한 번에 결과를 계산하고 시그널을 연달아 쏘지만, 화면은 앞 연출이 완전히 끝난 뒤에야 다음 연출을 시작한다.
var _presentation_queue: Array[Callable] = []
## 연출 큐의 단계마다 카드 획득 비행(_launch_drawn_card)인가 (큐와 같은 순서).
var _presentation_draws: Array[bool] = []
## 바로 앞 단계가 다음 카드 비행과 이어지는 카드 비행이었다 (다음 카드는 기다리지 않고 띄운다).
var _chained_draw: bool = false
## 연출 큐의 단계마다 말 이동 단계(한 칸 점프·리벤지 로켓)인가 (큐와 같은 순서).
var _presentation_moves: Array[bool] = []
## 말 이동 단계: 이어지는 걸음 사이에는 여운·정리 대기를 두지 않는다 (걸음마다 0.35초 여운이 붙어 13칸 이동이 3초 넘게 걸렸다).
const MOVE_STEP_LABELS: Array[String] = ["_play_hop", "_play_rocket", "_play_callout"]
## 여운을 붙이지 않는 단계: 걸음과 리벤지 부스터 출발 배너 (이동은 끊기지 않고 이어져야 한다).
const NO_LINGER_LABELS: Array[String] = ["_play_hop", "_play_rocket", "_play_revenge_launch", "_play_callout"]
## 지금 이어 뛰는 걸음 줄의 길이 (줄의 첫 걸음에서 센다). TurnManager.LONG_MOVE_TILES 이상이면 한 칸 점프를 LONG_MOVE_STEP_SECONDS로 줄인다.
var _move_chain_len: int = 0
var _move_chained: bool = false
## Own preview controls while their announcement is waiting in the presentation queue.
var _announcement_extras: Node = null
var _is_playing_presentation: bool = false
## 큐에 아직 남은 말별 연출 수 (이 말은 큐가 끝나기 전에 최종 위치로 순간 이동하지 않는다).
var _pawn_pending: Dictionary = {}
## 한 행동 안에서 엔진이 동시에 방송한 처치 연출(컷신·장외 사출): 그 행동의 이동 연출이 모두 끝난 뒤(큐 맨 뒤)에 재생한다.
var _late_steps: Array[Dictionary] = []
## 리벤지 부스터 로켓 출격 중인 말 -> 로켓이 내려앉을 타일 (그 칸까지의 걸음은 한 칸씩 뛰지 않고 한 번에 날아간다)
var _rocket_target: Dictionary = {}
## 리벤지 부스터 로켓 뒤에 이어 갈 눈금 칸수 (경유지에서 [눈금 N칸]을 띄운다).
var _rocket_followup: Dictionary = {}
## 플레이어 -> 이번 굴림 칸수를 늘린 이유들 (가속 보너스·템포 업·도박사) / 말 -> 리벤지 부스터 뒤 눈금 이동에 붙일 기물 능력 이유.
var _roll_reasons: Dictionary = {}
## UX-01 (HANDOFF-059): 굴림마다 [기본 눈금 → 보정 칸(부호 있음) → 최종 칸] 식. 플레이어 → [{"raw", "terms": [[이름, 칸]], "total"}].
## 말 고르기 미리보기가 [기본]을 굴림 보정까지 풀어 보여 줄 때 쓴다 (대기열 눈금과 total이 같은 것).
var _roll_formulas: Dictionary = {}
var _move_bonus_notes: Dictionary = {}
## 도착 칸 정산 뒤 추가 이동 중인 말 (점프 부스트·부스터 발판·8번 공 돌진): 이 말의 걸음은 앞선 처치 연출 뒤에 선다. 이동이 끝나면(move_resolved) 지운다.
var _follow_up_pawns: Dictionary = {}
## 한 번에 터지는 파편 수 상한 (웹·모바일에서 한 화면에 파티클이 몰리지 않게).
const MAX_BURST_PARTICLES: int = 24
## 일회성 연출 노드 묶음 이름과, 수명에 더하는 여유(초): 이 여유가 지나도 남아 있으면 끊긴 연출로 보고 치운다.
const ONESHOT_FX_GROUP: StringName = &"trg_oneshot_fx"
## 1위·법전 졸업을 영구 기록(PlayerSave)에 남기는가 (실제 플레이만: 검사 장면은 끈다).
var record_meta_progress: bool = not OS.has_feature("editor")
## 1.4.0 도전과제 추적기 (HANDOFF-073): 로컬 플레이어가 있는 판(놀이터·온라인)만. 한 화면 핫시트 판은 만들지 않는다.
var _achievements: AchievementTracker = null
## 자주 생겼다 사라지는 연출 노드(플로팅 글자·파편·충격 링)를 지우지 않고 다시 쓴다.
var _fx_pool: FxPool = FxPool.new()
var _common_ring_region := Rect2()
const ONESHOT_GRACE_SECONDS: float = 2.0
## 이동 단계 사이(부스터 도착·점프 부스트 직전)의 짧은 멈춤(초). 연출 속도 배율을 곱하지 않는 고정값.
const WAYPOINT_PAUSE: float = 0.15
## 굴림 직후 확정 칸수 표시용: 플레이어 -> 가속 보너스까지 합친 최종 칸수
var _roll_total: Dictionary = {}
## 점프 코너·옷장 포탈의 2단계 이동(발판에 멈춤 -> 발동 연출 -> 비행/워프)이 진행 중인 수. 0보다 크면 다른 말의 연출과 알림은 끝날 때까지 기다린다.
var _stage_warps: int = 0
## 증강 선택 창은 이동·처치·함정 연출이 모두 끝나고 0.12초 여운이 지난 뒤에 연다.
var _draft_wait_motion: bool = false
## 굴림 연출마다 늘어나는 번호: 새 연출이 앞선 연출을 덮어쓰면(취소) 앞선 연출의 뒷정리가 입력 잠금을 풀지 않게 한다.
var _fx_serial: int = 0
var _stack_overlay: Control = null
## 판정 도구 터치로 고르기 창 (1.3.1, ToolPickModal). 고르면 굴림 행동에 고른 자리를 실어 보낸다.
var _tool_pick: ToolPickModal = null
var _tool_pick_key: String = ""
## 사람이 조작하는 플레이어 번호 (AI 대전 모드에서 P2~P4는 봇이 맡는다).
const HUMAN_ID: int = 1  ## local_player_id의 기본값 (테스트 참조용)
## true면 [1P vs 3AI 봇] 모드: P2~P4를 BotController가 조작하고 P1의 손패만 앞면으로 보인다. false면 4인 수동 조작.
var ai_mode: bool = true
var _bot: BotController = null
var _mode_toggle: Button = null
var _stage_yacht: YachtStage = null  ## 새 판정 도구 3종의 중앙 오픈 스테이지 (해당 도구를 쓰는 차례에만 보인다)
var _stage_blackjack: BlackjackStage = null
var _stage_pinball: PinballStage = null
var _stage_turn_key: String = ""
var _menu_button: Button = null
var _feedback_button: Button = null  ## 메뉴 안의 [피드백 / 버그 제보] 항목 (메뉴를 열 때마다 새로 만든다)
var _speed_quick: Button = null  ## UX-10: [메뉴] 왼쪽 원탭 배속 [1x ▶] (혼자 하는 판 전용)
var _speed_button: Button = null  ## 메뉴 안의 [배속 1x] 항목 (1x -> 2x -> 3x). 언어는 설정 화면에만 있다
## 이 판을 시작한 시각 (피드백 스냅샷의 플레이 타임).
var _game_started_msec: int = 0
## 액션 로그에 마지막으로 적은 라운드 구분선 (_log_round_divider).
var _divider_round: int = 0
var _step_chain: int = 0
var _step_sound_msec: int = -10000
## 메뉴 오버레이(계속하기/게임 설정/전체 로그/새 게임/치트/게임 나가기). 열려 있지 않으면 null.
var _menu_overlay: Control = null
var _menu_box: VBoxContainer = null
var _menu_page: StringName = &"main"
## 창 비율 대응: 디자인 기준 1366x768 화면의 왼쪽 묶음 / 가운데 묶음(보드) / 오른쪽 묶음을 창이 넓거나 높을 때 각자 밀어 배치한다.
const DESIGN_SIZE: Vector2 = Vector2(1366, 768)
## 화면 가장자리에서 띄우는 안전 여백(px). 모서리가 둥근 폰·베젤에서 UI가 잘려 보이지 않게 한다.
const SAFE_MARGIN: float = 12.0
## 액션 로그 미니 패널의 왼쪽 위 (법전 아래, 왼쪽 아래 프로필 위의 빈 자리).
const ACTION_LOG_POS: Vector2 = Vector2(12.0, 466.0)
## 메뉴의 [전체 로그] 서랍(디버그용 상세 로그)이 보관하는 최대 줄 수.
const DEBUG_LOG_LINES: int = 200
var _layout_entries: Array[Dictionary] = []
var _off_left: Vector2 = Vector2.ZERO
var _off_center: Vector2 = Vector2.ZERO
var _off_right: Vector2 = Vector2.ZERO
var _law_panel: PanelContainer = null
var _plate: Panel = null
var view_mode: int = ViewMode.TOP
var _board_surface: MeshInstance2D = null
var _flat_board_surface: MeshInstance2D = null
var _board_edge: Line2D = null
var _board_shadow: FlatPolygon = null
var _board_soft_shadow: SoftShadow = null
var _match_background: TextureRect = null
var _track_lines: Array[Line2D] = []
var _action_row: HFlowContainer = null
var _roll_pad: RollPad = null
## 불스아이 다트: 내가 던질 차례에 보드 한가운데 보이는 과녁 (던지기 전 대기 표시).
var _dart_idle: DartBoardView = null
## 꺼내 놓은 강태공 낚싯대 (1.5.0): 판 위 연못. 버튼으로 던지면 그 자리에서 연출이 이어진다.
var _fishing_idle: V150ToolView = null
var _pirate_press: Vector2 = Vector2.ZERO
var _pirate_moved: float = 0.0
## 해적 룰렛 대기 통 (1.3.1): 내 차례에 보드 위에 칼이 꽂힌 그대로 서 있고, 끌어서 돌린 뒤 [칼 꽂기]로 꽂는다.
var _pirate_idle: PirateBarrelView = null
## 3D 도구 화면 미리 그려 두기 (1.3.1): 판 시작 ~ 4라운드 전 한가할 때 하나씩, 판이 끝나면 지운다.
var _warmup: ToolWarmup = null
## 증강 드래프트 동안 미리 읽어 둘 진화 기물 그림 [kind, unit] (최적화 1.4.0, 한 프레임에 하나).
var _pawn_art_warm: Array = []
## 아직 읽지 않은 전투 자세 그림 [사도, 자세]와 다음 한 장까지 쉬는 시간 (초).
const COMBAT_ART_GAP: float = 0.25
var _combat_art_warm: Array = []
var _combat_art_cooldown: float = 0.0
var _pirate_drag: bool = false
## 텍사스 홀덤 교환 창 (1.3.1): 받은 5장 중 바꿀 카드를 골라 교환하거나 그대로 확정한다.
var _holdem_exchange: HoldemExchangePanel = null
var _holdem_exchange_key: String = ""
var _dart_drag: bool = false
var _dart_press: Vector2 = Vector2.ZERO
var _dart_press_msec: int = 0
## 다트 끌어 던지기: 위로 이만큼(px) 끌면 던진다. 모바일은 짧게 튕겨도 되게 낮춘다.
const DART_THROW_DISTANCE: float = 46.0
const DART_THROW_DISTANCE_TOUCH: float = 16.0
## 말 선택 때 도착 칸 위에 뜨는 [이동 거리 계산식] 배지 (2026-11 온보딩 개선).
var _move_badge: PanelContainer = null
var _move_badge_label: Label = null
## 칸 바닥 한꺼번에 그리기 (그리기 호출 줄이기).
var _tile_batch: BoardSkin.TileBatch = null
## 강화 망치 (v1.1) 선택 판: [더 강화!] / [멈추기].
var _hammer_panel: PanelContainer = null
var _roll_history: RollHistory = null
## 투척 묶음 번호: 새 차례(또는 이동 뒤 추가 굴림)마다 오른다. "한 번 더!"로 이어 던지는 동안은 그대로라 칩 큐·연속 기록이 이어진다.
var _roll_turn_serial := 0
## 굴림 대기 번호: 이어 던질 때도 오른다 ([꺼내기]는 던질 때마다 새로 한다).
var _take_out_serial := 0
var _roll_geometry: StringName = &""

var _choice_overlay: Control = null
var _draft_overlay: Control = null
var _draft_player: int = -1
var _reaction_popup: PanelContainer = null
var _reaction_bar: ProgressBar = null
var _reaction_use_button: Button = null
var _reaction_pass_button: Button = null
var _reaction_key: String = ""
var _reaction_left: float = 0.0
## 말 고르기 단계인가: 큰 선택 배너를 없애고 하단 기물 독이 그 역할을 한다 (2026-11 UI 통일).
var _select_active: bool = false
var _dir_left: Node2D = null
var _dir_right: Node2D = null
var _announced_round: int = 0
var _announced_turn_key: String = ""
## false면 [N 차례] 알림과 이동 뒤 멈춤을 쓰지 않는다 (연출 타이밍을 따로 검사하는 테스트용).
var pacing_enabled: bool = true
var _beat_until_msec: int = 0
var _select_title: Label = null
var _select_hover_slot: int = -1
var _flash_pawn: int = -1
var _flash_tween: Tween = null
var _draft_signature_value: String = ""
var _draft_locked: bool = false
var _pawn_choice_cards: Array = []
var _draft_title_label: Label = null
var _draft_cards: Array[Button] = []
var _draft_reroll_buttons: Array[Button] = []
var _result_overlay: Control = null
## 판이 끝난 뒤 남은 정리 연출(졸업·말 철수·순위 확정·[매치 종료] 브리핑)이 끝날 때까지 결과 창을 미룬다.
var _result_hold: bool = false
var _auto_draft_enabled: bool = false

var _tile_pick_active: bool = false
## 뱅! 저격: 타일 대신 상대 프로필을 눌러 고르는 모드 (_tile_pick_active와 함께 켜진다). 프로필마다 표식이 붙는다.
var _snipe_pick: bool = false
## ACT_09 결투: 중앙 스테이지 결투장, 승자가 고를 수 있는 말(보드 위 붉은 표식), 카드를 놓은 대상 플레이어.
var _duel_arena: DuelArena = null
## 액션 로그 (누가 무엇을 했는지 최근 100줄, 미니/펼침).
var _action_log: ActionLogPanel = null
var _duel_drop_target: int = -1
var _snipe_marks: Dictionary = {}
var _tile_pick_player: int = -1
var _tile_pick_card: StringName = &""


func _ready() -> void:
	L10n.install()
	L10n.on_changed(_on_language_changed)
	Sfx.bgm_stop()
	Sfx.apply_settings()
	Sfx.unlock()
	Sfx.bgm_play.call_deferred(Sfx.BATTLE_TRACK)
	pacing_enabled = GameSession.pacing_enabled
	view_mode = GameSession.view_mode
	if GameSession.net_active:
		local_player_id = GameSession.net_local_seat
		ai_mode = true  # 화면 규칙은 AI 대전과 같다: 내 자리만 직접 조작하고 나머지는 봇이나 원격 사람
		_player_ids = GameSession.net_players.duplicate()
	else:
		# 훈련(컴퓨터 대전): 나(P1) + AI 1~3명
		_player_ids = []
		for seat: int in range(1, clampi(GameSession.ai_opponents, 1, 3) + 2):
			_player_ids.append(seat)
	_compute_seats()
	manager = TurnManager.new()
	manager.name = "TurnManager"
	manager.hotseat_mode = true
	manager.step_delay_sec = MOVE_STEP_SECONDS
	manager.review_enabled = not instant_roll_for_test  # 드래프트 뒤 [선택한 증강] 확인 단계 (모두 확인하면 라운드 시작)
	manager.stack_choice_enabled = true  # 아군 말에 도착하면 합류(업기)할지 고른다 (모든 기물)
	_bot = BotController.new()
	_bot.name = "BotController"
	_bot.manager = manager
	_bot.pace = 1.0  # 봇 생각 시간은 연출 속도 배율을 곱하지 않는다 (배속은 Engine.time_scale이 맡는다)
	_bot.busy_check = _bot_should_wait
	_bot.enabled = ai_mode
	if not GameSession.net_active:
		var computer_seats: Array[int] = []
		for seat: int in _player_ids:
			if seat != local_player_id:
				computer_seats.append(seat)
		_bot.bot_players = computer_seats
		_bot.difficulty = GameSession.bot_difficulty()  # 놀이터 난이도 (불닭 Fire Level 1~5)
	add_child(_bot)
	add_child(manager)
	manager.set_process(false)  # 제한 시간은 체크박스로 켤 때만 흐른다 (혼자 테스트할 때 자동 진행 방지)
	if GameSession.net_active:
		_setup_net()
	manager.phase_changed.connect(_on_phase_changed)
	manager.processing_started.connect(_begin_refresh_batch)
	manager.processing_finished.connect(_end_refresh_batch)
	manager.event_received.connect(_on_event)
	manager.event_received.connect(_on_achievement_event)  # 연출 단계를 먼저 쌓은 뒤 업적 토스트를 그 뒤에 세운다 (Q8)
	manager.action_rejected.connect(_on_action_rejected)
	manager.turn_order_reversed.connect(_on_turn_order_reversed)
	manager.game_over.connect(_on_game_over)
	_sync_race_end()
	_build_ui()
	if net != null:
		_log_line("상대를 기다리는 중입니다...", Color("ffe066"))
		net.begin.call_deferred()
	else:
		_new_game()
	_apply_game_speed()
	var mobile := MobileSupport.new()
	add_child(mobile)


## 보드를 떠나면(로비·시작 화면) 배속을 풀어 다른 화면이 빨라지지 않게 한다.
func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if _achievements != null:
		_achievements.commit()  # 판 중간에 나가도 그때까지의 달성은 남긴다 (디버그를 켠 판은 버린다)


## 코너 번호(0 우하단, 1 우상단, 2 좌상단, 3 좌하단)에 앉는 플레이어: 로컬 플레이어 기준 상대 좌석.
func get_player_for_corner(corner_idx: int) -> int:
	return ((local_player_id - 1 + corner_idx) % 4) + 1


## get_player_for_corner()의 역함수: 플레이어가 앉는 코너 번호.
func corner_of_player(player_id: int) -> int:
	return posmod(player_id - local_player_id, 4)


## 참가 인원과 내 자리로 모두의 앉은 자리를 정한다. 나는 아래, 나머지는 턴 순서(다음 -> 맞은편 -> 이전)대로:
## 1명이면 맞은편(위), 2명이면 오른쪽·왼쪽, 3명이면 오른쪽·위·왼쪽.
func _compute_seats() -> void:
	_seat_anchor.clear()
	_seat_anchor[local_player_id] = SEAT_ME
	var others: Array[int] = []
	for step: int in range(1, 4):
		var candidate: int = ((local_player_id - 1 + step) % 4) + 1
		if _player_ids.has(candidate):
			others.append(candidate)
	var anchors: Array[StringName] = []
	match others.size():
		1: anchors = [SEAT_RIGHT]
		2: anchors = [SEAT_RIGHT, SEAT_LEFT]
		_: anchors = [SEAT_RIGHT, SEAT_TOP, SEAT_LEFT]
	for index: int in others.size():
		_seat_anchor[others[index]] = anchors[index]


func seat_anchor_of(player_id: int) -> StringName:
	return _seat_anchor.get(player_id, SEAT_ME)


func _process(delta: float) -> void:
	_tick_charge(delta)
	_refresh_rest_prop()
	_update_trap_pulse(delta)
	_update_danger_pulse(delta)
	if manager == null or manager.state == null or state == null:
		return
	_sync_v140_control()
	if not _pawn_art_warm.is_empty():
		_warm_next_pawn_art()
	elif not _combat_art_warm.is_empty():
		_warm_next_combat_art(delta)
	if not manager.is_game_over:
		_phase_label.text = _phase_text()
	_drop_stale_target_pick()
	# 전문적 해킹 창은 굴림 연출(야추 다이스·텍사스 홀덤 등 보드 한가운데 판)이 떠 있는 동안 잠시 숨겨 연출을 가리지 않는다.
	var hack_layer := get_node_or_null("HackWindow") as CanvasLayer
	if hack_layer != null:
		hack_layer.visible = _presenter == null or not (_presenter.active or _presenter.visible)
	if _skill_hint != null and _skill_hint.visible:
		_refresh_skill_hint()
	_bot.instant = instant_roll_for_test
	_update_time_pressure(delta)
	# 굴리기 화면은 앞선 연출·카드 끌기·필살기 겨누기가 끝나는 순간 켜지고, 시작되는 순간 꺼진다 (어떤 경로로 바뀌든 프레임마다 맞춘다)
	# 이어서 당기려고 남겨 둔 리볼버: 그 사람의 굴림 대기가 끝나면(차례가 넘어가거나 멈추기) 내린다
	if _presenter != null and _presenter.holding and not _fx_busy:
		var holder_tool: BaseJudgmentTool = state.tools.get(manager.current_player_id())
		if manager.current_player_id() != _presenter.hold_owner or manager.current_state != TurnManager.State.PHASE_ROLL_WAIT or holder_tool == null or not holder_tool.has_pending_state():
			_presenter.cancel()
	if _stack_overlay == null and manager.stack_offer_pending():
		_refresh_stack_overlay()  # 알림이 끝나는 순간 업기 선택 창을 띄운다
	var roll_view: bool = _roll_view_allowed()
	if _roll_history != null:
		if roll_view and not _fx_busy and _roll_history.turn_id!=_roll_turn_serial: _roll_history.clear()
		_place_roll_history()
	if roll_view != _last_roll_view:
		_last_roll_view = roll_view
		_refresh_controls()
	# 잠금이 시간 경과로 저절로 풀리면(연출 박자·도박사 x2 결과 등) 아무도 버튼을 다시 맞추지 않아
	# 블랙잭 히트/스탠드·굴리기가 계속 잠겨 있던 멈춤이 있었다 (2026-10-29 제보: 블랙잭 + 주사위 도박사의 영혼, 배속 2x).
	var busy_now: bool = _ui_busy()
	if busy_now != _last_ui_busy:
		_last_ui_busy = busy_now
		if not busy_now:
			_refresh_controls()
	if _review_bar != null and is_instance_valid(_review_bar):
		var track: Control = _review_bar.get_parent()
		var full: float = GameEnums.PHASE_TIME_REVIEW * maxf(manager.timer_scale, 0.001)
		_review_bar.size = Vector2(track.size.x * clampf(manager.phase_time_left / full, 0.0, 1.0), track.size.y)
	_update_tip(delta)
	_update_reaction_popup(delta)
	if _motion_retry and not _fx_motion_pending():
		_motion_retry = false
		_refresh_all()
	if _hold_card != null and (not is_instance_valid(_hold_card) or not _card_zone(_hold_card).has_point(get_global_mouse_position())):
		_release_hold_card()
	# 말 선택 단계: 지금 고를 수 있는 내 말 도형이 위아래로 통통 튄다.
	var selecting: bool = manager.current_state == TurnManager.State.PHASE_SELECT_PAWN and not manager.is_game_over
	var wave: float = -absf(sin(Time.get_ticks_msec() / 1000.0 * 7.0)) * 6.0
	for pawn: PlayerPawn in state.pawns:
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view == null:
			continue
		var bounce: Node2D = view.get_node_or_null("Bounce")
		if bounce != null:
			var active: bool = selecting and pawn.owner_id == manager.current_player_id() and _can_pick_now(pawn)
			bounce.position.y = (wave if active else 0.0) - (TILT_PAWN_LIFT if view_mode == ViewMode.TILT else 0.0)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and MobileSupport.text_input_active(self):return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		Sfx.unlock()  # 웹 브라우저가 소리를 막아 두므로 첫 클릭에서 오디오를 깨운다
	if _choice_overlay is V140DirectControl:
		_handle_card_pointer(event)  # 창 옆의 손패는 그대로 누르고 끌 수 있다 (떼는 입력을 놓치면 카드가 먹통이 된다)
		return  # Direct toy input belongs to its modal; do not open board tooltips underneath.
	if _track_cheat_sequence(event):
		get_viewport().set_input_as_handled()
		return
	_emote_picker_input(event)
	if manager == null or state == null or _menu_is_open():
		return
	if _snipe_pick and _handle_snipe_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_aim_input(event):
		get_viewport().set_input_as_handled()
		return
	if _handle_card_pointer(event):
		return
	if _zoom_view!=null:return # Reading/Use controls must not click the board underneath.
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT and _pawn_click_target(press.position) == -1:
		_on_board_tip_click(press.position)  # 이동으로 쓰이지 않는 클릭은 말·설치물 설명을 열고 닫는다
	if event is InputEventMouseMotion:
		_hover_attachment_tip((event as InputEventMouseMotion).position)  # 설치물 위에 커서를 올리면 바로 설명
	if manager.current_state != TurnManager.State.PHASE_SELECT_PAWN:
		return
	if _pawn_pick_blocked():
		return
	var button_event: InputEventMouseButton = event as InputEventMouseButton
	if button_event != null:
		# 보드 위의 내 말 도형을 직접 클릭해 이동한다.
		if button_event.pressed and button_event.button_index == MOUSE_BUTTON_LEFT:
			var clicked: int = _pawn_click_target(button_event.position)
			if clicked != -1:
				get_viewport().set_input_as_handled()
				_on_pawn_pressed(clicked)
		return
	if not (event is InputEventMouseMotion):
		return
	var hovered: int = _pawn_at((event as InputEventMouseMotion).position)
	if hovered != -1 and hovered != _board_hover_pawn:
		_preview_pawn(hovered)
		_board_hover_pawn = hovered
	elif hovered == -1 and _board_hover_pawn != -1:
		_clear_highlight()


## 지금은 보드에서 말을 골라 움직일 수 없다 (연출·봇 차례·다른 창·칸 고르기 중).
func _pawn_pick_blocked() -> bool:
	return _ui_busy() or _is_bot_turn() or _choice_overlay != null or _draft_overlay != null or _result_overlay != null or _stack_overlay != null or _tile_pick_active


## 이 클릭으로 움직일 내 말 ID (말 선택 단계에서 고를 수 있는 내 말을 눌렀을 때). 이동으로 쓰이지 않으면 -1.
func _pawn_click_target(pointer: Vector2) -> int:
	if manager.current_state != TurnManager.State.PHASE_SELECT_PAWN or _pawn_pick_blocked():
		return -1
	if _select_active and _pawn_bar != null and _pawn_bar.visible and _pawn_bar.get_global_rect().has_point(pointer):
		return -1
	return _pawn_at(pointer)


## 화면 좌표 근처(18px)에 있는, 지금 고를 수 있는 내 말의 ID. 없으면 -1.
func _pawn_at(mouse: Vector2) -> int:
	var found: int = -1
	var best: float = 50.0
	for pawn: PlayerPawn in state.selectable_pawns(manager.current_player_id(), _queued_dice()):
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view == null or not view.visible:
			continue
		var distance: float = (view.position + _pawn_layer.position + Vector2(0,-12)).distance_to(mouse)
		if PawnToken.HIT_BOX.has_point((view.get_node("Bounce") as Node2D).to_local(mouse)) and distance < best:
			best = distance
			found = pawn.entity_id
	return found


func _unhandled_key_input(event: InputEvent) -> void:
	if MobileSupport.text_input_active(self):return
	if _zoom_view!=null:
		if event.is_action_pressed("ui_cancel"):_close_zoom()
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or key_event.echo:
		return
	# Ctrl/Alt/Meta/Shift 조합은 브라우저·OS 단축키(예: Ctrl+Shift+R 강력 새로고침)이므로 게임 단축키로 쓰지 않는다.
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed or key_event.shift_pressed:
		return
	var roll_key: bool = key_event.keycode == KEY_SPACE  # 굴리기는 스페이스바 하나로 고정
	if not key_event.pressed:
		# 파워 게이지: 스페이스를 꾹 눌러 모았다가 떼는 순간 굴린다
		if roll_key and _charging and _charge_by_key:
			_roll_by_key()
			_stop_charge()
		return
	if key_event.keycode == KEY_ESCAPE:
		if _menu_is_open():
			if _menu_page == &"main":
				_close_menu()
			else:
				_show_menu_page(&"main")
		elif _aim_pawn != -1 or _tile_pick_active:
			_cancel_aim()
			_cancel_tile_pick()
		elif _choice_overlay == null and _draft_overlay == null and _stack_overlay == null:
			_open_menu()
		return
	if _menu_is_open():
		return
	if key_event.keycode == KEY_L and _action_log != null:
		_action_log.toggle()  # 액션 로그 펼치기/접기 (오버레이가 떠 있어도 볼 수 있다)
		return
	if _choice_overlay != null or _draft_overlay != null or _result_overlay != null or _stack_overlay != null:
		return
	if roll_key:
		if not (state != null and state.tools.get(_dock_owner()) is ToolPinball) and _begin_charge(_gauge_anchor(), true):
			return  # 떼는 순간 굴린다
		_roll_by_key()


# ---------------------------------------------------------------------------
# 새 게임
# ---------------------------------------------------------------------------

## 통계에 쓰는 이 판의 모드 이름 (놀이터 / 친선 / 익명 / 4인 수동).
func _telemetry_mode() -> String:
	var label: String = MatchTelemetry.mode_label(net != null, ai_mode, GameSession.lobby_intent == &"quick")
	if net == null and ai_mode:
		label += " %s" % BotTemper.tag(_bot.difficulty if _bot != null else GameSession.bot_difficulty())  # 놀이터 [Lv.2 로제] (디스코드 통계는 한국어)
	elif net != null and GameSession.lobby_intent != &"quick":
		# 친선 [클래식 완주전] / 친선 [법전OFF/함정비공개/봇Lv.3]: 방장이 고른 규칙 (디스코드 통계는 한국어)
		var rules: Dictionary = state.match_rules if state != null and not state.match_rules.is_empty() else GameSession.match_rules()
		label += " [%s]" % MatchTelemetry.rules_label(rules, not GameSession.net_bots.is_empty())
	return label


## 통계에서 '나'로 칠 자리: 컴퓨터 대전·온라인은 내 자리, 한 화면 4인 수동은 없다(-1).
func _telemetry_seat() -> int:
	return local_player_id if (ai_mode or net != null) else -1


## 보드판에 들어와 새 판이 시작됐다: [매치 시작]을 알리고 걸린 시간·고른 증강을 모으기 시작한다.
## 생애 첫 판(누적 판 수 1 이하)에만: 화면 위쪽에 "어디를 보면 효과를 알 수 있는지" 한 줄 팁을 몇 초 띄운다.
const FIRST_MATCH_TIP: String = "팁: 보드 위의 말, 함정, 좌측 법전에 마우스를 올리면(모바일은 탭) 상세 효과를 언제든 볼 수 있어요!"
const FIRST_MATCH_TIP_SECONDS: float = 7.0


func _show_first_match_tip() -> void:
	if not _fx_on() or not is_inside_tree():
		return
	var old: Node = get_node_or_null("FirstMatchTip")
	if old != null:
		old.name = "FirstMatchTipOld"  # 같은 이름으로 새로 붙이면 이름이 바뀌어 찾을 수 없다
		old.queue_free()
	var canvas := CanvasLayer.new()
	canvas.name = "FirstMatchTip"
	canvas.layer = 55
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.09, 0.16, 0.92)
	box.border_color = Color("ffd43b")
	box.set_border_width_all(2)
	box.set_corner_radius_all(18)
	box.content_margin_left = 16
	box.content_margin_right = 20
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", box)
	canvas.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var bulb: TextureRect = HubArt.icon(&"tip")
	bulb.custom_minimum_size = Vector2(28, 28)
	bulb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bulb)
	var text := _make_label(FIRST_MATCH_TIP, MobileSupport.text_px(16), Color("fff3bf"))
	text.name = "FirstMatchTipText"
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(text)
	var view: Vector2 = get_viewport_rect().size
	panel.reset_size()
	# 겹침 조율(위쪽 가운데 띠): Lv.6 용암 규칙 배너가 떠 있으면 그 아래로 내린다
	var tip_y: float = 62.0
	var lava: Control = get_node_or_null("LavaRulesBanner") as Control
	if lava != null and lava.visible:
		tip_y = lava.position.y + lava.size.y + 8.0
	panel.position = Vector2((view.x - panel.size.x) / 2.0, tip_y - 6.0)
	panel.modulate.a = 0.0
	var tween: Tween = panel.create_tween()
	tween.tween_property(panel, "modulate:a", 1.0, 0.4)
	tween.parallel().tween_property(panel, "position:y", tip_y, 0.4).from(tip_y - 22.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(FIRST_MATCH_TIP_SECONDS)
	tween.tween_property(panel, "modulate:a", 0.0, 0.6)
	tween.tween_callback(canvas.queue_free)


func _report_match_start() -> void:
	_match_started_msec = Time.get_ticks_msec()
	_my_augments.clear()
	_match_number = 0
	if not MatchTelemetry.is_active():
		return
	_match_number = GameSession.begin_match()
	MatchTelemetry.report_match_start(self, _telemetry_mode(), _match_number)


## 결과 화면(시상대)이 뜬 판을 [매치 완료]로 알린다. 내가 먼저 졸업했으면 그때 이미 보냈다 (판마다 한 번).
func _report_match_once() -> void:
	if state == null or manager == null or not manager.is_game_over:
		return
	var seat: int = _telemetry_seat()
	_send_match_complete_webhook(state.rankings.find(seat) + 1 if seat != -1 else 0)


## 순위가 확정됐다: 그 사람이 '나'면 즉시 [매치 완료]를 보낸다 (봇끼리 남은 판을 기다리지 않는다).
func _report_player_ranked(player_id: int, rank: int) -> bool:
	if player_id == -1 or player_id != _telemetry_seat():
		return false
	_record_meta_progress(player_id, rank)
	return _send_match_complete_webhook(rank)


## 도전과제 추적을 새 판에 맞춰 시작한다 (앞 판의 달성은 저장).
func _begin_achievements() -> void:
	if _achievements != null:
		_achievements.commit()
	_achievements = null
	var seat: int = _telemetry_seat()
	if not AchievementCatalog.is_open() or state == null or seat == -1:
		return  # 한 화면 핫시트(Q5)는 판 전체 제외
	var tracker := AchievementTracker.new()
	tracker.persist = record_meta_progress
	if net == null and ai_mode:
		tracker.training_level = _bot.difficulty if _bot != null else GameSession.bot_difficulty()
	if net != null:
		tracker.takeover_check = func() -> bool: return net != null and net.is_taken_over(local_player_id)  # Q5: AI 대타 구간 제외
	tracker.begin(state, seat, BoardSpec.board_id)
	if _debug_enabled:
		tracker.taint()
	_achievements = tracker


## 이벤트마다 업적을 본다 (게임 판정에는 관여하지 않는다). 판 안 업적은 이 사건의 연출 단계 뒤에 상단 중앙 토스트, 판 결과 업적은 결과 화면 뒤 우하단.
func _on_achievement_event(kind: StringName, data: Dictionary) -> void:
	if _achievements == null:
		return
	_achievements.on_event(kind, data)
	if kind == &"player_ranked" and int(data.get("player_id", -1)) == _achievements.me or kind == &"game_over":
		_achievements.commit()
	var fresh: Array[StringName] = _achievements.take_fresh()
	if fresh.is_empty():
		return
	var now: Array = []
	var later: Array = []
	for id: StringName in fresh:
		(later if AchievementTracker.RESULT_IDS.has(id) else now).append(id)
	if not later.is_empty():
		AchievementToast.defer(later)
		if _result_overlay != null:
			AchievementToast.flush_deferred(get_tree())
	if not now.is_empty():
		enqueue_step(func() -> void: AchievementToast.show_ids(get_tree(), now, AchievementToast.Placement.TOP))


## 영구 기록(PlayerSave): 특수 승리 법전으로 졸업하면 그 법전을 도감 도장으로, 놀이터(컴퓨터 대전)에서 1위면 그 불닭 난이도의 왕관·최단 라운드를 남긴다.
## 게임 규칙에는 영향이 없는 표시용 기록이다. 검사·연출 끈 판은 남기지 않는다.
func _record_meta_progress(player_id: int, rank: int) -> void:
	if state == null or not record_meta_progress:
		return
	var reason: String = str(state.rank_reasons.get(player_id, ""))
	if LawRegistry.ALL_IDS.has(reason) and PlayerSave.mark_law(reason):
		_log_line("[법전 수집] 새 도장: %s (%d/%d)" % [VictoryChecker.short_reason(StringName(reason)), PlayerSave.law_count(), LawRegistry.open_ids().size()], Color("ffd43b"))
	if rank == 1 and net == null and ai_mode:
		var level: int = _bot.difficulty if _bot != null else GameSession.bot_difficulty()
		if PlayerSave.record_buldak(level, int(state.round_number)):
			_log_line("[불닭 정복] %s 최고 기록: %d라운드" % [BotTemper.label(level), int(state.round_number)], Color("ffd43b"))


## [매치 완료] 보내기: 로컬 플레이어의 순위가 확정되는 순간(일반 완주·특수 승리) 또는 결과 화면이 뜨는 순간 중 먼저 오는 쪽에서 한 번만.
## 컴퓨터 대전에서 내가 먼저 졸업하면 봇끼리 끝까지 두는 동안 로비로 나가 버려 결과 화면(게임 종료)까지 가지 않는 경우가 많다 -> 졸업 즉시 보낸다.
## 1위의 우승 방식은 지금까지 확정된 1위 기준이다. 값이 비어 있어도 안전한 기본값으로 보낸다.
func _send_match_complete_webhook(my_rank: int) -> bool:
	if _match_complete_sent or state == null:
		return false
	_match_complete_sent = true
	var first: int = int(state.rankings[0]) if not state.rankings.is_empty() else -1
	var reason: StringName = StringName(str(state.rank_reasons.get(first, VictoryChecker.ALL_HOME)))
	var seconds: int = maxi(int((Time.get_ticks_msec() - _match_started_msec) / 1000), 0) if _match_started_msec > 0 else 0
	var nth: int = _match_number if _match_number > 0 else GameSession.match_count()
	var augments: Array[String] = []
	for name: Variant in _my_augments:
		augments.append(str(name))
	return MatchTelemetry.report_match_end(self, nth, _telemetry_mode(), int(state.round_number), seconds, maxi(my_rank, 0), reason, augments, _difficulty_report(my_rank, first))


## 플레이어 의도 수행 지표를 센다: 업기 성사 / 필살기 사용 / 카드 사용 / 법전 진행도 최대치 (판마다).
func _track_behavior(kind: StringName, data: Dictionary) -> void:
	if state == null:
		return
	match kind:
		&"move_resolved":
			if not (data.get("stacked", []) as Array).is_empty():
				var mover: PlayerPawn = state.get_pawn(int(data.get("pawn_id", -1)))
				if mover != null:
					_bump_behavior(mover.owner_id, "stacks")
		&"stack_resolved":
			if bool(data.get("stacked", false)):
				_bump_behavior(int(data.get("player_id", -1)), "stacks")
		&"skill_used":
			_bump_behavior(int(data.get("player_id", -1)), "skills")
		&"card_played":
			_bump_behavior(int(data.get("player_id", -1)), "cards")
	# 법전 진행도: 법전은 달성되면 지워지므로 이벤트마다 최대치를 기억한다 (특수 승리로 졸업하면 100%).
	for law: LawResource in state.rulebook.active_laws_queue:
		var victory: VictoryLaw = law as VictoryLaw
		if victory == null or victory.goal() <= 0:
			continue
		for player_id: int in state.player_ids:
			var pct: int = mini(roundi(100.0 * float(victory.progress(state, player_id)) / float(victory.goal())), 100)
			var entry: Dictionary = _behavior_of(player_id)
			entry["law_pct"] = maxi(int(entry["law_pct"]), pct)
	if kind == &"player_ranked" and LawRegistry.ALL_IDS.has(str(data.get("reason", ""))):
		_behavior_of(int(data.get("player_id", -1)))["law_pct"] = 100


func _behavior_of(player_id: int) -> Dictionary:
	if not _behavior.has(player_id):
		_behavior[player_id] = {"stacks": 0, "skills": 0, "cards": 0, "law_pct": 0}
	return _behavior[player_id]


func _bump_behavior(player_id: int, key: String) -> void:
	if player_id >= 1:
		var entry: Dictionary = _behavior_of(player_id)
		entry[key] = int(entry[key]) + 1


## 투표·피드백에 붙일 '나'의 행동 지표 (나가 없는 4인 수동은 빈 값). 배속은 지금 설정.
func behavior_report() -> Dictionary:
	var seat: int = _telemetry_seat()
	if seat == -1 or state == null:
		return {}
	var report: Dictionary = _behavior_of(seat).duplicate()
	report["speed"] = 1 if net != null else GameSession.game_speed
	return report


## 체감 난이도 지표: 1위 이름, 내 킬/데스, 누적 [N판 중 1위 M회] ('나'가 없는 4인 수동은 1위 이름만). 누적 기록은 이때 한 판 늘린다.
func _difficulty_report(my_rank: int, first: int) -> Dictionary:
	var report: Dictionary = {"winner": _player_name(first) if first != -1 else ""}
	var seat: int = _telemetry_seat()
	if seat == -1:
		return report
	report["kills"] = state.stat(seat, GameState.TALLY_KILLS)
	report["deaths"] = state.stat(seat, GameState.TALLY_DEATHS)
	if my_rank > 0 and MatchTelemetry.is_active():
		report.merge(GameSession.record_match_result(my_rank))
	return report


func _new_game() -> void:
	_match_complete_sent = false
	_behavior.clear()
	sweep_oneshot_fx(true)  # 다시 하기: 앞 판의 일회성 연출은 수명과 상관없이 모두 치운다
	# Initial scene entry has already selected a backdrop; an actual rematch repicks.
	if state != null and _match_background != null:
		_match_background.choose_random()
	_close_choice()
	_close_draft_overlay()
	_close_result_overlay()
	_cancel_tile_pick()
	for view: Node in _pawn_views.values():
		view.queue_free()
	for view: Node in _npc_views.values():
		view.queue_free()
	_pawn_views.clear()
	_npc_views.clear()
	_log.clear()
	if _action_log != null:
		_action_log.clear_entries()
	_divider_round = 0
	_toast_label.text = ""
	if _caption != null:
		_caption.clear()
	_dock_player = -1
	_announced_round = 0
	_announced_turn_key = ""
	_beat_until_msec = 0
	_close_reaction_popup()
	_reset_presentation()
	_capture_epoch += 1
	_capture_marks.clear()
	if _capture_cutin != null:
		_capture_cutin.cancel()
	_stage_warps = 0
	_trap_pending.clear()
	_nuke_pending.clear()
	_trap_tiles.clear()
	_fx_busy = false
	_bot.set_enabled(_bot_active())
	_presenter.cancel()
	if _draw_fx != null:
		_draw_fx.clear()
	_roll_pad.cancel_spin()
	_roll_pad.reset_revolver()
	_announcer.cancel()
	_cancel_card_drag()
	_cancel_aim()
	_close_zoom()
	_tip_end()
	_tool_board_key = ""
	_close_stack_overlay()
	_close_opening()
	_intro_pending = true  # start_game 도중의 갱신이 오프닝보다 먼저 라운드·턴 배너를 쏘지 않게 미리 켠다
	_shown_turn = -1
	_draft_summary.clear()
	_draft_banner_round = 0
	_draft_stamp_round = 0
	_draft_stamp_serial = -1
	state = null
	manager.match_rules = GameSession.match_rules()
	manager.start_game(_player_ids, _game_seed)
	state = manager.state
	_start_tool_warmup()
	_refresh_board_buttons()
	_report_match_start()
	_begin_achievements()
	for surface: MeshInstance2D in [_board_surface, _flat_board_surface]:  # 보드마다 판 바닥 그림이 다르다 (BoardSkin.surface_texture)
		if surface != null:
			surface.texture = BoardSkin.surface_texture()
	var rule_summary: String = MatchRules.summary(state.match_rules)
	if rule_summary != "":
		_log_line("[방 규칙] %s" % rule_summary, Color("63e6be"))
	_bind_state()
	_build_tiles_once()
	_build_pawn_views()
	_apply_view_mode()
	_intro_pending = true
	_start_opening.call_deferred()
	if net != null:
		_log_line("온라인 대전을 시작했습니다 (%d명). 내 차례에 직접 조작하세요." % _player_ids.size(), Color("63e6be"))
	else:
		_log_line("새 게임을 시작했습니다. 4인 핫시트: 버튼을 눌러 모든 플레이어를 번갈아 조작하세요.", Color("adb5bd"))
	_refresh_all()


func _bind_state() -> void:
	_game_started_msec = Time.get_ticks_msec()
	state.law_stat_gained.connect(func(player_id: int, key: StringName, value: int, tile: int) -> void:
		var law_id: String = str(LawFeedback.GAIN_STYLE.get(key, ["", "", ""])[2])
		if tile >= 0 and law_id != "":
			_law_cause_tiles["%d:%s" % [player_id, law_id]] = [tile]
		# 사출·처치 연출(이 신호 뒤에 늦은 단계로 들어온다)이 끝난 다음에 구슬이 날아가게 한 프레임 미뤄 큐에 넣는다
		_queue_law_gain.call_deferred(player_id, key, value, tile))
	state.pawn_stepped.connect(_on_pawn_stepped)
	state.pawn_warped.connect(_on_pawn_warped)
	state.tile_event.connect(_on_tile_event)
	state.spirit_triggered.connect(_on_spirit_triggered)
	state.pawn_warped.connect(func(pawn_id: int, _from_tile: int, to_tile: int) -> void: _note_super({"kind": "teleport", "pawn": pawn_id, "tile": to_tile}))
	state.pawn_captured.connect(_on_pawn_captured)
	state.snapshot_restored.connect(func() -> void:
		_reset_presentation()
		_capture_epoch += 1
		_capture_marks.clear()
		if _capture_cutin != null:
			_capture_cutin.cancel())
	state.pawn_teleported.connect(func(pawn_id: int, to_tile: int) -> void: _note_super({"kind": "teleport", "pawn": pawn_id, "tile": to_tile}))
	state.redistribution_started.connect(func(hand_counts: Dictionary, reference_player: int) -> void:
		_note_super({"kind":"redistribution", "hands":hand_counts.duplicate(), "reference":reference_player}))
	state.hit_undefendable.connect(func(pawn_id: int, reason: StringName) -> void:
		_undefended_reasons[pawn_id] = reason
		_log_line("[방어 불가] %s: %s" % [_pawn_name(pawn_id), str(UNDEFENDED_TEXT.get(reason, reason))], Color("ffa94d")))
	state.pawn_sent_to_start.connect(func(pawn_id: int, by_player: int) -> void:
		_note_super({"kind": "start", "pawn": pawn_id, "by": by_player})
		var victim: PlayerPawn = state.get_pawn(pawn_id)
		var blast_tile: int = int(_necklace_blast_tiles.get(pawn_id, -1))
		_necklace_blast_tiles.erase(pawn_id)
		var cause: StringName = state.take_ejection_cause(pawn_id)  # 어떤 함정에 걸렸는지 (처치 기록에 원인으로 붙인다)
		_log_line("%s 출발선으로 복귀%s" % [_pawn_name(pawn_id), "  [복수 부스터 획득: 다음 출발 +%d칸]" % _revenge_steps(victim) if victim != null and victim.revenge_boost else ""], Color("ff8787"))
		if victim == null:
			return
		if not _fx_on():
			_record_ejection(pawn_id, by_player, false, cause)
		if _alkkagi_controlled.has(pawn_id) or _train_controlled.has(pawn_id) or _nitro_victims.has(pawn_id) or _beam_victims.has(pawn_id):
			if _fx_on():
				_record_ejection(pawn_id, by_player, false, cause)
			return
		var victim_owner: int = victim.owner_id
		if by_player != victim_owner and not _is_computer_seat(victim_owner):
			_mark_spotlight()  # AI가 사람 말을 잡은 턴은 보통 속도로 보여 준다
		# 반격(거울의 힘·우노 리버스): 방어 대기 중에 막은 사람이 공격한 말을 날렸다 -> 공격자가 역으로 처치 컷인을 맞는다.
		if _fx_on() and manager.counter_pending() and by_player == int(manager.pending_counter()["victim"]) and by_player != victim_owner and not _capture_marks.has(pawn_id):
			_enqueue_reflect_cutin(pawn_id, by_player, victim_owner)
		# 실제 잡기: [방어 결정 대기 -> 컷신 -> 장외 홈런 -> 0번 복귀]를 이동·발판 연출이 모두 끝난 뒤(큐 맨 뒤)에 재생한다.
		# 방어 카드로 막았으면 컷신·홈런·처치 기록 없이 방어 이펙트만 보여 준다 (날아갔다가 돌아오는 장면을 만들지 않는다).
		# 아바타 표정은 바뀌지 않는다: 표정은 플레이어가 고른 감정 표현(이모트)으로만 바뀐다.
		var cutin_capture: bool = _capture_marks.has(pawn_id)
		_capture_marks.erase(pawn_id)
		var undefended: StringName = _undefended_reasons.get(pawn_id, &"")
		_undefended_reasons.erase(pawn_id)
		if _fx_on():
			_enqueue_counter_gate()
			_enqueue_late(func() -> void:
				if not _ejection_confirmed(pawn_id):
					_show_defended(pawn_id)
					return
				_record_ejection(pawn_id, by_player, true, cause)  # 처치 기록은 처치가 확정되고 연출이 나올 때 적는다
				if undefended != &"":
					_show_undefended_tag(pawn_id, undefended)  # UX-02: 왜 방어 팝업이 안 떴는지 (날아가기 직전, 말 위)
				if blast_tile >= 0 and _super_fx != null:
					var generation: int = _fx_generation
					await _super_fx.necklace_blast(pawn_id, blast_tile)
					if generation != _fx_generation:
						return
				await _play_capture_eject(pawn_id, by_player, victim_owner, cutin_capture, blast_tile < 0), pawn_id))
	state.revenge_boost_fired.connect(_on_revenge_boost_fired)
	state.nitro_dashed.connect(_on_nitro_dashed)
	state.leapfrog_boosted.connect(_on_leapfrog_boosted)
	state.capture_charge_started.connect(func(pawn_id: int, charge_steps: int) -> void:
		_follow_up_pawns[pawn_id] = true
		_log_line("[8번 공 돌진] %s 처치 후 +%d칸 더 굴러갑니다" % [_pawn_name(pawn_id), charge_steps], Color("ffd43b"))
		if not _fx_on():
			return
		_enqueue_after_kills(func() -> void:
			var ball: Node2D = _pawn_views.get(pawn_id)
			if ball == null or not is_instance_valid(ball):
				return
			_floating_badge(ball.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + Vector2(0, -40), "[8번 공] 처치 돌진 +%d칸!" % charge_steps, Color("ffd43b"), 30), pawn_id))
	state.dash_pad_triggered.connect(func(pawn_id: int, tile: int) -> void:
		_log_line("[부스터 발판] %s %d번 발판! +%d칸 추가 전진" % [_pawn_name(pawn_id), tile, GameData.dash_steps()], Color("63e6be"))
		var pad_pos: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(tile)
		_follow_up_pawns[pawn_id] = true  # 발판 추가 이동은 도착 칸 처치 연출 뒤에
		if not _fx_on():
			return
		_enqueue_after_kills(func() -> void:
			Sfx.play(&"dash")
			_impact_ring(pad_pos, Color("63e6be"), 46.0)
			await _await_tween(_number_pop(pad_pos + Vector2(0, -30), "부스터 발판 +%d" % GameData.dash_steps(), Color("63e6be")))))
	state.pawn_finished.connect(func(pawn_id: int) -> void:
		_note_super({"kind": "finish", "pawn": pawn_id})
		_log_line(tr_ui("log.finish", [_pawn_name(pawn_id)]), Color("69db7c"))
		var finisher: PlayerPawn = state.get_pawn(pawn_id)
		if finisher != null:
			var finisher_owner: int = finisher.owner_id
			_fx_when_announced(func() -> void:
				_profile_react(finisher_owner, true)))
	state.pawn_promoted.connect(func(pawn_id: int) -> void:
		var promoted_pawn: PlayerPawn = state.get_pawn(pawn_id)
		if promoted_pawn != null and promoted_pawn.kind == GameEnums.PawnKind.SHOGI:
			_log_line("[나리] %s 승급! 이동할 때마다 +2칸" % _pawn_name(pawn_id), Color("ff6b6b"))
			_announce_gate("기물 능력", "승급! +2칸", "", Color("ff6b6b"), null, 1.0, {"key": "promote", "sub": _pawn_name(pawn_id)})
			_fx_when_announced(func() -> void: _fx_promote(pawn_id, Color("ff4d4d")))
			_refresh_pawns()
			return
		_log_line("[승진] %s → 체스:퀸! (반환점 통과 승급)" % _pawn_name(pawn_id), Color("ffd43b"))
		_announce_gate("기물 능력", "퀸 승진!", "", Color("ffd43b"), null, 1.0, {"key": "queen", "sub": _pawn_name(pawn_id)})
		_fx_when_announced(func() -> void: _fx_promote(pawn_id, Color("ffd43b"))))
	state.domino_collapsed.connect(func(pawn_id: int, _passed: Array[int], chain: Array[int]) -> void:
		_log_line("[도미노 연쇄] %s이(가) 도미노를 밟아 함정 %d개가 연쇄 발동!" % [_pawn_name(pawn_id), chain.size()], Color("63e6be"))
		var cannon_pos: Vector2 = (_pawn_views[pawn_id] as Node2D).position if _pawn_views.has(pawn_id) else Vector2.ZERO
		_fx_when_announced(func() -> void:
			screen_shake(7.0, 0.25)
			_impact_ring(cannon_pos, Color("63e6be"), 40.0))
		_announce_gate("함정 발동", "함정 연쇄!", "", Color("63e6be"), _make_card_preview(&"TRP_05"), 1.1, {"key": "trap_chain"}))
	state.tower_struck.connect(func(tile: int, scattered: Array[Dictionary]) -> void:
		_log_line("[타로] 무너지는 탑이 %d번 타일에 벼락! 말 %d개가 흩어졌습니다" % [tile, scattered.size()], Color("ffa94d"))
		_announce_gate("타로", "타로 발동!", "", Color("ffa94d"), null, 1.2, {"key": "tarot"})
		var struck_pos: Vector2 = _tile_center(tile)
		for entry: Dictionary in scattered:
			_set_hint(int(entry["pawn_id"]), {"arc": 52.0, "peak": 1.3, "dur": 0.6, "delay": 0.35})
		_fx_when_announced(func() -> void: _impact_ring(struck_pos, Color("ffe066"), 44.0))
		_refresh_pawns())
	state.wheel_turned.connect(func(player_id: int, mine_id: int, enemy_id: int, outcome: StringName) -> void:
		if outcome == &"swap":
			_log_line("[타로] P%d의 운명의 수레바퀴: %s ↔ %s 위치 교환" % [player_id, _pawn_name(mine_id), _pawn_name(enemy_id)], Color("ffa94d"))
			_announce_gate("타로", "타로 발동!", "", Color("ffa94d"), null, 1.2, {"key": "tarot"})
		elif outcome == &"eject_place":
			_log_line("[타로] P%d의 운명의 수레바퀴: %s 장외 사출 → %s이(가) 그 자리로" % [player_id, _pawn_name(enemy_id), _pawn_name(mine_id)], Color("ffa94d"))
			_announce_gate("타로", "타로 발동!", "", Color("ffa94d"), null, 1.2, {"key": "tarot"})
			_set_hint(mine_id, {"arc": 52.0, "peak": 1.3, "dur": 0.6, "delay": 0.35})
		else:
			_log_line("[타로] 운명의 수레바퀴: %s 장외 사출" % _pawn_name(enemy_id), Color("ffa94d"))
			_announce_gate("타로", "타로 발동!", "", Color("ffa94d"), null, 1.2, {"key": "tarot"})
		_refresh_pawns())
	state.pawn_evolved.connect(func(pawn_id: int, kind: int, unit_no: int) -> void: _log_line("[진화] %s → %s" % [_pawn_name(pawn_id), PawnCatalog.unit_label(kind, unit_no)], Color("ffa94d")))
	state.pawns_stacked.connect(func(leader_id: int, member_ids: Array[int]) -> void: _log_line("%s 업기 (%d마리)" % [_pawn_name(leader_id), member_ids.size()], Color("ffd43b")))
	state.pawns_swapped.connect(func(a_id: int, b_id: int) -> void:
		_log_line("%s ↔ %s 위치 교환" % [_pawn_name(a_id), _pawn_name(b_id)], Color("ffd43b"))
		if _rift_exchange_targets.get(a_id, -1) == b_id:
			_rift_exchange_targets.erase(a_id)
			var a_at := _pawn_position(state.get_pawn(a_id))
			var b_at := _pawn_position(state.get_pawn(b_id))
			_enqueue_after_kills(_play_rift_exchange.bind(a_id, b_id, a_at, b_at), a_id)
			_enqueue_after_kills(func() -> void: pass, b_id)
		else:
			_hint_swap(a_id, b_id))
	state.pawns_castled.connect(func(a_id: int, b_id: int) -> void:
		_note_super({"kind": "castle", "a": a_id, "b": b_id})
		_hint_swap(a_id, b_id))
	state.pawn_pushed_back.connect(func(pawn_id: int, _from: int, _to: int) -> void:
		if not _fx_hints.has(pawn_id):
			_set_hint(pawn_id, {"arc": 0.0, "dur": 0.5}))
	state.passive_triggered.connect(_on_passive_triggered)
	state.necklace_exploded.connect(_on_necklace_exploded)
	# v1.1: 기억상실빔이 사출을 막았다 / 모브 큐이의 오이를 밟았다
	state.amnesia_blocked.connect(func(pawn_id: int, tile: int) -> void:
		_necklace_blast_tiles.erase(pawn_id)
		_on_passive_triggered(pawn_id, &"amnesia_block")
		_log_line("[기억상실빔] %s이(가) %d번 타일에서 사출되지 않았습니다" % [_pawn_name(pawn_id), tile], Color("b197fc"))
		_note_defense_success([pawn_id]))
	state.haunt_shifted.connect(_on_haunt_shifted)
	state.cover_applied.connect(_on_cover_applied)
	# 1.3 신규 카드: 수은 가드(보호막 생김·막음) · 이프리트의 분노(카드 소각)
	state.mercury_applied.connect(func(pawn_id: int) -> void:
		_log_line("[수은 가드] %s에 수은 보호막 (공격 카드 사출 1회 방어)" % _pawn_name(pawn_id), Color("ced4da"))
		_refresh_pawn_protection(pawn_id, true))
	state.mercury_blocked.connect(func(pawn_id: int, tile: int) -> void:
		_log_line("[수은 가드] %s이(가) %d번 타일에서 공격 카드를 막았습니다" % [_pawn_name(pawn_id), tile], Color("ced4da"))
		var guarded: PlayerPawn = state.get_pawn(pawn_id)
		if guarded != null:
			_record(guarded.owner_id, "%s 공격 카드를 막았다! (%s)" % [_bq("수은 가드"), _bq("%d번 말" % guarded.slot)], "", true)
		_refresh_pawn_protection(pawn_id, true)
		_note_defense_success([pawn_id]))
	# 1.4.0: 서버 롤백 · 핑거 스냅 · 전원 공용 손패
	state.card_rolled_back.connect(func(attacker: int, victim: int, card_id: StringName) -> void:
		var seen: bool = attacker == local_player_id or victim == local_player_id or not (ai_mode or net != null)
		var shown: String = "[%s]" % CardRegistry.get_card(card_id).display_name if seen else "카드 1장"
		_log_line("[서버 롤백] %s의 %s이(가) 덱 맨 밑으로 되돌아갔습니다" % [_player_name(victim), shown], Color("66d9e8"))
		_fx_when_announced(_play_v140_motion.bind(&"rollback", {"player": victim, "card": card_id, "reveal": seen})))
	state.finger_snapped.connect(func(burned: Dictionary) -> void:
		var total: int = 0
		for owner: Variant in burned.keys():
			total += (burned[owner] as Array).size()
		_log_line("[핑거 스냅] 딱! 손패 %d장이 재가 되어 흩어졌습니다" % total, Color("ffa94d"))
		_fx_when_announced(_play_v140_augment_effect.bind(&"snap", {"burned": burned.duplicate(true), "public": SharedHand.active(state)}))
		_record(-1, "핑거 스냅! 손패 %d장이 사라졌습니다" % total, "", true))  # 소각 장면이 스냅 소리를 정확한 시점에 낸다.
	state.shared_hand_merged.connect(func(counts: Dictionary, pool_size: int) -> void:
		_log_line("[전원 공용 손패] 모두의 손패가 공용 손패 %d장으로 합쳐졌습니다 (최대 %d장)" % [pool_size, SharedHand.POOL_LIMIT], Color("ffd43b"))
		_fx_when_announced(_play_v140_augment_effect.bind(&"shared", {"counts": counts.duplicate(true), "pool": (state.hands[state.active_players(state.player_ids)[0]] as Array).duplicate(), "order": SharedHand.worst_first(state).duplicate()})))
	state.card_burned.connect(func(player_id: int, card_id: StringName, tile: int) -> void:
		var burned_card: BaseCard = CardRegistry.get_card(card_id)
		var burned_name: String = burned_card.display_name if burned_card != null else String(card_id)
		_log_line("[이프리트의 분노] P%d의 카드 [%s]가 %d번 코너의 불꽃에 탔습니다" % [player_id, burned_name, tile], Color("ff8787"))
		_record(player_id, "%s 카드 1장이 불탔다! (%s)" % [_bq("이프리트의 분노"), _bq(burned_name)], "", true)
		if _fx_on():
			var at: Vector2 = _tile_center(tile)
			_fx_when_announced(func() -> void:
				_impact_ring(at, Color("ff6b35"), 52.0)
				_burst_shards(at, Color("ffa94d"), 16)
				if _profiles.has(player_id):
					_number_pop(_profile_center(player_id), "카드 -1!", Color("ff8787"))))
	state.penguin_flew.connect(_on_penguin_flew)
	state.mass_shifted.connect(_on_mass_shifted)
	state.tool_tricked.connect(_on_tool_tricked)
	state.board_shuffled.connect(_on_board_shuffled)
	state.hack_applied.connect(_on_hack_applied)
	state.card_drawn.connect(func(player_id: int, card_id: StringName) -> void:
		# 방해령 허리케인 포스!!가 법전에 있을 때 새 종류의 방해령을 손에 넣으면 프로필 위에 모인 종류 수가 튀어 오른다 (법전 진행도와 같은 값)
		if not _fx_on() or not HauntCommand.is_haunt(card_id) or not state.rulebook.has_law(SpecialVictory.HURRICANE_LAW) or not _profiles.has(player_id):
			return
		if (state.hands[player_id] as Array).count(card_id) != 1:
			return
		var kinds: int = HauntCommand.held_kinds(state, player_id)
		_number_pop(_profile_center(player_id), "방해령 %d/%d!" % [kinds, HauntCommand.IDS.size()], Color("b197fc") if kinds < HauntCommand.IDS.size() else Color("ffd43b")))
	state.roll_penalty_set.connect(func(player_id: int, amount: int) -> void:
		_log_line("[방해령 메죵] P%d의 다음 이동 눈금 -%d" % [player_id, amount], Color("74c0fc"))
		_record(player_id, "%s 다음 이동 눈금 -%d" % [_bq("방해령 메죵"), amount], "", true)
		if _fx_on() and _profiles.has(player_id):
			_number_pop(_profile_center(player_id), "눈금 -%d!" % amount, Color("74c0fc")))
	# 방해령 허리케인 포스!! 드로우 보정은 숨김 보정이라 로그에 알리지 않는다 (2026-11-04)
	state.bounty_claimed.connect(func(hunter: int, pawn_id: int, steps: int) -> void:
		_log_line("[현상금] P%d이(가) 수배된 %s을(를) 잡았습니다! +%d칸" % [hunter, _pawn_name(pawn_id), steps], Color("ffd43b"))
		_record(hunter, "%s 현상금 획득! 수배범 처치 → +%d칸" % [_bq("현상금 수배서"), steps], "", true)
		_refresh_bounty_marks())
	state.cucumber_given.connect(func(player_id: int, tile: int) -> void:
		_log_line("[오이] P%d이(가) %d번 타일의 오이를 밟아 [오이 카드]를 받았습니다" % [player_id, tile], Color("8ce99a"))
		_record(player_id, "오이를 밟았다! %s 획득" % _bq("오이 카드"), "", true))
	state.guard_blocked.connect(func(pawn_id: int, tile: int) -> void:
		_on_passive_triggered(pawn_id, &"knight_guard")
		_log_line("[기사의 맹세] %s이(가) %d번 타일에서 사출을 막았습니다" % [_pawn_name(pawn_id), tile], Color("4dabf7"))
		_note_defense_success([pawn_id]))
	state.shield_broken.connect(func(pawn_id: int, tile: int) -> void:
		var view := _pawn_views.get(pawn_id) as Node2D
		var box := view.get_node_or_null("Bounce/Token/CoverBox") as Sprite2D if is_instance_valid(view) else null
		if box != null:
			var at: Vector2 = get_global_transform().affine_inverse() * box.global_position
			var size: Vector2 = box.region_rect.size * box.global_scale.abs() / get_global_transform().get_scale().abs()
			_refresh_pawn_protection(pawn_id, true)
			_note_defense_success([pawn_id], false)
			_fx_when_announced(_play_expansion_card_fx.bind(&"box_break", at, at, PackedVector2Array(), size))
			return
		_refresh_pawn_protection(pawn_id, true)
		_on_passive_triggered(pawn_id, &"shield_block")
		var shield_pawn: PlayerPawn = state.get_pawn(pawn_id)
		if shield_pawn != null and shield_pawn.sub_type() != GameEnums.PawnSubType.BADUK_WHITE:
			_log_line("[보호막] %s이(가) %d번 타일에서 공격을 막고 보호막이 깨졌습니다" % [_pawn_name(pawn_id), tile], Color("4dabf7"))
		else:
			_log_line("[백돌 방어막] %s이(가) %d번 타일에서 공격을 막고 방어막이 깨졌습니다" % [_pawn_name(pawn_id), tile], Color("b197fc"))
		_note_defense_success([pawn_id])
		if _fx_on():
			_fx_when_announced(func() -> void:
				_impact_ring(_tile_center(tile) + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO), Color("e5dbff"), 30.0)
				Sfx.play(&"good")))
	state.side_collapsed.connect(func(side: int, tiles: Array[int], destroyed: int) -> void:
		_log_line("[무너지는 탑] %d번 변(%d~%d번 칸)의 설치물 %d개가 무너졌습니다" % [side + 1, tiles[0], tiles[-1], destroyed], Color("ffa94d"))
		_refresh_tiles()
		if _fx_on():
			_fx_when_announced(func() -> void:
				screen_shake(9.0, 0.3)
				for tile: int in tiles:
					_impact_ring(_tile_center(tile) + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO), Color("ffa94d"), 22.0)
				Sfx.play(&"slam")))
	state.crowbar_swung.connect(func(player_id: int, tiles: Array[int]) -> void:
		_log_line("[내 앞을 막지마!] %s이(가) %s번 칸을 휘둘렀습니다" % [_player_name(player_id), ", ".join(PackedStringArray(tiles.map(func(tile: int) -> String: return str(tile))))], Color("ffa94d"))
		_refresh_tiles())
	state.pawns_bonded.connect(func(a: int, b: int) -> void:
		_note_super({"kind": "bond", "a": a, "b": b})
		_log_line("[강제 연대책임] %s ↔ %s 일심동체!" % [_pawn_name(a), _pawn_name(b)], Color("ffa94d")))
	state.bond_resolved.connect(func(kind: StringName, pawn_id: int, partner_id: int) -> void:
		if _fx_on() and _pawn_views.has(pawn_id) and _pawn_views.has(partner_id):
			var inverse := get_global_transform().affine_inverse()
			var pulse := {"a":pawn_id,"b":partner_id,"mode":kind,"from":inverse*_pawn_views[pawn_id].global_position,"to":inverse*_pawn_views[partner_id].global_position}
			_enqueue_late(_play_bond_stage.bind(pulse),partner_id)
		var pawn: PlayerPawn = state.get_pawn(pawn_id)
		var verb: String = "함께 골인!" if kind == &"finish" else "함께 출발선으로!"
		_log_line("[강제 연대책임] %s의 짝 %s도 %s" % [_pawn_name(pawn_id), _pawn_name(partner_id), verb], Color("ffa94d"))
		if pawn != null:
			_record(pawn.owner_id, "연대책임: %s 짝 말도 %s" % [_bq("%d번 말" % pawn.slot), verb], "", true))
	state.npc_sweep_started.connect(_on_train_sweep_started)
	state.npc_swept.connect(_on_npc_swept)
	state.shield_recharged.connect(func(pawn_id: int) -> void:
		_refresh_pawn_protection(pawn_id)
		_log_line("[백돌 방어막] %s의 방어막이 다시 차올랐습니다" % _pawn_name(pawn_id), Color("b197fc")))
	state.trap_defused.connect(func(tile: int, id: String, pawn_id: int) -> void:
		_on_passive_triggered(pawn_id, &"sweeper_defuse")
		_log_line("[지뢰찾기] %s이(가) %d번 타일의 %s을(를) 해체하고 카드 1장!" % [_pawn_name(pawn_id), tile, _attachment_name(id)], Color("63e6be"))
		var sweeper: PlayerPawn = state.get_pawn(pawn_id)
		if sweeper != null:
			_record(sweeper.owner_id, "%d번 타일의 %s 해체! (카드 1장)" % [tile, _bq(_attachment_name(id))])
		_refresh_tiles())
	state.attachment_triggered.connect(func(tile: int, id: String, pawn_id: int, _cutscene: StringName) -> void:
		var trapped: PlayerPawn = state.get_pawn(pawn_id)
		if trapped != null:
			var trapped_owner: int = trapped.owner_id
			var trap_ejected: bool = not trapped.has_left_start  # 출발선으로 날린 함정은 사출 연출이 끝난 뒤에 반응한다 (_play_capture_eject)
			var trap_pos: Vector2 = _tile_center(tile)
			# 순서: 함정이 터진다(충격) -> 잠깐 뒤 프로필 반응 -> 그 뒤 말이 날아간다 (_fx_hint_bonus)
			_fx_hint_bonus = maxf(_fx_hint_bonus, 0.4)
			if id == "TRP_11":
				_fx_when_announced(_play_v140_trap.bind(&"reverse", tile, pawn_id))
			if id == "TRP_12":  # 위장 해제 후 에루가 튀어나온다. 설치할 때는 상대에게 정체를 누설하지 않는다.
				_fx_when_announced(_play_mimic_trap.bind(trap_pos))
			elif id == "TRP_13":
				_fx_when_announced(_play_v140_trap.bind(&"emp", tile, pawn_id))
			_fx_when_announced(func() -> void:
				if id not in ["TRP_09", "TRP_11", "TRP_12", "TRP_13"]:
					Sfx.play(&"trap")
					screen_shake(8.0, 0.25)
					_impact_ring(trap_pos, Color("ff6b6b"), 56.0)
					_burst_shards(trap_pos, Color("ff8787"), 14)
				if not trap_ejected:
					get_tree().create_timer(0.25).timeout.connect(func() -> void:
						_profile_react(trapped_owner, false)))
		_log_line("[설치물] %d번 타일 %s 발동! (%s)" % [tile, _attachment_name(id), _pawn_name(pawn_id)], Color("ff6b6b"))
		if trapped != null:
			if _is_human_seat(trapped.owner_id):
				_mark_spotlight()  # 사람 말이 함정을 밟은 턴은 보통 속도
			_record(trapped.owner_id, "%s 밟음! (%d번 타일, %s)" % [_bq(_attachment_name(id)), tile, _bq("%d번 말" % trapped.slot)])
		if id != "TRP_05":  # 도미노는 연쇄 알림을 먼저 띄운다.
			_announce_gate("함정 발동", "함정 발동!", "", Color("ff6b6b"), _make_card_preview(StringName(id)) if CardRegistry.DECK_COMPOSITION.has(StringName(id)) else null, 1.1, {"key": "trap", "sub": _pawn_name(pawn_id)})
		if id == "TRP_09":
			_fx_when_announced(_play_sugarcane_fx.bind(tile, true)))
	# 중립 기물이 사라질 때는 알림 카드를 띄우지 않는다: 엔진이 즉시 내는 신호라 진행 중인 다른 연출(처치·이동) 사이에 끼어들었다.
	# 결과는 [중립 기물 이동] 카드·달리기·처치 컷인과 기록(로그)으로 이미 보인다.
	state.npc_vanished.connect(func(_npc_id: int, tile: int) -> void:
		_log_line("[중립 기물] %d번 타일에서 사라졌습니다" % tile, Color("fa5252")))
	state.attachment_placed.connect(func(tile: int, id: String, owner_id: int) -> void:
		_note_super({"kind": "place", "tile": tile, "id": id})
		if id.begins_with("TRP") and _fx_on():
			# 카드를 먼저 보여 준 뒤 발판이 짙은 보라색으로 깜빡이며 나타난다.
			_trap_pending[tile] = true
			var generation: int = _fx_generation
			_fx_when_announced(func() -> void:
				if id in ["TRP_11", "TRP_12", "TRP_13"]:
					for installed: TileAttachment in state.board.get_tile(tile).attachments:
						if installed.attachment_id == id and installed.owner_id == owner_id:
							await _play_v140_motion(&"place", {"player": owner_id, "tile": tile, "prop": _trap_icon(installed)})
							break
					if generation != _fx_generation: return
					_trap_pending.erase(tile)
					_refresh_tiles()
					return
				_trap_pending.erase(tile)
				_refresh_tiles()
				if id == "TRP_09":
					for attachment: TileAttachment in state.board.get_tile(tile).attachments:
						if attachment.attachment_id == id and attachment.owner_id == owner_id and _trap_known(attachment):
							await _play_sugarcane_fx(tile)
							return
				_tile_glow(tile)
				_impact_ring(_tile_center(tile) + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO), Color("7b2cbf"), 26.0)
				Sfx.play(&"trap_set")
				_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(350.0 * _motion_pace())))  # 깜빡임을 볼 틈: 다음 알림은 그 뒤에
			if _draft_in_progress() and not _draft_deferred.is_empty():
				_draft_deferred[-1]["trap_tile"] = tile
		_log_line("P%d가 %d번 타일에 [%s]을(를) 설치했습니다" % [owner_id, tile, "뒷면 카드" if id.begins_with("TRP") and not MatchRules.trap_reveal(state) else _attachment_name(id)], Color("adb5bd"))
		_refresh_tiles())
	state.card_drawn.connect(func(player_id: int, card_id: StringName) -> void:
		if not _fx_on():
			return
		if state.draw_source_pawn != -1 and _fly_card_from_pawn(player_id, card_id, state.draw_source_pawn):
			return
		_fly_drawn_card(player_id, card_id))
	state.card_drawn.connect(func(player_id: int, _card_id: StringName) -> void: _log_line("[카드] P%d 생떼 카드 1장 획득" % player_id, Color("ffa94d")))  # 뽑은 카드는 비공개
	state.card_stolen.connect(func(player_id: int, card_id: StringName) -> void:
		_steal_from = player_id  # 바로 뒤의 카드 획득은 이 사람 프로필에서 날아온다
		_log_line("P%d의 카드 [%s]를 도적이 빼앗았습니다" % [player_id, _card_name(card_id)], Color("ff6b6b")))
	state.card_peeked.connect(_on_card_peeked)
	for starter: Variant in state.start_tools:  # 랜덤 도구 스타트 (1.4.0 M5): 판 시작에 각자 받은 도구를 알린다
		_log_line(L10n.tf("[랜덤 도구 스타트] %s: %s", [_player_name(int(starter)), L10n.t((state.tools[int(starter)] as BaseJudgmentTool).display_name)]), Color("ffd43b"))
	state.npc_spawned.connect(func(npc_id: int, tile: int) -> void:
		var spawned: NeutralNPC = state.get_npc(npc_id)
		if spawned != null and spawned.is_beam():
			_log_line("롤링 양성자빔이 %d번 타일에 내려앉았습니다. 3라운드 동안 라운드가 끝날 때마다 무작위 방향으로 3~5칸 미끄러지며 지나는 칸의 말과 함정을 전부 태웁니다." % tile, Color("da77f2"))
		elif spawned != null and spawned.is_truck():
			_log_line("이세계 트럭이 %d번 타일에 나타났습니다! 라운드가 끝날 때마다 3칸 질주하며 부딪힌 적 말을 출발선으로 보내고, 그 상대에게 카드 1장을 줍니다." % tile, Color("74c0fc"))
			_fx_when_announced(_play_v140_truck_arrival.bind(npc_id, tile))
		elif spawned != null and spawned.is_top():
			_log_line("황금장방형 팽이가 %d번 타일에 소환되었습니다." % tile, Color("ffd36b"))
			var at: Vector2 = _tile_center(tile) + _pawn_layer.position
			_fx_when_announced(_play_expansion_card_fx.bind(&"top", at, at))
		else:
			_log_line("중립 기물이 %d번 타일에 소환되었습니다. 라운드마다 1~3칸 이동하고, 적 말을 잡으면 처치하고 퇴장합니다." % tile, Color("fa5252"))
		_refresh_all()
		if spawned != null and spawned.is_truck() and _fx_on():
			var waiting: Node2D = _npc_views.get(npc_id)
			if is_instance_valid(waiting):
				waiting.set_meta("npc_run", true)
				waiting.set_meta("card_arrival", true)
				waiting.hide())
	state.rulebook.law_added.connect(_on_law_added)
	state.rulebook.law_removed.connect(func(law: LawResource) -> void:
		_log_line("[법전] 교칙 파기: %s" % law.law_name, Color("ff8787"))
		_record(-1, "[color=#ff8787][lb]법전] %s 파기[/color]" % _bb(law.law_name), "", true)  # 그 라운드 마지막 처치 기록보다 먼저 찍히지 않게
		_refresh_laws())
	state.rulebook.law_applied.connect(_on_law_applied)


# ---------------------------------------------------------------------------
# UI 구성
# ---------------------------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_match_background = MATCH_BACKGROUND_SCRIPT.new()
	_match_background.name = "MatchBackground"
	_match_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_match_background)

	# 보드판 받침: 화면 정중앙의 둥근 판
	var plate := Panel.new()
	_plate = plate
	plate.position = PLATE_POS
	plate.size = PLATE_SIZE
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(plate)
	_flat_board_surface = BoardSkin.make_surface()
	_flat_board_surface.position = -PLATE_POS
	plate.add_child(_flat_board_surface)
	_board_layer = Control.new()
	_board_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_board_layer)
	# 기울인 시점의 보드 면(사다리꼴)과 그림자: 타일·선보다 아래에 깔린다.
	_board_soft_shadow = SoftShadow.new()  # HUD-03 (HANDOFF-059): 보드가 탁자 위에 놓인 듯 번지는 접촉 그림자
	_board_soft_shadow.name = "BoardSoftShadow"
	_board_soft_shadow.offset = Vector2(0, 24)
	_board_soft_shadow.color = Color(0.16, 0.09, 0.03, 0.5)
	_board_soft_shadow.spread = 26.0
	_board_soft_shadow.steps = 6
	_board_layer.add_child(_board_soft_shadow)
	_board_shadow = FlatPolygon.new()
	_board_shadow.color = Color(0.30, 0.19, 0.08, 0.85)  # 보드 옆면 두께 (갈색 나무)
	_board_shadow.visible = false
	_board_layer.add_child(_board_shadow)
	_board_surface = BoardSkin.make_surface()
	_board_surface.visible = false
	_board_layer.add_child(_board_surface)
	_board_edge = Line2D.new()
	_board_edge.width = 1.0
	_board_edge.default_color = Color("5da530", 0.35)
	_board_edge.closed = true
	_board_edge.visible = false
	_board_layer.add_child(_board_edge)
	_pawn_layer = Node2D.new()
	add_child(_pawn_layer)
	# 1.01 특수 승리 시각 피드백: 보드 위 마커(말보다 위) + 화면 위 구슬·배너 레이어
	var law_fx_screen := CanvasLayer.new()
	law_fx_screen.name = "LawFeedbackScreen"
	law_fx_screen.layer = 58
	add_child(law_fx_screen)
	_law_fx = LawFeedback.new()
	_law_fx.setup(self, law_fx_screen)
	add_child(_law_fx)

	_build_toast_label()
	_build_profiles()
	_build_law_board()
	_build_action_log()
	_build_tool_board()
	_build_status_strip()
	_build_augment_timeline()
	_build_action_bar()
	_build_dock()
	_build_pawn_dock()
	_build_emote_row()
	_build_direction_icons()
	_build_center_banner()
	_build_roll_fx()
	_build_drawers()
	_build_menu()
	_build_drop_zone()
	_build_aim_layer()
	_build_train_stage()
	_build_hover_tip()
	var capture_layer := CanvasLayer.new()
	capture_layer.name = "CapturePresentation"
	capture_layer.layer = 60
	add_child(capture_layer)
	_capture_cutin = CaptureCutin.new()
	_capture_cutin.name = "CaptureCutin"
	capture_layer.add_child(_capture_cutin)
	_debug_enabled = debug_requested()
	_debug_toggle.visible = _debug_enabled
	_register_layout()
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()
	_apply_avatars()
	# 이 판에 앉지 않은 자리의 프로필은 숨긴다 (온라인 2~3인 대전).
	for seat: int in PLAYER_IDS:
		if not _player_ids.has(seat):
			(_profiles[seat]["panel"] as Control).visible = false
	if GameSession.net_active:
		# 온라인에서는 새 게임·모드 전환·치트(상태를 직접 바꿔 판이 어긋난다)를 쓸 수 없다.
		for control: Control in [_mode_toggle, _new_game_button, _debug_toggle, _debug_box]:
			control.visible = false


## 상단 중앙 리본 배너(슬림): 라운드 / 현재 턴 / 진행 방향 한 줄. 이벤트는 중앙 알림과 전체 로그가 맡는다.
## 어느 묶음에 속하는지 등록해 둔다: 0 왼쪽 / 1 가운데(보드) / 2 오른쪽. 기준 위치(base)에 묶음 오프셋을 더해 배치한다.
func _register_layout() -> void:
	_layout_entries.clear()
	var left: Array = [_law_panel]
	var center: Array = [_dir_left, _dir_right, _board_layer, _pawn_layer, _dock, _drop_zone, _pick_banner, _pick_cancel, _roll_button, _roll_pad, _gun_row, _stage_yacht, _stage_blackjack, _stage_pinball, _danger_label, _pawn_bar, _augment_timeline]
	var right: Array = [_tool_board, _action_row, _hand_stack, _emote_row, _menu_button, _speed_quick, _debug_box, _log_panel]
	for index: int in PLAYER_IDS.size():
		var player_id: int = PLAYER_IDS[index]
		var panel: Control = _profiles[player_id]["panel"]
		match seat_anchor_of(player_id):
			SEAT_LEFT, SEAT_TOP: left.append(panel)
			_: right.append(panel)
	for node: Variant in left:
		_layout_entries.append({"node": node, "base": (node as CanvasItem).position, "group": 0})
	for node: Variant in center:
		_layout_entries.append({"node": node, "base": (node as CanvasItem).position, "group": 1})
	for node: Variant in right:
		_layout_entries.append({"node": node, "base": (node as CanvasItem).position, "group": 2})
	# 배경 위 플레이트는 _build_ui에서 만든 지역 변수라 보드 레이어 쪽에서 함께 옮긴다.


## 창이 디자인 크기(1366x768)보다 넓거나 높으면 남는 공간을 묶음별로 나눠 쓴다: 왼쪽 묶음은 왼쪽 끝, 오른쪽 묶음은 오른쪽 끝에 붙고 보드는 가운데에 선다. 세로는 모두 가운데 정렬.
func _apply_layout() -> void:
	# 창이 없는 환경(헤드리스 테스트)에서는 창 크기가 0이라 디자인 크기를 그대로 쓴다.
	var window_size: Vector2i = DisplayServer.window_get_size()
	layout_for(get_viewport_rect().size if window_size.x > 0 and window_size.y > 0 else DESIGN_SIZE)


## 주어진 화면 크기에 맞춰 묶음 배치를 적용한다 (테스트가 여러 비율을 직접 넣어 볼 수 있다).
func layout_for(viewport_size: Vector2) -> void:
	var extra: Vector2 = Vector2(maxf(viewport_size.x - DESIGN_SIZE.x, 0.0), maxf(viewport_size.y - DESIGN_SIZE.y, 0.0))
	_off_left = Vector2(0.0, extra.y / 2.0)
	_off_center = Vector2(extra.x / 2.0, extra.y / 2.0)
	_off_right = Vector2(extra.x, extra.y / 2.0)
	if _hand_stack != null:
		_hand_stack.set_meta("touch_pad", 0.0)  # 아래 배치가 위치를 기준값으로 되돌리므로 터치 여백은 다시 적용한다
		_hand_stack.size.y = HAND_STACK_SIZE.y
	for entry: Dictionary in _layout_entries:
		var node: CanvasItem = entry["node"]
		if node == null or not is_instance_valid(node):
			continue
		var offset: Vector2 = [_off_left, _off_center, _off_right][int(entry["group"])]
		node.position = (entry["base"] as Vector2) + offset
	if _hand_stack != null and state != null and manager != null:
		_apply_touch_layout()
	if _plate != null:
		_plate.position = PLATE_POS + _off_center
	if _drop_zone != null:
		var drop_bounds: Rect2 = _board_rect()
		_drop_zone.position = drop_bounds.position
		_drop_zone.size = drop_bounds.size
	if _action_log != null:
		_action_log.place(ACTION_LOG_POS + _off_left)
	if _announcer != null:
		_announcer.center = _board_center()
	if _presenter != null:
		_presenter.center = _board_center() + Vector2(0, -40)
		_presenter.toss_board_outline = BoardSkin.outline(_surface_project, _off_center)
	if _draw_fx != null:
		_layout_card_deck()
	if _train_stage != null and _train_stage.mode!=&"idle":
		_train_camera_step()
		_train_stage.sync_projection()
	if _card_zoom_on:
		_apply_card_zoom(_alkkagi_camera)  # 배치가 보드 층 자리를 되돌려도 당겨 본 판은 그대로
		if _card_view_on and _presenter != null:
			_presenter.center = _card_table_center()
		if _card_mat != null and is_instance_valid(_card_mat):
			_card_mat.mat_center = _card_table_center()


## 보드 한가운데의 화면 좌표 (창 비율 오프셋 포함).
func _board_center() -> Vector2:
	return BOARD_ORIGIN + Vector2(BOARD_SIZE, BOARD_SIZE) / 2.0 + _off_center


## Place the pile beside the lower-right board edge, clear of tiles and dock.
func _layout_card_deck() -> void:
	if _draw_fx == null:
		return
	var center: Vector2 = _board_center()
	var direction := Vector2(1.0,0.52).normalized()
	var outline: PackedVector2Array = BoardSkin.outline(_surface_project,_off_center)
	var rim: Vector2 = center+direction*330.0
	for index: int in outline.size():
		var hit: Variant = Geometry2D.segment_intersects_segment(center,center+direction*2000.0,outline[index],outline[(index+1)%outline.size()])
		if hit != null:
			rim = hit
			break
	_draw_fx.deck_position = rim+direction*100.0
	_draw_fx.reveal_position = center+Vector2(0,-15)
	_draw_fx.place_deck()


## 상단 리본은 없앴다: 현재 턴은 프로필의 밝기·강조선, 라운드는 중앙 알림이 알려 준다. 로그 문구만 받는 숨김 라벨만 남긴다.
func _build_toast_label() -> void:
	_toast_label = _make_label("", MobileSupport.text_px(11), Color("ffe8a3"))
	_toast_label.visible = false
	add_child(_toast_label)
	_caption = EventCaption.new()
	_caption.position = Vector2((1366.0 - EventCaption.WIDTH) * 0.5, 66.0)  # 증강 타임라인(위쪽 6~63) 바로 아래
	_caption.z_index = 40
	add_child(_caption)


## 화면 네 모서리의 미니멀 프로필 카드: 좌측 84x84 아바타 액자, 우측 상단 닉네임(+카드 수), 우측 하단 2x2 기물 상태 슬롯.
## 슬롯은 배경·테두리만으로 [대기(어두운 회색) / 출전(플레이어 색) / 완주(황금빛 ★)]를 구분한다.
func _build_profiles() -> void:
	for player_id: int in PLAYER_IDS:
		var color: Color = PLAYER_COLORS[player_id]
		var anchor: StringName = seat_anchor_of(player_id) if _player_ids.has(player_id) else SEAT_LEFT
		var big: bool = anchor == SEAT_ME
		var card_size: Vector2 = ME_PROFILE_SIZE if big else PROFILE_SIZE
		var slot_size: float = ME_SLOT_SIZE if big else PAWN_SLOT_SIZE
		var panel := PanelContainer.new()
		panel.position = SEAT_POSITIONS[anchor]
		panel.custom_minimum_size = card_size
		panel.size = card_size
		panel.pivot_offset = card_size / 2.0
		add_child(panel)
		# HUD-01 (1.4.0 · HANDOFF-059): 크림 카드 + 플레이어 색 머리띠(흰 굵은 닉네임 · [증강] · 손패 칩) + 그 아래 아바타 · 말 칸
		var card_column := VBoxContainer.new()
		card_column.name = "ProfileColumn"
		card_column.add_theme_constant_override("separation", 0)
		card_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(card_column)
		var header := PanelContainer.new()
		header.name = "ProfileHeader"
		header.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var band := _style(color.darkened(0.08), Color(0, 0, 0, 0), 0, 12, 0, 0)
		band.corner_radius_bottom_left = 0
		band.corner_radius_bottom_right = 0
		band.content_margin_left = 10
		band.content_margin_right = 6
		band.content_margin_top = 2
		band.content_margin_bottom = 2
		header.add_theme_stylebox_override("panel", band)
		card_column.add_child(header)
		var body := MarginContainer.new()
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side: String in ["left", "right", "top", "bottom"]:
			body.add_theme_constant_override("margin_" + side, 5)
		card_column.add_child(body)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10 if big else 6)  # 좁은 프로필 카드에서 이름 칸을 조금 더 넓게
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(row)

		# 아바타 칸: 사도 Spine/스프라이트 시트가 들어갈 자리 (에셋이 없으면 좌석 글자 + 감정 이름)
		var avatar := AvatarSlot.new()
		avatar.icon_border = false  # 게임 화면은 좌석 색 테두리를 쓴다
		avatar.setup(player_id, color, ME_AVATAR_SIZE if big else AVATAR_SIZE)
		avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER  # 칸이 카드 높이만큼 길쭉하게 늘어나지 않게 정사각형으로 둔다
		row.add_child(avatar)
		var target_mark := AGITATION_MARK.new()
		target_mark.name = "AgitationMark"
		target_mark.hide()
		avatar.add_child(target_mark)
		var place_target_mark := func() -> void:
			target_mark.position = Vector2(avatar.size.x - 12.0, 12.0)
		avatar.resized.connect(place_target_mark)
		place_target_mark.call()

		var right := VBoxContainer.new()
		right.add_theme_constant_override("separation", 6 if big else 4)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(right)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header.add_child(top)
		var name_label := _make_label("플레이어 %d" % player_id, MobileSupport.text_px(18 if big else 15, 20), Color.WHITE)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # 긴 이름은 뚝 잘리지 않고 …로 줄인다
		name_label.add_theme_color_override("font_outline_color", color.darkened(0.55))
		name_label.add_theme_constant_override("outline_size", 4)
		top.add_child(name_label)
		# [증강]: 이 플레이어의 보유 증강·기물·판정 도구 요약 (올리면 미리 보기, 누르면 고정). 머리띠 위의 작은 크림 알약
		var info_button: Button = _make_button("증강", Callable(), 11 if not big else 12, Color("fff8e7"), 4)
		for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			var pill: StyleBoxFlat = _style(Color("fff8e7") if state_name != "hover" else Color("ffffff"), color.darkened(0.3), 1, 10, 0, 0)
			pill.content_margin_left = 6
			pill.content_margin_right = 6
			info_button.add_theme_stylebox_override(state_name, pill)
		for font_state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			info_button.add_theme_color_override(font_state, Color("5c3a00"))
		info_button.add_theme_constant_override("outline_size", 0)
		info_button.name = "ProfileInfo"
		info_button.focus_mode = Control.FOCUS_NONE
		info_button.custom_minimum_size = Vector2(40 if not big else 46, 20 if not big else 24)
		info_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		info_button.pressed.connect(func() -> void: _tip_toggle(info_button, _fill_profile_tip.bind(player_id)))
		_bind_tip(info_button, _fill_profile_tip.bind(player_id))
		top.add_child(info_button)
		var hand_pips := HBoxContainer.new()  # 손패 수는 글자(x3) 대신 카드 뒷면 칩 개수로 보여 준다
		hand_pips.add_theme_constant_override("separation", 1)  # 손패 상한이 늘어도 이름 칸을 밀어내지 않게 촘촘히
		hand_pips.alignment = BoxContainer.ALIGNMENT_END
		hand_pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hand_pips.mouse_filter = Control.MOUSE_FILTER_PASS
		for _i: int in GameEnums.MAX_HAND_SIZE + UtilityAugments.HAND_EXPAND_MAX:  # 에심당 뽈사탕으로 늘어난 상한까지
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(4, 12) if not big else Vector2(8, 14)  # 좁은 칩: 손패가 많아도 이름 칸을 덜 밀어낸다
			pip.pivot_offset = pip.custom_minimum_size / 2.0
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pip.add_theme_stylebox_override("panel", _style(Color("ffd43b"), Color("fff3bf"), 1, 2, 0, 0))
			pip.visible = false
			hand_pips.add_child(pip)
		top.add_child(hand_pips)
		var slot_container: Container
		if big:
			var line := HBoxContainer.new()
			line.add_theme_constant_override("separation", 6)
			slot_container = line
		else:
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 4)
			grid.add_theme_constant_override("v_separation", 4)
			slot_container = grid
		slot_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right.add_child(slot_container)
		var slots: Array[Dictionary] = []
		for slot: int in range(1, GameEnums.PAWNS_PER_PLAYER + 1):
			var cell: Control = slot_container
			if big:
				# 칸 아래에 그 기물의 필살기 버튼이 붙는다 (필살기가 있는 기물만 보인다).
				var column := VBoxContainer.new()
				column.add_theme_constant_override("separation", 3)
				column.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slot_container.add_child(column)
				cell = column
			var icon := PanelContainer.new()
			icon.custom_minimum_size = Vector2(slot_size, slot_size)
			icon.mouse_filter = Control.MOUSE_FILTER_STOP
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", -2)
			box.alignment = BoxContainer.ALIGNMENT_CENTER
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon.add_child(box)
			var letter := _make_label("", 20 if big else 16, Color("f1f3f5"))
			letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(letter)
			var status := _make_label("", 9, Color("f1f3f5"))
			status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			status.mouse_filter = Control.MOUSE_FILTER_IGNORE
			status.visible = true
			box.add_child(status)
			icon.gui_input.connect(_on_pawn_icon_input.bind(icon, player_id * 10 + slot))
			cell.add_child(icon)
			if big:
				var skill_button: Button = _make_button(tr_ui("btn.skill"), _on_skill_pressed.bind(slot - 1), 13, Color("c77d0a"), 6)
				skill_button.custom_minimum_size = Vector2(slot_size, 30)
				skill_button.focus_mode = Control.FOCUS_NONE
				skill_button.add_theme_color_override("font_color", Color("fff9db"))
				skill_button.add_theme_color_override("font_outline_color", Color("5c3a00"))
				skill_button.add_theme_constant_override("outline_size", 3)
				skill_button.visible = false
				skill_button.mouse_entered.connect(_on_pawn_slot_hover.bind(slot - 1))
				skill_button.mouse_exited.connect(_on_pawn_slot_unhover.bind(skill_button))
				cell.add_child(skill_button)
				_skill_buttons.append(skill_button)
			slots.append({"panel": icon, "letter": letter, "status": status})
		_profiles[player_id] = {
			"panel": panel,
			"name": name_label,
			"hand_pips": hand_pips,
			"slots": slots,
			"avatar": avatar,
			"agitation_mark": target_mark,
			"anchor": anchor,
		}
		panel.resized.connect(_fit_profile_to_seat.bind(panel, anchor))
		_fit_profile_to_seat(panel, anchor)


## Preserve seat margins when avatar/skill content grows, and enlarge inward.
func _fit_profile_to_seat(panel: Control, anchor: StringName) -> void:
	var nominal: Vector2 = ME_PROFILE_SIZE if anchor == SEAT_ME else PROFILE_SIZE
	var base: Vector2 = SEAT_POSITIONS[anchor]
	var right_edge: bool = anchor in [SEAT_ME, SEAT_RIGHT]
	var bottom_edge: bool = anchor in [SEAT_ME, SEAT_TOP]
	if right_edge:
		base.x -= maxf(0.0,panel.size.x-nominal.x)
	if bottom_edge:
		base.y -= maxf(0.0,panel.size.y-nominal.y)
	panel.pivot_offset = Vector2(panel.size.x if right_edge else 0.0, panel.size.y if bottom_edge else 0.0)
	var offset := Vector2.ZERO
	for entry: Dictionary in _layout_entries:
		if entry["node"] == panel:
			entry["base"] = base
			offset = [_off_left,_off_center,_off_right][int(entry["group"])]
			break
	panel.position = base+offset


## 좌석의 아바타 id: 온라인은 로비에서 정한 값(컴퓨터는 좌석별 고정), 훈련은 내가 고른 것(컴퓨터는 좌석별 고정).
func _avatar_for(player_id: int) -> StringName:
	var chosen: Array[StringName] = []
	var mine: StringName = AvatarCatalog.sanitize(GameSession.avatar_id)
	if net != null:
		for seat: int in _player_ids:
			if GameSession.net_avatars.has(seat):
				chosen.append(AvatarCatalog.sanitize(GameSession.net_avatars[seat]))
		if GameSession.net_avatars.has(player_id):
			return AvatarCatalog.sanitize(GameSession.net_avatars[player_id])
	elif player_id == local_player_id:
		return mine
	else:
		chosen.append(mine)
	return AvatarCatalog.bot_avatar(player_id, chosen)


func _apply_avatars() -> void:
	# 이번 판에 앉지 않은 사도의 그림·자세는 캐시에서 내린다 (여러 판을 이어 하면 판마다 다른 사도가 쌓였다)
	var seated: Array = []
	for player_id: int in PLAYER_IDS:
		if _player_ids.has(player_id):
			seated.append(_avatar_for(player_id))
	TextureCache.forget_under(AvatarSlot.AVATAR_DIR, seated.map(func(id: StringName) -> String: return AvatarSlot.character_path(id)))
	AvatarCombatArt.retain(seated)
	# 웹: 이 판에 앉은 아바타의 애니메이션 묶음을 내 것부터 뒤에서 받는다 (인트로·첫 드래프트 동안 도착)
	if _player_ids.has(local_player_id):
		AvatarPacks.request(_avatar_for(local_player_id), true)
	for player_id: int in PLAYER_IDS:
		if _player_ids.has(player_id):
			(_profiles[player_id]["avatar"] as AvatarSlot).set_character(_avatar_for(player_id))
			AvatarPacks.request(_avatar_for(player_id))
	# 전투 자세(1024px 두 장씩, 한 장에 약 30ms)는 판을 여는 순간에 몰아 읽지 않고 한가할 때 하나씩 읽는다. 그 전에 쓰이면 그때 읽는다.
	_combat_art_warm = AvatarCombatArt.pending(seated)
	_combat_art_cooldown = COMBAT_ART_GAP


## 플레이어의 아바타가 감정을 보인다 (에셋이 있으면 그 애니메이션, 없으면 자리표시자 연출).
func _avatar_react(player_id: int, new_emotion: AvatarSlot.Emotion, seconds: float = 1.4, spread: bool = false) -> void:
	var card: Dictionary = _profiles.get(player_id, {})
	if card.is_empty() or not _player_ids.has(player_id):
		return
	(card["avatar"] as AvatarSlot).react(new_emotion, seconds, spread)


## 좌측 중앙 '엘리아스 중앙 법전' 위젯: 둥근 카드형 슬롯 4개를 만들고, 이 판에 걸 수 있는 법전 수만큼만 보인다 (빈 슬롯은 점선 테두리, 활성 교칙은 명패).
func _build_law_board() -> void:
	var panel := PanelContainer.new()
	_law_panel = panel
	panel.position = Vector2(SAFE_MARGIN, 190)
	panel.custom_minimum_size = Vector2(300, 0)
	panel.scale = Vector2(0.78, 0.78)  # 넓어진 마름모의 왼쪽 꼭짓점과 겹치지 않게 줄여 둔다
	panel.add_theme_stylebox_override("panel", UiSkin.panel())
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var law_title := _make_label(tr_ui("law.board_title"), MobileSupport.text_px(16, 20), Color.WHITE)
	UiSkin.title(law_title)
	box.add_child(law_title)
	for slot: int in GameEnums.MAX_LAWS:
		var slot_panel := PanelContainer.new()
		slot_panel.custom_minimum_size = Vector2(280, 66)
		box.add_child(slot_panel)
		var dash := DashedBorder.new()
		slot_panel.add_child(dash)
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 8)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(inner)
		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(36, 36)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", _style(COLOR_GOLD, Color("fff3bf"), 2, 18, 0, 0))
		inner.add_child(badge)
		var badge_label := _make_label("", 14, Color("2b2100"))
		badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(badge_label)
		var text_box := VBoxContainer.new()
		text_box.add_theme_constant_override("separation", 0)
		text_box.alignment = BoxContainer.ALIGNMENT_CENTER
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(text_box)
		var name_label := _make_label("", MobileSupport.text_px(14), UiSkin.INK)
		name_label.clip_text = true
		text_box.add_child(name_label)
		var desc_label := _make_label("", MobileSupport.text_px(12), UiSkin.SOFT)
		desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_label.max_lines_visible = 2
		desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_box.add_child(desc_label)
		# [달성 임박!]: 슬롯 오른쪽 위 (PanelContainer가 크기 플래그대로 모서리에 붙인다)
		var near := _make_label("[달성 임박!]", MobileSupport.text_px(13), Color.WHITE)
		near.name = "LawNearBadge"
		near.size_flags_horizontal = Control.SIZE_SHRINK_END
		near.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var near_box := StyleBoxFlat.new()
		near_box.bg_color = Color("e03131")
		near_box.set_corner_radius_all(8)
		near_box.set_content_margin_all(3)
		near_box.content_margin_left = 6
		near_box.content_margin_right = 6
		near.add_theme_stylebox_override("normal", near_box)
		near.add_theme_color_override("font_outline_color", Color("5c0a0a"))
		near.add_theme_constant_override("outline_size", 3)
		near.mouse_filter = Control.MOUSE_FILTER_IGNORE
		near.visible = false
		near.z_index = 6  # 위 슬롯 테두리보다 앞에
		# 겹침 조율 ⓐ: 배지를 슬롯 위 테두리 밖으로 올려 법전 이름 줄을 비운다. 컨테이너가 자식 크기를 강제하므로
		# 빈 Control(슬롯을 덮는 판)을 하나 끼우고 그 위에 자유 배치한다.
		var near_holder := Control.new()
		near_holder.name = "LawNearHolder"
		near_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_panel.add_child(near_holder)
		near_holder.add_child(near)
		near_holder.resized.connect(_place_law_near.bind(near))
		_law_near.append(near)
		_law_near_tweens.append(null)
		# 내 달성도 [ 4 / 6 킬 ]: 슬롯 오른쪽에 큼직하게
		var progress := _make_label("", MobileSupport.text_px(15), Color("fff3bf"))
		progress.name = "LawProgress"
		progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		progress.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		progress.custom_minimum_size = Vector2(86, 30)
		progress.size_flags_vertical = Control.SIZE_SHRINK_END  # 위쪽 모서리는 [달성 임박!] 배지 자리
		var progress_box := StyleBoxFlat.new()
		progress_box.bg_color = Color("2b3a55")
		progress_box.set_corner_radius_all(10)
		progress_box.set_content_margin_all(4)
		progress.add_theme_stylebox_override("normal", progress_box)
		progress.add_theme_color_override("font_outline_color", Color("101626"))
		progress.add_theme_constant_override("outline_size", 3)
		progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
		progress.visible = false
		inner.add_child(progress)
		_law_progress.append(progress)
		_law_badge_state.append(0)
		_bind_tip(slot_panel, _fill_law_tip.bind(_law_slots.size()))
		_law_slots.append(slot_panel)
		_law_labels.append(name_label)
		_law_descs.append(desc_label)
		_law_badges.append(badge)
		_law_badge_labels.append(badge_label)
		_law_dashes.append(dash)


## 우측 중앙 판정 도구 카드(고정 210x250 세로형): 상단에 48x48 심볼 + 도구 이름, 가운데에 전진 규칙 한두 줄만 크게.
func _build_tool_board() -> void:
	_tool_board = PanelContainer.new()
	_tool_board.position = Vector2(1144, 172)
	_tool_board.custom_minimum_size = Vector2(210, 0)
	_tool_board.size = Vector2(210, 140)
	_tool_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_board.add_theme_stylebox_override("panel", UiSkin.panel())
	add_child(_tool_board)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_board.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_tool_icon = PanelContainer.new()
	_tool_icon.custom_minimum_size = Vector2(48, 48)
	_tool_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_tool_icon)
	_tool_icon_label = _make_label("", 26, Color("ffffff"))
	_tool_icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_icon_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tool_icon_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_icon.add_child(_tool_icon_label)
	_tool_icon_art = AugmentArt.make_texture(null, 48.0)
	_tool_icon_art.visible = false
	_tool_icon.add_child(_tool_icon_art)
	_tool_title = _make_label("", 17, COLOR_GOLD)
	_tool_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tool_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tool_title.custom_minimum_size = Vector2(120, 48)
	head.add_child(_tool_title)
	var center := VBoxContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 8)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(center)
	_tool_main = _make_label("", MobileSupport.text_px(14), UiSkin.INK)
	_tool_main.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_main.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tool_main.custom_minimum_size = Vector2(184, 0)
	center.add_child(_tool_main)
	_tool_sub = _make_label("", MobileSupport.text_px(12), UiSkin.GREEN)
	_tool_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tool_sub.custom_minimum_size = Vector2(184, 0)
	center.add_child(_tool_sub)
	_tool_scroll = ScrollContainer.new()
	_tool_scroll.name = "ToolRulesScroll"
	_tool_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(_tool_scroll)
	_tool_body = VBoxContainer.new()
	_tool_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_body.add_theme_constant_override("separation", 8)
	_tool_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_scroll.add_child(_tool_body)
	_tool_rules = VBoxContainer.new()
	_tool_rules.add_theme_constant_override("separation", 2)
	_tool_rules.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tool_body.add_child(_tool_rules)
	_tool_note = _make_label("", MobileSupport.text_px(12), UiSkin.SOFT)
	_tool_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tool_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tool_note.custom_minimum_size = Vector2(184, 0)
	_tool_body.add_child(_tool_note)
	_tool_toggle = _make_button("▼ 상세 족보", _on_tool_toggle_pressed, 12, Color("5da530"), 8)
	_tool_toggle.custom_minimum_size = Vector2(184, 26)
	if MobileSupport.touch_mode():  # 폰: 손가락 높이로
		_tool_toggle.custom_minimum_size.y = MobileSupport.TOUCH_BUTTON_HEIGHT
		_tool_toggle.add_theme_font_size_override("font_size", 14)
	_tool_toggle.focus_mode = Control.FOCUS_NONE
	box.add_child(_tool_toggle)


func _on_tool_toggle_pressed() -> void:
	_tool_expanded = not _tool_expanded
	_apply_tool_expand()
	_tool_board.reset_size()
	_place_action_row_below_tool_card()


## 판정 도구 카드는 화면 우측 중앙(세로 중심 384)을 기준으로 앉고, 펼치면 위아래로 늘어나되 안전 구역(_tool_card_bottom) 안에 머문다. 멈추기·패스 버튼 행은 카드 바로 아래에 붙는다.
func _place_action_row_below_tool_card(settle: bool = true) -> void:
	var bottom: float = _tool_card_bottom()
	var top: float = _tool_card_top()
	_fit_tool_rules(bottom - top)
	var height: float = maxf(_tool_board.size.y, _tool_board.get_combined_minimum_size().y)
	if settle:
		_replace_action_row_next_frame.call_deferred(height)  # 글이 줄바꿈되며 카드 높이가 늦게 정해지는 언어(일본어)에서 버튼 행이 겹치지 않게 한 번 더 맞춘다
	var top_y: float = clampf(TOOL_CARD_CENTER_Y - height / 2.0, top, maxf(bottom - height, top))
	_set_layout_base(_tool_board, Vector2(1144, top_y))
	_set_layout_base(_action_row, Vector2(1134, top_y + height + 8.0))
	# 접힌 카드의 버튼 행이 [감정 표현] 자리까지 내려오면 그 버튼을 아래로 비킨다 (족보를 펼친 동안에는 감정 표현을 숨긴다)
	var row_bottom: float = top_y + height + 8.0 + (_action_row_height() + 6.0 if _action_row_height() > 0.0 else 0.0)
	var emote_y: float = 538.0 if MobileSupport.touch_mode() else 554.0
	_set_layout_base(_emote_row, Vector2(1030.0, minf(maxf(emote_y, row_bottom + 4.0), 604.0)))
	_apply_layout_now()


## 카드 아래 버튼 행이 실제로 차지하는 높이 (보이는 버튼이 없으면 0).
func _action_row_height() -> float:
	if not _action_row.visible or not _action_row.get_children().any(func(child: Node) -> bool: return child is CanvasItem and (child as CanvasItem).visible):
		return 0.0
	return maxf(_action_row.size.y, 32.0)


## 판정 도구 카드가 올라갈 수 있는 가장 위 y (기준 해상도): 우상단 프로필의 실제 높이(손패·터치에 따라 112보다 크다)와 차례일 때 커지는 만큼까지 비킨다.
func _tool_card_top() -> float:
	var top: float = TOOL_CARD_TOP
	for player_id: int in _profiles:
		var panel: Control = _profiles[player_id]["panel"] as Control
		if panel.visible and _profiles[player_id]["anchor"] == SEAT_RIGHT:
			top = maxf(top, SEAT_POSITIONS[SEAT_RIGHT].y + panel.size.y * PROFILE_TURN_SCALE + 4.0)
	return top


## 판정 도구 카드가 내려올 수 있는 가장 아래 y (기준 해상도): 접힌 손패 위 8px, 버튼 행이나 공용 손패 안내가 떠 있으면 그 위까지.
func _tool_card_bottom() -> float:
	var bottom: float = TOOL_CARD_BOTTOM_TOUCH if MobileSupport.touch_mode() else TOOL_CARD_BOTTOM
	var notice: Control = get_node_or_null("SharedHandNotice") as Control
	if notice != null and notice.visible:
		bottom = minf(bottom, notice.position.y - _off_right.y - 8.0)
	if _action_row_height() > 0.0:
		bottom -= _action_row_height() + 8.0
	return bottom


## 카드가 limit보다 커질 때만 족보 본문을 스크롤로 줄인다: 이름 줄과 [▲ 접기]는 늘 보인다.
func _fit_tool_rules(limit: float) -> void:
	_tool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tool_scroll.custom_minimum_size.y = 0.0
	_tool_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var full: float = _tool_board.get_combined_minimum_size().y
	if _tool_scroll.visible and full > limit:
		var body: float = _tool_scroll.get_combined_minimum_size().y
		_tool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_tool_scroll.custom_minimum_size.y = maxf(body - (full - limit), 40.0)
		_tool_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	_tool_board.reset_size()


func _replace_action_row_next_frame(previous_height: float) -> void:
	if not is_instance_valid(_tool_board):
		return
	_tool_board.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(_tool_board):
		return
	_fit_tool_rules(_tool_card_bottom() - _tool_card_top())
	var height: float = maxf(_tool_board.size.y, _tool_board.get_combined_minimum_size().y)
	if absf(height - previous_height) > 0.5:
		_place_action_row_below_tool_card(false)


## 상세 족보(규칙표·메모)는 펼쳤을 때만 보이고, 족보가 없는 도구는 토글 버튼도 숨긴다.
func _apply_tool_expand() -> void:
	var has_rules: bool = _tool_rules.get_child_count() > 0
	_tool_toggle.visible = has_rules
	_tool_toggle.text = "▲ 접기" if _tool_expanded else "▼ 상세 족보"
	_tool_rules.visible = has_rules and _tool_expanded
	_tool_note.visible = has_rules and _tool_expanded and _tool_note.text != ""
	_tool_scroll.visible = _tool_rules.visible
	_refresh_emote_row()


## 화면 위쪽 가운데에 증강 타임라인을 둔다 (왼쪽 [피드백]과 오른쪽 [언어] 버튼 사이).
func _build_augment_timeline() -> void:
	_augment_timeline = AugmentTimeline.new()
	_augment_timeline.position = Vector2((DESIGN_SIZE.x - _augment_timeline.size.x) * 0.5, 4.0)
	_augment_timeline.z_index = 1
	add_child(_augment_timeline)
	_phase_badge = PhaseBadge.new()
	_phase_badge.z_index = 1
	_phase_badge.hide()
	add_child(_phase_badge)
	_hero_counter = HeroStepCounter.new()
	_hero_counter.z_index = 70  # 판 위 도구 연출보다 위, 확인 창(우선 레이어)보다는 아래
	add_child(_hero_counter)


## 증강 타임라인을 지금 라운드에 맞춘다. 판이 끝났거나 증강이 꺼진 판(검사용)에서는 숨긴다.
func _refresh_augment_timeline() -> void:
	if _augment_timeline == null or manager == null or state == null:
		return
	if _phase_badge != null:
		_phase_badge.visible = not manager.is_game_over and state.round_number >= 1
		if _phase_badge.visible:
			_phase_badge.refresh(state.round_number, _reverse_round_visible())
	var show: bool = manager.draft_enabled and not manager.is_game_over and state.round_number >= 1
	_augment_timeline.visible = show
	if not show:
		return
	# 이번 라운드가 증강 라운드이고 아직 고르는 중이면 [이번 라운드 증강!], 다 골랐으면 다음 증강을 가리킨다.
	var pending_now: bool = AugmentTimeline.is_draft_round(state.round_number) and (manager.current_state == TurnManager.State.PHASE_ROUND_START or _draft_in_progress())
	_augment_timeline.refresh(state.round_number, pending_now, PacingDirector.HARD_CAP_ROUND, _fx_on())


## 보드 아래 한 줄 상태 띠: 단계 / 안내 문구 / 이동 대기열. (개입 카드 탭이 뜨면 그 자리를 양보한다.)
func _build_status_strip() -> void:
	_status_strip = HBoxContainer.new()
	_status_strip.position = Vector2(283, 590)
	_status_strip.size = Vector2(800, 24)
	_status_strip.add_theme_constant_override("separation", 10)
	_status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_strip.visible = false  # 긴 안내문은 화면에서 걷어냈다 (문구는 내부에서만 갱신)
	add_child(_status_strip)
	_phase_label = _make_label("", MobileSupport.text_px(13), COLOR_GOLD)
	_status_strip.add_child(_phase_label)
	_hint_label = _make_label("", MobileSupport.text_px(12), Color("a5d8ff"))
	_hint_label.clip_text = true
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_strip.add_child(_hint_label)
	_queue_label = _make_label("", 11, Color("adb5bd"))
	_status_strip.add_child(_queue_label)
	_pick_banner = _make_label("", MobileSupport.text_px(13), Color("63e6be"))
	_pick_banner.position = Vector2(423, 74)
	_pick_banner.size = Vector2(400, 26)
	_pick_banner.custom_minimum_size = Vector2(400, 0)
	_pick_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # UX-06: 둘째 줄에 [제외 칸] 조건
	_pick_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pick_banner.add_theme_stylebox_override("normal", _style(Color("0b3b33"), Color("63e6be"), 2, 8, 0, 3))
	_pick_banner.visible = false
	add_child(_pick_banner)
	# UX-06: 고르는 동안 [취소(Esc)]를 고정으로 둔다 (터치 기기는 Esc 표기 없이 [취소])
	_pick_cancel = _make_button(tr_ui("btn.cancel") + ("" if MobileSupport.is_touch_device() else " (Esc)"), _on_pick_cancel_pressed, 12, Color("5c2b2b"), 8)
	_pick_cancel.position = Vector2(831, 58)
	_pick_cancel.size = Vector2(108, 30)
	_pick_cancel.visible = false
	_pick_cancel.z_index = 25
	add_child(_pick_cancel)
	# 상단에는 [메뉴] 버튼 하나만 둔다. 새 게임·모드·치트·전체 로그·설정·나가기는 메뉴 안에 있다 (_build_menu).
	_new_game_button = _make_button("새 게임", _new_game, 12, Color("3b4766"), 8)
	_menu_button = _make_button(tr_ui("btn.menu"), _toggle_menu, 13, Color("3b4766"), 8)
	_menu_button.position = Vector2(1270, 10)
	_menu_button.size = Vector2(84, 32)
	_menu_button.tooltip_text = tr_ui("btn.menu_tip")
	add_child(_menu_button)
	# UX-10 (HANDOFF-096): 메뉴를 열지 않고 한 번에 1x → 2x → 3x → 1x. 온라인 대전은 1x 고정이라 숨긴다.
	_speed_quick = _make_button("", _on_speed_quick_pressed, 14, Color("3b4766"), 8)
	_speed_quick.name = "SpeedQuickButton"
	_speed_quick.focus_mode = Control.FOCUS_NONE
	_speed_quick.position = Vector2(1194, 10)
	_speed_quick.size = Vector2(68, 32)
	add_child(_speed_quick)
	_refresh_speed_button()
	if MobileSupport.touch_mode():
		_apply_touch_top_bar()


## 터치 기기: 위쪽 [메뉴] 버튼을 손가락 크기로 키운다 (기준 84x32 -> 124x48, 프로필 패널 위 여백 안에서).
func _apply_touch_top_bar() -> void:
	var height: float = MobileSupport.TOUCH_BUTTON_HEIGHT
	var right: float = 1366.0 - SAFE_MARGIN + 4.0
	_menu_button.size = Vector2(124, height)
	_menu_button.position = Vector2(right - 124.0, 3)
	_menu_button.add_theme_font_size_override("font_size", 17)
	MobileSupport.touch_button(_menu_button, height)
	_speed_quick.size = Vector2(96, height)
	_speed_quick.position = Vector2(_menu_button.position.x - 8.0 - 96.0, 3)  # (1130, 3)
	_speed_quick.add_theme_font_size_override("font_size", 19)
	MobileSupport.touch_button(_speed_quick, height)


## 우측 중앙의 큼직한 둥근 [굴리기] 버튼(모두의 마블 방식)과 그 아래의 멈추기·개입 패스·폭탄 떠넘기기 버튼.
func _build_action_bar() -> void:
	_roll_button = _make_button(tr_ui("btn.roll"), _on_roll_pressed, 24, Color("2b8a3e"), 60)
	_attach_gauge(_roll_button)  # 꾹 누르면 파워 게이지 (주사위·윷·친치로·핀볼)
	_roll_button.position = Vector2(623, 320)
	_roll_button.size = Vector2(120, 120)
	_roll_button.custom_minimum_size = Vector2(120, 120)
	_roll_button.z_index = 31  # Ready actions stay legible above the table-side deck (30).
	_apply_round_button_style(_roll_button, Color("2b8a3e"))
	_roll_button.tooltip_text = "한 번 누르면 굴러갑니다 (스페이스 키도 동일)"
	add_child(_roll_button)
	# 2026-11-03 개선: 내 차례에 쓸 수 있는 필살기·카드가 있으면 화면 위쪽에 한 줄로 알린다 (굴리기 버튼 아래의 큰 안내 상자는 없앴다).
	# 필살기 버튼은 내 프로필·기물 독에서 금색으로 두근거리므로 여기서는 알려만 주고 누르는 버튼은 두지 않는다.
	_skill_hint = PanelContainer.new()
	_skill_hint.name = "ReadyNotice"
	_skill_hint.add_theme_stylebox_override("panel", _style(Color(0.1, 0.07, 0.0, 0.88), Color("ffd43b"), 2, 14, 6, 4))
	_skill_hint.visible = false
	_skill_hint.z_index = 30
	_skill_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var notice_label: Label = _make_label("", 16, Color("ffe066"))
	notice_label.name = "ReadyNoticeText"
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notice_label.add_theme_constant_override("outline_size", 4)
	notice_label.add_theme_color_override("font_outline_color", Color("3d2a00"))
	_skill_hint.add_child(notice_label)
	add_child(_skill_hint)
	# 룰렛(원판을 잡고 돌리기)과 러시안 룰렛(방아쇠 당기기)은 굴리기 버튼 대신 같은 자리의 직접 조작 패드를 쓴다.
	_roll_pad = RollPad.new()
	_roll_pad.position = Vector2(583, 250)  # 마름모 보드 한가운데 (패드 중심 = (683, 335)); 크게 보이도록 켤 때 1.9배로 키운다
	_roll_pad.spin_released.connect(_on_pad_spin_released)
	_roll_pad.trigger_pulled.connect(_on_pad_trigger_pulled)
	_roll_pad.preparation_finished.connect(_refresh_controls)
	add_child(_roll_pad)
	_build_hammer_panel()
	# 러시안 룰렛은 [발사]와 [정지] 두 버튼만 쓴다 (정지 버튼은 룰렛을 쓸 때만 이 줄로 옮겨 온다).
	# UX-10: 위에 [발사], 아래에 [정지]. [정지]는 해적·악어·탄산과 같은 자리(STOP_SPOT)에 온다.
	_gun_row = VBoxContainer.new()
	_gun_row.position = STOP_SPOT.position - Vector2(0.0, GUN_FIRE_HEIGHT + 10.0)
	_gun_row.size = Vector2(STOP_SPOT.size.x, GUN_FIRE_HEIGHT + 10.0 + STOP_SPOT.size.y)
	_gun_row.alignment = BoxContainer.ALIGNMENT_END
	_gun_row.add_theme_constant_override("separation", 10)
	_gun_row.visible = false
	add_child(_gun_row)
	_fire_button = _make_button("발사", _on_pad_trigger_pulled, 24, Color("c92a2a"), 16)
	_fire_button.custom_minimum_size = Vector2(STOP_SPOT.size.x, GUN_FIRE_HEIGHT)
	_gun_row.add_child(_fire_button)
	var action_row := HFlowContainer.new()
	_action_row = action_row
	action_row.position = Vector2(1134, 440)
	action_row.size = Vector2(220, 30)
	action_row.alignment = FlowContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("h_separation", 6)
	action_row.add_theme_constant_override("v_separation", 4)
	add_child(action_row)
	_stop_button = _make_button("멈추고 이동 확정", _on_stop_pressed, 13, Color("37506b"), 12)
	_stop_button.custom_minimum_size = Vector2(150, 30)
	action_row.add_child(_stop_button)
	_skip_button = _make_button("개입 패스", _on_skip_pressed, 13, Color("7a4a14"), 12)
	_skip_button.custom_minimum_size = Vector2(100, 30)
	action_row.add_child(_skip_button)


## 둥근 큰 버튼 스타일 (일반/호버/눌림/비활성): 두꺼운 테두리와 그림자로 눌러 보고 싶게 만든다.
func _apply_round_button_style(button: Button, _base: Color) -> void:
	ROLL_BUTTON_SKIN.apply(button, _city_buttons())


## 하단 정중앙 TCG 스타일 카드 독. 카드는 _refresh_hands()가 채운다.
func _build_dock() -> void:
	_dock = Control.new()
	_dock.position = Vector2(250, 648)
	_dock.size = Vector2(860, 108)
	_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dock)
	_hand_stack = Control.new()
	_hand_stack.name = "HandStack"
	_hand_stack.position = HAND_STACK_POS
	_hand_stack.size = HAND_STACK_SIZE
	_hand_stack.mouse_filter = Control.MOUSE_FILTER_STOP
	_hand_stack.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hand_stack.gui_input.connect(_on_hand_stack_input)
	add_child(_hand_stack)


## 주사위/판정 결과를 보드 한가운데에 크게 띄우는 배너.
func _build_center_banner() -> void:
	_center_banner = PanelContainer.new()
	_center_banner.visible = false
	_center_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_banner.add_theme_stylebox_override("panel", _style(Color("101626"), COLOR_GOLD, 4, 20, 22, 18))
	add_child(_center_banner)
	_center_label = _make_label("", 30, Color("ffffff"))
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_label.add_theme_constant_override("outline_size", 6)
	_center_label.add_theme_color_override("font_outline_color", Color("0d1018"))
	_center_banner.add_child(_center_label)


## 메뉴에서 열리는 오버레이 서랍 두 개(치트/디버그, 전체 로그)와 그 열기 버튼.
func _build_drawers() -> void:
	# 열기 버튼은 메뉴 안에 놓인다 (_build_menu가 부모를 정한다).
	_debug_toggle = _make_button("치트 / 디버그", _on_debug_toggle_pressed, 13, Color("4a3a66"), 8)
	_log_toggle = _make_button("상세 로그 (개발용)", _on_log_toggle_pressed, 13, Color("2f4a66"), 8)

	var debug_drawer: Dictionary = _make_drawer("치트 / 디버그", _on_debug_toggle_pressed)
	_debug_box = debug_drawer["panel"]
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	(debug_drawer["body"] as VBoxContainer).add_child(scroll)
	var debug_content: VBoxContainer = _build_debug_panel()
	debug_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(debug_content)

	var log_drawer: Dictionary = _make_drawer("상세 로그 (개발용)", _on_log_toggle_pressed)
	_log_panel = log_drawer["panel"]
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.scroll_following = true
	_log.fit_content = false
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.add_theme_font_size_override("normal_font_size", 12)
	(log_drawer["body"] as VBoxContainer).add_child(_log)


## 우측에서 열리는 오버레이 서랍 틀. 기본은 숨김이다.
func _make_drawer(title: String, close_callback: Callable) -> Dictionary:
	var panel := PanelContainer.new()
	panel.position = Vector2(922, 44)
	panel.custom_minimum_size = Vector2(436, 716)
	panel.size = Vector2(436, 716)
	panel.visible = false
	panel.add_theme_stylebox_override("panel", _style(Color("131826"), COLOR_PANEL_EDGE, 3, 16, 24, 12))
	add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title_label := _make_label(title, 16, COLOR_GOLD)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	header.add_child(_make_button("닫기", close_callback, 12, Color("5c2b2b"), 8))
	return {"panel": panel, "body": body}


func _build_debug_panel() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var law_buttons := HFlowContainer.new()
	law_buttons.add_theme_constant_override("h_separation", 4)
	law_buttons.add_theme_constant_override("v_separation", 3)
	box.add_child(law_buttons)
	law_buttons.add_child(_make_label("교칙 추가(테스트):", 12, Color("868e96")))
	for law_id: String in LawRegistry.ALL_IDS:
		var sample: LawResource = LawRegistry.create(law_id)
		var law_button: Button = _make_button("%s %s" % [law_id.trim_prefix("LAW_"), sample.law_name], _on_add_law_pressed.bind(law_id), 11)
		law_button.tooltip_text = "[%s] %s\n%s\n(작동 시점: %s)" % [law_id, sample.law_name, sample.description, sample.trigger_timing]
		law_buttons.add_child(law_button)
	var debug_row := HFlowContainer.new()
	debug_row.add_theme_constant_override("h_separation", 6)
	debug_row.add_theme_constant_override("v_separation", 3)
	box.add_child(debug_row)
	debug_row.add_child(_make_label("현재 플레이어 판정 도구:", 12, Color("868e96")))
	_tool_option = OptionButton.new()
	_tool_option.custom_minimum_size = Vector2(190, 0)
	for tool_id: StringName in ToolRegistry.ALL_IDS:
		_tool_option.add_item(ToolRegistry.create(tool_id).display_name)
	_tool_option.item_selected.connect(_on_tool_selected)
	debug_row.add_child(_tool_option)
	debug_row.add_child(_make_label("카드 지급:", 12, Color("868e96")))
	_card_option = OptionButton.new()
	_card_option.custom_minimum_size = Vector2(190, 0)
	for card_id: StringName in CardRegistry.all_ids():
		_card_option.add_item("%s %s" % [card_id, CardRegistry.get_card(card_id).display_name])
		_card_option.set_item_metadata(_card_option.item_count - 1, card_id)
	debug_row.add_child(_card_option)
	debug_row.add_child(_make_button("현재 플레이어에게", _on_grant_card_pressed, 12))
	# 이 화면은 판 시작(GameState가 고른 보드를 적용) 전에 만들어진다: 지난 판이 정령산이면 BoardSpec에 빵집 칸이 없으므로 고정 칸 번호를 쓴다
	var thief_tile: int = 13
	debug_row.add_child(_make_button("도적 소환(%d번)" % thief_tile, _on_spawn_npc_pressed.bind(GameEnums.NpcBehavior.CHASE_NEAREST, thief_tile), 12))
	debug_row.add_child(_make_button("와구와구 유령 소환(%d번)" % BoardSpec.halfway_tile, _on_spawn_npc_pressed.bind(GameEnums.NpcBehavior.PATROL_REVERSE, BoardSpec.halfway_tile), 12))
	_timer_check = CheckBox.new()
	_timer_check.text = "제한 시간 사용"
	_timer_check.toggled.connect(func(enabled: bool) -> void: manager.set_process(enabled))
	debug_row.add_child(_timer_check)
	return box


static func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	_restyle_label(label, text, font_size, color)
	return label


## 라벨의 글·크기·색을 바꾼다 (새 라벨과 풀에서 다시 쓰는 라벨이 같은 모습이 되게).
static func _restyle_label(label: Label, text: String, font_size: int, color: Color) -> void:
	font_size = FontSizes.snap(font_size)  # 표준 크기로 (글꼴이 크기마다 글리프를 굽는다)
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if font_size <= SMALL_TEXT_MAX:
		label.add_theme_font_override("font", SMALL_FONT)  # 작은 글자는 ONE Mobile POP이 뭉개져 보여 또렷한 고딕으로
	else:
		label.remove_theme_font_override("font")


func _make_section(text: String) -> Label:
	return _make_label(text, 13, Color("74c0fc"))


## 화면 문구 (content_trickcal/data/ui_strings.csv). 지금 언어의 번역이 없으면 한국어로 돌아간다 (L10n).
static func tr_ui(key: String, args: Array = []) -> String:
	return L10n.tr_ui(key, args)


func _phase_name(phase: int) -> String:
	return tr_ui(PHASE_KEYS[phase]) if PHASE_KEYS.has(phase) else ""


func _make_button(text: String, callback: Callable, font_size: int, base_color: Color = Color("3b4766"), radius: int = 8) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", font_size)
	_apply_button_style(button, base_color, radius)
	Sfx.bind_button(button)
	if callback.is_valid():
		button.pressed.connect(callback)
	return button


func _city_buttons() -> bool:
	var rules: Dictionary = state.match_rules if state != null else GameSession.match_rules()
	return bool(BoardCatalog.def_of(rules.get("board", BoardCatalog.DEFAULT_ID)).get("city_buttons", false))


## Only the round roll control follows the board palette.
func _refresh_board_buttons() -> void:
	set_meta("button_board_theme", _city_buttons())
	if _roll_button != null:
		ROLL_BUTTON_SKIN.apply(_roll_button, _city_buttons())


## 둥근 모서리·테두리가 있는 게임풍 버튼 스타일 (일반/호버/눌림/비활성).
func _apply_button_style(button: Button, base_color: Color, _radius: int) -> void:
	var is_action: bool = base_color.g > base_color.r * 1.2 and base_color.g > base_color.b
	UiSkin.button(button, is_action)


## 둥근 모서리·테두리·그림자가 있는 패널 스타일.
static func _style(bg: Color, border: Color = Color(0, 0, 0, 0), border_width: int = 0, radius: int = 10, shadow: int = 0, margin: int = 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(margin)
	if shadow > 0:
		box.shadow_color = Color(0, 0, 0, 0.5)
		box.shadow_size = shadow
		box.shadow_offset = Vector2(0, 3)
	return box


## 개발용 실행 인자 --debug 가 있는가 (웹 주소 ?debug=1 은 더 이상 받지 않는다: 테스터가 쉽게 켜지 않게).
static func debug_requested() -> bool:
	return OS.get_cmdline_user_args().has("--debug")


## 치트를 켜고 끄는 비밀 입력: 게임 메뉴를 연 채로 ↑↑↓↓←→←→BA (키 사이 1.5초 안).
const CHEAT_SEQUENCE: Array[int] = [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
const CHEAT_KEY_GAP_MSEC: int = 1500


## 메뉴가 열려 있을 때만 키를 모아 비밀 입력이 끝까지 맞으면 치트를 켜고 끈다. 마지막 키를 먹었으면 true.
func _track_cheat_sequence(event: InputEvent) -> bool:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return false
	if not _menu_is_open() or net != null:
		_cheat_keys.clear()
		return false
	var now: int = Time.get_ticks_msec()
	if now - _cheat_key_msec > CHEAT_KEY_GAP_MSEC:
		_cheat_keys.clear()
	_cheat_key_msec = now
	_cheat_keys.append(int(key_event.keycode))
	if _cheat_keys.size() > CHEAT_SEQUENCE.size():
		_cheat_keys = _cheat_keys.slice(_cheat_keys.size() - CHEAT_SEQUENCE.size())
	if _cheat_keys != CHEAT_SEQUENCE:
		return false
	_cheat_keys.clear()
	toggle_debug_access()
	return true


## 비밀 입력이 끝나면 치트/디버그 메뉴 항목을 켜고 끈다 (온라인 대전에서는 쓸 수 없다). 켜면 디버그 서랍도 바로 연다.
func toggle_debug_access() -> void:
	if net != null:
		return
	_debug_enabled = not _debug_enabled
	_debug_toggle.visible = _debug_enabled
	_debug_box.visible = _debug_enabled
	if _debug_enabled:
		if _achievements != null:
			_achievements.taint()  # Q4: 디버그 패널을 한 번이라도 켠 판은 도전과제에서 뺀다
		_log_panel.visible = false
		_show_top_toast("치트/디버그 켜짐 (메뉴에서도 열 수 있어요)")
	else:
		_show_top_toast("치트/디버그 꺼짐")


func _on_debug_toggle_pressed() -> void:
	_log_panel.visible = false
	_debug_box.visible = not _debug_box.visible


func _on_log_toggle_pressed() -> void:
	_debug_box.visible = false
	_log_panel.visible = not _log_panel.visible


# ---------------------------------------------------------------------------
# 보드 / 말 그리기
# ---------------------------------------------------------------------------

## 타일 번호 -> 0~1 정규화 좌표 (BoardLayout과 같은 좌표계: 우하단 0번에서 반시계로 한 변 BoardSpec.side칸).
static func tile_norm(index: int) -> Vector2:
	return BoardLayout.tile_norm(index)


## 평면 정규화 좌표(0~1) -> 화면 좌표. 탑뷰는 그대로 펴고, 기울인 시점은 세로를 누르고 위쪽(먼 쪽)을 좁혀 원근을 준다. 규칙·좌표는 평면 그대로이고 이 함수만 시점을 안다.
func _project(norm: Vector2) -> Vector2:
	return _surface_project(BoardSkin.track(norm))


## Artwork, tile footprints and pawn trajectories use one shared plane.
## 평면 좌표(0~1)를 45도 돌려 마름모로 세운다 (두 시점 모두 같은 마름모, 시점은 보드 면·그림자·말 높이만 다르다).
func _surface_project(norm: Vector2) -> Vector2:
	var center: Vector2 = BOARD_ORIGIN + Vector2(BOARD_SIZE, BOARD_SIZE) / 2.0
	var offset: Vector2 = norm - Vector2(0.5, 0.5)
	var rotated := Vector2((offset.x - offset.y) * 0.70710678, (offset.x + offset.y) * 0.70710678)
	return (center + Vector2(rotated.x * DIAMOND_KX, rotated.y * DIAMOND_KY)).lerp(center+offset*500.0,_alkkagi_camera)


## 마름모에는 원근 크기 차이가 없다.
func _depth_scale(_norm_y: float) -> float:
	return 1.0


func _tile_center(index: int) -> Vector2:
	return _project(tile_norm(index))


## 점프 코너의 화살표가 가리킬 타일. LAW_01 중에는 점프가 막혀 바로 다음 칸을 가리킨다.
func _jump_arrow_target(index: int) -> int:
	if not BoardSpec.jump_corner_targets.has(index):
		return -1
	if state != null and state.rulebook.has_law("LAW_01"):
		return index + 1
	return BoardSpec.jump_corner_targets[index]


## 타일 하나를 현재 시점에 맞게 놓는다 (위치·원근 크기·세로 압축, 글자는 되돌려 찌그러지지 않게).
func _place_tile(index: int) -> void:
	var tile: BoardSkin.Tile = _tile_views[index]
	var span: float = BOARD_SIZE
	# 회전한 직사각형 발판의 바깥 사각형 크기 (가로·세로 변 합 x 0.707 x 마름모 배율)
	var footprint: Vector2 = tile.data.footprint as Vector2
	tile.size = Vector2(DIAMOND_KX, DIAMOND_KY) * (footprint.x + footprint.y) * 0.70710678 + Vector2.ONE * 8.0
	tile.pivot_offset = tile.size / 2.0
	tile.position = _tile_center(index) - tile.size / 2.0
	var depth: float = 1.0
	var squash: float = 1.0
	tile.scale = Vector2.ONE
	var target: int = _jump_arrow_target(index)
	tile.arrow_target = target
	var direction: Vector2 = (tile_norm(target) - tile_norm(index)).normalized() if target >= 0 else BoardSkin.forward_world(index)
	tile.configure(_surface_project, BoardSkin.track(tile_norm(index)), span, _depth_scale(BoardSkin.track(tile_norm(index)).y), direction)
	tile.set_dash(BoardSpec.dash_tiles.has(index), _tile_center((index + 1) % BoardSpec.tile_count) - _tile_center(index))
	for child: Control in [_highlights.get(index), _pick_marks.get(index)]:
		if child != null:
			child.size = tile.size
	_place_feast_gauge(index)
	for label: Label in [_tag_labels.get(index), _tile_marks.get(index)]:
		if label != null:
			label.pivot_offset = label.size / 2.0
			label.scale = Vector2(1.0, 1.0 / squash)


## 시점을 바꾼다 (게임 설정에서 언제든). 타일·선·보드 면·말·받침을 다시 놓는다.
func set_view_mode(mode: int) -> void:
	if mode == view_mode and not _track_lines.is_empty():
		return
	view_mode = mode
	GameSession.view_mode = mode
	_apply_view_mode()


func _apply_view_mode(refresh_pawns: bool = true) -> void:
	if _presenter != null:
		_presenter.toss_board_outline = BoardSkin.outline(_surface_project, _off_center)
	_layout_card_deck()
	var tilt: bool = true  # 마름모 보드는 항상 보드 면 메시로 그린다 (평면 받침 판은 쓰지 않는다)
	if _plate != null:
		_plate.visible = false
	if _board_surface != null:
		BoardSkin.update_surface(_board_surface, _surface_project)
		BoardSkin.update_surface(_flat_board_surface, _surface_project)
		var corners: PackedVector2Array = BoardSkin.outline(_surface_project)
		_board_surface.visible = tilt
		_board_edge.points = corners
		_board_edge.visible = tilt
		var shadow_points := PackedVector2Array()
		for point: Vector2 in corners:
			shadow_points.append(point + Vector2(0, 10))
		_board_shadow.polygon = shadow_points
		_board_shadow.visible = tilt
		_board_soft_shadow.polygon = corners
		_board_soft_shadow.visible = tilt
	if _drop_zone != null:
		var bounds: Rect2 = _board_rect()
		_drop_zone.position = bounds.position
		_drop_zone.size = bounds.size
	if _pawn_layer != null:
		_pawn_layer.y_sort_enabled = view_mode == ViewMode.TILT
	if _tile_views.is_empty():
		return
	for index: int in BoardSpec.tile_count:
		_place_tile(index)
	if _tile_batch != null:
		_tile_batch.rebuild()
	for line: Line2D in _track_lines:
		line.queue_free()
	_track_lines.clear()
	_add_track_lines()
	if state != null and refresh_pawns:
		_refresh_pawns()


func _build_tiles_once() -> void:
	if not _tile_views.is_empty():
		return
	_add_track_lines()
	# 칸 바닥은 한 번에 그린다 (트랙 선 위, 칸들 아래)
	_tile_batch = BoardSkin.TileBatch.new()
	_tile_batch.name = "TileBatch"
	_board_layer.add_child(_tile_batch)
	for index: int in BoardSpec.tile_count:
		var node: TileNode = state.board.get_tile(index)
		var tile := BoardSkin.Tile.new()
		tile.initialize(index)
		tile.batched = true
		_tile_batch.tiles.append(tile)
		tile.gui_input.connect(_on_tile_gui_input.bind(index))
		_board_layer.add_child(tile)
		_tile_views[index] = tile

		var light: bool = _is_light_tile(index, node.tile_type)
		# 타일 안 요소 배치(번호 글자는 없앴다): 설명=하단 중앙, 설치물 배지=우상단, 말=정중앙.
		var text_color: Color = Color("212529") if light else Color("f8f9fa")
		var tag: String = _tile_tag(index, node.tile_type)
		var tag_label := _make_label(tag, 10, text_color)
		tag_label.visible = false # Names are provided by tooltips; the pad uses a simple mark.
		tag_label.name = "Tag"
		tag_label.position = Vector2(0, TILE_SIZE - 15)
		tag_label.size = Vector2(TILE_SIZE, 14)
		tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(tag_label)
		_tag_labels[index] = tag_label
		var mark := _make_label("", 10, Color("ff6b6b"))
		mark.position = Vector2(TILE_SIZE - 4, 0)
		mark.add_theme_constant_override("outline_size", 4)
		mark.add_theme_color_override("font_outline_color", Color("111418"))
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(mark)
		_tile_marks[index] = mark
		var highlight := BoardSkin.Ring.new()
		highlight.border_color = Color("ffe066")
		highlight.border_width = 3.0
		highlight.editor_only = false
		highlight.size = tile.size
		highlight.visible = false
		highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(highlight)
		_highlights[index] = highlight
		var pick_mark := BoardSkin.Ring.new()
		pick_mark.border_color = Color("63e6be")
		pick_mark.border_width = 4.0
		pick_mark.editor_only = false
		pick_mark.size = tile.size
		pick_mark.visible = false
		pick_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(pick_mark)
		_pick_marks[index] = pick_mark
		_place_tile(index)
	_tile_batch.rebuild()
	_build_feast_gauges()


func _add_track_lines() -> void:
	var loop: Array[int] = []
	for index: int in BoardSpec.tile_count:
		loop.append(index)
	loop.append(0)
	_add_track_line(loop)


func _add_track_line(route: Array[int]) -> void:
	var line := Line2D.new()
	line.width = 3.6
	line.default_color = Color("b7ce87")
	line.antialiased = true
	for tile_index: int in route:
		line.add_point(_tile_center(tile_index))
	var inset := Line2D.new()
	inset.points = line.points
	inset.width = 1.1
	inset.default_color = Color("91ad61")
	inset.antialiased = true
	line.add_child(inset)
	_board_layer.add_child(line)
	# 선은 보드 면 바로 위, 타일 아래에 그린다.
	_board_layer.move_child(line, 3 + _track_lines.size())
	_track_lines.append(line)


func _is_light_tile(_index: int, tile_type: TileNode.TileType) -> bool:
	return tile_type == TileNode.TileType.NORMAL


func _tile_color(index: int, tile_type: TileNode.TileType) -> Color:
	match tile_type:
		TileNode.TileType.START_GOAL: return Color("2f9e44")
		TileNode.TileType.BAKERY: return Color("e8890c")
		TileNode.TileType.PORTAL: return Color("9c36b5")
	if BoardSpec.corner_tiles.has(index):
		return Color("495057")
	return Color("ced4da")


func _tile_tag(index: int, tile_type: TileNode.TileType) -> String:
	var base: String = _tile_tag_base(index, tile_type)
	if BoardSpec.dash_tiles.has(index):
		var dash: String = "부스터 발판 (멈추면 +%d칸)" % GameData.dash_steps()
		return dash if base.is_empty() else "%s · %s" % [base, dash]
	return base


func _tile_tag_base(index: int, tile_type: TileNode.TileType) -> String:
	match tile_type:
		TileNode.TileType.START_GOAL: return "▲출발"
		TileNode.TileType.BAKERY:
			if BeastForest.active():
				return L10n.tf("잔칫상 · 고기 %d/%d", [state.feast_stack, BeastForest.FEAST_GOAL])
			return str(BoardCatalog.current_shop()["name"])
		TileNode.TileType.PORTAL, TileNode.TileType.VENDING, TileNode.TileType.CAULDRON, TileNode.TileType.RIFT, TileNode.TileType.PLAZA: return str(BoardCatalog.current_portal()["name"])
		TileNode.TileType.SPIRIT:  # 정령산: 지금 깃든 정령과 효과 (매 라운드 바뀐다)
			var spirit: StringName = MountainSpirits.at(state, index)
			return "%s · %s" % [MountainSpirits.name_of(spirit), MountainSpirits.text_of(spirit)] if spirit != &"" else str(BoardCatalog.current_portal()["name"])
	if BoardSpec.jump_corner_targets.has(index):
		return "점프 코너 → %d번" % int(BoardSpec.jump_corner_targets[index])
	if index == BoardSpec.halfway_tile:
		return "반환점"
	return ""


func _build_pawn_views() -> void:
	for pawn: PlayerPawn in state.pawns:
		var view := Node2D.new()
		var shadow := FlatPolygon.new()
		shadow.name = "Shadow"
		shadow.polygon = _circle_points(16.0, 24)
		shadow.scale = Vector2(1.0, 0.36)
		shadow.position = Vector2(0, 5)
		shadow.color = Color(0, 0, 0, 0.28)
		view.add_child(shadow)
		var bounce := Node2D.new()
		bounce.name = "Bounce"
		view.add_child(bounce)
		var token := PawnToken.new()
		token.name = "Token"
		token.ground_shadow = false
		token.is_board_token = true
		token.shield_motion = _fx_on()
		token.configure(pawn, PLAYER_COLORS[pawn.owner_id])
		bounce.add_child(token)
		var badge := _make_label("", 9, Color.WHITE)
		badge.name = "Badge"
		badge.position = Vector2(-16, 11)
		badge.add_theme_constant_override("outline_size", 4)
		badge.add_theme_color_override("font_outline_color", Color("111418"))
		bounce.add_child(badge)
		view.position = _pawn_position(pawn)
		_pawn_layer.add_child(view)
		_pawn_views[pawn.entity_id] = view


func _circle_points(radius: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in count:
		var angle: float = TAU * i / count
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	return points


func _pawn_position(pawn: PlayerPawn) -> Vector2:
	if pawn.is_finished:
		return _pawn_position_at(pawn, GameEnums.GOAL_TILE)
	return _pawn_position_at(pawn, pawn.current_tile_idx)


## 말이 지정한 타일에 섰을 때의 화면 좌표.
func _pawn_position_at(pawn: PlayerPawn, tile: int) -> Vector2:
	var owner_index: int = PLAYER_IDS.find(pawn.owner_id)
	var micro := Vector2(((pawn.slot - 1) % 2) * 5.0 - 2.5, ((pawn.slot - 1) / 2) * 5.0 - 2.5)
	var position_in_tile: Vector2 = _tile_center(tile) + (CELL_OFFSETS[owner_index] + micro) * _depth_scale(tile_norm(tile).y)
	if pawn.is_finished:
		position_in_tile = _tile_center(GameEnums.GOAL_TILE) + Vector2(-22 + owner_index * 14 + (pawn.slot - 1) * 3.0, 38)
	return position_in_tile


## Shield events update the token in place, so a shield never survives on a stale sprite.
func _refresh_pawn_protection(pawn_id: int, blocked: bool = false) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	var view: Node2D = _pawn_views.get(pawn_id)
	if pawn == null or view == null:
		return
	var token := view.get_node("Bounce/Token") as PawnToken
	token.configure(pawn, PLAYER_COLORS[pawn.owner_id])
	if blocked:
		token.shield_hit()


func _refresh_pawns() -> void:
	# 사도 포위망이 법전에 있으면 내 말 중 지금 포위망에 세어지는 말에 [포위망] 표시
	var spread_ids: Array[int] = []
	var viewer: int = _law_view_player()
	if viewer != -1 and state.rulebook.has_law("LAW_05"):
		spread_ids = VictoryLaw.spread_pawn_ids(state, viewer)
	# 포위망 경보(1.01)가 울린 사람의 말은 모두에게 [포위망!]으로 보인다: 잡아서 깨야 할 말
	var armed_ids: Array[int] = []
	for armed_player: int in state.siege_armed.keys():
		armed_ids.append_array(VictoryLaw.spread_pawn_ids(state, armed_player))
	var blind_board: bool = _blind_board_visible()
	var agitation_targets: Dictionary = _visible_agitation_targets()
	for pawn: PlayerPawn in state.pawns:
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view == null:
			continue
		_settle_pawn_view(view, pawn)
		var token: PawnToken = view.get_node("Bounce/Token") as PawnToken
		token.blind = blind_board
		var chip: Dictionary = _super_chip_for(pawn)
		token.peace_mark = bool(chip.get("peace", false))
		token.necklace_equipped = bool(chip.get("necklace", false))
		token.agitation_mark = agitation_targets.has(pawn.owner_id) and pawn.carrier == null and pawn.has_left_start and not pawn.is_finished
		token.configure(pawn, PLAYER_COLORS[pawn.owner_id])
		var badge_text: String = ""
		if pawn.restrained_turns > 0 or pawn.blocked_this_turn:
			badge_text += " 구속"
		if pawn.is_imprisoned:
			badge_text += " 감옥"
		if state.bonds.has(pawn.entity_id):
			badge_text += " 연대"  # 강제 연대책임: 일심동체로 묶인 말
		if armed_ids.has(pawn.entity_id):
			badge_text += " 포위망!"  # 경보가 울린 포위망의 말 (잡으면 포위망이 깨진다)
		elif spread_ids.has(pawn.entity_id):
			badge_text += " 포위망"  # 사도 포위망에 세어지는 말
		(view.get_node("Bounce/Badge") as Label).text = "" if token.blind else badge_text
	for npc: NeutralNPC in state.npcs:
		if not _npc_views.has(npc.entity_id):
			_npc_views[npc.entity_id] = _make_npc_view(npc)
		var npc_view: Node2D = _npc_views[npc.entity_id]
		if npc_view is ProtonBeamView:
			(npc_view as ProtonBeamView).configure(npc.rounds_left)
		if npc_view.has_meta("npc_run"):
			continue  # The beam owns its position and lifetime display until arrival.
		if npc_view is ProtonBeamView:(npc_view as ProtonBeamView).configure(npc.rounds_left)
		var npc_target: Vector2 = _tile_center(npc.current_tile_idx)
		npc_view.scale = Vector2.ONE * _depth_scale(tile_norm(npc.current_tile_idx).y)
		if _fx_on() and npc_view.position.distance_to(npc_target) > 3.0 and npc_view.position != Vector2.ZERO:
			if not _fx_holding():
				_glide_node(npc_view, npc_target, 0.35)
		elif not npc_view.has_meta("fx") or not _fx_node_running(npc_view):
			npc_view.position = npc_target
	for npc_id: int in _npc_views.keys():
		if state.get_npc(npc_id)==null:
			var expired:Node2D=_npc_views[npc_id]
			if expired.has_meta("npc_run"):continue
			_npc_views.erase(npc_id)
			if expired is ProtonBeamView:(expired as ProtonBeamView).fade_out(0.7 if _fx_on() else 0.02)
			else:expired.queue_free()


## 기간이 있는 초증강이 걸린 말의 머리 위 칩 (목걸이 > 평화주의자).
func _super_chip_for(pawn: PlayerPawn) -> Dictionary:
	if state == null or state.super_status.is_empty() or pawn.is_finished:
		return {}
	if SuperStatus.is_necklace(state, pawn) and pawn.carrier == null and not _super_mark_pending(pawn.owner_id, SuperAugments.NECKLACE):
		return {"necklace": true}
	if SuperStatus.pacifist_active(state, pawn.owner_id) and pawn.carrier == null and not _super_mark_pending(pawn.owner_id, SuperAugments.PACIFIST):
		return {"peace": true}
	return {}


func _refresh_tiles() -> void:
	if _tile_marks.is_empty():
		return
	_sync_feast_gauges()
	var rebuild_batch := false
	for index: int in BoardSpec.tile_count:
		if _train_trap_hold.has(index) or _beam_trap_hold.has(index):
			continue
		var parts: Array[String] = []
		var tile_view: BoardSkin.Tile = _tile_views[index]
		var tile: TileNode = state.board.get_tile(index)
		if BoardSpec.jump_corner_targets.has(index):
			if tile_view.arrow_target != _jump_arrow_target(index):
				_place_tile(index)
				rebuild_batch = true
		var tips: Array[String] = []
		var kind_label: String = _tile_tag(index, tile.tile_type)
		if not kind_label.is_empty():
			tips.append(kind_label)
		var color: Color = Color("ff6b6b")
		if tile.tile_type == TileNode.TileType.SPIRIT and tile_view.set_spirit(MountainSpirits.at(state, index)):
			rebuild_batch = true
		var has_trap: bool = false
		var trap_icon: Texture2D = null
		var disguised: bool = false  # 미믹 상자(TRP_12): 보급 상자로 보이니 함정 깜빡임도 없다
		for attachment: TileAttachment in tile.attachments:
			if _structure_kind(attachment) != &"":
				tips.append("\n".join(_attachment_tip_lines(attachment)))
				continue
			if attachment.attachment_id.begins_with("TRP"):
				has_trap = true
				disguised = _mimic_disguised(attachment)
				trap_icon = _trap_icon(attachment)
				tips.append(_trap_tooltip(attachment))
			elif attachment.attachment_id == "HOTEL":
				tips.append("호텔 (P%d) - 다른 플레이어가 멈추면 통행료" % attachment.owner_id)  # 칸 위 글자 대신 호텔 건물 모형이 선다 (_refresh_structures)
		var in_goal: bool = TempoUp.in_zone_for(state, index)
		tile_view.set_goal(in_goal)
		if in_goal:
			tips.append("당겨진 결승선 (템포 업): 여기 들어서면 완주")
		var shown_trap: bool = has_trap and not _trap_pending.has(index)
		tile_view.set_trap(shown_trap, trap_icon)
		if shown_trap and not disguised and not _trap_tiles.has(index):
			_trap_tiles.append(index)
		elif not shown_trap or disguised:
			_trap_tiles.erase(index)
		tile_view.tooltip_text = "\n".join(tips)
		var mark: Label = _tile_marks[index]
		mark.text = " ".join(parts)
		mark.position = Vector2(tile_view.size.x - 2 - mark.get_minimum_size().x, 0)
		mark.add_theme_color_override("font_color", color)
	if rebuild_batch and _tile_batch != null:
		_tile_batch.rebuild()
	_refresh_structures()


## 중립 NPC가 라운드 끝에 덮칠 길을 붉은 테두리·삼각 경고·진행 화살표로 예고한다. 위험 계산은 NeutralNPC.danger_preview가 맡는다.
func _refresh_npc_danger() -> void:
	_npc_danger.clear()
	if state != null and not manager.is_game_over:
		for npc: NeutralNPC in state.npcs:
			var preview: Dictionary = npc.danger_preview(state)
			var tiles: Array = preview["tiles"]
			var catch_tiles: Array = preview["catch_tiles"]
			for i: int in tiles.size():
				var tile: int = int(tiles[i])
				var from_tile: int = int(tiles[i - 1]) if i > 0 else npc.current_tile_idx
				var next_tile: int = int(tiles[i + 1]) if i + 1 < tiles.size() else -1
				# 화살표: 다음 타일이 있으면 그쪽, 마지막 타일이면 NPC가 계속 가는 방향
				var heading: Vector2 = (_tile_center(next_tile) - _tile_center(tile)) if next_tile != -1 else (_tile_center(tile) - _tile_center(from_tile))
				if int(preview.get("direction", 1)) == 0:
					heading = Vector2.ZERO  # 양성자빔: 방향을 모르니 화살표 없이 붉은 테두리만
				var level: int = 2 if catch_tiles.has(tile) else 1
				var existing: Dictionary = _npc_danger.get(tile, {})
				if int(existing.get("level", 0)) < level:
					_npc_danger[tile] = {"level": level, "dir": heading}
			if tiles.is_empty() and not catch_tiles.is_empty():
				_npc_danger[int(catch_tiles[0])] = {"level": 2, "dir": Vector2.ZERO}
	for index: int in _tile_views.keys():
		var entry: Dictionary = _npc_danger.get(index, {})
		(_tile_views[index] as BoardSkin.Tile).set_danger(int(entry.get("level", 0)), entry.get("dir", Vector2.ZERO))
	_refresh_danger_label()


func _update_danger_pulse(delta: float) -> void:
	_update_dash_pulse()
	_update_skill_pulse()
	if _npc_danger.is_empty():
		return
	_danger_clock += delta
	var pulse: float = 0.5 + 0.5 * sin(_danger_clock * 6.0)
	for index: int in _npc_danger.keys():
		var tile: BoardSkin.Tile = _tile_views.get(index)
		if tile != null:
			tile.set_danger_pulse(pulse)
	if _danger_label != null and _danger_label.visible:
		_danger_label.modulate.a = 0.75 + 0.25 * pulse


## 부스터 발판 화살표를 흘려 보낸다.
func _update_dash_pulse() -> void:
	var phase: float = fmod(float(Time.get_ticks_msec()) / 900.0, 1.0)
	for index: int in BoardSpec.dash_tiles:
		var tile: BoardSkin.Tile = _tile_views.get(index)
		if tile != null:
			tile.set_dash_phase(phase)


## 내 말이 위험 타일에 서 있거나 이동 미리보기가 위험 타일에 닿으면 경고 문구를 띄운다.
func _danger_warning_needed() -> bool:
	if _npc_danger.is_empty() or state == null:
		return false
	# 이동 미리보기: 기물이 덮칠 칸이거나, 앞으로 1~3칸 안이면 위험. 내가 소환한 기물은 내 말을 덮치지 않는다.
	if _hover_danger_tile != -1 and int((_npc_danger.get(_hover_danger_tile, {}) as Dictionary).get("level", 0)) >= 1:
		for npc: NeutralNPC in state.npcs:
			if npc.owner_id != _dock_owner():
				return true
	for pawn: PlayerPawn in state.pawns_of(_dock_owner()):
		if pawn.is_finished or not pawn.has_left_start or pawn.carrier != null:
			continue
		if int((_npc_danger.get(pawn.current_tile_idx, {}) as Dictionary).get("level", 0)) >= 2:
			return true
	return false


func _refresh_danger_label() -> void:
	if _danger_label == null:
		return
	_danger_label.visible = _danger_warning_needed() and not manager.is_game_over
	_danger_label.modulate.a = 1.0


## 공개 설치물은 칸 위에 그림으로 선다 (설치할 때 땅에서 솟아오른다).
var _structure_views: Dictionary = {}


## 호텔·공개 지뢰·오이만 표시한다. 숨은 카드 함정의 정체는 노출하지 않는다.
static func _structure_kind(attachment: TileAttachment) -> StringName:
	if attachment.attachment_id == "HOTEL":
		return &"hotel"
	if attachment.attachment_id == "TRP_03" and not attachment.is_hidden_trap:
		return &"mine"
	if attachment.attachment_id == "TRP_CUKE" and not attachment.is_hidden_trap:
		return &"cucumber"
	if attachment.attachment_id == "TRP_SYRUP":
		return &"syrup"  # 미니 도넛 끈적 시럽 (1.4.0): 공개 함정
	if attachment.attachment_id == "TRP_TACK":
		return &"tack"  # 압정이 떠난 칸의 미니 압정 (1.5.0 M3): 공개 함정
	return &""


func _refresh_structures() -> void:
	if _pawn_layer == null or state == null:
		return
	var wanted: Dictionary = {}
	for index: int in BoardSpec.tile_count:
		for attachment: TileAttachment in state.board.get_tile(index).attachments:
			var kind: StringName = _structure_kind(attachment)
			if kind != &"":
				wanted[index] = {"kind": kind, "owner": attachment.owner_id}
				break
	for index: int in _structure_views.keys():
		var entry: Dictionary = _structure_views[index]
		var want: Dictionary = wanted.get(index, {})
		if want.is_empty() or want["kind"] != entry["kind"] or want["owner"] != entry["owner"] or not is_instance_valid(entry["node"]):
			var old: Node = entry["node"]
			if is_instance_valid(old):
				old.queue_free()
			_structure_views.erase(index)
	for index: int in wanted.keys():
		var model: BoardStructure
		if _structure_views.has(index):
			model = _structure_views[index]["node"]
		else:
			model = BoardStructure.new()
			model.name = "Structure_%d" % index
			model.kind = wanted[index]["kind"]
			model.color = PLAYER_COLORS.get(int(wanted[index]["owner"]), Color("ffd43b"))
			_pawn_layer.add_child(model)
			_pawn_layer.move_child(model, 0)  # 말 그림보다 먼저 그려 말이 건물 앞에 선다 (z를 낮추면 보드 칸 밑으로 숨는다)
			_structure_views[index] = {"kind": model.kind, "owner": wanted[index]["owner"], "node": model}
			if _fx_on():
				Sfx.play(&"cucumber_plant" if model.kind == &"cucumber" or model.kind == &"syrup" else (&"build_hotel" if model.kind == &"hotel" else (&"toy_click" if model.kind == &"tack" else &"build_mine")), -2.0)
				# 땅에서 솟아오르듯 세워진다
				model.scale = Vector2(1.0, 0.05)
				model.create_tween().tween_property(model, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# Plant beside the pawn's feet, so Cuee cannot hide her own cucumber.
		var offset := Vector2(13, -3) if model.kind == &"cucumber" else Vector2(0, -4)
		model.position = _tile_center(index) + offset * _depth_scale(tile_norm(index).y)
	_refresh_nuke_marks()


## 핵폭탄 예고 (ACT_36, 1.4.0): 예고 칸 바닥의 빨간 레이저 점 + 맥동 경고 링. 설치물이 아니라 따로 그린다.
var _nuke_marks: Dictionary = {}
var _nuke_pending: Dictionary = {}


func _refresh_nuke_marks() -> void:
	var wanted: Dictionary = {}
	for nuke: Dictionary in state.nukes:
		wanted[int(nuke["tile"])] = int(nuke["owner"])
	for tile: int in _nuke_marks.keys():
		if not wanted.has(tile) or not is_instance_valid(_nuke_marks[tile]):
			if is_instance_valid(_nuke_marks[tile]):
				(_nuke_marks[tile] as Node).queue_free()
			_nuke_marks.erase(tile)
	for tile: int in wanted.keys():
		if _nuke_pending.has(tile): continue
		if _nuke_marks.has(tile):
			continue
		var mark := NukeMark.new()
		mark.name = "NukeMark_%d" % tile
		mark.color = PLAYER_COLORS.get(int(wanted[tile]), Color("ff6b6b"))
		_pawn_layer.add_child(mark)
		_pawn_layer.move_child(mark, 0)
		mark.position = _tile_center(tile)
		_nuke_marks[tile] = mark
		# Lock-on sound belongs to the awaited aiming step, not the state refresh.


## 화면 전체를 잠깐 번쩍인다 (핵폭탄·핑거 스냅).
func _flash_screen(color: Color, seconds: float) -> void:
	var flash := ColorRect.new()
	flash.color = Color(color, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.z_index = 90
	add_child(flash)
	var tween := flash.create_tween()
	tween.tween_property(flash, "color:a", 0.7, seconds * 0.25)
	tween.tween_property(flash, "color:a", 0.0, seconds * 0.75)
	tween.tween_callback(flash.queue_free)


## 핵폭탄 폭발 (1.4.0): 하늘에서 섬광 기둥 → 버섯구름 링이 퍼진다.
class NukeBlast extends Node2D:
	const SECONDS: float = 1.15
	var big: bool = false
	var progress: float = 0.0:
		set(value):
			progress = value
			queue_redraw()

	## 예고 칸(big): 하늘에서 내리꽂는 빛기둥 → 불덩이 → 버섯구름. 앞뒤 칸: 불꽃 고리와 흙먼지.
	func _draw() -> void:
		var t: float = clampf(progress, 0.0, 1.0)
		var fade: float = 1.0 - smoothstep(0.55, 1.0, t)
		var grow: float = 1.0 - pow(1.0 - smoothstep(0.0, 0.45, t), 3.0)
		var reach: float = 92.0 if big else 54.0
		if big:
			var column: float = 1.0 - smoothstep(0.05, 0.3, t)
			if column > 0.0:
				draw_rect(Rect2(-14.0, -420.0, 28.0, 420.0), Color(1.0, 0.97, 0.78, column))
				draw_rect(Rect2(-5.0, -420.0, 10.0, 420.0), Color(1.0, 1.0, 1.0, column))
		# 바닥 충격파 (보드 원근에 맞춰 납작한 타원)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.55))
		draw_arc(Vector2.ZERO, reach * 1.25 * grow, 0.0, TAU, 48, Color(1.0, 0.35, 0.1, 0.9 * fade), 7.0, true)
		draw_circle(Vector2.ZERO, reach * 0.9 * grow, Color(1.0, 0.55, 0.15, 0.55 * fade))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# 불덩이
		draw_circle(Vector2(0, -reach * 0.25 * grow), reach * 0.55 * grow, Color(1.0, 0.78, 0.3, 0.9 * fade))
		draw_circle(Vector2(0, -reach * 0.25 * grow), reach * 0.3 * grow, Color(1.0, 0.97, 0.8, 0.95 * fade))
		if big:  # 버섯구름: 기둥 + 위로 피어오르는 갓
			var rise: float = smoothstep(0.15, 0.9, t)
			var smoke := Color(0.42, 0.36, 0.34, 0.85 * fade)
			draw_rect(Rect2(-reach * 0.16, -reach * (0.3 + 1.1 * rise), reach * 0.32, reach * 1.1 * rise), smoke)
			var cap := Vector2(0, -reach * (0.4 + 1.25 * rise))
			for offset: float in [-0.45, 0.0, 0.45]:
				draw_circle(cap + Vector2(reach * offset, reach * 0.08 * absf(offset)), reach * (0.38 + 0.2 * rise) * rise, smoke)
			draw_circle(cap + Vector2(0, -reach * 0.12), reach * 0.3 * rise, Color(1.0, 0.6, 0.25, 0.6 * fade))


## 핵폭탄 예고 표시: 바닥의 빨간 점과 퍼지는 경고 링 (그림 파일 없음).
class NukeMark extends Node2D:
	var color: Color = Color("ff6b6b")

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t: float = fmod(Time.get_ticks_msec() / 1000.0, 1.0)
		for ring: int in 2:
			var k: float = fmod(t + ring * 0.5, 1.0)
			var radius: float = 6.0 + 20.0 * k
			draw_arc(Vector2.ZERO, radius, 0.0, TAU, 28, Color(1.0, 0.2, 0.2, 0.9 * (1.0 - k)), 2.5, true)
		draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 28, color, 1.5, true)
		draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.05, 0.05))
		draw_circle(Vector2.ZERO, 1.6, Color(1, 0.8, 0.8))


## 함정이 깔린 발판의 보라색 깜빡임.
func _update_trap_pulse(delta: float) -> void:
	if _trap_tiles.is_empty():
		return
	_trap_clock += delta
	var pulse: float = 0.5 + 0.5 * sin(_trap_clock * 5.0)
	for index: int in _trap_tiles:
		var tile: BoardSkin.Tile = _tile_views.get(index)
		if tile != null:
			tile.set_trap_pulse(pulse)


## 함정 툴팁. 함정 공개 규칙(MatchRules.trap_reveal: 싱글 Lv.1~3 기본)이면 누구 함정이든 정체가 보인다.
## 비공개 규칙(Lv.4~5 기본·방 설정 [심리전])이면 AI 대전·온라인에서 내가 깐 함정만 보이고, 남이 깐 함정은 [? 수상한 함정]이다.
func _trap_tooltip(attachment: TileAttachment) -> String:
	if SuperStatus.blind_active(state):
		return "[? 수상한 함정]"  # 눈먼 자의 도시: 설치한 사람도 알 수 없다
	if _mimic_disguised(attachment):
		return "[보급 상자] 멈추면 무언가 들어 있을 것 같다…"  # 미믹 상자: 함정 공개 규칙이어도 위장
	if not attachment.is_hidden_trap or attachment.always_revealed or (_trap_known(attachment) and attachment.owner_id != local_player_id):
		return "[함정] %s (설치: %s)" % [_attachment_name(attachment.attachment_id), _player_name(attachment.owner_id)]  # 코너 함정·공개 규칙
	if _trap_known(attachment):
		return "[내 함정] %s" % _attachment_name(attachment.attachment_id)
	return "[? 수상한 함정] (설치: %s)" % _player_name(attachment.owner_id) if ai_mode or net != null else "[? 수상한 함정]"


## 이 화면이 함정의 정체를 알아도 되는가: 공개 함정이거나, 함정 공개 규칙이거나, 혼자 보는 화면(AI 대전·온라인)에서 내가 깐 함정.
func _trap_known(attachment: TileAttachment, hide_identity: bool = true) -> bool:
	if hide_identity and SuperStatus.blind_active(state):
		return false  # 눈먼 자의 도시: 내 함정도 포함해 모든 함정이 가려진다
	if not attachment.is_hidden_trap or attachment.always_revealed or MatchRules.trap_reveal(state):
		return true
	return (ai_mode or net != null) and attachment.owner_id == local_player_id


## 미믹 상자(TRP_12, 1.4.0 M6 · 10.8 M3): 설치자가 아닌 화면에는 함정 공개 규칙이어도 보급 상자로 위장한다.
## 설치자 본인(혼자 보는 화면)에게는 보라 함정 마크. 핫시트처럼 화면을 같이 보면 모두에게 보급 상자다. 눈먼 자의 도시가 먼저다.
func _mimic_disguised(attachment: TileAttachment) -> bool:
	if attachment.attachment_id != TrapMimic.ID or (state != null and SuperStatus.blind_active(state)):
		return false
	return not ((ai_mode or net != null) and attachment.owner_id == local_player_id)


## 함정 타일에 붙일 그림: 정체를 모르는 함정은 물음표.
func _trap_icon(attachment: TileAttachment) -> Texture2D:
	if _mimic_disguised(attachment):
		return TextureCache.fetch("res://assets/board/traps/SUPPLY_BOX.png")
	var key: String = attachment.attachment_id if _trap_known(attachment, _blind_board_visible()) else "HIDDEN"
	var icon: Texture2D = TextureCache.fetch("res://assets/board/traps/%s.png" % key)
	return icon if icon != null else TextureCache.fetch("res://assets/board/traps/HIDDEN.png")


func _on_pawn_stepped(pawn_id: int, _from_tile: int, _to_tile: int) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if view == null or pawn == null:
		return
	# Deployment changes on the first step, before the next phase refresh.
	# Update only this owner's slots, without restarting turn-light tweens.
	_refresh_pawn_slots(pawn.owner_id)
	view.visible = pawn.carrier == null and not pawn.is_finished
	_refresh_bounty_marks() # A previously captured target may be redeploying now.
	if not _fx_on():
		if view.has_meta("fx"):
			_kill_fx(view)
		var quick: Tween = create_tween()
		quick.tween_property(view, "position", _pawn_position(pawn), maxf(STEP_DELAY * _pace() * 0.85, 0.05))
		quick.parallel().tween_property(view, "scale", Vector2.ONE * _depth_scale(tile_norm(pawn.current_tile_idx).y), maxf(STEP_DELAY * _pace() * 0.85, 0.05))
		view.set_meta("fx", quick)
		return
	if view.has_meta("fx_script") and _fx_running(view):
		return  # 필살기 연출이 이 말을 직접 움직이는 중
	var target_scale: float = _depth_scale(tile_norm(pawn.current_tile_idx).y)
	if _fx_skip_steps.has(pawn_id):
		return  # 필살기 스크립트(차 돌진 등)가 이 말을 직접 움직인다
	if _rocket_target.has(pawn_id):
		var rocket_tile: int = int(_rocket_target[pawn_id])
		if _to_tile != GameEnums.GOAL_TILE and _to_tile < rocket_tile:
			return  # 로켓 구간의 걸음: 한 칸씩 뛰지 않는다
		_rocket_target.erase(pawn_id)
		if _to_tile == rocket_tile:
			enqueue_step(_play_rocket.bind(pawn_id, _pawn_position(pawn), target_scale, rocket_tile), pawn_id)
			return
	# 한 칸씩 연출 큐에 세운다: 엔진이 여러 걸음(발판 가속·효과 전진)을 한꺼번에 방송해도 화면은 앞 걸음이 끝난 뒤에 다음 걸음을 뛴다.
	# 도착 정산 뒤의 추가 이동(점프 부스트·발판·8번 공 돌진)이면 도착 칸 처치 연출이 끝난 뒤에 뛴다 (이동 4단계).
	var hop: Callable = _play_hop.bind(pawn_id, _pawn_position(pawn), target_scale, pawn.current_tile_idx)
	if _follow_up_pawns.has(pawn_id):
		_enqueue_after_kills(hop, pawn_id)
	else:
		enqueue_step(hop, pawn_id)


## 방해령 베루(뒤로)·사리(앞으로): 말 머리 위에 [뒤로 1칸!]/[앞으로 1칸!]을 띄우고, 한 칸 짧은 점프로 옮겨 간다 (워프용 큰 호는 쓰지 않는다).
## 긴급 엄폐: 박스가 내려앉은 뒤 같은 그림이 말에 남는다.
func _on_cover_applied(pawn_id: int) -> void:
	_log_line("[긴급 엄폐] %s이(가) 택배 박스를 뒤집어썼습니다 (잡기·함정 1회 방어)" % _pawn_name(pawn_id), Color("e2b277"))
	if not _fx_on():
		return
	var view := _pawn_views.get(pawn_id) as Node2D
	if not is_instance_valid(view):
		return
	var token := view.get_node("Bounce/Token") as PawnToken
	token.set_cover_pending(true)
	_refresh_pawn_protection(pawn_id)
	enqueue_step(func() -> void:
		var current_view := _pawn_views.get(pawn_id) as Node2D
		if not is_instance_valid(current_view):
			return
		var current_token := current_view.get_node("Bounce/Token") as PawnToken
		var box := current_token.get_node_or_null("CoverBox") as Sprite2D
		if box == null:
			current_token.set_cover_pending(false)
			return
		var at: Vector2 = get_global_transform().affine_inverse() * box.global_position
		var size: Vector2 = box.region_rect.size * box.global_scale.abs() / get_global_transform().get_scale().abs()
		var generation: int = _fx_generation
		await _play_expansion_card_fx(&"cover", at, at, PackedVector2Array(), size)
		if generation == _fx_generation and is_instance_valid(current_token):
			current_token.set_cover_pending(false), pawn_id)


## 펭짱 8호: 발사 판정의 실제 직선 경로를 사용한다.
func _on_penguin_flew(player_id: int, pawn_id: int, from: Vector2, to: Vector2, hits: Array[int]) -> void:
	_log_line("[펭짱 8호] P%d의 펭귄이 날아가 적 말 %d개를 날려 버렸습니다!" % [player_id, hits.size()], Color("74c0fc"))
	if not _fx_on():
		return
	# 화면 좌표는 연출이 실제로 시작될 때 계산한다: 엔진 신호는 알까기 조준(위에서 본 시점) 중에 오고,
	# 연출은 공격 알림 뒤 보드가 마름모 시점으로 돌아온 다음에 나온다 (그때 계산하지 않으면 펭귄이 엉뚱한 곳으로 날아갔다 — 1.4.0 제보).
	enqueue_step(func() -> void:
		var contacts := PackedVector2Array()
		for id: int in hits:
			var view: Node2D = _pawn_views.get(id)
			if is_instance_valid(view):
				contacts.append(view.position + _pawn_layer.position)
		await _play_expansion_card_fx(&"penguin", _project(from) + _pawn_layer.position, _project(to) + _pawn_layer.position, contacts), pawn_id)


func _play_sugarcane_fx(tile: int, triggered: bool = false) -> void:
	var at: Vector2 = _tile_center(tile) + _pawn_layer.position
	await _play_expansion_card_fx(&"cane_snare" if triggered else &"cane", at, at)


func _play_rations_fx(pawn_id: int, player: int) -> void:
	var at: Vector2 = _board_center().lerp(_profile_center(player), 0.58)
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn != null and pawn.has_left_start and not pawn.is_finished:
		at = _pawn_position(pawn) + _pawn_layer.position + Vector2(0, -55)
	await _play_expansion_card_fx(&"rations", at, at)


## 공통 사용 알림 뒤 실제 보드 효과만 재생한다 (신규 카드 삽화 컷인 없음).
## Build only resolved visual jobs; never draw, burn, move or reroll gameplay here.
func _build_v140_augment_motion(kind: StringName, data: Dictionary) -> V140AugmentMotion:
	var fx := V140AugmentMotion.new()
	fx.name = "AugmentActionMotion"
	add_child(fx)
	fx.size = DESIGN_SIZE
	fx.center = _board_center() - Vector2(0, 24)
	fx.deck = _draw_fx.deck_position if _draw_fx != null else fx.center + Vector2(270, 120)
	match kind:
		&"redistribute":
			var deliveries: Array = data.get("deliveries", [])
			for i: int in deliveries.size():
				var owner := int(deliveries[i].player)
				fx.add_card(StringName(deliveries[i].id), fx.center + Vector2((i - (deliveries.size() - 1) * 0.5) * 55, 34), _v140_profile_point(owner) if owner >= 0 else fx.deck, true, i)
		&"shared":
			var pool: Array = data.get("pool", [])
			var counts: Dictionary = data.get("counts", {})
			var index := 0
			for owner: int in data.get("order", []):
				for k: int in int(counts.get(owner, 0)):
					var end := fx.center + Vector2((index - (pool.size() - 1) * 0.5) * 55, 34)
					fx.add_card(StringName(pool[index]) if index < pool.size() else &"", _v140_profile_point(owner), end if index < pool.size() else fx.deck, index < pool.size(), index)
					index += 1
		&"snap":
			var burned: Dictionary = data.get("burned", {})
			var index := 0
			for owner: int in burned:
				var reveal := bool(data.get("public", false)) or owner == local_player_id or not (ai_mode or net != null)
				for id: Variant in burned[owner]:
					var end := fx.center + Vector2((index % 12 - 5.5) * 48, 53 + (index / 12) * 78)
					fx.add_card(StringName(id), fx.center if data.get("public", false) else _v140_profile_point(owner), end, reveal, index)
					index += 1
		&"reload":
			var player: int = int(data.get("player", local_player_id))
			var source := fx.center if bool(data.get("public", false)) else _v140_profile_point(player)
			var i := 0
			for id: Variant in data.get("returned", []):
				fx.add_card(StringName(id), source + Vector2(i * 12, 0), fx.deck, false, i)
				i += 1
	fx.play(kind, _motion_pace())
	_refresh_roll_pad()
	return fx


func _play_v140_augment_effect(kind: StringName, data: Dictionary = {}) -> void:
	if not _fx_on(): return
	var generation := _fx_generation
	_augment_hand_hold = kind != &"mobilize"
	_apply_hand_layout()
	var fx := _build_v140_augment_motion(kind, data)
	while generation == _fx_generation and is_instance_valid(fx) and not fx.complete:
		await get_tree().process_frame
	if is_instance_valid(fx):
		fx.cancel()
		fx.queue_free()
	if generation == _fx_generation:
		_augment_hand_hold = false
		_apply_hand_layout()
		_refresh_roll_pad()


func _play_mimic_trap(at: Vector2) -> void:
	var generation: int = _fx_generation
	if generation != _fx_generation or not _fx_on() or not is_instance_valid(_pawn_layer):
		return
	var eru := Sprite2D.new()
	eru.texture = TextureCache.fetch("res://assets/board/traps/TRP_12.png")
	if eru.texture == null:
		eru.free()
		return
	_pawn_layer.add_child(eru)
	eru.z_index = 78
	eru.position = at - Vector2(0, 24)
	var full := Vector2.ONE * (82.0 / eru.texture.get_width())
	eru.scale = full * Vector2(0.55, 0.25)
	var audio := PresentationAudio.new()
	var pace := _motion_pace()
	var cues: Array[Dictionary] = [PresentationAudio.cue(0.0, &"cover_rip", -7.0), PresentationAudio.cue(0.16, &"mimic_chomp", -7.0)]
	audio.start(eru, cues)
	var start := Time.get_ticks_msec()
	var tail := PresentationAudio.tail(cues, pace)
	var motion := eru.create_tween()
	motion.tween_property(eru, "scale", full, 0.16 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_property(eru, "scale", full * Vector2(1.13, 0.68), 0.12 * pace)
	motion.tween_property(eru, "scale", full, 0.12 * pace)
	motion.tween_property(eru, "modulate:a", 0.0, 0.14 * pace)
	while generation == _fx_generation and is_instance_valid(eru):
		var elapsed := (Time.get_ticks_msec() - start) / 1000.0
		audio.advance(elapsed / pace)
		if not motion.is_running() and elapsed >= tail: break
		await get_tree().process_frame
	audio.cancel()
	if is_instance_valid(eru):
		motion.kill()
		eru.queue_free()


func _v140_profile_point(player: int) -> Vector2:
	var point := _profile_center(player)
	return get_global_transform().affine_inverse() * point if point.is_finite() else _board_center()


func _v140_tile_point(tile: int) -> Vector2:
	return get_global_transform().affine_inverse() * (_pawn_layer.get_global_transform() * _tile_center(tile))


## Await the actual effect after the shared card-use notification; gameplay stays unchanged.
func _play_v140_motion(kind: StringName, data: Dictionary = {}) -> void:
	if not _fx_on(): return
	var generation: int = _fx_generation
	var motion := V140CardMotion.new()
	motion.name = "CardActionMotion"
	add_child(motion)
	motion.size = DESIGN_SIZE
	motion.focus = _board_center() - Vector2(0, 24)
	var actor: int = int(data.get("player", local_player_id))
	var start := _v140_profile_point(actor)
	var end := motion.focus
	var tile: int = int(data.get("tile", -1))
	if tile >= 0: end = _v140_tile_point(tile)
	match kind:
		&"copy":
			var copied: StringName = StringName(data.get("card", &""))
			if copied == &"":
				motion.queue_free()
				return  # Fallback's two real acquisitions are already in CardDrawFX.
			motion.add_card(copied, true)
			motion.add_card(copied, true)
			var copied_targets: Dictionary = data.get("params", {})
			var copied_tile: int = int(copied_targets.get("tile", -1))
			var copied_player: int = int(copied_targets.get("target_player", -1))
			end = _v140_tile_point(copied_tile) if copied_tile >= 0 else (_v140_profile_point(copied_player) if copied_player > 0 else motion.focus + Vector2(0, 80))
		&"rollback":
			motion.add_card(StringName(data.get("card", &"")), bool(data.get("reveal", false)))
			end = _draw_fx.deck_position if _draw_fx != null else _board_center() + Vector2(330, 160)
		&"shadow":
			var available: Array[PlayerPawn] = []
			for pawn: PlayerPawn in state.pawns_of(actor):
				if not pawn.is_finished and pawn.carrier == null:
					available.append(pawn)
			if available.is_empty():
				motion.queue_free()
				return
			start = _v140_tile_point(available[0].current_tile_idx) if available[0].has_left_start else start
			end = start + Vector2(-36, -20)
			motion.other = start + Vector2(36, -20)
			if available.size() > 1 and available[1].has_left_start:
				motion.other = _v140_tile_point(available[1].current_tile_idx) - Vector2(0, 20)
			motion.add_pawn(available[0], PLAYER_COLORS[actor])
			motion.add_pawn(available[0], PLAYER_COLORS[actor])
		&"reverse":
			motion.prop = TextureCache.fetch("res://assets/board/traps/TRP_11.png")
			motion.other = _v140_tile_point(posmod(tile - 1, BoardSpec.tile_count))
		&"emp":
			motion.prop = TextureCache.fetch("res://assets/board/traps/TRP_13.png")
		&"truck":
			start = end + Vector2(280, -110)
			motion.add_truck()
		&"place":
			motion.prop = data.get("prop") as Texture2D
	motion.play(kind, start, end, _motion_pace())
	while generation == _fx_generation and is_instance_valid(motion) and not motion.complete:
		await get_tree().process_frame
	if is_instance_valid(motion):
		motion.cancel()
		motion.queue_free()


func _play_v140_trap(kind: StringName, tile: int, pawn_id: int) -> void:
	var generation: int = _fx_generation
	var subtitle := L10n.t("남은 이동이 거꾸로!") if kind == &"reverse" else L10n.tf("찌릿! 다음 굴림 -%d", [CardRegistry.param(&"TRP_13", TrapMagnet.PENALTY)])
	await _play_v140_motion(kind, {"tile": tile})
	if generation == _fx_generation and kind == &"emp":
		var pawn := state.get_pawn(pawn_id)
		if pawn != null:
			var badge := _floating_badge(_v140_tile_point(tile) - Vector2(0, 52), subtitle, Color("99e9f2"), 28)
			while generation == _fx_generation and badge.is_running():
				await get_tree().process_frame


func _play_v140_card_use(kind: StringName, player: int, data: Dictionary) -> void:
	var generation: int = _fx_generation
	var copied: StringName = StringName(data.get("mimic_of", &""))
	if kind == &"mimic":
		await _play_v140_motion(&"copy", {"player": player, "card": copied, "params": data.get("params", {})})
		if generation != _fx_generation: return
		if copied == &"ACT_32":
			await _play_v140_motion(&"shadow", {"player": player})
		elif copied == &"ACT_36":
			var copied_params: Dictionary = data.get("params", {})
			await _play_v140_motion(&"aim", {"player": player, "tile": int(copied_params.get("tile", -1))})
			if generation == _fx_generation:
				_nuke_pending.erase(int(copied_params.get("tile", -1)))
				_refresh_nuke_marks()
	elif kind == &"shadow":
		await _play_v140_motion(&"shadow", {"player": player})
	elif kind == &"nuke_warning":
		var params: Dictionary = data.get("params", {})
		await _play_v140_motion(&"aim", {"player": player, "tile": int(params.get("tile", -1))})
		if generation == _fx_generation:
			_nuke_pending.erase(int(params.get("tile", -1)))
			_refresh_nuke_marks()


func _play_v140_truck_arrival(npc_id: int, tile: int) -> void:
	await _play_v140_motion(&"truck", {"tile": tile})
	var real: Node2D = _npc_views.get(npc_id)
	if is_instance_valid(real):
		real.remove_meta("npc_run")
		real.remove_meta("card_arrival")
		real.visible = state.get_npc(npc_id) != null
		_refresh_all()


func _play_expansion_card_fx(kind: StringName, start: Vector2, end: Vector2, contacts: PackedVector2Array = PackedVector2Array(), extent: Vector2 = Vector2.ZERO) -> void:
	if not _fx_on():
		return
	var generation: int = _fx_generation
	var effect := preload("res://scenes/expansion_card_fx.gd").new()
	effect.extent = extent
	add_child(effect)
	effect.play(kind, start, end, _motion_pace(), contacts)
	while generation == _fx_generation and is_instance_valid(effect) and not effect.complete:
		await get_tree().process_frame
	if is_instance_valid(effect):
		effect.cancel()
		effect.queue_free()


## 전문적 해킹: 대상이 정해졌다. 실제 자동 진행은 그 사람의 턴이 시작될 때(hack_turn 이벤트)부터.
func _on_hack_applied(player_id: int, target_player: int) -> void:
	_log_line("[전문적 해킹] P%d이(가) %s의 다음 턴을 해킹했습니다 (자동 진행)" % [player_id, _player_name(target_player)], Color("20c997"))


func _on_haunt_shifted(pawn_id: int, direction: int) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	_log_line(("[방해령] %s이(가) 뒤로 1칸 밀려났습니다" if direction < 0 else "[방해령] %s이(가) 앞으로 1칸 당겨졌습니다") % _pawn_name(pawn_id), Color("b197fc"))
	if pawn != null:
		_record(pawn.owner_id, ("%s 뒤로 1칸 밀림" if direction < 0 else "%s 앞으로 1칸 당겨짐") % _bq(_pawn_name(pawn_id)), "", true)
	if not _fx_on():
		return
	_fx_hints[pawn_id] = {"arc": 18.0, "peak": 1.12, "dur": 0.38}
	enqueue_step(func() -> void:
		var view: Node2D = _pawn_views.get(pawn_id)
		if view != null and is_instance_valid(view):
			_floating_badge(view.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + Vector2(0, -46), "뒤로 1칸!" if direction < 0 else "앞으로 1칸!", Color("ff8787") if direction < 0 else Color("8ce99a"), 30)
			Sfx.play(&"card_impact", -6.0)
		await get_tree().create_timer(0.3 * _motion_pace()).timeout, pawn_id)


## 큐의 한 단계: 말이 한 칸을 통통 뛰고 착지할 때까지 기다린다.
func _play_hop(pawn_id: int, to_pos: Vector2, to_scale: float, tile: int) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	if view == null or not is_instance_valid(view):
		return
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if pawn != null:
		view.visible = pawn.carrier == null and not pawn.is_finished
	# 한 칸 점프 길이는 엔진의 이번 이동 칸당 시간과 같다 (장거리일수록 짧아져 이동 전체가 0.75초 안에 끝난다).
	var hop: float = manager.current_step_seconds if manager != null and manager.current_step_seconds > 0.0 else HOP_SECONDS
	if _move_chain_len >= TurnManager.LONG_MOVE_TILES:
		hop = minf(hop, TurnManager.LONG_MOVE_STEP_SECONDS)  # 장거리 이동: 큐에 이어진 걸음이 많으면 타다닥
	if pawn != null and pawn.sub_type() in [GameEnums.PawnSubType.ODD_MELON,GameEnums.PawnSubType.POOL_8BALL]:
		await _play_melon_roll(view, to_pos, to_scale, hop)
		return
	# 칸 시간 = 점프 + 착지 쉼: 점프는 칸 시간의 70%, 나머지는 제자리에서 멈춰 한 칸씩 끊어 보이게 한다
	var jump: float = minf(hop * (1.0 - HOP_REST_RATIO), HOP_SECONDS * minf(_pace(), 1.5))
	_glide(view, to_pos, to_scale, {"dur": jump, "arc": HOP_HEIGHT, "pace_cap": 1.0, "land_tile": tile})
	var generation: int = _fx_generation
	while generation == _fx_generation and is_instance_valid(view) and _fx_running(view):
		await get_tree().process_frame
	var rest: float = minf(hop * HOP_REST_RATIO, HOP_REST_MAX)
	if rest > 0.0 and generation == _fx_generation and _fx_on():
		await get_tree().create_timer(rest).timeout


## Grounded travel with no hop/rest/landing squash or per-tile footstep sound.
## Rotation follows distance, retains its phase across tiles, and reverses on backward moves.
## Melon and 8-ball share this route, including Bank Shot and post-capture steps.
func _play_melon_roll(view: Node2D, to_pos: Vector2, to_scale: float, seconds: float) -> void:
	PresentationAudio.one_shot(view,&"rolling_body")
	var token := view.get_node("Bounce/Token") as PawnToken
	_kill_fx(view)
	var bounce := view.get_node("Bounce") as Node2D
	bounce.position = Vector2.ZERO
	bounce.scale = Vector2.ONE
	bounce.rotation = 0.0
	var from_pos: Vector2 = view.position
	var from_scale: float = view.scale.x
	var travel: Vector2 = to_pos - from_pos
	var radius: float = maxf(token.melon_roll_radius() * (from_scale + to_scale) * 0.5, 1.0)
	var direction: float = signf(travel.x) if absf(travel.x) > 0.001 else -signf(travel.y)
	var angle: float = travel.length() / radius * direction
	var start_angle: float = token.melon_roll_angle
	var duration: float = maxf(seconds, 0.02)
	var tween: Tween = create_tween()
	tween.tween_method(_sample_melon_roll.bind(view, token, from_pos, to_pos, from_scale, to_scale, start_angle, angle), 0.0, 1.0, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(func() -> void:
		if is_instance_valid(view):
			view.remove_meta("fx"))
	view.set_meta("fx", tween)
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(duration * 1000.0 + 30))
	var generation: int = _fx_generation
	while generation == _fx_generation and is_instance_valid(view) and _fx_running(view):
		await get_tree().process_frame


func _sample_melon_roll(progress: float, view: Node2D, token: PawnToken, from_pos: Vector2, to_pos: Vector2, from_scale: float, to_scale: float, start_angle: float, angle: float) -> void:
	if not is_instance_valid(view) or not is_instance_valid(token):
		return
	view.position = from_pos.lerp(to_pos, progress)
	view.scale = Vector2.ONE * lerpf(from_scale, to_scale, progress)
	token.melon_roll_angle = start_angle + angle * progress


## 점프 코너나 옷장 포탈에서 시작한 워프인가: 발판에 먼저 멈춰 발동 연출을 보여 준 뒤 날아가야 한다.
func _is_stage_warp(from_tile: int, to_tile: int) -> bool:
	return from_tile != to_tile and (BoardSpec.jump_corner_targets.has(from_tile) or BoardSpec.portal_tiles.has(from_tile))


## 2단계 분리 이동: (A) 말이 발판에 도착해 멈출 때까지 기다린다 -> (B) 발판이 빛나며 [발동] 배너 0.45초 -> (C) 높은 포물선으로 날아가거나(코너) 줄었다 커지며(포탈) 목적지에 착지 -> (D) 밀려 있던 잡기·함정 연출을 이어서 재생한다.
## 그동안 다른 말의 연출·알림·입력은 _fx_holding()으로 기다린다 (_stage_warps).
func _stage_warp(pawn_id: int, from_tile: int, to_tile: int) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if view == null or pawn == null:
		return
	var generation: int = _fx_generation
	_stage_warps += 1
	var corner: bool = BoardSpec.jump_corner_targets.has(from_tile)
	var pace: float = _motion_pace()
	# A) 발판에 닿을 때까지 (밀려 있던 걸음, 알림 카드, 점프 중인 말)
	while generation == _fx_generation and is_instance_valid(view) and (_fx_running(view) or (_announcer != null and _announcer.holding() and not _fx_gate_open)):
		await get_tree().process_frame
	if generation != _fx_generation or not is_instance_valid(view):
		return
	# B) 발판 발동 연출
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now((0.45 + 0.9) * pace * 1000.0 + 150))
	_tile_glow(from_tile)
	var pad: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(from_tile)
	_impact_ring(pad, Color("ffe066") if corner else Color("99e9f2"), 52.0)
	_burst_shards(pad, Color("ffe066") if corner else Color("99e9f2"), 12)
	Sfx.play(&"launch" if corner else &"warp")
	await get_tree().create_timer(0.45 * pace).timeout
	if generation != _fx_generation or not is_instance_valid(view):
		return
	# C) 목적지로 비행(코너) / 워프(포탈)
	var target: Vector2 = _pawn_position(pawn)
	var target_scale: float = _depth_scale(tile_norm(pawn.current_tile_idx).y)
	if corner:
		_glide(view, target, target_scale, {"dur": 0.45, "arc": 130.0, "peak": 1.3, "pace_cap": pace, "land_tile": to_tile, "land_big": true})
	else:
		_kill_fx(view)
		view.z_index = 4
		view.set_meta("land_tile", to_tile)
		var warp: Tween = create_tween().bind_node(view)
		warp.tween_property(view, "scale", Vector2.ONE * 0.05, 0.22 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		warp.parallel().tween_property(view, "modulate:a", 0.0, 0.22 * pace)
		warp.tween_callback(func() -> void: view.position = target)
		warp.tween_property(view, "scale", Vector2.ONE * target_scale, 0.23 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		warp.parallel().tween_property(view, "modulate:a", 1.0, 0.2 * pace)
		warp.tween_callback(_glide_done.bind(view))
		view.set_meta("fx", warp)
		_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(0.5 * pace * 1000.0 + 80))
	while generation == _fx_generation and is_instance_valid(view) and _fx_running(view):
		await get_tree().process_frame
	if generation != _fx_generation:
		return
	# D) 도착한 칸의 잡기·함정 연출 이어서
	_stage_warps = maxi(_stage_warps - 1, 0)
	if _stage_warps == 0:
		_fx_after_announcer()
		_refresh_pawns()
		_refresh_all()


## 타일 위에 잠깐 떠올랐다 사라지는 짧은 배너.
## 순간이동(옷장·비행기·탑 흩어짐 등): 높이 떠올라 포물선으로 날아가 내려앉는다.
func _on_pawn_warped(pawn_id: int, _from_tile: int, _to_tile: int) -> void:
	if _alkkagi_skip_primary_warp and _alkkagi_controlled.get(pawn_id,{}).get("shooter",false):
		_alkkagi_skip_primary_warp = false
		return
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if view == null or pawn == null:
		return
	view.visible = pawn.carrier == null and not pawn.is_finished
	_refresh_bounty_marks()
	if not _fx_on():
		_on_pawn_stepped(pawn_id, _from_tile, _to_tile)
		return
	if view.has_meta("fx_script") and _fx_running(view):
		return
	# 원인(차원문·폭발 물약·불 정령) 뒤에 이어지는 워프는 그 원인 연출과 앞선 처치 연출 뒤에 선다 (HANDOFF-058)
	var queue_warp: Callable = _enqueue_after_kills if _follow_up_pawns.has(pawn_id) else enqueue_step
	if _is_stage_warp(_from_tile, _to_tile):
		queue_warp.call(_stage_warp.bind(pawn_id, _from_tile, _to_tile), pawn_id)
		return
	var opts: Dictionary = _take_hint(pawn_id)
	var merged: Dictionary = {"arc": 46.0, "peak": 1.35, "dur": 0.55}
	merged.merge(opts, true)
	queue_warp.call(_play_warp_glide.bind(pawn_id, _pawn_position(pawn), _depth_scale(tile_norm(pawn.current_tile_idx).y), merged), pawn_id)


## 큐의 한 단계: 사출된 말을 최종 위치(출발선)로 보내는 연출(장외 홈런 등)을 재생하고 끝날 때까지 기다린다.
func _play_eject_settle(pawn_id: int) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if view == null or pawn == null or not is_instance_valid(view):
		return
	# The FIFO has already waited for the entire capture pose; do not wait twice.
	if _fx_hints.has(pawn_id):
		var hint: Dictionary = _fx_hints[pawn_id]
		if bool(hint.get("homerun", false)):
			hint["delay"] = 0.0
	_settle_pawn_view(view, pawn, true)
	var generation: int = _fx_generation
	while generation == _fx_generation and is_instance_valid(view) and _fx_running(view):
		await get_tree().process_frame


## 큐의 한 단계: 잡힌 말이 회전하며 장외로 날아가 출발선(0번)에 떨어지고, 떨어진 뒤에 주인들이 반응한다 (피격음·프로필 피격).
func _play_capture_eject(pawn_id: int, by_player: int, owner_id: int, cutin_capture: bool, impact_feedback: bool = true) -> void:
	var generation := _fx_generation
	var voice_token := Sfx.play_voice(AvatarCatalog.voice_path(_avatar_for(owner_id), &"hit"))
	while generation == _fx_generation and Sfx.voice_is_active(voice_token):
		await get_tree().process_frame
	Sfx.stop_voice(voice_token)
	if generation != _fx_generation:
		return
	if impact_feedback:
		_fx_impact_at_pawn(pawn_id, 0.0)
	# 처치·사출은 어떤 경우든(잡기·필살기·함정·카드) 보드 밖으로 날아가는 장외 홈런으로 보여 준다 (출발선으로 걸어 돌아가지 않는다).
	_set_hint(pawn_id, {"homerun": true, "arc": 110.0, "spin": 2.0 * TAU, "dur": 0.45, "land_thud": true})
	await _play_eject_settle(pawn_id)
	var ejected: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	# 프로필 반응은 사출이 끝나고 출발선에 떨어진 뒤에 표시한다.
	_profile_react(owner_id, false)
	if by_player != owner_id:
		_profile_react(by_player, true)
	if ejected != null and ejected.revenge_boost and not ejected.has_left_start:
		_revenge_charged_popup(ejected.owner_id, ejected)


## 리벤지 부스터 [획득]: 그 플레이어 모서리 프로필 위에 복수심 장전 문구를 띄운다.
func _revenge_charged_popup(player_id: int, pawn: PlayerPawn = null) -> void:
	if not _fx_on() or not _profiles.has(player_id):
		return
	var panel: Control = _profiles[player_id]["panel"]
	if not panel.is_visible_in_tree():
		return  # 숨긴 내 프로필 자리에 숫자만 떠다니지 않게 (기록 줄에는 이미 남는다)
	var at: Vector2 = get_global_transform().affine_inverse() * panel.get_global_rect().get_center()
	at.x = clampf(at.x, 60.0, size.x - 60.0)
	at.y = clampf(at.y, 60.0, size.y - 60.0)
	_number_pop(at, "+%d" % _revenge_steps(pawn), Color("ff922b"))
	Sfx.play(&"revenge_ignite")
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(120.0 * _motion_pace()))  # 배지는 혼자 떠오르므로 큐를 오래 붙잡지 않는다


## 리벤지 부스터 [발동] = 이동 4단계 중 1단계: 부스터 칸수만큼 로켓으로 먼저 날아가 잠깐 멈추고(경유지라 판정 없음), 2단계로 눈금만큼 한 칸씩 간다.
func _on_revenge_boost_fired(pawn_id: int, base_steps: int, bonus: int, total: int) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	var dice_part: int = maxi(total - bonus, 0)  # 눈금 + 기물 능력 (부스터 뒤에 이어 가는 본 이동)
	_log_line("[리벤지 부스터] %s +%d칸 선행 전진! 이어서 눈금 %d칸" % [_pawn_name(pawn_id), bonus, dice_part], Color("ff922b"))
	if pawn != null:
		_record(pawn.owner_id, "리벤지 부스터 +%d칸 → 눈금 %d칸" % [bonus, dice_part])  # 1.3.1 글 줄이기
	if not _fx_on() or pawn == null:
		return
	_rocket_target[pawn_id] = GameEnums.GOAL_TILE + bonus
	_rocket_followup[pawn_id] = dice_part
	enqueue_step(_play_revenge_launch.bind(pawn_id, base_steps, bonus, total), pawn_id)


## 큐의 한 단계: [리벤지 부스터 발동! 수식] 배너를 띄우고(발사음·화염 링) 0.4초 뒤 출발한다 (부스터 > 쉬고 > 전진의 첫 박자).
## 배너는 혼자 떠 있다 사라진다 (예전: 기본 눈금 0.25초 + 수식 0.45초를 연출 속도 1.7배로 붙잡아 약 1.2초 멈췄다).
func _play_revenge_launch(pawn_id: int, base_steps: int, bonus: int, total: int) -> void:
	Sfx.play(&"rocket")
	screen_shake(6.0, 0.2)
	# 1.3.1 글 줄이기: 가운데 알림은 띄우지 않는다. 말 위의 [리벤지 부스터 +N]·[눈금 N칸] 배지가 같은 말을 하고, 둘이 겹쳐 보였다.
	var view: Node2D = _pawn_views.get(pawn_id)
	if view != null and _pawn_layer != null:
		_impact_ring(view.position, Color("ff6b00"), 58.0)
		_burst_shards(view.position, Color("ff922b"), 14)
	await get_tree().create_timer(REVENGE_LAUNCH_LEAD).timeout


## 점프 부스트 = 이동 4단계 중 4단계: 눈금 이동이 끝난 칸(경유지)의 처치 연출이 다 끝난 뒤, [점프 부스트 +N] 배지와 함께 잠깐 멈췄다가 추가 이동을 시작한다.
func _on_leapfrog_boosted(pawn_id: int, waypoint: int, bonus: int) -> void:
	_log_line("[점프 부스트] %s %d번 칸에서 +%d칸 추가 이동!" % [_pawn_name(pawn_id), waypoint, bonus], Color("ffd43b"))
	_follow_up_pawns[pawn_id] = true
	if not _fx_on():
		return
	_enqueue_after_kills(func() -> void:
		var view: Node2D = _pawn_views.get(pawn_id)
		if view == null or not is_instance_valid(view):
			return
		Sfx.play(&"dash")
		_floating_badge(view.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + Vector2(0, -40), "점프 부스트 +%d" % bonus, Color("ffd43b"), 34)
		await get_tree().create_timer(WAYPOINT_PAUSE).timeout, pawn_id)


## 초증강 아우토반 니트로: 선두 말이 리벤지 부스터처럼 화염을 뿜으며 코너(또는 길을 막은 말이 있는 칸)까지 한 번에 날아간다.
## 엔진은 움직이기 전에 방송하므로 지금 자리에서 출발하고, 한 칸씩 뛰는 걸음은 건너뛴다. 막은 칸의 말 사출은 그 뒤 처치 연출로 이어진다.
func _on_nitro_dashed(pawn_id: int, path: Array[int], blocked: int) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	_log_line("[아우토반 니트로] %s %s" % [_pawn_name(pawn_id), "%d번 칸의 말을 들이받고 멈춤!" % blocked if blocked != -1 else "%d번까지 질주!" % path.back()], Color("ff922b"))
	if not _fx_on() or pawn==null or path.is_empty() or not _pawn_views.has(pawn_id):
		return
	var dash := {"kind":"nitro","pawn":pawn_id,"path":path.duplicate(),"blocked":blocked,"goal_scale":_depth_scale(tile_norm(int(path.back())).y)}
	var victims: Dictionary = {}
	if blocked>=0:
		for leader: PlayerPawn in state.leaders_at(blocked):
			if leader.entity_id==pawn_id or not leader.has_left_start or leader.is_finished:
				continue
			for member: PlayerPawn in leader.stack_members():
				var view: Node2D = _pawn_views.get(member.entity_id)
				if view==null:
					continue
				_kill_fx(view)
				victims[member.entity_id] = {"position":view.position,"visible":view.visible,"scale":view.scale,"rotation":view.rotation,"tint":view.modulate,"z":view.z_index}
				_nitro_victims[member.entity_id] = true
	dash["victims"] = victims
	_note_super(dash)
	_fx_skip_steps[pawn_id] = true
	_nitro_skips[pawn_id] = true
	# Draft play is owned by its SUPER_10 step, which combines lane and movement.
	if not _draft_in_progress():
		enqueue_step(_play_nitro_stage.bind(dash),pawn_id)


func _play_nitro_stage(dash: Dictionary) -> void:
	var stage := SuperFX.NITRO_STAGE.new()
	add_child(stage)
	stage.play(self,dash,_motion_pace())
	while is_instance_valid(stage) and not stage._complete:
		await get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


func _play_bond_stage(pair: Dictionary) -> void:
	var stage := SuperFX.BOND_STAGE.new()
	add_child(stage)
	stage.play(self,pair,_motion_pace())
	while is_instance_valid(stage) and not stage._complete:
		await get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


func _release_nitro_victims(ids: Array) -> void:
	for id: int in ids:
		_nitro_victims.erase(id)
		var view: Node2D = _pawn_views.get(id)
		var pawn: PlayerPawn = state.get_pawn(id) if state!=null else null
		if view!=null and pawn!=null:
			view.rotation = 0.0
			view.modulate = Color.WHITE
			view.z_index = 0
			view.scale = Vector2.ONE*_depth_scale(tile_norm(pawn.current_tile_idx).y)
			view.position = _pawn_position(pawn)
			view.visible = pawn.has_left_start and not pawn.is_finished and pawn.carrier==null


## 큐의 한 단계: 출발선에서 부스터 칸까지 화염 잔상을 남기며 0.28초 만에 낮은 아치로 날아가 쾅 착지한다.
func _play_rocket(pawn_id: int, to_pos: Vector2, to_scale: float, tile: int) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	if view == null or not is_instance_valid(view):
		return
	var start: Vector2 = view.position if view.visible else _tile_center(GameEnums.GOAL_TILE)
	_glide(view, to_pos, to_scale, {"from_pos": start, "dur": 0.28, "arc": 14.0, "pace_cap": 1.0, "land_tile": tile, "land_big": true})
	var generation: int = _fx_generation
	var frame: int = 0
	var previous: Vector2 = start
	while generation == _fx_generation and is_instance_valid(view) and _fx_running(view):
		if frame % 2 == 0:
			_rocket_puff(view.position, view.position.direction_to(previous))
		previous = view.position
		frame += 1
		await get_tree().process_frame
	if generation != _fx_generation or not is_instance_valid(view):
		return
	screen_shake(7.0, 0.22)
	_impact_ring(view.position, Color("ff6b00"), 50.0)
	_floating_badge(view.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + Vector2(0, -42), "리벤지 부스터 +%d" % _revenge_steps(state.get_pawn(pawn_id) if state != null else null), Color("ff922b"), 34)
	# 1단계(부스터) > 쉬고 > 2단계(눈금 이동): 착지하자마자 [눈금 N칸]을 띄우고 REVENGE_REST초 쉰 뒤 한 칸씩 걷는다. 경유지라 아직 판정하지 않는다
	var dice_part: int = int(_rocket_followup.get(pawn_id, 0))
	_rocket_followup.erase(pawn_id)
	if dice_part > 0:
		var bonus_notes: Array = _move_bonus_notes.get(pawn_id, [])
		_move_bonus_notes.erase(pawn_id)
		_floating_badge(view.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + Vector2(0, -78), ("눈금 %d칸" % dice_part) + (" (%s)" % " · ".join(PackedStringArray(bonus_notes)) if not bonus_notes.is_empty() else ""), Color("f8f9fa"), 30)
	await get_tree().create_timer(REVENGE_REST if dice_part > 0 else WAYPOINT_PAUSE).timeout


## 이동 반대쪽으로 말려 올라오는 실제 화염 그림. 짧게 흐려지고 풀로 돌아간다.
func _rocket_puff(at: Vector2, direction: Vector2 = Vector2.UP, color: Color = Color("ff922b")) -> void:
	if not _fx_on() or _pawn_layer == null or not is_inside_tree():
		return
	var puff: Sprite2D = _fx_pool.take(&"rocket_flame")
	if puff == null:
		puff = _fx_pool.adopt(&"rocket_flame", PaintedFx.sprite(PaintedFx.FLAME))
		puff.offset.y = -puff.region_rect.size.y * 0.5
		puff.z_index = 0
		_pawn_layer.add_child(puff)
	_pawn_layer.move_child(puff,0)
	var heading := direction.normalized() if not direction.is_zero_approx() else Vector2.UP
	puff.position = at + Vector2(0, -2)
	puff.rotation = heading.angle() + PI * 0.5
	puff.scale = Vector2(16, 27) / puff.region_rect.size
	puff.modulate = Color(color, color.a * 0.74)
	puff.visible = true
	_mark_oneshot(puff, 0.32)
	var tween: Tween = puff.create_tween().set_parallel(true)
	puff.set_meta(FxPool.TWEEN_META, tween)
	tween.tween_property(puff, "position", puff.position + heading * 14, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(puff, "scale", puff.scale * Vector2(0.65, 1.4), 0.32)
	tween.tween_property(puff, "modulate:a", 0.0, 0.32)
	tween.chain().tween_callback(_fx_pool.give_back.bind(puff))


## 빵집에 멈추면 얻은 것을 분명히 보여 준다: 카드를 받으면 [빵집! 카드 획득] 금빛 알림과 환호, 손패가 가득 차 못 받으면 그 이유를 알려 준다.
func _bakery_feedback(data: Dictionary) -> void:
	if not _fx_on() or bool(data.get("canceled", false)):
		return
	var path: Array = data.get("path", [])
	if path.is_empty():
		return
	var pawn_id: int = int(data["pawn_id"])
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null or pawn.is_finished or pawn.current_tile_idx != int(path.back()) or not BoardSpec.bakery_tiles.has(pawn.current_tile_idx):
		return
	if int(data.get("feast_stack", 0)) >= BeastForest.FEAST_GOAL:
		return  # 잔칫상 막타의 카드 2장은 말에서 한 장씩 이미 날아간다
	var owner_id: int = pawn.owner_id
	var tile: int = pawn.current_tile_idx
	var drawn: StringName = data.get("drawn_card", &"")
	var full: bool = drawn == &"" and (state.hands[owner_id] as Array).size() >= state.hand_limit(owner_id)
	if drawn == &"" and not full:
		return
	var at: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(tile) + Vector2(0, -46)
	# 같은 이동에서 잡기가 있었다면 처치 연출(컷인·사출)이 먼저 나오도록 그 뒤에 세운다 (잡기도 프레임 끝에 큐로 들어간다).
	_enqueue_late(func() -> void:
		if drawn != &"":
			Sfx.play(&"pumpkin_pop" if BoardSpec.shop_kind == &"pumpkin_patch" else &"good")  # 유령 늪 호박 수확은 톡 소리
		await _await_tween(_fly_card_to_profile(at, owner_id, drawn == &""))
		await _await_seconds(BURST_LIFETIME))  # 카드가 프로필에 닿아 터진 파편까지 사라진 뒤에 다음 연출  # 어떤 카드인지는 알려 주지 않는다 (뒷면만 날아간다). 카드가 프로필에 닿을 때까지 다음 연출은 기다린다


## 도착 칸 효과의 원인 공개 (HANDOFF-058 원인 → 이동 → 결과): 엔진이 효과를 정한 순간 부른다. 이미 큐에 선 걸음(이 칸까지) 뒤,
## 이어지는 추가 이동·워프·도착 칸 처치보다 앞에 창·배지를 세운다. 추가 이동이 있으면 그 말의 걸음은 이 연출 뒤에 선다 (_follow_up_pawns).
func _on_tile_event(pawn_id: int, tile: int, kind: StringName, info: Dictionary) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null:
		return
	var owner_id: int = pawn.owner_id
	var show: bool = _fx_on() and _pawn_views.has(pawn_id)
	match kind:
		&"vending":
			var drink: StringName = info.get("drink", &"")
			_log_line("[자판기] P%d: %s! %s" % [owner_id, L10n.t(VendingDrinks.name_of(drink)), L10n.t(VendingDrinks.text_of(drink))], Color("ff8f7a"))
			if drink == &"soda":
				_follow_up_pawns[pawn_id] = true
			if show:
				_enqueue_after_kills(func() -> void: await _play_vending_pull(tile, drink), pawn_id)
		&"cauldron":
			var potion: StringName = info.get("potion", &"")
			var good: bool = WitchPotions.is_good(potion)
			_log_line("[마녀의 가마솥] P%d: %s! %s" % [owner_id, L10n.t(WitchPotions.name_of(potion)), L10n.t(WitchPotions.text_of(potion))], Color("b197fc") if good else Color("ff8787"))
			if WitchPotions.follow_up_steps(potion) != 0:
				_follow_up_pawns[pawn_id] = true
			if show:
				_enqueue_after_kills(func() -> void: await _play_cauldron_brew(tile, potion), pawn_id)
		&"rift":
			var side: StringName = StringName(str(info.get("side", "")))
			var effect: StringName = StringName(str(info.get("effect", "")))
			var detail: Dictionary = info.get("detail", {})
			var text: String = L10n.t(GhostSwamp.text_of(effect))
			if effect == GhostSwamp.PAWN_SWAP and int(detail.get("target", 0)) == -1:
				text = L10n.t("바꿀 적 말이 없어 아무 일도 없었어요")
			if effect == GhostSwamp.WARP or effect == GhostSwamp.PAWN_SWAP:
				_follow_up_pawns[pawn_id] = true
			if show and effect == GhostSwamp.PAWN_SWAP and int(detail.get("target", -1)) >= 0:
				_rift_exchange_targets[pawn_id] = int(detail.target)
			_record(owner_id, "[차원문] %s: %s · %s" % [L10n.t(GhostSwamp.side_name(side)), L10n.t(GhostSwamp.name_of(effect)), text])
			if show:
				_enqueue_after_kills(func() -> void: await _play_rift_open(tile, side, effect, text, owner_id, detail), pawn_id)
		&"feast":
			var stack: int = int(info.get("stack", 1))
			var final: bool = bool(info.get("final", false))
			var spare: bool = StringName(str(info.get("shield", ""))) == &"steps"
			_record(owner_id, ("[잔칫상] 막타! 카드 2장 + 다음 굴림 +2칸" if spare else "[잔칫상] 막타! 카드 2장 + 1회 보호막") if final else L10n.tf("[잔칫상] 고기 %d/%d", [stack, BeastForest.FEAST_GOAL]))
			if show:
				_feast_pending += 1
				_enqueue_after_kills(func() -> void: await _play_feast_visit(tile, stack, final, spare), pawn_id)
		&"plaza":
			var host: StringName = StringName(str(info.get("host", "")))
			if host == BeastForest.TIG:
				_follow_up_pawns[pawn_id] = true
			elif host == BeastForest.LUPO:
				set_deferred("_steal_from", -1)  # 손패가 가득 차 덱으로 간 카드가 다음 카드의 출발지를 바꾸지 않게
			# 결과(받은 장수·막힘)는 엔진이 이 신호 뒤에 info에 적는다: 기록과 연출은 재생할 때 읽는다
			var record_host: Callable = func() -> void:
				_record(owner_id, "[광장] %s: %s" % [L10n.t(BeastForest.name_of(host)), _plaza_result_text(info)], "", false, true)
			if not show:
				record_host.call_deferred()
				return
			_enqueue_after_kills(func() -> void:
				record_host.call()
				await _play_plaza_host(tile, host, info), pawn_id)
		&"spiky":
			# 막혔는지는 엔진이 이 신호 뒤에 info에 적는다: 재생할 때 읽는다 (사출 연출보다 먼저 튀어나온다)
			var record_spiky: Callable = func() -> void:
				var blocked: bool = bool(info.get("blocked", false))
				_record(owner_id, "[스피키] %s" % ("호박밭에서 스피키가 튀어나왔지만 보호막이 막았다!" if blocked else "호박밭에서 스피키가 튀어나와 출발선으로 날아갔다!"), "", false, true)
			if not show:
				record_spiky.call_deferred()
				return
			_enqueue_after_kills(func() -> void:
				record_spiky.call()
				await _play_spiky_pop(tile, bool(info.get("blocked", false))), pawn_id)


## 수인 숲 잔칫상 게이지: 네 칸 모두 바깥쪽 판 테두리에 같은 값(0~3)을 띄운다. 값은 연출 차례에 맞춰 바뀐다 (_feast_pending 동안은 연출이 올린다).
const FOREST_FX = preload("res://scenes/forest_fx.gd")
## 칸 중심에서 판 바깥쪽으로 떨어진 거리 (판 한 변 = 1).
const FEAST_GAUGE_REACH: float = 0.125
var _feast_gauges: Dictionary = {}
var _feast_pending: int = 0


func _build_feast_gauges() -> void:
	if not BeastForest.active():
		return
	for index: int in BoardSpec.bakery_tiles:
		var gauge := FOREST_FX.FeastGauge.new()
		gauge.name = "FeastGauge%d" % index
		_board_layer.add_child(gauge)
		_feast_gauges[index] = gauge
		_place_feast_gauge(index)
	_sync_feast_gauges()


func _place_feast_gauge(index: int) -> void:
	var gauge: Node2D = _feast_gauges.get(index)
	if gauge == null:
		return
	var inward: Vector2 = [Vector2.LEFT, Vector2.DOWN, Vector2.RIGHT, Vector2.UP][mini(index / BoardSpec.side, 3)]
	var center: Vector2 = BoardSkin.track(tile_norm(index)) - inward * FEAST_GAUGE_REACH
	gauge.position = _surface_project(center)
	var along: Vector2 = (_surface_project(center + inward.orthogonal() * 0.1) - gauge.position).normalized()
	gauge.set("along", along if along.x >= 0.0 else -along)


func _sync_feast_gauges() -> void:
	if _feast_pending == 0 and state != null:
		_show_feast_stack(state.feast_stack)


func _show_feast_stack(stack: int) -> void:
	for gauge: Node2D in _feast_gauges.values():
		gauge.set("stack", stack)


## 잔칫상에 멈춘 순간: 고기가 떨어지고 게이지가 찬다. 막타면 네 덩이가 터지며 [잔칫상 대박!], 끝나면 게이지가 빈다.
func _play_feast_visit(tile: int, stack: int, final: bool, spare: bool) -> void:
	var generation: int = _fx_generation
	var pace: float = _motion_pace()
	var at: Vector2 = _pawn_layer.position + _tile_center(tile)
	var drop := FOREST_FX.MeatDrop.new()
	drop.name = "FeastMeatDrop"
	drop.position = at
	drop.final = final
	drop.z_index = 62
	add_child(drop)
	var duration: float = (1.05 if final else 0.62) * pace
	_mark_oneshot(drop, duration + 0.2)
	var tween: Tween = drop.create_tween()
	tween.tween_property(drop, "progress", 0.36, duration * 0.36)
	tween.tween_callback(func() -> void:
		Sfx.play(&"feast_jackpot" if final else &"feast_meat", -5.0)
		_show_feast_stack(stack))
	tween.tween_property(drop, "progress", 1.0, duration * 0.64)
	tween.tween_callback(drop.queue_free)
	if final:
		_floating_badge(at + Vector2(0, -84), "잔칫상 대박!", Color("ffd43b"), 30)
	await _await_freed(drop)
	if generation != _fx_generation:
		return
	_feast_pending = maxi(_feast_pending - 1, 0)
	if final:
		_show_feast_stack(0)
		await _await_tween(_floating_badge(at + Vector2(0, -46), "다음 굴림 +2칸!" if spare else "1회 보호막!", Color("8ce99a"), 24))


## 광장 결과 한 줄 (기록용, 지금 언어로).
func _plaza_result_text(info: Dictionary) -> String:
	var target: int = int(info.get("target", -1))
	match StringName(str(info.get("host", ""))):
		BeastForest.TIG:
			return L10n.t("앞으로 3칸 더 돌진")
		BeastForest.BENNY:
			var got: int = int(info.get("cards", 0))
			return L10n.tf("생떼 카드 %d장 획득", [got]) if got > 0 else L10n.t("손패가 가득 차 카드를 받지 못했어요")
		BeastForest.LUPO:
			if target == -1:
				return L10n.t("훔칠 손패가 없어 덱에서 카드 1장") if int(info.get("cards", 0)) > 0 else L10n.t("훔칠 손패가 없었어요")
			return L10n.tf("%s의 손패 1장을 빼앗았지만 내 손패가 가득 차 덱 밑으로" if bool(info.get("burned", false)) else "%s의 손패 1장 강탈", [L10n.t(_player_name(target))])
		BeastForest.DIANA:
			if target == -1:
				return L10n.t("이 말의 다음 굴림 +2칸" if StringName(str(info.get("shield", ""))) == &"steps" else "이 말에 1회 보호막")
			var victim: PlayerPawn = state.get_pawn(target)
			var who: String = L10n.tf("%s %d번 말", [L10n.t(_player_name(victim.owner_id)), victim.slot])
			return L10n.tf("%s에게 꿀밤! 그런데 보호막이 막았어요" if bool(info.get("blocked", false)) else "%s에게 꿀밤! 출발선으로", [who])
	return ""


## 광장 연출에 크게 띄우는 짧은 효과 문구.
static func _plaza_effect_text(info: Dictionary) -> String:
	match StringName(str(info.get("host", ""))):
		BeastForest.TIG: return "+3칸 돌진!"
		BeastForest.BENNY: return "카드 2장!"
		BeastForest.LUPO: return "카드 1장!" if int(info.get("target", -1)) == -1 else "손패 1장 강탈!"
		BeastForest.DIANA:
			if int(info.get("target", -1)) == -1:
				return "다음 굴림 +2칸!" if StringName(str(info.get("shield", ""))) == &"steps" else "1회 보호막!"
			return "보호막이 막았다!" if bool(info.get("blocked", false)) else "전설의 꿀밤!"
	return ""


## 문장이 튀어나올 때의 소리 (디아나는 꿀밤이 닿는 순간에 따로 낸다).
const PLAZA_CUES: Dictionary = {&"tig": &"tig_roar", &"benny": &"good", &"lupo": &"lupo_snatch"}


## 광장에 사도가 나온다 (원인 공개, 약 1.5초). 이 연출이 끝난 뒤에 돌진·카드·사출이 이어진다.
func _play_plaza_host(tile: int, host: StringName, info: Dictionary) -> void:
	var pace: float = _motion_pace()
	var target: int = int(info.get("target", -1))
	var call_fx := FOREST_FX.HostCall.new()
	call_fx.name = "PlazaHostCall"
	call_fx.size = DESIGN_SIZE
	call_fx.host = host
	call_fx.title = L10n.tf("%s 등장!", [L10n.t(BeastForest.name_of(host))])
	call_fx.effect = L10n.t(_plaza_effect_text(info))
	call_fx.shield = host == BeastForest.DIANA and (target == -1 or bool(info.get("blocked", false)))
	call_fx.target = _pawn_layer.position + _tile_center(tile)
	if host == BeastForest.LUPO and target != -1:
		call_fx.target = _v140_profile_point(target)
	elif host == BeastForest.DIANA and target != -1:
		var view: Node2D = _pawn_views.get(target)  # 사출 연출은 이 뒤에 서므로 말은 아직 제자리에 있다
		if is_instance_valid(view):
			call_fx.target = _pawn_layer.position + view.position
	call_fx.z_index = 61
	add_child(call_fx)
	var duration: float = 1.55 * pace
	_mark_oneshot(call_fx, duration + 0.2)
	var tween: Tween = call_fx.create_tween()
	tween.tween_property(call_fx, "progress", 0.22, duration * 0.22)
	if PLAZA_CUES.has(host):
		tween.tween_callback(func() -> void: Sfx.play(PLAZA_CUES[host], -5.0))
	tween.tween_property(call_fx, "progress", 0.76, duration * 0.54)
	tween.tween_callback(func() -> void:
		if host != BeastForest.DIANA:
			return
		if target == -1:
			Sfx.play(&"good", -4.0)
			return
		Sfx.play(&"diana_bonk", -3.0)
		screen_shake(8.0, 0.14 * pace))
	tween.tween_property(call_fx, "progress", 1.0, duration * 0.24)
	tween.tween_callback(call_fx.queue_free)
	await _await_freed(call_fx)


## 정령산 정령이 깨어난 순간 (불·물·바람은 딱 멈춰서, 땅은 지나가다 멈춰서): 기록 한 줄 + 그 칸 위에 정령 이름. 바람(+1)·불(-1)의 이동은 이 뒤에 선다.
func _on_spirit_triggered(pawn_id: int, tile: int, spirit: StringName) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null or spirit == &"":
		return
	var spirit_def: Dictionary = MountainSpirits.def_of(spirit)
	_record(pawn.owner_id, "[%s] %s" % [L10n.t(MountainSpirits.name_of(spirit)), L10n.t(MountainSpirits.text_of(spirit))])
	if spirit == MountainSpirits.WIND or spirit == MountainSpirits.FIRE:
		_follow_up_pawns[pawn_id] = true
	if not _fx_on() or not _pawn_views.has(pawn_id):
		return
	_enqueue_after_kills(func() -> void:
		await _await_tween(_floating_badge(_tile_center(tile) + _pawn_layer.position + Vector2(0, -46), "%s!" % L10n.t(MountainSpirits.name_of(spirit)), spirit_def["color"], 22)), pawn_id)


## 스피키 튀어나옴 (약 0.9초): 호박이 갈라지는 섬광 + 스피키 컷인 + 화면 흔들림. 막았으면 보호막 링.
func _play_spiky_pop(tile: int, blocked: bool) -> void:
	var pace: float = _motion_pace()
	var sound := Sfx._stream_for(&"spiky_pop")
	var duration := maxf(0.9 * pace, sound.get_length() + 0.02 if sound != null else 0.0)
	var at: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(tile)
	var pop := (preload("res://scenes/swamp_fx.gd")).SpikyPop.new()
	pop.name = "SpikyPop"
	pop.position = at
	pop.blocked = blocked
	pop.z_index = 62
	add_child(pop)
	_mark_oneshot(pop, duration + 0.2)
	Sfx.play(&"spiky_pop", -3.0)
	if not blocked:
		screen_shake(10.0, 0.16 * pace)
	var tween: Tween = pop.create_tween()
	tween.tween_property(pop, "progress", 1.0, duration)
	tween.tween_callback(pop.queue_free)
	await _await_freed(pop)



## All patches rustle, without disclosing the authoritative hidden patch.
func _play_spiky_hide() -> void:
	var generation := _fx_generation
	var pace := _motion_pace()
	var sound := Sfx._stream_for(&"spiky_hide")
	var duration := maxf(0.82 * pace, sound.get_length() + 0.02 if sound != null else 0.0)
	Sfx.play(&"spiky_hide", -6.0)
	for tile: int in BoardSpec.bakery_tiles:
		if generation != _fx_generation: return
		var rustle := (preload("res://scenes/swamp_fx.gd")).PatchHide.new()
		rustle.name = "SwampRustle"
		rustle.position = _pawn_layer.position + _tile_center(tile)
		rustle.z_index = 62
		add_child(rustle)
		_mark_oneshot(rustle, 0.7 * pace)
		var motion := rustle.create_tween()
		motion.tween_property(rustle, "progress", 1.0, 0.48 * pace)
		motion.tween_callback(rustle.queue_free)
		await _await_seconds(0.10 * pace)
	await _await_seconds(maxf(0.42 * pace, duration - BoardSpec.bakery_tiles.size() * 0.10 * pace))


## Portrait -> effect-specific action. Names/descriptions remain in the action log.
func _play_rift_open(tile: int, side: StringName, effect: StringName, _text: String = "", owner: int = 1, detail: Dictionary = {}) -> void:
	var pace := _motion_pace()
	var cue: StringName = &"shady_laugh" if side == GhostSwamp.SHADY else &"rim_chime"
	var opened_sound := Sfx._stream_for(&"rift_open")
	var character_sound := Sfx._stream_for(cue)
	var duration := maxf(1.45 * pace, opened_sound.get_length() + 0.02 if opened_sound != null else 0.0)
	duration = maxf(duration, 0.32 * pace + (character_sound.get_length() if character_sound != null else 0.0) + 0.02)
	var portal := (preload("res://scenes/swamp_fx.gd")).RiftPortal.new()
	portal.name = "RiftOpenMotion"
	portal.size = DESIGN_SIZE
	portal.shady = side == GhostSwamp.SHADY
	portal.effect = effect
	portal.card_count = int(detail.get("cards", 0))
	portal.source = _v140_profile_point(owner)
	portal.target = _pawn_layer.position + _tile_center(int(detail.get("to", tile)))
	portal.z_index = 61
	add_child(portal)
	_mark_oneshot(portal, duration + 0.2)
	Sfx.play(&"rift_open", -5.0)
	var tween := portal.create_tween()
	tween.tween_property(portal, "progress", 0.23, 0.32 * pace)
	tween.tween_callback(func() -> void: Sfx.play(cue, -6.0))
	tween.tween_property(portal, "progress", 1.0, duration - 0.32 * pace)
	tween.tween_callback(portal.queue_free)
	await _await_freed(portal)


## Actual pawn views disappear into paired portals and reappear at resolved locations.
func _play_rift_exchange(a_id: int, b_id: int, a_at: Vector2, b_at: Vector2) -> void:
	var a: Node2D = _pawn_views.get(a_id)
	var b: Node2D = _pawn_views.get(b_id)
	if not is_instance_valid(a) or not is_instance_valid(b): return
	var generation := _fx_generation
	var pace := _motion_pace()
	_kill_fx(a)
	_kill_fx(b)
	var a_scale := a.scale
	var b_scale := b.scale
	a.set_meta("rift_original_scale", a_scale)
	b.set_meta("rift_original_scale", b_scale)
	for at: Vector2 in [a.position, b.position]:
		var ring := (preload("res://scenes/swamp_fx.gd")).RiftRing.new()
		ring.position = _pawn_layer.position + at
		ring.z_index = 60
		add_child(ring)
		_mark_oneshot(ring, 0.8 * pace)
		var ripple := ring.create_tween()
		ripple.tween_property(ring, "progress", 1.0, 0.55 * pace)
		ripple.tween_callback(ring.queue_free)
	var motion := create_tween().set_parallel(true)
	motion.tween_property(a, "scale", Vector2.ONE * 0.03, 0.20 * pace)
	motion.tween_property(b, "scale", Vector2.ONE * 0.03, 0.20 * pace)
	motion.chain().tween_callback(func() -> void:
		a.position = a_at
		b.position = b_at)
	motion.chain().tween_property(a, "scale", a_scale, 0.27 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.parallel().tween_property(b, "scale", b_scale, 0.27 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	a.set_meta("fx", motion)
	b.set_meta("fx", motion)
	Sfx.play(&"warp", -8.0)
	var sound := Sfx._stream_for(&"warp")
	while generation == _fx_generation and motion.is_running():
		await get_tree().process_frame
	if motion.is_valid(): motion.kill()
	if is_instance_valid(a) and a.has_meta("rift_original_scale"):
		a.scale = a_scale
		a.remove_meta("rift_original_scale")
		if a.get_meta("fx", null) == motion: a.remove_meta("fx")
	if is_instance_valid(b) and b.has_meta("rift_original_scale"):
		b.scale = b_scale
		b.remove_meta("rift_original_scale")
		if b.get_meta("fx", null) == motion: b.remove_meta("fx")
	if generation == _fx_generation and sound != null:
		await _await_seconds(maxf(0.0, sound.get_length() + 0.02 - 0.47 * pace))


## 물약 색 (마녀의 가마솥 연출).
const POTION_COLORS: Dictionary = {
	&"power": Color("ff6b6b"), &"swift": Color("74c0fc"), &"guard": Color("ffd43b"), &"frog": Color("8ce99a"), &"boom": Color("ff922b"),
}


## 가마솥 끓이기 연출 한 번 (약 2.6초): 자판기 창과 같은 크기의 창에 가마솥이 끓고 물약 병이 솟은 뒤, 물약 이름과 효과가 크게 보이고 배지가 말 위로 올라간다.
func _play_cauldron_brew(tile: int, potion: StringName) -> void:
	if not WitchPotions.ids().has(potion):
		return
	var pace: float = _motion_pace()
	var good: bool = WitchPotions.is_good(potion)
	var panel := PanelContainer.new()
	panel.name = "CauldronBrewModal"
	panel.size = Vector2(560, 360)
	panel.position = (get_viewport_rect().size - panel.size) / 2.0
	panel.pivot_offset = panel.size / 2.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 61
	panel.add_theme_stylebox_override("panel", _style(Color(0.11, 0.07, 0.17, 0.97), Color("b197fc"), 5, 22, 0, 0))
	panel.modulate.a = 0.0
	panel.scale = Vector2.ONE * 0.85
	add_child(panel)
	_mark_oneshot(panel, 3.2 * pace)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(holder)
	var color: Color = POTION_COLORS.get(potion, Color.WHITE)
	var title: Label = _make_label("마녀의 가마솥", 28, Color("d0bfff"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(0, 14)
	title.size = Vector2(panel.size.x, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(title)
	var view := CauldronBrewView.new()
	view.name = "Cauldron3D"
	view.position = Vector2(20, 58)
	view.size = Vector2(290, 280)
	holder.add_child(view)
	view.play(potion, color, good, pace)
	var name_label: Label = _make_label(L10n.t(WitchPotions.name_of(potion)) + "!", 40, color)
	name_label.name = "PotionName"
	name_label.add_theme_constant_override("outline_size", 8)
	name_label.add_theme_color_override("font_outline_color", Color("1b0f29"))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(310, 148)
	name_label.size = Vector2(230, 90)
	name_label.modulate.a = 0.0
	holder.add_child(name_label)
	var effect_label: Label = _make_label(L10n.t(WitchPotions.text_of(potion)), 26, Color("fff3bf") if good else Color("ffc9c9"))
	effect_label.name = "PotionEffect"
	effect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	effect_label.position = Vector2(310, 248)
	effect_label.size = Vector2(230, 70)
	effect_label.modulate.a = 0.0
	holder.add_child(effect_label)
	var effect_text: String = effect_label.text
	var badge_at: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(tile) + Vector2(0, -46)
	Sfx.play(&"ui_click", -4.0)
	var reveal_at: float = CauldronBrewView.BREW_TIME + 0.15
	var tween: Tween = panel.create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate:a", 1.0, 0.22 * pace)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.28 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(name_label, "modulate:a", 1.0, 0.2 * pace).set_delay(reveal_at * pace)
	tween.tween_property(effect_label, "modulate:a", 1.0, 0.2 * pace).set_delay((reveal_at + 0.25) * pace)
	tween.tween_callback(func() -> void: Sfx.play(&"good" if good else &"bad", -4.0)).set_delay(reveal_at * pace)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3 * pace).set_delay(2.65 * pace)
	var badge: Array[Tween] = []
	tween.chain().tween_callback(func() -> void:
		badge.append(_floating_badge(badge_at, effect_text, color.lightened(0.15), 26))
		panel.queue_free())
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(3000.0 * pace))
	# 창이 닫히고 말 위 효과 배지가 다 떠오를 때까지 이 단계 안에서 기다린다 (그 전에 템포 업 경고음 등이 겹치지 않게)
	await _await_freed(panel)
	if not badge.is_empty():
		await _await_tween(badge[0])


## 음료수 캔 색 (자판기 연출).
const VENDING_CAN_COLORS: Dictionary = {
	&"energy": Color("ffd43b"), &"coffee": Color("a9744f"), &"soda": Color("4dabf7"), &"ion": Color("63e6be"), &"milk": Color("f1f3f5"),
}


## 자판기 뽑기 연출 한 번 (약 2.5초): 일기토 룰렛 창과 같은 크기(560x360)의 창이 화면 가운데에 떠서, 자판기에서 캔이 툭 떨어지고
## 음료 이름과 버프가 크게 보인 뒤, 버프 배지가 말 위로 올라간다. 끝날 때까지 다음 연출은 기다린다.
func _play_vending_pull(tile: int, drink: StringName) -> void:
	if not VendingDrinks.ids().has(drink):
		return
	var pace: float = _motion_pace()
	var panel := (preload("res://scenes/vending_pull_modal.gd")).new()
	panel.name = "VendingPullModal"
	panel.size = Vector2(560, 360)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 61
	panel.add_theme_stylebox_override("panel", _style(Color(0.063, 0.086, 0.14, 0.97), Color("ffd43b"), 5, 22, 0, 0))
	panel.modulate.a = 0.0
	add_child(panel)
	_mark_oneshot(panel, 3.2 * pace)
	var can_color: Color = VENDING_CAN_COLORS.get(drink, Color.WHITE)
	var title: Label = _make_label("자판기", 28, Color("ffd43b"))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.position = Vector2(0, 14)
	title.size = Vector2(panel.size.x, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var stage := (preload("res://scenes/vending_pull_3d.gd")).new()
	stage.name = "Vending3D"
	stage.position = Vector2(20,58)
	stage.size = Vector2(520,280)
	panel.add_child(stage)
	stage.play(drink,pace)
	var name_label: Label = _make_label(L10n.t(VendingDrinks.name_of(drink)) + "!", 40, can_color)
	name_label.name = "DrinkName"
	name_label.add_theme_constant_override("outline_size", 8)
	name_label.add_theme_color_override("font_outline_color", Color("1b1405"))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.position = Vector2(310, 148)
	name_label.size = Vector2(230, 90)
	name_label.modulate.a = 0.0
	panel.add_child(name_label)
	var buff_label: Label = _make_label(L10n.t(VendingDrinks.text_of(drink)), 26, Color("fff3bf"))
	buff_label.name = "DrinkBuff"
	buff_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	buff_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	buff_label.position = Vector2(310, 248)
	buff_label.size = Vector2(230, 70)
	buff_label.modulate.a = 0.0
	panel.add_child(buff_label)
	var buff_text: String = buff_label.text
	var badge_at: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(tile) + Vector2(0, -46)
	Sfx.play(&"ui_click", -4.0)
	var tween: Tween = panel.create_tween()
	panel.set_meta("vending_tween",tween)
	tween.set_parallel(true)
	panel.opening_scale = 0.85
	tween.tween_property(panel, "modulate:a", 1.0, 0.22 * pace)
	tween.tween_property(panel, "opening_scale", 1.0, 0.28 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(name_label, "modulate:a", 1.0, 0.2 * pace).set_delay(1.4 * pace)
	tween.tween_property(buff_label, "modulate:a", 1.0, 0.2 * pace).set_delay(1.65 * pace)
	tween.tween_callback(func() -> void: Sfx.play(&"good", -4.0)).set_delay(1.4 * pace)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3 * pace).set_delay(2.65 * pace)
	var badge: Array[Tween] = []
	tween.chain().tween_callback(func() -> void:
		badge.append(_floating_badge(badge_at, buff_text, can_color.lightened(0.15), 26))
		panel.queue_free())
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(3000.0 * pace))
	# 창이 닫히고 말 위 버프 배지가 다 떠오를 때까지 이 단계 안에서 기다린다 (그 전에 템포 업 경고음 등이 겹치지 않게)
	await _await_freed(panel)
	if not badge.is_empty():
		await _await_tween(badge[0])


## 코너에 정확히 도착해 받은 버프: 그 말 위에 [다음 굴림 +N]이 떠오른다.
func _corner_buff_feedback(data: Dictionary) -> void:
	var buff: int = int(data.get("corner_buff", 0))
	if buff <= 0 or not _pawn_views.has(int(data["pawn_id"])):
		return
	var owner_id: int = int(data["player_id"]) if data.has("player_id") else manager.current_player_id()
	var tile: int = int((data["path"] as Array).back()) if not (data["path"] as Array).is_empty() else -1
	_log_line("[코너 도착] P%d: 다음 굴림 +%d!" % [owner_id, buff], Color("8ce99a"))
	if tile == -1 or not _fx_on():
		return
	var at: Vector2 = (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + _tile_center(tile) + Vector2(0, -46)
	_enqueue_late(func() -> void:
		Sfx.play(&"good", -6.0)
		await _await_tween(_floating_badge(at, "다음 굴림 +%d" % buff, Color("8ce99a"), 26)))


## 테스트용: move_resolved 없이 빵집 알림만 확인한다.
func _enqueue_bakery_for_test(data: Dictionary) -> void:
	_bakery_feedback(data)


## 큐의 한 단계: 말이 포물선으로 날아가 내려앉을 때까지 기다린다.
func _play_warp_glide(pawn_id: int, to_pos: Vector2, to_scale: float, options: Dictionary) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	if view == null or not is_instance_valid(view):
		return
	_glide(view, to_pos, to_scale, options)
	var generation: int = _fx_generation
	while generation == _fx_generation and is_instance_valid(view) and _fx_running(view):
		await get_tree().process_frame


# ---------------------------------------------------------------------------
# 갱신
# ---------------------------------------------------------------------------

## 화면 전체를 상태에 맞춘다. 행동 하나를 처리하는 동안(_begin_refresh_batch ~ _end_refresh_batch)에는 요청만 모아 두고
## 행동이 끝날 때 한 번만 그린다: 행동 하나가 신호 여러 개(단계 변경·이벤트·로그)를 내며 매번 프로필·손패·버튼을 다시 그리던 것이
## 웹에서 끊김(한 번에 수십 ms 멈춤)의 주원인이었다. 묶음 밖에서는 예전처럼 바로 그린다.
## [KR / EN] 토글: 글자는 자동 번역 노드가 알아서 바뀌고, 보드판 말 라벨(한두 글자)과 손패 카드(이름 글자 크기를 언어에 맞춤)만 다시 그린다.
func _on_language_changed() -> void:
	if not is_inside_tree() or manager == null or manager.state == null:
		return
	_refresh_all()
	_refresh_speed_button()
	if _dock != null:
		_refresh_hands()


func _refresh_all() -> void:
	if manager == null or manager.state == null:
		return
	state = manager.state
	if _refresh_batch > 0:
		_refresh_queued = true
		return
	_refresh_now()


## 행동 처리 묶음 시작 (겹쳐 불러도 된다).
func _begin_refresh_batch() -> void:
	_refresh_batch += 1


## 행동 처리 묶음 끝: 그 사이 요청된 화면 갱신을 한 번에 그린다.
func _end_refresh_batch() -> void:
	_refresh_batch = maxi(_refresh_batch - 1, 0)
	if _refresh_batch == 0 and _refresh_queued:
		_refresh_now()


func _refresh_now() -> void:
	_sync_tool_pick()
	_refresh_queued = false
	refresh_count += 1
	if manager != null and manager.state != null:
		_refresh_appease_popup()  # 회유책 창: 답하면 닫히고, 내 턴에 떠 있으면 연다
	if manager == null or manager.state == null:
		return
	state = manager.state
	if not has_meta("button_board_theme") or bool(get_meta("button_board_theme")) != _city_buttons():
		_refresh_board_buttons()
	_refresh_header()
	_refresh_players()
	_refresh_hack_window()
	_refresh_laws()
	_refresh_tiles()
	_refresh_npc_danger()
	_refresh_pawns()
	_refresh_hands()
	_refresh_controls()
	_refresh_turn_focus()
	_refresh_ai_turn_hint()
	_refresh_overlays()
	_refresh_super_marks()
	if _draw_fx != null:
		_draw_fx.set_deck_visible(not _draft_in_progress() and not _intro_blocks() and not manager.is_game_over and _result_overlay == null)
	_check_round_banner()
	_check_turn_banner()


## 제한 시간 효과음: 내가 정할 차례에 남은 시간이 5초 안으로 들어오면 1초마다 째깍, 시간이 다 돼 넘어가면 부저.
## 타이머를 화면에 보여 주는 판(타이머 켜기·온라인)에서만 울린다.
func _update_time_pressure(delta: float) -> void:
	var left: float = manager.phase_time_left
	var serial: int = manager.phase_serial
	if serial != _pressure_serial:
		# 째깍거리던 단계가 시간이 다 돼서 끝났다 (마지막 프레임에 남은 시간이 한 프레임 안쪽이었다)
		if _pressure_second != -1 and _pressure_left <= delta * 3.0 + 0.05 and _fx_on():
			Sfx.play(&"timeout")
		_pressure_serial = serial
		_pressure_second = -1
	var visible_timer: bool = (_timer_check != null and _timer_check.button_pressed) or net != null
	var waiting_on_me: bool = manager.current_state == TurnManager.State.PHASE_ROUND_START or not (ai_mode or net != null) or manager.current_player_id() == local_player_id
	if visible_timer and waiting_on_me and not manager.is_game_over and _fx_on() and left > 0.0 and left <= 5.0 and int(ceilf(left)) != _pressure_second:
		_pressure_second = int(ceilf(left))
		Sfx.play(&"timer_tick")
	_pressure_left = left
	_refresh_timeout_notice(visible_timer and waiting_on_me and not manager.is_game_over, left)


## UX-14 (HANDOFF-096): 혼자 하는 판에서 컴퓨터 차례면 기물 독 위에 한 줄. 1x일 때만 배속 버튼 자리를 알려 준다.
func _refresh_ai_turn_hint() -> void:
	var hint: Label = get_node_or_null("AiTurnHint") as Label
	var shown: bool = manager != null and state != null and ai_mode and net == null and _is_bot_turn() and not manager.is_game_over \
			and _pawn_bar != null and not _hand_open and _draft_overlay == null and _result_overlay == null and not _intro_blocks()
	if not shown:
		if hint != null:
			hint.visible = false
		return
	if hint == null:
		hint = Label.new()
		hint.name = "AiTurnHint"
		hint.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.add_theme_font_size_override("font_size", MobileSupport.text_px(13))
		hint.add_theme_color_override("font_color", UiSkin.INK)
		hint.add_theme_stylebox_override("normal", _style(Color("fbf4dfe6"), Color("a88660"), 1, 10, 0, 3))
		(hint.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_left = 12.0
		(hint.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_right = 12.0
		add_child(hint)
	var template: String = "컴퓨터 %d 차례 · 우상단 [1x ▶]로 배속 변경 가능" if GameSession.game_speed <= 1 else "컴퓨터 %d 차례"
	hint.text = L10n.tf(template, [manager.current_player_id()])
	hint.reset_size()
	var dock_top: float = _pawn_bar.position.y + _pawn_bar.size.y * (1.0 - _pawn_bar.scale.y)
	hint.position = Vector2(_pawn_bar.position.x + (_pawn_bar.size.x - hint.size.x) * 0.5, dock_top - hint.size.y - 6.0)
	hint.visible = true


## UX-07: 다단계 도구(러시안·해적·악어 룰렛, 블랙잭, 야추, 홀덤, 탄산 흔들기)를 쓰는 중 남은 시간이 3초 안이면
## 굴리기 버튼 위에 [시간이 끝나면 현재 N칸으로 자동 이동해요] 한 줄을 띄운다 (시간이 다 되면 엔진이 cash_out으로 그 값을 확정한다).
const TIMEOUT_NOTICE_SECONDS: float = 3.0


func _refresh_timeout_notice(timer_shown: bool, left: float) -> void:
	var notice: Label = get_node_or_null("TimeoutNotice") as Label
	var steps: int = -1
	if timer_shown and left > 0.0 and left <= TIMEOUT_NOTICE_SECONDS and manager.current_state == TurnManager.State.PHASE_ROLL_WAIT:
		var tool: BaseJudgmentTool = state.tools.get(manager.current_player_id())
		steps = tool.pending_steps() if tool != null and tool.has_pending_state() else -1
	if steps < 0:
		if notice != null:
			notice.visible = false
		return
	if notice == null:
		notice = Label.new()
		notice.name = "TimeoutNotice"
		notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notice.z_index = 40
		notice.add_theme_font_size_override("font_size", MobileSupport.text_px(14))
		notice.add_theme_color_override("font_color", Color("7a3d00"))
		notice.add_theme_stylebox_override("normal", _style(Color("fff4dc"), Color("ff922b"), 2, 10, 8, 3))
		add_child(notice)
	var text: String = L10n.tf("시간이 끝나면 현재 %d칸으로 자동 이동해요", [steps])
	if notice.text != text or not notice.visible:
		notice.text = text
		notice.visible = true
		notice.reset_size()
		var anchor: Vector2 = _roll_button.position + Vector2(_roll_button.size.x * 0.5, 0.0)
		var view: Vector2 = get_viewport_rect().size
		notice.position = Vector2(clampf(anchor.x - notice.size.x * 0.5, 8.0, view.x - notice.size.x - 8.0), maxf(anchor.y - POWER_GAUGE_SIZE.y - POWER_GAUGE_GAP * 2.0 - notice.size.y, 8.0))


func _phase_text() -> String:
	var text: String = _phase_name(manager.current_state)
	if ((_timer_check != null and _timer_check.button_pressed) or net != null) and manager.phase_time_left > 0.0:
		text += "  (%.1f초)" % manager.phase_time_left
	return text


func _refresh_header() -> void:
	_phase_label.text = _phase_text()
	_refresh_augment_timeline()
	_refresh_direction()
	var queue_text: String = "남은 이동 대기열: %s" % str(manager.move_queue) if not manager.move_queue.is_empty() else ""
	if manager.command_stack != null and manager.command_stack.interrupt_count() > 0:
		queue_text += "   개입 대기 카드: %d장 (나중에 낸 카드부터 실행)" % manager.command_stack.interrupt_count()
	if _fx_busy:
		queue_text = ""  # 굴림 연출 중에는 결과가 먼저 새지 않게 숨긴다
	_queue_label.text = queue_text
	_queue_label.visible = queue_text != ""


func _refresh_direction() -> void:
	var reversed: bool = manager.turn_direction == -1
	if _dir_left != null:
		# 정방향은 출발선에서 반시계: 보드 오른쪽은 위로, 왼쪽은 아래로. 우노 리버스(역방향)면 둘 다 뒤집힌다.
		_dir_right.rotation = deg_to_rad(90.0 if reversed else -90.0)
		_dir_left.rotation = deg_to_rad(-90.0 if reversed else 90.0)
		var tint: Color = Color("ffa94d") if reversed else Color("ff6b6b")
		for node: Node2D in [_dir_left, _dir_right]:
			for chevron: Node in node.get_children():
				(chevron as FlatPolygon).color = Color(tint.r, tint.g, tint.b, 0.4)
	if not _tag_labels.has(GameEnums.GOAL_TILE):
		return
	var start_tag: Label = _tag_labels[GameEnums.GOAL_TILE]
	start_tag.text = "▼역순" if reversed else "▲출발"
	start_tag.visible = reversed
	start_tag.add_theme_color_override("font_color", Color("ffe8cc") if reversed else Color("f8f9fa"))


## 보드 양옆에 은은하게 깜빡이는 진행 방향 쌍화살표 (>>). 회전은 _refresh_direction이 정한다.
func _build_direction_icons() -> void:
	for side: int in 2:
		var icon := Node2D.new()
		icon.position = Vector2(352, 346) if side == 0 else Vector2(1014, 346)
		icon.visible = false  # 마름모 보드에서는 양옆 쌍화살표를 쓰지 않는다 (진행 방향은 코너 화살표가 알린다)
		icon.z_index = 0  # 오버레이(증강 선택·결과 등)보다 아래: 같은 z면 나중에 추가된 노드가 위에 그려진다
		for index: int in 2:
			var chevron := FlatPolygon.new()
			chevron.polygon = PackedVector2Array([Vector2(-8, -20), Vector2(2, -20), Vector2(14, 0), Vector2(2, 20), Vector2(-8, 20), Vector2(4, 0)])
			chevron.position = Vector2(-10 + index * 16, 0)
			chevron.color = Color(1.0, 0.42, 0.42, 0.4)
			icon.add_child(chevron)
		add_child(icon)
		var pulse: Tween = icon.create_tween().set_loops()
		pulse.tween_property(icon, "modulate:a", 0.45, 1.1).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(icon, "modulate:a", 1.0, 1.1).set_trans(Tween.TRANS_SINE)
		if side == 0:
			_dir_left = icon
		else:
			_dir_right = icon


## 말의 움직임 연출(잡기 등)이 진행 중이거나 곧 시작될 예정인가. 이때는 다음 턴 안내·강조를 미뤄 한꺼번에 일어나지 않게 한다.
## include_beat=false면 행동 뒤 여운 박자(_beat_until_msec)는 빼고 본다: 증강 창이 자기 여운을 움직임으로 착각해 박자를 끝없이 다시 거는 일을 막는다.
func _fx_motion_pending(include_beat: bool = true) -> bool:
	if not _fx_on():
		return false
	if _draw_fx != null and _draw_fx.busy():
		return true
	if _capture_cutin != null and _capture_cutin.busy():
		return true
	if _stage_warps > 0 or _presentation_active():
		return true
	# 굴림 연출·실패 알림이 진행 중이면 아직 이전 플레이어의 턴이다 (결과를 다 보여 준 뒤에야 다음 턴으로 넘어간다).
	if _fx_busy or (_announcer != null and _announcer.holding()):
		return true
	var now: int = Time.get_ticks_msec()
	if now < _fx_until_msec or (include_beat and now < _beat_until_msec):
		return true
	for view: Node2D in _pawn_views.values():
		if _fx_running(view):
			return true
	for hint: Dictionary in _fx_hints.values():
		if now - int(hint.get("t", 0)) < 2500:
			return true
	return false


## 연출이 끝날 때까지 턴·라운드 안내를 미룬다 (끝나면 _process가 화면을 다시 갱신해 안내가 뜬다).
func _defer_for_motion() -> bool:
	if _fx_motion_pending():
		_motion_retry = true
		return true
	return false


## 프로필의 현재 턴 강조는 말의 움직임이 끝날 때까지 이전 턴 플레이어에 머문다 (순서: 잡기 연출 -> 다음 턴으로 넘어감).
func _shown_turn_player() -> int:
	if _fx_motion_pending() and _shown_turn != -1:
		_motion_retry = true
		return _shown_turn
	_shown_turn = manager.current_player_id()
	return _shown_turn


func _npc_runner_name(display_id: StringName) -> String:
	if display_id==NpcSweep.BEAM_ID:return "롤링 양성자빔"
	if display_id==NpcSweep.TOP_ID:return "황금장방형 팽이"
	if display_id==NpcSweep.TRUCK_ID:return "이세계 트럭"
	if display_id == &"TRAIN":
		return "폭주 기관차"
	if display_id == NpcSweep.BEAM_ID:
		return "롤링 양성자빔"
	return "사료스탕스" if display_id == &"SUM_01" else "와구와구 유령"


## 소환 카드·폭주 기관차: 알림이 먼저 뜨고(어디서 출발하는지만), 기물이 길을 따라 달린 다음 결과(사출 수)가 나온다. 사출 연출은 그 뒤에 이어진다.
func _on_npc_swept(display_id: StringName, path: Array[int], ejected: Array[int]) -> void:
	if display_id==&"TRAIN":
		_play_train_sweep(path,ejected)
		return
	var runner: String = _npc_runner_name(display_id)
	var outcome: String = "%d번 → %d번 질주! " % [path[0], path[-1]]
	if display_id == &"TRAIN":
		outcome += "말 %d개 사출, 함정 파괴" % ejected.size()
	elif ejected.is_empty():
		outcome += "아무도 못 잡아 보드에 남아 계속 전진합니다"
	else:
		outcome += "말 %d개를 잡고 사라졌습니다" % ejected.size()
	_announce("초증강" if display_id == &"TRAIN" else "소환", "초증강 발동!" if display_id == &"TRAIN" else "중립 기물 출동!", "", Color("fa5252"), null, 0.8, true, {"key": "super" if display_id == &"TRAIN" else "npc"})
	var npc_id: int = -1
	var behavior: int = GameEnums.NpcBehavior.PATROL_REVERSE if display_id == &"SUM_02" else GameEnums.NpcBehavior.CHASE_NEAREST
	for npc: NeutralNPC in state.npcs:
		if npc.display_id == display_id:
			npc_id = npc.entity_id
	var steps: Array = path.slice(1)
	_play_npc_run(display_id, behavior, path[0], steps, npc_id, func() -> void:
		_log_line("[%s] %s" % [runner, outcome], Color("fa5252"))
		_record(-1, "%s %s" % [_bq(runner), outcome]), not ejected.is_empty())


func _build_train_stage() -> void:
	_train_stage = RunawayTrainStage.new()
	_train_stage.name = "RunawayTrainPresentation"
	add_child(_train_stage)
	# Rails cover tile artwork, while pieces remain readable above the rails.
	# The HUD stays above the presentation; launched pawns still use z=12.
	move_child(_train_stage,_pawn_layer.get_index())
	_train_stage.tile_passed.connect(_train_contact)
	_train_stage.pose_changed.connect(_train_pose)

func _train_plane() -> Transform2D:
	var at := _project(Vector2.ZERO)
	return _pawn_layer.transform*Transform2D(_project(Vector2.RIGHT)-at,_project(Vector2.DOWN)-at,at)

## A small world-only camera move: board, pawns and train share one transform.
## HUD stays still, and layout/resizing can reapply this without accumulating drift.
func _train_camera_step() -> void:
	_train_camera_weight = _train_stage.camera_weight() if _train_stage != null else 0.0
	var zoom := 1.0+0.12*_train_camera_weight
	var center := BOARD_ORIGIN+Vector2.ONE*BOARD_SIZE*0.5
	var focus := _project(_train_stage.camera_focus()) if _train_camera_weight>0.0 else center
	var offset := _off_center+center*(1.0-zoom)+(center-focus)*0.16*_train_camera_weight
	_board_layer.scale = Vector2.ONE*zoom
	_pawn_layer.scale = Vector2.ONE*zoom
	_board_layer.position = offset
	_pawn_layer.position = offset

func _on_train_sweep_started(display_id: StringName, path: Array[int]) -> void:
	if display_id == NpcSweep.BEAM_ID:
		_beam_prepare(path)
		return
	if display_id!=&"TRAIN" or not _fx_on():
		return
	for tile: int in path:
		if tile==GameEnums.GOAL_TILE:
			continue
		for attachment: TileAttachment in state.board.get_tile(tile).attachments:
			if attachment.attachment_id.begins_with("TRP"):
				_train_trap_hold[tile] = true
		for pawn: PlayerPawn in state.leaders_at(tile):
			if not pawn.has_left_start or pawn.is_finished:
				continue
			for member: PlayerPawn in pawn.stack_members():
				var view: Node2D = _pawn_views.get(member.entity_id)
				if view!=null:
					_kill_fx(view)
					_train_controlled[member.entity_id] = {"tile":tile,"position":view.position,"visible":view.visible,"hit":-1.0}

func _play_train_sweep(path: Array[int], ejected: Array[int]) -> void:
	if not _fx_on() or path.size()<2:
		_train_release()
		return
	var route := path.duplicate()
	var count := ejected.size()
	enqueue_step(func() -> void:
		var generation := _fx_generation
		_train_stage.play(route,_motion_pace(),_train_plane)
		while generation==_fx_generation and _train_stage.mode!=&"idle":
			await get_tree().process_frame
		if generation!=_fx_generation:
			return
		_train_release()
		_refresh_tiles()
		_log_line("[폭주 기관차] %d번 → %d번 질주! 말 %d개 사출 · 경로의 함정 파괴" % [route[0],route[-1],count],Color("fa5252"))
		_record(-1,"폭주 기관차 · 말 %d개 사출" % count))

func _train_contact(tile: int) -> void:
	var hit := false
	for id: int in _train_controlled:
		var info: Dictionary = _train_controlled[id]
		if int(info.tile)==tile and float(info.hit)<0.0:
			info.hit = _train_stage.contact_times[tile]
			var view: Node2D = _pawn_views.get(id)
			if view!=null:
				view.z_index = 12
			hit = true
	if _train_trap_hold.has(tile):
		_train_trap_hold.erase(tile)
		_refresh_tiles()
		_burst_shards(_tile_center(tile),Color("b995eb"),10)
		hit = true
	if hit:
		Sfx.play(&"slam",-4.0,0.02,1.12)
		_train_impact(_tile_center(tile))
		_burst_shards(_tile_center(tile),Color("ffe5a1"),8)
		screen_shake(3.5,0.12)

func _train_impact(at: Vector2) -> void:
	var ring := Line2D.new()
	ring.position = at+Vector2(0,-10)
	ring.width = 2.5
	ring.closed = true
	ring.default_color = Color("ffe0a3")
	ring.z_index = 17
	_pawn_layer.add_child(ring)
	var tween := create_tween()
	tween.tween_method(func(p: float) -> void:
		ring.points = _circle_points(lerpf(7.0,29.0,p),32)
		ring.modulate.a = 1.0-p,0.0,1.0,0.24*_motion_pace())
	tween.tween_callback(ring.queue_free)

func _train_pose() -> void:
	if _train_stage==null:
		return
	_train_camera_step()
	for id: int in _train_controlled:
		var info: Dictionary = _train_controlled[id]
		var view: Node2D = _pawn_views.get(id)
		if view==null:
			continue
		if float(info.hit)<0.0:
			view.position = info.position
			view.visible = info.visible
			continue
		var age := maxf(0.0,_train_stage.elapsed-float(info.hit))
		var phase := clampf(age/0.80,0,1)
		var forward := (_project(_train_stage.origin+_train_stage.direction*0.1)-_project(_train_stage.origin)).normalized()
		var outward := forward.orthogonal()
		if outward.dot(_tile_center(int(info.tile))-_project(Vector2.ONE/2.0))<0.0:
			outward = -outward
		var flight := minf(age,0.80)
		view.position = (info.position as Vector2)+(forward*300.0+outward*145.0+Vector2(0,-240.0))*flight+Vector2(0,320.0)*flight*flight
		view.rotation = age*(9.0 if id%2==0 else -9.0)
		view.scale = Vector2.ONE*(1.0+sin(phase*PI)*0.16)
		view.modulate.a = 1.0-smoothstep(0.48,0.80,age)
		view.visible = bool(info.visible) and phase<1.0

func _train_release() -> void:
	_train_camera_weight = 0.0
	if _board_layer != null and _pawn_layer != null:
		_board_layer.scale = Vector2.ONE
		_pawn_layer.scale = Vector2.ONE
		_board_layer.position = _off_center
		_pawn_layer.position = _off_center
	for id: int in _train_controlled:
		var view: Node2D = _pawn_views.get(id)
		var pawn: PlayerPawn = state.get_pawn(id) if state!=null else null
		if view!=null:
			view.rotation = 0.0
			view.scale = Vector2.ONE
			view.modulate = Color.WHITE
			view.z_index = 0
			if pawn!=null:
				view.position = _pawn_position(pawn)
				view.visible = pawn.has_left_start and not pawn.is_finished and pawn.carrier==null
	_train_controlled.clear()
	_train_trap_hold.clear()


## 중립 기물이 한 칸씩 달리는 연출. 보드의 실제 기물 그림(npc_id)은 달리는 동안 숨기고, 끝나면 도착 칸에 다시 보인다.
## 잡힌 말의 사출은 이 연출 뒤에 연출 큐가 이어서 보여 준다 (말이 먼저 날아가지 않게). 끝나면 after를 부른다.
func _play_npc_run(display_id: StringName, behavior: int, from_tile: int, path: Array, npc_id: int, after: Callable, caught: bool = false) -> void:
	if display_id==NpcSweep.BEAM_ID:
		if not _fx_on() or path.is_empty():
			_release_beam_victims();after.call()
		else:_play_beam_run(from_tile,path,npc_id,after)
		return
	if not _fx_on() or path.is_empty():
		if display_id == NpcSweep.BEAM_ID:
			_release_beam_victims()
		after.call()
		return
	if display_id == NpcSweep.BEAM_ID:
		_play_beam_run(from_tile, path, npc_id, after)
		return
	# 제보(2026-11-02): 중립 기물이 움직이기 전에 깜빡였다. 달리기 표시(npc_run)만 먼저 걸어 새로고침이 기물을 옮기지 못하게 하고,
	# 그림은 [중립 기물 출동!] 알림이 도는 동안 제자리에 그대로 둔다. 달리는 그림이 생기는 바로 그 순간에 맞바꾼다 (알림 동안 사라졌다 다시 나타나지 않게).
	var waiting: Node2D = _npc_views.get(npc_id)
	if waiting != null:
		waiting.set_meta("npc_run", true)
	enqueue_step(func() -> void:
		var hidden: Node2D = _npc_views.get(npc_id)
		if hidden != null and is_instance_valid(hidden):
			hidden.visible = false
		var token := PawnToken.new()
		token.configure_npc(behavior, display_id)
		var runner: Node2D = token
		runner.name = "NpcRunner"
		runner.z_index = 6
		_pawn_layer.add_child(runner)
		var start: int = from_tile if from_tile >= 0 else int(path[0])
		runner.position = _tile_center(start)
		runner.scale = Vector2.ONE * _depth_scale(tile_norm(start).y)
		var step_time: float = 0.16 * _motion_pace()
		var is_top := display_id == NpcSweep.TOP_ID
		if is_top:
			PresentationAudio.one_shot(_pawn_layer, &"top_spin", -9.0)
		for tile: Variant in path:
			var target: Vector2 = _tile_center(int(tile))
			var hop: Tween = runner.create_tween().set_parallel(true)
			hop.tween_property(runner, "position", target, step_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			hop.tween_property(runner, "scale", Vector2.ONE * _depth_scale(tile_norm(int(tile)).y), step_time)
			if not is_top:
				Sfx.play(&"hop")
			await hop.finished
			if not is_instance_valid(runner):
				break
		if is_instance_valid(runner):
			if is_top and caught:
				PresentationAudio.one_shot(_pawn_layer, &"top_hit", -5.0)
			var tint := Color("ffd36b") if is_top else Color("fa5252")
			_impact_ring(runner.position + _pawn_layer.position, tint, 36.0)
			runner.queue_free()
		# 기물 그림은 달리는 동안 지워질 수 있다(사라진 기물): 람다에 노드를 잡지 않고 다 달린 뒤에 다시 찾는다.
		var real: Node2D = _npc_views.get(npc_id)
		if real != null and is_instance_valid(real):
			real.remove_meta("npc_run")
			var still: NeutralNPC = state.get_npc(npc_id)
			if still != null:
				real.position = _tile_center(still.current_tile_idx)
				real.scale = Vector2.ONE * _depth_scale(tile_norm(still.current_tile_idx).y)
				real.visible = true
			else:
				# 말을 잡고 사라진 기물: 달리는 동안 그림을 남겨 두었다가 다 달린 뒤에 치운다
				real.queue_free()
				_npc_views.erase(npc_id)
		after.call())


## 판 위 중립 기물 그림: 롤링 양성자빔은 빛 기둥(ProtonBeamView, 연출이 켜져 있으면 알림 뒤에 하늘에서 내리꽂힌다), 나머지는 말 토큰.
func _beam_scorch(at: Vector2) -> void:
	var mark := FlatPolygon.new()
	var points := PackedVector2Array()
	for i: int in 20:
		var angle: float = TAU * float(i) / 20.0
		points.append(Vector2(cos(angle) * 22.0, sin(angle) * 9.0))
	mark.polygon = points
	mark.color = Color(1.0, 0.55, 0.85, 0.7)
	mark.position = at + Vector2(0, 4)
	mark.z_index = 1
	_pawn_layer.add_child(mark)
	var cool: Tween = mark.create_tween()
	cool.tween_property(mark, "color", Color(0.35, 0.1, 0.3, 0.45), 0.35 * _motion_pace())
	cool.tween_property(mark, "modulate:a", 0.0, 0.9 * _motion_pace())
	cool.tween_callback(mark.queue_free)


## 붙잡아 둔 말을 모두 놓아준다 (연출이 꺼졌거나 중간에 끊겼을 때): 엔진 상태 그대로의 자리로 돌린다.
func _make_npc_view(npc:NeutralNPC) -> Node2D:
	if not npc.is_beam():
		var marker:=PawnToken.new();marker.configure_npc(npc.behavior, npc.display_id)
		_pawn_layer.add_child(marker);return marker
	var beam:=ProtonBeamView.new();beam.name="ProtonBeam";beam.rounds_left=npc.rounds_left
	beam.z_index=5;beam.position=_tile_center(npc.current_tile_idx)
	beam.scale=Vector2.ONE*_depth_scale(tile_norm(npc.current_tile_idx).y)
	beam.setup_projection(self)
	if _fx_on():beam.hide()
	_pawn_layer.add_child(beam)
	# enqueue_step can synchronously refresh the board; publish before queueing.
	_npc_views[npc.entity_id]=beam
	if _fx_on():
		var npc_id:int=npc.entity_id
		_fx_when_announced(func()->void:
			var view:ProtonBeamView=_npc_views.get(npc_id) as ProtonBeamView
			if not is_instance_valid(view):return
			var generation:int=_fx_generation
			Sfx.play(&"skill_ult")
			var descent:Tween=view.descend(0.55*_motion_pace())
			while generation==_fx_generation and is_instance_valid(view) and descent.is_valid() and descent.is_running():
				await get_tree().process_frame
			if generation==_fx_generation and is_instance_valid(view):Sfx.play(&"slam",-2.0))
	return beam

func _beam_prepare(path:Array[int]) -> void:
	if not _fx_on():return
	for npc:NeutralNPC in state.npcs:
		if npc.is_beam():
			var beam:Node2D=_npc_views.get(npc.entity_id)
			if beam!=null:beam.set_meta("npc_run",true)
	for tile:int in path.slice(1):
		if tile==GameEnums.GOAL_TILE:continue
		if not state.board.get_tile(tile).attachments.is_empty():_beam_trap_hold[tile]=true
		for pawn:PlayerPawn in NpcSweep.catchable_at(state,tile):
			for member:PlayerPawn in pawn.stack_members():
				var view:Node2D=_pawn_views.get(member.entity_id)
				if view!=null and not _beam_victims.has(member.entity_id):
					_kill_fx(view)
					_beam_victims[member.entity_id]={"tile":tile,"position":view.position,"visible":view.visible}

func _play_beam_run(from_tile:int,path:Array,npc_id:int,after:Callable) -> void:
	var waiting:Node2D=_npc_views.get(npc_id)
	if waiting!=null:waiting.set_meta("npc_run",true)
	enqueue_step(func()->void:
		var view:Node2D=_npc_views.get(npc_id)
		var generation:int=_fx_generation
		if is_instance_valid(view):
			view.show();view.position=_tile_center(from_tile if from_tile>=0 else int(path[0]))
			for tile:Variant in path:
				var glide:Tween=view.create_tween().set_parallel(true)
				glide.tween_property(view,"position",_tile_center(int(tile)),0.30*_motion_pace())
				glide.tween_property(view,"scale",Vector2.ONE*_depth_scale(tile_norm(int(tile)).y),0.30*_motion_pace())
				view.set_meta("fx",glide)
				while generation==_fx_generation and is_instance_valid(view) and glide.is_valid() and glide.is_running():
					await get_tree().process_frame
				if generation!=_fx_generation or not is_instance_valid(view):return
				if view.has_meta("fx"):view.remove_meta("fx")
				_beam_contact(int(tile))
			# A final target can still be burning after the last travel segment.
			while generation==_fx_generation and not _beam_victims.is_empty():
				var burning:bool=false
				for info:Dictionary in _beam_victims.values():burning=burning or bool(info.get("burning",false))
				if not burning:break
				await get_tree().process_frame
		if generation!=_fx_generation:return
		_release_beam_victims()
		var real:Node2D=_npc_views.get(npc_id)
		if is_instance_valid(real):
			if real.has_meta("npc_run"):real.remove_meta("npc_run")
			var still:NeutralNPC=state.get_npc(npc_id)
			if still!=null:
				real.position=_tile_center(still.current_tile_idx)
				if real is ProtonBeamView:(real as ProtonBeamView).configure(still.rounds_left)
			else:
				_npc_views.erase(npc_id)
				if real is ProtonBeamView:(real as ProtonBeamView).fade_out(0.7*_motion_pace())
				else:real.queue_free()
		after.call())

func _release_beam_victims() -> void:
	var ids:Array=_beam_victims.keys();_beam_victims.clear()
	for pawn_id:Variant in ids:
		var view:Node2D=_pawn_views.get(int(pawn_id))
		var pawn:PlayerPawn=state.get_pawn(int(pawn_id)) if state!=null else null
		if view!=null and pawn!=null:
			_kill_fx(view);view.modulate=Color.WHITE
			_settle_pawn_view(view,pawn,true)
	if not _beam_trap_hold.is_empty():
		_beam_trap_hold.clear()
		if state!=null:_refresh_tiles()

func _beam_result_text(report:Dictionary) -> String:
	return "롤링 양성자빔 %d칸 이동 · 말 %d개/설치물 %d개 소각 · %s"%[(report["path"] as Array).size(),(report["caught"] as Array).size(),int(report.get("destroyed",0)),"소멸" if bool(report["vanished"]) else "남은 %d라운드"%int(report.get("rounds_left",0))]


func _beam_contact(tile: int) -> void:
	if tile == GameEnums.GOAL_TILE:
		return
	var at: Vector2 = _tile_center(tile)
	var hit: bool = false
	if _beam_trap_hold.has(tile):
		_beam_trap_hold.erase(tile)
		_refresh_tiles()
		_burst_shards(at, Color("b995eb"), 10)
		hit = true
	for pawn_id: int in _beam_victims.keys():
		var info: Dictionary = _beam_victims[pawn_id]
		if int(info["tile"]) != tile:
			continue
		if bool(info.get("burning",false)):continue
		hit = true
		var view: Node2D = _pawn_views.get(pawn_id)
		var pawn: PlayerPawn = state.get_pawn(pawn_id)
		if view==null or pawn==null:
			_beam_victims.erase(pawn_id)
			continue
		if pawn.has_left_start and pawn.current_tile_idx == tile:
			_beam_victims.erase(pawn_id)
			_settle_pawn_view(view, pawn, true)  # 방어막·기억상실빔으로 버텼다: 날아가지 않고 제자리
			continue
		info["burning"]=true
		view.z_index = 12
		var burn: Tween = view.create_tween().set_parallel(true)
		burn.tween_property(view, "position", view.position + Vector2(0, -150), 0.55 * _motion_pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		burn.tween_property(view, "modulate", Color(1.6, 0.9, 1.6, 0.0), 0.55 * _motion_pace())
		view.set_meta("fx",burn)
		burn.chain().tween_callback(func() -> void:
			_beam_victims.erase(pawn_id)
			if is_instance_valid(view):
				view.remove_meta("fx")
				view.z_index = 0
				view.visible = false  # 불타 날아간 말: 보드에서 사라진 채로 출발선 자리에 맞춘다 (다시 보드로 미끄러져 오지 않게)
				view.modulate = Color.WHITE
				var now: PlayerPawn = state.get_pawn(pawn_id)
				if now != null:
					_settle_pawn_view(view, now, true))
	if hit:
		Sfx.play(&"proton_burn", -3.0)
		screen_shake(3.0, 0.1)
		_impact_ring(at + _pawn_layer.position, Color("f783ac"), 30.0)




func _revenge_steps(pawn: PlayerPawn = null) -> int:
	if pawn != null and state != null:
		return MoveExecutor.revenge_bonus_of(pawn, state)
	var base: int = GameData.revenge_bonus()
	return maxi(base, TempoUp.revenge_bonus(state.round_number)) if base > 0 and state != null else base


## 라운드가 시작될 때(증강 선택이 끝나고 첫 플레이어의 턴이 오기 직전) 중앙에 크게 알린다.
func _check_round_banner() -> void:
	if _announcer == null or manager.is_game_over or manager.current_state == TurnManager.State.PHASE_ROUND_START:
		return
	if _intro_blocks():
		return  # 플레이어 소개(오프닝)가 끝난 뒤에 라운드 시작 > 첫 턴 순서로 (끝나면 _on_opening_finished가 다시 그린다)
	if _fx_on() and (_draft_open or not _draft_deferred.is_empty() or (_review_overlay != null and is_instance_valid(_review_overlay))):
		_motion_retry = true
		return  # 증강 확인 창이 닫히고, 고른 증강의 즉시 효과(진화·도구 교체·카드 보급·초증강) 연출이 다 끝난 뒤에 라운드를 연다
	if _defer_for_motion():
		return
	if state.round_number == _announced_round:
		return
	_announced_round = state.round_number
	_announced_turn_key = "%d:%d" % [state.round_number, manager.current_player_id()]
	if _fx_on():
		Sfx.play(&"round_start")
	var round_options: Dictionary = {"key": "round"}
	var status_lines: Array[String] = _super_status_lines()  # 눈먼 자의 도시·평화주의자·날조와 선동이 걸려 있으면 한 줄씩 알린다
	if not status_lines.is_empty():
		round_options["sub"] = "\n".join(PackedStringArray(status_lines))
	_announce("라운드", "ROUND %d" % state.round_number, "", COLOR_GOLD, null, 1.0, true, round_options)
	_announce_match_phase()


## HANDOFF-087 단계 전환 안내 (라운드 배너 뒤, 같은 연출 큐): 1R 시작에 짧은 민트 띠, 첫 증강 라운드(4R) 증강 확인 창이 닫힌 뒤 [개전!] 배너 1회.
## 과열·광기·대붕괴는 기존 템포 업 경고가 맡는다 (스피드전 4R은 개전 배너 뒤에 템포 업 경고가 이어진다).
func _announce_match_phase() -> void:
	if not MatchPhase.early_peace_enabled or GameEnums.draft_start <= 1:
		return
	if state.round_number == 1:
		_announce("매치 단계", "준비 단계", "1~3R 말끼리 잡기 불가", MatchPhase.COLORS[MatchPhase.Phase.PREP], null, 1.2, true, {"key": "phase_prep", "sub": "1~3R 말끼리 잡기 불가"})
	elif state.round_number == GameEnums.draft_start and not _phase_open_announced:
		_phase_open_announced = true
		if _fx_on():
			Sfx.play(&"game_start")
		_announce("매치 단계", "개전!", "초반 보호 종료 — 이제부터 말끼리 잡기 가능!", MatchPhase.COLORS[MatchPhase.Phase.OPEN], null, 1.2, true, {"key": "phase_open", "sub": "초반 보호 종료 — 이제부터 말끼리 잡기 가능!"})


## 굴림 눈금이 늘어난 이유를 원인별로 한 줄로: "슈파볼트 탑승 +1 · 코너·상점·물약 버프 +2 · 카드 +4". (이유가 안 맞으면 "가속 보너스")
## 가속 보너스의 내역을 [이름, 칸] 목록으로 (UX-01 합산 식). 내역이 없으면 [가속 보너스, 차이] 하나.
static func _roll_boost_terms(data: Dictionary) -> Array:
	var terms: Array = []
	for pair: Array in [["gauge", "풀 파워"], ["collect", "수집품 코롯토"], ["permanent", "슈파볼트 탑승"], ["corner", "도착 칸 버프"], ["acorn", "도토리 주머니"], ["bonus", "카드 보너스"]]:
		var amount: int = int(data.get(pair[0], 0))
		if amount != 0:
			terms.append([pair[1], amount])
	var listed: int = 0
	for term: Array in terms:
		listed += int(term[1])
	var gap: int = int(data["to"]) - int(data["from"]) - listed  # 0칸 바닥 등으로 합이 어긋나면 그 차이도 한 줄로
	if gap != 0:
		terms.append(["가속 보너스", gap])
	return terms


func _roll_boost_reason(data: Dictionary) -> String:
	var parts: Array[String] = []
	var permanent: int = int(data.get("permanent", 0))
	var corner: int = int(data.get("corner", 0))
	var bonus: int = int(data.get("bonus", 0))
	var collect: int = int(data.get("collect", 0))
	var gauge: int = int(data.get("gauge", 0))
	if gauge != 0:
		parts.append(L10n.t("풀 파워 %+d") % gauge)
	if collect != 0:
		parts.append(L10n.t("수집품 코롯토 %+d") % collect)
	if permanent != 0:
		parts.append(L10n.t("슈파볼트 탑승 %+d") % permanent)
	if corner != 0:
		parts.append(L10n.t("도착 칸 버프 %+d") % corner)
	if int(data.get("acorn", 0)) != 0:
		parts.append(L10n.t("도토리 주머니 %+d") % int(data["acorn"]))
	if bonus != 0:
		parts.append(L10n.t("카드 보너스 %+d") % bonus)
	if parts.is_empty():
		return L10n.t("가속 보너스 +%d") % (int(data["to"]) - int(data["from"]))
	return " · ".join(PackedStringArray(parts))


## 기간이 있는 초증강이 걸려 있으면 라운드 알림에 한 줄씩 알린다 (눈먼 자의 도시·평화주의자·날조와 선동).
func _super_status_lines() -> Array[String]:
	var lines: Array[String] = []
	if state == null or state.super_status.is_empty():
		return lines
	if SuperStatus.blind_active(state):
		lines.append(L10n.t("눈먼 자의 도시: 함정·말 가려짐 · 아군도 잡힘"))
	for player_id: int in state.player_ids:
		if SuperStatus.pacifist_active(state, player_id):
			lines.append(L10n.t("평화주의자 P%d: 잡기 면역·잡기 불가 (%d라운드)") % [player_id, SuperStatus.rounds_left(state, SuperStatus.pacifist_until(state, player_id))])
	for entry: Dictionary in SuperStatus.active_agitations(state):
		lines.append(L10n.t("날조와 선동 P%d: 공격은 모두 P%d에게") % [int(entry["by"]), int(entry["target"])])
	return lines


## 새 차례인데 아직 [OO 차례] 배너를 띄우지 못했다 (앞 연출이 끝나기를 기다리는 중): 그동안 봇·굴리기 버튼은 움직이지 않는다.
func _turn_banner_pending() -> bool:
	if not pacing_enabled or _announcer == null or instant_roll_for_test or manager == null or manager.is_game_over:
		return false
	if manager.current_state != TurnManager.State.PHASE_TURN_BEGIN:
		return false
	return "%d:%d" % [state.round_number, manager.current_player_id()] != _announced_turn_key


## 새 플레이어의 턴이 시작될 때 [P2 차례] 알림을 짧게 보여 준다 (추가 턴·롤백 재시작에는 다시 띄우지 않는다).
func _check_turn_banner() -> void:
	if not pacing_enabled or _announcer == null or manager.is_game_over or manager.current_state != TurnManager.State.PHASE_TURN_BEGIN:
		return
	if _intro_blocks():
		return  # 오프닝 중에는 턴 배너를 띄우지 않는다
	if _defer_for_motion():
		return
	var key: String = "%d:%d" % [state.round_number, manager.current_player_id()]
	if key == _announced_turn_key:
		return
	_announced_turn_key = key
	var player_id: int = manager.current_player_id()
	var mine: bool = ai_mode and player_id == local_player_id
	var who: String = tr_ui("turn.stamp_mine") if mine else tr_ui("turn.stamp_other", [_player_name(player_id)])
	if _fx_on():
		Sfx.play(&"turn_start")
	_announce("턴", who, "", PLAYER_COLORS[player_id], null, TURBO_TURN_BANNER_SECONDS if _turbo_turn() else TURN_BANNER_SECONDS, true, {"key": "turn_mine" if mine else "turn_other", "ribbon": true})


## 프로필에 보여 줄 이름: AI 대전에서는 내 닉네임과 "컴퓨터 n", 4P 수동 조작에서는 "플레이어 n".
func _player_name(player_id: int) -> String:
	if net != null:
		return net.display_name(player_id)
	if ai_mode:
		return GameSession.display_nickname() if player_id == local_player_id else "컴퓨터 %d" % player_id
	return "플레이어 %d" % player_id


## 손패 칩: 장수만큼 카드 뒷면 칩을 켠다. 늘어난 칩은 톡 튀어 오른다.
## 프로필 이름이 제 칸에 안 들어가면 글자를 줄여(최소 9px) 맞춘다. 그래도 넘치면 …로 줄어든다 (OVERRUN_TRIM_ELLIPSIS).
func _fit_name_font(label: Label) -> void:
	if not is_instance_valid(label) or label.size.x < 8.0:
		return
	var base: int = int(label.get_meta("base_px", label.get_theme_font_size("font_size")))
	label.set_meta("base_px", base)
	var font: Font = label.get_theme_font("font")
	var shown: String = label.atr(label.text)
	var px: int = base
	while px > 9 and font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 4.0 > label.size.x:
		px -= 1
	label.add_theme_font_size_override("font_size", px)


func _refresh_hand_pips(player_id: int) -> void:
	var pips: HBoxContainer = _profiles[player_id]["hand_pips"]
	var count: int = (state.hands[player_id] as Array).size()
	var before: int = int(pips.get_meta("count", count))
	pips.set_meta("count", count)
	pips.tooltip_text = "손패 %d장" % count
	# 칩은 기본 7 + 뽈사탕 1장만큼 미리 만들어 둔다. 치비구루미 완주(말 하나당 +1)·전원 공용 손패로 더 많아지면 같은 모양으로 더 붙인다.
	while pips.get_child_count() < count and pips.get_child_count() > 0:
		var extra: Panel = pips.get_child(0).duplicate()
		extra.scale = Vector2.ONE  # 첫 칩이 튀어 오르는 중이어도 커진 채로 복사하지 않게
		pips.add_child(extra)
	for index: int in pips.get_child_count():
		var pip: Panel = pips.get_child(index)
		pip.visible = index < count
		if index >= before and index < count and _fx_on():
			pip.scale = Vector2(1.8, 1.8)
			pip.create_tween().tween_property(pip, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## UX-08: 온라인에서 나가 컴퓨터가 이어받은 자리의 프로필 이름 ([AI 대타] 배지를 앞에 붙인다).
static func profile_sub_name(name: String) -> String:
	return "%s %s" % [L10n.t("[AI 대타]"), name]


func _refresh_players() -> void:
	for player_id: int in _player_ids:
		var card: Dictionary = _profiles[player_id]
		(card["panel"] as Control).visible = player_id != local_player_id  # 내 프로필(우측 하단 큰 카드)은 없앴다: 기물 독(중앙 하단)·손패(우측 하단)·[내 증강](로그 머리)이 맡는다
		var color: Color = PLAYER_COLORS[player_id]
		var rank: int = state.rankings.find(player_id) + 1
		var shown_name: String = _player_name(player_id)
		if net != null and net.is_taken_over(player_id):
			shown_name = profile_sub_name(str(net.names.get(player_id, "플레이어 %d" % player_id)))  # UX-08: 나간 사람 자리를 컴퓨터가 대신 둔다
		(card["name"] as Label).text = ("%s%d위 · %s" % ["★ " if rank == 1 else "", rank, shown_name]) if rank > 0 else shown_name
		_refresh_hand_pips(player_id)
		_fit_name_font.call_deferred(card["name"] as Label)  # 칩·[증강] 버튼이 이름 칸을 좁히면 글자를 줄여 맞춘다
		_refresh_pawn_slots(player_id)
		var panel: PanelContainer = card["panel"]
		# 현재 턴을 강조하되 순위가 확정된 프로필은 도장 테두리 색을 읽을 수 있게 밝기를 남긴다.
		var is_turn: bool = player_id == _shown_turn_player() and not manager.is_game_over
		var game_over: bool = manager.is_game_over
		var lit_key: String = "%s:%s" % [is_turn, game_over]
		if str(panel.get_meta("lit_key", "")) != lit_key:  # 바뀌었을 때만 다시 칠한다 (매 갱신마다 스타일·트윈을 새로 만들지 않게)
			panel.set_meta("lit_key", lit_key)
			# HUD-01: 크림 카드. 차례인 사람은 굵은 금테 + 그림자, 아니면 플레이어 색 얇은 테 (여백은 굵은 테 두께 4로 통일)
			if is_turn:
				panel.add_theme_stylebox_override("panel", _style(Color("fbf4df"), Color("f0ae26"), 4, 14, 18, 4))
			else:
				panel.add_theme_stylebox_override("panel", _style(Color("fbf4df"), color.darkened(0.15), 2, 14, 4, 4))  # 여백은 차례 여부와 같게: 차례가 바뀌어도 카드 크기가 그대로
		var profile_light := PROFILE_RANKED if rank > 0 else PROFILE_DIM
		if is_turn or game_over:
			profile_light = PROFILE_LIT
		_set_profile_light(panel, profile_light, Vector2.ONE * PROFILE_TURN_SCALE if is_turn else Vector2.ONE)
		_refresh_status_stamps(player_id)


## [범용] 증강을 고른 순간 보드 위에 무슨 일이 일어났는지 짧은 콜아웃으로 알린다 (함정 철거·보호막·순보·결승선 단축·재추첨 등).
func _on_utility_picked(player_id: int, augment_id: StringName) -> void:
	if not (UtilityAugments.NEW_IDS.has(augment_id) or augment_id in [UtilityAugments.RELOAD, UtilityAugments.MOBILIZE]) or state == null:
		return
	var text: String = str(UtilityAugments.CALLOUTS.get(augment_id, ""))
	var layer: Vector2 = _pawn_layer.position if _pawn_layer != null else Vector2.ZERO
	var at: Vector2 = _board_center()
	var fx_list: Array[Dictionary] = state.utility_fx.filter(func(entry: Dictionary) -> bool: return int(entry.get("player_id", -1)) == player_id)
	state.utility_fx = state.utility_fx.filter(func(entry: Dictionary) -> bool: return int(entry.get("player_id", -1)) != player_id)
	for entry: Dictionary in fx_list:
		if entry.get("kind", "") == "shield":
			_refresh_pawn_protection(int(entry["pawn_id"]))
		if entry.get("kind", "") == "reload":  # 리로딩 (1.4.0 M6): "리로딩! N장 교체!"
			_reload_sequence(player_id, entry)
			return
		if entry.get("kind", "") == "mobilize":  # 총동원령 (1.4.0 M6): [① 총동원령! 콜아웃] → [② 출격 워프] → [③ 출격한 말 둘레에 청록 보호막 링]
			_mobilize_sequence(player_id, augment_id, text, entry["pawns"])
			return
		if entry.has("tile"):
			at = layer + _tile_center(int(entry["tile"])) + Vector2(0, -40)
		elif entry.has("pawn_id"):
			var pawn: PlayerPawn = state.get_pawn(int(entry["pawn_id"]))
			if pawn != null and pawn.has_left_start:
				at = layer + _tile_center(pawn.current_tile_idx) + Vector2(0, -40)
	_refresh_tiles()
	_refresh_status_stamps(player_id)
	if text != "" and _fx_on():
		_floating_badge(at, text, AugmentRegistry.get_def(augment_id).display_color(), 26)


## Reload's old hand returns before this pick's real replacement draw jobs.
func _reload_sequence(player_id: int, entry: Dictionary) -> void:
	var data := entry.duplicate(true)
	data["player"] = player_id
	var intro := _play_v140_augment_effect.bind(&"reload", data)
	if _draft_in_progress():
		var first := _draft_deferred.size()
		for i: int in _draft_deferred.size():
			if int(_draft_deferred[i].get("pick", -1)) == _pick_serial:
				first = i
				break
		_draft_deferred.insert(first, {"step": intro, "pawn": -1, "pick": _pick_serial})
	else:
		enqueue_step(intro)


## UX-04: bugle -> the engine's queued warps/landing -> surviving pawns' actual shields.
func _mobilize_sequence(player_id: int, _augment_id: StringName, _text: String, pawn_ids: Array) -> void:
	var callout: Callable = func() -> void:
		_refresh_status_stamps(player_id)
		await _play_v140_augment_effect(&"mobilize", {"player": player_id, "count": pawn_ids.size()})
	var rings: Callable = func() -> void:
		var survivors := 0
		for id: Variant in pawn_ids:
			var launched: PlayerPawn = state.get_pawn(int(id))
			if launched != null and launched.has_left_start and not launched.is_finished and launched.ward:
				_refresh_pawn_protection(int(id))
				survivors += 1
		if survivors > 0 and _fx_on():
			await _await_seconds(0.42 * _motion_pace())
	_refresh_tiles()
	if not _fx_on():
		callout.call()
		rings.call()
		return
	if _draft_in_progress():
		var first: int = _draft_deferred.size()
		for index: int in _draft_deferred.size():
			if int(_draft_deferred[index].get("pick", -1)) == _pick_serial:
				first = index
				break
		_draft_deferred.insert(first, {"step": callout, "pawn": -1, "pick": _pick_serial})
		_draft_deferred.append({"step": rings, "pawn": -1, "pick": _pick_serial})
		return
	enqueue_step(callout)
	enqueue_step(rings)


## 알고리즘 밴·UDO 스킵을 맞은 플레이어는 자기가 당했는지 알 수 있도록 프로필 그림 위에 도장이 찍힌다.
## 밴은 [BANNED] 붉은 도장(밴이 풀릴 때까지), 스킵은 [금지] 표시(건너뛰는 차례가 올 때까지). 새로 걸리는 순간 쾅 찍히는 연출이 나온다.
func _refresh_status_stamps(player_id: int) -> void:
	var host: Control = _profiles[player_id]["avatar"]
	_refresh_revive_mark(host, player_id)
	# 내 순위는 기물 독에, 다른 플레이어의 순위는 프로필 카드 전체에 찍는다.
	var rank_host: Control = _pawn_bar if player_id == local_player_id and _pawn_bar != null else _profiles[player_id]["panel"]
	_refresh_rank_stamp(rank_host, player_id)
	var hack_turn := _is_hack_turn(player_id)
	var show_stamp := not manager.is_game_over and not state.is_graduated(player_id) \
		and (hack_turn or _confirmed_hack_turns(player_id) > 0) \
		and not (hack_turn and player_id == local_player_id)
	_refresh_hack_stamp(rank_host, show_stamp)
	if player_id == local_player_id and _dock != null:
		_refresh_hack_stamp(_dock, show_stamp)
	var wanted: Dictionary = {&"skip": bool(state.rest_next_turn.get(player_id, false)) and not state.is_graduated(player_id), &"ban": state.is_banned(player_id) and not state.is_graduated(player_id)}
	for kind: StringName in [&"skip", &"ban"]:
		var node_name: String = "Stamp_%s" % kind
		var stamp: StatusStamp = host.get_node_or_null(node_name) as StatusStamp
		if not wanted[kind]:
			if stamp != null:
				stamp.queue_free()
				host.remove_child(stamp)  # 같은 프레임에 다시 걸려도 이름이 겹치지 않게 바로 뗀다
			continue
		if stamp != null:
			stamp.combined = wanted[&"skip"] and wanted[&"ban"]
			continue
		stamp = StatusStamp.new()
		stamp.name = node_name
		stamp.kind = kind
		stamp.combined = wanted[&"skip"] and wanted[&"ban"]
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stamp.set_anchors_preset(Control.PRESET_FULL_RECT)
		host.add_child(stamp)
		if _fx_on() and not instant_roll_for_test:
			stamp.slam_in(self)
	_refresh_trick_mark(player_id)


func _confirmed_hack_turns(player_id: int) -> int:
	var turns := int(state.hacked_turns.get(player_id, 0))
	if turns == 0 or not manager.counter_pending():
		return turns
	var attack := state.get_attack(int(manager.pending_counter().get("attack", -1)))
	if int(attack.get("victim", -1)) == player_id and not bool(attack.get("countered", false)):
		var effects: Dictionary = attack.get("effects", {})
		return int(effects.get("hack", turns))
	return turns


func _refresh_hack_stamp(host: Control, visible_stamp: bool) -> void:
	var stamp := host.get_node_or_null("HackStatus") as HackStatus
	if not visible_stamp:
		if stamp != null:
			host.remove_child(stamp)
			stamp.queue_free()
		return
	if stamp == null:
		stamp = HackStatus.new()
		stamp.name = "HackStatus"
		stamp.glitch_enabled = _fx_on()
		host.add_child(stamp)
		if stamp.glitch_enabled and host.is_visible_in_tree():
			stamp.press_in()
			PresentationAudio.one_shot(stamp, &"hack_crack", -6.0)


func _is_hack_turn(player_id: int) -> bool:
	return manager.current_player_id() == player_id and manager._hack_turn_player == player_id


## 트릭 (ACT_30, 1.5.0 M4): 걸린 사람의 프로필에 바뀔 도구가 담긴 보라 동전을 붙인다. 연출을 켠 판에서는 카드 연출이 나온 뒤에 보인다.
func _refresh_trick_mark(player_id: int) -> void:
	var host: Control = _pawn_bar if player_id == local_player_id and _pawn_bar != null else _profiles[player_id]["avatar"]
	var mark := host.get_node_or_null("TrickMark") as TrickMark
	var tool_id: StringName = StringName(state.tool_tricks.get(player_id, &""))
	if tool_id == &"" and state.swapped_tools.has(player_id):
		tool_id = (state.tools[player_id] as BaseJudgmentTool).tool_id  # 바뀐 도구로 굴리는 차례 동안에도 표시한다
	if tool_id == &"" or manager.is_game_over or state.is_graduated(player_id) or _trick_pending.has(player_id):
		if mark != null:
			host.remove_child(mark)
			mark.queue_free()
		return
	if mark == null:
		mark = TrickMark.new()
		host.add_child(mark)
		mark.position = Vector2(host.size.x - TrickMark.EDGE + 8.0, -14.0) if host == _pawn_bar else Vector2(-8.0, host.size.y - TrickMark.EDGE + 8.0)
	mark.configure(tool_id)


## 카드 알림이 아직 끝나지 않아 트릭 표시를 미뤄 둔 사람들.
var _trick_pending: Dictionary = {}


func _on_tool_tricked(by_player: int, target: int, tool_id: StringName) -> void:
	var swapped: String = L10n.t(ToolRegistry.create(tool_id).display_name)
	_log_line(L10n.tf("[트릭] %s의 다음 차례 판정 도구가 [%s](으)로 바뀝니다", [_player_name(target), swapped]), Color("b197fc"))
	if not _fx_on() or not _profiles.has(target):
		return
	_trick_pending[target] = true
	_fx_when_announced(_play_tool_trick.bind(by_player, target, tool_id))


## 트릭: 시전자에게서 날아간 별이 대상의 도구 그림을 뒤집는다 → 바뀔 도구 이름 → 표시가 남는다.
func _play_tool_trick(by_player: int, target: int, tool_id: StringName) -> void:
	var generation: int = _fx_generation
	var pace: float = _motion_pace()
	var to: Vector2 = _profile_center(target)
	if not to.is_finite():
		_trick_pending.erase(target)
		return
	var from: Vector2 = _profile_center(by_player)
	var mark := TrickMark.new()
	mark.name = "TrickFlip"
	mark.z_index = 72
	add_child(mark)
	var original: StringName = (state.swapped_tools.get(target, state.tools[target]) as BaseJudgmentTool).tool_id
	mark.configure(tool_id, original)
	mark.flip = 0.0
	mark.pivot_offset = mark.size * 0.5
	mark.scale = Vector2.ONE * 0.5
	var stand: Vector2 = to.lerp(_board_center(), 0.30) - mark.size * 0.5
	mark.position = (from if from.is_finite() else _board_center()) - mark.size * 0.5
	Sfx.play(&"card_throw", -5.0)
	var fly := create_tween().set_parallel(true)
	fly.tween_property(mark, "position", stand, 0.34 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fly.tween_property(mark, "scale", Vector2.ONE * 2.2, 0.34 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _await_tween(fly)
	if generation == _fx_generation:
		Sfx.play(&"copy_morph", -6.0)
		await _await_tween(mark.play_flip(pace))
	if generation == _fx_generation:
		_floating_badge(stand + mark.size * 0.5 + Vector2(0, 66), L10n.t(ToolRegistry.create(tool_id).display_name) + "!", Color("d9b8ff"), 26)
		Sfx.play(&"good", -8.0)
		await _await_seconds(0.55 * pace)
	if generation == _fx_generation:
		var tuck := create_tween().set_parallel(true)
		tuck.tween_property(mark, "position", to - mark.size * 0.5, 0.22 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tuck.tween_property(mark, "scale", Vector2.ONE, 0.22 * pace)
		await _await_tween(tuck)
	if is_instance_valid(mark):
		mark.queue_free()
	if generation == _fx_generation:
		_trick_pending.erase(target)
		_refresh_trick_mark(target)


## 역주행 라운드 표시를 켜도 되는가 (초증강 연출이 나온 뒤부터).
func _reverse_round_visible() -> bool:
	if state == null or not SuperStatus.reverse_active(state):
		return false
	for player_id: int in _player_ids:
		if _super_mark_pending(player_id, SuperAugments.REVERSE_ROUND):
			return false
	return true


## 1.5.0 M4 보드 연출 한 장면을 끝까지 보여 준다.
func _play_board_fx(stage: V150BoardFX) -> void:
	add_child(stage)
	var generation: int = _fx_generation
	while generation == _fx_generation and is_instance_valid(stage) and not stage.complete:
		await get_tree().process_frame
	if is_instance_valid(stage):
		stage.finish()
		stage.queue_free()


## 단체 이동 카드 (ACT_29·ACT_34): 카드 알림 → 방향 배너 → 전체 말 동시 이동 → (방어 결정 뒤) 정산. 배너와 이동이 한 단계 안에서 차례로 끝난다 (HANDOFF-058).
func _on_mass_shifted(kind: StringName, moves: Array[Dictionary], info: Dictionary) -> void:
	var spot: int = int(info["spot"])
	var forward: bool = spot > 0
	if kind == MassShift.ROOFTOP:
		_log_line(L10n.tf("[옥상으로 따라와!] %d번 코너로 말 %d무리 소집", [spot, moves.size()]), Color("ffb257"))
	else:
		_log_line(L10n.t("[OMR 밀려 쓰기] 전원 앞으로 +1!" if forward else "[OMR 밀려 쓰기] 전원 뒤로 -1!"), Color("ffd43b"))
	if not _fx_on():
		return
	var stops: Array[Dictionary] = []
	for move: Dictionary in moves:
		if int(move["to"]) == GameEnums.GOAL_TILE:
			continue  # 완주는 정산 때 자기 연출로 보여 준다
		var pawn: PlayerPawn = state.get_pawn(int(move["pawn"]))
		stops.append({"pawn": pawn.entity_id, "to": _pawn_position_at(pawn, int(move["to"])), "scale": _depth_scale(tile_norm(int(move["to"])).y)})
	enqueue_step(_play_mass_shift.bind(kind, stops, spot))


func _play_mass_shift(kind: StringName, stops: Array[Dictionary], spot: int) -> void:
	var stage := V150BoardFX.new()
	stage.setup(self, kind, _motion_pace())
	if kind == MassShift.ROOFTOP:
		stage.title = L10n.t("옥상으로 집합!")
		stage.tint = V150BoardFX.ROOF
		stage.set_meta("corner", _tile_center(spot))
	else:
		stage.title = L10n.t("전원 앞으로 +1!" if spot > 0 else "전원 뒤로 -1!")
		stage.tint = V150BoardFX.FORWARD if spot > 0 else V150BoardFX.BACKWARD
		stage.arrow = spot
	for stop: Dictionary in stops:
		var view: Node2D = _pawn_views.get(int(stop["pawn"]))
		if view != null and is_instance_valid(view):
			_kill_fx(view)
			stage.add_pawn(int(stop["pawn"]), view, stop["to"], float(stop["scale"]))
	await _play_board_fx(stage)


## 보드 대환장 셔플 (SUPER_23): 자리를 바꾸기 직전의 말·함정 자리를 적어 두고, 초증강 연출이 한꺼번에 돌려 옮긴다 (SuperFX._shuffle).
func _on_board_shuffled(moves: Array[Dictionary], traps: Array) -> void:
	if not _fx_on() or not _draft_in_progress():
		return
	var stops: Array[Dictionary] = []
	for move: Dictionary in moves:
		var pawn: PlayerPawn = state.get_pawn(int(move["pawn"]))
		stops.append({"pawn": pawn.entity_id, "to": _pawn_position_at(pawn, int(move["to"])), "scale": _depth_scale(tile_norm(int(move["to"])).y)})
	var lifted: Array[Dictionary] = []
	for entry: Dictionary in traps:
		var picture: Texture2D = null
		for attachment: TileAttachment in state.board.get_tile(int(entry["from"])).attachments:
			if attachment.attachment_id == str(entry["id"]) and _trap_known(attachment) and not _mimic_disguised(attachment):
				picture = _trap_icon(attachment)
		lifted.append({"from": _tile_center(int(entry["from"])), "to": _tile_center(int(entry["to"])), "texture": picture})
		_trap_pending[int(entry["to"])] = true
	_note_super({"kind": "shuffle", "stops": stops, "traps": lifted, "tiles": traps.map(func(entry: Dictionary) -> int: return int(entry["to"]))})


func _refresh_hack_window() -> void:
	var layer := get_node_or_null("HackWindow") as CanvasLayer
	if manager.is_game_over or not _is_hack_turn(local_player_id):
		if layer != null:
			remove_child(layer)
			layer.queue_free()
		return
	if layer != null:
		return

	layer = CanvasLayer.new()
	layer.name = "HackWindow"
	layer.layer = 40
	add_child(layer)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	center.anchor_right = 1.0
	center.anchor_top = 0.28
	center.anchor_bottom = 0.28
	center.offset_top = -64.0
	center.offset_bottom = 64.0

	var window := PanelContainer.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.custom_minimum_size.x = 262.0
	window.add_theme_stylebox_override("panel", _style(Color("f5f8f5"), Color("263c70"), 2, 2, 5, 2))
	center.add_child(window)
	var content := VBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("separation", 0)
	window.add_child(content)

	var title_bar := HBoxContainer.new()
	title_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(title_bar)
	var title := _make_label("전문적 해킹", 15, Color("263c70"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("outline_size", 0)
	title_bar.add_child(title)
	var close := Button.new()
	close.name = "CloseHackWindow"
	close.text = "×"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(28, 26)
	close.add_theme_font_size_override("font_size", 22)
	close.add_theme_color_override("font_color", Color("53637a"))
	close.tooltip_text = "닫기"
	title_bar.add_child(close)

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.custom_minimum_size.y = 58.0
	body.add_theme_constant_override("separation", 10)
	content.add_child(body)
	var error_icon := HackErrorIcon.new()
	error_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	error_icon.custom_minimum_size = Vector2(36, 36)
	error_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.add_child(error_icon)
	var message := "자동으로 진행중"
	var status := _make_label(message, 21, Color("151e2a"))
	status.name = "AutomaticTurnStatus"
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.custom_minimum_size.x = status.get_theme_font("font").get_string_size(
		message + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, status.get_theme_font_size("font_size")
	).x
	body.add_child(status)

	var footer := ColorRect.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.color = Color("e8ece9")
	footer.custom_minimum_size.y = 13.0
	content.add_child(footer)

	var dots := status.create_tween().set_loops()
	for step: int in range(1, 4):
		dots.tween_interval(0.30)
		dots.tween_callback(status.set_text.bind(message + ".".repeat(step)))
	dots.tween_interval(0.45)
	dots.tween_callback(status.set_text.bind(message))
	close.pressed.connect(func() -> void:
		window.hide()
		dots.kill())
	if _fx_on():
		PresentationAudio.one_shot(window, &"hack_window", -9.0)
		layer.offset.y = -8.0
		window.modulate.a = 0.0
		var tween := layer.create_tween().set_parallel(true)
		tween.tween_property(layer, "offset:y", 0.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(window, "modulate:a", 1.0, 0.11)


## 순위가 확정되면 프로필 카드 전체에 노란 순위 도장을 찍는다.
## 흰색 테두리는 일반 승리, 붉은색 테두리는 법전 특수 승리를 뜻한다.
func _refresh_rank_stamp(host: Control, player_id: int) -> void:
	var stamp: RankStamp = host.get_node_or_null("RankStamp") as RankStamp
	var rank: int = state.rankings.find(player_id) + 1 if state != null else 0
	if rank <= 0 or rank > RankStamp.NUMERALS.size():
		if stamp != null:
			stamp.queue_free()
			host.remove_child(stamp)
		return
	var special: bool = VictoryLaw.is_victory_id(str(state.rank_reasons.get(player_id, "")))
	if stamp != null and stamp.rank == rank and stamp.special == special:
		return
	var fresh: bool = stamp == null
	if stamp != null:
		stamp.queue_free()
		host.remove_child(stamp)
	stamp = RankStamp.new()
	stamp.name = "RankStamp"
	stamp.rank = rank
	stamp.special = special
	host.add_child(stamp)
	if fresh and _fx_on() and not instant_roll_for_test:
		stamp.slam_in()


## [범용] 다이스: 리바이브가 장전돼 있으면 프로필 그림 아래에 [리바이브] 표시 (쓰면 사라진다).
func _refresh_revive_mark(host: Control, player_id: int) -> void:
	var mark: Label = host.get_node_or_null("ReviveMark") as Label
	var armed: bool = int(state.revive_charges.get(player_id, 0)) > 0 and not state.is_graduated(player_id)
	if not armed:
		if mark != null:
			mark.queue_free()
			host.remove_child(mark)
		return
	if mark != null:
		return
	mark = _make_label("[리바이브]", 12, Color("0d1018"))
	mark.name = "ReviveMark"
	mark.tooltip_text = "다이스: 리바이브 - 0칸·턴 종료 굴림이 나오면 한 턴 더 (1회)"
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.add_theme_stylebox_override("normal", _style(AugmentDef.DISPLAY_COLORS[&"passive"], Color.WHITE, 1, 8, 0, 1))
	mark.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	mark.position = Vector2(host.size.x / 2.0 - 34, host.size.y - 18)
	mark.size = Vector2(68, 18)
	mark.mouse_filter = Control.MOUSE_FILTER_PASS
	host.add_child(mark)


func _refresh_pawn_slots(player_id: int) -> void:
	var slots: Array = _profiles[player_id]["slots"]
	for index: int in slots.size():
		_paint_pawn_slot(slots[index], state.get_pawn(player_id * 10 + index + 1), PLAYER_COLORS[player_id])


## 프로필 패널의 명암(modulate)과 크기를 목표로 보낸다 (테스트·초기화 때는 즉시, 평소에는 짧은 트윈).
func _set_profile_light(panel: Control, tint: Color, target_scale: Vector2) -> void:
	var target: Array = [tint, target_scale]
	if panel.has_meta("light_target") and panel.get_meta("light_target") == target and not instant_roll_for_test:
		return  # 이미 그 목표로 가는 중이거나 도착했다: 트윈을 다시 시작하지 않는다
	panel.set_meta("light_target", target)
	if panel.has_meta("light_tween"):
		var previous: Tween = panel.get_meta("light_tween")
		if previous != null and previous.is_valid():
			previous.kill()
	if instant_roll_for_test or not panel.is_inside_tree():
		panel.modulate = tint
		panel.scale = target_scale
		return
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(panel, "modulate", tint, 0.15)
	tween.tween_property(panel, "scale", target_scale, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel.set_meta("light_tween", tween)


## 기물 슬롯 하나를 3상태로 칠한다: 대기(어두운 회색·반투명) / 출전(플레이어 색) / 완주(황금빛 ★).
func _token_in(parent: Control, pawn: PlayerPawn, color: Color, position_in_parent: Vector2, token_scale: float) -> PawnToken:
	var token: PawnToken = parent.get_node_or_null("PawnToken") as PawnToken
	if token == null:
		token = PawnToken.new()
		token.name = "PawnToken"
		parent.add_child(token)
	token.position = position_in_parent
	token.scale = Vector2.ONE * token_scale
	token.flat_shell = true  # UI 칸: 보호막 유리가 리벤지 배지·위에 열린 창을 뚫고 그려지지 않게
	token.configure(pawn, color)
	return token


func _paint_pawn_slot(parts: Dictionary, pawn: PlayerPawn, color: Color) -> void:
	var letter: Label = parts["letter"]
	var status: Label = parts["status"]
	var panel: PanelContainer = parts["panel"]
	letter.visible = false
	status.visible = false
	_token_in(panel, pawn, color, Vector2.ZERO, 1.0)
	# 칸 모양을 정하는 값이 그대로면 스타일을 새로 만들지 않는다 (16칸 x 갱신마다 스타일·테마를 다시 씌우던 것이 갱신 비용의 대부분이었다).
	var reflow: Callable = _fit_profile_token.bind(panel)
	if not panel.resized.is_connected(reflow):
		panel.resized.connect(reflow)
	_fit_profile_token(panel)
	var paint_key: Array = [pawn.letter(), L10n.current_lang, pawn.is_promoted_shogi(), pawn.is_finished, pawn.has_left_start, pawn.revenge_boost, color]
	if panel.has_meta("paint_key") and panel.get_meta("paint_key") == paint_key:
		return
	panel.set_meta("paint_key", paint_key)
	var shown: String = pawn.letter()
	letter.text = shown if shown != "" else PawnCatalog.basic_letter()
	letter.add_theme_color_override("font_color", Color("ff6b6b") if pawn.is_promoted_shogi() else Color("f8f9fa"))
	if pawn.is_finished:
		# 완주: 플레이어 색(노랑 포함)과 헷갈리지 않게 어두운 바탕 + 굵은 금테 + 모서리 별로 그린다 (2026-11-04 제보: 노란색은 출전과 완주가 구별이 안 됐다)
		panel.add_theme_stylebox_override("panel", _style(Color("141a24"), Color("ffe066"), 4, 8, 12, 1))
		letter.add_theme_color_override("font_color", Color("ffe066"))
		status.add_theme_color_override("font_color", Color("ffe066"))
		status.text = "★완주"
		panel.modulate = Color.WHITE
	elif pawn.has_left_start:
		panel.add_theme_stylebox_override("panel", _style(color.darkened(0.1), color.lightened(0.5), 2, 8, 0, 1))
		letter.add_theme_color_override("font_color", Color("ffffff") if color.get_luminance() < 0.6 else Color("2b2100"))
		status.add_theme_color_override("font_color", Color("fff3bf"))
		status.text = "출전"
		panel.modulate = Color.WHITE
	else:
		panel.add_theme_stylebox_override("panel", _style(Color("efe3c4"), Color("cdb68a"), 1, 8, 0, 1))  # HUD-01: 연베이지 말 칸
		letter.add_theme_color_override("font_color", Color("8a7550"))
		status.add_theme_color_override("font_color", Color("8a7550"))
		status.text = "대기"
		panel.modulate = Color.WHITE if pawn.revenge_boost else Color(1, 1, 1, 0.75)
	var revenge_on: bool = pawn.revenge_boost and not pawn.has_left_start and not pawn.is_finished
	_paint_revenge_glow(panel, revenge_on, _revenge_steps(pawn) if revenge_on else 0, true)
	_paint_finish_star(panel, pawn.is_finished)


## 완주한 말의 프로필 칸 모서리에 금색 별을 붙인다 (색만으로 구별하지 않게: 노란색 플레이어의 출전 칸과 완주 칸이 비슷해 보이던 문제).
func _paint_finish_star(host: Control, on: bool) -> void:
	var mark: Control = host.get_node_or_null("FinishStar") as Control
	if not on:
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = FinishStar.new()
		mark.name = "FinishStar"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(mark)
	mark.visible = true


## 칸 오른쪽 위에 그리는 금색 별 (바깥은 어두운 테두리).
class FinishStar extends Control:
	func _draw() -> void:
		var radius: float = clampf(minf(size.x, size.y) * 0.26, 7.0, 14.0)
		var center := Vector2(size.x - radius - 1.0, radius + 1.0)
		var points := PackedVector2Array()
		for index: int in 10:
			var angle: float = -PI / 2.0 + TAU * float(index) / 10.0
			var length: float = radius if index % 2 == 0 else radius * 0.45
			points.append(center + Vector2(cos(angle), sin(angle)) * length)
		draw_colored_polygon(points, Color("ffd43b"))
		var outline := points.duplicate()
		outline.append(points[0])
		draw_polyline(outline, Color("3b2a00"), 1.5, true)


## 리벤지 부스터가 장전된 대기 말: 프로필 칸이 이글이글 불탄다 (주황 네온 테두리 + 칸 가장자리에서 넘실대는 불꽃, 글자 없음).
## 대기석에서 불타는 리벤지 부스터 칸. steps가 있으면 [리벤지 +N칸 대기중] 글자 배지를 상시 붙인다 (출격하기 전부터 보너스가 있다는 걸 알리게).
## compact: 프로필의 작은 말 칸은 글자가 들어가지 않아 [+N]만 적는다.
## 기물 독 칸은 아래 상태 줄이 하나뿐이라 배지가 뜨면 [대기] 라벨(Place)을 숨긴다. in_place: 구속·감옥이 겹쳐 라벨이 [구속 (+N)]을 적으므로 배지 대신 불꽃 테두리만 (HANDOFF-098).
func _paint_revenge_glow(host: Control, on: bool, steps: int = 0, compact: bool = false, in_place: bool = false) -> void:
	var place: Label = host.get_node_or_null("Place") as Label
	if place != null:
		place.visible = compact or not on or steps <= 0 or in_place
		# 불꽃 위에서도 읽히게: 겹친 상태일 때만 불꽃 앞에 짙은 외곽선으로
		place.z_index = 1 if in_place and on else 0
		place.add_theme_color_override("font_outline_color", Color("3b1206"))
		place.add_theme_constant_override("outline_size", 5 if in_place and on else 0)
	var glow: Panel = host.get_node_or_null("RevengeGlow") as Panel
	var tag: Label = host.get_node_or_null("RevengeBadge") as Label
	if not on:
		if glow != null: glow.hide()
		if tag != null: tag.hide()
		if host.has_meta("revenge_previous_tip"):
			host.tooltip_text = str(host.get_meta("revenge_previous_tip"))
			host.remove_meta("revenge_previous_tip")
		return
	if steps > 0:
		var explanation := L10n.tf("리벤지 +%d칸 대기중", [steps])
		if not host.has_meta("revenge_previous_tip"):
			host.set_meta("revenge_previous_tip",host.tooltip_text)
		var previous := str(host.get_meta("revenge_previous_tip"))
		host.tooltip_text = previous + ("\n" if previous != "" else "") + explanation
		if tag == null:
			tag = Label.new()
			tag.name = "RevengeBadge"
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tag.autowrap_mode = TextServer.AUTOWRAP_OFF
			host.add_child(tag)
			var flame := TextureRect.new()
			flame.name = "FlameIcon"
			flame.texture = EmojiText.texture("fire")
			flame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			flame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.add_child(flame)
		var face := _style(Color("ffd580"),Color("c98124"),1,7,0,1)
		face.content_margin_left = 0 if compact else 25
		face.content_margin_right = 0 if compact else 4
		tag.add_theme_stylebox_override("normal",face)
		tag.add_theme_color_override("font_color",Color("34260f"))
		tag.add_theme_font_size_override("font_size",10 if compact else 16)
		tag.text = "+%d" % steps
		tag.accessibility_name = explanation
		var host_size := host.size.max(host.custom_minimum_size)
		var height := 16.0 if compact else 26.0
		tag.size = Vector2(maxf(host_size.x-6,24),height)
		tag.position = Vector2(3,maxf(host_size.y-height-3,0))
		var flame := tag.get_node("FlameIcon") as TextureRect
		flame.visible = not compact
		flame.position = Vector2(7,6)
		flame.size = Vector2(14,14)
		tag.visible = not in_place
	if glow == null:
		glow = Panel.new()
		glow.name = "RevengeGlow"
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.set_anchors_preset(Control.PRESET_FULL_RECT)
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(1.0, 0.35, 0.05, 0.12)
		frame.border_color = Color("ff6b00")
		frame.set_border_width_all(3)
		frame.set_corner_radius_all(8)
		frame.shadow_color = Color(1.0, 0.4, 0.0, 0.6)
		frame.shadow_size = 6
		glow.add_theme_stylebox_override("panel", frame)
		host.add_child(glow)
		var fire := RevengeFire.new()
		fire.name = "RevengeFire"
		fire.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fire.set_anchors_preset(Control.PRESET_FULL_RECT)
		glow.add_child(fire)
		var pulse: Tween = glow.create_tween().set_loops()
		pulse.tween_property(glow, "modulate:a", 0.45, 0.45).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(glow, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	glow.visible = true
	if tag != null and tag.get_parent() == host:
		host.move_child(tag, host.get_child_count() - 1)  # z_index 대신 자식 순서로 글을 불꽃 위에 (드래프트 창을 뚫지 않게)


func _fit_profile_token(host: Control) -> void:
	var token: PawnToken = host.get_node_or_null("PawnToken") as PawnToken
	if token == null:
		return
	var extent: Vector2 = host.size.max(host.custom_minimum_size)
	token.position = Vector2(extent.x/2.0,extent.y*0.79)
	token.scale = Vector2.ONE*(1.12 if extent.y>=46 else 0.88)


func _refresh_laws() -> void:
	# 슬롯은 이 판에 동시에 걸 수 있는 법전 수만큼만 보인다 (기본 2개, 싱글 Lv.1~2는 1개). 법전을 끈 판은 안내 한 줄만.
	var laws_on: bool = bool(MatchRules.of(state).get("laws", true))
	var shown: int = maxi(MatchRules.max_laws(state) if laws_on else 0, state.rulebook.active_laws_queue.size())
	var resized: bool = false
	for slot: int in _law_slots.size():
		var want: bool = slot < maxi(shown, 1)
		if _law_slots[slot].visible != want:
			_law_slots[slot].visible = want
			resized = true
	if resized and _law_panel != null:
		_law_panel.reset_size()
	for slot: int in _law_labels.size():
		var active: bool = slot < state.rulebook.active_laws_queue.size()
		_law_dashes[slot].visible = not active
		_law_badges[slot].visible = active
		if active:
			var law: LawResource = state.rulebook.active_laws_queue[slot]
			var flashing: bool = _flash_law_ids.has(law.law_id)
			_law_slots[slot].add_theme_stylebox_override("panel", UiSkin.panel("inset_flash" if flashing else "inset_active", 8.0))
			_law_badge_labels[slot].text = law.law_id.trim_prefix("LAW_")
			# 누군가 달성 직전이면 이름 앞에 경고 표시 (자세한 진행도는 마우스를 올리면 나온다).
			var danger: bool = law is VictoryLaw and SpecialVictory.progress_rows(state, law as VictoryLaw).any(func(row: Dictionary) -> bool: return bool(row["danger"]) and not bool(row["done"]))
			_law_labels[slot].text = law.law_name
			_law_labels[slot].add_theme_color_override("font_color", Color("c92a2a") if danger else UiSkin.INK)
			_law_descs[slot].text = law.description
			_law_slots[slot].tooltip_text = ""
			# 내 달성도 배지: 조건을 다 채웠으면 [차례 끝 달성 예정!] (차례가 끝나면 바로 졸업)
			var mine_done: bool = false
			if law is VictoryLaw and slot < _law_progress.size():
				var victory: VictoryLaw = law as VictoryLaw
				var viewer: int = _law_view_player()
				# 방어 대기 중인 처치는 아직 확정이 아니다: 그 기록은 빼고 보여 준다
				var pending_attack: int = int(manager.pending_counter().get("attack", -1)) if manager.counter_pending() else -1
				var value: int = SpecialVictory.shown_progress(state, victory, viewer, pending_attack)
				var unit: String = str(LAW_PROGRESS_UNITS.get(law.law_id, victory.unit()))
				# 단위까지 한 문구로 번역한다 ("개"만 따로 번역하면 윷의 "개"가 된다)
				_law_progress[slot].text = L10n.tf("[ %d / %d " + unit + " ]", [mini(value, victory.goal()), victory.goal()])
				_law_progress[slot].visible = viewer != -1
				mine_done = viewer != -1 and value >= victory.goal() and not state.is_graduated(viewer)
				_law_progress[slot].add_theme_color_override("font_color", Color("ffd43b") if mine_done else Color("fff3bf"))
			var reach: bool = law is VictoryLaw and state.player_ids.any(func(player_id: int) -> bool: return SpecialVictory.is_reach(state, law as VictoryLaw, player_id))
			# UX-05: 보드연성진은 경보가 울린 뒤 다음 내 차례 끝까지 버텨야 한다 → 경보 중(또는 경보를 울릴 차례)이면 [유지!] 배지
			var hold: bool = false
			if law.law_id == SpecialVictory.SIEGE_LAW and _law_view_player() != -1:
				var holder: int = _law_view_player()
				var armed: bool = SpecialVictory.siege_armed(state, holder)
				if (armed or mine_done) and not (armed and mine_done and manager.current_player_id() == holder):
					hold = true
			_set_law_near(slot, 4 if hold else (2 if mine_done else (3 if reach else (1 if danger else 0))))
		else:
			if slot < _law_progress.size():
				_law_progress[slot].visible = false
			_set_law_near(slot, 0)
			_law_slots[slot].add_theme_stylebox_override("panel", UiSkin.panel("inset", 8.0))
			_law_labels[slot].text = "이번 판은 특수 승리 법전이 없어요" if shown == 0 and slot == 0 else ""
			_law_labels[slot].add_theme_color_override("font_color", UiSkin.SOFT)
			_law_descs[slot].text = ""
			_law_slots[slot].tooltip_text = ""
	# 1.01 리치 사이렌: 누군가 딱 한 걸음 남으면 화면 위쪽에 비상 배너 (같은 상태로는 다시 울리지 않는다)
	if _law_fx != null and manager != null and not manager.is_game_over:
		for reach: Array in _law_fx.new_reaches():
			var reach_law: LawResource = reach[0]
			var reach_player: int = int(reach[1])
			var siren_text: String = "[비상!] %s님의 [%s] 달성까지 딱 1걸음 남았습니다!" % [_player_name(reach_player), reach_law.law_name]
			_log_line(siren_text, Color("ff6b6b"))
			if _fx_on():
				_enqueue_late(func() -> void:
					Sfx.play(&"tempo_warning")
					_law_fx.show_siren(siren_text))


## 법전 기록이 오른 장면(구슬 + 머리 위 배너)을 늦은 단계로 세운다 (_bind_state에서 한 프레임 미뤄 부른다).
func _queue_law_gain(player_id: int, key: StringName, value: int, tile: int) -> void:
	if _law_fx == null or not _fx_on():
		return
	_enqueue_late(func() -> void: _law_fx.show_gain(player_id, key, value, tile))


## 이 법전이 걸린 슬롯 (없으면 null): 진행도 구슬이 꽂히는 자리.
func law_slot_for(law_id: String) -> Control:
	for slot: int in mini(state.rulebook.active_laws_queue.size(), _law_slots.size()):
		if state.rulebook.active_laws_queue[slot].law_id == law_id:
			return _law_slots[slot]
	return null


## 법전 진행도 배지를 보여 줄 사람: 컴퓨터 대전·온라인은 나, 한 화면 여럿이 하는 판은 지금 차례인 사람.
func _law_view_player() -> int:
	if state == null or manager == null:
		return -1
	if ai_mode or net != null:
		return local_player_id
	return manager.current_player_id()


## 겹침 조율: 리치 사이렌이 내려올 높이. 타일·대상 고르기 바가 떠 있으면 그 바(와 [취소]) 아래로 내린다 (고르기 안내가 우선).
func siren_top(default_top: float) -> float:
	if _pick_banner == null or not _pick_banner.visible:
		return default_top
	var bottom: float = _pick_banner.position.y + _pick_banner.size.y
	if _pick_cancel != null and _pick_cancel.visible:
		bottom = maxf(bottom, _pick_cancel.position.y + _pick_cancel.size.y)
	return maxf(default_top, bottom + 8.0)


## 겹침 조율 ⓐ: 법전 상태 배지를 슬롯 오른쪽 위 테두리에 걸쳐 올린다 (아래 끝이 이름 줄 위 LAW_NEAR_DIP px까지만 내려와 이름을 가리지 않는다).
const LAW_NEAR_DIP: float = 1.0


func _place_law_near(badge: Label) -> void:
	if badge == null or not is_instance_valid(badge):
		return
	var holder: Control = badge.get_parent() as Control
	if holder == null:
		return
	badge.reset_size()
	badge.position = Vector2(maxf(holder.size.x - badge.size.x - 4.0, 0.0), -badge.size.y + LAW_NEAR_DIP)


## 법전 슬롯 배지: 1 = 누군가 한 걸음 남음 → 빨간 [달성 임박!] + 노랑↔빨강 깜빡임,
## 2 = 내가 조건을 다 채움 → 금색 [차례 끝 달성 예정!] + 슬롯 전체가 황금빛으로 반짝임. 3 = 리치(1걸음).
## 4 = 보드연성진 경보 중 → 금색 [다음 내 차례 끝까지 유지!] (UX-05). 0 = 없음.
func _set_law_near(slot: int, mode: int) -> void:
	if slot >= _law_near.size():
		return
	var badge: Label = _law_near[slot]
	var panel: Control = _law_slots[slot]
	if _law_badge_state[slot] == mode:
		return
	_law_badge_state[slot] = mode
	badge.visible = mode != 0
	badge.text = str({2: "[차례 끝 달성 예정!]", 3: "[비상! 1걸음]", 4: "[다음 내 차례 끝까지 유지!]"}.get(mode, "[달성 임박!]"))  # UX-05
	_place_law_near(badge)
	var box: StyleBoxFlat = badge.get_theme_stylebox("normal") as StyleBoxFlat
	if box != null:
		box.bg_color = Color("e8a400") if mode == 2 or mode == 4 else Color("e03131")
	var old: Tween = _law_near_tweens[slot]
	if old != null and old.is_valid():
		old.kill()
	_law_near_tweens[slot] = null
	panel.self_modulate = Color.WHITE
	panel.scale = Vector2.ONE
	badge.modulate = Color.WHITE
	if mode == 0 or not _fx_on():
		return
	var pulse: Tween = panel.create_tween().set_loops()
	if mode == 3:
		# 리치 사이렌: 적색↔황금 빠른 점멸 + 슬롯이 살짝 커졌다 작아진다
		panel.pivot_offset = panel.size * 0.5
		pulse.tween_property(panel, "self_modulate", Color(1.7, 0.45, 0.45), 0.16)
		pulse.parallel().tween_property(badge, "modulate", Color(1.4, 1.2, 0.4), 0.16)
		pulse.parallel().tween_property(panel, "scale", Vector2.ONE * 1.04, 0.16)
		pulse.tween_property(panel, "self_modulate", Color(1.6, 1.35, 0.4), 0.16)
		pulse.parallel().tween_property(badge, "modulate", Color.WHITE, 0.16)
		pulse.parallel().tween_property(panel, "scale", Vector2.ONE, 0.16)
	elif mode == 2 or mode == 4:
		pulse.tween_property(panel, "self_modulate", Color(1.45, 1.3, 0.55), 0.35).set_trans(Tween.TRANS_SINE)
		pulse.parallel().tween_property(badge, "modulate", Color(1.3, 1.2, 0.8), 0.35)
		pulse.tween_property(panel, "self_modulate", Color(1.1, 1.05, 0.85), 0.35).set_trans(Tween.TRANS_SINE)
		pulse.parallel().tween_property(badge, "modulate", Color.WHITE, 0.35)
	else:
		pulse.tween_property(panel, "self_modulate", Color(1.25, 1.15, 0.55), 0.45).set_trans(Tween.TRANS_SINE)
		pulse.parallel().tween_property(badge, "modulate", Color(1.0, 0.9, 0.3), 0.45)
		pulse.tween_property(panel, "self_modulate", Color(1.3, 0.7, 0.7), 0.45).set_trans(Tween.TRANS_SINE)
		pulse.parallel().tween_property(badge, "modulate", Color.WHITE, 0.45)
	_law_near_tweens[slot] = pulse


## 특수 승리 달성 하이라이트: 그 법전 카드가 슬롯에서 화면 가운데로 날아와 커지고 [특수 승리 조건 달성!] 도장이 찍힌다.
## LAW_ACHIEVED_SECONDS 동안 연출 큐를 붙잡아, 순위 배너는 이 장면이 끝난 뒤에 뜬다.
func _fx_law_achieved(from: Rect2, law_name: String, law_desc: String, color: Color) -> void:
	if not _fx_on():
		return
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(LAW_ACHIEVED_SECONDS * _motion_pace() * 1000.0))
	# 보드·패널보다 위 (처치 컷인과 같은 높이의 화면 레이어)
	var canvas := CanvasLayer.new()
	canvas.name = "LawAchievedFX"
	canvas.layer = 60
	add_child(canvas)
	var layer := Control.new()
	layer.size = get_viewport_rect().size
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var card := PanelContainer.new()
	card.name = "LawAchievedCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _style(COLOR_GOLD, Color("fff3bf"), 3, 12, 0, 10))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	card.add_child(column)
	var title := _make_label(law_name, 16, Color("2b2100"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var desc := _make_label(law_desc, 12, Color("5c4a00"))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(desc)
	card.custom_minimum_size = Vector2(maxf(from.size.x, 280.0), maxf(from.size.y, 66.0))
	layer.add_child(card)
	card.reset_size()
	card.pivot_offset = card.size / 2.0
	card.position = from.position
	var view: Vector2 = get_viewport_rect().size
	var target: Vector2 = view / 2.0 - card.size / 2.0 + Vector2(0, -30)
	var stamp := _make_label("[특수 승리 조건 달성!]", 30, color.lightened(0.15))
	stamp.name = "LawAchievedStamp"
	stamp.add_theme_color_override("font_outline_color", Color("3b0a0a"))
	stamp.add_theme_constant_override("outline_size", 8)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stamp)
	stamp.size = Vector2(view.x, 48)
	stamp.position = Vector2(0, view.y / 2.0 + 70.0)
	stamp.pivot_offset = stamp.size / 2.0
	stamp.rotation = -0.08
	stamp.scale = Vector2.ONE * 2.6
	stamp.modulate.a = 0.0
	var pace: float = _motion_pace()
	var tween: Tween = layer.create_tween()
	tween.set_parallel(true)
	tween.tween_property(dim, "color:a", 0.45, 0.25 * pace)
	tween.tween_property(card, "position", target, 0.35 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", Vector2.ONE * 1.9, 0.35 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.set_parallel(false)  # 여기부터는 차례대로: 도장 → 잠깐 멈춤 → 사라짐
	tween.tween_callback(func() -> void:
		Sfx.play_stinger(&"law")
		screen_shake(8.0, 0.2))
	tween.tween_property(stamp, "scale", Vector2.ONE, 0.18 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(stamp, "modulate:a", 1.0, 0.12 * pace)
	tween.tween_interval(0.85 * pace)
	tween.tween_property(layer, "modulate:a", 0.0, 0.22 * pace)
	tween.tween_callback(canvas.queue_free)


## 특수 승리 판정 순간의 진행도와 원인 칸을 잡아 둔다 (졸업하면 말이 철수하고 법전이 지워진다).
func _note_law_win_detail(player_id: int, law_id: String) -> void:
	var law: VictoryLaw = null
	for entry: LawResource in state.rulebook.active_laws_queue:
		if entry is VictoryLaw and entry.law_id == law_id:
			law = entry
	if law == null:
		return
	var tiles: Array = _law_cause_tiles.get("%d:%s" % [player_id, law_id], []).duplicate()
	match law.stat_key:
		VictoryLaw.SPREAD:
			tiles.clear()
			for pawn_id: int in VictoryLaw.spread_pawn_ids(state, player_id):
				tiles.append(state.get_pawn(pawn_id).current_tile_idx)
		VictoryLaw.ESTATE:
			tiles.clear()
			for index: int in BoardSpec.tile_count:
				for attachment: TileAttachment in state.board.get_tile(index).attachments:
					if attachment.owner_id == player_id and not tiles.has(index):
						tiles.append(index)
	if tiles.is_empty():
		var lead: PlayerPawn = null
		for pawn: PlayerPawn in state.pawns_of(player_id):
			if pawn.has_left_start and not pawn.is_finished and (lead == null or state.pawn_progress_distance(pawn) < state.pawn_progress_distance(lead)):
				lead = pawn
		if lead != null:
			tiles.append(lead.current_tile_idx)
	_law_win_detail[player_id] = {"law": law_id, "value": law.progress(state, player_id), "tiles": tiles}


## 법전별 달성 사유 한 줄 (컷신·로그).
static func law_win_reason(law_id: String, value: int) -> String:
	match law_id:
		"LAW_01": return "경기 중 총 %d회 적 기물 처치 완료!" % value
		"LAW_02":
			var reason: String = str(VictoryLaw.variant("LAW_02").get("win_reason", "빵집 %d회 방문 · 식권 스탬프 완성!"))  # 보드별 판의 문구 (BoardCatalog law_variants)
			return reason % value if reason.contains("%d") else reason
		"LAW_03": return "함정·설치물 %d개 동시 유지 · 무한의 함정 완성!" % value
		"LAW_04": return "한 턴에 %d칸 폭발 전진 성공!" % value
		"LAW_05": return "말 %d개로 보드연성진을 완성하고 지켜 냈다!" % value
		"LAW_06": return "%d번 사출당한 분노가 폭발했다!" % value
		"LAW_07": return "한 턴에 %d연속 굴림 · 다이스 소울 완성!" % value
		"LAW_08": return "완주 0개로 선두의 말을 %d회 처치!" % value
		"LAW_09": return "베루·사리·메죵 3종 손패 집결 · 대폭풍으로 보드 초토화!"
		"LAW_10": return "공격을 %d번 막아 낸 5겹 철문 · 5중 나생문 완성!" % value
		"LAW_11": return "말 %d개가 한 덩어리로 결승선을 뚫었다 · 천원돌파!" % value
		"LAW_12": return "간격 %d칸을 %d번 맞췄다 · 완벽한 균형!" % [VictoryLaw.BALANCE_GAP, value]
		"LAW_13": return "리벤지 부스터 출발로 %d번 되갚았다 · 배로 갚아준다!" % value
	return ""


## 방해령 허리케인 포스!! 승리 연출: 보드 중앙에 거대한 허리케인이 몰아치고, 보드 위 모든 기물(말·중립 기물)이 소용돌이를 타고 날아간 뒤,
## 폭풍이 걷히면 제자리에 쿵쿵 내려앉는다 (규칙상 기물은 그대로다: 졸업하는 사람의 말 철수는 따로 처리된다). 클릭하면 건너뛴다.
const HURRICANE_FLING_START: float = 0.55
const HURRICANE_FLING_SECONDS: float = 0.7
func _play_hurricane_force(player_id: int) -> void:
	if not _fx_on() or _pawn_layer == null:
		return
	var pace: float = _motion_pace()
	var canvas := CanvasLayer.new()
	canvas.name = "HurricaneLayer"
	canvas.layer = 58  # 처치 컷인(60)·졸업 컷신(61) 아래, 보드·기물 위
	add_child(canvas)
	var storm := HurricaneStorm.new()
	storm.center = get_global_transform_with_canvas() * _board_center()
	canvas.add_child(storm)
	# 날려 보낼 그림: 지금 보이는 말과 중립 기물. 돌아올 자리는 그림이 지금 어디 있든 규칙 상태(말·중립 기물의 칸)로 정한다 (움직이던 중이어도 어긋나지 않게).
	var views: Array[Node2D] = []
	var homes: Array[Dictionary] = []
	var layer_center: Vector2 = _board_center() - _pawn_layer.position
	for pawn_id: Variant in _pawn_views.keys():
		var pawn: PlayerPawn = state.get_pawn(int(pawn_id))
		var view: Node2D = _pawn_views[pawn_id] as Node2D
		if pawn == null or view == null or not is_instance_valid(view) or not view.visible:
			continue
		views.append(view)
		homes.append({"pos": _pawn_position(pawn), "scale": Vector2.ONE * _depth_scale(tile_norm(pawn.current_tile_idx).y), "rot": 0.0, "alpha": 1.0,
			"visible": pawn.carrier == null and not pawn.is_finished and pawn.has_left_start})
	for npc_id: Variant in _npc_views.keys():
		var npc: NeutralNPC = state.get_npc(int(npc_id))
		var npc_view: Node2D = _npc_views[npc_id] as Node2D
		if npc == null or npc_view == null or not is_instance_valid(npc_view) or not npc_view.visible:
			continue
		views.append(npc_view)
		homes.append({"pos": _tile_center(npc.current_tile_idx), "scale": Vector2.ONE * _depth_scale(tile_norm(npc.current_tile_idx).y), "rot": 0.0, "alpha": 1.0, "visible": true})
	var winner_color: Color = PLAYER_COLORS.get(player_id, Color("ffd43b"))
	storm.beat.connect(_on_hurricane_beat.bind(views, homes, layer_center, pace, winner_color))
	storm.play(pace)
	await storm.completed
	canvas.queue_free()
	_hurricane_restore(views, homes)
	_refresh_all()


## 폭풍의 박자마다: 바람 → 번개 → 절정(기물이 날아간다) → 걷힘(기물이 돌아온다).
func _on_hurricane_beat(kind: StringName, views: Array[Node2D], homes: Array[Dictionary], layer_center: Vector2, pace: float, color: Color) -> void:
	match kind:
		&"wind":
			Sfx.play(&"launch", -2.0)
			screen_shake(4.0, 0.5 * pace)
		&"bolt":
			Sfx.play(&"slam", -3.0)
			screen_shake(7.0, 0.2)
		&"climax":
			Sfx.play(&"law_drop")
			Sfx.play_stinger(&"law")
			screen_shake(16.0, 0.45)
			_impact_ring(_board_center(), color, 120.0)
			_hurricane_fling(views, homes, layer_center, pace)
		&"cleared":
			_hurricane_land(views, homes)


## 절정의 섬광과 함께 모든 기물이 소용돌이를 타고 회전하며 화면 밖으로 날아간다 (번호로 정한 방향·회전이라 모든 화면에서 같다).
func _hurricane_fling(views: Array[Node2D], homes: Array[Dictionary], layer_center: Vector2, pace: float) -> void:
	for index: int in views.size():
		var view: Node2D = views[index]
		if not is_instance_valid(view):
			continue
		var away: Vector2 = view.position - layer_center
		if away.length() < 6.0:
			away = Vector2.from_angle(float(index) * 2.4)
		var out: Vector2 = layer_center + away.normalized().rotated(0.7 + 0.12 * float(index % 5)) * (820.0 + 70.0 * float(index % 4))
		var spin: float = TAU * (2.5 + 0.4 * float(index % 3)) * (1.0 if index % 2 == 0 else -1.0)
		_kill_fx(view)
		var tween: Tween = view.create_tween().set_parallel(true)
		view.set_meta("fx", tween)  # 날아가는 동안 다른 이동 연출이 이 말을 건드리지 않는다 (_kill_fx가 정리한다)
		var seconds: float = HURRICANE_FLING_SECONDS * pace
		tween.tween_property(view, "position", out, seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(view, "rotation", float((homes[index] as Dictionary)["rot"]) + spin, seconds)
		tween.tween_property(view, "scale", ((homes[index] as Dictionary)["scale"] as Vector2) * 0.3, seconds)
		tween.tween_property(view, "modulate:a", 0.0, seconds * 0.3).set_delay(seconds * 0.7)


## 폭풍이 걷히면 기물이 하늘에서 제자리로 쿵 내려앉는다 (살짝 튕김).
func _hurricane_land(views: Array[Node2D], homes: Array[Dictionary]) -> void:
	for index: int in views.size():
		var view: Node2D = views[index]
		if not is_instance_valid(view):
			continue
		var home: Dictionary = homes[index]
		_kill_fx(view)
		view.position = (home["pos"] as Vector2) + Vector2(0.0, -150.0)
		view.scale = (home["scale"] as Vector2) * 1.25
		view.rotation = float(home["rot"])
		view.modulate.a = 0.0
		var tween: Tween = view.create_tween().set_parallel(true)
		view.set_meta("fx", tween)
		var delay: float = 0.03 * float(index % 8)
		tween.tween_property(view, "position", home["pos"], 0.4).set_delay(delay).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_property(view, "scale", home["scale"], 0.4).set_delay(delay)
		tween.tween_property(view, "modulate:a", float(home["alpha"]), 0.18).set_delay(delay)


## 어떤 경로로 끝나든(건너뛰기 포함) 그림을 원래 모습으로 정확히 돌려놓는다.
func _hurricane_restore(views: Array[Node2D], homes: Array[Dictionary]) -> void:
	for index: int in views.size():
		var view: Node2D = views[index]
		if not is_instance_valid(view):
			continue
		var home: Dictionary = homes[index]
		_kill_fx(view)
		view.position = home["pos"]
		view.scale = home["scale"]
		view.rotation = float(home["rot"])
		view.modulate.a = float(home["alpha"])
		view.visible = bool(home["visible"])


## 졸업 컷신(1.01)을 쓰는 졸업 사유: 특수 승리(법전)와 완주(말 4개 모두 골인). 진행 순위·꼴찌는 기존 배너.
func _uses_victory_cutscene(reason: StringName) -> bool:
	return _fx_on() and (reason == VictoryChecker.ALL_HOME or LawRegistry.ALL_IDS.has(String(reason)))


## 졸업 컷신: 특수 승리는 법전 그림, 완주는 체크무늬 깃발. 끝날 때까지 기다린다 (연출 큐 한 단계).
func _play_victory_cutscene(player_id: int, rank_no: int, reason: StringName) -> void:
	var is_law: bool = LawRegistry.ALL_IDS.has(String(reason))
	var color: Color = PLAYER_COLORS.get(player_id, Color("ffd43b"))
	var canvas := CanvasLayer.new()
	canvas.name = "VictoryCutsceneLayer"
	canvas.layer = 61  # 처치 컷인(60) 위
	add_child(canvas)
	var cut := VictoryCutscene.new()
	canvas.add_child(cut)
	var avatar := _avatar_for(player_id)
	var actor: Texture2D = AvatarCombatArt.texture(avatar, &"victory")
	if is_law:
		# 원인 조명 → 법전별 보드 도입부 → 승리 초상·테마 제목 → 이름·순위·달성 사유.
		var law: LawResource = LawRegistry.create(String(reason))
		var law_name: String = law.law_name if law != null else ""
		var detail: Dictionary = _law_win_detail.get(player_id, {})
		var why: String = law_win_reason(String(reason), int(detail.get("value", 0))) if str(detail.get("law", "")) == String(reason) else ""
		cut.setup(VictoryCutscene.MODE_LAW, color, actor, null, "특수 승리!", law_name,
			"\"달성 사유: %s\"" % why if why != "" else law.description if law != null else "", "%d위 졸업!" % rank_no, 44)
		cut.set_board_spots(self,detail.get("tiles",[]))
		cut.set_law_context(String(reason),get_global_transform_with_canvas()*_board_center(),_avatar_for(player_id),_player_name(player_id),rank_no)
		cut.confirmed.connect(func() -> void:
			screen_shake(2.0,0.12))
		cut.prelude_impact.connect(func() -> void:
			screen_shake(5.0,0.16))
	else:
		cut.setup(VictoryCutscene.MODE_FINISH, color, actor, null, "FINISH!", "%d위 골인!" % rank_no, "말 4개 모두 완주", _player_name(player_id))
		cut.set_finish_context(_avatar_for(player_id), _player_name(player_id), rank_no)
	cut.impact.connect(func() -> void:
		screen_shake(6.0 if is_law else 12.0, 0.24 if is_law else 0.35)
		Sfx.play_stinger(&"law" if is_law else &"graduate")
		var voice_path := AvatarCatalog.voice_path(avatar, &"special_victory" if is_law else &"victory")
		if voice_path.is_empty() and is_law:
			voice_path = AvatarCatalog.voice_path(avatar, &"victory")
		Sfx.play_voice(voice_path)
		_profile_react(player_id, true, "%d위" % rank_no))
	cut.play(_motion_pace())
	await cut.completed
	canvas.queue_free()


func _refresh_hands() -> void:
	# AI 모드: 하단 독에는 사람(P1)의 손패만 앞면으로 보인다 (봇의 손패는 장수만 프로필 카드에 표시).
	var player_id: int = local_player_id if ai_mode else manager.current_player_id()
	if player_id != _dock_player:
		_hand_open = false
	_dock_player = player_id
	var hand: Array = state.hands[player_id]
	# 카드를 쓰거나 잃어 장수가 줄면 펼친 손패는 다시 접힌다.
	if hand.size() < _hand_prev_count or hand.is_empty():
		_hand_open = false
	_hand_prev_count = hand.size()
	_refresh_hand_stack(player_id)
	_apply_hand_layout()
	_refresh_shared_hand_notice(hand.size())
	var count: int = hand.size()
	# 덱에서 날아오는 중인 카드는 내려앉을 때까지 숨겨 둔다 (도착하면 다시 그린다)
	var arriving: int = int(_draw_fx.pending.get(player_id, 0)) if _draw_fx != null else 0
	# 화면 갱신마다 손패 카드를 모두 지우고 다시 만들면(카드 한 장에 노드 10여 개) 굴림·이동 때마다 프레임이 40~60ms 멈칫했다.
	# 카드 모양을 정하는 조건이 그대로면 있는 카드를 그대로 둔다 (최적화, 1.4.0).
	var usable_flags: Array[bool] = []
	for card_id: StringName in hand:
		usable_flags.append(_card_usable_now(player_id, CardRegistry.get_card(card_id)) or _counter_offered_to(player_id, card_id))
	var key: Array = [player_id, hand.duplicate(), usable_flags, arriving, L10n.current_lang, _dock_span(), _drag_press.is_empty()]
	if key == _hand_view_key and _dock.get_child_count() == count and _dock.get_children().all(func(child: Node) -> bool: return not child.is_queued_for_deletion()):
		return
	_hand_view_key = key
	for child: Node in _dock.get_children():
		child.queue_free()
	if hand.is_empty():
		return
	for index: int in count:
		var card_id: StringName = hand[index]
		var card_view: PanelContainer = _make_card_view(player_id, card_id)
		var offset: float = float(index) - float(count - 1) / 2.0
		var home_rot: float = clampf(offset * HAND_FAN_DEGREES, -16.0, 16.0)
		var home_y: float = DOCK_CARD_Y + minf(offset * offset * 2.0, 16.0)
		card_view.position = _dock_slot(index, count)
		card_view.rotation = deg_to_rad(home_rot)
		if index >= count - arriving:
			card_view.modulate.a = 0.0
		card_view.set_meta("home_y", home_y)
		card_view.set_meta("home_rot", home_rot)
		_dock.add_child(card_view)


## UX-06: 전원 공용 손패(SUPER_20) 동안 손패 위에 한 줄 안내를 계속 띄운다 (끝나는 라운드 + 방해령 법전 판정 보류).
func _refresh_shared_hand_notice(count: int) -> void:
	var notice: Label = get_node_or_null("SharedHandNotice") as Label
	if not SharedHand.active(state):
		if notice != null:
			notice.visible = false
		return
	if notice == null:
		notice = Label.new()
		notice.name = "SharedHandNotice"
		notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		notice.z_index = 24
		notice.add_theme_font_size_override("font_size", MobileSupport.text_px(12))
		notice.add_theme_color_override("font_color", UiSkin.INK)
		notice.add_theme_stylebox_override("normal", _style(Color("fbf4df"), Color("e8a400"), 2, 10, 8, 3))
		add_child(notice)
	var text: String = L10n.tf("공용 손패 %d/%d장 · %d라운드 증강전까지 모두가 함께 써요", [count, SharedHand.POOL_LIMIT, SharedHand.until_round(state)])
	if state.rulebook.active_laws_queue.any(func(law: LawResource) -> bool: return law.law_id == SpecialVictory.HURRICANE_LAW):
		text += " · " + L10n.t("방해령 허리케인 포스 판정 보류")
	notice.text = text
	notice.visible = not _hand_open  # 펼친 손패 부채 위에는 띄우지 않는다
	var view: Vector2 = get_viewport_rect().size
	# 좁은 화면: 기물 독 오른쪽 끝부터 화면 끝까지만 쓰고 넘치면 두 줄로 접는다
	var room: float = maxf(view.x - (_pawn_bar.position.x + _pawn_bar.size.x) - 16.0, 220.0) if _pawn_bar != null else view.x - 16.0
	notice.autowrap_mode = TextServer.AUTOWRAP_OFF
	notice.custom_minimum_size = Vector2.ZERO
	notice.reset_size()
	if notice.size.x > room:
		notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		notice.custom_minimum_size = Vector2(room, 0.0)
		notice.size = Vector2(room, 0.0)
		notice.reset_size()
	notice.position = Vector2(clampf(_hand_stack.position.x + _hand_stack.size.x - notice.size.x, 8.0, view.x - notice.size.x - 8.0), _hand_stack.position.y - notice.size.y - 10.0)


## 접힌 손패(우측 하단 일렬 미니 카드)를 다시 그린다.
func _refresh_hand_stack(player_id: int) -> void:
	var hand: Array = state.hands[player_id]
	var count: int = hand.size()
	var arriving: int = int(_draw_fx.pending.get(player_id, 0)) if _draw_fx != null else 0
	var focus: Array[bool] = []  # UX-12: 굴리기 전 지금 낼 수 있는 카드
	for card_id: StringName in hand:
		focus.append(manager.current_state == TurnManager.State.PHASE_TURN_BEGIN and _card_usable_now(player_id, CardRegistry.get_card(card_id)))
	var key: Array = [player_id, hand.duplicate(), arriving, L10n.current_lang, _hand_stack.size, focus]  # 같으면 미니 카드를 다시 만들지 않는다 (최적화, 1.4.0)
	if key == _hand_stack_key and _hand_stack.get_child_count() == (count + 1 if count > 0 else 0):
		return
	_hand_stack_key = key
	for child: Node in _hand_stack.get_children():
		_hand_stack.remove_child(child)
		child.queue_free()
	_hand_stack.tooltip_text = "손패 %d장 (눌러서 펼치기)" % count
	if count == 0:
		return
	for index: int in count:
		var slot := Control.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = HAND_MINI_SIZE
		slot.size = HAND_MINI_SIZE
		slot.position = _hand_mini_position(index, count)
		var face: PanelContainer = _make_card_face(hand[index])
		face.scale = Vector2.ONE * HAND_MINI_SCALE
		face.position = Vector2.ZERO
		slot.add_child(face)
		if focus[index]:
			slot.position.y -= FOCUS_LIFT
			slot.add_child(_make_focus_glow(HAND_MINI_SIZE))
		if index >= count - arriving:
			slot.modulate.a = 0.0
		_hand_stack.add_child(slot)
	var badge := _make_label(str(count), 13, Color("0d1018"))
	badge.name = "HandCount"
	badge.add_theme_stylebox_override("normal", _style(COLOR_GOLD, Color("fff3bf"), 1, 9, 0, 3))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(HAND_STACK_SIZE.x - 22.0, _hand_stack.size.y - HAND_STACK_SIZE.y)
	_hand_stack.add_child(badge)


## UX-12 (HANDOFF-096): 내 차례 굴리기 전, 지금 쓸 수 있는 카드·필살기만 8px 떠오르고 금테가 두근거린다.
## 쓸 수 있는 것이 하나도 없으면 손패·필살기 자리를 72%로 가라앉혀 [굴리기]로 눈이 가게 한다 (누르기는 그대로 된다).
const FOCUS_LIFT: float = 8.0
const FOCUS_DIM: float = 0.72
const SKILL_BUTTON_Y: float = 6.0


static func _make_focus_glow(box_size: Vector2) -> Panel:
	var glow := Panel.new()
	glow.name = "UsableGlow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.size = box_size
	var box: StyleBoxFlat = _style(Color(0, 0, 0, 0), Color("ffd43b"), 3, 8, 0, 0)
	box.draw_center = false
	box.set_expand_margin_all(2.0)
	box.shadow_color = Color(1.0, 0.8, 0.2, 0.6)
	box.shadow_size = 6
	glow.add_theme_stylebox_override("panel", box)
	return glow


func _refresh_turn_focus() -> void:
	if _hand_stack == null or _pawn_bar == null:
		return
	var owner_id: int = _dock_owner()
	var mine: bool = manager.current_state == TurnManager.State.PHASE_TURN_BEGIN and manager.current_player_id() == owner_id and not _is_bot_turn() and not manager.is_game_over and not _ui_busy()
	var usable: bool = false
	if mine:
		for card_id: StringName in state.hands[owner_id]:
			usable = usable or _card_usable_now(owner_id, CardRegistry.get_card(card_id))
	for button: Button in active_skill_buttons():
		var ready: bool = mine and button.visible and int(button.get_meta("skill_mode", -1)) == SKILL_BUTTON_READY
		usable = usable or ready
		button.position.y = SKILL_BUTTON_Y - (FOCUS_LIFT if ready else 0.0)
	var alpha: float = FOCUS_DIM if mine and not usable else 1.0
	_hand_stack.modulate.a = alpha
	_dock.modulate.a = alpha
	for button: Button in active_skill_buttons():
		button.modulate.a = alpha


## 접힌 손패에서 index번째 미니 카드의 위치 (스택 안 좌표). 오른쪽 끝에 붙여 일렬로 겹친다.
func _hand_mini_position(index: int, count: int) -> Vector2:
	var step: float = minf(HAND_MINI_SIZE.x + 4.0, (HAND_STACK_SIZE.x - HAND_MINI_SIZE.x - 10.0) / maxf(count - 1, 1))
	var total: float = HAND_MINI_SIZE.x + step * (count - 1)
	return Vector2(HAND_STACK_SIZE.x - total + step * index, _hand_stack.size.y - HAND_MINI_SIZE.y)


func _on_hand_stack_input(event: InputEvent) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		_set_hand_open(true)
		_hand_stack.accept_event()


## 손패 펼침/접힘. 펼치면 부채꼴 큰 카드 독이 보이고 기물 독·접힌 일렬은 숨는다.
func _set_hand_open(value: bool) -> void:
	if state == null or manager == null:
		return
	var hand: Array = state.hands[_dock_owner()]
	_hand_open = value and not hand.is_empty()
	_apply_hand_layout()


## 접힘/펼침과 기물 독 사이의 표시 상태를 맞춘다 (말 고르기도 같은 기물 독에서 한다).
func _apply_hand_layout() -> void:
	if _dock == null or _hand_stack == null:
		return
	_apply_touch_layout()
	var has_cards: bool = state != null and not (state.hands[_dock_owner()] as Array).is_empty()
	_dock.visible = _hand_open and has_cards and not _augment_hand_hold
	_hand_stack.visible = has_cards and not _hand_open and not _augment_hand_hold
	if _pawn_bar != null:
		_pawn_bar.visible = not _hand_open
	var shared_notice: Control = get_node_or_null("SharedHandNotice") as Control
	if shared_notice != null:
		shared_notice.visible = SharedHand.active(state) and not _hand_open and not _augment_hand_hold  # 겹침 조율: 펼친 손패 부채를 가리지 않는다 (접은 더미 위에만)


## 터치 모드면 접힌 손패의 누르는 영역을 위로 넓히고 기물 독을 키운다 (바닥을 기준으로 위쪽으로만 커진다). 반복 호출해도 같다.
func _apply_touch_layout() -> void:
	var pad: float = HAND_STACK_TOUCH_PAD if MobileSupport.touch_mode() else 0.0
	var applied: float = float(_hand_stack.get_meta("touch_pad", 0.0))
	if not is_equal_approx(applied, pad):
		_hand_stack.position.y -= pad - applied
		_hand_stack.size.y = HAND_STACK_SIZE.y + pad
		_hand_stack.set_meta("touch_pad", pad)
	if _pawn_bar != null:
		_pawn_bar.pivot_offset = Vector2(_pawn_bar.size.x / 2.0, _pawn_bar.size.y)
		_pawn_bar.scale = Vector2.ONE * (PAWN_BAR_TOUCH_SCALE if MobileSupport.touch_mode() else 1.0)


## 손패 독 밖을 눌렀는지: 펼친 손패를 접을 때 쓴다 (호버로 솟아오른 카드 높이까지 독 영역으로 본다).
func _hand_outside_press(point: Vector2) -> bool:
	if not _hand_open or not _drag_press.is_empty():
		return false
	var area := Rect2(_dock.global_position + Vector2(0, HAND_RAISED_Y - 60.0), _dock.size + Vector2(0, -HAND_RAISED_Y + 60.0 + HAND_CARD_SIZE.y))
	if area.has_point(point):
		return false
	if _zoom_view != null and _zoom_view.visible:
		return false  # 카드 확대(미리 보기)를 닫는 터치로 손패까지 접히지 않게: 확대가 닫힌 뒤 한 번 더 누르면 접힌다
	return true


## 손패를 펼칠 수 있는 가로 구간 (독 안 x 좌표 [왼쪽, 오른쪽]): 독과 같은 높이에 있는 아래쪽 프로필 카드를 덮지 않게 그 사이로 줄인다.
## 손패가 많으면(최대 8장) 카드끼리 더 겹쳐 펼쳐진다. 부채꼴 기울기만큼 여유(DOCK_PROFILE_GAP)를 둔다.
const DOCK_PROFILE_GAP: float = 56.0


func _dock_span() -> Vector2:
	var lo: float = 0.0
	var hi: float = _dock.size.x
	var dock_rect := Rect2(_dock.global_position, _dock.size)
	var mid: float = dock_rect.get_center().x
	for player_id: Variant in _profiles.keys():
		var panel: Control = _profiles[player_id].get("panel")
		if panel == null or not panel.is_visible_in_tree():
			continue
		var r: Rect2 = panel.get_global_rect()
		if r.end.y < dock_rect.position.y or r.position.y > dock_rect.end.y + HAND_CARD_SIZE.y:
			continue  # 독과 다른 높이(위쪽) 프로필은 상관없다
		if r.get_center().x > mid:
			hi = minf(hi, r.position.x - dock_rect.position.x - DOCK_PROFILE_GAP)
		else:
			lo = maxf(lo, r.end.x - dock_rect.position.x + DOCK_PROFILE_GAP)
	if hi - lo < HAND_CARD_SIZE.x * 2.0:
		return Vector2(0.0, _dock.size.x)  # 화면이 아주 좁으면 원래 폭을 쓴다
	return Vector2(lo, hi)


## 손패 독에서 index번째 카드의 자리 (독 안 좌표, 카드 왼쪽 위). count장이 부채꼴로 펼쳐진다.
func _dock_slot(index: int, count: int) -> Vector2:
	var span: Vector2 = _dock_span()
	var step: float = minf(HAND_CARD_SIZE.x - 14.0, (span.y - span.x - HAND_CARD_SIZE.x) / maxf(count - 1, 1))
	var total: float = HAND_CARD_SIZE.x + step * (count - 1)
	var start_x: float = span.x + (span.y - span.x - total) / 2.0
	var offset: float = float(index) - float(count - 1) / 2.0
	return Vector2(start_x + step * index, DOCK_CARD_Y + minf(offset * offset * 2.0, 16.0))


## 카드를 얻었다: 덱 뭉치에서 뽑혀 내 손패(앞면으로 뒤집혀) 또는 그 사람 프로필(뒷면 그대로)로 날아간다.
## 빼앗은 카드(도적단 대습격·바나나 껍질 등)는 덱이 아니라 빼앗긴 사람 프로필에서 날아온다.
## 드래프트 중에 얻은 카드는 [선택한 증강] 공개 뒤에 날아간다 (손패에서는 바로 숨겨 둔다).
func _fly_drawn_card(player_id: int, card_id: StringName) -> void:
	var origin: Vector2 = Vector2(INF, INF)
	var source_player: int = _steal_from
	if _steal_from != -1:
		if _steal_from != player_id:
			origin = _profile_center(_steal_from)
		_steal_from = -1
	if _draw_fx == null:
		Sfx.play(&"card_get")
		return
	var local: bool = player_id == _dock_owner() and _dock != null and is_visible_in_tree()
	var index: int = (state.hands[player_id] as Array).size() - 1
	if local:
		_draw_fx.reserve(player_id)
	var launch: Callable = _launch_drawn_card.bind(player_id, card_id, local, index, origin)
	# 다른 사람이 덱에서 카드를 뽑을 때는 뒷면(노란 테두리) 카드가 그 사람 프로필로 날아가지 않는다 (2026-11-03): 소리와 프로필 살짝 흔들림만.
	# 내 손패로 오는 카드(앞면 공개)와 빼앗기(출발지가 있는 카드)는 그대로 날아간다. 도적단·빵집 연출은 아래 draw_job으로 자기 카드를 따로 날린다.
	if not local and not origin.is_finite():
		launch = _remote_draw_without_flight.bind(player_id)
	if _draft_in_progress():
		_draft_deferred.append({"step": launch, "pawn": -1, "pick": _pick_serial,
			"draw_job":{"player":player_id,"id":card_id,"local":local,"index":index,"source":source_player}})
		return
	if _presentation_active() or _fx_busy or (_announcer != null and _announcer.holding()):
		# Engine broadcasts rewards and captures in one call. Let late captures
		# register before putting the reward card after them.
		# 드래프트 전에 받은 카드다: 프레임 끝에 줄을 설 때 드래프트가 이미 열렸어도 드래프트 뒤로 미루지 않는다.
		call_deferred("_queue_drawn_after_effects",launch,_fx_generation)
		return
	launch.call()


## 글 배지 없이 "말에서 카드가 튀어나온다"로 보여 주는 능력 (1.3.1 설명 줄이기). 카드 획득은 그 말에서 날아간다.
const CARD_FROM_PAWN_PASSIVES: Array[StringName] = [&"dog_pad", &"car_booster", &"plane_halfway"]


## 말 능력으로 얻은 카드: 덱이 아니라 그 말 머리 위에서 튀어나와 손패(남의 것은 프로필)로 날아간다.
## 걸음 연출과 같은 큐에 그 말 몫으로 세우므로, 말이 그 칸을 지날 즈음 나온다. 못 날리면 false (평소처럼 덱에서).
func _fly_card_from_pawn(player_id: int, card_id: StringName, pawn_id: int) -> bool:
	if _draw_fx == null or _draft_in_progress() or not _pawn_views.has(pawn_id):
		return false
	var local: bool = player_id == _dock_owner() and _dock != null and is_visible_in_tree()
	var index: int = (state.hands[player_id] as Array).size() - 1
	if local:
		_draw_fx.reserve(player_id)
	var origin_of: Callable = func() -> Vector2:
		var view: Node2D = _pawn_views.get(pawn_id)
		if view == null or not is_instance_valid(view):
			return Vector2(INF, INF)
		return view.global_position + Vector2(0, -40.0 * view.get_global_transform().get_scale().y)
	var pop: Callable = func() -> void:
		var view: Node2D = _pawn_views.get(pawn_id)
		if view != null and is_instance_valid(view):
			var hop: Tween = view.create_tween()
			var base: Vector2 = view.scale
			hop.tween_property(view, "scale", base * Vector2(1.12, 0.9), 0.06)
			hop.tween_property(view, "scale", base, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Sfx.play(&"good", -6.0)
		_launch_drawn_card(player_id, card_id, local, index, origin_of.call(), false, origin_of)
	enqueue_step(pop, pawn_id)
	return true


func _queue_drawn_after_effects(launch: Callable, generation: int) -> void:
	if generation != _fx_generation:
		return
	if not _late_steps.is_empty():
		_late_steps.append({"step": launch, "pawn": -1, "defer": false, "pick": _pick_serial})
	else:
		enqueue_step(launch, -1, false)


## 다른 사람이 덱에서 카드를 얻었다: 날아가는 카드 없이 소리와 프로필 흔들림만 (연출 큐 순서는 그대로 지킨다).
func _remote_draw_without_flight(player_id: int) -> void:
	Sfx.play(&"card_get", -6.0)
	_profile_nudge(player_id)


func _launch_drawn_card(player_id: int, card_id: StringName, local: bool, index: int, origin: Vector2, grouped: bool = false, origin_provider: Callable = Callable()) -> void:
	var target: Vector2 = Vector2(INF, INF)
	if local:
		target = _drawn_card_destination(player_id,index).position
	else:
		target = _profile_center(player_id)
	if not target.is_finite():
		if local:
			_draw_fx.release(player_id)
			_refresh_hands()
		Sfx.play(&"card_get")
		return
	_draw_fx.draw_card(player_id, card_id, local, target, Callable() if local else _profile_nudge.bind(player_id), local, origin, _drawn_card_destination.bind(player_id,index) if local else _remote_card_destination.bind(player_id), grouped, origin_provider)
	_refresh_controls()


func _remote_card_destination(player_id: int) -> Dictionary:
	return {"position":_profile_center(player_id),"rotation":0.0}

func _tile_card_origin(tile: int) -> Vector2:
	return _pawn_layer.get_global_transform()*_tile_center(tile)


## Match the visual centre and angle of the live fan, whose pivot is its foot.
func _drawn_card_destination(player_id: int, index: int) -> Dictionary:
	var count: int = maxi((state.hands[player_id] as Array).size(),1)
	index = clampi(index,0,count-1)
	if not _hand_open:
		# 접힌 손패: 우측 하단 일렬 미니 카드 자리로 내려앉는다.
		var mini_centre: Vector2 = _hand_mini_position(index,count)+HAND_MINI_SIZE/2.0
		return {"position":_hand_stack.get_global_transform()*mini_centre,"rotation":0.0}
	var offset: float = float(index)-float(count-1)/2.0
	var angle: float = deg_to_rad(clampf(offset*HAND_FAN_DEGREES,-16.0,16.0))
	var pivot := Vector2(HAND_CARD_SIZE.x/2.0,HAND_CARD_SIZE.y)
	var centre: Vector2 = _dock_slot(index,count)+pivot+(HAND_CARD_SIZE/2.0-pivot).rotated(angle)
	return {"position":_dock.get_global_transform()*centre,"rotation":angle+_dock.get_global_transform().get_rotation()}


## 날아온 카드가 내 손패에 내려앉았다: 숨겨 둔 카드를 보이고 톡 튀게 한다.
func _on_drawn_card_landed(player_id: int, local: bool) -> void:
	if not local or player_id != _dock_player or state == null:
		return
	_refresh_hands()
	var shown: int = (state.hands[player_id] as Array).size() - int(_draw_fx.pending.get(player_id, 0)) - 1
	var live: Array[Node] = (_dock if _hand_open else _hand_stack).get_children().filter(func(child: Node) -> bool: return not child.is_queued_for_deletion() and child.name != "HandCount")
	if shown < 0 or shown >= live.size():
		return
	var card_view: Control = live[shown]
	card_view.scale = Vector2.ONE * 1.12
	card_view.create_tween().tween_property(card_view, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 카드가 프로필에 꽂히는 순간 프로필이 살짝 흔들린다 (큰 반응 연출이 진행 중이면 그것을 둔다).
func _profile_nudge(player_id: int) -> void:
	if not _profiles.has(player_id):
		return
	var panel: Control = _profiles[player_id]["panel"]
	if panel.has_meta("react_tween"):
		var running: Tween = panel.get_meta("react_tween")
		if running != null and running.is_valid() and running.is_running():
			return
	var base: Vector2 = panel.get_meta("react_base", panel.position) if panel.has_meta("react_tween") else panel.position
	panel.position = base
	panel.set_meta("react_base", base)
	var tween: Tween = create_tween()
	for shift: float in [5.0, -4.0, 2.0]:
		tween.tween_property(panel, "position:x", base.x + shift, 0.04)
	tween.tween_property(panel, "position:x", base.x, 0.04)
	panel.set_meta("react_tween", tween)


## 방어 팝업(InterceptionPrompt): 내 말이 잡히거나, 공격 카드를 맞거나, 함정에 걸렸을 때 그 공격을 받아칠 방어 카드가 손에 있으면
## 진행이 멈추고 가운데에 팝업이 뜬다. 카드마다 [발동] 버튼이 있고, REACTION_SECONDS 동안 고르지 않으면 그냥 맞고 넘어간다.
func _reaction_holder() -> int:
	if manager.is_game_over or not manager.counter_pending():
		return -1
	if _fx_on() and _presentation_active() and not _counter_gate_waiting:
		return -1  # 공격하는 말이 그 칸에 도착해 대치할 때까지(연출 큐가 방어 대기 단계에 닿을 때까지) 팝업을 띄우지 않는다
	var victim: int = int(manager.pending_counter()["victim"])
	if ai_mode or net != null:
		return victim if victim == local_player_id else -1
	return victim  # 같은 화면 대전은 맞은 사람이 직접 고른다


func _update_reaction_popup(delta: float) -> void:
	var holder: int = _reaction_holder()
	if holder == -1:
		_close_reaction_popup()
		return
	var key: String = "%d:%d" % [holder, int(manager.pending_counter()["attack"])]
	if _reaction_popup == null or _reaction_key != key:
		if _announcer != null and _announcer.visible and not _announcer.instant:
			return  # 공격 카드 도장이 끝난 뒤에 방어 팝업을 띄운다 (도장 위에 팝업이 겹치지 않게)
		_build_reaction_popup(holder, key)
		_refresh_tool_stage()  # 팝업이 떠 있는 동안 굴림 스테이지(야추·블랙잭·핀볼)는 숨긴다
	if _reaction_bar == null:
		return
	_reaction_left -= delta
	_reaction_bar.value = maxf(_reaction_left, 0.0) / REACTION_SECONDS * 100.0
	if _reaction_left <= 0.0:
		_on_reaction_pass(holder)


## 어떤 공격인지 한 줄로: "P2의 [뱅!]" / "P3의 말에게 잡힘" / "P4의 [바나나 껍질] 함정".
func _attack_text(offer: Dictionary) -> String:
	var attacker: int = int(offer.get("attacker", -1))
	var who: String = _player_name(attacker) if attacker >= 1 else "누군가"
	match StringName(offer.get("kind", &"")):
		&"card": return "%s의 [%s] 공격" % [who, _card_name(offer.get("card_id", &""))]
		&"trap": return "%s의 [%s] 함정" % [who, _attachment_name(String(offer.get("trap_id", "")))]
	return "%s의 말에게 잡힘" % who


func _build_reaction_popup(holder: int, key: String) -> void:
	_close_reaction_popup()
	var offer: Dictionary = manager.pending_counter()
	var entry: Dictionary = state.get_attack(int(offer["attack"]))
	var cards: Array = offer.get("cards", [])
	if cards.is_empty():
		return
	_reaction_key = key
	_reaction_left = REACTION_SECONDS
	_reaction_popup = PanelContainer.new()
	_reaction_popup.name = "InterceptionPrompt"
	_reaction_popup.z_index = 60
	_reaction_popup.add_theme_stylebox_override("panel", _style(Color("101626"), Color("4c6ef5"), 4, 18, 26, 16))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_reaction_popup.add_child(box)
	var title := _make_label("%s 방어하시겠습니까?" % _player_name(holder), 22, Color("bac8ff"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var ask := _make_label(_attack_text(entry if not entry.is_empty() else offer), 16, Color("f8f9fa"))
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(ask)
	var row_cards := HBoxContainer.new()
	row_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	row_cards.add_theme_constant_override("separation", 12)
	box.add_child(row_cards)
	_reaction_use_button = null
	for card_id: Variant in cards:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		column.add_child(_make_card_preview(StringName(card_id), false))  # 방어 카드를 고르는 창은 효과 글이 필요하다
		# UX-02: [계획대로]는 막는 카드가 아니라 그대로 맞고 카드를 받는 카드라 [발동!] 대신 무엇이 일어나는지 적는다
		var use_text: String = "맞고 3장 받기" if StringName(card_id) == &"CNT_16" else "발동!"
		var use := _make_button(use_text, _on_reaction_use.bind(holder, StringName(card_id)), 16, Color("3b5bdb"), 10)
		use.name = "Use_%s" % card_id
		use.custom_minimum_size = Vector2(156, 52 if MobileSupport.touch_mode() else 44)
		_style_reaction_button(use, true)
		column.add_child(use)
		row_cards.add_child(column)
		if _reaction_use_button == null:
			_reaction_use_button = use
	_reaction_bar = ProgressBar.new()
	_reaction_bar.custom_minimum_size = Vector2(300, 10)
	_reaction_bar.show_percentage = false
	_reaction_bar.value = 100.0
	_reaction_bar.add_theme_stylebox_override("fill", _style(Color("4c6ef5"), Color(0, 0, 0, 0), 0, 5, 0, 0))
	_reaction_bar.add_theme_stylebox_override("background", _style(Color("2b2f3a"), Color(0, 0, 0, 0), 0, 5, 0, 0))
	box.add_child(_reaction_bar)
	_reaction_pass_button = _make_button("그냥 맞기", _on_reaction_pass.bind(holder), 16, Color("495a85"), 10)
	_reaction_pass_button.custom_minimum_size = Vector2(116, 48 if MobileSupport.touch_mode() else 40)
	_style_reaction_button(_reaction_pass_button, false)
	_reaction_pass_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_reaction_pass_button)
	add_child(_reaction_popup)
	_priority_modal(_reaction_popup)
	_reaction_popup.reset_size()
	_reaction_popup.position = _board_center() - _reaction_popup.size / 2.0
	_reaction_popup.pivot_offset = _reaction_popup.size / 2.0
	_reaction_popup.scale = Vector2(0.85, 0.85)
	_reaction_popup.create_tween().tween_property(_reaction_popup, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sfx.play(&"attack_alert")  # 아직 맞은 게 아니다 (방어할지 고르는 중): 피격음은 사출이 확정·완료된 뒤에


## UX-11 (HANDOFF-096): 막는 [발동!]은 에메랄드 바탕 + 굵은 금테, [그냥 맞기]는 흐린 중립색. 급할 때 색과 크기로 먼저 갈린다.
func _style_reaction_button(button: Button, primary: bool) -> void:
	var fill: Color = Color("0f9f6e") if primary else Color(0.93, 0.9, 0.82, 0.1)
	var edge: Color = Color("ffd43b") if primary else Color(0.87, 0.84, 0.76, 0.4)
	var ink: Color = Color.WHITE if primary else Color("cfcabd")
	for state_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var shade: Color = fill
		if state_name == "hover":
			shade = fill.lightened(0.15) if primary else Color(fill, 0.2)
		elif state_name == "pressed":
			shade = fill.darkened(0.2)
		var box: StyleBoxFlat = _style(shade, edge, 4 if primary else 1, 12, 0, 6)
		if primary:
			box.shadow_color = Color(1.0, 0.83, 0.23, 0.4)
			box.shadow_size = 6
		button.add_theme_stylebox_override(state_name, box)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, ink)
	button.add_theme_font_size_override("font_size", 20 if primary else 15)
	button.add_theme_color_override("font_outline_color", Color("06452f"))
	button.add_theme_constant_override("outline_size", 4 if primary else 0)


func _close_reaction_popup() -> void:
	if _reaction_popup != null:
		_reaction_popup.name = "ClosingPrompt"  # 같은 프레임에 새 팝업이 이름을 이어받게 한다
		_reaction_popup.queue_free()
		_reaction_popup = null
		_reaction_use_button = null
		_reaction_pass_button = null
		_reaction_bar = null
		if state != null:
			_refresh_tool_stage()  # 팝업 때문에 숨겼던 굴림 스테이지를 되살린다
	_reaction_key = ""


func _on_reaction_use(holder: int, card_id: StringName) -> void:
	_close_reaction_popup()
	_act(&"play_card", {"player_id": holder, "card_id": card_id})


func _on_reaction_pass(holder: int) -> void:
	_close_reaction_popup()
	_act(&"counter_pass", {"player_id": holder})
	_refresh_all()


## 지금 개입 창(INTERRUPT_ROLL / RESOLUTION)인가.
func _in_intervention_window() -> bool:
	var phase: TurnManager.State = manager.current_state
	return not manager.is_game_over and (phase == TurnManager.State.PHASE_INTERRUPT_ROLL or phase == TurnManager.State.PHASE_RESOLUTION)


## 개입 창에서 낼 수 있는 카드를 가진 플레이어들 (현재 턴 플레이어 먼저).
func _window_holders() -> Array[int]:
	var holders: Array[int] = []
	var order: Array[int] = [manager.current_player_id()]
	for player_id: int in _player_ids:
		if player_id != manager.current_player_id():
			order.append(player_id)
	for player_id: int in order:
		for card_id: StringName in state.hands[player_id]:
			var card: BaseCard = CardRegistry.get_card(card_id)
			if card.category != GameEnums.CardCategory.COUNTER and card.is_playable_in(manager.current_state) and card.could_play(state, player_id):
				holders.append(player_id)
				break
	return holders


## 종류색 프레임. 손패와 알림 앞면은 같은 재현 가능한 스킨을 쓴다.
func _card_frame_style(category: GameEnums.CardCategory, glow: bool, radius: int = 8) -> StyleBoxFlat:
	return CardSkin.frame(category, glow, radius)


## 크기가 다른 손패와 상세 카드는 텍스트 영역을 각각 배치한다.
func _build_card_body(card_id: StringName, card_size: Vector2, detail_mode: bool = false) -> Control:
	var card: BaseCard = CardRegistry.get_card(card_id)
	var summary: String = card_summary(card_id) if detail_mode else str(CARD_SHORT.get(card_id, ""))
	return CardSkin.body(card, card_size, summary, category_label(card), detail_mode)


## 한 장짜리 전체 카드 (140x196). 손패에서는 아래 절반이 화면 밖에 가려져 이름과 일러스트가 보이고, 호버하면 올라와 전체가 보인다.
func _make_card_view(player_id: int, card_id: StringName) -> PanelContainer:
	var card: BaseCard = CardRegistry.get_card(card_id)
	# 방어 카드는 끌어 쓰지 않는다: 내게 열린 피격 팝업이 이 카드를 받을 때만 밝게 보인다
	var usable: bool = _card_usable_now(player_id, card) or _counter_offered_to(player_id, card_id)
	var view := PanelContainer.new()
	view.custom_minimum_size = HAND_CARD_SIZE
	view.size = HAND_CARD_SIZE
	view.pivot_offset = Vector2(HAND_CARD_SIZE.x / 2.0, HAND_CARD_SIZE.y)
	var idle_style: StyleBoxFlat = _card_frame_style(card.category, false)
	var glow_style: StyleBoxFlat = _card_frame_style(card.category, true)
	view.add_theme_stylebox_override("panel", idle_style)
	view.modulate = Color.WHITE if usable else Color(0.62, 0.62, 0.68)
	view.set_meta("rest_modulate", view.modulate)  # 끌기를 마치면 이 밝기로 되돌린다 (손패를 다시 만들지 않을 때도 흐림이 유지되게)
	# 커서를 대면 뜨던 설명 상자는 없앴다: 카드 앞면이 이름·효과를 이미 보여 준다.
	view.add_child(_build_card_body(card_id, HAND_CARD_SIZE))
	view.gui_input.connect(_on_card_gui_input.bind(player_id, card_id, view))
	view.set_meta("idle_style", idle_style)
	view.mouse_entered.connect(_on_card_enter.bind(view, glow_style))
	view.mouse_exited.connect(_on_card_exit.bind(view, idle_style))
	return view


## 카드가 솟아오르면 카드 모양이 움직여 포인터가 카드 밖이 되어 곧바로 내려갔다 다시 올라가는 떨림이 생긴다.
## 그래서 올라온 카드는 [원래 자리 ~ 올라온 자리] 영역 안에 포인터가 있는 동안 계속 올라가 있고(`_hold_card`), 영역을 벗어나면 내린다.
func _on_card_enter(view: PanelContainer, glow_style: StyleBoxFlat) -> void:
	if _hold_card != null and is_instance_valid(_hold_card) and _hold_card != view:
		_release_hold_card()
	_hold_card = null
	_on_card_hover(view, glow_style, true)


func _on_card_exit(view: PanelContainer, idle_style: StyleBoxFlat) -> void:
	if not is_instance_valid(view):
		return
	if _card_zone(view).has_point(get_global_mouse_position()):
		_hold_card = view
		return
	_on_card_hover(view, idle_style, false)


func _card_zone(view: Control) -> Rect2:
	var home_y: float = float(view.get_meta("home_y", DOCK_CARD_Y))
	var parent: Control = view.get_parent() as Control
	var origin: Vector2 = parent.global_position if parent != null else Vector2.ZERO
	var top: float = minf(HAND_RAISED_Y, home_y)
	return Rect2(origin + Vector2(view.position.x, top), Vector2(view.size.x, home_y + view.size.y - top))


func _release_hold_card() -> void:
	var view: PanelContainer = _hold_card
	_hold_card = null
	if view != null and is_instance_valid(view):
		_on_card_hover(view, view.get_meta("idle_style"), false)


func _on_card_hover(view: PanelContainer, style: StyleBoxFlat, raised: bool) -> void:
	if not is_instance_valid(view):
		return
	view.add_theme_stylebox_override("panel", style)
	view.z_index = 20 if raised else 0
	if view.has_meta("lift"):
		var previous: Tween = view.get_meta("lift")
		if previous != null and previous.is_valid():
			previous.kill()
	var home_y: float = float(view.get_meta("home_y", DOCK_CARD_Y))
	var home_rot: float = float(view.get_meta("home_rot", 0.0))
	var tween: Tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(view, "position:y", HAND_RAISED_Y if raised else home_y, 0.12)
	tween.tween_property(view, "rotation", 0.0 if raised else deg_to_rad(home_rot), 0.12)
	tween.tween_property(view, "scale", Vector2.ONE * (1.08 if raised else 1.0), 0.12)
	view.set_meta("lift", tween)


## 카드를 누르면 드래그/클릭 판정을 시작한다 (실제 처리는 _handle_card_pointer가 한다).
func _on_card_gui_input(event: InputEvent, player_id: int, card_id: StringName, view: Control) -> void:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed or mouse_event.button_index != MOUSE_BUTTON_LEFT:
		return
	_card_press(player_id, card_id, get_viewport().get_mouse_position(), view.global_position, view)


func _card_press(player_id: int, card_id: StringName, pointer: Vector2, home: Vector2, view: Control = null) -> void:
	_drag_press = {"player": player_id, "card": card_id, "origin": pointer, "home": home, "view": view}


## 전역 포인터 입력: 카드 위에서 시작한 누르기를 클릭(확대 토글) 또는 드래그(보드에 던져 발동)로 해석한다. 처리했으면 true.
func _handle_card_pointer(event: InputEvent) -> bool:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and not _drag_press.is_empty():
		_card_move(motion.position)
		return true
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return false
	if button.pressed:
		if _hand_outside_press(button.position):
			_set_hand_open(false)
		# 확대 카드 밖(손패 독 제외)을 누르면 확대가 닫힌다.
		if _zoom_view != null and _zoom_view.visible and _drag_press.is_empty() and not _zoom_view.get_global_rect().has_point(button.position) and not Rect2(_dock.global_position, _dock.size).has_point(button.position):
			_close_zoom()
			if MobileSupport.touch_mode():
				get_viewport().set_input_as_handled();return true
		return false
	if _drag_press.is_empty():
		return false
	_card_release(button.position)
	return true


func _card_move(pointer: Vector2) -> void:
	if MobileSupport.touch_mode():return # Touch cards always require preview -> explicit Use.
	if _drag_press.is_empty():
		return
	if not _drag_active and pointer.distance_to(_drag_press["origin"]) > 10.0:
		_drag_begin()
	if _drag_active:
		_drag_update(pointer)


func _card_release(pointer: Vector2) -> void:
	var press: Dictionary = _drag_press
	_drag_press = {}
	if _drag_active:
		_drag_drop(pointer, press)
	else:
		_toggle_zoom(int(press["player"]), press["card"])


func _drag_begin() -> void:
	var card_id: StringName = _drag_press["card"]
	var player_id: int = int(_drag_press["player"])
	var card: BaseCard = CardRegistry.get_card(card_id)
	_drag_active = true
	Sfx.play(&"card_pick")
	_close_zoom()
	# 손패에 있던 카드 UI(프레임·카테고리 아이콘·요약)를 그대로 집어 들고 간다. 원래 자리의 카드는 흐리게 남는다.
	_drag_ghost = _make_card_view(player_id, card_id)
	_drag_ghost.tooltip_text = ""
	_drag_ghost.z_index = 70
	_drag_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drag_ghost.modulate = Color.WHITE
	add_child(_drag_ghost)
	_drag_ghost.size = HAND_CARD_SIZE
	_drag_ghost.position = _drag_press["origin"] - HAND_CARD_SIZE / 2.0
	_drag_ghost.pivot_offset = HAND_CARD_SIZE / 2.0
	_drag_ghost.scale = Vector2(1.08, 1.08)
	var source: Control = _drag_press.get("view")
	if source != null and is_instance_valid(source):
		source.modulate = Color(1, 1, 1, 0.25)
	var usable: bool = _card_usable_now(player_id, card)
	_drop_label.text = "[여기에 놓아 카드 발동!]" if usable else "[지금은 쓸 수 없는 카드입니다]"
	if card.category == GameEnums.CardCategory.COUNTER:
		_drop_label.text = "[방어 카드는 공격받을 때 팝업에서 발동합니다]"
	if card.needs_tile():
		_drop_label.text = "[보드판에 놓으면 설치할 타일을 고릅니다]" if usable else "[지금은 쓸 수 없는 카드입니다]"
	if CardDuel.is_duel(card.card_id) and usable:
		_drop_label.text = "[상대 프로필이나 말 위에 놓으면 결투 신청! (보드판에 놓으면 가장 앞선 상대)]"
	_drop_zone.visible = true


func _drag_update(pointer: Vector2) -> void:
	if _drag_ghost == null:
		return
	_drag_ghost.position = pointer - HAND_CARD_SIZE / 2.0
	var over_board: bool = _board_rect().has_point(pointer)
	_drop_zone.add_theme_stylebox_override("panel", _style(Color(1.0, 0.83, 0.23, 0.22 if over_board else 0.08), COLOR_GOLD if over_board else Color("b8962e"), 5 if over_board else 3, 24, 0, 0))


func _drag_drop(pointer: Vector2, press: Dictionary) -> void:
	_drag_active = false
	_drop_zone.visible = false
	_clear_highlight()
	_refresh_auto_preview()
	for mark: BoardSkin.Ring in _pick_marks.values():
		mark.visible = false
	var source: Control = press.get("view")
	if source != null and is_instance_valid(source):
		source.modulate = source.get_meta("rest_modulate", Color.WHITE)
	var player_id: int = int(press["player"])
	var card_id: StringName = press["card"]
	var card: BaseCard = CardRegistry.get_card(card_id)
	var reason: String = ""
	var duel_target: int = _duel_target_at(pointer, player_id) if CardDuel.is_duel(card_id) else -1
	if card.category == GameEnums.CardCategory.COUNTER:
		reason = "방어 카드 [%s]는 내가 공격받을 때 뜨는 팝업에서 발동합니다." % card.display_name
	elif not _card_usable_now(player_id, card):
		reason = "지금은 [%s]를 쓸 수 없습니다." % card.display_name
	elif duel_target != -1 and not DuelRules.targets(state, player_id).has(duel_target):
		reason = "%s는 보드 위에 나온 말이 없어 결투할 수 없습니다." % _player_name(duel_target)
	elif not _board_rect().has_point(pointer) and duel_target == -1:
		reason = "카드를 보드판 위에 놓아야 발동합니다." if not CardDuel.is_duel(card_id) else "결투할 상대의 말이나 프로필, 또는 보드판 위에 놓으세요."
	if reason != "":
		_log_line(reason, Color("ff8787"))
		_return_ghost(press["home"])
		return
	# 카드가 보드로 날아가 쾅 내리찍힌다 (타일 지정 카드는 타일을 고른 뒤 그 타일에서도 임팩트가 터진다).
	_duel_drop_target = duel_target
	if card is CardCucumber:
		# Eating replaces the generic card slam; there is no attack/impact effect.
		if is_instance_valid(_drag_ghost):
			_drag_ghost.queue_free()
		_drag_ghost = null
	else:
		_throw_ghost(_board_center() if not card.needs_tile() else pointer)
	# 타일 지정 카드는 보드에 던지면 '어디에 쓸지' 고르는 UI가 열리고, 즉발 카드는 바로 발동한다.
	_on_card_pressed(player_id, card_id)


## 못 쓰는 위치/타이밍에 놓인 카드가 손패 원위치로 스르륵 돌아간다.
func _return_ghost(home: Vector2) -> void:
	if _drag_ghost == null:
		return
	var ghost: PanelContainer = _drag_ghost
	_drag_ghost = null
	var tween: Tween = create_tween()
	tween.tween_property(ghost, "global_position", home, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(ghost.queue_free)


func _free_ghost() -> void:
	if _drag_ghost != null:
		_drag_ghost.queue_free()
		_drag_ghost = null


func _cancel_card_drag() -> void:
	_drag_press = {}
	_drag_active = false
	_free_ghost()
	if _drop_zone != null:
		_drop_zone.visible = false


func _board_rect() -> Rect2:
	var points: PackedVector2Array = BoardSkin.outline(_surface_project)
	var result := Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		result = result.expand(point)
	return Rect2(result.position + _off_center, result.size)


## 화면 좌표 아래의 보드 타일 번호. 없으면 -1.
func _tile_at(pointer: Vector2) -> int:
	for index: int in _tile_views.keys():
		if (_tile_views[index] as BoardSkin.Tile).contains_global(pointer):
			return index
	return -1


func _toggle_zoom(player_id: int, card_id: StringName) -> void:
	var key: String = "%d:%s" % [player_id, card_id]
	if _zoom_view != null and _zoom_view.visible and _zoom_key == key:
		_close_zoom()
		return
	_open_zoom(player_id, card_id)


## 확대 카드(350x490)와 별도 사용 안내 패널. 남의 턴에도 열람할 수 있다.
func _open_zoom(player_id: int, card_id: StringName, view_only: bool = false) -> void:
	_close_zoom()
	var card: BaseCard = CardRegistry.get_card(card_id)
	if MobileSupport.touch_mode():
		_zoom_key="%d:%s" % [player_id,card_id]
		var size_hint:=get_viewport_rect().size
		var confirm:=func() -> void:
			_close_zoom();_on_card_pressed(player_id,card_id)
		_zoom_view=preload("res://scenes/mobile_card_detail.gd").make(card,_build_card_body(card_id,Vector2(238,333),true),card_summary(card_id),_card_timing_text(card),size_hint,_card_usable_now(player_id,card) or _counter_offered_to(player_id,card_id),confirm,_close_zoom)
		add_child(_zoom_view);_priority_modal(_zoom_view);_refresh_controls()
		return
	var card_size: Vector2 = HAND_CARD_SIZE * 2.5
	_zoom_key = "%d:%s" % [player_id, card_id]
	_zoom_view = PanelContainer.new()
	_zoom_view.name = "CardZoom"
	_zoom_view.z_index = 30
	_zoom_view.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_zoom_view.gui_input.connect(func(event: InputEvent) -> void:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_close_zoom())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_view.add_child(box)
	var face := PanelContainer.new()
	face.name = "CardFace"
	face.custom_minimum_size = card_size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_theme_stylebox_override("panel", CardSkin.frame(card.category, false, 20))
	face.add_child(_build_card_body(card_id, card_size, true))
	box.add_child(face)
	var guide := PanelContainer.new()
	guide.name = "CardGuide"
	guide.visible = not view_only  # 기록에서 연 카드는 보기만 한다 (사용 안내 없음)
	guide.custom_minimum_size = Vector2(card_size.x, 0)
	guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide.add_theme_stylebox_override("panel", UiSkin.panel("panel", 12))
	box.add_child(guide)
	var guide_box := VBoxContainer.new()
	guide_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_box.add_theme_constant_override("separation", 4)
	guide.add_child(guide_box)
	var how: String = "보드에 드래그 → 타일 선택" if card.needs_tile() else "보드에 드래그"
	var guide_text: String = _card_timing_text(card)
	if card.category != GameEnums.CardCategory.COUNTER:
		guide_text += "\n" + L10n.tf("방법: %s", [L10n.t(how)])  # 방어 카드는 공격받을 때 팝업으로만 쓴다 (공통이라 적지 않는다)
	var timing := _make_label(guide_text, MobileSupport.text_px(14), UiSkin.INK)
	timing.name = "CardTiming"
	timing.custom_minimum_size = Vector2(card_size.x - 24.0, 0)
	timing.size = Vector2(card_size.x - 24.0, 40)
	timing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	timing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_box.add_child(timing)
	if CardSkin.SELF_RISK.has(card_id):
		# 내 말도 휘말리는 카드: 카드 왼쪽 위의 경고 아이콘과 같은 그림 + 상세 문구
		var caution := HBoxContainer.new()
		caution.name = "CardCaution"
		caution.add_theme_constant_override("separation", 6)
		caution.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var caution_icon := CardSkin.WarningIcon.new()
		caution_icon.custom_minimum_size = Vector2(22, 22)
		caution.add_child(caution_icon)
		var caution_text := _make_label("주의: %s" % CardSkin.SELF_RISK[card_id], MobileSupport.text_px(14), CardSkin.WARNING_RED)
		caution_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caution_text.custom_minimum_size = Vector2(card_size.x - 24.0 - 28.0, 0)
		caution_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		caution.add_child(caution_text)
		guide_box.add_child(caution)
	if HauntCommand.is_haunt(card_id):
		var hint := _make_label(HAUNT_HINT, MobileSupport.text_px(11), Color("7a6a9a"))  # 방해령 삼총사: 작게 곁들이는 힌트
		hint.name = "CardHint"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(card_size.x - 24.0, 0)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		guide_box.add_child(hint)
	var usable: bool = _card_usable_now(player_id, card)
	var status_text: String = "지금 사용 가능" if usable else "지금은 사용 불가"
	if card.category == GameEnums.CardCategory.COUNTER:
		usable = _counter_offered_to(player_id, card.card_id)
		status_text = "지금 방어 가능 (팝업에서 발동)" if usable else "내가 공격받을 때만 사용 가능"
	var status := _make_label(status_text, MobileSupport.text_px(14), Color("416c2b") if usable else Color("747c64"))
	status.name = "CardStatus"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	guide_box.add_child(status)
	add_child(_zoom_view)
	var total: Vector2 = _zoom_view.get_combined_minimum_size()
	_zoom_view.size = total
	var screen: Vector2 = get_viewport_rect().size
	_zoom_view.position = Vector2(maxf(24, (screen.x - total.x) / 2), maxf(24, (screen.y - total.y) / 2))


## 카드 확대 창의 종류 줄 (1.3.1): 쓰는 때는 종류마다 같아(방어 = 공격받을 때, 그 밖 = 굴리기 전) 적지 않고 세부 종류를 보여 준다.
func _card_timing_text(card: BaseCard) -> String:
	match card.category:
		GameEnums.CardCategory.COUNTER:
			return L10n.tf("막는 공격: %s", [L10n.t(Rulebook._counter_kind(card.card_id))])
		GameEnums.CardCategory.INSTANT:
			return L10n.tf("종류: %s", [L10n.t(activate_kind(card.card_id))])
	return L10n.tf("종류: %s", [L10n.t(category_label(card))])


func _close_zoom() -> void:
	if _zoom_view != null:
		_zoom_view.queue_free()
		_zoom_view = null
	_zoom_key = ""


# ---------------------------------------------------------------------------
# 호버 툴팁 (기물 능력 & 세트 시너지): 0.35초 이상 가리키고 있으면 뜨고, 벗어나면 즉시 사라진다
# ---------------------------------------------------------------------------

## 카드를 끄는 동안 보드판 테두리에 뜨는 드롭 존 하이라이트.
func _build_drop_zone() -> void:
	_drop_zone = PanelContainer.new()
	_drop_zone.position = PLATE_POS
	_drop_zone.size = PLATE_SIZE
	_drop_zone.z_index = 20
	_drop_zone.visible = false
	_drop_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_zone.add_theme_stylebox_override("panel", _style(Color(1.0, 0.83, 0.23, 0.08), Color("b8962e"), 3, 24, 0, 0))
	add_child(_drop_zone)
	_drop_label = _make_label("[여기에 놓아 카드 발동!]", 22, COLOR_GOLD)
	_drop_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_drop_label.add_theme_constant_override("outline_size", 6)
	_drop_label.add_theme_color_override("font_outline_color", Color("0d1018"))
	_drop_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_drop_zone.add_child(_drop_label)


func _build_hover_tip() -> void:
	_tip_panel = PanelContainer.new()
	_tip_panel.visible = false
	_tip_panel.z_index = 90
	_tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.add_theme_stylebox_override("panel", _style(Color(0.06, 0.08, 0.13, 0.94), COLOR_GOLD, 2, 10, 12, 10))
	add_child(_tip_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.custom_minimum_size = Vector2(360, 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_panel.add_child(column)
	_tip_title = _make_label("", 22, COLOR_GOLD)
	_tip_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_title.custom_minimum_size = Vector2(360, 0)
	column.add_child(_tip_title)
	_tip_ability = _make_label("", 19, Color("f1f3f5"))
	_tip_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_ability.custom_minimum_size = Vector2(360, 0)
	column.add_child(_tip_ability)
	# 기물 툴팁: 패시브와 필살기 사이 구분선 (다른 툴팁에서는 숨긴다)
	_tip_rule = ColorRect.new()
	_tip_rule.color = Color(COLOR_GOLD.r, COLOR_GOLD.g, COLOR_GOLD.b, 0.45)
	_tip_rule.custom_minimum_size = Vector2(0, 2)
	_tip_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_rule.visible = false
	column.add_child(_tip_rule)
	_tip_skill = _make_label("", 19, Color("ffa94d"))
	_tip_skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_skill.custom_minimum_size = Vector2(360, 0)
	column.add_child(_tip_skill)


## 기물 툴팁 내용: 이름 / 상시 능력 / 1회용 필살기 (세트 설명은 없다).
func _fill_pawn_tip(pawn_id: int) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if pawn == null:
		return
	var status: String = ""
	if pawn.is_finished:
		status = "  (완주)"
	elif pawn.restrained_turns > 0 or pawn.blocked_this_turn:
		status = "  (구속)"
	elif pawn.is_imprisoned:
		status = "  (감옥)"
	if pawn.is_promoted_shogi():
		status += "  ★나리 승급(+1칸)"
	if pawn.revenge_boost and not pawn.has_left_start:
		status += "\n리벤지 부스터 활성화: 이번 출격 시 이동 거리 +%d칸!" % _revenge_steps(pawn)
	if pawn.ward:
		status += "  보호막 있음"
	elif pawn.sub_type() == GameEnums.PawnSubType.BADUK_WHITE:
		status += "  방어막 있음" if pawn.shield else "  (방어막 깨짐)"
	if pawn.embers > 0:
		status += "\n" + L10n.tf("불씨 %d개: 다음 이동 +%d칸", [pawn.embers, pawn.embers * CampingPawns.EMBER_STEPS])
	if pawn.acorn:
		status += "\n" + L10n.tf("도토리 저장: 다음 굴림 +%d칸", [CampingPawns.ACORN_STEPS])
	if StationeryPawns.penalty_of(pawn) > 0:
		status += "\n" + L10n.tf("견제: 다음 이동 -%d칸 (최소 1칸)", [StationeryPawns.penalty_of(pawn)])
	_tip_title.text = "%s  - P%d%s" % [PawnCatalog.full_name(pawn.kind, pawn.unit_no), pawn.owner_id, status]
	# 판정 도구 카드처럼 구분선 위에 패시브(둘이면 줄 나눔), 아래에 필살기. [패시브]·[필살기] 머리말은 쓰지 않는다.
	var passive: String = PawnCatalog.passive_lines(pawn.kind, pawn.unit_no)
	_tip_ability.visible = passive != ""
	_tip_ability.text = passive
	var skill: StringName = PawnCatalog.skill_of(pawn.sub_type())
	_tip_skill.visible = skill != &""
	_tip_rule.visible = _tip_ability.visible and _tip_skill.visible
	if skill != &"":
		var locked: String = "  (승급 후)" if PawnCatalog.PROMOTED_SKILLS.has(skill) and not pawn.promoted else ""
		_tip_skill.text = "%s%s%s\n%s" % [PawnCatalog.skill_name(skill), "  (사용됨)" if pawn.skill_used else "", locked, PawnCatalog.skill_text(skill)]


## 프로필 [증강] 요약: 지금까지 고른 증강 / 말 4개의 기물과 패시브 / 장착한 판정 도구.
func _fill_profile_tip(player_id: int) -> void:
	if state == null or manager == null:
		return
	var owned: Array = manager.augments.get(player_id, [])
	_tip_title.text = "%s · 보유 증강 %d개" % [_player_name(player_id), owned.size()]
	var counts: Dictionary = {}
	var order: Array[StringName] = []
	for id: Variant in owned:
		if not counts.has(id):
			order.append(StringName(str(id)))
		counts[id] = int(counts.get(id, 0)) + 1
	var lines: PackedStringArray = []
	for id: StringName in order:
		var definition: AugmentDef = AugmentRegistry.get_def(id)
		if definition == null:
			continue
		var name_text: String = definition.title if definition.title != "" else definition.display_name
		lines.append(name_text if int(counts[id]) <= 1 else "%s ×%d" % [name_text, int(counts[id])])
	_tip_ability.text = "\n".join(lines) if not lines.is_empty() else "아직 고른 증강이 없어요"
	var info: PackedStringArray = []
	for pawn: PlayerPawn in state.pawns_of(player_id):
		info.append(("%d번 말: %s  (완주)" if pawn.is_finished else "%d번 말: %s") % [pawn.slot, PawnCatalog.full_name(pawn.kind, pawn.unit_no)])
		if pawn.kind != GameEnums.PawnKind.BASIC:
			var passive: String = PawnCatalog.passive_lines(pawn.kind, pawn.unit_no)
			if passive != "":
				info.append(passive)
	var tool: BaseJudgmentTool = state.tools.get(player_id)
	if tool != null:
		info.append("판정 도구: %s" % tool.display_name)
		var span: Array[int] = AugmentDef.tool_step_range(tool.tool_id)
		if span.size() == 2:
			info.append("최소 %d칸 ~ 최대 %d칸" % [span[0], span[1]])
	_tip_skill.visible = true
	_tip_skill.text = "\n".join(info)


## 법전 슬롯 툴팁: 특수 승리 조건과 모두의 실시간 진행도 ("P2  3/6 처치  [위험!]").
func _fill_law_tip(slot: int) -> void:
	if state == null or slot >= state.rulebook.active_laws_queue.size():
		_tip_title.text = "빈 법전 슬롯"
		_tip_ability.text = "특수 승리 교칙이 제정되면 여기에 올라옵니다 (3라운드부터 드래프트)"
		_tip_skill.visible = false
		return
	var law: LawResource = state.rulebook.active_laws_queue[slot]
	_tip_title.text = "★ [특수 승리] %s" % law.law_name
	var hold_rule: String = "조건 달성 후 다음 내 차례가 끝날 때까지 유지하면 특수 승리! (이 교칙은 법전에서 사라집니다)" if law.law_id == SpecialVictory.SIEGE_LAW else "내 차례가 끝날 때 조건을 달성해 있으면 특수 승리! (이 교칙은 법전에서 사라집니다)"
	_tip_ability.text = "조건: %s\n%s" % [law.description, hold_rule]
	_tip_skill.visible = law is VictoryLaw
	if law is VictoryLaw:
		_tip_skill.text = law_progress_text(state, law as VictoryLaw, _player_name)


## 진행도 줄들 (툴팁·테스트 공용).
static func law_progress_text(game: GameState, law: VictoryLaw, name_of: Callable) -> String:
	var lines: Array[String] = []
	for row: Dictionary in SpecialVictory.progress_rows(game, law):
		var player_id: int = int(row["player"])
		var line: String = "%s  %d/%d %s" % [name_of.call(player_id), int(row["value"]), int(row["goal"]), law.unit()]
		if bool(row["done"]):
			line += "  (%d위 졸업)" % (game.rankings.find(player_id) + 1)
		elif bool(row["danger"]):
			line += "  [위험!]"
		lines.append(line)
	return "\n".join(lines)


func _bind_tip(control: Control, provider: Callable) -> void:
	control.mouse_entered.connect(_tip_begin.bind(control, provider))
	control.mouse_exited.connect(_tip_end.bind(control))


## 설명 출처 비교: 출처는 보드 칸·말 문자열("tile:5")이거나 버튼(Control)이라, 종류가 다르면 ==가 스크립트 오류를 낸다
## (고정한 보드 설명이 떠 있을 때 프로필 버튼을 누르면 설명이 안 열렸다).
static func _same_tip_source(a: Variant, b: Variant) -> bool:
	return typeof(a) == typeof(b) and a == b


func _tip_begin(source: Variant, provider: Callable) -> void:
	_tip_pinned = false
	_tip_source = source
	_tip_provider = provider
	_tip_clock = 0.0
	_tip_panel.visible = false


func _tip_end(source: Variant = null) -> void:
	if source != null and not _same_tip_source(_tip_source, source):
		return
	_tip_source = null
	_tip_pinned = false
	_tip_clock = 0.0
	if _tip_panel != null:
		_tip_panel.visible = false


## 기물 설명 열기/닫기: 열려 있는 같은 기물을 다시 누르면 닫고, 아니면 누른 자리 옆에 바로 연다.
func _tip_toggle(source: Variant, provider: Callable) -> void:
	if _tip_pinned and _same_tip_source(_tip_source, source):
		_tip_end()
		return
	_tip_source = source
	_tip_provider = provider
	_tip_pinned = true
	_tip_anchor = get_viewport().get_mouse_position()
	_tip_clock = TIP_DELAY
	_tip_panel.visible = false
	_update_tip(0.0)


## 클릭 한 번이 고정된 기물 설명을 닫아야 하는가: 그 설명을 연 칸(프로필·독)이 아닌 곳을 눌렀다.
## 보드 위 말 설명은 _on_board_tip_click이, 그 칸 자신의 클릭은 _tip_toggle이 처리한다.
func _tip_click_elsewhere(pointer: Vector2) -> bool:
	if not _tip_pinned or _tip_source == null:
		return false
	if _tip_source is Control:
		return not (_tip_source as Control).get_global_rect().has_point(pointer)
	return false


## 보드를 덮는 창(증강 선택·결과·선택 창)이 떠 있는가: 그 동안 보드 위 칸·말·NPC 설명은 띄우지 않는다.
func _board_tips_covered() -> bool:
	return (_draft_overlay != null and is_instance_valid(_draft_overlay) and _draft_overlay.visible) or _result_overlay != null or _choice_overlay != null


func _update_tip(delta: float) -> void:
	if _tip_source == null or _tip_panel == null:
		return
	if _tip_source is Object and not is_instance_valid(_tip_source):
		_tip_end()
		return
	# 보드 위 설명(source "tile:"/"board:"/"npc:")을 읽는 중에 증강 선택 창 등이 덮으면 닫는다.
	# 설명 패널(z 90)이 창 위에 남아 계속 보이던 문제 (제보: 함정 설명을 읽다 증강 선택 시간이 되자 설명이 안 사라짐).
	# 프로필·[내 증강] 같은 버튼 설명(source가 Control)은 창이 떠 있어도 볼 수 있게 그대로 둔다.
	if _tip_source is String and _board_tips_covered():
		_tip_end()
		return
	_tip_clock += delta
	if _tip_clock < TIP_DELAY:
		return
	if not _tip_panel.visible:
		_tip_ability.visible = true  # 기물 툴팁만 패시브 칸을 숨기고 구분선을 켠다
		_tip_rule.visible = false
		_tip_provider.call()
		_tip_panel.visible = true
		_tip_panel.reset_size()
	var pointer: Vector2 = _tip_anchor if _tip_pinned else get_viewport().get_mouse_position()
	var spot: Vector2 = pointer + Vector2(16, 18)
	var limit: Vector2 = Vector2(1366, 768) - _tip_panel.size - Vector2(4, 4)
	if spot.x > limit.x:
		spot.x = pointer.x - _tip_panel.size.x - 12.0
	_tip_panel.position = Vector2(clampf(spot.x, 4.0, limit.x), clampf(spot.y, 4.0, limit.y))


func _announce_gate_text_for_tests() -> String:
	return NPC_ANNOUNCE_BODY


## 중립 NPC 설명 툴팁: 어느 방향으로 얼마나 가는지, 마주치면 어떻게 되는지.
func _fill_npc_tip(npc_id: int) -> void:
	var npc: NeutralNPC = state.get_npc(npc_id) if state != null else null
	if npc == null:
		return
	if npc.is_beam():
		_tip_title.text="롤링 양성자빔 · 남은 %d라운드"%npc.rounds_left
		_tip_ability.text="라운드 끝마다 무작위 방향 3~5칸 · 내 말 포함 말과 설치물 소각"
		_tip_skill.visible=true;_tip_skill.text="3회 이동 후 소멸 · 소환: P%d"%npc.owner_id
		return
	var robber: bool = npc.behavior != GameEnums.NpcBehavior.PATROL_REVERSE
	_tip_title.text = "사료스탕스  ▶ 정방향 전진" if robber else "와구와구 유령  ◀ 역방향 전진"
	_tip_ability.text = NPC_TIP_ROBBER if robber else NPC_TIP_GHOST
	_tip_skill.visible = npc.owner_id >= 1
	_tip_skill.text = "소환: P%d · 라운드가 끝나면 움직이고 사라짐" % npc.owner_id


## 보드 클릭: 아무 말(상대 말·중립 기물 포함)을 누르면 그 설명을 열고, 같은 말을 다시 누르면 닫는다. 빈 곳을 누르면 열린 설명을 닫는다.
func _on_board_tip_click(pointer: Vector2) -> void:
	if _tile_pick_active or _snipe_pick:
		return
	var target: Array = _board_tip_target(pointer)
	if target.is_empty():
		if _tip_pinned and (_tip_source is String or _tip_click_elsewhere(pointer)):
			_tip_end()
		return
	_tip_toggle(target[0], target[1])


## 설치물(함정·코너 함정·호텔·지뢰)이 있는 칸 중 화면 좌표 아래의 칸. 없으면 -1.
func _attachment_tile_at(pointer: Vector2) -> int:
	if state == null or _pawn_layer == null:
		return -1
	var best: int = -1
	var best_distance: float = 24.0
	for index: int in BoardSpec.tile_count:
		if state.board.get_tile(index).attachments.is_empty():
			continue
		var distance: float = (_tile_center(index) + _pawn_layer.position).distance_to(pointer)
		if distance < best_distance:
			best_distance = distance
			best = index
	return best


## 커서가 설치물 칸 위에 오면 설명을 바로 띄우고, 벗어나면 닫는다 (눌러서 고정한 설명은 건드리지 않는다).
func _hover_attachment_tip(pointer: Vector2) -> void:
	if _tip_pinned or _tip_panel == null:
		return
	if _board_tips_covered():
		return  # 보드를 가린 창 너머의 칸은 설명하지 않는다 (이미 떠 있던 설명은 _update_tip이 닫는다)
	var tile: int = _attachment_tile_at(pointer)
	var key: String = "tile:%d" % tile
	if tile != -1:
		if not _same_tip_source(_tip_source, key):
			_tip_begin(key, _fill_attachment_tip.bind(tile))
			_tip_clock = TIP_DELAY  # 기다리지 않고 바로
	elif _tip_source is String and String(_tip_source).begins_with("tile:"):
		_tip_end(_tip_source)


## 설치물 한 개의 설명 [제목, 효과, 유지]. 정체를 모르는 뒷면 함정은 이름·효과를 숨긴다.
func _attachment_tip_lines(attachment: TileAttachment) -> Array[String]:
	var id: String = attachment.attachment_id
	var kind: String = "호텔" if id == "HOTEL" else ("코너 함정" if id.begins_with("TRP_C") else "함정")
	if _structure_kind(attachment) == &"mine":
		kind = "지뢰"
	elif _structure_kind(attachment) == &"cucumber":
		kind = "설치물"
	elif _structure_kind(attachment) == &"syrup" or _structure_kind(attachment) == &"tack":
		kind = "함정"
	if _mimic_disguised(attachment):
		var box_lines: Array[String] = ["[보급 상자]", "멈추면 무언가 들어 있을 것 같다…"]
		return box_lines
	var known: bool = id == "HOTEL" or _trap_known(attachment)
	var title: String = "[%s] %s  (설치: %s)" % [kind, _attachment_name(id), _player_name(attachment.owner_id)] if known else "[? 수상한 함정]  (설치: %s)" % _player_name(attachment.owner_id)
	var effect: String = "직접 밟거나 해체하기 전까지 정체를 알 수 없습니다!"
	if id == "HOTEL":
		effect = "다른 플레이어가 멈추면 통행료"
	elif id == "TRP_CUKE" and known:
		effect = "적이 이 칸에 멈추면 오이 카드 1장을 받고 오이는 사라집니다"
	elif id == "TRP_SYRUP" or id == "TRP_TACK":
		effect = "적이 지나가거나 멈추면 이 칸에서 강제로 멈춥니다 (1회)"
	elif known:
		effect = card_summary(StringName(id))
	var keep: String = "남은 유지: %d턴" % attachment.duration_turns if attachment.duration_turns > 0 else "유지: 발동할 때까지"
	return [title, effect, keep] as Array[String]


## 설치물 칸 툴팁: 그 칸의 설치물마다 [이름] (설치자) / 효과 요약 / 남은 유지 턴.
func _fill_attachment_tip(tile: int) -> void:
	if state == null:
		return
	var titles: PackedStringArray = []
	var bodies: PackedStringArray = []
	var keeps: PackedStringArray = []
	for attachment: TileAttachment in state.board.get_tile(tile).attachments:
		var lines: Array[String] = _attachment_tip_lines(attachment)
		titles.append(lines[0])
		bodies.append(lines[1])
		if lines.size() > 2:  # 보급 상자로 위장한 미믹은 [이름, 설명] 두 줄뿐이다
			keeps.append(lines[2])
	_tip_title.text = "\n".join(titles)
	_tip_ability.text = "\n".join(bodies)
	_tip_skill.visible = not keeps.is_empty()
	_tip_skill.text = "\n".join(keeps)


## 화면 좌표 아래의 말·중립 기물·설치물: [설명 키, 내용 채우기]. 없으면 빈 배열.
func _board_tip_target(pointer: Vector2) -> Array:
	for npc: NeutralNPC in state.npcs:
		var npc_view: Node2D = _npc_views.get(npc.entity_id)
		if npc_view != null and (npc_view.position + _pawn_layer.position + Vector2(0, -14)).distance_to(pointer) < 26.0:
			return ["npc:%d" % npc.entity_id, _fill_npc_tip.bind(npc.entity_id)]
	var found: int = -1
	var best: float = 50.0
	for pawn: PlayerPawn in state.pawns:
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view == null or not view.visible:
			continue
		var distance: float = (view.position + _pawn_layer.position + Vector2(0,-12)).distance_to(pointer)
		if PawnToken.HIT_BOX.has_point((view.get_node("Bounce") as Node2D).to_local(pointer)) and distance < best:
			best = distance
			found = pawn.entity_id
	if found == -1:
		var tile: int = _attachment_tile_at(pointer)
		return ["tile:%d" % tile, _fill_attachment_tip.bind(tile)] if tile != -1 else []  # 말이 없는 설치물 칸 (모바일은 탭)
	return ["board:%d" % found, _fill_pawn_tip.bind(found)]


## 기물 설명 텍스트(테스트·로그용): 이름 / 고유 능력 / 필살기.
func _pawn_info_text(pawn_id: int) -> String:
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if pawn == null:
		return ""
	var lines: Array[String] = [PawnCatalog.full_name(pawn.kind, pawn.unit_no), "패시브: %s" % PawnCatalog.ability_text(pawn.kind, pawn.unit_no)]
	if pawn.is_promoted_shogi():
		lines.append("나리(成り) 승급 상태: %s - +2칸" % pawn.display_label())
	var skill: StringName = PawnCatalog.skill_of(pawn.sub_type())
	if skill != &"":
		lines.append("[1회] %s: %s%s" % [PawnCatalog.skill_name(skill), PawnCatalog.skill_text(skill), " (사용됨)" if pawn.skill_used else ""])
	return "\n".join(lines)


# ---------------------------------------------------------------------------
# 우측 하단 대형 기물 선택 독
# ---------------------------------------------------------------------------

func _build_pawn_dock() -> void:
	_pawn_bar = Panel.new()
	_pawn_bar.position = Vector2(518, 606)  # 2026-11 배치 개편: 내 프로필을 없애고 기물 조작을 중앙 하단으로
	_pawn_bar.size = Vector2(330, 156)
	_pawn_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pawn_bar.add_theme_stylebox_override("panel", _style(Color("fbf4df"), Color("a88660"), 3, 14, 8, 0))  # HUD-01 (2026-12): 크림 나무 쟁반
	add_child(_pawn_bar)
	_dock_agitation_mark = AGITATION_MARK.new()
	_dock_agitation_mark.position = Vector2(_pawn_bar.size.x - 12.0, -5.0)
	_dock_agitation_mark.hide()
	_pawn_bar.add_child(_dock_agitation_mark)  # z_index 없이: 보여 줄 때 맨 뒤 자식으로 옮겨 칸들 위에 그린다 (증강 선택 창을 뚫지 않게)
	var step: float = SLOT_SIZE.x + 5.0
	for slot: int in GameEnums.PAWNS_PER_PLAYER:
		var skill_button: Button = _make_button("필살기\n발동!", _on_skill_pressed.bind(slot), 15, Color("c77d0a"), 8)
		skill_button.position = Vector2(6 + slot * step, SKILL_BUTTON_Y)
		skill_button.size = Vector2(SLOT_SIZE.x, 38)
		skill_button.custom_minimum_size = Vector2(SLOT_SIZE.x, 38)
		skill_button.focus_mode = Control.FOCUS_NONE
		skill_button.add_theme_color_override("font_color", Color("fff9db"))
		skill_button.add_theme_color_override("font_hover_color", Color.WHITE)
		skill_button.add_theme_color_override("font_outline_color", Color("5c3a00"))
		skill_button.add_theme_constant_override("outline_size", 4)
		skill_button.visible = false
		skill_button.mouse_entered.connect(_on_pawn_slot_hover.bind(slot))
		skill_button.mouse_exited.connect(_on_pawn_slot_unhover.bind(skill_button))
		_pawn_bar.add_child(skill_button)
		_dock_skill_buttons.append(skill_button)
		var button := Button.new()
		button.position = Vector2(6 + slot * step, SLOT_BASE_Y)
		button.size = SLOT_SIZE
		button.custom_minimum_size = SLOT_SIZE
		button.focus_mode = Control.FOCUS_NONE
		var letter := _make_label("", 28, Color("f8f9fa"))
		letter.position = Vector2(0, 14)
		letter.size = Vector2(SLOT_SIZE.x, 36)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(letter)
		var place := _make_label("", 14, Color("ffe8a3"))
		place.name = "Place"
		place.position = Vector2(0, 56)
		place.size = Vector2(SLOT_SIZE.x, 22)
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(place)
		var result := _make_label("", 16, Color("8ce99a"))  # 말 고르기 단계의 결과 예고(처치!·완주! 등)
		result.add_theme_color_override("font_outline_color", Color.BLACK)
		result.add_theme_constant_override("outline_size", 5)
		result.position = Vector2(0, 6)  # 칸 위쪽에서 글자 윗부분이 잘리지 않게 조금 내린다
		result.size = Vector2(SLOT_SIZE.x, 22)
		result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		result.mouse_filter = Control.MOUSE_FILTER_IGNORE
		result.visible = false  # 기물 그림 위에 보이게: z_index 대신 칸을 그릴 때 맨 위로 옮긴다 (증강 선택 창을 뚫지 않게)
		button.add_child(result)
		var number := _make_label(str(slot + 1), 12, Color("adb5bd"))
		number.position = Vector2(6, 2)
		number.visible = false
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(number)
		var badge := _make_label("", 13, Color("0d1018"))
		badge.position = Vector2(SLOT_SIZE.x - 30, 2)
		badge.size = Vector2(26, 18)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_stylebox_override("normal", _style(COLOR_GOLD, Color("fff3bf"), 1, 8, 0, 1))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		button.add_child(badge)
		button.mouse_entered.connect(_on_pawn_slot_hover.bind(slot))
		button.mouse_exited.connect(_on_pawn_slot_unhover.bind(button))
		button.pressed.connect(_on_pawn_slot_pressed.bind(slot))
		_pawn_bar.add_child(button)
		_pawn_buttons.append(button)
		_pawn_slot_parts.append({"letter": letter, "place": place, "badge": badge, "result": result})
	_select_title = _make_label("", 16, Color("ffe066"))
	_select_title.name = "SelectTitle"
	_select_title.position = Vector2(-10, -34)
	_select_title.size = Vector2(_pawn_bar.size.x + 20.0, 28)
	_select_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_select_title.add_theme_color_override("font_outline_color", Color("5c4300"))
	_select_title.add_theme_constant_override("outline_size", 5)
	_select_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_select_title.add_theme_stylebox_override("normal", _style(Color(0.05, 0.07, 0.12, 0.92), COLOR_GOLD, 2, 10, 8, 2))  # 보드 가장자리 위에서도 읽히게 어두운 띠
	_select_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_select_title.visible = false
	_pawn_bar.add_child(_select_title)


## 내 프로필 위의 [감정 표현] 버튼: 누르면 이모트 판(EmoteCatalog 8종)이 펼쳐지고, 고르면 내 아바타 옆에 말풍선이 튀어나오며 아바타 표정이 바뀐다.
## 온라인이면 상대 화면의 내 프로필에도 같은 말풍선이 뜬다 (클래시 로얄식 이모트).
const EMOTE_COOLDOWN_MSEC: int = 1200

var _emote_button: Button = null
var _emote_picker: PanelContainer = null
var _emote_bubbles: Dictionary = {}


func _build_emote_row() -> void:
	_emote_row = HBoxContainer.new()
	_emote_row.name = "EmoteRow"
	_emote_row.position = Vector2(1030, 538) if MobileSupport.touch_mode() else Vector2(1030, 554)  # 터치 버튼(48px)이 아래 프로필에 닿지 않게 16px 위로
	_emote_row.size = Vector2(320, MobileSupport.TOUCH_BUTTON_HEIGHT if MobileSupport.touch_mode() else 32.0)
	_emote_row.alignment = BoxContainer.ALIGNMENT_END
	add_child(_emote_row)
	_emote_button = _make_button(tr_ui("btn.emote"), _toggle_emote_picker, 14, Color("f08c00"), 14)
	_emote_button.name = "EmoteButton"
	_emote_button.custom_minimum_size = Vector2(150, MobileSupport.TOUCH_BUTTON_HEIGHT) if MobileSupport.touch_mode() else Vector2(124, 32)
	if MobileSupport.touch_mode():
		_emote_button.add_theme_font_size_override("font_size", 17)
		MobileSupport.touch_button(_emote_button)
	_emote_button.focus_mode = Control.FOCUS_NONE
	_emote_button.tooltip_text = "말풍선으로 감정 표현 (상대에게도 보입니다)"
	_emote_row.add_child(_emote_button)
	_emote_picker = PanelContainer.new()
	_emote_picker.name = "EmotePicker"
	_emote_picker.visible = false
	_emote_picker.z_index = 65
	_emote_picker.add_theme_stylebox_override("panel", _style(Color(0.07, 0.09, 0.15, 0.96), Color("ffd43b"), 3, 16, 12, 10))
	add_child(_emote_picker)
	var grid := GridContainer.new()
	grid.columns = EmoteCatalog.count()
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_emote_picker.add_child(grid)
	for emote_id: int in EmoteCatalog.count():
		var entry: Dictionary = EmoteCatalog.entry(emote_id)
		var button: Button = _make_button("", _on_emote_pressed.bind(emote_id), 13, entry["color"], 12)
		button.name = "Emote%d" % emote_id
		button.accessibility_name = str(entry["label"])
		button.custom_minimum_size = Vector2(96, 82)
		button.focus_mode = Control.FOCUS_NONE
		var face := EmoteFace.new(entry["face"], 40.0)
		button.add_child(face)
		grid.add_child(button)
		face.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)


## 감정 표현은 내 자리를 직접 조작하는 판(AI 대전·온라인)에서만 쓴다. 4인 수동 조작은 기물 독이 같은 자리를 쓴다.
func _refresh_emote_row() -> void:
	if _emote_row != null and manager != null:
		# 상세 족보를 펼친 동안에는 카드가 같은 자리를 쓰므로 잠시 숨기고, 접으면 바로 돌아온다 (HANDOFF-098)
		_emote_row.visible = (ai_mode or net != null) and not manager.is_game_over and _player_ids.has(local_player_id) and not _tool_rules.visible
		if not _emote_row.visible:
			_close_emote_picker()


func _toggle_emote_picker() -> void:
	if _emote_picker == null:
		return
	if _emote_picker.visible:
		_close_emote_picker()
		return
	Sfx.play(&"ui_click")
	_emote_picker.visible = true
	_emote_picker.reset_size()
	var anchor: Rect2 = _emote_button.get_global_rect()
	var at: Vector2 = get_global_transform().affine_inverse() * Vector2(anchor.end.x - _emote_picker.size.x, anchor.position.y - _emote_picker.size.y - 8.0)
	_emote_picker.position = Vector2(clampf(at.x, 8.0, size.x - _emote_picker.size.x - 8.0), maxf(at.y, 8.0))
	_emote_picker.pivot_offset = Vector2(_emote_picker.size.x, _emote_picker.size.y)
	_emote_picker.scale = Vector2(0.6, 0.6)
	_emote_picker.create_tween().tween_property(_emote_picker, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _close_emote_picker() -> void:
	if _emote_picker != null:
		_emote_picker.visible = false


## 이모트 판 밖을 누르면 닫는다.
func _emote_picker_input(event: InputEvent) -> void:
	if _emote_picker == null or not _emote_picker.visible:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if not _emote_picker.get_global_rect().has_point(click.position) and not _emote_button.get_global_rect().has_point(click.position):
		_close_emote_picker()


func _on_emote_pressed(emote_id: int) -> void:
	_close_emote_picker()
	var now: int = Time.get_ticks_msec()
	if now < _emote_ready_msec or manager.is_game_over or not EmoteCatalog.is_valid(emote_id):
		return
	_emote_ready_msec = now + EMOTE_COOLDOWN_MSEC
	_show_emote(local_player_id, emote_id)
	if net != null:
		net.send_emote(emote_id)


func _on_net_emote(seat: int, emote_id: int) -> void:
	if not _player_ids.has(seat) or seat == local_player_id or not EmoteCatalog.is_valid(emote_id):
		return
	_show_emote(seat, emote_id)


## 이모트 재생: 아바타 표정 + 프로필 옆 말풍선. 같은 사람의 앞 말풍선은 바로 치운다.
func _show_emote(player_id: int, emote_id: int) -> void:
	if not _profiles.has(player_id):
		return
	var entry: Dictionary = EmoteCatalog.entry(emote_id)
	_avatar_react(player_id, int(entry["emotion"]) as AvatarSlot.Emotion, 2.4)
	Sfx.play(&"emote_pop")
	var previous: Variant = _emote_bubbles.get(player_id)
	if previous != null and is_instance_valid(previous):
		(previous as Node).queue_free()
	var avatar: Control = _profiles[player_id]["avatar"]
	var to_local: Transform2D = get_global_transform().affine_inverse()
	var rect: Rect2 = to_local * avatar.get_global_rect()
	var view: Rect2 = to_local * get_viewport().get_visible_rect()
	var above: bool = rect.get_center().y > _board_center().y  # 보드 중심보다 아래 프로필은 위로, 위 프로필은 아래로 말풍선을 띄운다
	var bubble := EmoteBubble.new()
	bubble.setup(emote_id, above)
	add_child(bubble)
	var tip := Vector2(rect.get_center().x, rect.position.y - 2.0 if above else rect.end.y + 2.0)
	var x: float = clampf(tip.x - bubble.size.x * 0.3, view.position.x + 8.0, view.end.x - bubble.size.x - 8.0)
	bubble.tail_x = clampf(tip.x - x, 22.0, bubble.size.x - 22.0)
	bubble.position = Vector2(x, tip.y - bubble.size.y if above else tip.y)
	bubble.queue_redraw()
	_emote_bubbles[player_id] = bubble
	bubble.play()


## 기물 독이 보여 주는 주인: AI 모드는 항상 로컬 플레이어, 4P 수동 모드는 현재 턴 플레이어.
func _dock_owner() -> int:
	return local_player_id if ai_mode else manager.current_player_id()


## 필살기 버튼 상태별 모습 (1.01 시인성). READY는 _update_skill_pulse가 두근거리게 한다.
func _skin_skill_button(button: Button, mode: int) -> void:
	if int(button.get_meta("skill_mode", -1)) == mode:
		return
	button.set_meta("skill_mode", mode)
	var bg: Color
	var border: Color
	var text: Color
	var outline: Color
	match mode:
		SKILL_BUTTON_READY:
			bg = Color("ffb703")
			border = Color("fff3bf")
			text = Color("3b1d00")
			outline = Color("fff3bf")
		SKILL_BUTTON_WAIT:
			bg = Color("2b2f45")
			border = Color("c99a2e")
			text = Color("ffd66b")
			outline = Color("1a1405")
		_:
			bg = Color("3a3d47")
			border = Color("595d6b")
			text = Color("9aa0ad")
			outline = Color("1d1f26")
	var box: StyleBoxFlat = _style(bg, border, 2, 8, 0, 2)
	if mode == SKILL_BUTTON_READY:
		box.shadow_color = Color(1.0, 0.8, 0.2, 0.75)
		box.shadow_size = 7
		box.shadow_offset = Vector2.ZERO
	var hover: StyleBoxFlat = box.duplicate()
	hover.bg_color = bg.lightened(0.15)
	for style_name: String in ["normal", "pressed", "disabled", "focus"]:
		button.add_theme_stylebox_override(style_name, box)
	button.add_theme_stylebox_override("hover", hover)
	for color_name: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		button.add_theme_color_override(color_name, text)
	button.add_theme_color_override("font_outline_color", outline)
	button.add_theme_constant_override("outline_size", 3 if mode == SKILL_BUTTON_READY else 2)
	if mode != SKILL_BUTTON_READY:
		button.scale = Vector2.ONE
		button.self_modulate = Color.WHITE


## 쓸 수 있는 필살기 버튼을 두근거리게 한다 (크기·밝기). 보이는 버튼만.
func _update_skill_pulse() -> void:
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 1000.0 * TAU * 1.2)
	if _hand_stack != null and _hand_stack.visible:
		for slot: Node in _hand_stack.get_children():
			var glow: Control = slot.get_node_or_null("UsableGlow") as Control
			if glow != null:
				glow.modulate.a = 0.55 + 0.45 * pulse
	for button: Button in active_skill_buttons():
		if not button.is_visible_in_tree() or int(button.get_meta("skill_mode", -1)) != SKILL_BUTTON_READY:
			continue
		button.pivot_offset = button.size * 0.5
		button.scale = Vector2.ONE * (1.0 + 0.07 * pulse)
		button.self_modulate = Color(1.0 + 0.25 * pulse, 1.0 + 0.2 * pulse, 1.0 + 0.05 * pulse)


## 지금 모드에서 실제로 쓰는 필살기 버튼들 (슬롯 순서): AI·온라인은 내 프로필 카드, 수동 4인은 기물 독.
func active_skill_buttons() -> Array[Button]:
	return _dock_skill_buttons  # 내 프로필(큰 카드)을 없애 필살기 버튼은 모든 모드에서 기물 독이 맡는다


## 말 칸·필살기 버튼에 커서를 대면 그 말의 경로만 미리 보여 준다 (설명은 말 칸을 눌러야 열린다).
## 말 고르기 단계에서는 그 말이 보드 위에서 깜빡이고 나머지 칸은 흐려진다.
func _on_pawn_slot_hover(slot: int) -> void:
	var pawn_id: int = _dock_owner() * 10 + slot + 1
	_preview_pawn(pawn_id)
	if _select_active and not _pawn_buttons[slot].disabled:
		_select_hover_slot = slot
		_start_pawn_flash(pawn_id)
		_fade_select_dock(true)


func _on_pawn_slot_unhover(_button: Button) -> void:
	_clear_highlight()
	if _select_active:
		if _select_hover_slot != -1:
			_select_hover_slot = -1
			_stop_pawn_flash()
		_fade_select_dock(false)
		_refresh_auto_preview()


## UX-13: 움직일 수 있는 말이 하나뿐이면 커서를 대지 않아도 그 말이 깜빡이고 경로·도착 칩이 미리 뜬다 (한 번만 누르면 전진).
var _auto_preview_pawn: int = -1


func _refresh_auto_preview() -> void:
	if not _select_active:
		if _auto_preview_pawn != -1:
			_clear_highlight()
		return
	if _select_hover_slot != -1:
		return
	var picks: Array[PlayerPawn] = state.selectable_pawns(manager.current_player_id(), _queued_dice())
	if picks.size() != 1 or _auto_preview_pawn == picks[0].entity_id:
		return
	_preview_pawn(picks[0].entity_id)
	_start_pawn_flash(picks[0].entity_id)
	_auto_preview_pawn = picks[0].entity_id


## 호버 중에는 나머지 말 칸을 흐리게 해서 보드 위 경로 표시가 잘 보이게 한다.
func _fade_select_dock(hovering: bool) -> void:
	for index: int in _pawn_buttons.size():
		var button: Button = _pawn_buttons[index]
		if button.disabled:
			continue
		button.modulate = Color(1, 1, 1, 0.5) if hovering and index != _select_hover_slot else Color.WHITE


## 기물 독의 말 칸을 누르면: 말 고르기 단계면 그 말로 이동, 아니면 그 말 설명을 열고 다시 누르면 닫는다.
func _on_pawn_slot_pressed(slot: int) -> void:
	if _select_active:
		_stop_pawn_flash()
		_select_hover_slot = -1
		_on_pawn_pressed(manager.current_player_id() * 10 + slot + 1)
		return
	_tip_toggle(_pawn_buttons[slot], _fill_pawn_tip.bind(_dock_owner() * 10 + slot + 1))


## 프로필의 말 칸을 누르면 그 말 설명을 열고, 다시 누르면 닫는다.
func _on_pawn_icon_input(event: InputEvent, icon: Control, pawn_id: int) -> void:
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		_tip_toggle(icon, _fill_pawn_tip.bind(pawn_id))
		icon.accept_event()


## 예전의 위쪽 [필살기·카드 사용 가능] 알림: 위쪽 줄을 비우려고 더 이상 띄우지 않는다 (필살기 버튼이 기물 독에서 금색으로 두근거려 알려 준다).
func _refresh_skill_hint() -> void:
	if _skill_hint != null:
		_skill_hint.visible = false


func _refresh_pawn_dock() -> void:
	_refresh_select_mode()
	_refresh_skill_hint()
	_refresh_emote_row()
	_apply_hand_layout()  # 기물 독은 손패가 접혀 있을 때 중앙 하단에 보인다 (말 고르기 단계에서는 손패를 접는다)
	var owner_id: int = _dock_owner()
	var color: Color = PLAYER_COLORS[owner_id]
	for index: int in _pawn_buttons.size():
		var button: Button = _pawn_buttons[index]
		var parts: Dictionary = _pawn_slot_parts[index]
		var pawn: PlayerPawn = state.get_pawn(owner_id * 10 + index + 1)
		(parts["letter"] as Label).visible = false
		_token_in(button, pawn, color, Vector2(SLOT_SIZE.x/2.0,44),1.28)
		var letter: String = pawn.letter()
		(parts["letter"] as Label).text = letter if letter != "" else PawnCatalog.basic_letter()
		(parts["letter"] as Label).add_theme_color_override("font_color", Color("ff6b6b") if pawn.is_promoted_shogi() else Color("f8f9fa"))
		var revenge_wait: bool = pawn.revenge_boost and not pawn.has_left_start and not pawn.is_finished
		var revenge_steps: int = _revenge_steps(pawn) if revenge_wait else 0
		var held: bool = pawn.blocked_this_turn or pawn.restrained_turns > 0 or pawn.is_imprisoned
		var place: String = "완주" if pawn.is_finished else ("대기" if not pawn.has_left_start else "%d번" % pawn.current_tile_idx)
		if pawn.blocked_this_turn or pawn.restrained_turns > 0:
			place = "구속"
		elif pawn.is_imprisoned:
			place = "감옥"
		elif pawn.revenge_boost and not pawn.has_left_start:
			place = ""  # 리벤지 부스터는 칸이 불타고, 아래 배지가 [리벤지 +N칸 대기중]을 적는다
		if held and revenge_steps > 0:
			place += " (+%d)" % revenge_steps  # 못 움직이는 게 먼저: 배지 대신 [구속 (+N)] 한 줄로 (번역은 "구속 (+%d)" 행)
		var place_label: Label = parts["place"]
		place_label.text = place
		place_label.add_theme_font_size_override("font_size", _chip_px(place_label, SLOT_SIZE.x - 6.0, 14))
		_paint_revenge_glow(button, revenge_wait, revenge_steps, false, held)
		var badge: Label = parts["badge"]
		badge.visible = false
		badge.text = "x%d" % (pawn.carried.size() + 1)
		# 칸 안 그림 순서: 기물 그림 -> 리벤지 불꽃·배지 -> 결과 예고 -> 업힘 배지. z_index를 쓰면 보드 위 창(증강 선택 등)을 뚫으므로 자식 순서로만 정한다.
		button.move_child(parts["result"] as Label, -1)
		button.move_child(badge, -1)
		# 기물 독은 내 말의 상태를 보여 주고, 말 고르기 단계에서는 같은 칸이 선택 버튼이 된다 (고를 수 있는 칸만 금테·결과 예고).
		var base: Color = color.darkened(0.55)
		var result_label: Label = parts["result"]
		if _select_active:
			var can_pick: bool = _can_pick_now(pawn)
			var prediction: Dictionary = _pawn_prediction(pawn)
			var good: bool = bool(prediction["good"]) and can_pick
			button.disabled = not can_pick
			result_label.visible = can_pick and str(prediction["text"]) != ""
			result_label.text = str(prediction["text"])
			result_label.add_theme_color_override("font_color", Color("8ce99a") if bool(prediction["good"]) else Color("ffe066"))
			result_label.add_theme_constant_override("outline_size", 5)
			result_label.remove_theme_stylebox_override("normal")
			if prediction.has("chip"):
				_style_dest_chip(result_label, prediction["chip"])
			result_label.add_theme_font_size_override("font_size", _chip_px(result_label, SLOT_SIZE.x - 8.0, 16))
			result_label.size = Vector2(SLOT_SIZE.x, 22)
			var edge: Color = Color("69db7c") if good else (COLOR_GOLD if can_pick else color.darkened(0.35))
			var width: int = 4 if can_pick else 2
			button.add_theme_stylebox_override("normal", _style(base, edge, width, 10, 8 if can_pick else 0, 4))
			button.add_theme_stylebox_override("hover", _style(base.lightened(0.15), Color("ffe066"), 4, 10, 16, 4))
			button.add_theme_stylebox_override("pressed", _style(base.darkened(0.1), COLOR_GOLD, 4, 10, 0, 4))
			button.add_theme_stylebox_override("disabled", _style(base, color.darkened(0.35), 2, 10, 0, 4))
			button.modulate = Color.WHITE if can_pick else Color(1, 1, 1, 0.5)
		else:
			button.disabled = false
			result_label.visible = false
			button.add_theme_stylebox_override("normal", _style(base, color.darkened(0.2), 2, 10, 2, 4))
			button.add_theme_stylebox_override("hover", _style(base.lightened(0.12), color, 2, 10, 4, 4))
			button.add_theme_stylebox_override("pressed", _style(base, color.darkened(0.2), 2, 10, 2, 4))
			button.add_theme_stylebox_override("disabled", _style(base, color.darkened(0.35), 2, 10, 0, 4))
			button.modulate = Color(1, 1, 1, 0.55) if pawn.is_finished else Color.WHITE
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var has_skill: bool = PawnSkills.has_skill(pawn) and not pawn.is_finished
		var usable: bool = has_skill and manager.can_use_skill(owner_id, pawn.entity_id) and not _ui_busy() and not _is_bot_turn() and not _tile_pick_active
		# AI·온라인 모드에서는 내 프로필 카드의 버튼이, 수동 4인 모드에서는 기물 독의 버튼이 필살기를 맡는다.
		var profile_button: Button = _skill_buttons[index]
		var dock_button: Button = _dock_skill_buttons[index]
		profile_button.visible = false
		dock_button.visible = has_skill
		# 1.01 시인성: 쓸 수 있음(금색·빛·두근) / 아직 못 씀(어두운 판에 금테) / 사용됨(회색)을 한눈에 구분한다
		var skill_mode: int = SKILL_BUTTON_USED if pawn.skill_used else (SKILL_BUTTON_READY if usable else SKILL_BUTTON_WAIT)
		for skill_button: Button in [profile_button, dock_button]:
			skill_button.disabled = not usable
			_skin_skill_button(skill_button, skill_mode)
		profile_button.text = tr_ui("btn.skill_used") if pawn.skill_used else (tr_ui("btn.skill_ready") if usable else tr_ui("btn.skill"))
		dock_button.text = "사용 완료" if pawn.skill_used else "필살기\n발동!"
	_refresh_auto_preview()


# ---------------------------------------------------------------------------
# 말 고르기: 하단 기물 독이 그대로 선택 UI가 된다 (예전의 큰 4장 카드 배너는 없앴다)
# ---------------------------------------------------------------------------

## 한 줄 글자가 폭에 들어가는 글자 크기 (번역된 글자로 잰다).
static func _chip_px(label: Label, width: float, base: int) -> int:
	var px: int = base
	while px > 9 and label.get_theme_font("font").get_string_size(L10n.t(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px


func _queued_dice() -> int:
	return 0 if manager.move_queue.is_empty() else int(manager.move_queue[0])


## 지금 굴림 값으로 이 말을 고를 수 있는가 (후퇴 눈금이면 출발 전 말은 제외).
func _can_pick_now(pawn: PlayerPawn) -> bool:
	return state.can_pick(pawn, _queued_dice())


## 이 말이 지금 굴림 값으로 움직이면 지나갈 경로 (선택할 수 없으면 빈 배열).
func _pawn_move_path(pawn: PlayerPawn) -> Array[int]:
	return _pawn_move_plan(pawn)["path"] as Array[int]


## 경로 + 이동 보고서(보너스 내역)와 눈금: {"path": Array[int], "report": MoveReport, "base": 눈금}. 선택할 수 없으면 경로가 빈 배열.
func _pawn_move_plan(pawn: PlayerPawn) -> Dictionary:
	var empty: Dictionary = {"path": [] as Array[int], "report": MoveReport.new(), "base": 0}
	if manager.move_queue.is_empty() or not _can_pick_now(pawn):
		return empty
	var ctx := RuleContext.new()
	ctx.state = state
	ctx.actor_id = pawn.owner_id
	ctx.dice_value = manager.move_queue[0]
	ctx.direction = state.movement_direction()
	ctx.pawn = pawn
	ctx.trigger_timing = RuleContext.ON_MOVE_CALC
	ctx.is_preview = true  # Dry-Run: 법전 로그·깜빡임 없이 수치만 계산
	ctx = state.rulebook.process_context(ctx)
	# 실제 이동과 같은 계산(포 넘기 +3, 퀸 +2 등 기물 능력 포함)으로 예상 경로를 구한다.
	var report := MoveReport.new()
	var path: Array[int] = MoveExecutor.plan_path(state, pawn, ctx, report)
	var plan: Dictionary = {"path": path, "report": report, "base": maxi(ctx.dice_value, 0)}
	# UX-03: 모두에게 보이는 강제 정지 칸(땅 정령·공개된 남의 전기자석파)을 지나가는 길이면 그 칸에서 끊고 [정지!]를 단다.
	var stop: Dictionary = public_forced_stop(state, pawn, path)
	if not stop.is_empty():
		plan["path"] = path.slice(0, int(stop["index"]) + 1)
		plan["stop"] = stop["reason"]
	return plan


## UX-03: 굴림 이동 경로(path)에서 처음 만나는 [공개된] 강제 정지 칸. 숨긴 함정은 비밀이라 세지 않는다.
## 반환 {"index": 경로 안 위치, "reason": &"earth"|&"magnet"} (없으면 빈 사전). 도착 칸은 어차피 멈추므로 보지 않는다.
static func public_forced_stop(state: GameState, pawn: PlayerPawn, path: Array[int]) -> Dictionary:
	if pawn == null or state.movement_direction() <= 0:
		return {}
	var erasing: bool = pawn.sub_type() == GameEnums.PawnSubType.STATION_ERASER and pawn.eraser_round != state.round_number  # 지우개 (1.5.0 M3): 첫 함정은 지우고 지나간다
	for index: int in path.size() - 1:
		var tile_index: int = path[index]
		var tile: TileNode = state.board.get_tile(tile_index)
		if tile == null:
			continue
		if tile.tile_type == TileNode.TileType.SPIRIT and MountainSpirits.at(state, tile_index) == MountainSpirits.EARTH:
			return {"index": index, "reason": &"earth"}
		if pawn.is_trap_immune() or pawn.sub_type() == GameEnums.PawnSubType.ODD_MELON or _trap_guarded(state, pawn):
			continue
		for attachment: TileAttachment in tile.attachments:
			if erasing and attachment.attachment_id.begins_with("TRP") and attachment.owner_id != pawn.owner_id and not attachment.is_hidden_trap:
				erasing = false
				break
			if attachment.attachment_id == TrapMagnet.ID and not attachment.is_hidden_trap and attachment.owner_id != pawn.owner_id:
				return {"index": index, "reason": &"magnet"}
			if attachment.attachment_id == "TRP_TACK" and attachment.owner_id != pawn.owner_id:
				return {"index": index, "reason": &"tack"}
	return {}


## 이동 거리 계산식 한 문장: [기본 5 + 리벤지 부스터 4 + 흑돌 홀수 1 = 총 10칸 이동 (도착 12번 칸)].
## notes는 MoveReport.ability_notes ("복수 부스터 +4칸", "흑돌 홀수 +1칸", "점프 부스트! (+2칸)" ...). +N칸이 붙은 줄만 더하는 값으로 센다.
## total_cap: 실제 경로가 계산보다 짧으면(결승선 등) 그 칸수를 총합으로 보여 준다 (0이면 제한 없음). dest: 도착 칸 번호 (음수면 생략).
static func move_breakdown_text(base: int, notes: Array, total_cap: int = 0, dest: int = -1, icons: bool = false, roll_terms: Array = [], fixed_total: int = -1) -> String:
	# UX-01: [+N칸]뿐 아니라 [-N칸](푸딩 숙성 등)도 센다. roll_terms는 굴림 보정 [[이름, 칸(부호)]] (템포 업·메죵·대출 …).
	var matcher: RegEx = RegEx.create_from_string("^(.*?)\\s*\\(?([+-])(\\d+)\\D*$")
	var parts: Array[String] = [("{e:dice} " if icons else "") + "%s %d" % [L10n.t("기본"), base]]
	var total: int = base
	var terms: Array = []
	for term: Variant in roll_terms:
		terms.append([str(term[0]), int(term[1])])
	for note: Variant in notes:
		var found: RegExMatch = matcher.search(str(note).strip_edges())
		if found == null:
			continue
		var amount: int = int(found.get_string(3)) * (-1 if found.get_string(2) == "-" else 1)
		var label: String = found.get_string(1).strip_edges().trim_suffix("!").strip_edges()
		if label == "복수 부스터":
			label = "리벤지 부스터"
		if label == "" or amount == 0:
			continue
		terms.append([label, amount])
	var first: bool = true
	for term: Array in terms:
		var label: String = str(term[0])
		var amount: int = int(term[1])
		var mark: String = ""
		if icons:  # 이모지는 글꼴이 아니라 그림으로 (EmojiText): 리벤지는 불꽃, 흑돌은 검은 동그라미
			mark = "{e:fire} " if label.begins_with("리벤지") else ("{e:black} " if label.begins_with("흑돌") else "")
		parts.append("%s %s%s %d" % ["-" if amount < 0 else "+", mark, L10n.t(label), absi(amount)])
		total += amount
		first = false
	if fixed_total >= 0:
		total = fixed_total
	if total_cap > 0:
		total = mini(total, total_cap)
	var tail: String = L10n.t("총 %d칸 이동") % total
	if dest >= 0:
		tail += " (%s)" % (L10n.t("도착 %d번 칸") % dest)
	if first:
		return tail
	return "%s = %s" % [" ".join(PackedStringArray(parts)), tail]


## 선택 결과 예고: {"text": 카드에 적을 짧은 한마디(처치!·완주! 등, 평범한 이동은 빈 문자열), "good": 초록 테두리로 강조할 좋은 결과}.
## 도착 칸 번호는 적지 않는다 (판에 칸 번호가 없고, 카드에 마우스를 올리면 판 위에 경로가 그려진다).
## UX-13 (HANDOFF-096): 도착지에서 벌어질 큰일 4종의 고대비 칩. [글자, 바탕, 글자색]
const DEST_CHIPS: Dictionary = {
	&"finish": ["★ 완주!", Color("ffd43b"), Color("3b2600")],
	&"kill": ["!! 처치!", Color("e03131"), Color.WHITE],
	&"stop": ["× 강제 정지", Color("7048e8"), Color.WHITE],
	&"trap": ["! 공개 함정", Color("f76707"), Color.WHITE],
}


## 이 이동의 도착 칩들 (중요한 순서). 모두에게 보이는 것만 센다: 숨은 함정·위장한 미믹·눈먼 자의 도시에 가려진 말은 알려 주지 않는다.
func destination_chips(pawn: PlayerPawn, plan: Dictionary) -> Array[StringName]:
	var chips: Array[StringName] = []
	var path: Array[int] = plan["path"]
	if path.is_empty():
		return chips
	if path.has(GameEnums.GOAL_TILE) and pawn.has_left_start and pawn.can_finish(state):
		chips.append(&"finish")
		return chips
	var blind: bool = SuperStatus.blind_active(state)
	if not blind and not MatchPhase.blocks_move_capture(state):
		for leader: PlayerPawn in state.leaders_at(path.back()):
			if leader.owner_id != pawn.owner_id and not MoveExecutor.is_capture_immune(state, leader):
				chips.append(&"kill")
				break
	if plan.has("stop"):
		chips.append(&"stop")
	var tile: TileNode = state.board.get_tile(path.back())
	if tile != null and not blind and tile.attachments.any(func(attachment: TileAttachment) -> bool: return _public_trap_for(attachment, pawn)):
		chips.append(&"trap")
	return chips


## 모두에게 정체가 공개됐고 이 말에게 해로운 함정인가 (대부분의 함정은 설치한 사람의 말을 그냥 보내 준다. 지뢰·도미노는 가리지 않는다).
func _public_trap_for(attachment: TileAttachment, pawn: PlayerPawn) -> bool:
	if not attachment.attachment_id.begins_with("TRP") or attachment.attachment_id == TrapMimic.ID:
		return false  # 미믹은 보급 상자로 위장한다: 공개 함정 규칙이어도 알려 주지 않는다
	if attachment.owner_id == pawn.owner_id and attachment.attachment_id not in ["TRP_03", "TRP_05"]:
		return false
	return not attachment.is_hidden_trap or attachment.always_revealed or MatchRules.trap_reveal(state)


static func _style_dest_chip(label: Label, kind: StringName) -> void:
	var look: Array = DEST_CHIPS[kind]
	label.text = str(look[0])
	label.add_theme_color_override("font_color", look[2])
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_stylebox_override("normal", _style(look[1], Color.WHITE, 2, 8, 0, 2))


func _pawn_prediction(pawn: PlayerPawn) -> Dictionary:
	if pawn.is_finished or not pawn.is_selectable() or not _can_pick_now(pawn):
		return {"text": "", "good": false}
	var plan: Dictionary = _pawn_move_plan(pawn)
	var path: Array[int] = plan["path"]
	if path.is_empty():
		return {"text": "", "good": false}
	var chips: Array[StringName] = destination_chips(pawn, plan)
	if not chips.is_empty():
		return {"text": str(DEST_CHIPS[chips[0]][0]), "good": chips[0] in [&"finish", &"kill"], "chip": chips[0]}
	var dest: int = path.back()
	var tile: TileNode = state.board.get_tile(dest)
	var promote: bool = false
	if pawn.kind == GameEnums.PawnKind.SHOGI and not pawn.promoted:
		for step_tile: int in path:
			if BoardSpec.promotion_tiles.has(step_tile):
				promote = true
				break
	if not state.rulebook.has_law("LAW_01") and BoardSpec.jump_corner_targets.has(dest):
		return {"text": "점프!", "good": true}
	if tile.tile_type == TileNode.TileType.PORTAL and not state.rulebook.has_law("LAW_01"):
		return {"text": "워프!", "good": true}
	var allied: bool = false
	for leader: PlayerPawn in state.leaders_at(dest):
		if leader.owner_id != pawn.owner_id:
			if MatchPhase.blocks_move_capture(state):
				return {"text": "공존", "good": false}  # HANDOFF-087: 1~3R에는 잡지 않고 함께 선다
		elif leader != pawn:
			allied = true
	if tile.tile_type == TileNode.TileType.BAKERY and BeastForest.active() and state.feast_stack == BeastForest.FEAST_GOAL - 1:
		return {"text": "막타!", "good": true}
	if tile.tile_type == TileNode.TileType.PLAZA:
		return {"text": "광장!", "good": true}
	if tile.tile_type == TileNode.TileType.BAKERY:
		return {"text": str(BoardCatalog.current_shop()["toast"]), "good": true}
	if tile.tile_type == TileNode.TileType.CAULDRON:
		return {"text": "가마솥!", "good": true}
	if tile.tile_type == TileNode.TileType.RIFT:
		return {"text": "차원문!", "good": true}
	if tile.tile_type == TileNode.TileType.SPIRIT and MountainSpirits.at(state, dest) != &"":
		var spirit_def: Dictionary = MountainSpirits.def_of(MountainSpirits.at(state, dest))
		return {"text": str(spirit_def["preview"]), "good": bool(spirit_def["good"])}
	if promote:
		return {"text": "나리!", "good": true}
	if allied:
		return {"text": "합류", "good": false}
	return {"text": "", "good": false}


func _select_wanted() -> bool:
	if manager.is_game_over or manager.current_state != TurnManager.State.PHASE_SELECT_PAWN:
		return false
	if _ui_busy() or _is_bot_turn() or _tile_pick_active or _draft_overlay != null or _choice_overlay != null or _result_overlay != null or _stack_overlay != null:
		return false
	return not state.selectable_pawns(manager.current_player_id(), _queued_dice()).is_empty()


## 말 고르기 단계인지 맞춘다: 켜지면 손패를 접고, 기물 독 위에 [어느 말을 N칸 이동시킬까요?] 제목을 띄운다. 칸 모양은 _refresh_pawn_dock이 그린다.
func _refresh_select_mode() -> void:
	if _select_title == null:
		return
	var wanted: bool = _select_wanted()
	if wanted != _select_active:
		_select_active = wanted
		if not wanted:
			_stop_pawn_flash()
			_select_hover_slot = -1
	if wanted and _hand_open:
		_hand_open = false
	_select_title.visible = wanted
	if wanted:
		var steps: int = absi(manager.move_queue[0]) if not manager.move_queue.is_empty() else 0
		_select_title.text = "[어느 말을 %d칸 이동시킬까요?]" % steps


func _start_pawn_flash(pawn_id: int) -> void:
	_stop_pawn_flash()
	var view: Node2D = _pawn_views.get(pawn_id)
	var bounce: Node2D = view.get_node_or_null("Bounce") if view != null else null
	if bounce == null:
		return
	_flash_pawn = pawn_id
	_flash_tween = bounce.create_tween().set_loops()
	_flash_tween.set_parallel(true)
	_flash_tween.tween_property(bounce, "scale", Vector2.ONE * 1.8, 0.28).set_trans(Tween.TRANS_SINE)
	_flash_tween.tween_property(bounce, "modulate", Color(2.2, 2.0, 0.8), 0.28)
	_flash_tween.chain().set_parallel(true)
	_flash_tween.tween_property(bounce, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_SINE)
	_flash_tween.tween_property(bounce, "modulate", Color.WHITE, 0.28)


func _stop_pawn_flash() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
		_flash_tween = null
	if _flash_pawn != -1:
		var view: Node2D = _pawn_views.get(_flash_pawn)
		var bounce: Node2D = view.get_node_or_null("Bounce") if view != null else null
		if bounce != null:
			bounce.scale = Vector2.ONE
			bounce.modulate = Color.WHITE
		_flash_pawn = -1


# ---------------------------------------------------------------------------
# 우측 중앙 판정 도구 카드
# ---------------------------------------------------------------------------

## 도구별 [심볼 글자, 심볼 색, 전진 규칙 첫 줄, 둘째 줄].
## 판정 도구 카드 안 족보표의 한 줄 폭 (카드 폭 210에서 여백을 뺀 값).
const TOOL_RULE_WIDTH: float = 180.0

const TOOL_CARDS: Dictionary = {
	&"D6": ["6", Color("c92a2a"), "굴려서 전진한다", ""],
	&"YUT": ["윷", Color("8a5a2b"), "윷을 던져 나온 만큼 전진한다", "윷·모는 쌓고 계속 던짐 (최대 3번)"],
	&"LIFE_ROULETTE": ["룰", Color("1971c2"), "룰렛을 돌려 전진한다", "7 당첨 재굴림 +1"],
	&"HOLDEM": ["♠", Color("343a40"), "카드 5장을 받고 한 번 교환한 족보만큼 전진한다", ""],
	&"CHINCHIRO": ["친", Color("0b7285"), "사기 주사위 3개를 굴려 족보만큼 전진한다", "★666 아라시 12칸+한 번 더"],
	&"SLOT_777": ["7", Color("862e9c"), "슬롯을 돌려 전진한다", "777 잭팟 20칸"],
	&"REVOLVER": ["탄", Color("495057"), "방아쇠를 당긴 만큼 전진한다", "폭죽 발사 → 0칸·턴 종료"],
	&"DICE_HWATU": ["화", Color("c92a2a"), "화투패 족보만큼 전진한다", ""],
	&"DICE_MAHJONG": ["마", Color("2b8a3e"), "마작패 족보만큼 전진한다", "역만 재굴림 +1"],
	&"DICE_TAROT": ["타", Color("5f3dc4"), "타로를 뽑아 전진한다", "매달린 남자: 다음 +8칸"],
	&"DICE_YACHT": ["야", Color("e03131"), "주사위 5개 고정·리롤(2회)로 족보 완성!", "(트리플 5칸 / 풀하·4연속 7칸 / ★야추 12칸+한번더)"],
	&"DICE_BLACKJACK": ["21", Color("2b8a3e"), "카드 합계(11~21)에서 -10 한 만큼 전진!", "(★21 달성: 11칸+한번더 / 22↑ 초과 시 0칸 폭발!)"],
	&"DICE_PINBALL": ["핀", Color("1971c2"), "발사대를 당겨 쇠구슬 발사!", "구슬이 골인한 칸의 숫자(1 ~ 10칸)만큼 전진"],
	&"DICE_STOCK": ["주", Color("2f9e44"), "주가만큼 전진! 오를까 내릴까?", "★상한가 20칸 · 상장폐지는 선두 말 사출"],
	&"DICE_DARTS": ["◎", Color("c92a2a"), "다트를 던져라! 어디에 꽂힐지는 운!", "숫자 × 싱글·더블·트리플 · ★불스아이 10칸+한 번 더"],
	&"DICE_OMIKUJI": ["籤", Color("b5651d"), "통을 흔들어 점괘를 뽑아라!", "★대길 8칸+한 번 더 · 대흉은 턴 종료"],
	&"DICE_ICECREAM": ["얌", Color("e64980"), "한 입 먹으면 막대에 칸이 나온다!", "★한번 더!가 나오면 아이스크림 리필"],
	&"DICE_COOKIE": ["쿠", Color("d9822b"), "쿠키를 깨서 종이를 펼쳐라!", "★대박 8칸 · 종이에 적힌 대로"],
	&"DICE_CAPSULE": ["캡", Color("7950f2"), "코인을 넣고 돌려라! 캡슐 속 미니어처가 칸수를 정한다!", "★시크릿 에르핀 8칸+한 번 더"],
	&"DICE_PIRATE": ["해", Color("c4803f"), "통에 칼을 꽂을 때마다 +2칸! 해적이 튀어나오기 전에 멈춰라!", "해적 → 0칸·턴 종료"],
	&"DICE_CROC": ["악", Color("2f9e44"), "악어 이빨을 누를 때마다 +2 → +3 → +3 → +4! 함정 이빨을 누르면 콰직!", "함정 이빨 → 0칸·턴 종료"],
	&"DICE_FUKUBIKI": ["복", Color("c92a2a"), "손잡이를 돌려 구슬 하나! 무지개 특등이면 11칸 + 한 번 더!", "★무지개 특등 11칸+한번더"],
	&"DICE_SODA": ["캔", Color("1c7ed6"), "흔들수록 +3칸! 너무 흔들면 펑! 적당할 때 따세요.", "폭발 → 0칸·턴 종료"],
	&"DICE_KARAOKE": ["노", Color("ae3ec9"), "마이크를 잡고 열창! 100점이면 서비스 연장 9칸 + 한 번 더!", "★100점 9칸+한번더"],
	&"DICE_PUNCH": ["펀", Color("e03131"), "펀치백을 힘껏 후려라! 950점 넘으면 기계 과부하 12칸!", "★950점+ 12칸"],
	&"DICE_PENCIL": ["연", Color("e8a200"), "모르는 문제는 연필에게! 별이 나오면 주관식 적중 10칸 + 한 번 더!", "★주관식 적중 10칸+한번더"],
	&"DICE_CLAW": ["뽑", Color("d6336c"), "인형 셋 중 하나를 골라 뽑아라! 작을수록 안전, 클수록 한 방!", "★대형 황금 인형 12칸"],
	&"DICE_FISHING": ["낚", Color("1098ad"), "찌가 풍덩! 무엇이 걸렸을까? 황금 대어면 12칸 + 한 번 더!", "★황금 대어 12칸+한번더"],
	&"DICE_SCRATCH": ["복", Color("3c78d8"), "칸 3개를 긁어 당첨 문양을 맞춰라!", "★황금 문양은 2배"],
}


## 도구별 전체 규칙표: [항목, 전진 결과] 행들과 보충 설명. 새로운 방식의 도구는 유저가 모르므로 족보·확률을 전부 보여 준다.
const TOOL_RULES: Dictionary = {
	&"D6": {"rows": [["1 ~ 6 눈금", "나온 눈금만큼"]], "note": "각 눈금 1/6"},
	&"YUT": {"rows": [["낙 (판 밖으로)", "0칸 · 턴 종료 (쌓인 윷도 사라짐)"], ["도 (1)", "1칸"], ["개 (2)", "2칸"], ["걸 (3)", "3칸"], ["윷 (4)", "4칸 쌓고 한 번 더!"], ["모 (5)", "5칸 쌓고 한 번 더!"]], "note": "윷·모는 쌓아 두고 계속 던진 뒤 눈금마다 말을 골라 이동"},
	&"LIFE_ROULETTE": {"rows": [["1 ~ 6, 8 ~ 10", "나온 숫자만큼"], ["7 당첨", "7칸 + 한 번 더!"]], "note": "1 ~ 10 균등 · 원판 돌리기"},
	&"HOLDEM": {"rows": [["노페어", "1칸"], ["원페어", "3칸"], ["투페어", "5칸"], ["트리플", "7칸"], ["스트레이트", "10칸"], ["플러시 이상", "15칸"]], "note": "5장 받기 → 바꿀 카드를 골라 한 번 교환 · 플러시 이상 15칸"},
	&"CHINCHIRO": {"rows": [["쇼벤! (낙)", "0칸 · 턴 종료 (1/6)"], ["4 · 5 · 6의 눈", "4 · 5 · 6칸"], ["시고로 4·5·6", "8칸"], ["아라시 444 · 555", "10칸"], ["★666 아라시", "12칸 + 한 번 더!"]], "note": "주사위 면은 4·4·5·5·6·6 (카이지 사기 주사위) · 그릇 밖 = 쇼벤"},
	&"SLOT_777": {"rows": [["3개 모두 다름", "1칸"], ["2개 일치", "4칸"], ["3개 일치", "8칸"], ["7 7 7 잭팟", "20칸"]], "note": "릴 3개 · 그림 6종"},
	&"DICE_HWATU": {"rows": [["망통", "0칸, 턴 종료"], ["1~3 / 4~6 / 7~9끗", "2 / 3 / 4칸"], ["1~6 / 7~9땡", "6 / 7칸"], ["장땡·광땡", "8칸"]], "note": "월 합 끝자리 (망통 = 끝자리 0)"},
	&"DICE_MAHJONG": {"rows": [["핑후 (불일치)", "2칸"], ["또이츠 (같은 패 2개)", "3칸"], ["슌쯔 (연속 숫자)", "5칸"], ["커쯔 (같은 패 3개)", "8칸"], ["역만 (8%)", "12칸 + 한 번 더!"]], "note": "역만 = 국사무쌍·대삼원"},
	&"DICE_TAROT": {"rows": [["0. 광대", "0칸, 턴 종료"], ["VII. 전차", "6칸"], ["X. 운명의 수레바퀴", "4칸 + 한 번 더!"], ["XII. 매달린 남자", "1칸, 다음 굴림 +8칸"], ["XXI. 세계", "9칸"]], "note": "5장 중 1장 · 축복은 다음 굴림"},
	&"REVOLVER": {"rows": [["방아쇠 1회", "+3칸 누적"], ["최대 누적", "15칸"], ["폭죽 (6칸 중 1칸)", "누적 0칸, 턴 종료"], ["멈추기", "누적한 칸만큼 이동"]], "note": "6칸 중 1칸은 폭죽 · 깃발이 나오면 누적 소멸"},
	&"DICE_YACHT": {"rows": [["찬스 (족보 없음)", "최고 눈÷2 올림 (1~3칸)"], ["트리플 (3개 동일)", "5칸"], ["4연속 / 풀하우스", "7칸"], ["포카드 / 5연속", "9칸"], ["★ 야추 (5개 동일)", "12칸 + 한 번 더!"]], "note": "고정(Keep)하고 나머지를 최대 2번 다시 굴림"},
	&"DICE_BLACKJACK": {"rows": [["시작", "합 11 이상까지 받음"], ["11 ~ 20 스탠드", "(합 - 10)칸"], ["★ 정확히 21", "11칸 + 한 번 더!"], ["22 이상 (버스트)", "0칸, 턴 종료"]], "note": "A는 11 (넘으면 1) · 히트로 더 뽑거나 스탠드로 확정"},
	&"DICE_PINBALL": {"rows": [["하단 구멍 7칸", "2·4·6·★10·5·3·1"], ["골인한 구멍", "그 숫자만큼 (1~10칸)"], ["★10 구멍", "가장 드문 대박"]], "note": "발사 버튼을 꾹 눌렀다 놓으면 발사"},
	&"DICE_STOCK": {"rows": [["보통 (88%)", "주가만큼 (1~12칸, 매번 ±3)"], ["★상한가 (6%)", "20칸"], ["상장폐지 (6%)", "0칸 · 선두 말 사출 · 턴 종료"]], "note": "주가는 6에서 시작해 이어진다 · 상한가·상장폐지 뒤 6으로"},
	&"DICE_OMIKUJI": {"rows": [["★대길 (8%)", "8칸 + 한 번 더"], ["중길 (17%)", "6칸"], ["소길·길 (25%씩)", "4칸 / 3칸"], ["말길 (15%)", "2칸"], ["흉 (5%)", "1칸"], ["대흉 (5%)", "0칸 · 턴 종료"]], "note": "통을 흔들어 나온 점괘 그대로 · 순수한 운"},
	&"DICE_ICECREAM": {"rows": [["막대 1~6칸 (85%)", "드러난 칸만큼"], ["★한번 더! (15%)", "3칸 + 새 아이스크림(한 번 더)"]], "note": "한 입 베어 물면 막대에 칸이 드러나요"},
	&"DICE_PIRATE": {"rows": [["칼 1개", "+2칸 누적"], ["최대 누적", "14칸 (칼 7개 모두 무사하면 자동 확정)"], ["해적 (8구멍 중 1개)", "누적 0칸, 턴 종료"], ["멈추기", "누적한 칸만큼 이동"]], "note": "꽂을수록 해적 구멍만 남는다 · 버튼 한 번에 칼 하나"},
	&"DICE_CROC": {"rows": [["1번째 이빨", "+2칸 (누적 2)"], ["2·3번째 이빨", "+3칸씩 (누적 5·8)"], ["4번째 이빨", "+4칸 (누적 12, 자동 확정)"], ["함정 이빨 (8개 중 1개)", "누적 0칸, 턴 종료"], ["멈추기", "누적한 칸만큼 이동"]], "note": "함정 이빨은 처음부터 정해져 있다 · 누를 이빨을 직접 고른다"},
	&"DICE_FUKUBIKI": {"rows": [["흰 구슬 (4/10)", "2칸"], ["파랑 구슬 (3/10)", "5칸"], ["빨강 구슬 (1/10)", "7칸"], ["금 구슬 (1/10)", "9칸"], ["★무지개 특등 (1/10)", "11칸 + 한 번 더"]], "note": "0칸 없음 · 손잡이를 돌리면 구슬이 배출구로 굴러 나온다"},
	&"DICE_SODA": {"rows": [["따기", "기본 2칸 + 흔든 횟수 × 3칸"], ["1번째 흔들기", "폭발 10%"], ["2번째 흔들기", "폭발 20%"], ["3번째 흔들기", "폭발 35%"], ["4번째 흔들기", "폭발 50% · 성공하면 14칸 자동"], ["폭발", "누적 0칸, 턴 종료"]], "note": "흔들지 않고 바로 따도 2칸 · 2번 흔들고 따기가 평균 가장 멀리"},
	&"DICE_KARAOKE": {"rows": [["60점대 (1/8)", "1칸"], ["70점대 (2/8)", "3칸"], ["80점대 (2/8)", "5칸"], ["90점대 (2/8)", "7칸"], ["★100점 (1/8)", "9칸 + 한 번 더"]], "note": "0칸 없음 · 최소 1칸"},
	&"DICE_PUNCH": {"rows": [["~299점 (20%)", "2칸"], ["300~599점 (35%)", "4칸"], ["600~799점 (25%)", "6칸"], ["800~949점 (15%)", "8칸"], ["★950~999점 (5%)", "12칸"]], "note": "0칸 없음 · 최소 2칸 · 파워 게이지는 [풀 파워]만"},
	&"DICE_PENCIL": {"rows": [["1 ~ 5번 (각 1/6)", "번호만큼 (1~5칸)"], ["★주관식 적중 (1/6)", "10칸 + 한 번 더"]], "note": "0칸 없음 · 최소 1칸 · 파워 게이지는 [풀 파워]만"},
	&"DICE_CLAW": {"rows": [["소형 인형 (90%)", "3~4칸"], ["중형 경품 (70%)", "6~8칸"], ["★대형 황금 인형 (45%)", "12칸"], ["놓치면", "1칸"]], "note": "0칸 없음 · 굴릴 때마다 뽑을 인형을 직접 고른다"},
	&"DICE_FISHING": {"rows": [["낡은 장화 (15%)", "1칸"], ["피라미 (25%)", "3칸"], ["통통한 붕어 (30%)", "5칸"], ["대형 잉어 (20%)", "8칸"], ["★황금 대어 (10%)", "12칸 + 한 번 더"]], "note": "0칸 없음 · 최소 1칸 · 파워 게이지는 [풀 파워]만"},
	&"DICE_SCRATCH": {"rows": [["3개 일치", "12칸 + 한 번 더"], ["2개 일치", "5칸"], ["1개 일치", "1칸"], ["꽝", "0칸"], ["★황금 문양", "일치한 칸이 황금이면 칸수 2배"]], "note": "당첨 문양은 ♠♥◆♣ 중 하나 · 칸마다 당첨 문양이 나올 확률 43%"},
	&"DICE_CAPSULE": {"rows": [["버터 (35%) · 셰이디 (30%)", "2칸 / 3칸 (흔함)"], ["벨리타 (20%)", "4칸 (보통)"], ["죠안 (10%)", "6칸 (희귀)"], ["★시크릿 에르핀 (5%)", "8칸 + 한 번 더"]], "note": "버튼만 누르면 코인 넣기 · 돌리기 · 캡슐 열기까지 자동 · 순수한 운"},
	&"DICE_COOKIE": {"rows": [["1칸 (10%) · 2칸 (15%)", "종이에 적힌 대로"], ["3칸 (25%) · 4칸 (20%)", "종이에 적힌 대로"], ["5칸 (15%) · 6칸 (10%)", "종이에 적힌 대로"], ["★대박 쿠키 (5%)", "8칸"]], "note": "쿠키를 깨면 안의 종이에 몇 칸 갈지 적혀 있어요 · 순수한 운"},
	&"DICE_DARTS": {"rows": [["싱글", "숫자(1~6)만큼"], ["더블 (바깥 고리)", "숫자 × 2"], ["트리플 (안쪽 고리)", "숫자 × 3"], ["★불스아이 (정중앙)", "10칸 + 한 번 더!"]], "note": "조준 없이 [던지기]만 누르면 돼요 · 꽂히는 자리는 순수한 운"},
}


func _refresh_tool_board(tool: BaseJudgmentTool, player_id: int) -> void:
	var card: Array = TOOL_CARDS.get(tool.tool_id, ["?", Color("495057"), tool.display_name, ""])
	_tool_board_key = "%d:%s" % [player_id, tool.tool_id]
	_tool_icon.add_theme_stylebox_override("panel", _style(card[1], (card[1] as Color).lightened(0.4), 2, 12, 0, 0))
	_tool_icon_label.text = card[0]
	AugmentArt.apply_texture_style(_tool_icon_art, AugmentArt.load_first(AugmentArt.tool_candidates(tool.tool_id)))
	_tool_icon_art.visible = _tool_icon_art.texture != null
	_tool_icon_label.visible = _tool_icon_art.texture == null
	_tool_title.text = tool.display_name
	_tool_title.add_theme_color_override("font_color", UiSkin.INK)
	_tool_main.text = GameData.text("dice", tool.tool_id, "desc", str(card[2]))  # dice_table.csv의 desc
	var rules: Dictionary = TOOL_RULES.get(tool.tool_id, {})
	var sub: String = card[3]
	_tool_sub.text = sub
	_tool_sub.visible = sub != "" and rules.is_empty()
	if _tool_rules_key != str(tool.tool_id):
		_tool_rules_key = str(tool.tool_id)
		_rebuild_tool_rules(rules, card[1])
	_apply_tool_expand()
	_tool_board.reset_size()
	_place_action_row_below_tool_card()


## 규칙표를 다시 그린다: 행마다 [항목 ......... 결과] 한 줄.
## 라벨 글자가 한 줄로 차지하는 폭.
func _text_width(label: Label) -> float:
	var font: Font = label.get_theme_font("font")
	return font.get_string_size(label.atr(label.text), HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x  # 화면에 보이는(번역된) 글 폭 -- 영어·일본어는 한국어보다 길어 줄바꿈 판단이 틀렸다


func _rebuild_tool_rules(rules: Dictionary, _accent: Color) -> void:
	for child: Node in _tool_rules.get_children():
		_tool_rules.remove_child(child)
		child.queue_free()
	var rows: Array = rules.get("rows", [])
	for index: int in rows.size():
		var pair: Array = rows[index]
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_stylebox_override("panel", UiSkin.panel("inset", 2.0))
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)
		# 카드 폭(TOOL_RULE_WIDTH)을 넘는 줄만 줄바꿈한다: 긴 족보(야추·블랙잭·핀볼)가 카드를 넓혀 화면 오른쪽 밖으로 잘렸다.
		var name_label := _make_label(str(pair[0]), 12, UiSkin.INK)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(name_label)
		var value_label := _make_label(str(pair[1]), 12, UiSkin.GREEN)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_width: float = _text_width(name_label)
		var value_width: float = _text_width(value_label)
		var gap: float = float(line.get_theme_constant("separation"))
		if name_width + value_width + gap > TOOL_RULE_WIDTH:
			# 값 글이 줄바꿈 지점이 없으면(일본어 숫자열 등) 그 폭만큼은 줘야 이름 칸 쪽으로 삐져나가 겹치지 않는다 (카드 폭의 60%까지)
			var value_room: float = minf(value_width, TOOL_RULE_WIDTH * 0.6)
			value_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			value_label.custom_minimum_size = Vector2(value_room, 0)
			name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_label.custom_minimum_size = Vector2(TOOL_RULE_WIDTH - value_room - gap, 0)
		line.add_child(value_label)
		_tool_rules.add_child(row)
	_tool_note.text = str(rules.get("note", ""))
	_apply_tool_expand()


func _category_text(category: GameEnums.CardCategory) -> String:
	match category:
		GameEnums.CardCategory.TRAP: return "타일 설치형 (사용 후 보드판의 타일을 클릭)"
		GameEnums.CardCategory.SUMMON: return "중립 NPC 소환형"
	return "발동형 (굴리기 전에 보드에 끌어 놓기)"


## 지금 이 플레이어에게 열린 방어 대기(피격 팝업)에 이 카드를 낼 수 있는가.
func _counter_offered_to(player_id: int, card_id: StringName) -> bool:
	if manager == null or not manager.counter_pending():
		return false
	var offer: Dictionary = manager.pending_counter()
	return int(offer["victim"]) == player_id and (offer.get("cards", []) as Array).has(card_id)


## 손패에서 끌어 쓸 수 있는가. 방어 카드는 끌어 쓰지 않고 피격 팝업에서만 내므로 언제나 false다.
func _card_usable_now(player_id: int, card: BaseCard) -> bool:
	if card.category == GameEnums.CardCategory.COUNTER:
		return false
	if manager.is_game_over or _ui_busy() or manager.stack_offer_pending() or manager.duel_pending() or not card.is_playable_in(manager.current_state):
		return false
	if ai_mode and player_id != local_player_id:
		return false
	if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN and (player_id != manager.current_player_id() or manager.card_played_this_turn()):
		return false
	if SuperStatus.card_blocked(state, player_id, card.card_id):
		return false  # 평화주의자: 말을 날리는 카드는 흐리게
	if state.is_banned(player_id) or not card.could_play(state, player_id):
		return false  # 지금은 대상이 없다 (예: UDO +4의 다음 차례 사람이 보드에 말이 없음): 흐리게 두고 이유는 _card_block_reason
	return true


## 지금 이 카드를 낼 수 없는 이유 (낼 수 있으면 빈 문자열). 카드를 눌렀는데 아무 일도 없던 것처럼 보이지 않게 화면에 띄운다.
func _card_block_reason(player_id: int, card: BaseCard) -> String:
	if SuperStatus.card_blocked(state, player_id, card.card_id):
		return "평화주의자! 다음 증강전까지 말을 날리는 카드는 쓸 수 없습니다"
	if state.is_banned(player_id):
		return "알고리즘 밴! %d턴 동안 카드를 쓸 수 없습니다" % int(state.banned_turns[player_id])
	if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN and manager.card_played_this_turn():
		return "카드는 굴리기 전에 턴당 1장만 쓸 수 있습니다"
	if card.could_play(state, player_id):
		return ""
	match card.card_id:
		&"ACT_03":
			var victim: int = PenaltyBombCommand.victim_of(state, player_id)
			if victim == -1:
				return "[UDO +4] 폭탄을 넘길 다음 사람이 없습니다"
			return "[UDO +4] 다음 차례인 %s의 말이 보드 위에 없어 쓸 수 없습니다" % _player_name(victim)
	if card.category == GameEnums.CardCategory.SUMMON and not state.npcs.is_empty():
		return "중립 기물(%s)이 이미 판 위에 있습니다. 소환 카드는 중립 기물이 사라진 뒤에 쓸 수 있어요" % _npc_label(state.npcs[0])
	return "[%s] 지금은 대상이 없어 쓸 수 없습니다" % card.display_name


## 판 위 중립 기물 이름 (사료스탕스 / 와구와구 유령)과 위치.
func _npc_label(npc: NeutralNPC) -> String:
	var card: BaseCard = CardRegistry.get_card(npc.display_id)
	return "%s %d번 칸" % [card.display_name if card != null else "중립 기물", npc.current_tile_idx]


func _refresh_controls() -> void:
	var player_id: int = manager.current_player_id()
	_hero_counter_sync(player_id)
	var current_phase: TurnManager.State = manager.current_state
	var tool: BaseJudgmentTool = state.tools[player_id]
	var over: bool = manager.is_game_over
	var can_roll: bool = not over and (current_phase == TurnManager.State.PHASE_TURN_BEGIN or current_phase == TurnManager.State.PHASE_ROLL_WAIT)
	_roll_button.disabled = not can_roll or _tile_pick_active or _ui_busy() or manager.stack_offer_pending() or manager.duel_pending() or _is_bot_turn() or manager.hammer_pending(player_id)
	_refresh_roll_pad()
	_refresh_dart_idle(tool)
	_refresh_fishing_idle(tool)
	_refresh_pirate_idle(tool)
	_refresh_holdem_exchange(tool)
	_refresh_tool_stage()
	_refresh_hammer_panel()
	_refresh_bounty_marks()
	var can_stop: bool = not over and tool.has_pending_state() and current_phase == TurnManager.State.PHASE_ROLL_WAIT
	if tool is ToolRussianRoulette and not _needs_take_out(tool):  # 꺼내기 전에는 가운데 [꺼내기]만 (1.3.1)
		# 러시안 룰렛: [방아쇠 당기기]와 [멈추고 N칸 이동 확정]을 한 세트로 상시 노출한다. 1발도 못 당겼으면 멈추기는 비활성(회색)이고,
		# 누적이 생기면 초록색으로 바뀐다.
		_roll_button.text = "방아쇠\n당기기"
		_set_gun_buttons(true)
		_stop_button.visible = not over
		# 1.3.1 정리: 누적 칸은 보드 옆 숫자판 대신 [정지] 버튼에 ("정지 +12칸")
		var gun_total: int = (tool as ToolRussianRoulette).accumulated if can_stop else 0
		_stop_button.text = L10n.tf("정지 +%d칸", [gun_total]) if gun_total > 0 else L10n.t("정지")
		# 이어서 당기는 중(내 리볼버가 생존 결과로 짧게 철컥하는 동안): 버튼을 회색으로 바꿨다 되돌리면 당길 때마다 깜빡인다.
		# 모양은 그대로 두고 그동안 클릭만 무시한다 (키 입력은 _roll_button.disabled가 막는다).
		var mid_pull: bool = _fx_busy and _roll_pad.kind == RollPad.Kind.REVOLVER and _roll_pad.active and not _roll_pad.preparing and can_stop and not _is_bot_turn() and manager.current_player_id() == _dock_owner()
		_fire_button.disabled = (_roll_button.disabled or _roll_pad.active) and not mid_pull
		_stop_button.disabled = (not can_stop or _tile_pick_active or _is_bot_turn() or _ui_busy() or _roll_pad.active) and not mid_pull
		for gun_button: Button in [_fire_button, _stop_button]:
			gun_button.mouse_filter = Control.MOUSE_FILTER_IGNORE if mid_pull else Control.MOUSE_FILTER_STOP
		_stop_button.modulate = Color(0.55, 1.0, 0.62) if can_stop else Color.WHITE
	else:
		_set_gun_buttons(false)
		_roll_button.text = _roll_button_label(tool)
		# 내 차례에만 (제보: 컴퓨터가 해적 룰렛을 이어 꽂는 중에 오른쪽 [멈추기]가 떠서 눌러 버리면 컴퓨터의 룰렛이 멈췄다)
		var my_stop: bool = not _is_bot_turn() and player_id == _dock_owner()
		_stop_button.visible = can_stop and my_stop and not _is_stage_tool(tool.tool_id) and not (tool is ToolHoldem)  # 야추·블랙잭은 스테이지에, 홀덤은 교환 창에 자기 확정 버튼이 있다
		# 누적 칸을 붙여서 ("멈추기 +6칸"), 자리는 가운데 아래 STOP_SPOT (UX-10)
		var total: int = int(tool.get("accumulated")) if tool.get("accumulated") is int else 0
		_stop_button.text = L10n.tf("멈추기 +%d칸", [total]) if total > 0 else L10n.t("멈추고 이동 확정")
		if tool is ToolSodaShake:
			# 탄산캔 (1.4.0, B4): 흔들기 전에도 [바로 따기 2칸], 흔든 뒤에는 [따기 +N칸]
			var soda: ToolSodaShake = tool as ToolSodaShake
			var fresh: bool = not soda.has_pending_state() and not over and my_stop and not _roll_button.disabled and not _needs_take_out(soda) \
					and (current_phase == TurnManager.State.PHASE_ROLL_WAIT or current_phase == TurnManager.State.PHASE_TURN_BEGIN)
			_stop_button.visible = (can_stop and my_stop) or fresh
			_stop_button.text = L10n.tf("따기 +%d칸", [soda.accumulated()]) if soda.has_pending_state() else L10n.tf("바로 따기 %d칸", [ToolSodaShake.BASE_STEPS])
		if _choice_overlay is V140DirectControl:
			_stop_button.visible = false  # 꺼내 놓은 1.4.0 도구는 제 자리의 [따기]·[멈추고 이동 확정]을 쓴다
		_place_stop_center(_stop_button.visible)
		_stop_button.disabled = not my_stop
		_stop_button.mouse_filter = Control.MOUSE_FILTER_STOP
		_stop_button.modulate = Color.WHITE
	_refresh_tool_board(state.tools[_dock_owner()], _dock_owner())
	# 개입 창은 이제 피해를 되돌리는 카드(ACT_05) 하나뿐이라 가운데 팝업(_update_reaction_popup)이 맡는다. 예전 [개입 패스] 버튼은 쓰지 않는다.
	_skip_button.visible = false
	_hint_label.text = _hint_text(current_phase, tool)

	_refresh_pawn_dock()
	_tool_option.disabled = over or not (current_phase == TurnManager.State.PHASE_TURN_BEGIN or current_phase == TurnManager.State.PHASE_ROLL_WAIT) or tool.has_pending_state()
	var tool_index: int = ToolRegistry.ALL_IDS.find(tool.tool_id)
	if tool_index != -1:
		_tool_option.select(tool_index)


## 현상금 수배서: 수배된 말 위에 흰 테두리의 붉은 타겟. 글자·회전·점멸은 없다.
func _refresh_bounty_marks() -> void:
	if state == null:
		return
	var wanted: Dictionary = {}
	if manager != null and not manager.is_game_over:
		for target_id: Variant in state.bounties.values():
			var target: PlayerPawn = state.get_pawn(int(target_id))
			if target == null or target.is_finished or not target.has_left_start:
				continue
			# A carried target shares its visible carrier's marker; multiple hunters
			# of the same stack still produce just one target icon.
			while target.carrier != null:
				target = target.carrier
			wanted[target.entity_id] = true
	for pawn_id: Variant in _pawn_views.keys():
		var view: Node2D = _pawn_views[pawn_id]
		if not is_instance_valid(view):
			continue
		var mark: TextureRect = view.get_node_or_null("WantedMark") as TextureRect
		var show: bool = wanted.has(int(pawn_id))
		if show and mark == null:
			if _fx_on():Sfx.play(&"bounty_mark",-4.0)
			mark = TextureRect.new()
			mark.name = "WantedMark"
			mark.texture = preload("res://assets/ui/trickcal/roll_success_v01/target.svg")
			mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mark.size = Vector2(26, 26)
			var outline := ShaderMaterial.new()
			outline.shader = preload("res://scenes/roll_stamp_outline.gdshader")
			outline.set_shader_parameter("draw_size", mark.size)
			outline.set_shader_parameter("outline_px", 1.8)
			mark.material = outline
			mark.z_index = 60
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			view.add_child(mark)
		if show:
			var token: PawnToken = view.get_node_or_null("Bounce/Token") as PawnToken
			var body_top: float = token.artwork_rect().position.y * token.scale.y if token != null else -31.0
			mark.position = Vector2(-13, body_top - mark.size.y - 7.0)
		elif mark != null:
			# Detach now, so a remove/reapply in one frame cannot reuse a doomed node.
			view.remove_child(mark)
			mark.queue_free()


## 강화 망치 선택 판: 보드 한가운데 [+N] · 다음 강화 확률 · [더 강화!] [멈추기].
func _build_hammer_panel() -> void:
	_hammer_panel = PanelContainer.new()
	_hammer_panel.name = "HammerPanel"
	_hammer_panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.07, 0.12, 0.95), Color("ffd43b"), 3, 16, 14, 8))
	_hammer_panel.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_hammer_panel.add_child(column)
	var title: Label = _make_label("", 30, Color("ffd43b"))
	title.name = "HammerLevel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color("1a1206"))
	column.add_child(title)
	var forge := HammerForgeView.new()
	forge.name = "HammerForge"
	column.add_child(forge)
	var odds: Label = _make_label("", 16, Color("f1f3f5"))
	odds.name = "HammerOdds"
	odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(odds)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	var up: Button = _make_button("", func() -> void: _act(&"hammer_up"), 18, Color("e8590c"))
	up.name = "HammerUp"
	up.custom_minimum_size = Vector2(170, 52)
	row.add_child(up)
	var stop: Button = _make_button("", func() -> void: _act(&"hammer_stop"), 18, Color("2b8a3e"))
	stop.name = "HammerStop"
	stop.custom_minimum_size = Vector2(170, 52)
	row.add_child(stop)
	add_child(_hammer_panel)


func _refresh_hammer_panel() -> void:
	if _hammer_panel == null or manager == null or state == null:
		return
	var player_id: int = manager.current_player_id()
	var show: bool = manager.hammer_pending(player_id) and player_id == _dock_owner() and not _is_bot_turn() and not manager.is_game_over and not (_announcer != null and _announcer.holding())
	_hammer_panel.visible = show
	if not show:
		return
	var level: int = manager.hammer_level(player_id)
	var chance: int = TurnManager.hammer_chance(level)
	(_hammer_panel.find_child("HammerLevel", true, false) as Label).text = "%s +%d" % [_hammer_tool_name(player_id), level]
	(_hammer_panel.find_child("HammerForge", true, false) as HammerForgeView).show_level(level, _fx_on(), _motion_pace())
	var maxed: bool = level >= TurnManager.HAMMER_MAX
	(_hammer_panel.find_child("HammerOdds", true, false) as Label).text = "최대 강화!" if maxed else "다음 강화 성공 %d%% · 실패하면 강화 대상 파괴 · 턴 종료" % chance
	var up: Button = _hammer_panel.find_child("HammerUp", true, false) as Button
	up.text = "더 강화! (%d%%)" % chance
	up.disabled = maxed or _ui_busy()
	var stop: Button = _hammer_panel.find_child("HammerStop", true, false) as Button
	stop.text = "멈추기 (+%d 확정)" % level
	stop.disabled = _ui_busy()
	_hammer_panel.reset_size()
	_hammer_panel.position = Vector2(683.0, 335.0) - _hammer_panel.size * 0.5


## Read the acting player's actual tool, even after a failed turn advances.
func _hammer_tool_name(player_id: int) -> String:
	if state == null: return "판정 도구"
	var tool: BaseJudgmentTool = state.tools.get(player_id)
	return tool.display_name if tool != null and not tool.display_name.is_empty() else "판정 도구"


func _play_hammer_break(tool_name: String, failed_level: int) -> void:
	await _play_hammer_outcome(tool_name,failed_level,false)


func _play_hammer_success(tool_name: String, value: int) -> void:
	await _play_hammer_outcome(tool_name,value,true)


## Terminal +5 and other seats use the same impact without a live choice panel.
func _play_hammer_outcome(tool_name: String, failed_level: int, success: bool) -> void:
	if not _fx_on(): return
	_hammer_panel.hide()
	var panel := PanelContainer.new()
	panel.name = "HammerSuccessStage" if success else "HammerBreakStage"
	panel.z_index = 80
	panel.add_theme_stylebox_override("panel", _style(Color(0.08,0.07,0.12,0.97),Color("ffd43b") if success else Color("ff6b6b"),3,16,14,8))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",8)
	panel.add_child(column)
	var title: Label = _make_label("%s +%d" % [tool_name,failed_level],30,Color("ffd43b"))
	title.name = "BrokenToolTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var forge := HammerForgeView.new()
	forge.name = "BreakingForge"
	column.add_child(forge)
	var caption: Label = _make_label("강화 중...",20,Color("ffe69a") if success else Color("ffb4b4"))
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	add_child(panel)
	if success: forge.show_level(failed_level,true,_motion_pace())
	else: forge.begin_break(failed_level,_motion_pace())
	var generation: int = _fx_generation
	var struck := false
	while generation == _fx_generation and is_instance_valid(panel) and not (forge.success_finished() if success else forge.break_finished()):
		panel.reset_size()
		panel.position = Vector2(683,335)-panel.size*0.5
		if not struck and forge._time >= HammerForgeView.HIT_AT:
			struck = true
			caption.text = "강화 성공! +%d" % failed_level if success else "강화 실패! · 턴 종료"
			if not success:
				screen_shake(3.0,0.16)
		await get_tree().process_frame
	if is_instance_valid(panel):
		panel.hide()
		panel.queue_free()



## 다트 과녁: 내가 던질 차례(굴리기 전)에만 한가운데 천천히 돈다. 던지면 굴림 연출이 같은 과녁에 다트를 꽂는다.
func _refresh_dart_idle(tool: BaseJudgmentTool) -> void:
	var show: bool = tool is ToolDarts and _roll_view_allowed() and not _fx_busy and not _is_bot_turn() and manager.current_player_id() == _dock_owner() and _fx_on() and not _needs_take_out(tool)  # 꺼낸 뒤에만 (1.3.1)
	if _dart_idle == null:
		if not show:
			return  # 다트를 쓰지 않는 판에서는 과녁 3D 화면을 만들지 않는다
		_dart_idle = DartBoardView.new()
		_dart_idle.name = "DartIdle"
		_dart_idle.visible = false
		_dart_idle.ready_dart = true
		_dart_idle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_dart_idle.gui_input.connect(_on_dart_idle_input)
		add_child(_dart_idle)
	_dart_idle.position = _board_center() - DartBoardView.SIZE * 0.5
	if show != _dart_idle.visible:
		_dart_idle.visible = show
		_dart_idle.set_idle(show)
		_dart_drag = false
		_dart_idle.set_pull(Vector2.ZERO)
	# 던질 준비 (1.3.1): 과녁 앞 다트를 잡아 위로 끌어 던진다
	_dart_idle.mouse_filter = Control.MOUSE_FILTER_STOP if show else Control.MOUSE_FILTER_IGNORE


## 꺼낸 낚싯대와 연못을 판 한가운데에 세워 둔다 (굴리기 버튼은 아래에서 파워 게이지를 모은다).
func _refresh_fishing_idle(tool: BaseJudgmentTool) -> void:
	var show: bool = tool is ToolFishing and _roll_view_allowed() and not _fx_busy and not _is_bot_turn() and manager.current_player_id() == _dock_owner() and _fx_on() and not _needs_take_out(tool)
	if _fishing_idle == null:
		if not show:
			return  # 낚싯대를 쓰지 않는 판에서는 3D 화면을 만들지 않는다
		_fishing_idle = V150ToolView.new()
		_fishing_idle.name = "FishingIdle"
		_fishing_idle.visible = false
		add_child(_fishing_idle)
		_fishing_idle.show_rest(&"DICE_FISHING")
	_fishing_idle.position = _board_center() - V140ToolView.SIZE * 0.5 - Vector2(0, 40)
	_fishing_idle.visible = show


## 판 시작: 4라운드 증강(첫 도구 교체) 전에 3D 도구 화면을 하나씩 미리 그려 둔다 (연출이 없는 한가한 순간에만, 보드 밑에 작게).
func _start_tool_warmup() -> void:
	if not _fx_on():
		return  # 연출을 끈 판·즉시 모드 테스트는 3D 연출을 쓰지 않는다
	if _warmup == null:
		_warmup = ToolWarmup.new()
		_warmup.can_step = func() -> bool: return not _fx_busy and not _presentation_active() and not _presenter_showing()
		_warmup.adopt = func(id: StringName, view: Control) -> bool: return _presenter != null and _presenter.adopt_view(id, view)
		add_child(_warmup)
		move_child(_warmup, 0)  # 보드·배경보다 먼저 그려 밑에 깔린다
	_warmup.position = _board_center()
	var held: Array[StringName] = []
	if state != null:
		for player_id: Variant in state.tools:
			if state.tools[player_id] != null:
				held.append(StringName(state.tools[player_id].tool_id))
	_warmup.start(held)


## 증강 드래프트가 열리면 제시된 기물 진화 증강이 줄 수 있는 기물 그림을 미리 읽어 둔다 (최적화, 1.4.0).
## 진화한 기물 그림을 증강 확인 순간에 처음 읽고 줄이면(그림 한 종류에 약 10ms) 그 프레임이 100ms 넘게 멈칫했다.
## 고르는 동안은 화면이 한가하므로 한 프레임에 하나씩 읽는다. 그림만 다루고 규칙·난수와는 상관없다.
func _queue_pawn_art_warm() -> void:
	if not _fx_on() or manager == null:
		return
	var seen: Dictionary = {}
	for entry: Array in _pawn_art_warm:
		seen["%d:%d" % entry] = true
	for player_id: int in _player_ids:
		for augment_id: StringName in manager.draft_offers_for(player_id):
			var def: AugmentDef = AugmentRegistry.get_def(augment_id)
			if def == null or def.category != GameEnums.AugmentCategory.PAWN_EVOLUTION:
				continue
			var kind: int = int(def.payload)
			for unit: int in def.units:
				var key: String = "%d:%d" % [kind, unit]
				if not seen.has(key):
					seen[key] = true
					_pawn_art_warm.append([kind, unit])


func _warm_next_pawn_art() -> void:
	var entry: Array = _pawn_art_warm.pop_front()
	var probe := PlayerPawn.new()
	probe.kind = entry[0] as GameEnums.PawnKind
	probe.unit_no = int(entry[1])
	PawnArt.sprite(probe)  # 결과는 PawnArt 캐시(보이는 영역·256px 사본)에 남는다
	probe.free()  # 그림 경로만 고르는 임시 말: 트리에 붙지 않는 Node2D라 직접 지우지 않으면 한 판 동안 계속 쌓였다 (장시간 시험의 고아 노드)


## 전투 자세 그림을 연출이 없는 순간에 하나씩 읽는다 (연출 도중에 읽으면 그 한 프레임이 눈에 띈다).
func _warm_next_combat_art(delta: float) -> void:
	_combat_art_cooldown -= delta
	if _combat_art_cooldown > 0.0 or _fx_busy or _presentation_active() or _presenter_showing():
		return
	_combat_art_cooldown = COMBAT_ART_GAP
	var entry: Array = _combat_art_warm.pop_front()
	AvatarCombatArt.texture(entry[0], entry[1])


## 미리 그리기 (테스트용).
func tool_warmup() -> ToolWarmup:
	return _warmup


func _refresh_pirate_idle(tool: BaseJudgmentTool) -> void:
	var show: bool = tool is ToolPirateRoulette and _roll_view_allowed() and not _fx_busy and not _is_bot_turn() and manager.current_player_id() == _dock_owner() and _fx_on() and not _needs_take_out(tool)  # 꺼낸 뒤에만 (1.3.1)
	if _pirate_idle == null:
		if not show:
			return  # 해적 룰렛을 쓰지 않는 판에서는 3D 통을 만들지 않는다
		_pirate_idle = PirateBarrelView.new()
		_pirate_idle.name = "PirateIdle"
		_pirate_idle.visible = false
		_pirate_idle.gui_input.connect(_on_pirate_idle_input)
		_pirate_idle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		add_child(_pirate_idle)
	_pirate_idle.position = _board_center() - PirateBarrelView.SIZE * 0.5 - Vector2(0, 40)
	if show:
		var holes: Array = (tool as ToolPirateRoulette).holes.duplicate()
		if not _pirate_idle.visible or _pirate_idle.get_meta("holes", []) != holes:
			_pirate_idle.set_meta("holes", holes)
			_pirate_idle.show_rest(holes)
	_pirate_idle.visible = show
	_pirate_drag = _pirate_drag and show
	_pirate_idle.mouse_filter = Control.MOUSE_FILTER_STOP if show else Control.MOUSE_FILTER_IGNORE


func _holdem_exchange_open(tool: BaseJudgmentTool) -> bool:
	return tool is ToolHoldem and tool.has_pending_state() and manager.current_state == TurnManager.State.PHASE_ROLL_WAIT


func _refresh_holdem_exchange(tool: BaseJudgmentTool) -> void:
	if _holdem_exchange != null and _holdem_exchange.busy: return
	var show: bool = _holdem_exchange_open(tool) and _roll_view_allowed() and not _fx_busy and not _is_bot_turn() and manager.current_player_id() == _dock_owner()
	var key: String = str((tool as ToolHoldem).cards) + ":%d:%d" % [state.round_number, manager.current_player_id()] if show else ""
	if _holdem_exchange != null and key != _holdem_exchange_key:
		_holdem_exchange.queue_free()
		_holdem_exchange = null
	_holdem_exchange_key = key
	if not show or _holdem_exchange != null:
		return
	_create_holdem_exchange((tool as ToolHoldem).cards)
	_holdem_exchange.play_deal()

func _create_holdem_exchange(hand: Array) -> void:
	_holdem_exchange = HoldemExchangePanel.new()
	_holdem_exchange.setup(hand, true)
	_enter_card_view(&"HOLDEM")
	_holdem_exchange.position = _card_table_center()
	_holdem_exchange_key = str(hand)+":%d:%d" % [state.round_number,manager.current_player_id()]
	_holdem_exchange.exchange.connect(func(keep: Array[bool]) -> void: _act(&"roll", {"keep": keep}))
	_holdem_exchange.stand.connect(func() -> void: _act(&"stop"))
	add_child(_holdem_exchange)


## 홀덤 교환 창 (테스트용).
func holdem_exchange_panel() -> HoldemExchangePanel:
	return _holdem_exchange


## 대기 통을 좌우로 끌면 돌아간다 (연출만, 칼이 들어갈 구멍은 엔진이 정한다).
func _on_pirate_idle_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	var press: bool = (button != null and button.button_index == MOUSE_BUTTON_LEFT and button.pressed) or (touch != null and touch.pressed)
	var release: bool = (button != null and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed) or (touch != null and not touch.pressed)
	if press:
		_pirate_drag = true
		_pirate_press = (button.position if button != null else touch.position)
		_pirate_moved = 0.0
		_pirate_idle.accept_event()
	elif release:
		_pirate_idle.accept_event()
		var at: Vector2 = button.position if button != null else touch.position
		var was_drag: bool = _pirate_drag
		_pirate_drag = false
		# 1.3.1: 끌지 않고 누르면 그 구멍에 칼을 꽂는다 (어느 구멍이든 해적이 튀어나올 차례는 같다 - 구멍 번호는 그림만)
		if was_drag and _pirate_moved < 10.0:
			var hole: int = _pirate_idle.hole_at(at)
			if hole >= 0:
				_stab_hole(hole)
	elif (motion != null or drag != null) and _pirate_drag:
		var dx: float = motion.relative.x if motion != null else drag.relative.x
		_pirate_moved += absf(dx) + absf(motion.relative.y if motion != null else drag.relative.y)
		_pirate_idle.spin(dx * 0.012)
		_pirate_idle.accept_event()


## 해적 통의 이 구멍에 칼을 꽂는다 (굴림 행동에 구멍 번호를 싣는다).
func _stab_hole(hole: int) -> void:
	if manager.is_game_over or _ui_busy() or _is_bot_turn() or manager.current_state != TurnManager.State.PHASE_ROLL_WAIT:
		return
	_pending_power = 0.5
	_act(&"roll", {"hole": hole})


## UX-10: 이어서 굴리는 도구(해적·탄산·악어)의 [멈추기]는 늘 화면 가운데 아래 한 자리(STOP_SPOT)에 띄운다.
func _place_stop_center(shown: bool) -> void:
	if not shown or _stop_button.get_parent() == _gun_row:
		if _stop_button.get_parent() == self:
			_stop_button.reparent(_action_row, false)
			_action_row.move_child(_stop_button, 0)
			_stop_button.top_level = false
		return
	if _stop_button.get_parent() != self:
		_stop_button.reparent(self, false)
	_stop_button.custom_minimum_size = STOP_SPOT.size
	_stop_button.add_theme_font_size_override("font_size", 20)
	_stop_button.reset_size()
	_stop_button.position = STOP_SPOT.position + _off_center
	_stop_button.z_index = _roll_button.z_index


## 러시안 룰렛이면 정지 버튼을 [발사] 아래 큰 버튼으로 옮기고, 다른 도구면 원래 자리(우측 버튼 줄)로 돌려보낸다.
func _set_gun_buttons(gun: bool) -> void:
	var wanted_parent: Node = _gun_row if gun else (self if _stop_button.get_parent() == self else _action_row)  # 가운데 아래 [멈추기]는 _place_stop_center가 맡는다
	if _stop_button.get_parent() != wanted_parent:
		_stop_button.reparent(wanted_parent, false)
		if gun:
			wanted_parent.move_child(_stop_button, wanted_parent.get_child_count() - 1)
		else:
			wanted_parent.move_child(_stop_button, 0)
	_stop_button.custom_minimum_size = STOP_SPOT.size if gun else Vector2(150, 30)
	_stop_button.add_theme_font_size_override("font_size", 24 if gun else 13)
	_gun_row.visible = gun and _gun_row.visible


## 주사위 계열 도구인가 (굴림 소리가 주사위 던지는 소리다).
func _is_dice_family(tool: BaseJudgmentTool) -> bool:
	return tool.tool_id == &"D6" or tool.tool_id == &"CHINCHIRO" or tool.tool_id == &"YUT" or tool.tool_id == &"DICE_YACHT" or tool.tool_id == &"DICE_HWATU" or tool.tool_id == &"DICE_MAHJONG" or tool.tool_id == &"DICE_TAROT"


## 굴림 버튼에 쓰는 글자: 도구마다 다르다.
func _roll_button_label(tool: BaseJudgmentTool) -> String:
	if _needs_take_out(tool):
		return "꺼내기"
	if tool is ToolPinball:return "핀볼\n발사 준비"
	# 1.3.1: 던지지 않는 도구는 버튼이 [꺼내기]다. 누르면 그 도구를 판 위로 꺼내고(내려놓기·카드 매트), 실제 조작(고르기·레버·긁기 등)은 꺼낸 도구에서 한다.
	if TAKE_OUT_TOOLS.has(tool.tool_id):
		return "꺼내기"
	if tool is ToolDarts:
		return "다트\n던지기"
	if tool is ToolPirateRoulette:
		return "칼\n꽂기"
	match tool.tool_id:  # 1.4.0 판정 도구
		&"DICE_CROC": return "이빨\n누르기"
		&"DICE_SODA": return "캔\n흔들기"
		&"DICE_FUKUBIKI": return "손잡이\n돌리기"
		&"DICE_KARAOKE": return "노래\n부르기"
		&"DICE_PUNCH": return "펀치\n날리기"  # 1.4.0 M6: 꺼낸 뒤 파워 게이지를 모아 친다
		&"DICE_PENCIL": return "연필\n굴리기"  # 1.5.0
		&"DICE_CLAW": return "인형\n뽑기"
		&"DICE_FISHING": return "낚싯대\n던지기"
	return tr_ui("btn.roll")


## 던지지 않고 "꺼내서" 쓰는 판정 도구 (굴리기 버튼이 [꺼내기]). 던지는 도구(주사위·친치로·윷·다트·야추·핀볼)와
## 자기 조작판이 따로 있는 도구(리볼버·룰렛 원판·해적 통·블랙잭)는 빠진다.
const TAKE_OUT_TOOLS: Array[StringName] = [&"DICE_HWATU", &"HOLDEM", &"SLOT_777", &"DICE_MAHJONG", &"DICE_TAROT", &"DICE_STOCK", &"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE", &"DICE_SCRATCH", &"DICE_DARTS"]
## 꺼내 놓고 그 위에서 다루는 도구 (1.3.1): [꺼내기]를 누르면 판 위에 과녁·해적 통·룰렛 원판·리볼버가 위에서 쿵 떨어지고,
## 그다음 과녁 누르기·구멍 누르기·원판 돌리기·[발사]로 굴린다. 꺼내기 전에는 아무것도 놓여 있지 않다.
## 1.4.0 도구(악어 룰렛·후쿠비키·탄산캔·노래방)도 [꺼내기]로 판 위에 내려놓은 뒤 이빨·손잡이·캔·마이크를 직접 다룬다.
const GATED_TAKE_OUT: Array[StringName] = [&"DICE_DARTS", &"DICE_PIRATE", &"LIFE_ROULETTE", &"REVOLVER", &"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE", &"DICE_PUNCH", &"DICE_CLAW", &"DICE_FISHING"]
const V140_TAKE_OUT: Array[StringName] = [&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE", &"DICE_CLAW"]
var _taken_out_key: String = ""


func _take_out_key() -> String:
	return "%d:%d:%d" % [_take_out_serial, state.round_number if state != null else -1, manager.current_player_id() if manager != null else -1]


## 아직 꺼내지 않은 꺼내 놓는 도구인가 (내 화면에서 내가 굴릴 차례일 때만: 컴퓨터·남의 차례·즉시 모드는 바로 굴린다).
func _needs_take_out(tool: BaseJudgmentTool) -> bool:
	if tool == null or not GATED_TAKE_OUT.has(tool.tool_id) or tool.has_pending_state() or instant_roll_for_test or manager == null:
		return false
	if _is_bot_turn() or manager.current_player_id() != _dock_owner():
		return false
	return _taken_out_key != _take_out_key()


## [꺼내기]: 도구를 판 위로 꺼낸다 (굴림은 아직이다). 꺼낸 물건은 위에서 쿵 떨어진다.
func _take_out(tool: BaseJudgmentTool) -> void:
	if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN:
		_act(&"proceed")
	_taken_out_key = _take_out_key()
	_refresh_all()
	if V140_TAKE_OUT.has(tool.tool_id):
		_open_v140_control(tool, true)  # 판 위에 내려놓고 그 자리에서 다룬다
		if _choice_overlay is V140DirectControl:
			_drop_in((_choice_overlay as V140DirectControl)._panel)
		return
	var dropped: Array[CanvasItem] = []
	match tool.tool_id:
		&"DICE_DARTS": dropped = [_dart_idle]
		&"DICE_PIRATE": dropped = [_pirate_idle]
		&"DICE_FISHING": dropped = [_fishing_idle]
		_: dropped = [_roll_pad]
	for node: CanvasItem in dropped:
		if node != null and node.visible:
			_drop_in(node as Control)


## 위에서 쿵 떨어져 놓인다 (꺼내기). 놓인 자리는 그대로 두고 그림만 위에서 떨어진다.
func _drop_in(node: Control) -> void:
	if node == null or not _fx_on():
		return
	var target: Vector2 = node.position
	var base_scale: Vector2 = node.scale
	node.position = target - Vector2(0.0, RollPresenter.DROP_HEIGHT)
	node.modulate.a = 0.0
	var fall := node.create_tween()
	fall.tween_property(node, "position", target, RollPresenter.DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.parallel().tween_property(node, "modulate:a", 1.0, RollPresenter.DROP_TIME * 0.3)
	fall.tween_callback(func() -> void: Sfx.play(&"thud", -3.0, 0.0, 0.8))
	fall.tween_property(node, "scale", base_scale * Vector2(1.0 + RollPresenter.DROP_SQUASH, 1.0 - RollPresenter.DROP_SQUASH), 0.06)
	fall.tween_property(node, "scale", base_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 굴림 조작 방식: 차징형(기본 주사위·윷·친치로)은 보드 아래 작은 굴리기 버튼+파워 게이지, 그 외(룰렛 원판·리볼버·홀덤/슬롯 큰 버튼)는 보드 한가운데에 크게 보여 준다.
func _roll_mode_for(tool: BaseJudgmentTool) -> StringName:
	if _needs_take_out(tool):
		return &"big"  # 꺼내기 전: 가운데 큰 [꺼내기] 버튼만
	if tool is ToolDarts:
		return &"darts"
	if tool is ToolLifeRoulette:
		return &"wheel"
	if tool is ToolRussianRoulette:
		return &"gun"
	if tool is ToolHoldem or tool is ToolSlot777 or tool is ToolHwatu or tool is ToolMahjong or tool is ToolTarot:
		return &"big"
	if tool is ToolYacht or tool is ToolBlackjack:
		return &"stage"
	if tool is ToolPinball:
		return &"pinball"
	if tool is ToolPirateRoulette:
		return &"pirate"  # 1.3.1: 보드 위 해적통 아래에 [칼 꽂기]
	return &"charge"


## 내 판정 도구에 맞는 굴림 위젯을 보여 준다.
## 굴리기 화면(굴리기 버튼·룰렛/리볼버 패드·야추/블랙잭/핀볼 스테이지)을 띄워도 되는가.
## 앞선 연출이 하나라도 남아 있으면(라운드·차례 배너, 연출 큐, 처치 컷인, 오프닝·드래프트·확인 창) 띄우지 않는다.
## 카드를 끌거나 칸을 고르는 중, 필살기를 겨누는 중에도 화면을 끄고 그 연출을 보여 준다 (끝나면 다시 뜬다).
## 강화 망치의 [더 강화! / 멈추기] 창이 떠 있는 동안인가: 이 창이 보드 한가운데를 쓰므로 굴림 위젯(리볼버·룰렛 패드, 굴리기 버튼, 야추·블랙잭·핀볼 판)은 그 위에 겹쳐 뜨지 않는다.
func _hammer_choice_open() -> bool:
	return manager != null and state != null and manager.hammer_pending(manager.current_player_id()) and not manager.is_game_over


func _roll_view_allowed() -> bool:
	var augment_stage := get_node_or_null("AugmentActionMotion") as V140AugmentMotion
	if augment_stage != null and not augment_stage.complete: return false
	if _choice_overlay!=null or _result_overlay!=null or _zoom_view!=null:return false
	if _hammer_choice_open():return false  # 2026-11-05 제보: 리볼버에 강화를 쓰면 강화 창과 리볼버 패드가 겹쳤다
	if manager.is_game_over or not (manager.current_state == TurnManager.State.PHASE_TURN_BEGIN or manager.current_state == TurnManager.State.PHASE_ROLL_WAIT):
		return false
	if _intro_blocks() or _turn_banner_pending() or (_announcer != null and _announcer.holding()):
		return false
	if _presentation_active() or (_capture_cutin != null and _capture_cutin.busy()) or _stage_warps > 0:
		return false
	if _foreign_roll_fx():
		return false  # 앞 사람의 굴림 연출(리볼버·룰렛·주사위 등)이 아직 보이는 동안 다음 사람의 굴리기 화면을 겹쳐 띄우지 않는다
	if _tile_pick_active or _aim_pawn != -1 or _drag_active:
		return false
	if _draft_overlay != null or (_review_overlay != null and is_instance_valid(_review_overlay)):
		return false
	if _duel_arena != null and is_instance_valid(_duel_arena) and _duel_arena.visible:
		return false  # 굴리기 전 카드로 시작된 결투장 위에 야추·블랙잭 판이 겹쳐 뜨지 않게
	return true


## Keep the history beside the tool, independent of throw motion and banners.
func _place_roll_history() -> void:
	if _roll_history==null or not _roll_history.visible: return
	var stage := _stage_for(_roll_history.tool_id)
	var at: Vector2
	if stage!=null:
		_roll_history.set_width(stage.size.x)
		at = stage.position-Vector2(0,_roll_history.size.y+12)
		if at.y<12: at = stage.position+Vector2(0,stage.size.y+12)
	else:
		_roll_history.set_width(RollHistory.WIDTH)
		var half := 205.0 if _roll_history.tool_id in [&"REVOLVER",&"LIFE_ROULETTE"] else 170.0
		at = _board_center()+Vector2(-half-_roll_history.custom_minimum_size.x-14,-10-_roll_history.size.y*0.5)
	_roll_history.position = at.clamp(Vector2(12,12),get_viewport_rect().size-_roll_history.size-Vector2(12,12))


func _refresh_roll_pad() -> void:
	# A fired outcome advances the engine turn immediately. Keep the current
	# visual until its local timeline finishes, even if the next tool differs.
	if _fx_busy and _roll_pad.active:
		_roll_pad.set_enabled(false)
		_gun_row.visible = _roll_pad.kind == RollPad.Kind.REVOLVER
		return
	var owner_tool: BaseJudgmentTool = state.tools[_dock_owner()]
	var mode: StringName = _roll_mode_for(owner_tool)
	var wanted: RollPad.Kind = RollPad.Kind.NONE
	if mode == &"wheel":
		wanted = RollPad.Kind.ROULETTE
	elif mode == &"gun":
		wanted = RollPad.Kind.REVOLVER
	_roll_pad.instant = instant_roll_for_test
	if _roll_pad.kind != wanted:
		_roll_pad.set_kind(wanted)
	if mode == &"big" or mode == &"charge" or mode == &"pinball" or mode == &"darts" or mode == &"pirate":
		_roll_button.text = _roll_button_label(owner_tool)  # 글자를 먼저 바꿔야 새 크기가 이전 글자 폭에 눌리지 않는다
	if mode != _roll_geometry:
		_set_roll_geometry(mode)
	# 굴림 위젯은 굴릴 차례에만 보인다. 굴림이 끝나면 지워서 보드 한가운데가 가리지 않게 한다 (룰렛·리볼버 패드는 돌아가는 연출 중에는 남긴다).
	# 중앙 알림(라운드 시작·차례 알림 등)·오프닝이 떠 있는 동안에는 숨겼다가, 알림이 끝나면(drained -> _refresh_all) 다시 나온다.
	var roll_phase: bool = _roll_view_allowed() and not _is_bot_turn()
	# 연출 중에 남겨 두는 것은 '내 도구'가 굴러가는 연출일 때뿐이다 (다른 사람이 굴리는 동안 내 리볼버·룰렛이 밑에 비치지 않게).
	# 앞 사람의 굴림 연출기(_presenter)가 아직 보이면 그 _fx_busy는 내 도구의 연출이 아니다 (차례가 막 넘어온 순간 내 리볼버가 먼저 떴다 숨는 깜빡임 방지).
	var own_fx: bool = _fx_busy and manager.current_player_id() == _dock_owner() and not _presenter_showing()
	_roll_button.visible = wanted == RollPad.Kind.NONE and roll_phase and mode != &"stage" and not _holdem_exchange_open(owner_tool) and mode != &"darts" and mode != &"pirate"  # 홀덤 교환 중에는 교환 창 버튼으로. 꺼낸 과녁·해적 통은 그 물건을 눌러서 (1.3.1)
	# 리볼버가 '준비' 중이라 active여도, 막는 중앙 알림(카드·공격·방어 도장)이 떠 있는 동안에는 숨긴다 (도장 밑에 총이 비치지 않게). 쏘는 중에는 그대로.
	var pad_busy: bool = _roll_pad.active and not (_roll_pad.preparing and ((_announcer != null and _announcer.holding()) or _presentation_active()))
	if _hammer_choice_open() and not _fx_busy:
		pad_busy = false  # 이미 장전돼 있던 리볼버·돌고 있던 룰렛도 강화 창이 떠 있는 동안에는 가린다
		own_fx = false
	if wanted != RollPad.Kind.NONE:
		_roll_pad.visible = roll_phase or own_fx or pad_busy
	_gun_row.visible = wanted == RollPad.Kind.REVOLVER and (roll_phase or own_fx or pad_busy)
	if mode == &"big" or mode == &"charge" or mode == &"pinball" or mode == &"darts" or mode == &"pirate":
		_roll_button.text = _roll_button_label(owner_tool)
	_roll_pad.set_enabled(not _roll_button.disabled)
	if wanted == RollPad.Kind.REVOLVER and roll_phase and not _ui_busy():
		var gun_key: String = "%d:%d:%d:%d" % [state.get_instance_id(),state.round_number,_dock_owner(),owner_tool.get_instance_id()]
		_roll_pad.ensure_revolver_prepared(gun_key,owner_tool.has_pending_state())


## 던지는 도구(주사위·친치로·윷)의 굴리기 버튼 가운데 높이 (1.3.1: 380 → 450, 버튼 위 도구 소품도 같이 내려온다).
const CHARGE_BUTTON_Y: float = 450.0


## 굴림 위젯의 크기·위치를 방식에 맞춘다: charge는 중앙 무대 아래쪽에 작게(120px), 그 외는 보드 한가운데 크게(버튼 190px / 패드 1.9배).
func _set_roll_geometry(mode: StringName) -> void:
	_roll_geometry = mode
	var big: bool = mode != &"charge" and mode != &"pinball"
	var diameter: float = 190.0 if mode == &"big" else (110.0 if mode == &"pinball" else 120.0)
	# 1.3.1: 던지는 도구(charge)의 굴리기 버튼은 판 아래쪽으로 내리고, 버튼 위에 놓인 주사위·친치로·윷이 그만큼 판 가운데로 내려온다
	var center: Vector2 = Vector2(683.0, 335.0) if mode == &"big" else (Vector2(940.0, 470.0) if mode == &"pinball" else Vector2(683.0, CHARGE_BUTTON_Y))
	if mode == &"darts":
		diameter = 104.0
		center = Vector2(953.0, 350.0)  # Beside the board, clear of the face and the tool-info panel.
	elif mode == &"pirate":
		diameter = 112.0
		center = _board_center() + Vector2(0.0, 190.0)  # 해적통(보드 가운데 조금 위) 바로 아래
	_roll_button.custom_minimum_size = Vector2(diameter, diameter)
	_roll_button.size = Vector2(diameter, diameter)
	_roll_button.add_theme_font_size_override("font_size", 32 if mode == &"big" else 24)
	_apply_round_button_style(_roll_button, Color("2b8a3e"))
	_set_layout_base(_roll_button, center - Vector2(diameter, diameter) / 2.0)
	_roll_pad.pivot_offset = _roll_pad.size / 2.0
	_roll_pad.scale = Vector2(1.9, 1.9) if big else Vector2.ONE
	_roll_pad.set_text_scale(_roll_pad.scale.x)  # 키운 패드의 글자는 화면 픽셀 크기로 다시 그린다 (흐림 방지)
	_apply_layout_now()


## 등록된 배치 노드의 기준 위치를 바꾼다.
func _set_layout_base(node: CanvasItem, base: Vector2) -> void:
	for entry: Dictionary in _layout_entries:
		if entry["node"] == node:
			entry["base"] = base


func _apply_layout_now() -> void:
	var window_size: Vector2i = DisplayServer.window_get_size()
	layout_for(get_viewport_rect().size if window_size.x > 0 and window_size.y > 0 else DESIGN_SIZE)


## 룰렛 원판을 돌려 놓았다: 돌린 속도가 연출 세기가 되고 굴림은 평소처럼 엔진이 정한다.
func _on_pad_spin_released(power: float) -> void:
	_roll_with_power(power)


func _on_pad_trigger_pulled() -> void:
	if _roll_pad.preparing or _roll_pad.active:
		return
	_roll_with_power(0.5)


func _roll_with_power(power: float, charged: bool = false) -> void:
	_pending_power = power
	if manager.is_game_over or _roll_button.disabled or _ui_busy() or _is_bot_turn() or _roll_pad.preparing:
		return
	if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN:
		_act(&"proceed")
	if manager.current_state == TurnManager.State.PHASE_ROLL_WAIT:
		_pinball_ready_key = ""
		_act(&"roll", {"power": power} if charged else {})


func _hint_text(current_phase: TurnManager.State, tool: BaseJudgmentTool) -> String:
	if manager.is_game_over:
		return "게임 종료. [새 게임]으로 다시 시작하세요."
	if _fx_busy:
		return "굴러가는 중..."
	if manager.counter_pending():
		var victim: int = int(manager.pending_counter()["victim"])
		if _reaction_holder() == victim:
			return "공격당했습니다! 가운데 방어 팝업에서 방어 카드를 고르거나 [그냥 맞기]를 누르세요. 시간이 지나면 그냥 맞습니다."
		return "%s이(가) 방어할지 고르는 중입니다..." % _player_name(victim)
	if _is_bot_turn() and not manager.stack_offer_pending() and current_phase != TurnManager.State.PHASE_INTERRUPT_ROLL and current_phase != TurnManager.State.PHASE_RESOLUTION:
		if net != null and not net.is_bot(manager.current_player_id()):
			return "%s 님의 차례입니다. 기다려 주세요..." % _player_name(manager.current_player_id())
		return "P%d (AI 봇)가 생각하는 중입니다..." % manager.current_player_id()
	if (current_phase == TurnManager.State.PHASE_INTERRUPT_ROLL or current_phase == TurnManager.State.PHASE_RESOLUTION) and not manager.stack_offer_pending():
		return "정산 중입니다..."
	if manager.stack_offer_pending():
		return "아군 말 업기: [업기 (하나로 합체)] 또는 [그냥 두기 (개별 유지)]를 고르세요. (시간이 지나면 자동으로 업기)"
	if _tile_pick_active:
		return "타일 선택 모드: 보드판에서 사용할 타일(초록 테두리)을 클릭하세요. 취소는 ESC 또는 오른쪽 클릭."
	match current_phase:
		TurnManager.State.PHASE_TURN_BEGIN:
			if manager.appease_pending():
				return "회유책: 걸린 디버프를 풀지 고르세요. [회유책 쓰기] 또는 [그냥 두기]"
			if TAKE_OUT_TOOLS.has(tool.tool_id):
				return "카드(▣ 표시는 타일을 클릭해 설치/소환)를 쓰거나 [꺼내기] 버튼(또는 스페이스)으로 판정 도구를 꺼내세요. (판정 도구: %s)" % tool.display_name
			return "카드(▣ 표시는 타일을 클릭해 설치/소환)를 쓰거나 [굴리기] 버튼(또는 스페이스)을 한 번 누르세요. (판정 도구: %s)" % tool.display_name
		TurnManager.State.PHASE_ROLL_WAIT:
			if tool.has_pending_state() and tool is ToolYacht:
				return "고정할 주사위를 클릭하고 [나머지 다시 굴리기], 마음에 들면 [현재 족보로 이동 확정]을 누르세요."
			if tool.has_pending_state() and tool is ToolBlackjack:
				return "[히트]로 카드를 더 뽑거나 [스탠드]로 (합계-10)칸 이동을 확정하세요. 22 이상이면 버스트!"
			if tool.has_pending_state() and tool is ToolPirateRoulette:
				return "칼을 더 꽂거나, 멈추고 누적 칸수만큼 이동하세요. 해적이 튀어나오면 누적이 사라져요!"
			if tool.has_pending_state():
				return "계속 당기거나, 멈추고 누적 칸수만큼 이동하세요. 깃발이 나오면 누적이 사라져요!"
			return "다시 굴려야 합니다 (재굴림)." if not manager.move_queue.is_empty() else "굴리기 버튼(또는 스페이스)을 한 번 누르세요."
		TurnManager.State.PHASE_INTERRUPT_ROLL:
			return "[개입 기회! 카드를 사용하거나 '패스'를 누르세요]  눈금이 정해졌습니다. 개입 카드를 가진 플레이어는 지금 카드를 누르세요."
		TurnManager.State.PHASE_SELECT_PAWN:
			return "이동할 말을 고르세요 (버튼에 마우스를 올리면 도착 경로가 노란 테두리로 보입니다)."
		TurnManager.State.PHASE_RESOLUTION:
			return "[개입 기회! 카드를 사용하거나 '패스'를 누르세요]  잡힌 플레이어는 [바이츠 더 더스트]로 되감을 수 있습니다."
		TurnManager.State.PHASE_MOVING_STEP:
			return "말이 한 칸씩 이동합니다..."
		TurnManager.State.PHASE_ROUND_START:
			return "라운드 시작 증강 드래프트 중입니다."
	return ""


# ---------------------------------------------------------------------------
# 버튼 입력 (모든 행동은 TurnManager.act()로만 보낸다)
# ---------------------------------------------------------------------------

## 변신!(ACT_28)으로 따라 하는 카드의 고르기 흐름이 열려 있다: {"player": 낸 사람, "source": 따라 한 카드}.
## 그 흐름이 마지막에 따라 한 카드를 내면 변신!을 내는 것으로 바꿔 보낸다.
var _mimic_pending: Dictionary = {}


func _act(action: StringName, params: Dictionary = {}) -> void:
	if params.get("player_id") == null:
		params["player_id"] = manager.current_player_id()
	if action == &"play_card" and not _mimic_pending.is_empty():
		if StringName(params.get("card_id", &"")) == StringName(_mimic_pending["source"]) and int(params["player_id"]) == int(_mimic_pending["player"]):
			params["card_id"] = &"ACT_28"
		_mimic_pending = {}
	manager.act(action, params)
	_refresh_all()


func _on_roll_pressed(power_override: float = -1.0) -> void:
	# 게이지를 모았으면 그 값, 아니면(짧게 누름·게이지 없는 도구) 경쾌한 고정값을 연출 세기로 쓴다.
	var charged: float = power_override if power_override>=0.0 else _take_charge()
	if power_override>=0.0: _stop_charge()
	_pending_power = charged if charged >= 0.0 else ONE_CLICK_POWER
	var gauge_params: Dictionary = {"power": charged} if charged >= 0.0 else {}  # 게이지를 모아 던졌을 때만 엔진에 값을 보낸다 (1.3.1 풀 파워)
	if manager.is_game_over or _roll_button.disabled or _ui_busy() or _is_bot_turn() or _roll_pad.preparing:
		return  # 리볼버 장전 연출 중에 쏘면 3D 화면에 장전 자세가 한두 프레임 다시 비친다 (발사 버튼과 같은 조건)
	var tool: BaseJudgmentTool = state.tools[_dock_owner()]
	if _needs_take_out(tool):
		_take_out(tool)  # 꺼내기만 한다: 과녁·해적 통·룰렛·리볼버를 판 위에 꺼내 놓는다
		return
	if tool is ToolCrocRoulette:
		_open_v140_control(tool)
		return
	if tool.tool_id in [&"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE", &"DICE_CLAW"] and not instant_roll_for_test:
		_open_v140_control(tool)
		return
	# Yut, Mahjong, cards, roulette, slots and the toy gun emit their own
	if tool is ToolPinball and _pinball_ready_key!=_pinball_key():
		if manager.current_state==TurnManager.State.PHASE_TURN_BEGIN:_act(&"proceed")
		_pinball_ready_key=_pinball_key()
		_refresh_all()
		return
	# material sounds at animation cues. Only dice need the generic clatter.
	if _is_dice_family(tool) and tool.tool_id != &"YUT":
		Sfx.play(&"dice_roll")
	var params: Dictionary = gauge_params
	if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN:
		_act(&"proceed")
	if manager.current_state == TurnManager.State.PHASE_ROLL_WAIT:
		if _open_tool_pick(tool):
			return  # 뒷면을 직접 고른 뒤에 굴린다 (_on_tool_picked)
		_act(&"roll", params)


## 스페이스 키 한 번으로 굴린다 (굴림 버튼을 한 번 누른 것과 같다).
## 야추는 처음 굴리기·다시 굴리기, 블랙잭은 첫 [카드 받기]까지 스페이스로 된다 (핀볼은 발사 버튼으로만).
func _roll_by_key() -> void:
	if _presenter != null and _presenter.manual_tap():
		return  # 슬롯머신: 스페이스로 다음 릴을 멈춘다
	if _roll_button.disabled or _ui_busy() or manager.is_game_over or _stack_overlay != null or _is_bot_turn() or _tile_pick_active:
		return
	if state != null and _holdem_exchange_open(state.tools[manager.current_player_id()]):
		return  # 홀덤 교환은 창의 버튼으로만 (스페이스로 다섯 장을 다 바꾸지 않게)
	if state != null and _is_stage_tool(state.tools[manager.current_player_id()].tool_id):
		match state.tools[manager.current_player_id()].tool_id:
			&"DICE_YACHT": _stage_yacht.roll_by_key()
			&"DICE_BLACKJACK": _stage_blackjack.roll_by_key()
		return
	_on_roll_pressed()


func _on_stop_pressed() -> void:
	if _stop_button.disabled or _roll_pad.active or _is_bot_turn() or manager.is_game_over or manager.current_player_id() != _dock_owner():
		return  # 리볼버가 철컥하는 연출 중(버튼 모양은 그대로 둔다)에는 정지를 받지 않는다
	var tool: BaseJudgmentTool = state.tools[manager.current_player_id()]
	if _needs_take_out(tool):
		_take_out(tool)  # 꺼내기 전이면 먼저 판 위에 꺼내 놓는다
		return
	if tool is ToolSodaShake and not instant_roll_for_test:
		_open_v140_control(tool)
		if _choice_overlay is V140DirectControl: (_choice_overlay as V140DirectControl)._commit(&"stop", {})
		return
	if tool is ToolSodaShake and not tool.has_pending_state():
		if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN:
			_act(&"proceed")
		_act(&"roll", {"open": true})  # 탄산캔: 흔들지 않고 바로 따기
		return
	_act(&"stop")


func _on_skip_pressed() -> void:
	manager.force_timeout()
	_refresh_all()




func _on_pawn_pressed(pawn_id: int) -> void:
	_stop_pawn_flash()
	_clear_highlight()
	var player_id: int = manager.current_player_id()
	if manager.can_split_roll(player_id):
		# 그림자 분신술 (ACT_32): 이 말이 먼저 갈 칸 수를 고르면 나머지는 다른 말이 간다
		var total: int = int(manager.move_queue[0])
		var steps: Array[Dictionary] = []
		for first: int in range(1, total):
			steps.append({"label": "%d칸 + %d칸" % [first, total - first], "value": first})
		steps.append({"label": "나누지 않고 %d칸 모두" % total, "value": 0})
		_show_choice("그림자 분신술! 이 말이 먼저 갈 칸 수", steps, func(first: Variant) -> void: _act(&"select_pawn", {"pawn_id": pawn_id, "split": int(first)}), 3)
		return
	_act(&"select_pawn", {"pawn_id": pawn_id})


func _on_add_law_pressed(law_id: String) -> void:
	if state.rulebook.has_law(law_id):
		_log_line("[%s]는 이미 법전에 있습니다." % law_id, Color("868e96"))
		return
	state.rulebook.enqueue_law(LawRegistry.create(law_id))
	_refresh_all()


func _on_tool_selected(index: int) -> void:
	var player_id: int = manager.current_player_id()
	var new_tool: BaseJudgmentTool = ToolRegistry.create(ToolRegistry.ALL_IDS[index])
	state.tools[player_id] = new_tool
	_log_line("P%d의 판정 도구를 [%s](으)로 바꿨습니다." % [player_id, new_tool.display_name], Color("adb5bd"))
	_refresh_all()


func _on_grant_card_pressed() -> void:
	var card_id: StringName = _card_option.get_item_metadata(_card_option.selected)
	if not state.give_card(manager.current_player_id(), card_id):
		_log_line("손패가 가득 찼습니다.", Color("868e96"))
	_refresh_all()


func _on_spawn_npc_pressed(behavior: GameEnums.NpcBehavior, tile: int) -> void:
	var display_id: StringName = &"SUM_01" if behavior == GameEnums.NpcBehavior.CHASE_NEAREST else &"SUM_02"
	state.spawn_npc(tile, behavior, manager.current_player_id(), display_id)


## UX-06: 지금 쓸 수 없는 카드·필살기를 눌렀다 → 로그만 남기지 않고 가운데에 한 줄 사유를 띄운다 (눌러도 반응이 없는 것처럼 보이지 않게).
func _refuse_card(reason: String) -> void:
	_log_line(reason, Color("868e96"))
	_show_center_banner(reason, Color("ff8787"))
	Sfx.play(&"bad", -6.0)


func _on_card_pressed(player_id: int, card_id: StringName) -> void:
	var card: BaseCard = CardRegistry.get_card(card_id)
	if card is CardCounter:
		if manager.counter_pending() and int(manager.pending_counter()["victim"]) == player_id and card.could_play(state, player_id):
			_on_reaction_use(player_id, card_id)
		else:
			_refuse_card("[%s] 방어 카드는 공격을 받았을 때 뜨는 방어 팝업에서 씁니다." % card.display_name)
		return
	var blocked: String = _card_block_reason(player_id, card)
	if blocked != "":
		_log_line(blocked, Color("ff8787"))
		_show_center_banner(blocked, Color("ff8787"))  # 숨은 로그만 남기면 눌러도 아무 반응이 없는 것처럼 보인다
		Sfx.play(&"bad", -6.0)
		return
	_mimic_pending = {}
	if card_id == &"ACT_28":
		# 변신!: 따라 할 카드가 있으면 그 카드의 고르기 흐름을 그대로 열고, 마지막에 변신!으로 낸다 (D4: 대상은 내가 새로 고른다)
		var copied: StringName = CardMimic.source(state, player_id)
		if copied == &"":
			_act(&"play_card", {"player_id": player_id, "card_id": card_id})
			return
		_mimic_pending = {"player": player_id, "source": copied}
		card_id = copied
		card = CardRegistry.get_card(copied)
	if card.needs_tile():
		_begin_tile_pick(player_id, card_id)
		return
	match card_id:
		&"ACT_02":
			_begin_snipe_pick(player_id, card_id)
		&"ACT_09", &"ACT_09A", &"ACT_09B", &"ACT_09C", &"ACT_09D", &"ACT_09E", &"ACT_09F", &"ACT_09G":
			if DuelRules.targets(state, player_id).is_empty():
				_refuse_card("[%s] 보드 위에 나와 있는 상대 말이 없습니다." % card.display_name)
				return
			var duel_target: int = _duel_drop_target
			_duel_drop_target = -1
			_act(&"play_card", {"player_id": player_id, "card_id": card_id, "target_player": duel_target})
		&"ACT_06":
			var options: Array[Dictionary] = []
			for choice: Dictionary in CardObjection.choices(state):
				var law: VictoryLaw = LawRegistry.create(choice["law_id"]) as VictoryLaw
				var target: int = int(choice["target_player"])
				options.append({"label": "%s - %s (%d%s)" % [_player_name(target), law.law_name, law.progress(state, target), law.unit()], "value": choice})
			if options.is_empty():
				_refuse_card("초기화할 특수 승리 기록이 없습니다.")
				return
			_show_choice("이의 있음! 누구의 어떤 기록을 0으로 되돌릴까요?", options, _play_card_with_dict.bind(player_id, card_id))
		&"ACT_07":
			var sides: Array[Dictionary] = []
			for side: int in 4:
				if TowerCommand.has_attachments(state, side):
					var tiles: Array[int] = TowerCommand.side_tiles(side)
					sides.append({"label": "%d번 변 (%d~%d번 칸)" % [side + 1, tiles[0], tiles[-1]], "value": side})
			if sides.is_empty():
				_refuse_card("무너뜨릴 설치물이 보드에 없습니다.")
				return
			_show_choice("무너지는 탑! 설치물을 무너뜨릴 변을 고르세요", sides, _play_card_with.bind(player_id, card_id, "side"))
		&"ACT_11":
			var faces: Array[Dictionary] = []
			for steps: int in range(CardStatus.MIN_STEPS, CardStatus.MAX_STEPS + 1):
				faces.append({"label": "%d칸" % steps, "value": steps})
			_show_choice("싸늘한 밑장빼기! 다음 굴림 결과를 고르세요", faces, _play_card_with.bind(player_id, card_id, "steps"), 3)
		&"ACT_18", &"ACT_19":  # 방해령 베루·사리: 옮길 말을 고른다 (적 말 / 내 말)
			var pawn_options: Array[Dictionary] = []
			var candidates: Array[PlayerPawn] = HauntCommand.shove_targets(state, player_id) if card_id == &"ACT_18" else HauntCommand.pull_targets(state, player_id)
			for pawn: PlayerPawn in candidates:
				pawn_options.append({"label": "%s · %d번 말 (%d번 칸)" % [_player_name(pawn.owner_id), pawn.slot, pawn.current_tile_idx], "name": _player_name(pawn.owner_id), "detail": "%d번 말 · %d번 칸" % [pawn.slot, pawn.current_tile_idx], "pawn": pawn, "value": pawn.entity_id})
			if pawn_options.is_empty():
				return
			_show_choice(("[%s] 뒤로 밀 적 말을 고르세요" if card_id == &"ACT_18" else "[%s] 앞으로 당길 내 말을 고르세요") % card.display_name, pawn_options, _play_card_with.bind(player_id, card_id, "pawn_id"))
		&"ACT_21":  # 펭짱 8호: 펭귄을 날릴 내 말을 고르고 알까기 조준 모드로
			var origins: Array[Dictionary] = []
			for origin: PlayerPawn in PenguinCommand.origins(state, player_id):
				origins.append({"label": "%s · %d번 말 (%d번 칸)" % [_player_name(origin.owner_id), origin.slot, origin.current_tile_idx], "name": _player_name(origin.owner_id), "detail": "%d번 말 · %d번 칸" % [origin.slot, origin.current_tile_idx], "pawn": origin, "value": origin.entity_id})
			if origins.is_empty():
				return
			_show_choice("[%s] 펭귄을 날릴 내 말을 고르세요" % card.display_name, origins, _on_penguin_origin_picked.bind(player_id, card_id))
		&"ACT_22":  # 긴급 엄폐: 박스를 씌울 내 말
			var covers: Array[Dictionary] = []
			for cover: PlayerPawn in CoverCommand.targets(state, player_id):
				covers.append({"label": "%s · %d번 말 (%d번 칸)" % [_player_name(cover.owner_id), cover.slot, cover.current_tile_idx], "name": _player_name(cover.owner_id), "detail": "%d번 말 · %d번 칸" % [cover.slot, cover.current_tile_idx], "pawn": cover, "value": cover.entity_id})
			if covers.is_empty():
				return
			_show_choice("[%s] 박스를 씌울 내 말을 고르세요" % card.display_name, covers, _play_card_with.bind(player_id, card_id, "pawn_id"))
		&"ACT_26":  # 수은 가드: 수은 보호막을 씌울 내 말
			var coats: Array[Dictionary] = []
			for coat: PlayerPawn in CardMercury.targets(state, player_id):
				coats.append({"label": "%s · %d번 말 (%d번 칸)" % [_player_name(coat.owner_id), coat.slot, coat.current_tile_idx], "name": _player_name(coat.owner_id), "detail": "%d번 말 · %d번 칸" % [coat.slot, coat.current_tile_idx], "pawn": coat, "value": coat.entity_id})
			if coats.is_empty():
				return
			_show_choice("[%s] 수은 보호막을 씌울 내 말을 고르세요" % card.display_name, coats, _play_card_with.bind(player_id, card_id, "pawn_id"))
		&"ACT_14", &"ACT_15", &"ACT_20", &"ACT_23":
			var targets: Array[Dictionary] = []
			for target: int in StatusCardCommand.targets(state, player_id):
				targets.append({"label": _player_name(target), "portrait": _choice_portrait(target), "value": target})
			if targets.is_empty():
				return
			_show_choice("[%s] 대상을 고르세요" % card.display_name, targets, _play_card_with.bind(player_id, card_id, "target_player"), 3)
		&"ACT_29":  # OMR 밀려 쓰기 (1.5.0 M4): 모두를 앞으로 밀지 뒤로 밀지 고른다
			_show_choice("[%s] 어느 쪽으로 밀려 쓸까요?" % card.display_name, [{"label": "전원 앞으로 +1", "value": 1}, {"label": "전원 뒤로 -1", "value": -1}], _play_card_with.bind(player_id, card_id, "direction"))
		&"ACT_30":  # 트릭 (1.5.0 M4): 다음 차례의 판정 도구를 바꿀 상대
			var tricked: Array[Dictionary] = []
			for target: int in ToolTrickCommand.targets(state, player_id):
				tricked.append({"label": _player_name(target), "portrait": _choice_portrait(target), "value": target})
			if tricked.is_empty():
				_refuse_card("[%s] 걸 수 있는 상대가 없습니다." % card.display_name)
				return
			_show_choice("[%s] 대상을 고르세요" % card.display_name, tricked, _play_card_with.bind(player_id, card_id, "target_player"), 3)
		&"ACT_31":  # 서버 롤백 (1.4.0, D1): 상대를 고르면 그 손패가 내 화면에만 펼쳐지고, 태울 1장을 고른다
			var victims: Array[Dictionary] = []
			for target: int in CardRollback.targets(state, player_id):
				victims.append({"label": "%s (%d장)" % [_player_name(target), (state.hands[target] as Array).size()], "portrait": _choice_portrait(target), "value": target})
			if victims.is_empty():
				_refuse_card("[%s] 손패가 있는 상대가 없습니다." % card.display_name)
				return
			_show_choice("[%s] 손패를 볼 상대를 고르세요" % card.display_name, victims, _on_rollback_target_picked.bind(player_id, card_id), 3)
		_:
			_act(&"play_card", {"player_id": player_id, "card_id": card_id})


## 서버 롤백: 고른 상대의 손패를 보여 주고 태울 카드를 고른다.
func _on_rollback_target_picked(value: Variant, player_id: int, card_id: StringName) -> void:
	var target: int = int(value)
	var cards: Array[Dictionary] = []
	var hand: Array = state.hands.get(target, [])
	for index: int in hand.size():
		var held: BaseCard = CardRegistry.get_card(hand[index])
		cards.append({"label": "[%s] %s" % [held.display_name, card_summary(held.card_id)], "value": {"target_player": target, "card_index": index}})
	if cards.is_empty():
		return
	_show_choice("[서버 롤백] %s의 손패 · 덱 맨 밑으로 보낼 1장" % _player_name(target), cards, _play_card_with_dict.bind(player_id, card_id))


## 펭짱 8호: 고른 말에서 알까기 조준 모드를 연다 (놓으면 각도·세기로 카드 사용).
func _on_penguin_origin_picked(value: Variant, player_id: int, card_id: StringName) -> void:
	var pawn: PlayerPawn = state.get_pawn(int(value))
	if pawn == null:
		return
	_aim_card = card_id
	_aim_card_player = player_id
	_begin_aim(pawn)


func _play_card_with(value: Variant, player_id: int, card_id: StringName, param_name: String) -> void:
	_act(&"play_card", {"player_id": player_id, "card_id": card_id, param_name: value})


func _play_card_with_dict(value: Variant, player_id: int, card_id: StringName) -> void:
	var params: Dictionary = (value as Dictionary).duplicate()
	params["player_id"] = player_id
	params["card_id"] = card_id
	_act(&"play_card", params)


# ---------------------------------------------------------------------------
# 1회용 필살기 (기물 독의 [필살기 발동] 버튼)
# ---------------------------------------------------------------------------

func _on_skill_pressed(slot: int) -> void:
	var owner_id: int = _dock_owner()
	var pawn: PlayerPawn = state.get_pawn(owner_id * 10 + slot + 1)
	if pawn == null or not manager.can_use_skill(owner_id, pawn.entity_id) or _ui_busy():
		_refuse_card("지금은 필살기를 쓸 수 없습니다 (내 턴 시작, 굴리기 전에만 가능).")
		return
	_start_skill(pawn)


## 기물의 필살기를 시작한다: 룩은 맞바꿀 아군 선택, 차는 즉시 돌진, 비행기는 목적지 타일 선택, 흑돌은 조준 모드.
func _start_skill(pawn: PlayerPawn) -> void:
	match PawnCatalog.skill_of(pawn.sub_type()):
		&"castle":
			var partners: Array[PlayerPawn] = PawnSkills.rook_partners(state, pawn)
			if partners.is_empty():
				_refuse_card("[단독 캐슬링] 위치를 맞바꿀 아군 기물이 보드 위에 없습니다.")
				return
			if partners.size() == 1:
				_act(&"use_skill", {"pawn_id": pawn.entity_id, "partner": partners[0].entity_id})
				return
			var options: Array[Dictionary] = []
			for partner: PlayerPawn in partners:
				options.append({"label": "%s (%d번 타일)" % [partner.display_label(), partner.current_tile_idx], "value": partner.entity_id})
			_show_choice("룩과 위치를 맞바꿀 아군 기물", options, _on_rook_partner_picked.bind(pawn.entity_id))
		&"charge":
			if PawnSkills.chariot_path(state, pawn).is_empty():
				_refuse_card("[직선 전차 저격] 돌진할 길이 없습니다.")
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"warp":
			if PawnSkills.plane_targets(pawn).is_empty():
				_refuse_card("[직항 워프] 이미 반환점을 지나 직항할 곳이 없습니다.")
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id, "tile": BoardSpec.halfway_tile})
		&"cannon", &"fireball":
			if PawnSkills.cannon_tile(state, pawn) == -1:
				_refuse_card("[포격] 처치할 수 있는 적의 말이 보드 위에 없습니다.")
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"arrow_shot":
			if PawnSkills.rear_tile(state, pawn) == -1:
				_refuse_card("[애로우샷] 처치할 수 있는 적의 말이 보드 위에 없습니다.")
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"warrior_slash":
			if PawnSkills.slash_path(state, pawn).is_empty():
				_refuse_card("[일자 베기] 앞으로 갈 칸이 없습니다.")
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"stealth":
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"keima_jump":
			if PawnSkills.keima_path(state, pawn).is_empty():
				_log_line("[계마 도약] 앞으로 갈 칸이 없습니다.", Color("868e96"))
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"shoot": _begin_aim(pawn)
		&"drop":
			var waiting: Array[PlayerPawn] = PawnSkills.drop_partners(state, pawn)
			if waiting.is_empty() or PawnSkills.drop_tile(state, pawn) == -1:
				_log_line("[모치고마 낙하] 출발선에서 대기 중인 내 말이 없거나 낙하할 자리가 없습니다.", Color("868e96"))
				return
			if waiting.size() == 1:
				_act(&"use_skill", {"pawn_id": pawn.entity_id, "partner": waiting[0].entity_id})
				return
			var drop_options: Array[Dictionary] = []
			for partner: PlayerPawn in waiting:
				drop_options.append({"label": "말 %d번 (출발 대기)" % partner.slot, "value": partner.entity_id})
			_show_choice("낙하시킬 대기 말", drop_options, _on_drop_partner_picked.bind(pawn.entity_id))
		&"fianchetto":
			if PawnSkills.fianchetto_tile(pawn) == -1:
				_log_line("[피앙케토] 대각선 코너가 결승선 너머라 쓸 수 없습니다.", Color("868e96"))
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"bank_shot":
			if PawnSkills.bank_shot_path(state, pawn).is_empty():
				_log_line("[뱅크샷] 앞쪽에 들이받을 적이 없습니다.", Color("868e96"))
				return
			_act(&"use_skill", {"pawn_id": pawn.entity_id})
		&"erase_cover", &"ddakji_slam", &"polarity_flip", &"paper_pin", &"campfire_leap", &"acorn_throw", &"camp_call", &"boomerang_orbit":
			_start_v150_skill(pawn)
		_:
			# 따로 고를 것이 없는 필살기(윷말 한 번 더!·지진·베기·뒷발차기·지뢰·호텔·기사의 맹세 등)는 바로 쓴다.
			# 위에 없는 새 필살기도 여기로 와서 버튼을 눌렀는데 아무 일도 없는 일이 생기지 않는다.
			_act(&"use_skill", {"pawn_id": pawn.entity_id})


## 문방구·캠핑 필살기 (1.5.0 M3): 노릴 말이 여럿이면 고르고, 하나뿐이거나 고를 것이 없으면 바로 쓴다.
const V150_NO_TARGET: Dictionary = {
	&"erase_cover": "[지우개 따먹기] 앞 2칸 안에 덮을 적의 말이 없습니다.",
	&"ddakji_slam": "[풀스윙 딱지치기] 바로 앞 칸에 적의 말이 없습니다.",
	&"polarity_flip": "[극성 반전] 앞뒤 2칸 안에 밀어낼 적의 말이 없습니다.",
	&"paper_pin": "[종이 고정] 보드 위에 적의 말이 없습니다.",
	&"campfire_leap": "[모닥불 점화] 결승선 앞이라 더 도약할 칸이 없습니다.",
	&"acorn_throw": "[도토리 투척] 앞 3칸 안에 맞힐 적의 말이 없습니다.",
	&"camp_call": "[긴급 야영 소집] 출발선에서 대기 중인 내 말이 없습니다.",
	&"boomerang_orbit": "[부메랑 궤도] 앞 3칸 안에 맞힐 적의 말이 없습니다.",
}


func _start_v150_skill(pawn: PlayerPawn) -> void:
	var skill: StringName = PawnCatalog.skill_of(pawn.sub_type())
	if not V150SkillCommand.available(state, pawn, skill):
		_refuse_card(str(V150_NO_TARGET[skill]))
		return
	var options: Array[Dictionary] = []
	for target: PlayerPawn in V150SkillCommand.targets(state, pawn, skill):
		if skill == &"camp_call":
			options.append({"label": "말 %d번 (출발 대기)" % target.slot, "value": target.entity_id})
		else:
			options.append({"label": L10n.tf("%s · %s (%d번 타일)", [L10n.t(_player_name(target.owner_id)), L10n.t(target.display_label()), target.current_tile_idx]), "value": target.entity_id})
	if options.size() <= 1:
		_act(&"use_skill", {"pawn_id": pawn.entity_id, "target": int(options[0]["value"]) if not options.is_empty() else -1})
		return
	_show_choice("야영지로 부를 대기 말" if skill == &"camp_call" else "필살기로 노릴 적의 말", options, _on_v150_target_picked.bind(pawn.entity_id))


func _on_v150_target_picked(value: Variant, pawn_id: int) -> void:
	_act(&"use_skill", {"pawn_id": pawn_id, "target": int(value)})


func _on_drop_partner_picked(value: Variant, fu_id: int) -> void:
	_act(&"use_skill", {"pawn_id": fu_id, "partner": int(value)})


func _on_rook_partner_picked(value: Variant, rook_id: int) -> void:
	_act(&"use_skill", {"pawn_id": rook_id, "partner": int(value)})


## 판에서 조준하거나 칸·프로필을 고르기 전에, 꺼내 둔 악어·탄산캔 같은 도구 창을 닫는다.
## 창이 열려 있으면 _input이 창에서 끝나 돌을 쏠 수도(판이 멈춘다) 대상을 고를 수도 없다.
func _close_tool_for_pick() -> void:
	if _choice_overlay is V140DirectControl:
		_close_choice()


## 비행기 직항 워프: 날아갈 수 있는 빵집·코너 타일을 초록 테두리로 켜고 고르게 한다 (일반 타일 선택 모드를 재사용).
func _begin_skill_tile_pick(pawn: PlayerPawn) -> void:
	_close_tool_for_pick()
	_tile_pick_active = true
	_tile_pick_player = pawn.owner_id
	_tile_pick_card = &""
	_tile_pick_skill_pawn = pawn.entity_id
	var targets: Array[int] = PawnSkills.plane_targets(pawn)
	for index: int in BoardSpec.tile_count:
		(_pick_marks[index] as BoardSkin.Ring).visible = targets.has(index)
	_pick_banner.text = "[직항 워프] 날아갈 빵집·코너 고르기"
	_pick_banner.visible = true
	_pick_cancel.visible = true
	_refresh_controls()


## 흑돌 알까기 조준 모드: 마우스를 누른 채 뒤로 당겼다 놓으면 당긴 반대 방향으로 파워만큼 날아간다 (슬링샷).
func _begin_aim(pawn: PlayerPawn) -> void:
	_aim_pawn = pawn.entity_id
	if _aim_card == &"" and _fx_on() and PawnCatalog.skill_of(pawn.sub_type()) == &"shoot":
		var id: int = pawn.entity_id
		var generation: int = _fx_generation
		_on_v140_skill_preparing({"skill":&"shoot","pawn_id":id,"player_id":pawn.owner_id})
		enqueue_step(func() -> void:
			if generation == _fx_generation and _aim_pawn == id and is_instance_valid(manager) and not manager.is_game_over:
				_open_aim_stage(pawn))
		return
	_open_aim_stage(pawn)


func _open_aim_stage(pawn: PlayerPawn) -> void:
	_close_tool_for_pick()
	_alkkagi_top_view(true)
	_alkkagi_actor_offset = _pawn_position(pawn)-_tile_center(pawn.current_tile_idx)+Vector2(0,-14)
	_aim_pawn = pawn.entity_id
	_aim_power = 0.0
	_alkkagi.aim_hint = "내 말을 누르고 뒤로 당기세요 · 놓으면 펭귄 발사" if _aim_card != &"" else ""
	_alkkagi.open_aim(AlkkagiStage.snapshot(state,pawn,PLAYER_COLORS),pawn.entity_id,func(angle: float,power: float) -> Dictionary: return PawnSkills.shot_result(state,pawn,angle,power))
	_pick_banner.visible = false
	_pick_cancel.visible = false
	_refresh_controls()


func _cancel_aim() -> void:
	if _aim_pawn == -1:
		return
	if _v140_skill_opened.get(_aim_pawn, &"") == &"shoot":
		_v140_skill_opened.erase(_aim_pawn)
		if _announcer != null and _announcer._current.get("extra") is V140PawnSkillCutin:
			var intro := _announcer._current["extra"] as V140PawnSkillCutin
			if intro.skill == &"shoot":
				intro._audio.cancel()
				_announcer.skip_current()
	_aim_pawn = -1
	_aim_card = &""
	_alkkagi_top_view(false)
	if _alkkagi != null:
		_alkkagi.cancel()
	if _pick_banner != null and not _tile_pick_active:
		_pick_banner.visible = false
		_pick_cancel.visible = false
	if manager != null and manager.state != null:
		_refresh_controls()


## 조준 모드의 마우스 입력. 처리했으면 true.
func _handle_aim_input(event: InputEvent) -> bool:
	return _alkkagi.handle_input(event) if _aim_pawn != -1 and _alkkagi != null else false


func _aim_fire() -> void:
	if _aim_power < 0.08:
		return
	var pawn_id: int = _aim_pawn
	var angle: float = _aim_angle
	var power: float = _aim_power
	var card_id: StringName = _aim_card
	var card_player: int = _aim_card_player
	_aim_pawn = -1
	_aim_card = &""
	_alkkagi.cancel()
	if card_id != &"":
		_alkkagi_top_view(false)
		_act(&"play_card", {"player_id": card_player, "card_id": card_id, "pawn_id": pawn_id, "angle": angle, "power": power})
		return
	_act(&"use_skill", {"pawn_id": pawn_id, "angle": angle, "power": power})


func _build_aim_layer() -> void:
	var stage_layer := CanvasLayer.new()
	stage_layer.name = "AlkkagiPresentation"
	stage_layer.layer = 45
	add_child(stage_layer)
	_alkkagi = AlkkagiStage.new()
	_alkkagi.name = "AlkkagiStage"
	stage_layer.add_child(_alkkagi)
	_alkkagi.projector = _alkkagi_screen
	_alkkagi.unprojector = _alkkagi_world
	_alkkagi.screen_scale = func() -> float: return get_global_transform().get_scale().x
	_alkkagi.pose_changed.connect(_alkkagi_pose)
	_alkkagi.cancel_requested.connect(_cancel_aim)
	_alkkagi.shot_requested.connect(func(angle: float,power: float) -> void:
		_aim_angle = angle
		_aim_power = power
		_aim_fire())


## 필살기 발동 연출: 알림 카드(무엇이 발동했는지) -> 보드 위 말들의 움직임. 엔진 결과가 확정되기 직전에 도착하는 이벤트다.
## 알림 카드가 보드를 가리는 동안에는 말을 움직이지 않고, 카드가 끝나면 연출을 시작한다.
## Presentation-only notice: put the cutin gate before engine movement/card signals.
var _v140_skill_opened: Dictionary = {}

func _on_v140_skill_preparing(data: Dictionary) -> void:
	if not _fx_on(): return
	var skill: StringName = data.get("skill", &"")
	if not V140PawnSkillCutin.SKILLS.has(skill): return
	var id: int = int(data["pawn_id"])
	var pawn: PlayerPawn = state.get_pawn(id)
	if pawn == null: return
	_v140_skill_opened[id] = skill
	match skill:
		&"jelly_snack":
			_set_hint(id, {"arc":18.0, "peak":1.12, "dur":.36})
		&"macaron_call": _set_hint(int(data.get("partner",-1)), {"arc":86.0,"peak":1.2,"dur":.65,"from_scale":.35,"from_alpha":0.0})
		&"wall_bounce": _set_hint(id,{"arc":120.0,"peak":1.15,"dur":.72,"spin":TAU})
		&"brick_join": _set_hint(id,{"drop":true,"land_big":true})
		&"drop": _set_hint(int(data.get("partner",-1)),{"drop":true})
		&"warp", &"fianchetto": _set_hint(id,{"arc":96.0,"peak":1.7,"dur":.9})
		&"erase_cover": _set_hint(id,{"arc":70.0,"peak":1.3,"dur":.55,"land_big":true})
		&"campfire_leap": _set_hint(id,{"arc":110.0,"peak":1.25,"dur":.7})
		&"camp_call": _set_hint(int(data.get("target",-1)),{"arc":86.0,"peak":1.2,"dur":.65,"from_scale":.35,"from_alpha":0.0})
	var stamp := {"key":"skill", "sub":PawnCatalog.skill_name(skill), "cinematic":true,
		"voice_path":AvatarCatalog.voice_path(_avatar_for(int(data["player_id"])), &"skill")}
	_announce_gate(tr_ui("skill.tag"), "필살기 발동!", "", PLAYER_COLORS[int(data["player_id"])], _skill_cutin(pawn, PLAYER_COLORS[int(data["player_id"])], data), 1.3, stamp)
	if skill == &"jelly_snack": _fx_when_announced(_play_v140_jelly_retreat.bind(id))


func _play_v140_jelly_retreat(id: int) -> void:
	var pawn: PlayerPawn = state.get_pawn(id)
	if pawn == null: return
	await _play_warp_glide(id, _pawn_position(pawn), _depth_scale(tile_norm(pawn.current_tile_idx).y), _take_hint(id))


func _on_skill_used(data: Dictionary) -> void:
	var skill: StringName = data["skill"]
	var player_id: int = int(data["player_id"])
	var pawn: PlayerPawn = state.get_pawn(int(data["pawn_id"]))
	# Older skills now use the same animated introduction as the new pawns.
	if V140PawnSkillCutin.SKILLS.has(skill) and _v140_skill_opened.get(int(data["pawn_id"]), &"") != skill:
		_on_v140_skill_preparing(data)
	var who: String = "P%d %s" % [player_id, pawn.display_label() if pawn != null else ""]
	var body: String = PawnCatalog.skill_text(skill)
	match skill:
		&"shoot":
			var hits: Array = data["hits"]
			body = "%d개의 말이 출발선으로 탈락!" % hits.size()
			body += "\n흑돌은 %d번 타일에 안착" % int(data["landing"])
			var shot_data: Dictionary = data.duplicate()
			shot_data["_intro_voice"] = _v140_skill_opened.get(int(data["pawn_id"]), &"") == skill
			_prepare_shoot_fx(shot_data)
		&"charge":
			var route: Array = data["path"]
			body = "%d번 타일까지 직선 돌진" % int(route.back())
			_prepare_charge_fx(data)
		&"warp":
			body = "%d번 → %d번 타일로 직항" % [int(data["from"]), int(data["tile"])]
			_set_hint(int(data["pawn_id"]), {"arc": 96.0, "peak": 1.7, "dur": 0.9})
		&"castle":
			body = "%s와(과) 위치를 맞바꿉니다" % _pawn_name(int(data["partner"]))
		&"drop":
			body = "%s이(가) %d번 타일에 낙하!" % [_pawn_name(int(data["partner"])), int(data["tile"])]
			_set_hint(int(data["partner"]), {"drop": true})
		&"fianchetto":
			body = "%d번 → %d번 대각선 코너로!" % [int(data["from"]), int(data["tile"])]
			_set_hint(int(data["pawn_id"]), {"arc": 96.0, "peak": 1.7, "dur": 0.9})
		&"bank_shot":
			body = "%d번 타일의 적에게 돌진!" % int((data["path"] as Array).back())
		&"quake":
			body = "주변 설치물 %d개 파괴!" % (data["destroyed"] as Array).size()
			screen_shake(10.0, 0.35)
		&"slash", &"horse":
			body = "%d개의 말을 베어 출발선으로!" % (data["victims"] as Array).size()
		&"back_kick":
			body = "뒷발차기로 %d개의 말을 출발선으로!" % (data["victims"] as Array).size()
		&"cannon":
			body = "포격으로 %d개의 말을 출발선으로!" % (data["victims"] as Array).size()
			screen_shake(8.0, 0.3)
		&"fireball":
			body = "파이어볼로 %d개의 말을 출발선으로!" % (data["victims"] as Array).size()
			screen_shake(8.0, 0.3)
		&"arrow_shot":
			body = "화살로 %d개의 말을 출발선으로!" % (data["victims"] as Array).size()
		&"warrior_slash":
			body = "%d번 타일로 일자 베기!" % int((data["path"] as Array).back())
		&"stealth", &"knight_guard":
			body = "이번 차례 동안 잡기·함정 사출을 막습니다"
		&"keima_jump":
			body = "%d번 타일로 도약!" % int((data["path"] as Array).back())
		&"plant_mine":
			body = "%d번 타일에 지뢰 매설" % int(data["from"])
		&"cucumber":
			body = "%d번 타일에 오이 설치" % int(data["from"])
		&"hotel":
			body = "%d번 타일에 호텔 건설 (밟은 적은 멈춤)" % int(data["from"])
		&"erase_cover", &"ddakji_slam", &"boomerang_orbit":
			body = "%d개의 말을 출발선으로!" % (data["victims"] as Array).size()
			if skill == &"ddakji_slam":
				_fx_when_announced(screen_shake.bind(9.0, 0.3))
		&"polarity_flip":
			body = "적의 말 %d개를 바깥으로 2칸 밀쳐 냅니다!" % (data["pushed"] as Array).size()
		&"paper_pin":
			body = "%s의 다음 이동 -3칸" % _pawn_name(int(data["target"]))
			_refresh_pawn_marks(int(data["target"]))
		&"acorn_throw":
			body = "%s이(가) %d번 타일로 밀려납니다" % [_pawn_name(int(data["target"])), int(data["tile"])]
		&"campfire_leap":
			body = "%d번 타일로 도약!" % int(data["tile"])
		&"camp_call":
			body = "%s이(가) 야영지에 합류!" % _pawn_name(int(data["target"]))
	_log_line("[필살기] %s: %s - %s" % [who, PawnCatalog.skill_name(skill), body.replace("\n", " ")], Color("ffa94d"))
	if _v140_skill_opened.get(int(data["pawn_id"]), &"") == skill:
		_v140_skill_opened.erase(int(data["pawn_id"]))
		return  # The validated preparation event already registered this cutin.
	if skill != &"shoot":
		var stamp := {"key": "skill", "sub": PawnCatalog.skill_name(skill), "cinematic": true,
			"voice_path": AvatarCatalog.voice_path(_avatar_for(player_id), &"skill")}
		match skill:
			&"warrior_slash": stamp["sound"] = &"trpg_slash"
			&"fireball": stamp["sound"] = &"trpg_fireball"
			&"arrow_shot": stamp["sound"] = &"trpg_arrow"
			&"stealth": stamp["sound"] = &"trpg_stealth"
		_announce_gate(tr_ui("skill.tag"), "필살기 발동!", "", PLAYER_COLORS[player_id], _skill_cutin(pawn, PLAYER_COLORS[player_id], data), 1.3, stamp)


## 필살기 컷씬: 기물 그림이 옆에서 미끄러져 들어와 도장(필살기 이름) 위에 선다. 그림이 없으면 null (도장만).
func _skill_cutin(pawn: PlayerPawn, color: Color, detail: Dictionary = {}) -> Control:
	if pawn == null:
		return null
	var art: Dictionary = PawnArt.sprite(pawn)
	if art.is_empty():
		return null
	var skill: StringName = PawnCatalog.skill_of(pawn.sub_type())
	if V140PawnSkillCutin.SKILLS.has(skill):
		var special := V140PawnSkillCutin.new()
		var other: PlayerPawn = state.get_pawn(int(detail.get("partner",detail.get("target",-1)))) if state != null else null
		special.setup_skill(art, color, skill, PawnArt.sprite(other) if other != null else {})
		return special
	var frame := preload("res://scenes/pawn_skill_cutin.gd").new()
	frame.setup(art, color)
	return frame


## 실제 잡기만 공격자/피격자 아바타 포즈로 강조한다 (함정·자기 복귀 제외).
## 처치 확정 대기 단계: 맞은 사람의 방어 결정(방어 카드 팝업·봇 판단)이 끝날 때까지 연출 큐를 세운다.
## 이 단계에 닿은 순간 공격한 말은 이미 그 칸에 도착해 대치하고 있고, 그때부터 방어 팝업이 뜬다 (_reaction_holder).
func _enqueue_counter_gate() -> void:
	if not _fx_on():
		return
	var generation: int = _capture_epoch
	_enqueue_late(func() -> void:
		if generation != _capture_epoch:
			return
		_counter_gate_waiting = true
		var waited: float = 0.0
		while generation == _capture_epoch and is_instance_valid(manager) and manager.counter_pending() and not manager.is_game_over and waited < COUNTER_GATE_LIMIT:
			waited += get_process_delta_time()
			await get_tree().process_frame
		_counter_gate_waiting = false)


## 날아갈 말이 지금도 출발선에 있는가 (방어 카드가 되돌렸으면 false: 처치가 확정되지 않았다).
func _ejection_confirmed(pawn_id: int) -> bool:
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	return pawn != null and not pawn.has_left_start and not pawn.is_finished


## 방어 성공: 말은 제자리에 둔 채 방패 이펙트만 한 번 (같은 말의 컷인·사출 단계가 둘 다 건너뛰어도 한 번만).
func _show_defended(pawn_id: int) -> void:
	if _defended_shown.has(pawn_id):
		return
	_defended_shown[pawn_id] = true
	var view: Node2D = _pawn_views.get(pawn_id)
	if view == null or not is_instance_valid(view):
		return
	var at: Vector2 = view.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO)
	Sfx.play(&"promote", -4.0)
	_impact_ring(at, Color("74c0fc"), 52.0)
	_floating_badge(at + Vector2(0, -44), "방어!", Color("74c0fc"), 30)
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(450.0 * _motion_pace()))
	get_tree().create_timer(1.0).timeout.connect(func() -> void: _defended_shown.erase(pawn_id))


## 반격 컷인: 방어한 사람이 공격한 말을 역으로 처치한다 (공격자가 컷인을 맞고 날아간다).
func _enqueue_reflect_cutin(pawn_id: int, by_player: int, victim_owner: int) -> void:
	if _capture_cutin == null or not _player_ids.has(by_player) or not _player_ids.has(victim_owner):
		return
	_capture_marks[pawn_id] = true
	var attack_avatar: StringName = _avatar_for(by_player)
	var hit_avatar: StringName = _avatar_for(victim_owner)
	var generation: int = _capture_epoch
	_enqueue_late(func() -> void:
		if generation != _capture_epoch or not _ejection_confirmed(pawn_id):
			return
		var cut_speed: float = _cutin_speed()
		_capture_cutin.enqueue(attack_avatar, hit_avatar, by_player, victim_owner, cut_speed)
		_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(CaptureCutin.DURATION / cut_speed * 1000.0)))


func _on_pawn_captured(attacker_pawn_id: int, victim_pawn_id: int) -> void:
	if _alkkagi_controlled.has(victim_pawn_id):
		return
	if not _fx_on() or _capture_cutin == null:
		return
	var attacker: PlayerPawn = state.get_pawn(attacker_pawn_id)
	var victim: PlayerPawn = state.get_pawn(victim_pawn_id)
	if attacker == null or victim == null or attacker.owner_id == victim.owner_id:
		return
	var attacking_player: int = attacker.owner_id
	var defending_player: int = victim.owner_id
	if not _player_ids.has(attacking_player) or not _player_ids.has(defending_player):
		return
	for member: PlayerPawn in victim.stack_members():
		_capture_marks[member.entity_id] = true
	var attack_avatar: StringName = _avatar_for(attacking_player)
	var hit_avatar: StringName = _avatar_for(defending_player)
	var generation: int = _capture_epoch
	if not _is_computer_seat(defending_player):
		_mark_spotlight()  # 사람 말이 잡히는 턴은 보통 속도로 주목
	_enqueue_counter_gate()
	_enqueue_late(func() -> void:
		if generation != _capture_epoch or not _ejection_confirmed(victim_pawn_id):
			return  # 방어 카드로 막았다: 처치 컷인 없이 방어 이펙트만 (사출 단계에서 한 번)
		var cut_speed: float = _cutin_speed()
		_capture_cutin.enqueue(attack_avatar, hit_avatar, attacking_player, defending_player, cut_speed)
		_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(CaptureCutin.DURATION / cut_speed * 1000.0)))


## 아바타 컷인 외의 복귀 효과에서 쓰는 보드 말 내리찍기.
func _fx_try_slam(by_player: int, victim_pos: Vector2) -> float:
	if not _fx_on():
		return 0.0
	for pawn: PlayerPawn in state.pawns:
		if pawn.owner_id != by_player:
			continue
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view == null or not _fx_running(view) or view.has_meta("fx_script"):
			continue
		if _pawn_position(pawn).distance_to(victim_pos) > 36.0:
			continue
		var cap: float = minf(_pace(), 1.5)
		_glide(view, _pawn_position(pawn), _depth_scale(tile_norm(pawn.current_tile_idx).y), {"dur": HOP_SECONDS * 1.3, "arc": SLAM_HEIGHT, "pace_cap": cap, "land_tile": pawn.current_tile_idx, "land_big": true})
		return HOP_SECONDS * 1.3 * cap
	return 0.0


## 승급: 말이 공중으로 떠올라 한 바퀴 돌고 후광이 터진다 (그동안 아이콘 글자가 바뀐다).
func _fx_promote(pawn_id: int, color: Color) -> void:
	if not _fx_on():
		return
	Sfx.play(&"promote")
	var view: Node2D = _pawn_views.get(pawn_id)
	if view == null:
		return
	var bounce: Node2D = view.get_node_or_null("Bounce")
	if bounce == null:
		return
	var pace: float = _motion_pace()
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(bounce, "position:y", -34.0, 0.3 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(bounce, "rotation", TAU, 0.55 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(bounce, "scale", Vector2(1.6, 1.6), 0.3 * pace)
	tween.chain().tween_callback(func() -> void:
		_impact_ring(view.position, color, 56.0)
		_impact_ring(view.position, Color.WHITE, 36.0)
		_burst_shards(view.position, color, 18)
		screen_shake(5.0, 0.2))
	tween.chain().tween_property(bounce, "position:y", 0.0, 0.25 * pace).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(bounce, "scale", Vector2.ONE, 0.25 * pace)
	tween.tween_callback(func() -> void:
		if is_instance_valid(bounce):
			bounce.rotation = 0.0)
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(1.1 * pace * 1000.0))


## 차 저격 연출을 미리 만든다: 뒤로 살짝 당김(차징) -> 섬광 -> 초고속 직선 돌진으로 들이받음(내리찍기). 잡힌 말은 부딪힌 뒤에 날아간다.
func _prepare_charge_fx(data: Dictionary) -> void:
	if not _fx_on():
		return
	var pawn_id: int = int(data["pawn_id"])
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	var view: Node2D = _pawn_views.get(pawn_id)
	var route: Array = data["path"]
	if pawn == null or view == null or route.is_empty():
		return
	var start: Vector2 = view.position
	var goal: Vector2 = _pawn_position_at(pawn, int(route.back()))
	var goal_scale: float = _depth_scale(tile_norm(int(route.back())).y)
	var tile: int = int(route.back())
	var direction: Vector2 = (goal - start).normalized() if start.distance_to(goal) > 1.0 else Vector2.RIGHT
	_fx_skip_steps[pawn_id] = true
	_fx_hint_bonus = 0.3 * _motion_pace() + 0.2
	_fx_when_announced(func() -> void:
		var pace: float = _motion_pace()
		_kill_fx(view)
		view.visible = true
		view.position = start
		view.z_index = 6
		var tween: Tween = create_tween()
		tween.tween_property(view, "position", start - direction * 18.0, 0.3 * pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(view, "scale", view.scale * 1.3, 0.3 * pace)
		tween.tween_callback(func() -> void: _impact_ring(start, Color("ffe066"), 34.0))
		tween.tween_property(view, "position", goal, 0.16).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(view, "scale", Vector2.ONE * goal_scale, 0.16)
		tween.tween_callback(func() -> void:
			_fx_land(view, tile, true)
			_fx_skip_steps.erase(pawn_id)
			_fx_script_done(view))
		view.set_meta("fx", tween)
		view.set_meta("fx_script", true)
		_fx_trail(view, 0.16, Color("ffd43b"))
		_fx_until_msec = maxi(_fx_until_msec, _msec_from_now((0.3 * pace + 0.5) * 1000.0)))


## Before the engine mutates pawns, retain the real board-plane positions for the alkkagi table.
func _prepare_shoot_fx(data: Dictionary) -> void:
	if not _fx_on():
		return
	var shooter: PlayerPawn = state.get_pawn(int(data["pawn_id"]))
	if shooter == null:
		return
	var items := AlkkagiStage.snapshot(state,shooter,PLAYER_COLORS)
	var shot := PawnSkills.shot_result(state,shooter,float(data["angle"]),float(data["power"]))
	var id: int = shooter.entity_id
	var strength: float = float(data["power"])
	_alkkagi_top_view(true)
	_alkkagi_actor_offset = _pawn_position(shooter)-_tile_center(shooter.current_tile_idx)+Vector2(0,-14)
	for piece: Dictionary in items:
		if int(piece.id)!=id and not (shot.hits as Array).has(int(piece.id)):
			continue
		var pawn: PlayerPawn = state.get_pawn(int(piece.id))
		for member: PlayerPawn in pawn.stack_members():
			var view: Node2D = _pawn_views.get(member.entity_id)
			if view != null:
				_kill_fx(view)
				_alkkagi_controlled[member.entity_id] = {"shooter":int(piece.id)==id,"leader":int(piece.id),"offset":view.position-_project(piece.pos),"origin":piece.pos}
	_alkkagi_skip_primary_warp = true
	enqueue_step(func() -> void:
		var generation: int = _fx_generation
		while generation == _fx_generation and _alkkagi_camera_tween != null and _alkkagi_camera_tween.is_running():
			await get_tree().process_frame
		if generation != _fx_generation:
			return
		if not bool(data.get("_intro_voice",false)):
			Sfx.play_voice(AvatarCatalog.voice_path(_avatar_for(shooter.owner_id), &"skill"))
		_alkkagi.play_shot(items,id,shot,strength,_motion_pace())
		while generation == _fx_generation and _alkkagi.mode != &"idle":
			await get_tree().process_frame
		if generation == _fx_generation:
			_alkkagi_release()
			_alkkagi_top_view(false)
			while generation == _fx_generation and _alkkagi_camera_tween != null and _alkkagi_camera_tween.is_running():
				await get_tree().process_frame,id)


func _alkkagi_plane() -> Transform2D:
	var at := _project(Vector2.ZERO)
	return Transform2D(_project(Vector2.RIGHT)-at,_project(Vector2.DOWN)-at,at)

func _alkkagi_screen(point: Vector2) -> Vector2:
	return get_global_transform()*(_project(point)+_pawn_layer.position+_alkkagi_actor_offset)

func _alkkagi_world(point: Vector2) -> Vector2:
	return _alkkagi_plane().affine_inverse()*(get_global_transform().affine_inverse()*point-_pawn_layer.position-_alkkagi_actor_offset)

func _alkkagi_top_view(active: bool, immediate: bool = false, duration: float = 0.26) -> void:
	if active:
		if _alkkagi_saved_view!=-1:
			return
		_alkkagi_saved_view = view_mode
		view_mode = ViewMode.TOP
	elif _alkkagi_saved_view==-1:
		if not immediate or (is_zero_approx(_alkkagi_camera) and (_alkkagi_camera_tween==null or not _alkkagi_camera_tween.is_running())):
			return
	else:
		view_mode = _alkkagi_saved_view
		_alkkagi_saved_view = -1
	if _alkkagi_camera_tween != null:
		_alkkagi_camera_tween.kill()
	var target := 1.0 if active else 0.0
	if immediate or instant_roll_for_test:
		_alkkagi_camera_step(target)
	else:
		_alkkagi_camera_tween = create_tween()
		_alkkagi_camera_tween.tween_method(_alkkagi_camera_step,_alkkagi_camera,target,duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _alkkagi_camera_step(value: float) -> void:
	var positions: Dictionary = {}
	var plane := _alkkagi_plane().affine_inverse()
	for id: int in _pawn_views:
		var view: Node2D = _pawn_views[id]
		var pawn: PlayerPawn = state.get_pawn(id) if state != null else null
		var offset := Vector2.ZERO
		if pawn != null:
			offset = _pawn_position(pawn)-_tile_center(pawn.current_tile_idx)
		positions[view] = {"norm":plane*(view.position-offset),"offset":offset}
	for view: Node2D in _npc_views.values():
		positions[view] = {"norm":plane*view.position,"offset":Vector2.ZERO}
	_alkkagi_camera = value
	_apply_view_mode(false)
	if _card_zoom_on:
		_apply_card_zoom(value)
	for view: Node2D in positions:
		view.position = _project(positions[view].norm)+(positions[view].offset as Vector2)
	if _alkkagi != null:
		_alkkagi.queue_redraw()

func _alkkagi_pose() -> void:
	if _alkkagi == null or _alkkagi.mode in [&"idle",&"aim"]:
		return
	for id: int in _alkkagi_controlled:
		var view: Node2D = _pawn_views.get(id)
		var info: Dictionary = _alkkagi_controlled[id]
		if view == null:
			continue
		view.visible = true
		view.z_index = 12
		if bool(info.shooter):
			var position_norm := _alkkagi.stone
			if _alkkagi.mode in [&"settle",&"done"]:
				var blend := 1.0 if _alkkagi.mode==&"done" else smoothstep(0.0,0.35,_alkkagi.elapsed-_alkkagi._out_time)
				position_norm = position_norm.lerp(BoardLayout.tile_norm(_alkkagi.landing),blend)
			view.position = _project(position_norm)+(info.offset as Vector2)
		else:
			var pose := _alkkagi.victim_pose(int(info.leader))
			if not pose.is_empty():
				view.position = _project(pose.pos)+(info.offset as Vector2)+Vector2(0,-sin(minf(float(pose.age)/0.85,1.0)*PI)*65.0)
				view.rotation = float(pose.rotation)
				view.modulate.a = float(pose.alpha)
				view.scale = Vector2.ONE*(1.0+sin(minf(float(pose.age)/0.85,1.0)*PI)*0.2)

func _alkkagi_release(reset: bool = false) -> void:
	for id: int in _alkkagi_controlled:
		var view: Node2D = _pawn_views.get(id)
		var pawn: PlayerPawn = state.get_pawn(id) if state != null else null
		if view != null:
			view.rotation = 0.0
			view.modulate = Color.WHITE
			view.scale = Vector2.ONE
			view.z_index = 0
			if pawn != null and (reset or not bool(_alkkagi_controlled[id].shooter)):
				view.position = _pawn_position(pawn)
				view.visible = pawn.has_left_start and not pawn.is_finished and pawn.carrier==null
	_alkkagi_controlled.clear()
	_alkkagi_skip_primary_warp = false


func _fx_script_done(view: Node2D) -> void:
	if not is_instance_valid(view):
		return
	view.remove_meta("fx_script")
	view.remove_meta("fx")
	view.rotation = 0.0
	view.z_index = 0
	if state != null:
		call_deferred("_refresh_all")


# ---------------------------------------------------------------------------
# 말 움직임 연출 (PawnFx): 규칙은 한 번에 결과가 정해지지만 화면은 [출발 -> 이동/충돌 -> 자리 잡기]를 단계로 보여 준다
# ---------------------------------------------------------------------------

func _fx_on() -> bool:
	return not instant_roll_for_test


## 연출 시간 배율: 연출 속도 설정(최대 2배)을 따른다.
func _motion_pace() -> float:
	return minf(_pace(), 2.0)


func _fx_running(view: Node2D) -> bool:
	if not view.has_meta("fx"):
		return false
	var running: Tween = view.get_meta("fx")
	return running != null and running.is_valid() and running.is_running()


func _fx_node_running(node: Node2D) -> bool:
	return _fx_running(node)


func _kill_fx(view: Node2D) -> void:
	if view.has_meta("fx"):
		var running: Tween = view.get_meta("fx")
		if running != null and running.is_valid():
			running.kill()
		view.remove_meta("fx")
	if view.has_meta("fx_script"):
		view.remove_meta("fx_script")
	for key: String in ["land_tile", "land_big", "land_thud"]:
		if view.has_meta(key):
			view.remove_meta(key)
	var bounce: Node2D = view.get_node_or_null("Bounce")
	if bounce != null:
		bounce.scale = Vector2.ONE
	view.rotation = 0.0
	view.z_index = 0


func _set_hint(pawn_id: int, hint: Dictionary) -> void:
	if not _fx_on():
		return
	var stored: Dictionary = hint.duplicate()
	stored["t"] = Time.get_ticks_msec()
	_fx_hints[pawn_id] = stored


## 힌트를 한 번 꺼내 쓴다 (너무 오래된 힌트는 버린다).
func _take_hint(pawn_id: int) -> Dictionary:
	if not _fx_hints.has(pawn_id):
		return {}
	var hint: Dictionary = _fx_hints[pawn_id]
	_fx_hints.erase(pawn_id)
	if Time.get_ticks_msec() - int(hint.get("t", 0)) > 8000:
		return {}
	return hint


func _hint_swap(a_id: int, b_id: int) -> void:
	_set_hint(a_id, {"arc": 54.0, "peak": 1.25, "dur": 0.7})
	_set_hint(b_id, {"arc": -30.0, "peak": 0.9, "dur": 0.7})


## 테스트·빠른 스모크(연출 끔)에서는 큐 없이 즉시 실행한다.
func is_headless_or_fast_smoke() -> bool:
	return not _fx_on()


## 연출 한 단계를 큐 맨 뒤에 세운다. 큐가 비어 있고 알림 카드가 없으면 그 자리에서 바로 시작하고,
## 아니면 앞 연출이 100% 끝난 뒤에 시작한다. pawn_id를 주면 그 말은 이 단계가 끝날 때까지 최종 위치로 건너뛰지 않는다.
## allow_defer=false: 드래프트가 열리기 전에 일어난 일의 연출(라운드 마지막 턴의 처치 등)이라 드래프트 공개 뒤로 미루지 않는다.
func enqueue_step(step_callable: Callable, pawn_id: int = -1, allow_defer: bool = true, pick: int = -1) -> void:
	if is_headless_or_fast_smoke():
		step_callable.call()  # 테스트 모드에선 즉시 실행
		return
	if allow_defer and _draft_in_progress():
		# 증강 드래프트 중에 고른 증강의 효과(폭주 기관차·저격수 등)는 [선택한 증강] 공개 뒤에 보여 준다 (결과를 먼저 흘리지 않게)
		_draft_deferred.append({"step": step_callable, "pawn": pawn_id, "pick": pick if pick != -1 else _pick_serial})
		return
	if pawn_id != -1:
		_pawn_pending[pawn_id] = int(_pawn_pending.get(pawn_id, 0)) + 1
	var label: String = String(step_callable.get_method())
	_presentation_draws.append(label == "_launch_drawn_card")
	_presentation_moves.append(MOVE_STEP_LABELS.has(label))
	_presentation_queue.append(func() -> void:
		presentation_label = label
		# A modal may close while its opening is still queued behind an effect.
		if step_callable.is_valid():
			await step_callable.call()
		if pawn_id != -1:
			_pawn_pending[pawn_id] = maxi(int(_pawn_pending.get(pawn_id, 1)) - 1, 0))
	if not _is_playing_presentation and not _enqueue_batching:
		_process_presentation_queue()


## 여러 단계를 한꺼번에 세운다: 다 세운 뒤에 재생을 시작한다. (하나씩 세우면 기다릴 것 없는 첫 단계가 그 자리에서 끝나 큐가 잠깐 비고,
## 그 틈에 [N라운드 시작!] 같은 다음 알림이 남은 단계보다 먼저 끼어들었다.)
func _enqueue_batch(entries: Array[Dictionary]) -> void:
	_enqueue_batching = true
	for entry: Dictionary in entries:
		enqueue_step(entry["step"], int(entry.get("pawn", -1)), bool(entry.get("defer", true)), int(entry.get("pick", -1)))
	_enqueue_batching = false
	if not _is_playing_presentation and not _presentation_queue.is_empty():
		_process_presentation_queue()


## 연출 큐를 비우고 재생 중인 러너를 멈춘다 (판 초기화·되감기·테스트 정리용). 이미 시작된 트윈은 건드리지 않는다.
func _reset_presentation() -> void:
	_feast_pending = 0
	_sync_feast_gauges()
	for effect: Node in get_tree().get_nodes_in_group("v140_swamp_motion"):
		if is_ancestor_of(effect): effect.queue_free()
	for view: Node2D in _pawn_views.values():
		if is_instance_valid(view) and view.has_meta("rift_original_scale"):
			_kill_fx(view)
			view.scale = view.get_meta("rift_original_scale")
			view.remove_meta("rift_original_scale")
	var augment_stage := get_node_or_null("AugmentActionMotion") as V140AugmentMotion
	if augment_stage != null: augment_stage.cancel()
	_augment_hand_hold = false
	_rift_exchange_targets.clear()
	_apply_hand_layout()
	_v140_skill_opened.clear()
	if _choice_overlay is V140DirectControl: _close_choice()
	_close_tool_pick()
	if _holdem_exchange!=null:
		_holdem_exchange.queue_free()
		_holdem_exchange=null
	_holdem_exchange_key=""
	PresentationAudio.stop_tree(self)
	for effect: Node in get_tree().get_nodes_in_group("expansion_card_fx"):
		if effect.get_parent() == self:
			effect.cancel()
			effect.queue_free()
	for view: Node2D in _pawn_views.values():
		if is_instance_valid(view):
			var token := view.get_node_or_null("Bounce/Token") as PawnToken
			if token != null:
				token.set_cover_pending(false)
	_release_beam_victims()
	for npc_id:Variant in _npc_views.keys():
		var beam:ProtonBeamView=_npc_views[npc_id] as ProtonBeamView
		if beam==null:continue
		_kill_fx(beam);beam.cancel()
		if beam.has_meta("npc_run"):beam.remove_meta("npc_run")
		var npc:NeutralNPC=state.get_npc(int(npc_id)) if state!=null else null
		if npc==null:_npc_views.erase(npc_id);beam.queue_free()
		else:
			beam._retire=0.0;beam.drop=1.0;beam.position=_tile_center(npc.current_tile_idx)
			beam.configure(npc.rounds_left);beam.show()
	if _roll_history != null: _roll_history.clear()
	var bang_stage: Node2D = get_node_or_null("BangStage")
	if bang_stage != null:
		bang_stage.cancel()
	var bond_stage: Node2D = get_node_or_null("BondStage")
	if bond_stage!=null:
		bond_stage.cancel()
	var nitro_stage: Node2D = get_node_or_null("NitroStage")
	if nitro_stage!=null:
		nitro_stage.cancel()
	for pawn_id: int in _nitro_skips:
		_fx_skip_steps.erase(pawn_id)
	_nitro_skips.clear()
	_release_nitro_victims(_nitro_victims.keys())
	_release_beam_victims()
	for npc_view: Variant in _npc_views.values():
		if npc_view is Node2D and is_instance_valid(npc_view) and npc_view.has_meta("card_arrival"):
			npc_view.remove_meta("card_arrival")
			npc_view.remove_meta("npc_run")
			npc_view.show()
		if npc_view is ProtonBeamView and is_instance_valid(npc_view):
			(npc_view as ProtonBeamView).visible = true  # 강림 단계가 큐에서 지워져도 기둥이 숨은 채로 남지 않게
			(npc_view as ProtonBeamView).drop = 1.0
	var sniper_stage: Node2D = get_node_or_null("SniperStage")
	if sniper_stage!=null:
		sniper_stage.cancel()
	var bakery_stage: Node2D = get_node_or_null("BakeryStage")
	if bakery_stage!=null:
		bakery_stage.cancel()
	var castling_stage: Node2D = get_node_or_null("CastlingStage")
	if castling_stage!=null:
		castling_stage.cancel()
	var gambler_result: Node2D = get_node_or_null("GamblerResult")
	if gambler_result!=null:
		gambler_result.cancel()
	for stage_name: String in ["CucumberEat", "MintChocolateEat"]:
		var food: Control = get_node_or_null(stage_name)
		if food != null:
			food.cancel()
	var hammer_break: Control = get_node_or_null("HammerBreakStage")
	if hammer_break != null:
		hammer_break.hide()
		hammer_break.queue_free()
	var hammer_success: Control = get_node_or_null("HammerSuccessStage")
	if hammer_success != null:
		hammer_success.hide()
		hammer_success.queue_free()
	_follow_up_pawns.clear()
	_rocket_followup.clear()
	_roll_reasons.clear()
	_roll_formulas.clear()
	_undefended_reasons.clear()
	_move_bonus_notes.clear()
	if _train_stage != null:
		_train_stage.cancel()
	_train_release()
	if _alkkagi != null:
		_alkkagi.cancel()
	_alkkagi_release(true)
	_alkkagi_top_view(false,true)
	_card_view_on = false
	_card_view_player = -1
	_card_view_serial += 1
	_release_card_zoom()
	if _card_mat != null and is_instance_valid(_card_mat):
		_card_mat.reveal = 0.0
	if _presenter != null:
		_presenter.center = _board_center() + Vector2(0, -40)
		_presenter.table_scale = 1.0
	_aim_pawn = -1
	_fx_generation += 1
	_hero_pending = {}
	if _hero_counter != null: _hero_counter.reset()
	_trap_pending.clear()
	_nuke_pending.clear()
	var victory_layer: CanvasLayer = get_node_or_null("VictoryCutsceneLayer") as CanvasLayer
	if victory_layer != null:
		var victory: VictoryCutscene = victory_layer.find_child("VictoryCutscene",true,false) as VictoryCutscene
		if victory != null: victory.cancel()
	_presentation_queue.clear()
	_presentation_draws.clear()
	_presentation_moves.clear()
	_move_chain_len = 0
	_move_chained = false
	if is_instance_valid(_announcement_extras):
		for extra: Node in _announcement_extras.get_children():
			extra.queue_free()
	_late_steps.clear()
	_draft_deferred.clear()
	_super_changes.clear()
	_super_hidden.clear()
	_trick_pending.clear()
	_necklace_blast_tiles.clear()
	_steal_from = -1
	_gambler_flash.clear()
	if _draw_fx != null:
		_draw_fx.clear()
	_draft_open = false
	_roll_total.clear()
	_rocket_target.clear()
	_is_playing_presentation = false
	_pawn_pending.clear()
	if augment_stage != null and _roll_button != null:
		_refresh_roll_pad()


## 처치 연출(컷신·장외 사출)은 같은 행동의 이동·발판 연출이 모두 끝난 뒤에 재생한다: 엔진은 한 번에 방송하므로 프레임 끝에 큐 맨 뒤로 보낸다.
## 처치(사출)가 아직 지연 큐에 있으면 그 뒤에, 없으면 바로 연출 큐에 세운다. 이동 4단계: 도착 칸 처치 연출이 끝난 뒤에 추가 이동(점프 부스트·발판·8번 공 돌진)을 보여 준다.
## 연출 단계 안에서 그 단계가 띄운 움직임(트윈)이 끝날 때까지 기다린다 (예외 규칙 2.1-2: 모달·트윈만 띄우고 바로 돌아가면
## 큐가 끝난 줄 알고 뒷 단계(템포 업 경고음 등)를 겹쳐 울린다). 판이 초기화되면(세대가 바뀌면) 바로 돌아간다.
func _await_tween(tween: Tween) -> void:
	var generation: int = _fx_generation
	while tween != null and tween.is_valid() and tween.is_running() and generation == _fx_generation and is_inside_tree():
		await get_tree().process_frame


## 연출 단계 안에서 정해진 시간만큼 기다린다 (게임 배속을 따른다). 판이 초기화되면 바로 돌아간다.
func _await_seconds(seconds: float) -> void:
	var generation: int = _fx_generation
	var timer: SceneTreeTimer = get_tree().create_timer(seconds)
	while timer.time_left > 0.0 and generation == _fx_generation and is_inside_tree():
		await get_tree().process_frame


## 연출 노드가 화면에서 치워질 때까지 기다린다 (_await_tween과 같은 이유).
func _await_freed(node: Node) -> void:
	var generation: int = _fx_generation
	while is_instance_valid(node) and node.is_inside_tree() and generation == _fx_generation and is_inside_tree():
		await get_tree().process_frame


func _enqueue_after_kills(step_callable: Callable, pawn_id: int = -1) -> void:
	if not _late_steps.is_empty():
		_enqueue_late(step_callable, pawn_id)
	else:
		enqueue_step(step_callable, pawn_id)


func _enqueue_late(step_callable: Callable, pawn_id: int = -1) -> void:
	if not _fx_on():
		step_callable.call()
		return
	if pawn_id != -1:
		_pawn_pending[pawn_id] = int(_pawn_pending.get(pawn_id, 0)) + 1
	# 미룰지는 지금(이 일이 일어난 순간) 정한다: 프레임 끝에 큐로 옮길 때는 엔진이 이미 다음 라운드 드래프트를 열었을 수 있다.
	_late_steps.append({"step": step_callable, "pawn": pawn_id, "defer": _draft_in_progress(), "pick": _pick_serial})
	if _late_steps.size() == 1:
		_flush_late_steps.call_deferred()


func _flush_late_steps() -> void:
	var batch: Array[Dictionary] = _late_steps.duplicate()
	_late_steps.clear()
	_enqueue_batch(batch)
	for entry: Dictionary in batch:
		var pawn_id: int = int(entry["pawn"])
		if pawn_id != -1:
			_pawn_pending[pawn_id] = maxi(int(_pawn_pending.get(pawn_id, 1)) - 1, 0)


## 아직 큐로 옮기지 않은 늦은 단계(처치 사출 등) 중 이 말의 것을 빼낸다: 초증강 연출이 그 장면을 자기 순서 안에서 직접 보여 줄 때.
func _take_late_steps_for(pawn_id: int) -> int:
	var kept: Array[Dictionary] = []
	var taken: int = 0
	for entry: Dictionary in _late_steps:
		if int(entry["pawn"]) == pawn_id:
			taken += 1
			_pawn_pending[pawn_id] = maxi(int(_pawn_pending.get(pawn_id, 1)) - 1, 0)
		else:
			kept.append(entry)
	_late_steps = kept
	return taken


## 굴림 보정 한 가지: label은 이름(번역 전), amount는 그 보정으로 늘거나 준 칸 수 (from → to 차이라 최소 1칸 같은 막음도 그대로 맞다).
func _add_roll_reason(player_id: int, label: String, amount: int) -> void:
	if not _fx_on() or amount == 0:
		return
	if not _roll_reasons.has(player_id):
		_roll_reasons[player_id] = []
	(_roll_reasons[player_id] as Array).append([label, amount])


## 눈금보다 더 가는 이유(퀸 +2칸·룩 직진 +2칸·나리 승급 등)를 말 위에 띄운 뒤 이동한다. 리벤지 부스터 이동이면 부스터 착지 뒤 [눈금 M칸 (이유)]에 붙인다.
func _on_move_bonus(pawn_id: int, notes: Array, revenge: int) -> void:
	_log_line("[추가 전진] %s: %s" % [_pawn_name(pawn_id), ", ".join(PackedStringArray(notes))], Color("ffd43b"))
	if not _fx_on():
		return
	if revenge > 0:
		_move_bonus_notes[pawn_id] = notes
		return
	# 말 위의 표시는 기물별 원인 뱃지([장기:포] 뛰어넘기 +3칸!)가 맡는다 (passive_triggered → _play_callout).


## 사출 목걸이가 라운드 끝에 터진다: 그 칸에서 펑! 하고 터진 뒤 말이 출발선으로 사출된다 (사출 기록은 평소처럼 이어진다).
func _on_necklace_exploded(pawn_id: int, tile: int) -> void:
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	var owner_id: int = pawn.owner_id if pawn != null else manager.current_player_id()
	_log_line("[사출 목걸이] P%d의 %s 목걸이가 터졌습니다!" % [owner_id, _pawn_name(pawn_id)], Color("ffa94d"))
	_record(owner_id, "사출 목걸이가 터져 말이 사출됨!", "", true)
	if _fx_on():
		_necklace_blast_tiles[pawn_id] = tile


## 딱지 (1.5.0 M3): 잡힌 사람의 손패 1장을 모두에게 보여 준다. 카드는 손에 그대로 남는다.
func _on_card_peeked(by_player: int, victim: int, card_id: StringName) -> void:
	_log_line(L10n.tf("[딱지] %s의 손패 공개: [%s]", [L10n.t(_player_name(victim)), L10n.t(_card_name(card_id))]), Color("ffa94d"))
	_record(by_player, L10n.tf("딱지가 %s의 손패를 뒤집었다! %s", [_log_who(victim), _bq(L10n.t(_card_name(card_id)))]))
	if _fx_on():
		var center := CenterContainer.new()  # 카드가 알림 폭만큼 늘어나지 않게
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(_make_card_face(card_id))
		_announce("딱지", "손패 공개!", L10n.tf("%s의 손패: %s", [L10n.t(_player_name(victim)), L10n.t(_card_name(card_id))]), Color("ffa94d"), center, 1.3)


## 말 위의 상태 표시(불씨·도토리·견제)만 다시 그린다.
func _refresh_pawn_marks(pawn_id: int) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if view == null or not is_instance_valid(view) or pawn == null:
		return
	var token := view.get_node_or_null("Bounce/Token") as PawnToken
	if token != null:
		token.configure(pawn, token.owner_color, token.use_art)


## 기물 고유 능력이 발동했다: 그 말 머리 위에 [기물] 원인 뱃지를 띄운다 (연출 큐 순서대로, 걸음을 끊지 않는다).
func _on_passive_triggered(pawn_id: int, passive: StringName) -> void:
	if PassiveCallout.text(passive) == "" or not _fx_on():
		return
	if CARD_FROM_PAWN_PASSIVES.has(passive):
		return  # 글 대신 그 말에서 카드가 튀어나와 손패로 날아간다 (_fly_card_from_pawn)
	if V140_PASSIVE_FX.has(passive):
		# 모양 효과도 배지와 같은 단계에서: 신호 순간에 바로 터뜨리면 말이 아직 앞 칸을 뛰는 중에 엉뚱한 자리에서 먼저 터졌다 (HANDOFF-058)
		enqueue_step(func() -> void:
			_play_v140_passive_fx(pawn_id, passive)
			await _play_callout(pawn_id, passive), pawn_id)
		return
	enqueue_step(_play_callout.bind(pawn_id, passive), pawn_id)


## 1.4.0 간식·미니 장난감 패시브 (V1_4 9.3·9.3-b): 배지와 함께 말 자리에서 짧은 모양 효과 [색, 소리, 모양].
const V140_PASSIVE_FX: Dictionary = {
	&"jelly_leap": [Color("e64980"), &"hop", &"squash"], &"jelly_cushion": [Color("e64980"), &"cover_drop", &"ring"],
	&"sugar_coat": [Color("f06595"), &"card_impact", &"shards"], &"pudding_awake": [Color("f59f00"), &"good", &"burst"],
	&"macaron_push": [Color("d6336c"), &"dash", &"ring"], &"domino_chain": [Color("343a40"), &"slam", &"shards"],
	&"ball_bounce": [Color("2f9e44"), &"hop", &"squash"], &"spinner_boost": [Color("ae3ec9"), &"warp", &"ring"],
	&"lego_follow": [Color("e03131"), &"toy_click", &"ring"],
	&"erase_trap": [Color("1c7ed6"), &"ticket_rustle", &"shards"], &"ddakji_flip": [Color("e8590c"), &"card_impact", &"burst"],
	&"magnet_pull": [Color("c2255c"), &"toy_click", &"ring"], &"ember_dash": [Color("e8590c"), &"dash", &"burst"],
	&"acorn_store": [Color("2f9e44"), &"card_pick", &"squash"], &"tent_ward": [Color("1c7ed6"), &"cover_drop", &"ring"],
	&"boomerang_graze": [Color("d9480f"), &"dash", &"shards"],
}


## 1.4.0 간식·미니 장난감 패시브: 말 자리에서 짧은 효과. 크림색 판 위에서도 보이게 진한 색 고리 2겹 + 파편, 말랑 계열은 찌그러지며 콩 튄다.
func _play_v140_passive_fx(pawn_id: int, passive: StringName) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	if view == null or not is_instance_valid(view):
		return
	var spec: Array = V140_PASSIVE_FX[passive]
	var color: Color = spec[0]
	var at: Vector2 = view.position  # 고리·파편은 말과 같은 _pawn_layer 안 좌표다
	Sfx.play(spec[1], -7.0)
	match spec[2]:
		&"ring":
			_impact_ring(at, color, 52.0)
			get_tree().create_timer(0.12 * _motion_pace()).timeout.connect(_impact_ring.bind(at, color, 36.0))
			_burst_shards(at + Vector2(0, -14), color, 10)
		&"shards":
			_impact_ring(at, color, 44.0)
			_burst_shards(at + Vector2(0, -14), color, 22)
		&"burst":
			_impact_ring(at, color, 64.0)
			get_tree().create_timer(0.12 * _motion_pace()).timeout.connect(_impact_ring.bind(at, color, 44.0))
			_burst_shards(at + Vector2(0, -18), color, 26)
		&"squash":  # 말랑 찌그러졌다 콩 튀어 오른다 (scale Y 0.6 → 1.35 → 1.0, 위로 18px)
			_impact_ring(at, color, 46.0)
			var base: Vector2 = view.scale
			var home: Vector2 = view.position
			var pace: float = _motion_pace()
			var tween := view.create_tween()
			tween.tween_property(view, "scale", Vector2(base.x * 1.25, base.y * 0.6), 0.09 * pace)
			tween.tween_property(view, "scale", Vector2(base.x * 0.85, base.y * 1.35), 0.14 * pace)
			tween.parallel().tween_property(view, "position", home + Vector2(0, -18), 0.14 * pace).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tween.tween_property(view, "scale", base, 0.18 * pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(view, "position", home, 0.18 * pace).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


const CALLOUT_SECONDS: float = 1.3  ## 2026-11 납득 보강: 0.8 -> 1.3 (원인 문구를 읽을 시간)


## 능력 배지 문구에서 앞의 [이름]을 뗀다 (번역된 문구에도 같은 꼴이 쓰인다). 떼면 비는 문구는 그대로 둔다.
static func callout_effect_text(text: String) -> String:
	var trimmed: String = text.strip_edges()
	if trimmed.begins_with("[") and trimmed.contains("]"):
		var rest: String = trimmed.substr(trimmed.find("]") + 1).strip_edges()
		if rest != "":
			return rest
	return trimmed


## 원인 뱃지: 말 머리 위에 [기물 글자 칩 + 원인 문구]를 0.8초 크게 띄운다. 말의 자식이라 말이 움직여도 따라간다.
## 같은 말에 여러 개가 겹치면 위로 쌓는다. 연출 큐를 붙잡지 않는다 (걸음은 바로 이어진다).
func _play_callout(pawn_id: int, passive: StringName) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if view == null or not is_instance_valid(view) or pawn == null:
		return
	var tint: Color = PassiveCallout.color(passive)
	var badge := PanelContainer.new()
	badge.name = "PassiveCallout"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.z_index = 70
	var box: StyleBoxFlat = _style(Color(0.07, 0.08, 0.12, 0.92), tint, 3, 14, 10, 0)
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	box.content_margin_left = 6
	badge.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(row)
	var chip := _make_label(PawnCatalog.unit_letter(pawn.kind, pawn.unit_no), 18, Color("13151d"))
	chip.custom_minimum_size = Vector2(26, 26)
	chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chip.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chip.add_theme_stylebox_override("normal", _style(tint, tint, 0, 13, 0, 0))
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(chip)
	# 1.3.1 글 줄이기: 앞의 기물 글자 칩이 누구인지 보여 주므로 문구의 [기물 이름]은 떼고 효과만 ("이동 +2칸!")
	var label := _make_label(callout_effect_text(L10n.t(PassiveCallout.text(passive))), 22, Color.WHITE)
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	var stacked: int = 0
	for child: Node in view.get_children():
		if child.name.begins_with("PassiveCallout") and not child.is_queued_for_deletion():
			stacked += 1
	view.add_child(badge)
	if passive == &"trpg_level":
		PresentationAudio.one_shot(badge, &"trpg_level", -7.0)
	elif passive == &"knight_guard" and pawn.sub_type() == GameEnums.PawnSubType.TRPG_ROGUE:
		PresentationAudio.one_shot(badge, &"trpg_parry", -7.0)
	badge.reset_size()
	var counter: float = 1.0 / maxf(absf(view.scale.x), 0.2)  # 깊이 배율과 상관없이 같은 크기로
	badge.pivot_offset = badge.size / 2.0
	badge.position = Vector2(-badge.size.x / 2.0, -78.0 - 34.0 * stacked * counter)
	badge.scale = Vector2.ONE * 0.4 * counter
	badge.modulate.a = 0.0
	_mark_oneshot(badge, CALLOUT_SECONDS + 0.6)
	var tween: Tween = badge.create_tween()
	tween.tween_property(badge, "scale", Vector2.ONE * counter, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(badge, "modulate:a", 1.0, 0.1)
	tween.tween_interval(CALLOUT_SECONDS - 0.16)
	tween.tween_property(badge, "modulate:a", 0.0, 0.25)
	tween.parallel().tween_property(badge, "position:y", badge.position.y - 16.0, 0.25)
	tween.tween_callback(badge.queue_free)


## 굴림이 끝나면(주사위가 완전히 멈춘 뒤) 가속 보너스까지 합친 최종 이동 칸수를 숫자로 보여 주고 0.3초 뒤에 이동을 시작한다.
func _enqueue_roll_summary(data: Dictionary) -> void:
	if not _fx_on():
		return
	var result: Dictionary = data["result"]
	if bool(result.get("ends_turn", false)) or bool(result.get("can_continue", false)):
		return
	var steps: int = int(result.get("steps", 0))
	if steps <= 0:
		return
	var player: int = int(data["player_id"])
	_roll_total[player] = steps
	if not _roll_reasons.has(player):
		_roll_reasons[player] = []
	enqueue_step(func() -> void:
		await get_tree().process_frame  # 같은 굴림의 보너스 이벤트가 모두 도착한 뒤
		var frames: int = 0
		while (_fx_busy or _gambler_result_busy()) and frames < 720:
			frames += 1
			await get_tree().process_frame
		var total: int = int(_roll_total.get(player, steps))
		_roll_total.erase(player)
		var reasons: Array = _roll_reasons.get(player, [])
		_roll_reasons.erase(player)
		if not reasons.is_empty():
			if not _roll_formulas.has(player) or int(((_roll_formulas[player] as Array).back() as Dictionary).get("serial", -1)) != state.turn_serial:
				_roll_formulas[player] = []
			(_roll_formulas[player] as Array).append({"raw": steps, "terms": reasons, "total": total, "serial": state.turn_serial})
		if total != steps:  # 보너스가 붙었을 때만 최종 칸 수를 크게 (기본 눈금은 굴림 스테이지가 이미 보여 줬다)
			_number_pop(_board_center() + Vector2(0, -60), "%d칸!" % total, Color("ffd43b"))  # 혼자 떠올랐다 사라진다 (이동을 붙잡지 않는다)
		if not reasons.is_empty():  # UX-01: 보정이 하나라도 붙으면 [기본 ± 보정 = 최종] 식 칩 (합이 0이어도 왜 그대로인지 보인다)
			_show_roll_formula_chip(move_breakdown_text(steps, [], 0, -1, true, reasons, total))
		await get_tree().create_timer(ROLL_SUMMARY_LEAD).timeout)


## UX-01: 굴림 결과 합산 식 칩 (크림 바탕, 판 가운데 위). 혼자 떠올랐다 사라진다 (이동을 붙잡지 않는다).
const ROLL_FORMULA_SECONDS: float = 2.2


func _show_roll_formula_chip(text: String) -> void:
	var old: Node = get_node_or_null("RollFormulaChip")
	if old != null:
		old.name = "RollFormulaChipOld"
		old.queue_free()
	var chip := PanelContainer.new()
	chip.name = "RollFormulaChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.z_index = 62
	chip.add_theme_stylebox_override("panel", _style(Color("fbf4df"), Color("f0ae26"), 3, 14, 8, 6))
	var row: Control = EmojiText.build(text, MobileSupport.text_px(18), Color("4a3520"), 0, Color.WHITE, 620.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	chip.add_to_group(ONESHOT_FX_GROUP)
	add_child(chip)
	chip.reset_size()
	chip.position = _board_center() + Vector2(-chip.size.x * 0.5, -12.0)
	# 겹침 조율(판 가운데 띠): 결과 배너가 아직 떠 있으면 그 아래에 붙인다 (배너 → 식 순서로 읽힌다)
	if _center_banner != null and _center_banner.visible and _center_banner.modulate.a > 0.05:
		chip.position.y = maxf(chip.position.y, _center_banner.position.y + _center_banner.size.y + 8.0)
	chip.modulate.a = 0.0
	var tween := chip.create_tween()
	tween.tween_property(chip, "modulate:a", 1.0, 0.15)
	tween.tween_interval(ROLL_FORMULA_SECONDS)
	tween.tween_property(chip, "modulate:a", 0.0, 0.3)
	tween.tween_callback(chip.queue_free)


func _process_presentation_queue() -> void:
	_is_playing_presentation = true
	var generation: int = _fx_generation
	while not _presentation_queue.is_empty():
		var next_step: Callable = _presentation_queue.pop_front()
		var is_draw: bool = bool(_presentation_draws.pop_front()) if not _presentation_draws.is_empty() else false
		var is_move: bool = bool(_presentation_moves.pop_front()) if not _presentation_moves.is_empty() else false
		if not (is_draw and _chained_draw):
			await _presentation_wait_ready(generation)
		if generation != _fx_generation:
			break
		if is_move and not _move_chained:
			_move_chain_len = 1
			while _move_chain_len <= _presentation_moves.size() and bool(_presentation_moves[_move_chain_len - 1]):
				_move_chain_len += 1
		elif not is_move:
			_move_chain_len = 0
		var started_msec: int = Time.get_ticks_msec()
		await next_step.call()  # ★ 앞 연출이 100% 끝날 때까지 다음 연출은 절대 시작하지 않는다
		# 카드 여러 장을 연달아 받으면(초증강·패키지) 다음 카드도 바로 띄운다: 순서는 카드 연출(CardDrawFX)의 줄이 지키고,
		# 줄이 길면 빨리 감는다. 마지막 카드가 끝난 뒤에야 다음 연출로 넘어간다.
		_chained_draw = is_draw and not _presentation_draws.is_empty() and bool(_presentation_draws[0])
		if _chained_draw:
			continue
		# 걸음이 이어지면(다음 단계도 걸음) 정리 대기·여운 없이 바로 다음 칸으로 뛴다: 걸음 단계는 자기 점프가 끝날 때까지 이미 기다렸다.
		_move_chained = is_move and not _presentation_moves.is_empty() and bool(_presentation_moves[0])
		if _move_chained:
			continue
		await _presentation_settle(generation)
		if generation != _fx_generation:
			break
		if not NO_LINGER_LABELS.has(presentation_label) and Time.get_ticks_msec() - started_msec >= STEP_LINGER_MIN_MSEC:
			await _presentation_linger(generation)  # 결과를 잠깐 보여 준 뒤 넘긴다
			if generation != _fx_generation:
				break
	if generation != _fx_generation:
		return  # 판이 초기화됐다: 새 큐가 이어받는다
	_is_playing_presentation = false
	_pawn_pending.clear()
	if state != null and manager != null and is_inside_tree():
		_refresh_all()  # 큐가 비면 연출이 건드리지 않은 나머지 변화를 화면에 맞춘다


## 연출 여운: 보여 준 단계가 끝난 뒤 STEP_LINGER_SECONDS(AI 터보 턴은 3/4)만큼 결과를 보여 준다.
func _presentation_linger(generation: int) -> void:
	var seconds: float = STEP_LINGER_SECONDS * (0.75 if _turbo_turn() else 1.0)
	if seconds <= 0.0 or not pacing_enabled or instant_roll_for_test:
		return
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while generation == _fx_generation and Time.get_ticks_msec() < until:
		await get_tree().process_frame


## 알림 카드·워프 연출이 보드를 가리고 있으면 끝날 때까지 기다린다 (최대 12초).
func _presentation_wait_ready(generation: int) -> void:
	var frames: int = 0
	# 큐에 든 단계는 이미 지금 재생해도 되는 것들이다 (드래프트 뒤로 미룰 연출은 _draft_deferred에 따로 모인다).
	# 그래서 미뤄 둔 드래프트 연출이 있다고 기다리지 않는다: 기다리면 드래프트가 열린 동안 남은 걸음마다 12초 상한까지 멈춰 한 칸씩 기어갔다.
	while generation == _fx_generation and (_fx_holding(false) or _fx_busy or _gambler_result_busy() or (_draw_fx != null and _draw_fx.busy())) and (frames < 720 or _gambler_result_busy() or (_draw_fx != null and _draw_fx.busy())):
		frames += 1
		await get_tree().process_frame


## 한 단계가 시작한 움직임·컷인·배너·여운이 모두 끝나기를 기다린다 (최대 12초).
func _presentation_settle(generation: int) -> void:
	var frames: int = 0
	while generation == _fx_generation and _presentation_step_busy() and (frames < 720 or (_draw_fx != null and _draw_fx.busy())):
		frames += 1
		await get_tree().process_frame


func _presentation_step_busy() -> bool:
	if _gambler_result_busy():
		return true
	if _draw_fx != null and _draw_fx.busy():
		return true
	if _stage_warps > 0 or _fx_busy:
		return true
	if _capture_cutin != null and _capture_cutin.busy():
		return true
	if _announcer != null and _announcer.holding():
		return true
	if Time.get_ticks_msec() < _fx_until_msec:
		return true
	for view: Node2D in _pawn_views.values():
		if _fx_running(view):
			return true
	return false


## 연출 큐가 일하는 중이거나 대기 중인가 (입력·봇·다음 턴·증강 창은 이 동안 기다린다).
func _presentation_active() -> bool:
	return _is_playing_presentation or not _presentation_queue.is_empty() or not _late_steps.is_empty()


## 알림 카드가 끝난 뒤(문이 열린 뒤, 카드가 없으면 바로) 실행한다. 이제 연출 큐의 한 단계로 순서대로 실행된다.
func _fx_when_announced(action: Callable) -> void:
	if not _fx_on():
		return
	enqueue_step(action)


## 알림 카드가 가리고 있어서 말을 움직이면 안 되는 때인가.
## include_draft=false: 연출 큐 자신이 묻는 경우 (큐의 단계는 드래프트와 상관없이 재생해도 된다).
func _fx_holding(include_draft: bool = true) -> bool:
	if _duel_arena != null and is_instance_valid(_duel_arena) and _duel_arena.holds_board():
		return true  # 결투 승패가 공개되기 전에 누가 날아가는지 보여 주지 않는다
	if include_draft and not _draft_deferred.is_empty():
		return true  # 드래프트 효과는 증강 공개 뒤에: 그 전에는 말 그림을 옮기지 않는다
	return _stage_warps > 0 or (_announcer != null and _announcer.holding() and not _fx_gate_open)


## 문으로 등록한 알림 한 건이 끝났다: 말 움직임 연출을 시작하고, 다음 알림은 그 연출이 끝난 뒤에 띄운다.
func _on_announcer_entry_finished(serial: int) -> void:
	if serial == _draft_stamp_serial:
		_draft_stamp_serial = -1
	if state == null or not _fx_gates.has(serial):
		return
	_fx_gates.erase(serial)
	_fx_gate_open = true
	_fx_after_announcer()
	_refresh_pawns()
	_announcer.hold_until_msec = maxi(_announcer.hold_until_msec, _fx_until_msec)


## 알림 카드가 끝났다 (말 걸음·예약 연출은 이제 연출 큐가 순서대로 재생한다).
func _fx_after_announcer() -> void:
	_fx_hint_bonus = 0.0


## 한 칸 이동(또는 포물선 비행)의 한 프레임: t는 0..1.
func _apply_hop(t: float, view: Node2D, from_pos: Vector2, to_pos: Vector2, from_scale: float, to_scale: float, arc: float, peak: float, spin: float, tilt: float = 0.0) -> void:
	if not is_instance_valid(view):
		return
	var eased: float = t * t * (3.0 - 2.0 * t)
	var lift: float = sin(PI * t)
	view.position = from_pos.lerp(to_pos, eased) + Vector2(0.0, -arc * lift)
	view.scale = Vector2.ONE * lerpf(from_scale, to_scale, eased) * lerpf(1.0, peak, lift)
	view.rotation = spin * eased + tilt * lift


## 말 하나를 현재 자리에서 목표 자리로 포물선으로 옮긴다 (옵션: dur arc peak spin delay from_pos from_scale from_alpha drop).
func _glide(view: Node2D, to_pos: Vector2, to_scale: float, opts: Dictionary = {}) -> void:
	_kill_fx(view)
	var from_pos: Vector2 = opts.get("from_pos", view.position)
	var from_scale: float = float(opts.get("from_scale", view.scale.x))
	var distance: float = from_pos.distance_to(to_pos)
	var cap: float = float(opts.get("pace_cap", _motion_pace()))
	var duration: float = float(opts.get("dur", clampf(0.3 + distance / 1100.0, 0.32, 0.8))) * cap
	var delay: float = float(opts.get("delay", 0.0)) * cap
	var arc: float = float(opts.get("arc", clampf(distance * 0.16, 12.0, 64.0)))
	var peak: float = float(opts.get("peak", 1.0))
	var spin: float = float(opts.get("spin", 0.0))
	var from_alpha: float = float(opts.get("from_alpha", 1.0))
	var tilt: float = float(opts.get("tilt", 0.0))
	if bool(opts.get("drop", false)):
		from_pos = to_pos + Vector2(0.0, -150.0)
		from_scale = to_scale * 2.4
		from_alpha = 0.0
		arc = 0.0
		duration = 0.55 * _motion_pace()
		delay = 0.0
	view.visible = true
	view.z_index = 4
	view.position = from_pos
	view.scale = Vector2.ONE * from_scale
	view.modulate = Color(1, 1, 1, from_alpha)
	if bool(opts.get("homerun", false)):
		_glide_homerun(view, to_pos, to_scale, delay, bool(opts.get("land_thud", false)))
		return
	var tween: Tween = create_tween().bind_node(view)  # 새 판이 말을 지우면 연출도 함께 끝난다
	if delay > 0.0:
		tween.tween_interval(delay)
	if opts.has("land_tile"):
		view.set_meta("land_tile", int(opts["land_tile"]))
	view.set_meta("land_big", bool(opts.get("land_big", false)))
	view.set_meta("land_thud", bool(opts.get("land_thud", false)))
	tween.tween_method(_apply_hop.bind(view, from_pos, to_pos, from_scale, to_scale, arc, peak, spin, tilt), 0.0, 1.0, duration)
	if from_alpha < 1.0:
		tween.parallel().tween_property(view, "modulate:a", 1.0, duration * 0.5)
	tween.tween_callback(_glide_done.bind(view))
	view.set_meta("fx", tween)
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now((delay + duration) * 1000.0 + 60))


## 장외 홈런: 잡힌 말이 보드 밖(화면 좌상단·우상단 바깥)으로 초고속으로 날아가며 1080도 회전하고 크기가 변한다 (뒤에 흰 연기·별 잔상).
## 화면 밖으로 사라진 뒤 출발선 타일 위에서 툭 떨어져 바운스한다.
const HOMERUN_SECONDS: float = 0.38
const HOMERUN_ROTATION: float = 1080.0


func _glide_homerun(view: Node2D, to_pos: Vector2, to_scale: float, delay: float, land_thud: bool) -> void:
	var from_pos: Vector2 = view.position
	var screen: Vector2 = get_viewport_rect().size
	var go_left: bool = from_pos.x < _board_center().x
	var exit_global: Vector2 = Vector2(-320.0, -220.0) if go_left else Vector2(screen.x + 320.0, -220.0)
	var parent: CanvasItem = view.get_parent() as CanvasItem
	var exit_pos: Vector2 = parent.get_global_transform().affine_inverse() * exit_global if parent != null else exit_global
	var duration: float = HOMERUN_SECONDS * _motion_pace()
	var from_scale: float = view.scale.x
	var tween: Tween = create_tween().bind_node(view)
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_callback(func() -> void:
		Sfx.play(&"launch"))
	tween.tween_method(_apply_homerun.bind(view, from_pos, exit_pos, from_scale), 0.0, 1.0, duration)
	tween.tween_callback(_homerun_return.bind(view, to_pos, to_scale, land_thud))
	view.set_meta("fx", tween)
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now((delay + duration) * 1000.0 + 120))


func _apply_homerun(t: float, view: Node2D, from_pos: Vector2, exit_pos: Vector2, from_scale: float) -> void:
	if not is_instance_valid(view):
		return
	var eased: float = t * t  # 처음엔 살짝 웅크렸다가 점점 빨라진다
	view.position = from_pos.lerp(exit_pos, eased) + Vector2(0.0, -90.0 * sin(PI * minf(t * 1.2, 1.0)))
	view.rotation = deg_to_rad(HOMERUN_ROTATION) * eased
	view.scale = Vector2.ONE * from_scale * lerpf(1.0, 2.4, sin(PI * t * 0.8))
	var step: int = int(t * 7.0)
	if int(view.get_meta("trail_step", -1)) != step:
		view.set_meta("trail_step", step)
		_burst_shards(view.position, Color("f8f9fa"), 3)
		_burst_shards(view.position, Color("ffe066"), 2)


## 홈런 뒤: 말은 날아가기만 한다. 출발선 대기 말은 보드에 그리지 않으므로 숨긴 채로 출발선 자리에 둔다
## (예전에는 보이는 채로 옮겨 두어 연출 큐가 끝날 때까지 출발선에 잠깐 나타났다가 사라졌다).
func _homerun_return(view: Node2D, to_pos: Vector2, to_scale: float, _land_thud: bool) -> void:
	if not is_instance_valid(view):
		return
	view.visible = false
	if view.has_meta("trail_step"):
		view.remove_meta("trail_step")
	view.rotation = 0.0
	view.position = to_pos
	view.scale = Vector2.ONE * to_scale
	view.modulate = Color.WHITE
	for key: String in ["land_tile", "land_big", "land_thud"]:
		if view.has_meta(key):
			view.remove_meta(key)
	_glide_done(view)


func _glide_done(view: Node2D) -> void:
	if not is_instance_valid(view):
		return
	view.remove_meta("fx")
	_fx_landed(view)
	view.rotation = 0.0
	view.z_index = 0
	view.modulate = Color.WHITE
	if state != null:
		call_deferred("_refresh_all")


## 중립 기물 같은 단순한 노드를 목표 자리로 미끄러뜨린다.
func _glide_node(node: Node2D, to_pos: Vector2, seconds: float) -> void:
	if node.has_meta("fx"):
		var running: Tween = node.get_meta("fx")
		if running != null and running.is_valid():
			running.kill()
	var duration: float = seconds * _motion_pace()
	var tween: Tween = create_tween()
	tween.tween_property(node, "position", to_pos, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		if is_instance_valid(node):
			node.remove_meta("fx"))
	node.set_meta("fx", tween)
	_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(duration * 1000.0 + 60))


## 상태가 바뀐 뒤 말의 화면 자리를 맞춘다: 자리가 달라졌으면 순간이동 대신 포물선으로 움직이고(힌트가 있으면 그 모양으로), 끝나면 보이기/숨기기를 정한다.
func _settle_pawn_view(view: Node2D, pawn: PlayerPawn, force: bool = false) -> void:
	if _alkkagi_controlled.has(pawn.entity_id) or _train_controlled.has(pawn.entity_id) or _nitro_victims.has(pawn.entity_id) or _beam_victims.has(pawn.entity_id):
		return
	var target_pos: Vector2 = _pawn_position(pawn)
	var target_scale: float = _depth_scale(tile_norm(pawn.current_tile_idx).y)
	var want_visible: bool = pawn.carrier == null and not pawn.is_finished and pawn.has_left_start
	(view.get_node("Shadow") as FlatPolygon).visible = true
	if not _fx_on():
		_kill_fx(view)
		view.position = target_pos
		view.scale = Vector2.ONE * target_scale
		view.visible = want_visible
		view.modulate = Color.WHITE
		return
	if _fx_running(view):
		return  # 움직이는 중이다: 끝나면 다시 맞춘다
	if _fx_holding():
		return  # 알림 카드가 가리는 동안은 기다린다: 카드가 끝나면 다시 맞춘다
	if _presentation_active() and not force:
		return  # 연출 큐가 순서대로 보여 주는 중이다: 큐가 비면 한꺼번에 맞춘다
	if _rocket_target.has(pawn.entity_id) and not force:
		return  # 로켓 출격 걸음이 아직 다 오지 않았다
	if view.visible and view.position.distance_to(target_pos) > 3.0:
		_glide(view, target_pos, target_scale, _take_hint(pawn.entity_id))
		return
	view.position = target_pos
	view.scale = Vector2.ONE * target_scale
	view.modulate = Color.WHITE
	if want_visible and not view.visible:
		# 새로 나타난다: 낙하(모치고마) 힌트가 있으면 위에서 떨어지고, 아니면 작게 시작해 커진다.
		var hint: Dictionary = _take_hint(pawn.entity_id)
		if not bool(hint.get("drop", false)):
			hint = {"from_scale": target_scale * 0.3, "arc": 0.0, "dur": 0.3, "from_pos": target_pos}
		_glide(view, target_pos, target_scale, hint)
		return
	view.visible = want_visible


## Replace only this shot's pending ejection, preserving the counter gate and stack order.
func _fx_bang(shooter: int, target_pawn_id: int) -> void:
	if not _fx_on():
		return
	var action: Callable = _play_bang.bind(shooter, target_pawn_id)
	for entry: Dictionary in _late_steps:
		if int(entry["pawn"]) == target_pawn_id:
			entry["step"] = action
			return
	# Replayed event without an engine signal still uses the same guarded presentation.
	_enqueue_late(action, target_pawn_id)


func _play_bang(shooter: int, target_pawn_id: int) -> void:
	if not _ejection_confirmed(target_pawn_id):
		_show_defended(target_pawn_id)
		return
	var view: Node2D = _pawn_views.get(target_pawn_id)
	var pawn: PlayerPawn = state.get_pawn(target_pawn_id)
	if not is_instance_valid(view) or pawn == null:
		return
	var generation: int = _fx_generation
	var stage: Node2D = preload("res://scenes/bang_stage.gd").new()
	add_child(stage)
	stage.play(self, shooter, target_pawn_id, _motion_pace())
	while generation == _fx_generation and is_instance_valid(stage) and not stage.released and not stage.complete:
		await get_tree().process_frame
	if generation != _fx_generation or not is_instance_valid(stage) or not stage.released:
		if is_instance_valid(stage): stage.cancel()
		return
	_record_ejection(target_pawn_id, shooter, true)
	# Release on the hit beat, without another queue linger between bullet and launch.
	await _play_capture_eject(target_pawn_id, shooter, pawn.owner_id, false, false)
	while generation == _fx_generation and is_instance_valid(stage) and not stage.complete:
		await get_tree().process_frame
	if is_instance_valid(stage): stage.queue_free()


## Keep the UDO +4 card's existing feedback independent of the BANG! cutscene.
func _fx_simple_shot(shooter: int, target_pawn_id: int) -> void:
	if not _fx_on():
		return
	Sfx.play(&"shot")
	var view: Node2D = _pawn_views.get(target_pawn_id)
	var card: Dictionary = _profiles.get(shooter, {})
	if view == null or card.is_empty():
		return
	var panel: Control = card["panel"]
	var from_pos: Vector2 = panel.global_position + panel.size * panel.scale / 2.0
	var to_pos: Vector2 = view.position
	var flight: float = 0.35 * _motion_pace()
	_fx_when_announced(func() -> void:
		var bullet := FlatPolygon.new()
		bullet.polygon = _circle_points(5.0, 12)
		bullet.color = Color("ffe066")
		bullet.position = from_pos
		bullet.z_index = 19
		_pawn_layer.add_child(bullet)
		var tween: Tween = create_tween()
		tween.tween_property(bullet, "position", to_pos, flight).set_trans(Tween.TRANS_LINEAR)
		tween.tween_callback(func() -> void:
			_impact_ring(to_pos, Color("ff6b6b"), 30.0)
			bullet.queue_free())
		_fx_until_msec = maxi(_fx_until_msec, _msec_from_now((flight + 0.5 * _motion_pace()) * 1000.0 + 120)))


# ---------------------------------------------------------------------------
# 게임 필(타격감): 화면 흔들림 / 착지 찌그러짐 / 발자국 파동 / 파편 / 플로팅 배지
# ---------------------------------------------------------------------------

## 보드 화면 전체가 intensity(px)만큼 duration초 동안 점점 약해지며 흔들린다.
func screen_shake(intensity: float, duration: float) -> void:
	if not _fx_on() or not GameSession.screen_shake:
		return
	if not _shake_active:
		_shake_origin = position
	_shake_active = true
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	_shake_tween.tween_method(func(t: float) -> void:
		position = _shake_origin + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * intensity * (1.0 - t), 0.0, 1.0, duration)
	_shake_tween.tween_callback(func() -> void:
		position = _shake_origin
		_shake_active = false)


## 점프가 끝나 발이 닿았다: 말이 납작해졌다가 탱글하게 돌아오고, 밟은 타일이 환해졌다 가라앉는다. big이면 내리찍기(흔들림+충격파).
func _fx_land(view: Node2D, tile: int, big: bool) -> void:
	if not _fx_on() or not is_instance_valid(view):
		return
	var bounce: Node2D = view.get_node_or_null("Bounce")
	if bounce != null:
		bounce.scale = Vector2(1.25, 0.78)
		var squash: Tween = create_tween()
		squash.tween_property(bounce, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tile >= 0:
		_tile_glow(tile)
	if big:
		Sfx.play(&"slam")
	else:
		# 연달아 걸을 때는 한 칸마다 음높이를 조금씩 올려 다다다닥 달리는 느낌을 낸다 (잠깐 멈추면 처음 높이로).
		var now: int = Time.get_ticks_msec()
		_step_chain = _step_chain + 1 if now - _step_sound_msec < 700 else 0
		_step_sound_msec = now
		Sfx.play(&"hop", 0.0, 0.01, minf(0.95 + 0.05 * float(_step_chain), 1.35))
	if big:
		screen_shake(9.0, 0.25)
		_impact_ring(view.position, Color("fff3bf"), 52.0)
		_burst_shards(view.position, Color("ffd43b"), 10)


func _fx_landed(view: Node2D) -> void:
	if not _fx_on():
		return
	var tile: int = int(view.get_meta("land_tile", -1))
	var big: bool = bool(view.get_meta("land_big", false))
	var thud: bool = bool(view.get_meta("land_thud", false))
	for key: String in ["land_tile", "land_big", "land_thud"]:
		if view.has_meta(key):
			view.remove_meta(key)
	if tile >= 0 or big:
		_fx_land(view, tile, big)
	elif thud:
		Sfx.play(&"thud")
		# 출발선에 쿵 떨어지는 소리 없는 소리: 작은 충격파와 흔들림
		var bounce: Node2D = view.get_node_or_null("Bounce")
		if bounce != null:
			bounce.scale = Vector2(1.3, 0.7)
			create_tween().tween_property(bounce, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_impact_ring(view.position, Color("ced4da"), 30.0)
		screen_shake(4.0, 0.15)


## 타일이 순간 환해졌다가 서서히 원래 색으로 돌아온다 (발자국 파동).
func _tile_glow(tile: int) -> void:
	var view: Control = _tile_views.get(tile)
	if view == null:
		return
	view.modulate = Color(1.7, 1.7, 1.35)
	create_tween().tween_property(view, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 한 점에서 사방으로 튀는 파편 (원샷 파티클).
## 파편이 흩어져 사라지는 시간 (초).
const BURST_LIFETIME: float = 0.55


func _burst_shards(at: Vector2, color: Color, amount: int = 12) -> void:
	if not _fx_on() or not is_inside_tree():
		return
	var particles: CPUParticles2D = _fx_pool.take(&"shards")
	if particles == null:
		particles = _fx_pool.adopt(&"shards", CPUParticles2D.new())
		particles.z_index = 18
		particles.one_shot = true
		particles.texture = COMMON_FLECK
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.08, 0.55, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
		particles.color_ramp = fade
		# 다 터지면 지우지 않고 풀로 돌려놓는다 (노드의 신호에 연결: 노드가 지워지면 연결도 풀린다)
		particles.finished.connect(_fx_pool.give_back.bind(particles))
		_pawn_layer.add_child(particles)
	particles.position = at
	particles.visible = true
	particles.amount = clampi(amount, 1, MAX_BURST_PARTICLES)
	particles.lifetime = BURST_LIFETIME
	particles.explosiveness = 1.0
	particles.direction = Vector2.UP
	particles.spread = 180.0
	particles.initial_velocity_min = 110.0
	particles.initial_velocity_max = 240.0
	particles.gravity = Vector2(0.0, 320.0)
	# The painted chip has transparent padding; keep its visible body a few pixels wide.
	particles.scale_amount_min = 7.0 / COMMON_FLECK.get_width()
	particles.scale_amount_max = 16.0 / COMMON_FLECK.get_width()
	particles.angle_min = -180.0
	particles.angle_max = 180.0
	particles.angular_velocity_min = -260.0
	particles.angular_velocity_max = 260.0
	particles.damping_min = 50.0
	particles.damping_max = 90.0
	particles.color = color
	particles.restart()  # 풀에서 꺼낸 노드도 처음부터 다시 터진다
	_mark_oneshot(particles, 0.8)


## 실제 말 그림의 윤곽을 남긴다. 점프·회전한 순간의 자세를 고정하고 짧게 흐려진다.
func _fx_trail(view: Node2D, seconds: float, color: Color) -> void:
	if not _fx_on() or not is_inside_tree() or not is_instance_valid(view):
		return
	var generation: int = _fx_generation
	var tracked_view: WeakRef = weakref(view)
	var loops: int = maxi(int(seconds / 0.045), 1)
	var tween: Tween = create_tween().set_loops(loops)
	var sample := {"position": Vector2.INF}
	tween.tween_callback(func() -> void:
		var source: Node2D = tracked_view.get_ref() as Node2D
		if generation != _fx_generation or not _fx_on() or not is_instance_valid(source) or source.is_queued_for_deletion() or not source.is_visible_in_tree():
			tween.kill()
			return
		var token: PawnToken = source.get_node_or_null("Bounce/Token") as PawnToken
		if token == null or not token.use_art or token.artwork.is_empty():
			return
		if token.global_position.distance_to(sample.position) < 2.0:
			return
		sample.position = token.global_position
		_pawn_trail_sample(token, color))
	tween.tween_interval(0.045)


func _pawn_trail_sample(token: PawnToken, color: Color) -> void:
	var ghost: Sprite2D = _fx_pool.take(&"trail")
	if ghost == null:
		ghost = _fx_pool.adopt(&"trail", Sprite2D.new())
		ghost.region_enabled = true
		ghost.region_filter_clip_enabled = true
		var silhouette := ShaderMaterial.new()
		silhouette.shader = PAWN_SILHOUETTE
		ghost.material = silhouette
		_pawn_layer.add_child(ghost)
	var region: Rect2 = token.artwork.region
	var factor: float = minf(PawnToken.BODY_BOX.size.x / region.size.x, PawnToken.BODY_BOX.size.y / region.size.y)
	var source: Node2D = token.get_parent().get_parent() as Node2D
	ghost.z_index = mini(source.z_index, 3)
	_pawn_layer.move_child(ghost, 0)  # Behind the pawn, above the board even at z=0.
	ghost.texture = token.artwork.texture
	ghost.region_rect = region
	ghost.transform = _pawn_layer.global_transform.affine_inverse() * token.global_transform * Transform2D(0.0, Vector2.ONE * factor, 0.0, Vector2(0, -region.size.y * factor * 0.5))
	ghost.modulate = Color(color.r, color.g, color.b, color.a * 0.32)
	ghost.visible = true
	_mark_oneshot(ghost, 0.24)
	var fade: Tween = ghost.create_tween()
	ghost.set_meta(FxPool.TWEEN_META, fade)
	fade.tween_property(ghost, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fade.tween_callback(_fx_pool.give_back.bind(ghost))


## 모서리 프로필의 즉각 반응: 좋은 일이면 경쾌하게 점프 + 축하 파편 + 칭찬 배지, 나쁜 일이면 붉게 점멸 + 좌우로 격하게 흔들림 + 억울 배지.
func _profile_react(player_id: int, good: bool, text: String = "") -> void:
	if not _fx_on() or not _player_ids.has(player_id) or not _profiles.has(player_id):
		return
	Sfx.play(&"good" if good else &"bad")
	var panel: Control = _profiles[player_id]["panel"]
	if not panel.is_visible_in_tree():
		return  # 내 프로필은 숨겼다: 숨은 자리(우측 하단)에 빨간 깜빡임·조각 효과가 떠다니지 않게 소리만 낸다
	var rect: Rect2 = panel.get_global_transform() * Rect2(Vector2.ZERO, panel.size)
	if panel.has_meta("react_tween"):
		var previous: Tween = panel.get_meta("react_tween")
		if previous != null and previous.is_valid():
			previous.kill()
		panel.position = panel.get_meta("react_base", panel.position)
	var base: Vector2 = panel.position
	panel.set_meta("react_base", base)
	var tween: Tween = create_tween()
	if good:
		tween.tween_property(panel, "position:y", base.y - 22.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(panel, "position:y", base.y, 0.34).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_burst_shards(rect.position + rect.size * Vector2(0.2, 0.4), Color("ffd43b"), 14)
		_burst_shards(rect.position + rect.size * Vector2(0.8, 0.4), Color("69db7c"), 10)
	else:
		for step: int in 6:
			tween.tween_property(panel, "position:x", base.x + (10.0 if step % 2 == 0 else -10.0) * (1.0 - step / 7.0), 0.045)
		tween.tween_property(panel, "position:x", base.x, 0.05)
		var flash := Panel.new()
		flash.position = rect.position
		flash.size = rect.size
		flash.z_index = 36
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.add_theme_stylebox_override("panel", _style(Color(1.0, 0.1, 0.1, 0.45), Color("ff6b6b"), 3, 14, 0, 0))
		add_child(flash)
		var blink: Tween = flash.create_tween()
		for i: int in 3:
			blink.tween_property(flash, "modulate:a", 0.15, 0.09)
			blink.tween_property(flash, "modulate:a", 1.0, 0.09)
		blink.tween_property(flash, "modulate:a", 0.0, 0.2)
		blink.tween_callback(flash.queue_free)
	tween.tween_callback(func() -> void:
		if is_instance_valid(panel):
			panel.position = base
			panel.remove_meta("react_tween"))
	panel.set_meta("react_tween", tween)
	if text != "":
		_floating_badge(rect.position + Vector2(rect.size.x * 0.5, 6.0), text, Color("ffe066") if good else Color("ff8787"), 34)


## 문장 대신 큰 숫자(+3 등)와 충격 링·파편으로 효과를 알린다.
func _number_pop(at: Vector2, text: String, color: Color) -> Tween:
	_impact_ring(at, color, 40.0)
	_burst_shards(at, color, 10)
	return _floating_badge(at, text, color, 40)


## 카드 뒷면 한 장이 보드에서 그 플레이어 프로필의 손패 칩으로 날아간다. 손패가 가득이면 튕겨 나가며 부서진다.
func _fly_card_to_profile(from: Vector2, player_id: int, rejected: bool) -> Tween:
	if not _fx_on() or not _profiles.has(player_id):
		return null
	var card := Panel.new()
	card.size = Vector2(26, 36)
	card.pivot_offset = card.size / 2.0
	card.position = from - card.size / 2.0
	card.z_index = 60
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", _style(Color("ffd43b") if not rejected else Color("868e96"), Color("fff3bf"), 2, 4, 6, 0))
	card.scale = Vector2(0.3, 0.3)
	card.set_meta("hand_card_fx", "rejected" if rejected else "drawn")
	add_child(card)
	_mark_oneshot(card, 0.8)
	var tween: Tween = card.create_tween()
	tween.tween_property(card, "scale", Vector2(1.2, 1.2), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if rejected:
		tween.tween_property(card, "rotation", 0.7, 0.3)
		tween.parallel().tween_property(card, "position:y", card.position.y + 30.0, 0.3)
		tween.parallel().tween_property(card, "modulate:a", 0.0, 0.3)
		tween.tween_callback(func() -> void: _burst_shards(from + Vector2(0, 30), Color("adb5bd"), 8))
	else:
		var pips: Control = _profiles[player_id]["hand_pips"]
		var target: Vector2 = get_global_transform().affine_inverse() * pips.get_global_rect().get_center()
		tween.tween_property(card, "position", target - card.size / 2.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(card, "scale", Vector2(0.5, 0.5), 0.45)
		tween.tween_callback(func() -> void: _burst_shards(target, Color("ffd43b"), 8))
	tween.tween_callback(card.queue_free)
	return tween


## 일회성 연출 노드(파편·충격 링·플로팅 글자·잔상)를 등록한다: 보통은 자기 트윈·타이머가 지우지만,
## 트윈이 도중에 끊기면(연출 취소·판 초기화) 남을 수 있어 턴·라운드 경계에서 sweep_oneshot_fx()가 수명이 지난 것을 치운다.
func _mark_oneshot(node: Node, lifetime: float) -> void:
	node.add_to_group(ONESHOT_FX_GROUP)
	# 게임 배속이 느리면 트윈도 그만큼 늦게 끝난다: 실제 시간 수명은 배속으로 나눈다
	var real_seconds: float = (lifetime + ONESHOT_GRACE_SECONDS) / maxf(Engine.time_scale, 0.1)
	node.set_meta(&"fx_expire_msec", Time.get_ticks_msec() + int(real_seconds * 1000.0))


## 수명이 지난 일회성 연출 노드를 지운다 (force면 모두). 지운 개수를 돌려준다.
func sweep_oneshot_fx(force: bool = false) -> int:
	if not is_inside_tree():
		return 0
	var now: int = Time.get_ticks_msec()
	var swept: int = 0
	for node: Node in get_tree().get_nodes_in_group(ONESHOT_FX_GROUP):
		if node.is_queued_for_deletion() or not is_ancestor_of(node):
			continue
		if force or now >= int(node.get_meta(&"fx_expire_msec", 0)):
			if FxPool.is_pooled(node):
				_fx_pool.give_back(node)  # 풀 노드는 지우지 않고 숨겨 돌려놓는다
			else:
				node.queue_free()
			swept += 1
	return swept


## 방어(방어 카드·보호막·백돌 방어막·기사의 맹세)로 처치를 막았다: 처치·사출 기록이 오르지 않았음을 로그와 말 머리 위에 분명히 적는다.
func _note_defense_success(pawn_ids: Array, show_caption: bool = true) -> void:
	var text: String = "방어 성공! (처치 무효 · 투기장/킬 카운트 미적용)"
	_log_line("[방어 성공] 처치 무효 · 투기장/킬 카운트 미적용", Color("74c0fc"))
	var owner: int = -1
	for pawn_id: Variant in pawn_ids:
		var pawn: PlayerPawn = state.get_pawn(int(pawn_id))
		if pawn != null:
			owner = pawn.owner_id
			break
	_record(owner, "[color=#74c0fc][b]방어 성공![/b] 처치 무효 · 투기장/킬 카운트 미적용[/color]", "", true, false, show_caption)
	if not _fx_on() or not show_caption:
		return
	for pawn_id: Variant in pawn_ids:
		var id: int = int(pawn_id)
		_enqueue_late(func() -> void:
			var view: Node2D = _pawn_views.get(id)
			var pawn: PlayerPawn = state.get_pawn(id)
			if view == null or pawn == null or not pawn.has_left_start or pawn.is_finished:
				return
			_floating_badge(view.position + (_pawn_layer.position if _pawn_layer != null else Vector2.ZERO) + Vector2(0, -46), text, Color("74c0fc"), 22), id)


## 위로 솟아올랐다 사라지는 플로팅 텍스트 배지.
## UX-02: 밴·스킵·이의 있음은 [너프]라 공격이 아니다. 방어 카드를 쥔 상대에게 쓰면 "왜 방어 팝업이 없지?"가 되므로 프로필 위에 이유를 띄운다.
const NERF_CARDS: Array[StringName] = [&"ACT_14", &"ACT_15", &"ACT_06"]


func _note_nerf_target(card_id: StringName, target: int, player: int) -> void:
	if not NERF_CARDS.has(card_id) or target < 1 or target == player or not _profiles.has(target):
		return
	var holds_counter: bool = false
	for held: StringName in state.hands.get(target, []):
		if CardRegistry.get_card(held) is CardCounter:
			holds_counter = true
			break
	if not holds_counter:
		return
	_log_line("[방어 불가] %s: %s" % [_player_name(target), str(UNDEFENDED_TEXT[&"nerf"])], Color("ffa94d"))
	if not _fx_on():
		return
	enqueue_step(func() -> void:
		_show_undefended_tag(-1, &"nerf", _profile_center(target)))


## UX-02: 말(또는 프로필) 위에 [방어 불가 이유] 한 줄 태그. 크림 바탕 + 주황 테두리, 1.8초 뒤 사라진다 (연출을 붙잡지 않는다).
## UX-03: 함정 한 번을 막아 줄 보호(break_shield가 true를 낼 것)가 걸려 있나. 상태를 바꾸지 않고 읽기만 한다.
static func _trap_guarded(state: GameState, pawn: PlayerPawn) -> bool:
	return state.amnesia_active() or SuperStatus.pawn_protected(state, pawn) or pawn.turn_guard or pawn.ward or pawn.sugar_coat \
			or (pawn.shield and pawn.sub_type() == GameEnums.PawnSubType.BADUK_WHITE)


## UX-03: 미리보기 경로가 끊긴 까닭 (말 고르기 배지 끝에 붙는다).
const FORCED_STOP_TEXT: Dictionary = {&"earth": "[정지! 땅 정령]", &"magnet": "[정지! 전기자석파]", &"tack": "[정지! 미니 압정]"}


func _show_undefended_tag(pawn_id: int, reason: StringName, at: Vector2 = Vector2.INF) -> void:
	var view: Node2D = _pawn_views.get(pawn_id)
	if not at.is_finite():
		if view == null:
			return
		at = get_global_transform().affine_inverse() * view.global_position
	var tag := Label.new()
	tag.name = "UndefendedTag"
	tag.text = L10n.t(str(UNDEFENDED_TEXT.get(reason, reason)))
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_theme_font_size_override("font_size", MobileSupport.text_px(15))
	tag.add_theme_color_override("font_color", Color("7a3d00"))
	tag.add_theme_stylebox_override("normal", _style(Color("fff4dc"), Color("ff922b"), 2, 10, 6, 4))
	tag.z_index = 64
	tag.set_meta("reason", reason)
	tag.add_to_group(ONESHOT_FX_GROUP)
	add_child(tag)
	tag.reset_size()
	var view_size: Vector2 = get_viewport_rect().size
	tag.position = Vector2(clampf(at.x - tag.size.x * 0.5, 8.0, view_size.x - tag.size.x - 8.0), clampf(at.y - 70.0 - tag.size.y, 8.0, view_size.y - tag.size.y - 8.0))
	var tween := tag.create_tween()
	tween.tween_property(tag, "position:y", tag.position.y - 10.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.8)
	tween.tween_property(tag, "modulate:a", 0.0, 0.3)
	tween.tween_callback(tag.queue_free)


func _floating_badge(at: Vector2, text: String, color: Color, font_size: int = 24) -> Tween:
	var label: Label = _fx_pool.take(&"badge")
	if label == null:
		label = _fx_pool.adopt(&"badge", _make_label(text, font_size, color))
		label.add_theme_constant_override("outline_size", 8)
		label.add_theme_color_override("font_outline_color", Color("1b1405"))
		label.z_index = 60
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
	else:
		_restyle_label(label, text, font_size, color)
		label.modulate = Color.WHITE
		label.visible = true
		move_child(label, -1)  # 새 배지가 위에 그려지게
	label.reset_size()
	label.position = at - label.get_minimum_size() / 2.0
	label.pivot_offset = label.get_minimum_size() / 2.0
	label.scale = Vector2(0.4, 0.4)
	_mark_oneshot(label, 1.5)
	var tween: Tween = label.create_tween().set_parallel(true)
	label.set_meta(FxPool.TWEEN_META, tween)
	tween.tween_property(label, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 2026-10 여운 패치: 읽을 틈을 늘렸다 (보이는 시간 0.75초 -> 1.2초)
	tween.tween_property(label, "position:y", label.position.y - 56.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(1.2)
	tween.chain().tween_callback(_fx_pool.give_back.bind(label))
	return tween


## 손패 카드를 보드로 던졌다: 카드가 목표 지점으로 날아가 커졌다가 쾅 내리찍히며 파편이 퍼진다.
func _throw_ghost(target: Vector2) -> void:
	if _drag_ghost == null:
		return
	var ghost: PanelContainer = _drag_ghost
	_drag_ghost = null
	if not _fx_on():
		ghost.queue_free()
		return
	Sfx.play(&"card_throw")
	var tween: Tween = create_tween()
	tween.tween_property(ghost, "global_position", target - ghost.size / 2.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(ghost, "scale", Vector2(1.35, 1.35), 0.2)
	tween.tween_property(ghost, "scale", Vector2(0.85, 0.85), 0.07)
	tween.tween_callback(func() -> void:
		_card_impact(target, Color("ffe066")))
	tween.tween_property(ghost, "modulate:a", 0.0, 0.2)
	tween.tween_callback(ghost.queue_free)


## 카드 발동 임팩트: 빛 테두리 링 + 파편 + 짧은 화면 흔들림.
func _card_impact(at: Vector2, color: Color) -> void:
	if not _fx_on():
		return
	Sfx.play(&"card_impact")
	_impact_ring(at, color, 70.0)
	_impact_ring(at, Color.WHITE, 40.0)
	_burst_shards(at, color, 16)
	screen_shake(6.0, 0.2)


## 잡힌 말 자리에 맞는 순간의 충격 링 (말이 날아가기 직전).
func _fx_impact_at_pawn(pawn_id: int, delay: float) -> void:
	if not _fx_on():
		return
	var view: Node2D = _pawn_views.get(pawn_id)
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if view == null or pawn == null:
		return
	var at: Vector2 = view.position
	var color: Color = PLAYER_COLORS[pawn.owner_id]
	get_tree().create_timer(delay * _motion_pace()).timeout.connect(func() -> void: _impact_ring(at, color, 24.0))


## 기물 아래로 퍼지는 붓결 충격파. 가운데를 비워 기물과 숫자를 가리지 않는다.
func _impact_ring(at: Vector2, color: Color, radius: float) -> void:
	if not _fx_on() or not is_inside_tree():
		return
	var ring: Sprite2D = _fx_pool.take(&"ring")
	if ring == null:
		ring = _fx_pool.adopt(&"ring", Sprite2D.new())
		ring.texture = COMMON_SHOCKWAVE
		ring.region_enabled = true
		if _common_ring_region.size.x <= 0:
			_common_ring_region = PawnArt.visible_region(COMMON_SHOCKWAVE.get_image())
		ring.region_rect = _common_ring_region
		ring.region_filter_clip_enabled = true
		ring.z_index = 0
		_pawn_layer.add_child(ring)
	_pawn_layer.move_child(ring, 0)
	ring.position = at
	var diameter_scale: float = 2.0 / ring.region_rect.size.x
	var shape := Vector2(1.0, 0.65)
	ring.scale = shape * (PAWN_RADIUS * 0.6 * diameter_scale)
	ring.modulate = color.lightened(0.4)
	ring.modulate.a = color.a * 0.82
	ring.visible = true
	_mark_oneshot(ring, 0.3 * _motion_pace())
	var tween: Tween = ring.create_tween().set_parallel(true)
	ring.set_meta(FxPool.TWEEN_META, tween)
	tween.tween_property(ring, "scale", shape * (maxf(radius, 1.0) * diameter_scale), 0.3 * _motion_pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.3 * _motion_pace())
	tween.chain().tween_callback(_fx_pool.give_back.bind(ring))


## 맞은 말의 자리에서 화면 밖으로 튕겨 나가는 원형 잔상.
func _fly_away(from: Vector2, direction: Vector2, color: Color) -> void:
	var ghost := FlatPolygon.new()
	ghost.polygon = _circle_points(PAWN_RADIUS * 2.0, 16)
	ghost.color = color
	ghost.position = from
	ghost.z_index = 18
	_pawn_layer.add_child(ghost)
	_mark_oneshot(ghost, 0.6)
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(ghost, "position", from + direction * 900.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "rotation", 12.0, 0.6)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.6)
	tween.chain().tween_callback(ghost.queue_free)


# ---------------------------------------------------------------------------
# 게임 시작 오프닝 (OpeningSequence)
# ---------------------------------------------------------------------------

func _intro_blocks() -> bool:
	return _intro_pending and not instant_roll_for_test


## 게임을 시작하면 증강 선택 전에 4단계 오프닝을 재생한다. 즉시 모드(테스트)에서는 건너뛴다.
func _start_opening() -> void:
	if not is_inside_tree() or state == null:
		return
	if instant_roll_for_test or _opening != null:
		_intro_pending = false
		if state != null:
			_refresh_all()
		return
	_opening = OpeningSequence.new()
	_opening.name = "OpeningSequence"
	add_child(_opening)
	_opening.setup(self)
	_opening.finished.connect(_on_opening_finished)
	_opening.start()
	_prewarm_roll_views.call_deferred()


## 오프닝(약 4초)이 화면을 덮는 동안, 첫 굴림 때 한 번 만들어지는 3D 굴림 연출(주사위·윷 등)을 미리 만들어 둔다.
## 안 하면 첫 굴림 프레임이 통째로 멈칫한다 (측정: 일반 프레임 약 70ms인데 그 한 프레임이 약 320ms, 느린 기기일수록 크다). 보이지 않게 만들고 바로 취소한다.
func _prewarm_roll_views() -> void:
	if _presenter == null or state == null or not _fx_on():
		return
	await get_tree().create_timer(0.6).timeout  # 오프닝 첫 장면이 먼저 자리 잡은 뒤에
	var warmed: Dictionary = {}
	for player_id: int in _player_ids:
		if _opening == null or not is_instance_valid(_presenter):
			break
		var tool: BaseJudgmentTool = state.tools.get(player_id) as BaseJudgmentTool
		if tool == null or warmed.has(tool.tool_id) or not RollPresenter.supports(tool.tool_id):
			continue
		warmed[tool.tool_id] = true
		var was_instant: bool = _presenter.instant
		_presenter.instant = false
		_presenter.play(tool.tool_id, {"steps": 3, "details": {"face": 3}}, 0.5)
		await get_tree().process_frame
		_presenter.cancel()
		_presenter.instant = was_instant
		await get_tree().process_frame


func _on_opening_finished() -> void:
	_opening = null
	_intro_pending = false
	if state == null or manager == null:
		return
	_refresh_all()
	if ai_mode and net == null and _bot != null and _bot.difficulty == BotTemper.LAVA:
		_show_lava_rules()  # UX-08: Lv.6 용암은 규칙이 여럿 바뀐다 → 첫 차례 전에 한 줄로
	if GameSession.match_count() <= 1 and (ai_mode or net != null):
		var opening_state = state
		if _announcer != null and _announcer.active:
			await _announcer.drained
		if state == opening_state and manager != null and not manager.is_game_over:
			_show_first_match_tip()


func _close_opening() -> void:
	if _opening != null and is_instance_valid(_opening):
		_opening.queue_free()
	_opening = null
	_intro_pending = false


## UX-08: Lv.6 용암 판의 바뀐 규칙 한 줄 (MatchRules.for_difficulty(LAVA)와 같은 내용).
const LAVA_RULES_TEXT: String = "Lv.6 용암: 시작 판정 도구 무작위 · 함정 비공개 · 초증강 2배 · 특수 승리 법전 등장"
const LAVA_RULES_SECONDS: float = 4.0


func _show_lava_rules() -> void:
	var old: Node = get_node_or_null("LavaRulesBanner")
	if old != null:
		old.name = "LavaRulesBannerOld"
		old.queue_free()
	var banner := PanelContainer.new()
	banner.name = "LavaRulesBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.z_index = 75
	banner.add_theme_stylebox_override("panel", _style(Color("fbf4df"), Color("e8590c"), 3, 16, 18, 10))
	var label := _make_label(L10n.t(LAVA_RULES_TEXT), MobileSupport.text_px(18), Color("7a2e00"))
	banner.add_child(label)
	banner.add_to_group(ONESHOT_FX_GROUP)
	add_child(banner)
	banner.reset_size()
	var view: Vector2 = get_viewport_rect().size
	banner.position = Vector2(clampf(view.x * 0.5 - banner.size.x * 0.5 + _off_center.x, 8.0, maxf(view.x - banner.size.x - 8.0, 8.0)), 62.0)  # 위쪽 차례 순서 칩 아래
	if not _fx_on():
		return
	banner.modulate.a = 0.0
	var tween: Tween = banner.create_tween()
	tween.tween_property(banner, "modulate:a", 1.0, 0.25)
	tween.tween_interval(LAVA_RULES_SECONDS)
	tween.tween_property(banner, "modulate:a", 0.0, 0.4)
	tween.tween_callback(banner.queue_free)


## 화면 위쪽 가운데에 잠깐 떴다 사라지는 안내 토스트.
func _show_top_toast(text: String) -> void:
	var toast := PanelContainer.new()
	toast.add_theme_stylebox_override("panel", _style(Color("101626"), Color("ffe066"), 3, 16, 18, 12))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.z_index = 75
	var label := _make_label(text, 22, Color("fff3bf"))
	toast.add_child(label)
	add_child(toast)
	toast.reset_size()
	toast.position = Vector2(683.0 - toast.size.x / 2.0 + _off_center.x, 26.0)
	toast.modulate.a = 0.0
	var tween: Tween = toast.create_tween()
	tween.tween_property(toast, "modulate:a", 1.0, 0.25)
	tween.tween_interval(1.6)
	tween.tween_property(toast, "modulate:a", 0.0, 0.4)
	tween.tween_callback(toast.queue_free)


# ---------------------------------------------------------------------------
# 뱅! 저격: 상대 프로필을 눌러 고른다
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# ACT_09 일기토 데스매치 (중앙 오픈 스테이지: 7종 미니게임 결투장)
# ---------------------------------------------------------------------------

## 이 자리를 이 화면에서 직접 조작하는가 (AI 대전·온라인은 내 자리만, 핫시트는 모두).
func _duel_local(player_id: int) -> bool:
	return not ai_mode or player_id == local_player_id


## 카드를 놓은 위치가 어느 상대를 가리키는가: 상대 프로필 위, 또는 보드 위에 나와 있는 상대 말 위. 없으면 -1.
func _duel_target_at(pointer: Vector2, player_id: int) -> int:
	for other: int in _player_ids:
		if other == player_id or not _profiles.has(other):
			continue
		var panel: Control = _profiles[other]["panel"]
		if (panel.get_global_transform() * Rect2(Vector2.ZERO, panel.size)).has_point(pointer):
			return other
	var best: int = -1
	var best_distance: float = 28.0
	for pawn: PlayerPawn in state.pawns:
		if pawn.owner_id == player_id or pawn.carrier != null or not pawn.has_left_start or pawn.is_finished:
			continue
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view == null or not view.visible:
			continue
		var distance: float = (view.position + _pawn_layer.position).distance_to(pointer)
		if distance < best_distance:
			best_distance = distance
			best = pawn.owner_id
	return best


func _on_duel_event(kind: StringName, data: Dictionary) -> void:
	match kind:
		&"duel_started":
			_log_line("[결투] %s가 %s에게 일기토 데스매치를 신청했습니다!" % [_player_name(int(data["challenger"])), _player_name(int(data["defender"]))], Color("ffd43b"))
			if _fx_on():
				_open_duel_arena(int(data["challenger"]), int(data["defender"]), int(data["game"]), data["setup"])
		&"duel_revealed":
			var duel_text: String = "[결투] %s vs %s : [%s] %s → %s" % [_player_name(int(data["challenger"])), _player_name(int(data["defender"])), DuelRules.game_name(int(data["game"])), str(data["detail"]), "무승부, 재대결!" if int(data["winner"]) == -1 else "%s 승리!" % _player_name(int(data["winner"]))]
			# 로그도 결투장이 승패를 다 보여 준 뒤에 남긴다: 결투장에 공개를 먼저 넘긴 다음 연출 큐에 세운다
			_push_duel_event(kind, data)
			enqueue_step(func() -> void: _log_line(duel_text, Color("ffd43b")))
			return
		&"duel_resolved":
			_push_duel_event(kind, data)  # 사출 연출이 공개를 기다리도록 결투장이 먼저 받는다
			_on_duel_resolved(data)
			return
	_push_duel_event(kind, data)


func _push_duel_event(kind: StringName, data: Dictionary) -> void:
	if _duel_arena != null and is_instance_valid(_duel_arena):
		_duel_arena.push_event(kind, data)
	elif not _fx_on():
		_duel_auto_drive.call_deferred()


func _open_duel_arena(challenger: int, defender: int, game: int, game_setup: Dictionary) -> void:
	if _duel_arena != null and is_instance_valid(_duel_arena):
		_duel_arena.queue_free()
	var seats: Array[int] = []
	for seat: int in [challenger, defender]:
		if _duel_local(seat):
			seats.append(seat)
	_duel_arena = DuelArena.new()
	_duel_arena.setup(self, challenger, defender, seats, game, game_setup)
	_duel_arena.game_selected.connect(func(game_id: int) -> void:
		_log_line("[결투 종목] %s" % DuelRules.game_name(game_id), Color("ffd43b")))
	_duel_arena.value_chosen.connect(func(player_id: int, value: int) -> void: _act(&"duel_pick", {"player_id": player_id, "value": value}))
	_duel_arena.closed.connect(func() -> void:
		_duel_arena = null
		_refresh_all())
	add_child(_duel_arena)
	# 카드 발동 알림이 끝난 뒤 열린다 (그 전에 온 이벤트는 결투장 큐에 쌓인다).
	var arena_ref: WeakRef = weakref(_duel_arena)  # 결투장 노드를 직접 잡지 않는다 (먼저 닫혀 지워지면 람다가 지워진 노드를 받는다)
	_fx_when_announced(func() -> void:
		var arena: DuelArena = arena_ref.get_ref() as DuelArena
		if arena != null and not arena.is_queued_for_deletion():  # 알림이 끝나기 전에 결투장이 닫혔으면(되감기·강제 종료) 열지 않는다
			arena.open())
	if not _fx_holding():
		_duel_arena.open()


## 결투 결과: 진 사람의 말이 출발선으로 장외 사출되고(처치 컷신은 pawn_sent_to_start가 띄운다) 이긴 사람의 말이 +3칸 전진한다.
func _on_duel_resolved(data: Dictionary) -> void:
	var pawn_id: int = int(data["pawn_id"])
	if pawn_id == -1:
		return
	var winner: int = int(data["winner"])
	var loser: int = int(data["loser"])
	var resolved_text: String = "[결투] %s이(가) %s의 선두 %s(%d번)을(를) 출발선으로 사출시켰습니다!%s" % [_player_name(winner), _player_name(loser), _pawn_name(pawn_id), int(data["from"]), "  승자의 %s +%d칸 전진 (%d번 → %d번)" % [_pawn_name(int(data["boost_pawn_id"])), int(data.get("advance", DuelRules.winner_advance())), int(data["boost_from"]), int(data["boost_to"])] if int(data["boost_pawn_id"]) != -1 else ""]
	if not _fx_on():
		_log_line(resolved_text, Color("ff6b6b"))
		return
	enqueue_step(func() -> void: _log_line(resolved_text, Color("ff6b6b")))
	# 피격 연출은 연출 큐로 보낸다: 결투장이 승패를 다 보여 준 뒤에 재생된다 (_fx_holding이 결투장 공개를 기다린다).
	enqueue_step(func() -> void:
		Sfx.play(&"shot")
		var view: Node2D = _pawn_views.get(pawn_id)
		if view == null or not is_instance_valid(view):
			return
		var hit_pos: Vector2 = view.position
		_fx_until_msec = maxi(_fx_until_msec, _msec_from_now(1100.0 * _motion_pace()))
		await get_tree().create_timer(0.3 * _motion_pace()).timeout
		screen_shake(9.0, 0.25)
		_impact_ring(hit_pos, Color("ff6b6b"), 54.0)
		_impact_ring(hit_pos, Color.WHITE, 30.0)
		_burst_shards(hit_pos, Color("ff8787"), 12), pawn_id)  # 피격·환호 반응은 사출이 끝난 뒤 (_play_capture_eject)


## 즉시 모드(테스트·ui_smoke): 결투장 없이 내 자리의 값을 바로 낸다 (봇과 같은 규칙으로 무작위).
func _duel_auto_drive() -> void:
	if manager == null or not manager.duel_pending():
		return
	var duel: Dictionary = manager.pending_duel()
	var game: int = int(duel["game"])
	var rng := RandomNumberGenerator.new()
	if game == DuelRules.Game.BARREL:
		var seat: int = int(duel["turn"])
		if _duel_local(seat):
			_act(&"duel_pick", {"player_id": seat, "value": DuelRules.bot_input(game, duel["setup"], seat == int(duel["challenger"]), rng, duel["opened"])})
		return
	for seat: int in [int(duel["challenger"]), int(duel["defender"])]:
		if _duel_local(seat) and not (duel["picks"] as Dictionary).has(seat):
			_act(&"duel_pick", {"player_id": seat, "value": DuelRules.bot_input(game, duel["setup"], seat == int(duel["challenger"]), rng)})
			break


func _begin_snipe_pick(player_id: int, card_id: StringName) -> void:
	var card: BaseCard = CardRegistry.get_card(card_id)
	if not _card_usable_now(player_id, card):
		_log_line("지금은 [%s]를 쓸 수 없습니다 (내 턴 시작 구간에서만)." % card.display_name, Color("868e96"))
		return
	var targets: Array[int] = BangCommand.target_players(state, player_id)
	if targets.is_empty():
		_log_line("[%s] 보드 위에 나와 있는 상대 말이 없습니다." % card.display_name, Color("868e96"))
		return
	_close_tool_for_pick()
	_tile_pick_active = true
	_tile_pick_player = player_id
	_tile_pick_card = card_id
	_snipe_pick = true
	_pick_banner.text = "[BANG!] 쏠 상대의 프로필을 눌러 주세요"
	_pick_banner.visible = true
	_pick_cancel.visible = true
	for victim: int in targets:
		_snipe_marks[victim] = _make_snipe_mark(victim)
	_refresh_controls()


## 프로필 위에 겹치는 금색 표식 (은은하게 깜빡이고, 커서를 올리면 밝아진다).
func _make_snipe_mark(victim: int) -> Control:
	var panel: Control = _profiles[victim]["panel"]
	var rect: Rect2 = panel.get_global_transform() * Rect2(Vector2.ZERO, panel.size)
	var mark := Panel.new()
	mark.position = rect.position
	mark.size = rect.size
	mark.z_index = 35
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_theme_stylebox_override("panel", _style(Color(1.0, 0.83, 0.2, 0.16), Color("ffd43b"), 4, 14, 24, 0))
	var front: PlayerPawn = state.front_pawn_of(victim)
	var label := _make_label("저격!", 18, Color("fff3bf"))
	label.position = Vector2(0, rect.size.y - 26)
	label.size = Vector2(rect.size.x, 22)
	label.tooltip_text = "선두 말 %d번 타일" % front.current_tile_idx
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 5)
	label.add_theme_color_override("font_outline_color", Color("3b2a00"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_child(label)
	add_child(mark)
	var pulse: Tween = mark.create_tween().set_loops()
	pulse.tween_property(mark, "modulate:a", 0.55, 0.5)
	pulse.tween_property(mark, "modulate:a", 1.0, 0.5)
	return mark


func _end_snipe_marks() -> void:
	_snipe_pick = false
	for mark: Control in _snipe_marks.values():
		if is_instance_valid(mark):
			mark.queue_free()
	_snipe_marks.clear()


func _snipe_target_at(pointer: Vector2) -> int:
	for victim: int in _snipe_marks.keys():
		var mark: Control = _snipe_marks[victim]
		if is_instance_valid(mark) and Rect2(mark.position, mark.size).has_point(pointer):
			return victim
	return -1


## 저격 모드의 입력: 표식이 붙은 프로필을 누르면 그 상대를 쏜다. 다른 곳을 누르거나 오른쪽 버튼이면 취소한다.
func _handle_snipe_input(event: InputEvent) -> bool:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		var hovered: int = _snipe_target_at(motion.position)
		for victim: int in _snipe_marks.keys():
			(_snipe_marks[victim] as Control).scale = Vector2.ONE * (1.04 if victim == hovered else 1.0)
		return false
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return false
	if click.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_tile_pick()
		return true
	if click.button_index != MOUSE_BUTTON_LEFT:
		return false
	var victim: int = _snipe_target_at(click.position)
	if victim == -1:
		return false  # 취소 버튼 등 다른 UI는 그대로 누를 수 있다
	_complete_snipe(victim)
	return true


func _complete_snipe(victim: int) -> void:
	var player_id: int = _tile_pick_player
	var card_id: StringName = _tile_pick_card
	_cancel_tile_pick()
	_play_card_with(victim, player_id, card_id, "target_player")


# ---------------------------------------------------------------------------
# 타일 선택 모드 (TRP/SUM 카드)
# ---------------------------------------------------------------------------

func _begin_tile_pick(player_id: int, card_id: StringName) -> void:
	var card: BaseCard = CardRegistry.get_card(card_id)
	if not _card_usable_now(player_id, card):
		_log_line("지금은 [%s]를 쓸 수 없습니다 (내 턴 시작 구간에서만)." % card.display_name, Color("868e96"))
		return
	_close_tool_for_pick()
	_tile_pick_active = true
	_tile_pick_player = player_id
	_tile_pick_card = card_id
	var valid_count: int = 0
	for index: int in BoardSpec.tile_count:
		var valid: bool = card.is_legal(state, player_id, {"tile": index})
		(_pick_marks[index] as BoardSkin.Ring).visible = valid
		if valid:
			valid_count += 1
	if valid_count == 0:
		var no_tile: String = "[%s]를 놓을 수 있는 타일이 없습니다." % card.display_name
		_log_line(no_tile, Color("868e96"))
		_show_center_banner(no_tile, Color("ff8787"))  # 로그만 남기면 눌러도 아무 일도 없는 것처럼 보인다
		_cancel_tile_pick()
		return
	var purpose: String = "함정을 설치할" if card.category == GameEnums.CardCategory.TRAP else ("순간이동할" if card_id == &"ACT_13" else ("소집할" if card_id == &"ACT_34" else "소환할"))
	var exclusion: String = pick_exclusion_text(card)
	var lava_banner: Node = get_node_or_null("LavaRulesBanner")
	if lava_banner != null:
		lava_banner.queue_free()  # 같은 자리(위쪽 가운데)의 시작 규칙 배너는 고르기 안내에 자리를 내준다
	_pick_banner.text = L10n.tf("[%s] P%d - %s 타일을 고르세요 (초록 테두리)", [card.display_name, player_id, L10n.t(purpose)]) + ("\n" + L10n.t(exclusion) if exclusion != "" else "")
	_pick_banner.reset_size()
	_pick_banner.visible = true
	_pick_cancel.visible = true
	_refresh_controls()


## UX-06: 타일 고르기 안내 바 둘째 줄 - 초록 테두리가 없는 칸이 왜 빠졌는지 (BaseCard.is_legal·CardTrap.can_play와 같은 조건).
static func pick_exclusion_text(card: BaseCard) -> String:
	if card == null or card.category != GameEnums.CardCategory.TRAP:
		return ""
	if card.corner_only:
		return "코너 칸에만 놓을 수 있어요 (이미 함정이 있는 칸 제외)"
	return "제외: 결승선 · 빵집 · 옷장 · 부스터 발판 · 코너 · 이미 함정이 있는 칸"


func _on_pick_cancel_pressed() -> void:
	_cancel_aim()
	_cancel_tile_pick()


## 2026-11 제보: BANG! 대상(프로필 표식)·타일 고르기 중에 차례가 넘어가면(시간 초과·온라인 진행) 표식과 안내 띠가 그대로 남았다.
## 고르던 사람의 차례가 아니거나 그 카드를 지금 단계에서 낼 수 없게 되면 고르기를 닫는다.
func _drop_stale_target_pick() -> void:
	if not _tile_pick_active and not _snipe_pick:
		return
	var stale: bool = manager.is_game_over or manager.current_player_id() != _tile_pick_player
	if not stale and _tile_pick_card != &"":
		var card: BaseCard = CardRegistry.get_card(_tile_pick_card)
		stale = card != null and not card.is_playable_in(manager.current_state)
	if stale:
		_cancel_tile_pick()


func _cancel_tile_pick() -> void:
	if not _tile_pick_active and _pick_banner != null and not _pick_banner.visible:
		return
	_tile_pick_active = false
	_tile_pick_card = &""
	_tile_pick_skill_pawn = -1
	_end_snipe_marks()
	if _pick_banner != null:
		_pick_banner.visible = false
	if _pick_cancel != null:
		_pick_cancel.visible = false
	for mark: BoardSkin.Ring in _pick_marks.values():
		mark.visible = false
	if manager != null and manager.state != null:
		_refresh_controls()


func _on_tile_gui_input(event: InputEvent, index: int) -> void:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event == null or not mouse_event.pressed or not _tile_pick_active or _snipe_pick:
		return
	if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		_cancel_tile_pick()
	elif mouse_event.button_index == MOUSE_BUTTON_LEFT:
		_complete_tile_pick(index)


## 고른 타일로 카드를 사용한다. 그 타일에 쓸 수 없으면 선택 모드를 유지한다.
func _complete_tile_pick(tile: int) -> void:
	if not _tile_pick_active:
		return
	if _tile_pick_skill_pawn != -1:
		var plane: PlayerPawn = state.get_pawn(_tile_pick_skill_pawn)
		if plane == null or not PawnSkills.plane_targets(plane).has(tile):
			_log_line("%d번 타일로는 날아갈 수 없습니다. 빵집이나 코너를 고르세요." % tile, Color("ff8787"))
			return
		var plane_id: int = plane.entity_id
		_cancel_tile_pick()
		_act(&"use_skill", {"pawn_id": plane_id, "tile": tile})
		return
	var card: BaseCard = CardRegistry.get_card(_tile_pick_card)
	if not card.is_legal(state, _tile_pick_player, {"tile": tile}):
		_log_line("%d번 타일에는 [%s]를 쓸 수 없습니다. 다른 타일을 고르세요." % [tile, card.display_name], Color("ff8787"))
		return
	var player_id: int = _tile_pick_player
	var card_id: StringName = _tile_pick_card
	_cancel_tile_pick()
	_card_impact(_tile_center(tile), Color("ffe066"))
	_tile_glow(tile)
	_act(&"play_card", {"player_id": player_id, "card_id": card_id, "tile": tile})


# ---------------------------------------------------------------------------
# 오버레이: 선택창 / 증강 드래프트 / 결과창
# ---------------------------------------------------------------------------

## 밝은 본체와 녹색 테두리의 공통 이미지 패널.
func _panel_style() -> StyleBoxTexture:
	return UiSkin.panel("panel", 20.0)


func _new_overlay(alpha: float = 0.7) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	return overlay


## Player/pawn/card choices share a centered square modal; direct tile picking stays on the board.
## 1.4 direct toys: retain the same viewport from input through result.
func _v140_control_key() -> String:
	if manager == null or state == null or manager.is_game_over:
		return ""
	if manager.current_state not in [TurnManager.State.PHASE_TURN_BEGIN, TurnManager.State.PHASE_ROLL_WAIT]:
		return ""
	var player: int = manager.current_player_id()
	return "%d:%d:%s" % [state.round_number, player, state.tools[player].tool_id]


func _open_v140_control(tool: BaseJudgmentTool, on_board: bool = true) -> void:
	if _choice_overlay != null: return
	var modal := V140DirectControl.new()
	modal.name = "TargetChoiceOverlay"
	modal.on_board = on_board  # 꺼낸 도구는 판 한가운데에 놓인다
	modal.board_center = _board_center()
	modal.stop_rect = Rect2(STOP_SPOT.position + _off_center, STOP_SPOT.size)
	modal.turn_key = _v140_control_key()
	modal.setup(tool.tool_id, tool.pressed if tool is ToolCrocRoulette else [], tool.accumulated if tool is ToolCrocRoulette else 0, {"shakes": tool.shakes} if tool is ToolSodaShake else {})
	modal.canceled.connect(func() -> void:
		_close_choice()
		_refresh_controls())  # 넣어 두면 보드의 [바로 따기]·[멈추기]가 돌아온다
	modal.action_requested.connect(func(action: StringName, params: Dictionary) -> void:
		if _choice_overlay != modal or modal.turn_key != _v140_control_key() or _ui_busy():
			_close_choice()
			return
		if manager.current_state == TurnManager.State.PHASE_TURN_BEGIN: _act(&"proceed")
		_act(action, params))
	_choice_overlay = modal
	add_child(modal)
	_priority_modal(modal)
	_refresh_tool_stage()
	_refresh_controls()


func _sync_v140_control() -> void:
	if not _choice_overlay is V140DirectControl: return
	var modal := _choice_overlay as V140DirectControl
	if not modal.revealing and modal.turn_key != _v140_control_key(): _close_choice()


func _play_v140_control(data: Dictionary) -> void:
	var modal := _choice_overlay as V140DirectControl
	var generation: int = _fx_generation
	_fx_serial += 1
	var serial: int = _fx_serial
	_fx_busy = true
	modal.start_result(data["result"], _pace())
	_refresh_controls()
	while is_instance_valid(modal) and not modal.result_done and generation == _fx_generation and serial == _fx_serial:
		await get_tree().process_frame
	if generation != _fx_generation or serial != _fx_serial: return
	_fx_busy = false
	data["_v140_direct"] = true
	_reveal_roll(data)
	if is_instance_valid(modal) and modal == _choice_overlay:
		if bool(data["result"].get("can_continue", false)) and modal.turn_key == _v140_control_key():
			modal.resume_choice()
		else: _close_choice()
	_refresh_all()


func _show_choice(title: String, options: Array[Dictionary], on_pick: Callable, columns: int = 1) -> void:
	_close_choice()
	var modal := (preload("res://scenes/target_choice_modal.gd")).new()
	modal.name = "TargetChoiceOverlay"
	modal.board = self
	modal.heading = title
	modal.options = options
	modal.columns_hint = columns
	modal.selected.connect(_on_choice_picked.bind(on_pick))
	modal.canceled.connect(_close_choice)
	_choice_overlay = modal
	add_child(modal)
	_priority_modal(modal)
	_refresh_tool_stage()


func _choice_portrait(player_id: int) -> Texture2D:
	var avatar: StringName = _avatar_for(player_id)
	return TextureCache.fetch(AvatarSlot.icon_path(avatar)) if AvatarSlot.has_icon(avatar) else null

func _on_choice_picked(value: Variant, on_pick: Callable) -> void:
	if _choice_overlay == null:
		return
	_close_choice()
	on_pick.call(value)


func _close_choice() -> void:
	_pawn_choice_cards = []
	if _choice_overlay != null:
		_choice_overlay.queue_free()
		_choice_overlay = null


func _refresh_overlays() -> void:
	_refresh_draft_overlay()
	_refresh_stack_overlay()
	if manager.is_game_over and _result_overlay == null and not _result_hold:
		_show_result_overlay()


## 드래프트 중이면 아직 고르지 않은 첫 플레이어(P1 -> P4 순서)의 3지선다를 화면 중앙에 띄운다.
func _refresh_draft_overlay() -> void:
	if _intro_blocks():
		_close_draft_overlay()
		return
	if _fx_on() and manager.current_state == TurnManager.State.PHASE_ROUND_START and not manager.is_game_over:
		# 여운 박자는 여기서 움직임으로 치지 않는다 (아래에서 따로 기다린다). 박자까지 움직임으로 치면, 박자 중에 화면을 한 번 더 갱신할 때마다
		# "움직임 대기"가 다시 걸려 박자가 끝나자마자 새 박자를 또 걸고, 증강 창이 영영 안 뜨는 일이 있었다 (느린 기기·웹에서 드래프트 멈춤).
		if _fx_motion_pending(false):
			_draft_wait_motion = true
			_motion_retry = true
			_close_draft_overlay()
			return
		if _draft_wait_motion:
			_draft_wait_motion = false
			_start_beat(DRAFT_OPEN_BEAT / maxf(_pace(), 0.01))
		if Time.get_ticks_msec() < _beat_until_msec:
			_close_draft_overlay()
			return
	var pending: Array[int] = []
	if manager.current_state == TurnManager.State.PHASE_ROUND_START and not manager.is_game_over:
		for candidate: int in manager.draft_pending_players():
			# AI 모드에서는 P1이 고른 뒤 봇들이 BotController로 자동 선택하므로 오버레이에는 사람만 나온다.
			if not (ai_mode and candidate != local_player_id):
				pending.append(candidate)
	if pending.is_empty():
		_close_draft_overlay()
		if _draft_stamp_serial >= 0 and _announcer != null:
			_draft_stamp_serial = -1
			_announcer.cancel_if_only("증강 선택!")  # 선택이 알림 중에 이미 끝났다 (자동 선택 등): 알림 때문에 굴리기가 늦어지지 않게
		return
	# 라운드 안내 -> 증강 선택 창 -> (선택이 끝나면) 일괄 공개 순서: 라운드 카드가 먼저 뜨고 끝난 뒤에 증강 창이 올라온다.
	if _fx_on() and _announcer != null:
		if _draft_banner_round != state.round_number:
			_draft_banner_round = state.round_number
			_draft_entrance = true
		if _announcer.active and _draft_overlay == null:
			return
		# 선택지가 바로 튀어나오지 않게: 먼저 [증강 선택!] 도장 알림을 띄우고, 그 알림이 끝난 뒤(drained -> 다시 이 함수)에 선택지를 올린다.
		if pacing_enabled and _draft_overlay == null and _draft_stamp_round != state.round_number:
			_draft_stamp_round = state.round_number
			Sfx.play(&"augment_show")
			_draft_stamp_serial = _announce_now("증강", "증강 선택!", "", COLOR_GOLD, null, DRAFT_STAMP_SECONDS, true, {"key": "draft_open"})
			if _announcer.active:
				return
	var player_id: int = pending[0]
	if _auto_draft_enabled and not ai_mode and player_id != _player_ids[0]:
		manager.auto_pick_draft(player_id)
		_log_line("P%d 증강 자동 선택 완료" % player_id, Color("868e96"))
		_refresh_all()
		return
	if _draft_overlay != null and _draft_player == player_id and _draft_signature_value == _draft_signature(player_id):
		return
	_build_draft_overlay(player_id, pending.size())


func _draft_signature(player_id: int) -> String:
	var parts: Array[String] = [str(player_id)]
	for offer: StringName in manager.draft_offers_for(player_id):
		parts.append(str(offer))
	for index: int in GameEnums.DRAFT_OFFER_COUNT:
		parts.append("r" if manager.draft_reroll_used(player_id, index) else "-")
	return "|".join(parts)


## 증강 카드 하나의 표시 정보: 엠블럼 글자·테두리 색·제목·설명.
func _augment_card_info(definition: AugmentDef, player_id: int) -> Dictionary:
	return augment_card_info(definition, state, player_id)


## 판 밖(규칙 도감)에서도 쓰는 증강 카드 정보. game_state가 null이어도 된다.
static func augment_card_info(definition: AugmentDef, game_state: GameState, player_id: int) -> Dictionary:
	var glyph: String = "?"
	var color: Color = definition.display_color()
	var title: String = definition.display_name
	match definition.category:
		GameEnums.AugmentCategory.PAWN_EVOLUTION:
			var kind: GameEnums.PawnKind = definition.payload
			var unit_no: int = definition.units[0]
			glyph = PawnCatalog.unit_letter(kind, unit_no)
			title = "[기물 진화] %s: %s" % [PawnCatalog.display_set_name(kind), PawnCatalog.unit_label(kind, unit_no).split(":")[-1]]
		GameEnums.AugmentCategory.TOOL_SWAP:
			var tool: BaseJudgmentTool = ToolRegistry.create(definition.payload)
			glyph = str((TOOL_CARDS.get(tool.tool_id, ["?"]) as Array)[0])
			title = "[판정 도구] %s" % tool.display_name
		GameEnums.AugmentCategory.LAW_ENACT:
			var law: LawResource = LawRegistry.create(definition.payload)
			glyph = "법"
			title = "[교칙 제정] %s" % law.law_name
		GameEnums.AugmentCategory.SUPER_GAMBLE:
			glyph = "초"
			title = definition.display_name
		GameEnums.AugmentCategory.UTILITY:
			glyph = "보"
			title = definition.display_name
		_:
			glyph = "J"
			title = "[카드 패키지] 생떼 카드 %d장" % definition.card_count()
	# 텍스트 다이어트: 카드마다 되풀이되는 공통 문구(이미 가진 기물·법전 졸업 안내)는 본문에서 빼고 드래프트 아래 공통 안내 바에 한 번만 둔다
	var lines: PackedStringArray = []
	for line: String in definition.describe(game_state, player_id).split("\n"):
		if not line.begins_with("※") and not AugmentDef.is_common_note(line):
			lines.append(line.trim_prefix("◆ "))  # ◆ 머리표는 쓰지 않는다 (번역 사전에 머리표를 뗀 짝이 있다)
	# 판정 도구: 핵심 한 줄 + [최소 N칸 ~ 최대 M칸] 요약을 먼저 크게, 긴 족보표는 구분선 아래 작은 보조 정보로
	var summary: String = ""
	var detail: String = ""
	if definition.category == GameEnums.AugmentCategory.TOOL_SWAP:
		# 공통 문구([내 판정 도구 즉시 교체])를 뺀 나머지 중 표의 desc 줄은 핵심, spec(족보표) 줄은 보조
		var core_lines: PackedStringArray = []
		for line: String in definition.desc.replace("{p1}", definition.param_1).replace("{p2}", definition.param_2).split("\n"):
			if not AugmentDef.is_common_note(line) and line.strip_edges() != "":
				core_lines.append(line.trim_prefix("◆ "))
		var detail_lines: PackedStringArray = []
		for line: String in lines:
			if not core_lines.has(line):
				detail_lines.append(line)
		lines = core_lines
		detail = "\n".join(detail_lines)
		var span: Array[int] = AugmentDef.tool_step_range(definition.payload)
		if span.size() == 2:
			summary = "최소 %d칸 ~ 최대 %d칸" % [span[0], span[1]]
	# 기물 진화: 판정 도구처럼 구분선 위에 패시브(둘이면 줄 나눔), 아래에 필살기. [패시브]·[필살기] 머리말은 쓰지 않는다.
	var skill_text: String = ""
	var skill_only: bool = false
	if definition.category == GameEnums.AugmentCategory.PAWN_EVOLUTION:
		var evo_kind: GameEnums.PawnKind = definition.payload
		var evo_unit: int = definition.units[0]
		var passive: String = PawnCatalog.passive_lines(evo_kind, evo_unit)
		lines = PackedStringArray([passive]) if passive != "" else PackedStringArray()
		skill_text = PawnCatalog.skill_line(PawnCatalog.skill_of(PawnCatalog.sub_type_of(evo_kind, evo_unit)))
		if lines.is_empty() and skill_text != "":
			skill_only = true
			lines = PackedStringArray([skill_text])  # 패시브가 없으면 필살기만 (구분선 없이)
			skill_text = ""
	if definition.title != "":
		title = definition.title  # augments_table.csv의 title
	title = AugmentDef.strip_title_tag(title)  # 제목 앞 [기물 진화]·[판정 도구]·[특수 승리] 같은 계열 머리표는 뗀다
	var tag_text: String = definition.display_category()
	return {"chips": augment_chips(definition), "synergy": augment_synergy(definition, game_state, player_id), "glyph": glyph, "color": color, "title": title, "desc": "\n".join(lines), "summary": summary, "detail": detail, "skill": skill_text, "category": tag_text, "art": AugmentArt.load_first(AugmentArt.candidates(definition)), "super": definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE, "tier": definition.tier,
		"display_group": definition.display_group(),
		"skill_only": skill_only,
		"self_risk": definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE and SuperAugments.SELF_RISK.has(StringName(str(definition.payload)))}


## UX-12 (HANDOFF-096): 카드 이름 아래 분류 칩 (최대 2개). 보급 중 어느 칩에도 들지 않는 것은 원래 분류 이름을 쓴다.
const EVERYONE_AUGMENTS: Array[StringName] = [UtilityAugments.SHORTEN_GOAL, UtilityAugments.REROLL_ALL_AUG,
	SuperAugments.REDISTRIBUTE, SuperAugments.RAID, SuperAugments.CASTLING, SuperAugments.RUNAWAY, SuperAugments.BLIND_CITY, SuperAugments.SHARED_HAND, SuperAugments.FINGER_SNAP, SuperAugments.REVERSE_ROUND, SuperAugments.BOARD_SHUFFLE]
const LASTING_SUPERS: Array[StringName] = [SuperAugments.DEVIL, SuperAugments.GAMBLER, SuperAugments.GUARANTEE, SuperAugments.PACIFIST, SuperAugments.AGITATE, SuperAugments.BLIND_CITY, SuperAugments.NECKLACE, SuperAugments.SHARED_HAND, SuperAugments.REVERSE_ROUND]


static func augment_chips(definition: AugmentDef) -> Array[String]:
	var chips: Array[String] = []
	var effect := StringName(str(definition.payload))
	match definition.display_group():
		&"pawn":
			chips.append("기물 진화")
		&"tool":
			chips.append("도구 교체")
			if UtilityAugments.POWER_GAUGE_TOOLS.has(effect):
				chips.append("파워 게이지")
		&"law":
			chips.append("특수 승리")
		&"super":
			chips.append("패시브" if LASTING_SUPERS.has(effect) else "즉발")  # 몇 라운드든 이어지는 효과는 패시브
		&"passive":
			chips.append("패시브")
			if effect == UtilityAugments.FULL_POWER:
				chips.append("파워 게이지")
		&"instant":
			chips.append("즉발")
		_:
			chips.append(definition.display_category())
	if EVERYONE_AUGMENTS.has(effect):
		chips.append("전원 영향")
	return chips.slice(0, 2)


## 이미 가진 것과 맞물리는 증강인가: 풀 파워 보유 + 게이지 도구, 또는 게이지 도구 사용 중 + 풀 파워.
static func augment_synergy(definition: AugmentDef, game_state: GameState, player_id: int) -> bool:
	if game_state == null or not game_state.tools.has(player_id):
		return false
	var gauge: Array[StringName] = UtilityAugments.POWER_GAUGE_TOOLS
	if definition.category == GameEnums.AugmentCategory.TOOL_SWAP:
		return bool(game_state.full_power_players.get(player_id, false)) and gauge.has(StringName(str(definition.payload)))
	return definition.category == GameEnums.AugmentCategory.UTILITY and StringName(str(definition.payload)) == UtilityAugments.FULL_POWER \
			and gauge.has((game_state.tools[player_id] as BaseJudgmentTool).tool_id)


## 높이가 고정된 분류 칩. 일본어 글꼴은 줄 칸이 칩보다 높아서, 바탕(Panel)과 글자를 나눠 바탕 높이를 지킨다.
static func _make_chip(text: String, fill: Color, ink: Color, node_name: String, height: float) -> Panel:
	var chip := Panel.new()
	chip.name = node_name
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", _style(fill, fill.lightened(0.3), 1, 9, 0, 0))
	var label := _make_label(text, 13, ink)
	label.name = "Text"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size = Vector2(ceilf(label.get_theme_font("font").get_string_size(L10n.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 16.0, height)
	label.clip_text = true  # 칩 폭은 위에서 글에 맞췄으니, 글 칸이 스스로 넓어져 칩 밖으로 나가지 않게 한다
	label.size = Vector2(chip.size.x, maxf(height, label.get_minimum_size().y))
	label.position = Vector2(0.0, (height - label.size.y) * 0.5)
	chip.add_child(label)
	return chip


## 150px 엠블럼 안에 110px 원형 이미지와 부드러운 후광을 배치한다. 이미지가 없으면 글자.
static func _make_emblem(glyph: String, color: Color, texture: Texture2D = null) -> Control:
	var emblem := Control.new()
	emblem.custom_minimum_size = Vector2(150, 150)
	emblem.size = Vector2(150, 150)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aura := ColorRect.new()
	aura.name = "EmblemAura"
	aura.position = Vector2(-12, -12)
	aura.size = Vector2(174, 174)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aura_material := ShaderMaterial.new()
	aura_material.shader = preload("res://scenes/augment_aura.gdshader")
	aura_material.set_shader_parameter("aura_color", color)
	var art_key: String = texture.resource_path if texture != null else glyph
	var angle: float = float(art_key.hash() & 255) * TAU / 256.0
	aura_material.set_shader_parameter("aura_direction", Vector2.from_angle(angle))
	aura.material = aura_material
	emblem.add_child(aura)
	if texture != null:
		var art: TextureRect = AugmentArt.make_texture(texture, 110.0, Color(color.lightened(0.18), 0.42))
		art.position = Vector2(20, 20)
		emblem.add_child(art)
		return emblem
	var mark := _make_label(glyph, 56 if glyph.length() <= 1 else 38, color.lightened(0.55))
	mark.name = "EmblemGlyph"
	mark.position = Vector2(15, 15)
	mark.size = Vector2(120, 120)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_theme_color_override("font_outline_color", color.darkened(0.7))
	mark.add_theme_constant_override("outline_size", 6)
	emblem.add_child(mark)
	return emblem


## 260x390 세로 증강 카드 (위 45% 엠블럼 / 중간 15% 제목 / 아래 40% 설명). 호버하면 1.06배로 커지며 금빛 테두리 광채가 밝아진다.
func _make_augment_card(info: Dictionary, on_pick: Callable) -> Button:
	return make_augment_card(info, on_pick)


## 판 밖(규칙 도감)에서도 쓰는 증강 카드. base_scale로 줄여 보여 줄 수 있다 (호버 확대도 그 배율 기준).
## static_frame: 도감처럼 보기만 하는 곳에서는 테두리 후광(번짐)과 마우스를 올렸을 때 커지는 효과를 끈다.
static func make_augment_card(info: Dictionary, on_pick: Callable, base_scale: float = 1.0, static_frame: bool = false, compact: bool = false) -> Button:
	var color: Color = info["color"]
	var supply_card: bool = AugmentDef.SUPPLY_GROUPS.has(StringName(str(info.get("display_group", ""))))
	# compact: 도감용 낮은 카드 (높이 AUGMENT_COMPACT_HEIGHT). 세로 위치는 모두 같은 비율로 줄인다 (배경 그림도 그 비율로 늘어난다).
	var card_size: Vector2 = Vector2(AUGMENT_CARD_SIZE.x, AUGMENT_COMPACT_HEIGHT) if compact else AUGMENT_CARD_SIZE
	var k: float = card_size.y / AUGMENT_CARD_SIZE.y
	var card := Button.new()
	card.custom_minimum_size = card_size
	card.size = card_size
	card.pivot_offset = card_size / 2.0
	card.scale = Vector2.ONE * base_scale
	card.focus_mode = Control.FOCUS_NONE
	card.clip_contents = false
	var box: StyleBoxFlat = _style(Color("12151f"), color, 3, 16, 8, 0)
	box.shadow_color = Color(color.r, color.g, color.b, 0.35)
	box.shadow_offset = Vector2.ZERO
	var tier: String = str(info.get("tier", "NORMAL"))
	if tier == "PRISMA":
		# PRISMA(초증강 기본): 보라색 네온 후광 + 황금 테두리
		box = _style(Color("160c26"), Color("ffd43b"), 5, 16, 8, 0)
		box.shadow_color = Color(0.62, 0.3, 0.95, 0.85)
		box.shadow_size = 22
		box.shadow_offset = Vector2.ZERO
	elif tier == "HOLO":
		# HOLO(법전 전용, 가장 희귀): 크리스탈 청록 테두리 + 청록 -> 분홍 -> 금빛으로 천천히 도는 무지개 후광
		box = _style(Color("08171d"), Color("b8f6ff"), 5, 16, 8, 0)
		box.shadow_color = HOLO_GLOW[0]
		box.shadow_size = 22
		box.shadow_offset = Vector2.ZERO
	elif tier == "GOLD":
		# GOLD: 황금 테두리와 금빛 후광
		box = _style(Color("1a1608"), Color("ffd43b"), 4, 16, 8, 0)
		box.shadow_color = Color(1.0, 0.83, 0.23, 0.6)
		box.shadow_size = 16
		box.shadow_offset = Vector2.ZERO
	if supply_card:
		# 보급의 희귀도보다 효과 분류 색을 우선한다 (전군 돌연변이 PRISMA도 파랑).
		box.border_color = color
		box.shadow_color = Color(color.r, color.g, color.b, 0.35)
	if static_frame:
		box.shadow_size = 0
	for style_name: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		card.add_theme_stylebox_override(style_name, box)
	if tier == "HOLO" and not static_frame:
		# 무지개 후광은 카드가 살아 있는 동안만 돈다 (카드가 해제되면 트윈도 같이 멈춘다)
		var shimmer: Tween = card.create_tween().set_loops()
		for index: int in HOLO_GLOW.size():
			var from: Color = HOLO_GLOW[index]
			var to: Color = HOLO_GLOW[(index + 1) % HOLO_GLOW.size()]
			shimmer.tween_method(func(t: float) -> void: box.shadow_color = from.lerp(to, t), 0.0, 1.0, 0.9)
	card.add_child(AugmentCardSkin.make_background(color, card_size, box))
	var emblem: Control = _make_emblem(str(info["glyph"]), color, info.get("art") as Texture2D)
	emblem.scale = Vector2.ONE * k
	emblem.position = Vector2((card_size.x - 150.0 * k) / 2.0, 14.0 * k)
	card.add_child(emblem)
	if bool(info.get("self_risk", false)):
		# 내 말도 휘말려 사출될 수 있는 초증강: 카드 왼쪽 위 경고 아이콘 (카드와 같은 그림), 커서를 대면 주의 문구
		var risk := CardSkin.WarningIcon.new()
		risk.name = "SelfRiskIcon"
		risk.position = Vector2(14, 14)
		risk.size = Vector2(38, 38)
		risk.mouse_filter = Control.MOUSE_FILTER_PASS  # 툴팁은 받고 클릭은 카드로 넘긴다
		risk.mouse_default_cursor_shape = Control.CURSOR_HELP
		risk.tooltip_text = SuperAugments.SELF_RISK_NOTE
		card.add_child(risk)
	var title_width: float = card_size.x - 36.0
	var shown_title: String = L10n.t(str(info["title"]))
	# 제목이 두 줄 칸(54px)에 다 들어가는 크기로: 띄어쓰기 없는 긴 이름(일본어 등)은 글자 단위로 나눈다
	var title_px: int = CardSkin.fit_px(shown_title, title_width, 54.0 * k, 20, 12)
	var measured_width: float = CardSkin.FONT.get_string_size(shown_title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_px).x
	# Nearly one-line names should not leave just one or two syllables on a second line.
	if measured_width > title_width and measured_width <= title_width * 1.2:
		title_px = maxi(12, mini(title_px, floori(title_px * title_width / measured_width)))
	var title := _make_label("", title_px, Color("ffffff"))
	title.position = Vector2(18, 170.0 * k)
	title.size = Vector2(title_width, 54.0 * k)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 4)
	title.text = str(info["title"])
	card.add_child(title)
	var category_bottom: float = 0.0
	# UX-12: 이름 아래 분류 칩 한 줄 (높이 22). 이미 가진 것과 맞물리면 금색 [★ 시너지]가 앞에 붙는다.
	var chips: Array[Panel] = []
	var chip_h: float = maxf(20.0, 22.0 * k)
	if bool(info.get("synergy", false)):
		chips.append(_make_chip("★ 시너지", Color("ffd43b"), Color("3b2600"), "AugmentSynergy", chip_h))
	for chip_text: Variant in info.get("chips", []):
		chips.append(_make_chip(str(chip_text), color, Color("17211f"), "AugmentChip%d" % chips.size(), chip_h))
	if not chips.is_empty():
		var chips_width: float = 6.0 * (chips.size() - 1)
		for chip: Panel in chips:
			chips_width += chip.size.x
		var squeeze: float = minf(1.0, (card_size.x - 20.0) / chips_width)
		var chip_x: float = (card_size.x - chips_width * squeeze) / 2.0
		for chip: Panel in chips:
			chip.scale.x = squeeze
			chip.position = Vector2(chip_x, 225.0 * k)
			chip_x += (chip.size.x + 6.0) * squeeze
			card.add_child(chip)
		category_bottom = 225.0 * k + chip_h + 6.0
	# 설명 칸 (카드 아래 끝까지). 판정 도구는 [핵심 한 줄] [최소~최대 요약] ─ [작은 족보표] 순서로 나눠 쓴다.
	var text_top: float = maxf(240.0 * k, category_bottom)
	var text_bottom: float = card_size.y - 12.0
	var detail_text: String = str(info.get("detail", ""))
	var summary_text: String = str(info.get("summary", ""))
	var detail_h: float = 0.0
	if detail_text != "":
		# 족보표는 아래쪽 보조 칸 (작은 글자, 구분선 위)
		detail_h = maxf(62.0 * k, 52.0)  # 낮은 카드에서도 족보표 세 줄은 남긴다
		var detail_box := Vector2(card_size.x - 28.0, detail_h)
		var detail := _make_label("", 12, Color("98a1ad"))
		detail.name = "AugmentDetail"
		detail.position = Vector2(14, text_bottom - detail_h)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.custom_minimum_size = Vector2(detail_box.x, 0)
		detail.size = detail_box
		detail.clip_text = true
		detail.add_theme_font_size_override("font_size", CardSkin.fit_px(L10n.t(detail_text), detail_box.x, detail_box.y, 13, 9, NAN, detail.get_theme_font("font")))
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail.text = detail_text
		card.add_child(detail)
		var rule := ColorRect.new()
		rule.name = "AugmentDetailRule"
		rule.color = Color(color.r, color.g, color.b, 0.55)
		rule.position = Vector2(40, text_bottom - detail_h - 6.0)
		rule.size = Vector2(card_size.x - 80.0, 2)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(rule)
		text_bottom -= detail_h + 10.0
	var skill_text: String = str(info.get("skill", ""))
	if skill_text != "":
		# 기물 필살기: 구분선 아래 칸 (패시브보다 조금 작게, 필살기 색)
		var skill_h: float = 62.0 * k  # 위 패시브 칸(두 줄)과 반씩 나눈다
		var skill_box := Vector2(card_size.x - 28.0, skill_h)
		var skill := _make_label("", 16, PAWN_SKILL_COLOR)
		skill.name = "AugmentSkill"
		skill.position = Vector2(14, text_bottom - skill_h)
		skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		skill.custom_minimum_size = Vector2(skill_box.x, 0)
		skill.size = skill_box
		skill.clip_text = true
		skill.add_theme_font_size_override("font_size", CardSkin.fit_px(L10n.t(skill_text), skill_box.x, skill_box.y, 16, 10, NAN, skill.get_theme_font("font")))
		skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skill.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		skill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		skill.text = skill_text
		card.add_child(skill)
		var skill_rule := ColorRect.new()
		skill_rule.name = "AugmentSkillRule"
		skill_rule.color = Color(color.r, color.g, color.b, 0.55)
		skill_rule.position = Vector2(40, text_bottom - skill_h - 6.0)
		skill_rule.size = Vector2(card_size.x - 80.0, 2)
		skill_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(skill_rule)
		text_bottom -= skill_h + 10.0
	if summary_text != "":
		# 한눈에 보는 이동 범위: 크고 밝게 (핵심 문구가 없으면 설명 칸 전체를 쓴다)
		var only: bool = str(info["desc"]).strip_edges() == ""
		var summary_h: float = text_bottom - text_top if only else 30.0
		var summary := _make_label("", 20, Color("ffe066"))
		summary.name = "AugmentSummary"
		summary.position = Vector2(14, text_bottom - summary_h)
		summary.size = Vector2(card_size.x - 28.0, summary_h)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary.clip_text = true
		summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		summary.add_theme_font_size_override("font_size", CardSkin.fit_px(L10n.t(summary_text), card_size.x - 28.0, summary_h, 24 if only else 20, 13))
		summary.add_theme_color_override("font_outline_color", Color.BLACK)
		summary.add_theme_constant_override("outline_size", 4)
		summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
		summary.text = summary_text
		card.add_child(summary)
		text_bottom -= summary_h + 2.0
	var desc := _make_label("", 19, PAWN_SKILL_COLOR if bool(info.get("skill_only", false)) else Color("eef1f4"))
	desc.name = "AugmentDesc"
	desc.position = Vector2(14, text_top)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var desc_box := Vector2(card_size.x - 28.0, text_bottom - text_top)
	desc.custom_minimum_size = Vector2(desc_box.x, 0)
	desc.size = desc_box
	desc.clip_text = true
	# 핵심 효과는 예전(17/14px)보다 2~3px 크게 시작해 칸에 맞춘다 (공통 문구가 빠져 자리가 남는다)
	var touch:=MobileSupport.touch_mode()
	var desc_spacing: int=2 if touch else int(CardSkin.default_line_spacing())
	desc.add_theme_constant_override("line_spacing",desc_spacing)
	desc.add_theme_font_size_override("font_size", CardSkin.fit_px(L10n.t(str(info["desc"])), desc_box.x, desc_box.y, (24 if touch else 20) if str(info["desc"]).length() <= 70 else (21 if touch else 17),12 if touch else 10,desc_spacing))
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if summary_text != "" or skill_text != "" else VERTICAL_ALIGNMENT_TOP
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc.text = str(info["desc"])  # 줄바꿈 폭이 정해진 뒤에 글자를 넣어야 라벨이 글자 폭만큼 늘어나지 않는다
	card.add_child(desc)
	if on_pick.is_valid():
		card.pressed.connect(on_pick)
	card.set_meta("frame_box", box)
	card.set_meta("display_group", info.get("display_group", &""))
	if not static_frame:
		card.mouse_entered.connect(func() -> void: _hover_augment_card(card, box, color, true, base_scale))
		card.mouse_exited.connect(func() -> void: _hover_augment_card(card, box, color, false, base_scale))
	return card


static func _hover_augment_card(card: Button, box: StyleBoxFlat, color: Color, entered: bool, base_scale: float = 1.0) -> void:
	var hover_color: Color = color.lightened(0.25) if AugmentDef.SUPPLY_GROUPS.has(StringName(str(card.get_meta("display_group", &"")))) else Color("ffe066")
	var tween: Tween = card.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", Vector2.ONE * base_scale * (AUGMENT_HOVER_SCALE if entered else 1.0), 0.14)
	tween.tween_property(box, "shadow_size", 34 if entered else 8, 0.14)
	tween.tween_property(box, "shadow_color", Color(hover_color.r, hover_color.g, hover_color.b, 0.95) if entered else Color(color.r, color.g, color.b, 0.35), 0.14)
	tween.tween_property(box, "border_color", hover_color if entered else color, 0.14)
	card.z_index = 5 if entered else 0


## 증강 선택 창이 (다시) 열린 직후에는 카드 선택을 잠깐 막는다 (폰에서 [리롤]을 누르면 창이 새로 그려지는데, 같은 자리를 이어서 두드린 손가락이 새 카드를 골라 버렸다).
const DRAFT_PICK_GUARD_MSEC: int = 450
## 카드와 [리롤] 버튼 사이 간격: 폰에서는 손가락이 카드까지 걸치지 않게 더 띄운다.
const DRAFT_REROLL_GAP: float = 14.0
const DRAFT_TOP_RESERVE: float = 64.0  ## 증강 선택 창 위쪽에 비워 두는 높이 (타임라인 칩이 y 4~61을 차지한다)
const DRAFT_REROLL_GAP_TOUCH: float = 34.0
const DRAFT_REROLL_HEIGHT_TOUCH: float = 64.0
var _draft_guard_until_msec: int = 0


func _build_draft_overlay(player_id: int, remaining: int) -> void:
	_close_draft_overlay()
	_draft_guard_until_msec = Time.get_ticks_msec() + DRAFT_PICK_GUARD_MSEC
	_draft_player = player_id
	_draft_signature_value = _draft_signature(player_id)
	_draft_locked = false
	Sfx.play(&"augment_show")
	_draft_overlay = _new_overlay(0.78)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = DRAFT_TOP_RESERVE  # 위쪽 증강 타임라인에 [증강 선택] 제목이 가려지지 않게 그 아래에서 시작한다
	_draft_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	center.add_child(box)
	var ready_label := _make_label("준비", 16, Color("adb5bd"))
	ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ready_label.visible = not MobileSupport.touch_mode()  # 터치는 리롤이 커서 세로가 모자란다: 장식 글자 한 줄을 뺀다
	box.add_child(ready_label)
	var title := _make_label("증강 선택", 46, Color("ffe066"))
	_draft_title_label = title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("b8860b"))
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(1.0, 0.8, 0.2, 0.55))
	title.add_theme_constant_override("shadow_outline_size", 14)
	box.add_child(title)
	var who := _make_label("라운드 %d - P%d 차례 (%d/%d)" % [state.round_number, player_id, _player_ids.size() - remaining + 1, _player_ids.size()], 15, PLAYER_COLORS[player_id])
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(who)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	box.add_child(spacer)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 30)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(cards)
	_draft_cards.clear()
	_draft_reroll_buttons.clear()
	var offers: Array[StringName] = manager.draft_offers_for(player_id)
	for index: int in offers.size():
		var definition: AugmentDef = AugmentRegistry.get_def(offers[index])
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", int(DRAFT_REROLL_GAP_TOUCH if MobileSupport.touch_mode() else DRAFT_REROLL_GAP))
		cards.add_child(slot)
		var card: Button = _make_augment_card(_augment_card_info(definition, player_id), _on_augment_card_picked.bind(player_id, index, definition))
		slot.add_child(card)
		_draft_cards.append(card)
		var used: bool = manager.draft_reroll_used(player_id, index)
		# 알고리즘 밴은 증강 리롤을 막지 않는다 (밴: 카드·필살기·주사위 리롤만)
		var reroll: Button = _make_button("리롤 완료" if used else "[ 리롤 (1회) ]", _on_augment_reroll.bind(player_id, index), 15, Color("495a85"), 10)
		reroll.custom_minimum_size = Vector2(AUGMENT_CARD_SIZE.x, 40)
		if MobileSupport.touch_mode():
			reroll.add_theme_font_size_override("font_size", 20)
			MobileSupport.touch_button(reroll, DRAFT_REROLL_HEIGHT_TOUCH)  # 누르는 즉시 반응 + 큼직한 버튼
		reroll.disabled = used
		reroll.focus_mode = Control.FOCUS_NONE
		slot.add_child(reroll)
		_draft_reroll_buttons.append(reroll)
	# 공통 안내 바: 카드 본문에서 뺀 공통 규칙 문구를 이번 선택지에 해당하는 것만 한 줄로 작게
	var notes: PackedStringArray = []
	for offer: StringName in offers:
		var note: String = str(AugmentDef.NOTE_BAR.get(AugmentRegistry.get_def(offer).category, ""))
		if note != "" and not notes.has(note):
			notes.append(note)
	if not notes.is_empty():
		var note_bar: MarqueeLabel = MarqueeLabel.create("   ".join(notes), 14, Color("aab3bf"), Vector2(AUGMENT_CARD_SIZE.x * 3.0 + 60.0, 24), HORIZONTAL_ALIGNMENT_CENTER, "DraftNoteBar")
		note_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(note_bar)
	if net != null:
		# 온라인에서만 [무작위로 자동 선택]을 둔다 (혼자 하는 판은 군더더기라 뺐다).
		var footer := HBoxContainer.new()
		footer.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(footer)
		footer.add_child(_make_button("무작위로 자동 선택", _on_draft_auto_pressed, 13))
	add_child(_draft_overlay)
	_set_draft_backdrop_hidden(true)
	if MobileSupport.touch_mode():
		_fit_touch_draft.call_deferred(center, box)
	if _draft_entrance and _fx_on():
		_draft_entrance = false
		_draft_overlay.position = Vector2(0, 110)
		_draft_overlay.modulate.a = 0.0
		var rise: Tween = _draft_overlay.create_tween().set_parallel(true)
		rise.tween_property(_draft_overlay, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(_draft_overlay, "modulate:a", 1.0, 0.3)


## 터치 기기(폰 가로 화면은 기준 해상도의 약 0.5배로 보인다): 증강 선택 창(제목·카드 3장·리롤)을 화면에 들어가는 만큼 키운다 (최대 DRAFT_TOUCH_SCALE배).
const DRAFT_TOUCH_SCALE: float = 1.22


## 컨테이너는 자식의 scale을 되돌리므로, 창 전체를 가운데에 놓는 CenterContainer(컨테이너 밖)를 화면 가운데 기준으로 키운다.
func _fit_touch_draft(center: Control, box: Control) -> void:
	if not is_instance_valid(center) or not is_instance_valid(box) or box.size.y <= 0.0:
		return
	var view: Vector2 = get_viewport_rect().size
	# 창은 위쪽 DRAFT_TOP_RESERVE를 비운 아래 영역의 가운데에 놓이므로, 높이는 그 영역 기준으로 맞춘다 (아니면 아래 안내 글이 화면 밖으로 나간다)
	var fit: float = minf(DRAFT_TOUCH_SCALE, minf((view.y - DRAFT_TOP_RESERVE) * 0.99 / box.size.y, view.x * 0.96 / box.size.x))
	center.pivot_offset = center.size / 2.0
	center.scale = Vector2.ONE * maxf(fit, 1.0)


## 증강 카드를 눌렀을 때: 바로 적용하지 않고 [선택한 카드가 커지며 반짝 / 나머지는 어두워짐] 연출을 잠깐 보여 준 뒤 다음 단계(말 고르기 또는 적용)로 넘어간다.
func _on_augment_card_picked(player_id: int, index: int, definition: AugmentDef) -> void:
	if _draft_locked:
		return
	if MobileSupport.touch_mode() and not instant_roll_for_test and Time.get_ticks_msec() < _draft_guard_until_msec:
		return  # 창이 막 열렸거나 [리롤]로 새로 그려진 직후의 이어 누름은 카드 선택으로 치지 않는다
	_draft_locked = true
	Sfx.play(&"augment_pick")
	for button: Button in _draft_reroll_buttons:
		button.disabled = true
	if instant_roll_for_test:
		_draft_locked = false
		_on_augment_chosen(player_id, index, definition)
		return
	_play_pick_animation(_draft_cards, index)
	if _draft_title_label != null:
		_draft_title_label.text = "선택 완료!"
	get_tree().create_timer(AUGMENT_PICK_SECONDS * _pace()).timeout.connect(func() -> void:
		_draft_locked = false
		if _draft_overlay != null and _draft_player == player_id:
			_on_augment_chosen(player_id, index, definition))


## 고른 카드를 키우고 빛내며 나머지는 어둡게 가라앉힌다.
func _play_pick_animation(cards: Array, chosen: int) -> void:
	for index: int in cards.size():
		var card: Button = cards[index]
		card.disabled = true
		card.pivot_offset = card.size / 2.0
		var tween: Tween = card.create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if index == chosen:
			card.z_index = 10
			tween.tween_property(card, "scale", Vector2.ONE * 1.18, 0.3)
			tween.tween_property(card, "modulate", Color(1.35, 1.25, 0.9), 0.15)
			tween.chain().tween_property(card, "modulate", Color.WHITE, 0.3)
		else:
			tween.tween_property(card, "scale", Vector2.ONE * 0.9, 0.3)
			tween.tween_property(card, "modulate", Color(1, 1, 1, 0.22), 0.3)


func _on_augment_reroll(player_id: int, index: int) -> void:
	_last_reroll_index = index
	_last_reroll_player = player_id
	_act(&"reroll_augment", {"player_id": player_id, "index": index})


func _close_draft_overlay() -> void:
	if _draft_overlay != null:
		_draft_overlay.queue_free()
		_draft_overlay = null
	_draft_player = -1
	_set_draft_backdrop_hidden(false)


## 증강 선택 창이 떠 있는 동안에는 뒤의 보드·말 그림을 보내지 않는다. 창이 화면을 78% 어둡게 덮어 거의 안 보이는데, 보드가 그리기 호출 약 150번(프레임 시간 약 20ms)을 먹었다.
## 제보(2026-11): 초당 30프레임(배터리 절약)에서 증강 창이 뜰 때 크게 버벅였다. 창이 닫히면 그대로 돌아온다.
func _set_draft_backdrop_hidden(hidden: bool) -> void:
	# 증강 공개 확인 창(_review_overlay)이 떠 있으면 증강 선택 창이 닫혀도 숨김을 유지한다
	hidden = hidden or (_review_overlay != null and is_instance_valid(_review_overlay))
	for layer: CanvasItem in [_board_layer, _pawn_layer]:
		if layer != null and is_instance_valid(layer):
			layer.visible = not hidden


func _on_auto_draft_toggled(enabled: bool) -> void:
	_auto_draft_enabled = enabled
	_close_draft_overlay()
	_refresh_draft_overlay()


func _on_draft_auto_pressed() -> void:
	for player_id: int in manager.draft_pending_players():
		if net == null or player_id == local_player_id:
			manager.auto_pick_draft(player_id)
	_refresh_all()


func _on_augment_chosen(player_id: int, index: int, definition: AugmentDef) -> void:
	if definition.needs_target_choice(state, player_id):
		_show_agitation_choice(player_id, index)  # 날조와 선동: 공격 카드를 몰아 줄 상대를 고른다
		return
	if definition.needs_pawn_choice(state, player_id):
		_show_pawn_choice(player_id, definition, _pick_augment_with_pawn.bind(player_id, index))
		return
	_act(&"pick_augment", {"player_id": player_id, "index": index})


## 날조와 선동: 모든 공격 카드를 받게 할 상대를 고른다 (취소하면 증강 카드 3장 화면으로).
func _show_agitation_choice(player_id: int, index: int) -> void:
	var targets: Array[Dictionary] = []
	for target: int in SuperAugments.agitation_targets(state, player_id):
		targets.append({"label": _player_name(target), "portrait": _choice_portrait(target), "value": target})
	if targets.is_empty():
		_act(&"pick_augment", {"player_id": player_id, "index": index})
		return
	# 말 고르기와 같이, 증강 카드 화면은 상대를 고르는 동안 숨긴다 (뒤에 비쳐 겹쳐 보이지 않게). 취소하면 증강 카드 3장 화면을 다시 만든다.
	if _draft_overlay != null:
		_draft_overlay.visible = false
	_show_choice("날조와 선동! 모든 공격을 받을 상대를 고르세요", targets, _pick_augment_with_target.bind(player_id, index), 3)
	if _choice_overlay != null and _choice_overlay.has_signal("canceled"):
		_choice_overlay.connect("canceled", _cancel_pawn_choice)


func _pick_augment_with_target(target: int, player_id: int, index: int) -> void:
	_act(&"pick_augment", {"player_id": player_id, "index": index, "target_player": target})


## 기물 증강을 받을 말을 아이콘 카드로 고른다. 이미 진화한 말은 어둡게 잠긴다.
func _show_pawn_choice(player_id: int, definition: AugmentDef, on_pick: Callable) -> void:
	_close_choice()
	# 증강 카드 화면("선택 완료!" 연출)이 뒤에 비쳐 겹쳐 보이지 않도록 말 고르기 동안은 숨긴다 (취소하면 다시 만든다).
	if _draft_overlay != null:
		_draft_overlay.visible = false
	_choice_overlay = _new_overlay(0.88)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_choice_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var info: Dictionary = _augment_card_info(definition, player_id)
	var shield_pick: bool = definition.category == GameEnums.AugmentCategory.UTILITY or definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE
	var heading: String = "어느 말에 보호막을 씌울까요?" if definition.category == GameEnums.AugmentCategory.UTILITY else ("어느 말에 사출 목걸이를 채울까요?" if definition.category == GameEnums.AugmentCategory.SUPER_GAMBLE else "어느 말을 [%s]로 진화시킬까요?" % str(info["title"]).split("] ")[-1])
	var title := _make_label(heading, 24, Color("ffe066"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color("5c4300"))
	title.add_theme_constant_override("outline_size", 6)
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var color: Color = PLAYER_COLORS[player_id]
	var evo_color: Color = info["color"]
	for slot: int in GameEnums.PAWNS_PER_PLAYER:
		var pawn: PlayerPawn = state.get_pawn(player_id * 10 + slot + 1)
		var can_pick: bool = definition.can_pick_pawn(state, player_id, pawn)
		var card := Button.new()
		card.custom_minimum_size = Vector2(150, 200)
		card.size = Vector2(150, 200)
		card.pivot_offset = Vector2(75, 100)
		card.focus_mode = Control.FOCUS_NONE
		card.disabled = not can_pick
		var base: Color = Color("1b2236") if can_pick else Color("101319")
		var hover_box: StyleBoxFlat = _style(base.lightened(0.12), Color("ffe066"), 4, 14, 20, 0)
		card.add_theme_stylebox_override("normal", _style(base, color.lightened(0.1), 3, 14, 6, 0))
		card.add_theme_stylebox_override("hover", hover_box)
		card.add_theme_stylebox_override("pressed", hover_box)
		card.add_theme_stylebox_override("disabled", _style(base, Color("495057"), 2, 14, 0, 0))
		card.modulate = Color.WHITE if can_pick else Color(1, 1, 1, 0.5)
		var badge := _make_label("%d번 말" % (slot + 1), 14, Color("0d1018"))
		badge.position = Vector2(46, 8)
		badge.size = Vector2(58, 22)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_stylebox_override("normal", _style(color.lightened(0.25) if can_pick else Color("6c757d"), Color.WHITE, 1, 9, 0, 1))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(badge)
		var token_host := Control.new()
		token_host.position = Vector2(30,42)
		token_host.size = Vector2(90,90)
		token_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(token_host)
		_token_in(token_host,pawn,color,Vector2(45,74),2.05)
		var place: String = "완주 완료" if pawn.is_finished else ("출발 대기" if not pawn.has_left_start else "출전 중 (%d번)" % pawn.current_tile_idx)
		var sub := _make_label(place, 13, Color("ced4da"))
		sub.position = Vector2(0, 140)
		sub.size = Vector2(150, 20)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(sub)
		if not can_pick:
			# 고를 수 있는 카드에는 [→ 차 진화!] 같은 문구를 붙이지 않는다 (제목이 이미 무엇으로 진화하는지 말해 준다)
			var action := _make_label("선택 불가" if shield_pick else "진화 불가", 15, Color("868e96"))
			action.position = Vector2(0, 166)
			action.size = Vector2(150, 24)
			action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			action.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(action)
		card.pressed.connect(_on_pawn_choice_picked.bind(pawn.entity_id, on_pick, slot))
		card.mouse_entered.connect(_hover_pawn_choice_card.bind(card, true))
		card.mouse_exited.connect(_hover_pawn_choice_card.bind(card, false))
		row.add_child(card)
	var cancel: Button = _make_button("취소", _cancel_pawn_choice, 15)
	cancel.custom_minimum_size = Vector2(0, 40)
	box.add_child(cancel)
	_pawn_choice_cards = row.get_children().filter(func(node: Node) -> bool: return node is Button)
	add_child(_choice_overlay)
	_priority_modal(_choice_overlay)
	_refresh_tool_stage()


## 말 고르기를 취소하면 증강 카드 3장 화면으로 돌아간다.
func _cancel_pawn_choice() -> void:
	_close_choice()
	_close_draft_overlay()
	_refresh_draft_overlay()


func _hover_pawn_choice_card(card: Button, entered: bool) -> void:
	if card.disabled:
		return
	var tween: Tween = card.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", Vector2.ONE * (1.07 if entered else 1.0), 0.12)


func _on_pawn_choice_picked(pawn_id: int, on_pick: Callable, slot: int) -> void:
	if instant_roll_for_test or _pawn_choice_cards.is_empty():
		_close_choice()
		on_pick.call(pawn_id)
		return
	var overlay: Control = _choice_overlay
	_play_pick_animation(_pawn_choice_cards, slot)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if _choice_overlay == overlay and overlay != null:
			_close_choice()
			on_pick.call(pawn_id))


func _pick_augment_with_pawn(pawn_id: int, player_id: int, index: int) -> void:
	_act(&"pick_augment", {"player_id": player_id, "index": index, "pawn_id": pawn_id})


func _show_result_overlay() -> void:
	_result_hold = false
	_report_match_once()
	if _achievements != null:
		_achievements.commit()
	AchievementToast.flush_deferred(get_tree())  # 판 결과 업적: 결과 화면이 뜬 뒤 우하단 (Q8)
	_close_result_overlay()
	if _caption != null:_caption.clear()
	var first_tip := get_node_or_null("FirstMatchTip")
	if first_tip != null:first_tip.queue_free()
	_close_augment_review()
	if _announcer != null:
		_announcer.cancel()  # 결과 화면이 마지막 화면이다: 남은 중앙 알림이 그 위에 겹치지 않게
	if _draw_fx != null:
		_draw_fx.set_deck_visible(false)  # 결과 화면에는 카드 더미를 띄우지 않는다
	_result_overlay = _new_overlay(0.0 if _fx_on() else 0.7)
	var winner_id: int = state.winner
	var standings: Array[Dictionary] = VictoryChecker.standings(state,manager.player_order,winner_id)
	var report := _build_result_report(standings,winner_id)
	_result_overlay.add_child(report)
	add_child(_result_overlay)
	_priority_modal(_result_overlay)
	if _fx_on():
		report.visible=false
		var comic := _build_result_comic(standings,winner_id)
		_result_overlay.add_child(comic)
		_play_result_comic(comic,report)


func _build_result_report(standings: Array[Dictionary], winner_id: int) -> ResultComicReport:
	var entries: Array[Dictionary] = []
	for standing: Dictionary in standings:
		var entry := standing.duplicate()
		var player_id := int(entry["player"])
		entry["name"]=_player_name(player_id)
		entry["face"]=ResultFaceArt.texture(_avatar_for(player_id))
		entry["kills"]=state.stat(player_id,GameState.TALLY_KILLS)
		entry["deaths"]=state.stat(player_id,GameState.TALLY_DEATHS)
		entry["reason_text"]=VictoryChecker.short_reason(entry.get("reason",&""))
		var reason_id := String(entry.get("reason",&""))
		if RESULT_VICTORY_PHRASES.has(reason_id):entry["reason_text"]="특수 승리 · "+str(RESULT_VICTORY_PHRASES[reason_id])
		if str(entry["reason_text"])=="":entry["reason_text"]="진행 순위로 확정"
		entries.append(entry)
	var texts := result_comic_texts(winner_id)
	var report := ResultComicReport.new()
	report.setup(entries,texts[0],texts[1] if texts[1]!="" else match_end_reason(),state.round_number,_telemetry_seat())
	report.set_vote_bar(_build_vote_bar())
	if net==null:
		var again := _make_button("다시 한 판!",_new_game,22)
		again.name="RestartButton"
		report.add_action(again,Color("ffdf59"))
	var lobby := _make_button("로비로 나가기",_on_menu_pressed,22)
	lobby.name="LobbyButton"
	report.add_action(lobby,Color("b9dce6"))
	var seat := _telemetry_seat()
	if seat!=-1 and state.rankings.has(seat):
		var brag := _make_button("내 기록 복사",Callable(),22)
		brag.name="CopyRecordButton"
		brag.pressed.connect(func() -> void:
			MetaIcon.copy_to_clipboard(brag_text(seat))
			brag.text="복사했어요!")
		report.add_action(brag,Color("f6b1c5"))
	var review := _make_button("후기 남기기",_open_feedback.bind("결과 화면",FeedbackModal.Kind.BALANCE,true),22)
	review.name="ReviewFeedbackButton"
	report.add_action(review,Color("c5b4eb"))
	return report


## Approved victory-cutscene phrases; keep the result caption consistent with its finale.
const RESULT_VICTORY_PHRASES: Dictionary = {
	"LAW_01":"Mochi Reality Shock", "LAW_02":"SWEET VICTORY",
	"LAW_03":"Unlimited Trap Works", "LAW_04":"JACK POT",
	"LAW_05":"CIRCLE COMPLETE", "LAW_06":"Perma Death",
	"LAW_07":"ENDLESS DICE", "LAW_08":"Attack on Meeple",
}
## 결과 1쪽: 승리 컷신 문구와 실제 달성 사유. 승리 조건/게임 기록은 그대로 둔다.
func result_comic_texts(winner_id: int) -> Array[String]:
	var reason: StringName = state.rank_reasons.get(winner_id, _last_reason)
	if LawRegistry.ALL_IDS.has(String(reason)):
		var law: LawResource = LawRegistry.create(String(reason))
		var detail: Dictionary = _law_win_detail.get(winner_id, {})
		var why: String = law_win_reason(String(reason), int(detail.get("value", 0))) if str(detail.get("law", "")) == String(reason) else ""
		if why != "" and POPART_TITLES.has(String(reason)):
			why = "\"달성 사유: %s\"" % why  # 팝아트 법전은 하단 배너에 따옴표 달성 사유 (괄호 대신)
		return [str(RESULT_VICTORY_PHRASES.get(String(reason), law.law_name if law != null else String(reason))) if not VictoryLaw.variant(String(reason)).has("result_phrase") else str(VictoryLaw.variant(String(reason))["result_phrase"]), why if why != "" else "특수 승리"]
	if reason == VictoryChecker.ALL_HOME:
		return ["RACE OVER", "말 4개 모두 완주"]
	if reason == VictoryChecker.RACE_ORDER:
		return ["레이스 1위", "진행 순위로 확정"]
	return [VictoryChecker.short_reason(reason), ""]


func _build_result_comic(standings: Array[Dictionary], winner_id: int) -> ResultComicPage:
	var entries: Array[Dictionary] = []
	for entry: Dictionary in standings:
		var player_id: int = int(entry["player"])
		var face := ResultFaceArt.texture(_avatar_for(player_id))
		var first: bool = entries.is_empty()
		entries.append({"rank": int(entry["rank"]), "name": _player_name(player_id), "color": PLAYER_COLORS.get(player_id,Color.WHITE),
			"face": face, "art": AvatarCombatArt.texture(_avatar_for(player_id), &"victory") if first else null})
	var texts: Array[String] = result_comic_texts(winner_id)
	var comic := ResultComicPage.new()
	comic.setup(entries, texts[0], texts[1], str(POPART_TITLES.get(str(state.rank_reasons.get(winner_id, _last_reason)), "")))
	comic.visible = false  # 마지막 이동·처치 연출이 끝난 뒤에 등장한다
	return comic


## 결과 1쪽: 4등→3등→2등을 한 박자씩 공개하고 뜸 뒤 1위 큰 컷과 도장을 보여 준다.
func _play_result_comic(comic: ResultComicPage, detail: Control) -> void:
	var overlay: Control = _result_overlay
	var frames: int = 0
	while _presentation_active() and frames < 600:
		frames += 1
		await get_tree().process_frame
	if overlay != _result_overlay or not is_instance_valid(comic):
		return
	comic.panel_landed.connect(func(index: int) -> void:
		if not comic.skipping:Sfx.play(&"result_panel", -float(index)))
	comic.impact.connect(func() -> void:
		screen_shake(10.0, 0.15)
		Sfx.play_stinger(&"win"))
	comic.next_pressed.connect(_turn_result_page.bind(comic, detail), CONNECT_ONE_SHOT)
	comic.play(clampf(_motion_pace(), 1.0, 1.3))


## [Next Page]: 첫 만화 컷이 빠지고 새 결과 리포트가 위에서 내려찍힌다.
const RESULT_PAGE_OUT: float = ResultPageTurn.OUT_SECONDS
const RESULT_PAGE_IN: float = ResultPageTurn.IN_SECONDS
func _turn_result_page(comic: ResultComicPage, detail: Control, _rows: Array[Control] = [], _announcer: Label = null) -> void:
	if not is_instance_valid(comic) or not is_instance_valid(detail):return
	if _result_overlay==null or _result_overlay.has_node("ResultPageTurn"):return
	(_result_overlay.get_child(0) as ColorRect).color=ResultComicReport.INK
	comic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	comic.next_button.disabled=true
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Sfx.play(&"page_flip")
	var turn := ResultPageTurn.new()
	_result_overlay.add_child(turn)
	turn.impact.connect(func() -> void:Sfx.play(&"report_slam"))
	turn.begin(comic,detail)


## 결과 화면 [내 기록 복사하기]의 글 (지금 언어): 1줄 게임·난이도·순위·라운드·졸업 방식, 2줄 판정 도구·기물 4개.
func brag_text(player_id: int) -> String:
	var rank: int = state.rankings.find(player_id) + 1
	var reason: StringName = StringName(str(state.rank_reasons.get(player_id, VictoryChecker.ALL_HOME)))
	var mode: String = BotTemper.label(_bot.difficulty if _bot != null else GameSession.bot_difficulty()) if (net == null and ai_mode) else L10n.t("온라인 대전" if net != null else "친선 대결")
	var head: String = "%s [%s] %s %s! (%s / %s)" % [String.chr(0x1F3C6), L10n.t("초증강 엘리아스 마블"), mode, L10n.t("%d위 졸업" % rank),
		L10n.t("%d라운드 만에" % int(state.round_number)), L10n.t(VictoryChecker.short_reason(reason))]
	var tool: BaseJudgmentTool = state.tools.get(player_id)
	var pawns: PackedStringArray = []
	var counts: Dictionary = {}
	for pawn: PlayerPawn in state.pawns_of(player_id):
		var pawn_name: String = L10n.t(PawnCatalog.full_name(pawn.kind, pawn.unit_no)).trim_prefix("[").trim_suffix("]")
		if not counts.has(pawn_name):
			pawns.append(pawn_name)
		counts[pawn_name] = int(counts.get(pawn_name, 0)) + 1
	for index: int in pawns.size():
		if int(counts[pawns[index]]) > 1:
			pawns[index] = "%s ×%d" % [pawns[index], int(counts[pawns[index]])]  # 같은 기물은 묶는다
	var gear: String = "%s %s: %s | %s %s: %s" % [String.chr(0x1F3B2), L10n.t("판정 도구"), L10n.t(tool.display_name) if tool != null else "-",
		String.chr(0x265F), L10n.t("기물"), ", ".join(pawns)]
	return head + "\n" + gear


## 결과 화면의 원클릭 소감 투표 바: 질문 한 줄 + 버튼 4개. 누르면 바로 개발자 웹후크로 가고, 감사 문구로 바뀌어 다시 누를 수 없다.
## [딱 재밌어요!]가 아닌 버튼은 이어서 피드백/버그 제보 창을 띄워, 더 하고 싶은 말이 있으면 바로 적게 한다.
func _build_vote_bar() -> Control:
	var bar := PanelContainer.new()
	bar.name = "VoteBar"
	bar.add_theme_stylebox_override("panel", _style(Color(1, 1, 1, 0.06), Color("ffd43b"), 1, 12, 10, 8))
	var column := HBoxContainer.new()
	column.add_theme_constant_override("separation", 30)
	bar.add_child(column)
	var question: Label = _make_label("이번 판 어땠나요?", 16, COLOR_GOLD)
	question.name = "VoteQuestion"
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(question)
	var row := HBoxContainer.new()
	row.name = "VoteButtons"
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var tints: Array[Color] = [Color("e8590c"), Color("5f3dc4")]
	var choices: Array = MatchTelemetry.vote_choices()
	for index: int in choices.size():
		var choice: Array = choices[index]
		var button: Button = _make_button(str(choice[2]), Callable(), 16, tints[index % tints.size()])
		button.name = "Vote_%s" % choice[0]
		button.custom_minimum_size = Vector2(0, 38)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if choice[0] == &"unsure":
			button.pressed.connect(_open_vote_details.bind(bar, str(choice[1])))
		else:
			button.pressed.connect(_on_vote_pressed.bind(bar, str(choice[1]), false))
		row.add_child(button)
	return bar


## [잘 모르겠어요]: 같은 자리에 '어떤 부분이 아쉬웠나요?' 탭을 펼쳐 아쉬웠던 부분을 하나 더 고르게 한다 (고르면 함께 보낸다).
func _open_vote_details(bar: Control, unsure_text: String) -> void:
	if not is_instance_valid(bar) or bool(bar.get_meta("voted", false)):
		return
	var column: Node = bar.get_child(0)
	var old_row: Node = column.find_child("VoteButtons", false, false)
	if old_row != null:
		old_row.queue_free()
	(column.find_child("VoteQuestion", false, false) as Label).text = "어떤 부분이 아쉬웠나요? (하나만 골라 주세요)"
	var grid := GridContainer.new()  # 4종: 2 x 2
	grid.name = "VoteDetails"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	var tints: Array[Color] = [Color("1971c2"), Color("c2255c"), Color("5f3dc4"), Color("2b8a3e")]
	var details: Array = MatchTelemetry.vote_details()
	for index: int in details.size():
		var detail: Array = details[index]
		var button: Button = _make_button(str(detail[2]), Callable(), 14, tints[index % tints.size()])
		button.name = "Vote_%s" % detail[0]
		button.custom_minimum_size = Vector2(0, 32)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_vote_pressed.bind(bar, "%s → %s" % [unsure_text, str(detail[1])], false))
		grid.add_child(button)
	if bool(bar.get_meta("comic_report",false)):ResultComicReport.skin_vote_bar(bar)
	Sfx.play(&"ui_click")


func _on_vote_pressed(bar: Control, choice: String, ask_more: bool) -> void:
	if not is_instance_valid(bar) or bool(bar.get_meta("voted", false)):
		return
	bar.set_meta("voted", true)
	var seat: int = _telemetry_seat()
	var my_rank: int = state.rankings.find(seat) + 1 if seat != -1 and state != null else 0
	MatchTelemetry.report_vote(self, choice, "", my_rank, state.round_number if state != null else 0, _telemetry_mode(), behavior_report())
	if ask_more:
		_open_feedback("결과 화면 투표: %s" % choice, FeedbackModal.Kind.BALANCE, true)
	for child: Node in bar.get_children():
		child.queue_free()
	var thanks: Label = _make_label("소중한 의견 감사합니다!", 18, Color("69db7c"))
	thanks.name = "VoteThanks"
	thanks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(thanks)
	if bool(bar.get_meta("comic_report",false)):ResultComicReport.skin_vote_bar(bar)
	Sfx.play(&"card_get", -6.0)


var _last_reason: StringName = &""
## 판을 끝낸 결정적 순위 확정 (마지막 자동 순위·남은 컴퓨터 레이스 순위가 아닌 것): {player, rank, reason}.
var _decisive_rank: Dictionary = {}
## 결과 화면을 띄우기 전 [매치 종료] 브리핑 시간(초).
const END_BRIEF_SECONDS: float = 2.0


func _winner_reason_text() -> String:
	return VictoryChecker.reason_text(_last_reason)


func _close_result_overlay() -> void:
	if _result_overlay != null:
		_result_overlay.queue_free()
		_result_overlay = null


func _preview_pawn(pawn_id: int) -> void:
	_clear_highlight()
	if manager.current_state != TurnManager.State.PHASE_SELECT_PAWN or manager.move_queue.is_empty():
		return
	var pawn: PlayerPawn = state.get_pawn(pawn_id)
	if pawn == null or not _can_pick_now(pawn):
		return
	var plan: Dictionary = _pawn_move_plan(pawn)
	var path: Array[int] = plan["path"]
	_show_move_badge(path, plan)
	_show_destination_chips(destination_chips(pawn, plan), path)
	for index: int in path.size():
		var highlight: BoardSkin.Ring = _highlights[path[index]]
		highlight.visible = true
		highlight.border_width = 8.0 if index == path.size() - 1 else 5.0
	_hover_danger_tile = path.back() if not path.is_empty() else -1
	_refresh_danger_label()


## 도착 칸 위에 [기본 + 보너스… = 총 N칸 이동 (도착 N번 칸)] 배지를 띄운다: 왜 그만큼 가는지 이동 전에 보이게.
func _show_move_badge(path: Array[int], plan: Dictionary) -> void:
	if path.is_empty() or not _fx_on():
		return
	if _move_badge == null:
		_move_badge = PanelContainer.new()
		_move_badge.name = "MoveBreakdownBadge"
		_move_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_move_badge.z_index = 60
		_move_badge.add_theme_stylebox_override("panel", _style(Color(0.05, 0.07, 0.12, 0.94), COLOR_GOLD, 3, 12, 10, 6))
		_move_badge_label = _make_label("", MobileSupport.text_px(16), Color("fff3bf"))
		_move_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_move_badge_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_move_badge_label.add_theme_constant_override("outline_size", 4)
		_move_badge.add_child(_move_badge_label)
		add_child(_move_badge)
	var report: MoveReport = plan["report"]
	_move_badge_label.visible = false  # 글자 대신 [그림 + 글자] 줄을 쓴다 (이모지는 글꼴이 아니라 그림으로)
	var old_row: Node = _move_badge.get_node_or_null("MoveRow")
	if old_row != null:
		_move_badge.remove_child(old_row)
		old_row.queue_free()
	var formula: Dictionary = _roll_formula_for(manager.current_player_id(), int(plan["base"]))
	var base: int = int(formula.get("raw", plan["base"]))
	var text: String = move_breakdown_text(base, report.ability_notes, path.size(), path.back(), true, formula.get("terms", []))
	if plan.has("stop"):
		text += "  " + L10n.t(str(FORCED_STOP_TEXT.get(plan["stop"], "정지!")))  # UX-03
	var row: Control = EmojiText.build(text, MobileSupport.text_px(16), Color("fff3bf"), 4, Color.BLACK, 640.0)
	row.name = "MoveRow"
	_move_badge.add_child(row)
	_move_badge.reset_size()
	var anchor: Vector2 = _tile_center(path.back()) + Vector2(0.0, -58.0)
	var view: Vector2 = get_viewport_rect().size
	_move_badge.position = Vector2(clampf(anchor.x - _move_badge.size.x * 0.5, 8.0, view.x - _move_badge.size.x - 8.0), clampf(anchor.y - _move_badge.size.y, 8.0, view.y - _move_badge.size.y - 8.0))
	_move_badge.visible = true


var _dest_chip_row: HBoxContainer = null


## UX-13: 도착 칸 배지 바로 위의 고대비 칩 줄.
func _show_destination_chips(kinds: Array[StringName], path: Array[int]) -> void:
	if kinds.is_empty() or path.is_empty():
		return
	if _dest_chip_row == null:
		_dest_chip_row = HBoxContainer.new()
		_dest_chip_row.name = "DestinationChips"
		_dest_chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dest_chip_row.z_index = 61
		_dest_chip_row.add_theme_constant_override("separation", 6)
		add_child(_dest_chip_row)
	for child: Node in _dest_chip_row.get_children():
		_dest_chip_row.remove_child(child)
		child.queue_free()
	for kind: StringName in kinds:
		var chip: Label = _make_label("", MobileSupport.text_px(17), Color.WHITE)
		chip.name = "Dest_%s" % kind
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_style_dest_chip(chip, kind)
		(chip.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_left = 10.0
		(chip.get_theme_stylebox("normal") as StyleBoxFlat).content_margin_right = 10.0
		_dest_chip_row.add_child(chip)
	_dest_chip_row.reset_size()
	var spot: Rect2 = _move_badge.get_rect() if _move_badge != null and _move_badge.visible else Rect2(_tile_center(path.back()) - Vector2(0.0, 58.0), Vector2.ZERO)
	var room: Vector2 = get_viewport_rect().size
	var top: float = spot.position.y - _dest_chip_row.size.y - 4.0
	_dest_chip_row.position = Vector2(clampf(spot.get_center().x - _dest_chip_row.size.x * 0.5, 8.0, room.x - _dest_chip_row.size.x - 8.0), top if top >= 8.0 else spot.end.y + 4.0)
	_dest_chip_row.visible = true


## UX-01: 대기열 눈금(value)이 된 이번 차례 굴림의 식 (없으면 빈 사전 → 미리보기는 [기본 value]만).
func _roll_formula_for(player_id: int, value: int) -> Dictionary:
	for formula: Dictionary in _roll_formulas.get(player_id, []):
		if int(formula["total"]) == value and int(formula["serial"]) == state.turn_serial:  # 지난 차례의 식은 쓰지 않는다
			return formula
	return {}


func _clear_highlight() -> void:
	_auto_preview_pawn = -1
	if _dest_chip_row != null:
		_dest_chip_row.visible = false
	if _move_badge != null:
		_move_badge.visible = false
	for highlight: BoardSkin.Ring in _highlights.values():
		highlight.visible = false
		highlight.border_width = 3.0
	_board_hover_pawn = -1
	if _hover_danger_tile != -1:
		_hover_danger_tile = -1
		_refresh_danger_label()


# ---------------------------------------------------------------------------
# 엔진 이벤트 -> 화면/로그
# ---------------------------------------------------------------------------

func _on_phase_changed(new_state: TurnManager.State, _player_id: int, _limit: float) -> void:
	if new_state==TurnManager.State.PHASE_TURN_BEGIN:
		_take_out_serial += 1
		if not manager.is_stacking_throws(): _roll_turn_serial += 1
	if new_state == TurnManager.State.PHASE_TURN_BEGIN or new_state == TurnManager.State.PHASE_ROUND_START:
		_spotlight_turn = false  # 주목 구간은 한 턴 동안만
		sweep_oneshot_fx()  # 턴·라운드 경계: 수명이 지났는데 남은 일회성 연출 노드를 치운다
	if new_state != TurnManager.State.PHASE_ROUND_START:
		_close_augment_review()
		_draft_open = false
		_flush_draft_summary()
		_release_draft_deferred()
	_refresh_all()


## 연출을 증강 공개 뒤로 미뤄야 하는 때: 연출을 켠 판에서 드래프트 창이 열린 뒤(augment_offers를 받은 뒤)부터 드래프트가 끝날 때까지.
## 라운드 시작 상태(PHASE_ROUND_START)만 보면, 라운드 마지막 턴의 처치·NPC 페이즈처럼 드래프트 전에 일어난 일의 연출까지
## 드래프트 공개 뒤로 밀려 [증강 선택 -> 처치 -> 다음 라운드] 순서로 보였다.
func _draft_in_progress() -> bool:
	return _draft_open and _fx_on() and manager != null and manager.current_state == TurnManager.State.PHASE_ROUND_START and not manager.is_game_over


## 드래프트가 끝났다: 미뤄 둔 효과 연출을 [선택한 증강] 공개 카드 뒤에 차례로 세운다.
func _release_draft_deferred() -> void:
	if _draft_deferred.is_empty():
		return
	var batch: Array[Dictionary] = _draft_deferred.duplicate()
	_draft_deferred.clear()
	_enqueue_batch(batch)


## 드래프트 중 엔진이 낸 변화를 모아 둔다 (방금 고른 증강이 초증강이면 그 연출이 무엇을 보여 줄지 정한다).
func _note_super(change: Dictionary) -> void:
	if _draft_in_progress():
		_super_changes.append(change)


## 초증강을 골랐다: 그 선택이 만든 연출 단계들 바로 앞에 전용 보드 연출을 끼운다 (모두 [선택한 증강] 공개 뒤에 재생된다).
## 그 연출이 처치 장면을 직접 보여 주는 초증강은 늦게 붙는 처치 단계를 미리 빼낸다 (같은 장면이 두 번 나오지 않게).
func _on_super_picked(player_id: int, augment_id: StringName, details: Dictionary = {}) -> void:
	var definition: AugmentDef = AugmentRegistry.get_def(augment_id)
	if definition == null or definition.category != GameEnums.AugmentCategory.SUPER_GAMBLE or _super_fx == null or not _draft_in_progress():
		return
	var effect: StringName = definition.payload
	if not SuperFX.handles(effect):
		return
	var changes: Array[Dictionary] = []
	for change: Dictionary in _super_changes:
		changes.append(change.duplicate(true))
	if not details.is_empty():
		var pick_details := details.duplicate()
		pick_details["kind"] = "status_pick"
		changes.append(pick_details)
	if effect==SuperAugments.RAID:
		# Synchronize the real reserved deliveries with each successful snatch.
		# Returned cards (full recipient hand) are restorations, not new rewards.
		var rewards: Array[Dictionary] = []
		var retained: Array[Dictionary] = []
		for entry: Dictionary in _draft_deferred:
			if int(entry.get("pick",-1))!=_pick_serial or not entry.has("draw_job"):
				retained.append(entry)
				continue
			var job: Dictionary = entry.draw_job
			if int(job.player)==player_id:
				rewards.append(job.duplicate(true))
			elif int(job.source)==int(job.player):
				if bool(job.local) and _draw_fx!=null:
					_draw_fx.release(int(job.player))
			else:
				retained.append(entry)
		_draft_deferred = retained
		changes.append({"kind":"raid_rewards","jobs":rewards})
	if effect==SuperAugments.BAKERY:
		var tile := BoardSpec.bakery_tiles[0] if not BoardSpec.bakery_tiles.is_empty() else -1
		var jumper := -1
		for change: Dictionary in changes:
			if change.get("kind")=="teleport" and int(change.get("tile",-1))==tile:
				var pawn: PlayerPawn = state.get_pawn(int(change.pawn))
				if pawn!=null and pawn.owner_id==player_id:
					jumper = pawn.entity_id
		var rewards: Array[Dictionary] = []
		var retained: Array[Dictionary] = []
		for entry: Dictionary in _draft_deferred:
			if int(entry.get("pick",-1))==_pick_serial:
				if entry.has("draw_job") and int(entry.draw_job.player)==player_id:
					rewards.append(entry.draw_job.duplicate(true))
					continue
				if jumper!=-1 and int(entry.get("pawn",-1))==jumper and (entry.step as Callable).get_method() in [&"_play_warp_glide",&"_stage_warp"]:
					continue  # The bakery stage owns this exact launch, once.
			retained.append(entry)
		_draft_deferred = retained
		var position := _pawn_position_at(state.get_pawn(jumper),tile) if jumper!=-1 else _tile_center(tile) if tile>=0 else Vector2.ZERO
		changes.append({"kind":"bakery_scene","tile":tile,"pawn":jumper,"position":position,"jobs":rewards})
	if effect==SuperAugments.MINEFIELD:
		# This stage owns the same pick's mine reveals; don't replay generic trap FX.
		var mine_tiles: Array[int] = []
		for change: Dictionary in changes:
			if change.get("kind")=="place" and change.get("id")=="TRP_03":
				mine_tiles.append(int(change.tile))
		_draft_deferred = _draft_deferred.filter(func(entry: Dictionary) -> bool:
			return not (int(entry.get("pick",-1))==_pick_serial and mine_tiles.has(int(entry.get("trap_tile",-1)))))
	if effect==SuperAugments.CASTLING:
		# Preserve this pick's permutation if another drafted augment changes it later.
		var poses: Array[Dictionary] = []
		for pawn: PlayerPawn in SuperAugments.board_leaders(state):
			poses.append({"pawn":pawn.entity_id,"tile":pawn.current_tile_idx,"position":_pawn_position(pawn)})
		changes.append({"kind":"castling_pose","pawns":poses})
	if effect==SuperAugments.REDISTRIBUTE:
		# Capture this pick's targets now, before another selected augment changes them.
		var poses: Array[Dictionary] = []
		for pawn: PlayerPawn in state.pawns:
			if pawn.owner_id in state.active_players(state.player_ids):
				poses.append({"pawn":pawn.entity_id,"tile":pawn.current_tile_idx,"position":_pawn_position(pawn),"visible":pawn.has_left_start and not pawn.is_finished and pawn.carrier==null})
		changes.append({"kind":"redistribution_pose","pawns":poses})
	if effect in [SuperAugments.FLIP, SuperAugments.SNIPER, SuperAugments.DEVIL]:
		var sniper_target := -1
		for change: Dictionary in changes:
			if change["kind"] == "start":
				if effect==SuperAugments.SNIPER:
					if sniper_target!=-1:
						continue  # Other real ejections retain their own queued visuals.
					sniper_target = int(change.pawn)
					var target_view: Node2D = _pawn_views.get(sniper_target)
					change["position"] = target_view.position if target_view!=null else Vector2.ZERO
				_take_late_steps_for(int(change["pawn"]))
				if effect==SuperAugments.DEVIL:
					var offering: PlayerPawn = state.get_pawn(int(change.pawn))
					change["rest_position"] = _pawn_position(offering)
					change["rest_visible"] = offering.has_left_start and not offering.is_finished and offering.carrier==null
	var hidden_key: String = "%d:%s" % [player_id, effect]
	_super_hidden[hidden_key] = true  # 지속 표시(불꽃 테두리·발밑 고리)는 연출이 나올 때 켠다
	var serial: int = _pick_serial
	var step: Callable = func() -> void:
		var generation: int = _fx_generation
		# The contract pays out only after its offering reaches the player's profile.
		if effect not in [SuperAugments.DEVIL, SuperAugments.GAMBLER] and not SuperFX.is_status_effect(effect):
			_super_hidden.erase(hidden_key)
		await _super_fx.play(effect, player_id, changes)
		if generation != _fx_generation:
			return
		if SuperFX.is_status_effect(effect):
			_reveal_super_status(player_id, effect)
		else:
			_super_hidden.erase(hidden_key)
			_refresh_super_marks()
	var at: int = _draft_deferred.size()
	for index: int in _draft_deferred.size():
		if int(_draft_deferred[index].get("pick", -1)) == serial:
			at = index
			break
	_draft_deferred.insert(at, {"step": step, "pawn": -1, "pick": serial})


## 초증강 연출이 아직 나오지 않아 지속 표시를 숨겨 둔 것 ("플레이어:초증강").
var _super_hidden: Dictionary = {}


func _super_mark_pending(player_id: int, effect: StringName) -> bool:
	return _super_hidden.has("%d:%s" % [player_id, effect])


func _blind_board_visible() -> bool:
	if not SuperStatus.blind_active(state):
		return false
	for player_id: int in _player_ids:
		if _super_mark_pending(player_id, SuperAugments.BLIND_CITY):
			return false
	return true


func _visible_agitation_targets() -> Dictionary:
	var targets: Dictionary = {}
	for entry: Dictionary in SuperStatus.active_agitations(state):
		if not _super_mark_pending(int(entry["by"]), SuperAugments.AGITATE):
			targets[int(entry["target"])] = true
	return targets


func _reveal_super_status(player_id: int, effect: StringName) -> void:
	if not _super_hidden.erase("%d:%s" % [player_id, effect]):
		return
	_refresh_pawns()
	if effect == SuperAugments.BLIND_CITY:
		_refresh_tiles()
	if effect in [SuperAugments.BLIND_CITY, SuperAugments.AGITATE]:
		_refresh_super_marks()


## 지속 표시: 악마의 계약(보라/붉은 불꽃 테두리, 게임 끝까지)·도박사의 영혼(황금 불꽃, 그 라운드)·강제 연대책임(묶인 두 말 발밑 붉은 고리).
func _refresh_super_marks() -> void:
	if state == null:
		return
	var agitation_targets: Dictionary = _visible_agitation_targets()
	if _dock_agitation_mark != null:
		_dock_agitation_mark.visible = agitation_targets.has(local_player_id)
		if _dock_agitation_mark.visible:
			_pawn_bar.move_child(_dock_agitation_mark, -1)
	for player_id: int in _player_ids:
		if not _profiles.has(player_id):
			continue
		_profiles[player_id]["agitation_mark"].visible = agitation_targets.has(player_id)
		SuperFX.set_flame(_profiles[player_id]["panel"], "SuperFlame", _flame_colors(player_id),true,_buff_outline_effects(player_id))
	var shown: int = int(_tool_board_key.get_slice(":", 0)) if _tool_board_key != "" else -1
	SuperFX.set_flame(_tool_board, "SuperFlame", _flame_colors(shown) if shown != -1 else [] as Array[Color],false,_buff_outline_effects(shown))
	var blind_board: bool = _blind_board_visible()
	for pawn: PlayerPawn in state.pawns:
		var view: Node2D = _pawn_views.get(pawn.entity_id)
		if view != null:
			var bonded: bool = _fx_on() and not blind_board and state.bonds.has(pawn.entity_id) and not _super_hidden.has("%d:%s" % [pawn.owner_id, SuperAugments.GUARANTEE])
			SuperFX.set_bond_ring(view, bonded)


## 이 플레이어를 감쌀 불꽃 색 (없으면 빈 배열).
func _buff_outline_effects(player_id:int) -> int:
	if not _fx_on() or state == null or player_id == -1:
		return 0
	var flags:int=0
	var volt:int=int(state.utility_move_plus.get(player_id,0))
	if volt>0:flags|=SuperFX.BUFF_VOLT
	# Both sources share the total bonus. Subtract the recorded utility stacks.
	if int(state.permanent_roll_bonus.get(player_id,0))-volt>0 and not _super_hidden.has("%d:%s" % [player_id,SuperAugments.DEVIL]):
		flags|=SuperFX.BUFF_DEVIL
	if int(state.gambler_round.get(player_id, -1)) == state.round_number and not _super_hidden.has("%d:%s" % [player_id, SuperAugments.GAMBLER]):
		flags|=SuperFX.BUFF_GAMBLER
	return flags

func _flame_colors(player_id: int) -> Array[Color]:
	var colors:Array[Color]=[]
	var flags:int=_buff_outline_effects(player_id)
	if flags&SuperFX.BUFF_DEVIL:colors.append_array([Color("9c36b5"),Color("e03131")])
	if flags&SuperFX.BUFF_GAMBLER:colors.append_array([Color("dc1429"),Color("ff5329")])
	if flags&SuperFX.BUFF_VOLT:colors.append_array([Color("2979ff"),Color("8eeaff")])
	return colors


## 도박사의 영혼이 이번 굴림을 바꿨다: 주사위 위에 x배수! 또는 그을린 과열 연기.
func _gambler_result_busy() -> bool:
	var result_fx: Node2D = get_node_or_null("GamblerResult")
	return result_fx!=null and not result_fx._complete and result_fx.generation==_fx_generation

func _show_gambler_flash(player_id: int, tool_id: StringName = &"") -> void:
	if not _gambler_flash.has(player_id):
		return
	var raw: Variant = _gambler_flash[player_id]
	var details: Dictionary = raw if raw is Dictionary else {"multiplier":int(raw)}
	var multiplier: int = int(details.multiplier)
	_gambler_flash.erase(player_id)
	if not _fx_on() or _super_fx == null:
		return
	var target: Control = _presenter if _presenter.visible else _stage_for(tool_id)
	if target!=null and not target.is_visible_in_tree():
		target = null
	var at: Vector2 = target.get_global_rect().get_center() if target!=null else get_global_transform()*_board_center()
	if target==_presenter and _presenter.tossing and is_instance_valid(_presenter._toss_view):
		at = _presenter._toss_view.get_global_rect().get_center()
	var caption := "%d칸" % int(details.get("to",0)) if multiplier>0 and details.has("to") else ("×%d" % multiplier if multiplier>0 else "과열! 0칸")
	if target==_presenter:
		_presenter.hold_augmented_result(SuperFX.GAMBLER_STAGE.RESULT_TIME*_motion_pace(),caption)
	if multiplier > 0:
		_super_fx.gambler_boost(at,multiplier,details,target)
	else:
		_profile_react(player_id,false)
		_super_fx.gambler_overheat(at,target,details)


## 이번 라운드에 모두가 고른 증강을 선택 카드 그림 그대로 한 줄에 나란히 공개한다.
func _flush_draft_summary() -> void:
	if _draft_summary.is_empty():
		return
	var row: HBoxContainer = _take_draft_summary_row()
	_announce(tr_ui("draft.reveal_tag"), tr_ui("draft.reveal"), "", Color("ffa94d"), row, 1.8)


## 모아 둔 증강 선택을 기록에 남기고, 고른 증강 카드를 한 줄로 늘어놓은 줄을 만든다 (모은 목록은 비운다).
func _take_draft_summary_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_scale: float = 0.6 if _draft_summary.size() > 2 else 0.8
	for entry: Dictionary in _draft_summary:
		var picked_id: StringName = entry["augment"]
		var picked_def: AugmentDef = AugmentRegistry.get_def(picked_id)
		var line: String = "%s 선택!" % _bq(picked_def.display_name)  # 초증강 이름에는 이미 [초증강]이 붙어 있다
		# 범용 보급·카드 패키지는 무엇이 무엇으로 바뀌었는지, 어떤 카드를 받았는지까지 남긴다
		if picked_def.category == GameEnums.AugmentCategory.UTILITY or picked_def.category == GameEnums.AugmentCategory.CARD_PACKAGE:
			line += " " + str(entry.get("text", ""))
		_record(int(entry["player"]), line, "증강", false, true)  # 고른 증강이 화면(확인 창·공개 카드)에 나오는 바로 그 순간에 적는다
	for entry: Dictionary in _draft_summary:
		var player_id: int = int(entry["player"])
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var who: Label = _make_label("P%d  %s" % [player_id, _player_name(player_id)], 18, PLAYER_COLORS[player_id].lightened(0.35))
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		who.add_theme_constant_override("outline_size", 4)
		who.add_theme_color_override("font_outline_color", Color("0d1018"))
		column.add_child(who)
		var holder := Control.new()
		holder.custom_minimum_size = AUGMENT_CARD_SIZE * card_scale
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var reveal_info: Dictionary = _augment_card_info(AugmentRegistry.get_def(entry["augment"]), player_id)
		reveal_info["detail"] = ""  # 1.3.1 글 줄이기: 공개 카드는 작게 줄어 족보표 같은 작은 글씨는 읽히지 않는다 (이름·칸 범위만)
		var card: Button = _make_augment_card(reveal_info, Callable())
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.pivot_offset = Vector2.ZERO
		card.scale = Vector2.ONE * card_scale
		holder.add_child(card)
		column.add_child(holder)
		row.add_child(column)
	_draft_summary.clear()
	return row


## 증강 확인 단계: [선택한 증강]을 모두에게 보여 주고, 다들 [확인]을 누르면(봇은 바로, 시간이 다 되면 자동) 라운드를 시작한다.
var _review_overlay: Control = null
var _review_chips: Dictionary = {}
var _review_button: Button = null
var _review_bar: ColorRect = null


const TOUCH_REVIEW_SCALE: float = 1.4


func _show_augment_review(players: Array) -> void:
	_close_augment_review()
	if _draft_summary.is_empty():
		return
	Sfx.play(&"review_open")
	_review_overlay = _new_overlay(0.78)
	_review_overlay.name = "AugmentReview"
	_review_overlay.z_index = 45
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_review_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color("101626"), Color("ffa94d"), 4, 18, 24, 18))
	center.add_child(panel)
	MobileSupport.fit_touch_scale(panel, TOUCH_REVIEW_SCALE)  # 폰: 증강 카드 글씨가 읽히게 화면 안에서 키운다
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var title: Label = _make_label(tr_ui("draft.reveal"), 30, Color("ffd8a8"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 6)
	title.add_theme_color_override("font_outline_color", Color("3d1f00"))
	box.add_child(title)
	var row: HBoxContainer = _take_draft_summary_row()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	# 누가 확인했는지: 이름 칩이 확인하면 그 사람 색으로 켜진다
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 10)
	box.add_child(chips)
	_review_chips.clear()
	for player_id: int in players:
		var chip := PanelContainer.new()
		chip.name = "ReviewChip%d" % player_id
		chip.pivot_offset = Vector2(60, 16)
		var chip_label: Label = _make_label(_player_name(player_id), 16, Color("ced4da"))
		chip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		chip_label.custom_minimum_size = Vector2(110, 0)
		chip.add_child(chip_label)
		chips.add_child(chip)
		_review_chips[player_id] = chip
		_paint_review_chip(player_id, false)
	var track := Control.new()
	track.custom_minimum_size = Vector2(0, 5)
	_review_bar = ColorRect.new()
	_review_bar.color = Color("ffa94d")
	track.add_child(_review_bar)
	box.add_child(track)
	_review_button = _make_button("확인", _on_review_confirm, 22, Color("2b8a3e"))
	_review_button.name = "ReviewConfirm"
	_review_button.custom_minimum_size = Vector2(260, 54)
	_review_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_review_button)
	add_child(_review_overlay)
	_set_draft_backdrop_hidden(true)  # 공개 창이 뜨면 프레임이 약 55ms 늘었다: 뒤의 보드는 그리지 않는다
	_refresh_review_button()


func _paint_review_chip(player_id: int, done: bool) -> void:
	var chip: PanelContainer = _review_chips.get(player_id)
	if chip == null:
		return
	var color: Color = PLAYER_COLORS.get(player_id, Color.WHITE)
	chip.add_theme_stylebox_override("panel", _style(color.darkened(0.15) if done else Color("1b2030"), color.lightened(0.35) if done else Color("495057"), 2, 16, 6, 6))
	(chip.get_child(0) as Label).add_theme_color_override("font_color", Color.WHITE if done else Color("868e96"))
	if done and _fx_on():
		chip.scale = Vector2(1.25, 1.25)
		chip.create_tween().tween_property(chip, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 이 화면에서 대신 [확인]을 눌러 줄 사람들: 온라인·AI 대전은 나, 같은 화면 대전(핫시트)은 봇이 아닌 모두.
func _review_local_players() -> Array[int]:
	var result: Array[int] = []
	for player_id: int in manager.review_waiting_for():
		if net != null or ai_mode:
			if player_id == local_player_id:
				result.append(player_id)
		elif not _bot.is_bot(player_id):
			result.append(player_id)
	return result


func _on_review_confirm() -> void:
	Sfx.play(&"review_confirm")
	for player_id: int in _review_local_players():
		manager.act(&"review_done", {"player_id": player_id})
	_refresh_review_button()


func _refresh_review_button() -> void:
	if _review_button == null or not is_instance_valid(_review_button):
		return
	var mine: bool = not _review_local_players().is_empty()
	_review_button.disabled = not mine
	_review_button.text = "확인" if mine else "다른 플레이어를 기다리는 중"


func _close_augment_review() -> void:
	if _review_overlay != null and is_instance_valid(_review_overlay):
		_review_overlay.queue_free()
	_review_overlay = null
	_review_button = null
	_review_bar = null
	_review_chips.clear()
	_set_draft_backdrop_hidden(false)


func _on_action_rejected(player_id: int, action: StringName, reason: StringName) -> void:
	if net != null and (player_id != local_player_id or String(action).begins_with("__")):
		return  # 온라인: 내 행동이 거부됐을 때만 알린다 (다른 사람의 거부나 늦은 타임아웃은 조용히 넘어간다)
	if action in [&"roll", &"stop"] and _choice_overlay is V140DirectControl and not (_choice_overlay as V140DirectControl).revealing:
		_close_choice()
	_log_line("P%d %s 거부: %s" % [player_id, action, REJECT_REASONS.get(reason, str(reason))], Color("ff8787"))
	if action == &"play_card" and (player_id == local_player_id or not (ai_mode or net != null)) and not _is_bot_turn():
		_show_center_banner("카드를 쓸 수 없습니다: %s" % REJECT_REASONS.get(reason, str(reason)), Color("ff8787"))
	if action == &"reroll_augment":
		_mark_reroll_refused(reason)


## 리롤이 거절되면 그 버튼에 이유를 적고 잠근다 (아무 반응 없이 눌리기만 하던 버그).
func _mark_reroll_refused(reason: StringName) -> void:
	if _last_reroll_index < 0 or _last_reroll_index >= _draft_reroll_buttons.size():
		return
	var button: Button = _draft_reroll_buttons[_last_reroll_index]
	if not is_instance_valid(button):
		return
	match reason:
		&"no_candidate": button.text = "바꿀 증강이 없음"
		&"reroll_used": button.text = "리롤 완료"
		_: button.text = "지금은 리롤할 수 없음"
	button.disabled = true
	Sfx.play(&"bad", -6.0)


func _on_turn_order_reversed(new_direction: int) -> void:
	_log_line("[리버스] UDO 리버스! 턴 방향이 %s이 되었습니다." % ("정방향" if new_direction == 1 else "역방향"), Color("ffd43b"))
	_refresh_all()


func _on_game_over(winner_id: int, reason: StringName) -> void:
	_last_reason = reason
	if _warmup != null:
		_warmup.clear()  # 판이 끝나면 미리 그려 둔 도구 화면을 지운다
	if _presenter != null:
		_presenter.release_views()
	_close_choice()
	_close_zoom()
	_close_reaction_popup()
	if not _fx_on():
		Sfx.play(&"win")  # 연출을 켠 판은 결과 창의 1등 공개 때 우승 팡파르를 낸다 (지금 내면 졸업 팡파르와 겹친다)
	for player_id: int in _player_ids:
		_avatar_react(player_id, AvatarSlot.Emotion.CHEER if player_id == winner_id else AvatarSlot.Emotion.SAD, 0.0, true)
	_log_line("[승리] P%d 승리! - %s" % [winner_id, VictoryChecker.reason_text(reason)], PLAYER_COLORS[winner_id])
	_record(winner_id, "★ 게임 종료! (%s)" % _bb(VictoryChecker.reason_text(reason)))
	_close_draft_overlay()
	_cancel_tile_pick()
	if not _fx_on():
		_show_result_overlay()
		_refresh_all()
		return
	# 갑자기 결과 창으로 넘어가지 않게: 남은 연출이 끝난 뒤 [매치 종료] 사유를 1.5초 브리핑하고 결과 창을 띄운다.
	# 그 전까지는 화면 갱신(_refresh_overlays)이 결과 창을 먼저 띄우지 않는다.
	_result_hold = true
	var reason_line: String = match_end_reason()
	var tint: Color = PLAYER_COLORS.get(int(_decisive_rank.get("player", winner_id)), Color("ffd43b"))
	_enqueue_late(func() -> void:
		_announce_now("매치 종료", "[매치 종료!]", reason_line, tint, null, END_BRIEF_SECONDS)
		await get_tree().create_timer(END_BRIEF_SECONDS).timeout
		# 브리핑 카드의 퇴장 연출까지 끝난 뒤에 결과 창을 띄운다 (카드가 결과 창 위에 겹쳐 남지 않게, 최대 3초)
		var waited: float = 0.0
		while is_inside_tree() and _announcer != null and _announcer.holding() and waited < 3.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
		_show_result_after_queue())
	# 안전장치: 남은 연출이 어떤 이유로든 멈춰도 결과 창은 반드시 뜬다 (연출이 끝난 채 조용하거나 RESULT_WATCHDOG_SECONDS가 지나면)
	_result_watchdog(Time.get_ticks_msec(), 0)
	_refresh_all()


## 결과 창을 띄운다. 브리핑 뒤에 들어온 연출(졸업 배너 등)이 큐에 남아 있으면 그 뒤로 한 번 더 미룬다 (결과 창이 정리 연출을 덮지 않게).
func _show_result_after_queue() -> void:
	if manager == null or not manager.is_game_over or _result_overlay != null:
		return
	if not _presentation_queue.is_empty():
		enqueue_step(_show_result_after_queue, -1, false)
		return
	_show_result_overlay()
	_refresh_all()


## 결과 창 안전장치: 1초마다 확인한다. 연출·알림이 3초 연속 조용하거나 RESULT_WATCHDOG_SECONDS가 지나면 결과 창을 띄운다.
const RESULT_WATCHDOG_SECONDS: float = 30.0


func _result_watchdog(started_msec: int, quiet_seconds: int) -> void:
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		if not is_inside_tree() or manager == null or not manager.is_game_over or _result_overlay != null:
			return
		var busy: bool = _presentation_active() or _ui_busy() or (_announcer != null and _announcer.holding())
		var quiet: int = 0 if busy else quiet_seconds + 1
		if quiet >= 3 or Time.get_ticks_msec() - started_msec >= int(RESULT_WATCHDOG_SECONDS * 1000.0):
			_show_result_overlay()
			_refresh_all()
		else:
			_result_watchdog(started_msec, quiet))


## 판을 끝낸 결정적 사유 한 줄: "에르핀님이 '투기장의 지배자(적 말을 6회 처치)' 법전을 달성하여 1위로 졸업했습니다!"
## 남은 컴퓨터를 레이스 순으로 매기거나 마지막 한 명을 꼴찌로 매긴 것은 사유가 아니다: 그 직전의 졸업을 쓴다.
func match_end_reason() -> String:
	var entry: Dictionary = _decisive_rank
	if entry.is_empty() and state != null and not state.rankings.is_empty():
		var first: int = state.rankings[0]
		entry = {"player": first, "rank": 1, "reason": state.rank_reasons.get(first, _last_reason)}
	if entry.is_empty():
		return VictoryChecker.reason_text(_last_reason)
	var who: String = _player_name(int(entry["player"]))
	var reason: StringName = entry["reason"]
	if LawRegistry.ALL_IDS.has(String(reason)):
		var law: LawResource = LawRegistry.create(String(reason))
		return "%s님이 '%s(%s)' 법전을 달성하여 %d위로 졸업했습니다!" % [who, law.law_name, law.description, int(entry["rank"])]
	return "%s님이 말 4개를 모두 완주하여 %d위로 졸업했습니다!" % [who, int(entry["rank"])]


func _ui_busy() -> bool:
	if _counter_gate_waiting and manager != null and manager.counter_pending():
		return false  # 처치 연출이 방어 결정을 기다리는 중: 봇·사람이 방어 카드를 고를 수 있어야 한다
	if _fx_on() and _draw_fx != null and _draw_fx.busy():
		return true
	return _turn_banner_pending() or _intro_blocks() or _presentation_active() or _fx_busy or _gambler_result_busy() or (_capture_cutin != null and _capture_cutin.busy()) or _aim_pawn != -1 or (_announcer != null and _announcer.holding()) or Time.get_ticks_msec() < _beat_until_msec or (_fx_on() and Time.get_ticks_msec() < _fx_until_msec)


## 지금부터 ms밀리초 뒤의 시각 (Time.get_ticks_msec 기준). 배속(Engine.time_scale)만큼 짧아진다: 트윈·타이머와 같은 빠르기로 풀린다.
func _msec_from_now(ms: float) -> int:
	return Time.get_ticks_msec() + int(ms / maxf(Engine.time_scale, 0.01))


## 행동이 끝난 뒤 잠깐(초) 입력과 봇 행동을 멈춰, 플레이어가 방금 일어난 일을 알아볼 틈을 준다.
func _start_beat(seconds: float) -> void:
	if instant_roll_for_test or not pacing_enabled or seconds <= 0.0:
		return
	_beat_until_msec = maxi(_beat_until_msec, _msec_from_now(seconds * _pace() * 1000.0))
	get_tree().create_timer(seconds * _pace() + 0.02).timeout.connect(func() -> void:
		if manager != null and state != null:
			_refresh_all())


## blocking=false: 띄워만 두는 안내(차례·라운드·휴식 등). 굴림·이동·봇은 이 알림을 기다리지 않고 바로 이어진다 (_announce_soft).
## stamp를 주면 도장 알림 (EventAnnouncer.announce): 문장 대신 headline 한 마디가 크게 찍힌다.
func _announce(tag: String, headline: String, body: String, color: Color, extra: Control = null, duration: float = 1.5, blocking: bool = true, stamp: Dictionary = {}) -> int:
	if _announcer == null:
		if extra != null:
			extra.free()
		return -1
	# A queued preview is owned immediately; cancelling the queue must not
	# strand an unattached card tree or leave it counted as an orphan.
	if _fx_on() and (_presentation_active() or (_draw_fx != null and _draw_fx.busy())):
		if extra != null:
			if not is_instance_valid(_announcement_extras):
				_announcement_extras = Node.new()
				_announcement_extras.name = "PendingAnnouncementExtras"
				add_child(_announcement_extras)
			_announcement_extras.add_child(extra)
			extra.hide()
		enqueue_step(func() -> void:
			if is_instance_valid(extra):
				_announcement_extras.remove_child(extra)
				extra.show()
			_announce_now(tag, headline, body, color, extra, duration, blocking, stamp))
		return -1
	return _announce_now(tag, headline, body, color, extra, duration, blocking, stamp)


## 차례 배너가 늦었는가: 굴림 연출 중이거나, 굴리기 전 단계(턴 시작·굴리기 대기)를 이미 지났다.
func _turn_banner_stale() -> bool:
	if _fx_busy or manager == null:
		return _fx_busy
	return manager.current_state != TurnManager.State.PHASE_TURN_BEGIN and manager.current_state != TurnManager.State.PHASE_ROLL_WAIT


## 띄워만 두는 안내 (Fire-and-Forget): 처치 컷인·결투·방어 선택 같은 중요한 장면이 아닌 일반 안내 배너.
func _announce_soft(tag: String, headline: String, body: String, color: Color, extra: Control = null, duration: float = 1.5, stamp: Dictionary = {}) -> int:
	return _announce(tag, headline, body, color, extra, duration, false, stamp)


func _announce_now(tag: String, headline: String, body: String, color: Color, extra: Control = null, duration: float = 1.5, blocking: bool = true, stamp: Dictionary = {}) -> int:
	if _announcer == null:
		return -1
	if tag == "턴" and _turn_banner_stale():
		if extra != null:
			extra.free()
		return -1  # 연출 큐에서 차례가 늦게 돌아왔다: 이미 굴렸거나 다음 단계로 넘어갔으면 차례 배너는 띄우지 않는다
	_announcer.instant = instant_roll_for_test
	var hold: float = duration * _pace()
	if extra!=null:hold=maxf(hold,float(extra.get_meta("minimum_notice_seconds",0.0)))
	if tag != "턴" and pacing_enabled and not instant_roll_for_test:
		hold = maxf(hold, announce_reading_seconds(headline, body, stamp))  # 2026-11 납득 보강: 적어도 읽을 시간만큼은 띄운다
		hold = maxf(hold, stamp_min_hold(stamp))  # 1배속 최소 시간: 카드 발동! 같은 도장 알림은 컴퓨터 차례(터보)에도 줄지 않는다. 배속은 Engine.time_scale이 줄인다
	var serial: int = _announcer.announce(tag, headline, body, color, extra, hold, blocking, stamp)
	if _announcer.active:
		_refresh_controls()
	return serial


## 도장 알림(카드 발동!·공격!·함정 발동!·필살기 발동! 등)의 1배속 최소 표시 시간(초, 게임 시간). 2026-11 제보: "너무 빨리 지나가 인지가 안 된다".
## 게임 시간이라 [배속 2x·3x]를 걸면 그만큼 짧아져 평소처럼 넘길 수 있다. 짧게 스치는 알림(라운드 표지·강화 성공)과 읽는 시간이 따로 정해진 알림은 제외.
const STAMP_MIN_SECONDS: float = 1.8
const STAMP_QUICK_KEYS: Array[String] = ["round", "draft_open", "hammer_up", "law_added", "siege_armed", "siege_broken"]
static func stamp_min_hold(stamp: Dictionary) -> float:
	if not stamp.has("key") or STAMP_QUICK_KEYS.has(str(stamp["key"])):
		return 0.0
	return STAMP_MIN_SECONDS


## 알림을 읽는 데 필요한 최소 시간(초): 큰 글(또는 도장 한 마디 + 부제) + 본문. 상한 ANNOUNCE_READ_MAX.
const ANNOUNCE_READ_MAX: float = 2.6
static func announce_reading_seconds(headline: String, body: String, stamp: Dictionary = {}) -> float:
	var text: String = headline + " " + body + " " + str(stamp.get("sub", ""))
	return minf(EventCaption.reading_seconds(text), ANNOUNCE_READ_MAX)


## 알림 카드가 끝난 직후 말 움직임 연출이 이어지도록 이 카드를 [문]으로 등록한다 (카드가 보드를 가리는 동안에는 말이 먼저 움직이지 않는다).
func _announce_gate(tag: String, headline: String, body: String, color: Color, extra: Control = null, duration: float = 1.5, stamp: Dictionary = {}) -> void:
	var serial: int = _announce(tag, headline, body, color, extra, minf(duration, GATE_MAX_SECONDS), true, stamp)
	if serial >= 0 and _fx_on():
		_fx_gates.append(serial)
		_fx_gate_open = false


## 새 교칙이 제정되면 중앙에 법전(펼친 책)을 띄워 어떤 교칙·특수 승리가 들어왔는지 그림과 글로 직접 보여 준다.
func _announce_law_added(new_law: LawResource, removed_law: LawResource) -> void:
	var body: String = ""  # 1.3.1 글 줄이기: 밀려난 교칙은 기록에만 (법전 그림이 새 교칙을 보여 준다)
	_announce("법전 개정", "법전 개정!", body, COLOR_GOLD, _make_law_book(new_law), 3.4, true, {"key": "law_added", "extra_below": true, "cinematic": true})


## 펼친 법전: 왼쪽 쪽에는 교칙 그림, 오른쪽 쪽에는 새 교칙 이름·승리 조건, 아래 띠에는 지금 법전에 실린 교칙들이 적힌다.
func _make_law_book(new_law: LawResource) -> Control:
	var book := preload("res://scenes/law_book_view.gd").new()
	# 왼쪽 쪽: 그림 + 이 교칙이 어떤 종류인지
	var left_box := VBoxContainer.new()
	left_box.alignment = BoxContainer.ALIGNMENT_CENTER
	left_box.add_theme_constant_override("separation", 7)
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var law_art: Texture2D = AugmentArt.load_first(AugmentArt.law_candidates(new_law.law_id))
	if law_art != null:
		var art := TextureRect.new()
		art.name = "LawIllustration"
		art.texture = law_art
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(0, 154)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left_box.add_child(art)
	var kind: String = "특수 승리" if VictoryLaw.is_victory_id(new_law.law_id) else "교칙"
	var kind_label := _make_label(kind, 15, Color("a61e1e") if kind == "특수 승리" else Color("5c3a00"))
	kind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kind_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.add_child(kind_label)
	# 오른쪽 쪽: 이름 + 설명
	var right_box := VBoxContainer.new()
	right_box.alignment = BoxContainer.ALIGNMENT_CENTER
	right_box.add_theme_constant_override("separation", 6)
	right_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var new_tag := _make_label("NEW", 13, Color("ffffff"))
	new_tag.add_theme_stylebox_override("normal", _style(Color("c92a2a"), Color("7a1212"), 1, 6, 0, 2))
	new_tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	new_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(new_tag)
	var title := _make_label(new_law.law_name, 23, Color("3b2a00"))
	title.name = "LawTitle"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(title)
	var description := _make_label(new_law.description, 20, Color("4a3418"))
	description.name = "LawCondition"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_box.add_child(description)
	# 아래 띠: 지금 법전에 실린 교칙들 (새 교칙은 금색)
	var strip := HFlowContainer.new()
	strip.add_theme_constant_override("h_separation", 6)
	strip.add_theme_constant_override("v_separation", 4)
	strip.alignment = FlowContainer.ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for law: LawResource in state.rulebook.active_laws_queue:
		var is_new: bool = law.law_id == new_law.law_id
		var chip := _make_label(law.law_name, 13, Color("3b2a00") if is_new else Color("adb5bd"))
		chip.add_theme_stylebox_override("normal", _style(COLOR_GOLD if is_new else Color("1b2030"), Color("fff3bf") if is_new else Color("3b4252"), 1, 6, 0, 3))
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(chip)
	book.setup(left_box, right_box, strip, _fx_on())
	return book


## 카드 사용 알림에 붙일 카드 앞면 (손패 카드와 같은 모양, 클릭 불가).
func _make_card_preview(card_id: StringName, art_only: bool = true) -> Control:
	var holder := CenterContainer.new()
	holder.set_meta("card_preview_id",card_id)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face: PanelContainer = _make_card_face(card_id)
	if not art_only:
		holder.add_child(face)
		return holder
	# 1.3.1 글 줄이기: 알림에는 카드 이름·그림만 (효과 글은 기록의 카드 이름을 누르면 본다). 효과 칸을 잘라 낸다.
	var effect: Node = face.find_child("EffectPanel", true, false)
	if effect != null:
		(effect as CanvasItem).visible = false
	var crop := Control.new()
	crop.name = "CardArtOnly"
	crop.clip_contents = true
	crop.custom_minimum_size = Vector2(HAND_CARD_SIZE.x, CARD_ART_ONLY_HEIGHT)
	crop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crop.add_child(face)
	holder.add_child(crop)
	return holder


## 앞면 카드 한 장 (140x196, 클릭 불가). 알림 미리보기가 쓴다.
func _make_card_face(card_id: StringName) -> PanelContainer:
	var card: BaseCard = CardRegistry.get_card(card_id)
	var view := PanelContainer.new()
	view.custom_minimum_size = HAND_CARD_SIZE
	view.size = HAND_CARD_SIZE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.add_theme_stylebox_override("panel", _card_frame_style(card.category, false))
	view.add_child(_build_card_body(card_id, HAND_CARD_SIZE))
	return view


func _on_law_added(new_law: LawResource, removed_law: LawResource) -> void:
	_mark_spotlight()  # 법전(특수 승리 교칙)이 바뀐 턴은 보통 속도
	var text: String = "[법전] 교칙 제정: %s" % new_law.law_name
	if removed_law != null:
		text += "  (가장 오래된 %s이(가) 밀려났습니다)" % removed_law.law_name
	_log_line(text, Color("ffe066"))
	_record(-1, "[color=#ffe066][lb]법전] %s 등록![/color]%s" % [_bb(new_law.law_name), "  (%s 밀려남)" % _bq(removed_law.law_name) if removed_law != null else ""])
	_fx_law_drop_oldest(removed_law)
	_refresh_laws()
	_fx_law_slam(new_law)
	# 증강 드래프트로 생긴 교칙은 드래프트 요약 카드에 함께 나오므로 따로 공개하지 않는다.
	if manager.current_state != TurnManager.State.PHASE_ROUND_START:
		_announce_law_added(new_law, removed_law)


## 가득 차서 밀려나는 가장 오래된 교칙 슬롯: 아래로 툭 떨어지며 사라진다 (맨 위 슬롯을 복제해 떨어뜨린다).
func _fx_law_drop_oldest(removed_law: LawResource) -> void:
	if removed_law == null or not _fx_on() or _law_slots.is_empty():
		return
	Sfx.play(&"law_drop")
	var slot: Control = _law_slots[0]
	var ghost: Control = slot.duplicate()
	ghost.z_index = 30
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ghost)
	ghost.global_position = slot.global_position
	ghost.size = slot.size
	var tween: Tween = ghost.create_tween().set_parallel(true)
	tween.tween_property(ghost, "position:y", ghost.position.y + 70.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "modulate:a", 0.0, 0.45)
	tween.tween_property(ghost, "rotation", 0.12, 0.45)
	tween.chain().tween_callback(ghost.queue_free)


## 새 교칙 슬롯이 쿵 하고 찍히며 빛난다.
func _fx_law_slam(new_law: LawResource) -> void:
	if not _fx_on():
		return
	Sfx.play(&"law")
	var index: int = state.rulebook.active_laws_queue.find(new_law)
	if index < 0 or index >= _law_slots.size():
		return
	var slot: Control = _law_slots[index]
	slot.pivot_offset = slot.size / 2.0
	slot.scale = Vector2(1.3, 1.3)
	slot.modulate = Color(1.8, 1.7, 1.1)
	var tween: Tween = slot.create_tween().set_parallel(true)
	tween.tween_property(slot, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(slot, "modulate", Color.WHITE, 0.5)
	var center: Vector2 = slot.global_position + slot.size / 2.0
	tween.chain().tween_callback(func() -> void: _impact_ring(center, Color("ffe066"), 40.0))
	screen_shake(4.0, 0.15)


func _on_law_applied(law: LawResource, timing: String, dice_before: int, dice_after: int, modified: bool) -> void:
	# 값을 실제로 바꾼 교칙만 보여 준다. 이동 계산(ON_MOVE_CALC) 교칙은 매 걸음 로그를 도배하지 않도록
	# 이동 보고서(move_resolved)의 요약 한 줄로만 남긴다 (경로·눈금이 실제로 달라졌을 때).
	if not modified:
		return
	if timing != RuleContext.ON_MOVE_CALC:
		var detail: String = ""
		if dice_before != dice_after:
			detail = "  눈금 %d → %d" % [dice_before, dice_after]
		_log_line("[법전] %s 작동 (%s)%s" % [law.law_name, timing, detail], Color("ffe066"))
		_announce_soft("법전 발동", "법전 발동!", "", Color("ffe066"), null, 1.0, {"key": "law", "sub": law.law_name})
	_flash_law_ids[law.law_id] = true
	_refresh_laws()
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		_flash_law_ids.erase(law.law_id)
		if state != null:
			_refresh_laws())


func _on_event(kind: StringName, data: Dictionary) -> void:
	_track_behavior(kind, data)
	match kind:
		&"roll_resolved":
			_handle_roll_event(data)
			_enqueue_roll_summary(data)
			_record_roll(data)
		&"roll_boosted":
			_roll_total[int(data["player_id"])] = int(data["to"])
			var boost_parts: String = _roll_boost_reason(data)  # 어디서 온 보너스인지 (슈파볼트·코너·카드 등)
			for term: Array in _roll_boost_terms(data):
				_add_roll_reason(int(data["player_id"]), str(term[0]), int(term[1]))
			_log_line("[가속 보너스] P%d: 눈금 %d → %d! (%s)" % [data["player_id"], data["from"], data["to"], boost_parts], Color("ffd43b"))
			_record(int(data["player_id"]), "%s → %d칸 → 총 %d칸 전진!" % [boost_parts, data["from"], data["to"]])
		&"tempo_up":
			var stage: int = int(data["level"])
			var lines: Array = data["lines"]
			var plain_lines: Array = lines.map(func(line: String) -> String: return EmojiText.strip(L10n.t(line)))  # 로그·기록에는 이모지 표식을 뗀 글자만
			_log_line("[템포 업 Lv.%d] %d라운드부터: %s" % [stage, data["round"], " / ".join(PackedStringArray(plain_lines))], Color("ff6b6b"))
			# 라운드 끝(마지막 차례·NPC 페이즈)의 처치 연출이 다 끝난 뒤에 경고하고, 증강 선택 창은 그 경고 뒤에 연다.
			# (지연 큐에 넣는다: 처치 연출도 지연 큐로 들어오므로 그보다 앞서 끼어들지 않는다)
			_enqueue_late(func() -> void:
				_record(-1, "[color=#ff6b6b][b]!! 템포 업 Lv.%d[/b] - %s[/color]" % [stage, _bb(" · ".join(PackedStringArray(plain_lines)))], "", false, true)
				if _fx_on():
					screen_shake(12.0, 0.5)
					Sfx.play_repeated(&"tempo_warning", TEMPO_WARNING_REPEATS, TEMPO_WARNING_GAP, 0.0, 0.03)  # 기존 경고음을 4번 되풀이한다 (점점 급해지는 느낌)
				_announce_now("템포 업", "템포 업 Lv.%d · %s" % [stage, TempoUp.stage_name(stage)], " · ".join(PackedStringArray(lines.map(func(line: String) -> String: return L10n.t(line)))), Color("ff4d4d"), null, 3.2))
		&"law_auto_preview":
			var preview_name: String = LawRegistry.create(String(data["law_id"])).law_name
			_log_line("[법전 예고] %d라운드에 %s이(가) 열립니다" % [int(data["open_round"]), preview_name], Color("ffe066"))
		&"law_auto_enacted":
			# 중반 법전 보장: 6라운드 동안 아무도 법전을 고르지 않아 무작위 특수 승리 법전이 자동 제정됐다 (템포 업 경고 뒤에 공개).
			var auto_law: LawResource = null
			for law: LawResource in state.rulebook.active_laws_queue:
				if law.law_id == String(data["law_id"]):
					auto_law = law
			if auto_law != null:
				var auto_name: String = auto_law.law_name
				_log_line("[중반 법전] 아무도 법전을 고르지 않아 %s이(가) 자동 제정되었습니다" % auto_name, Color("ffe066"))
				_enqueue_late(func() -> void:
					_record(-1, "[color=#ffe066][b]중반 법전 자동 제정![/b] %s[/color]" % _bb(auto_name), "", false, true)
					_announce_law_added(auto_law, null))
		&"law_chain_combo":
			var chain_player: int = int(data["player_id"])
			_enqueue_late(func() -> void:
				if _law_fx != null and _fx_on():
					_law_fx.show_chain(chain_player, int(data["chain"]), int(data["goal"])))
		&"law_balance":  # 완벽한 균형 (1.5.0 M4): 16칸 간격이 맞은 두 말의 칸을 달성 원인으로 비춘다
			var level: int = int(data["player_id"])
			var pair: Array[int] = []
			for pawn_id: int in data["pawns"]:
				pair.append(state.get_pawn(pawn_id).current_tile_idx)
			_law_cause_tiles["%d:LAW_12" % level] = pair
			_log_line(L10n.tf("[완벽한 균형] %s: %d칸 간격 달성 (%d/%d)", [_player_name(level), VictoryLaw.BALANCE_GAP, int(data["value"]), int(data["goal"])]), Color("ffd45e"))
		&"tool_trick_started":  # 트릭 (1.5.0 M4): 이번 차례만 다른 판정 도구
			var tricked_player: int = int(data["player_id"])
			var trick_name: String = L10n.t(ToolRegistry.create(StringName(data["tool_id"])).display_name)
			_record(tricked_player, L10n.tf("트릭! 이번 차례의 판정 도구가 [%s](으)로 바뀜", [_bb(trick_name)]), "", true)
			_fx_when_announced(func() -> void:
				var spot: Vector2 = _profile_center(tricked_player)
				if spot.is_finite():
					_floating_badge(spot.lerp(_board_center(), 0.35), L10n.t("트릭!") + " " + trick_name, Color("d9b8ff"), 28)
					Sfx.play(&"copy_morph", -8.0))
		&"tool_trick_ended":
			_log_line(L10n.tf("[트릭] %s의 판정 도구가 [%s](으)로 돌아왔습니다", [_player_name(int(data["player_id"])), L10n.t(ToolRegistry.create(StringName(data["tool_id"])).display_name)]), Color("b197fc"))
		&"law_kaiji_move":
			var kaiji_player: int = int(data["player_id"])
			var kaiji_path: Array = data["path"]
			if not kaiji_path.is_empty():
				_law_cause_tiles["%d:LAW_04" % kaiji_player] = [int(kaiji_path.back())]
			_enqueue_late(func() -> void:
				if _law_fx != null and _fx_on():
					_law_fx.show_kaiji(kaiji_player, int(data["steps"]), int(data["goal"]), kaiji_path))
		&"siege_armed":
			# 사도 포위망 경보 (1.01): 처음 완성하면 바로 졸업하지 않고, 다음 자기 차례가 끝날 때까지 버텨야 한다. 모두에게 크게 알려 견제할 기회를 준다.
			var sieger: int = int(data["player_id"])
			_log_line("[포위망 경보] %s의 사도 포위망 완성! 다음 차례가 끝날 때까지 유지하면 특수 승리" % _player_name(sieger), Color("ff8787"))
			_enqueue_late(func() -> void:
				_record(sieger, "[color=#ff8787][b]포위망 경보![/b] 다음 차례 끝까지 버티면 특수 승리[/color]", "", false, true)
				if _fx_on():
					screen_shake(9.0, 0.35)
					Sfx.play(&"tempo_warning")
				_announce("사도 포위망", "포위망 경보!", "", Color("ff6b6b"), null, 2.2, true, {"key": "siege_armed", "sub": _player_name(sieger)}))
		&"siege_broken":
			var freed: int = int(data["player_id"])
			_log_line("[포위망 붕괴] %s의 사도 포위망이 깨졌습니다" % _player_name(freed), Color("74c0fc"))
			_enqueue_late(func() -> void:
				_record(freed, "[color=#74c0fc]포위망이 깨졌다![/color]", "", false, true)
				_announce("사도 포위망", "포위망 붕괴!", "", Color("74c0fc"), null, 1.3, true, {"key": "siege_broken", "sub": _player_name(freed)}))
		&"special_victory_judgement":
			_mark_spotlight()
			var achievers: Array = data["players"]
			var judged_laws: Array = data.get("laws", [])
			for index: int in mini(achievers.size(), judged_laws.size()):
				_note_law_win_detail(int(achievers[index]), str(judged_laws[index]))
			_log_line("[%d라운드 특수 승리] 달성: %s" % [int(data["round"]), ", ".join(PackedStringArray(achievers.map(func(id: int) -> String: return _player_name(id))))], Color("ffd43b"))
			# 달성 장면은 졸업 컷신(1.01, player_ranked → _play_victory_cutscene)이 법전 그림·순위와 함께 보여 준다.
		&"race_ranked":
			if bool(data.get("round_cap", false)):
				_log_line("[%d라운드 종료] 남은 플레이어는 진행 순위로 순위가 확정됩니다" % PacingDirector.HARD_CAP_ROUND, Color("ffd43b"))
		&"stock_delisted":
			var delisted: PlayerPawn = state.get_pawn(int(data["pawn_id"]))
			_log_line("[상장폐지] P%d의 %s 대기실로 사출" % [data["player_id"], _pawn_name(int(data["pawn_id"]))], Color("ff6b6b"))
			_record(int(data["player_id"]), "%s 상장폐지! %s 대기실로 사출" % [_bq("주식 차트"), _bq("%d번 말" % delisted.slot) if delisted != null else "선두 말"], "", true)
		&"goal_shrunk":
			var finished_ids: Array = data["finished"]
			_refresh_tiles()
			_log_line("[템포 업] 결승선이 %d칸 당겨졌습니다 (%d번 칸부터 결승)%s" % [data["shrink"], data["zone_start"], ", 완주 %d" % finished_ids.size() if not finished_ids.is_empty() else ""], Color("ffd43b"))
			_record(-1, "결승선 %d칸 당겨짐 (%d번부터 결승)%s" % [int(data["shrink"]), int(data["zone_start"]), " - 말 %d개 즉시 완주!" % finished_ids.size() if not finished_ids.is_empty() else ""])
			if TempoUp.is_stage_round(int(data["round"])) or not finished_ids.is_empty():
				_announce("템포 업", "결승선 당김!", "", Color("ffd43b"), null, 1.6, true, {"key": "goal_shrunk", "sub": "%d번 칸부터 결승" % int(data["zone_start"])})
		&"tempo_boosted":
			_roll_total[int(data["player_id"])] = int(data["to"])
			_add_roll_reason(int(data["player_id"]), "템포 업", int(data["to"]) - int(data["from"]))
			_log_line("[템포 업] P%d: 이동 %d → %d" % [data["player_id"], data["from"], data["to"]], Color("ff8787"))
			_record(int(data["player_id"]), "템포 업 +%d → 총 %d칸 전진!" % [int(data["to"]) - int(data["from"]), int(data["to"])])
		&"gambler_doubled":
			_gambler_flash[int(data["player_id"])] = {"multiplier":SuperAugments.gambler_multiplier(),"from":int(data["from"]),"to":int(data["to"])}
			_roll_total[int(data["player_id"])] = int(data["to"])
			_add_roll_reason(int(data["player_id"]), "도박사의 영혼 x2", int(data["to"]) - int(data["from"]))
			_log_line("[도박사의 영혼] P%d: 이동 %d → %d (x2)!" % [data["player_id"], data["from"], data["to"]], Color("ffa94d"))
			_record(int(data["player_id"]), "도박사의 영혼 x2 → %d칸 → 총 %d칸 전진!" % [data["from"], data["to"]])
		&"move_bonus":
			_on_move_bonus(int(data["pawn_id"]), data["notes"], int(data.get("revenge", 0)))
		&"gambler_busted":
			var busted: int = int(data["player_id"])
			_gambler_flash[busted] = {"multiplier":-1,"roll":int(data["roll"])}
			_log_line("[도박사의 영혼] P%d: 눈금 %d - 과열! 이동 없이 차례 끝" % [busted, data["roll"]], Color("ff6b6b"))
			_record(busted, "도박사의 영혼 과열! (눈금 %d, 이동 없이 차례 끝)" % int(data["roll"]))
			# Reveal the failure with the settled roll, instead of spoiling it mid-toss.
			if not _fx_on():
				_announce("도박사의 영혼", "이동 실패!", "", Color("ff6b6b"), null, 1.0, true, {"key": "move_failed", "sub": "과열!"})
		&"turn_rested":
			var rested: int = int(data["player_id"])
			_log_line("[강제 턴 패스] P%d가 이번 차례를 쉽니다 (UDO 스킵)" % rested, Color("adb5bd"))
			_record(rested, "강제 턴 패스")
			if _fx_on():
				Sfx.play(&"timeout")
			_announce("휴식", "휴식…", "", Color("adb5bd"), null, 0.8, true, {"key": "rest", "sub": _player_name(rested)})  # 쉬는 턴은 기다리지 않고 바로 다음 차례로
		&"stack_resolved":
			var stack_names: Array[String] = []
			for member_id: Variant in data["members"]:
				stack_names.append(_pawn_name(int(member_id)))
			if data["stacked"]:
				_log_line("[업기] P%d: %s 하나로 합체!" % [data["player_id"], ", ".join(stack_names)], Color("ffd43b"))
			else:
				_log_line("[업기] P%d: 그냥 두기 - 개별 유지" % data["player_id"], Color("adb5bd"))
		&"move_resolved":
			_follow_up_pawns.erase(int(data.get("pawn_id", -1)))
			_hero_counter_use_chip()  # HANDOFF-093: 칩 하나로 움직였다 → 다음 칩
			_log_move(data)
			_start_beat(BEAT_AFTER_MOVE)
			_bakery_feedback(data)
			_corner_buff_feedback(data)
			if bool(data.get("jailed", false)) and (data.get("path", []) as Array).is_empty():
				_announce_move_failed("무인도 탈출 실패!", manager.current_player_id(), "짝수 눈금이 나와야 탈출할 수 있습니다")
		&"hack_turn":
			var hacked: int = int(data["player_id"])
			_log_line("[해킹] %s의 이번 턴은 자동 진행됩니다" % _player_name(hacked), Color("20c997"))
		&"turn_skipped":
			_hero_counter_use_chip()  # 움직일 말이 없어 버린 칩
			_record(int(data["player_id"]), "움직일 수 있는 말이 없어 이동 실패")
			_announce_move_failed("움직일 수 있는 말이 없어", int(data["player_id"]), "구속 중이거나 선택할 수 있는 말이 없습니다")
		&"card_played":
			var card: BaseCard = CardRegistry.get_card(data["card_id"])
			var player: int = int(data["player_id"])
			_record_card(data)
			_note_nerf_target(StringName(data["card_id"]), int((data.get("params", {}) as Dictionary).get("target_player", -1)), player)
			if card is CardCucumber:
				_log_line("[카드] P%d [%s] 사용" % [player, card.display_name], Color("8ce99a"))
				enqueue_step(_play_cucumber_eat.bind(player))
			elif card.category == GameEnums.CardCategory.TRAP and not card.corner_only:
				# 은신 함정: 무슨 카드인지는 숨기고 "누가 함정을 깔았다"만 알린다 (내 함정이면 로그에만 이름을 남긴다)
				var mine: bool = (ai_mode or net != null) and player == local_player_id
				_log_line("[카드] P%d 함정 카드 설치%s" % [player, " [%s]" % card.display_name if mine else ""], Color("74c0fc"))
				_announce_gate("함정 설치", "함정 설치!", "", PLAYER_COLORS[player], null, 0.9, {"key": "trap_set", "sub": _player_name(player)})
			else:
				_log_line("[카드] P%d [%s] 사용%s" % [player, card.display_name, " (개입 대기열 - 나중에 낸 카드부터 실행)" if data["queued"] else ""], Color("74c0fc"))
				# 도장은 종류별 한 마디만 (공격! / 방어 발동! / 카드 발동!): 어떤 카드인지는 함께 띄우는 카드 그림이 알려 준다.
				var card_id: StringName = StringName(data["card_id"])
				if CardCounter.is_counter(card_id):
					_announce_gate("방어", "방어 발동!", "", Color("74c0fc"), _make_card_preview(card_id), 1.1, {"key": "defense", "sub": _player_name(player)})
					if card_id == &"CNT_09" and _fx_on():
						var saved: Array = data.get("pawns", [])
						enqueue_step(_play_rations_fx.bind(int(saved[0]) if not saved.is_empty() else -1, player), -1, false)
					if card_id == &"CNT_10" and _fx_on():
						enqueue_step(_play_cucumber_eat.bind(player, true), -1, false)
					if card_id == &"CNT_11" and _fx_on():
						enqueue_step(_play_emergency_repair.bind(player), -1, false)
				elif card_id == &"ACT_24":
					_fx_when_announced(_play_pira_loan.bind(player))
				elif card_id == &"ACT_28":  # 1.4.0 변신!: 따라 한 카드 이름을 함께
					_announce_gate("카드 발동", "카드 발동!", "", PLAYER_COLORS[player], _make_card_preview(card_id), 1.1, {"key": "card", "sub": _player_name(player)})
					if _fx_on() and StringName(data.get("mimic_of", &"")) == &"ACT_36":
						_nuke_pending[int((data.get("params", {}) as Dictionary).get("tile", -1))] = true
					_fx_when_announced(_play_v140_card_use.bind(&"mimic", player, data.duplicate(true)))
				elif card_id == &"ACT_32":
					_announce_gate("카드 발동", "카드 발동!", "", PLAYER_COLORS[player], _make_card_preview(card_id), 1.1, {"key": "card", "sub": _player_name(player)})
					_fx_when_announced(_play_v140_card_use.bind(&"shadow", player, data.duplicate(true)))
				elif card_id == &"ACT_36":
					if _fx_on(): _nuke_pending[int((data.get("params", {}) as Dictionary).get("tile", -1))] = true
					_announce_gate(ATTACK_TAG, "공격!", "", PLAYER_COLORS[player], _make_card_preview(card_id), 1.1, {"key": "attack", "sub": _player_name(player)})
					_fx_when_announced(_play_v140_card_use.bind(&"nuke_warning", player, data.duplicate(true)))
				elif card_id == &"ACT_25":
					_play_appease_release(player)
				elif card_id == &"ACT_23":
					pass  # The target profile carries this card's feedback.
				elif ATTACK_CARDS.has(card_id):
					_announce_gate(ATTACK_TAG, "공격!", "", Color("ff4d4d"), _make_card_preview(card_id), 1.1, {"key": "attack", "sub": _player_name(player)})
				else:
					var preview:Control=_make_card_preview(card_id)
					if card_id==&"ACT_16" and _fx_on():
						var neuralizer=(preload("res://scenes/neuralizer_flash.gd")).new()
						preview.add_child(neuralizer)
						neuralizer.setup(self,_announcer,preview)
					_announce_gate("카드 발동", "카드 발동!", "", PLAYER_COLORS[player], preview, 1.1, {"key": "card", "sub": _player_name(player)})
		&"npc_phase_resolved":
			if not (data["reports"] as Array).is_empty():
				# 중립 기물 이동: 안내 카드가 먼저 뜨고, 기물이 한 칸씩 달린 뒤, 말을 잡았으면 그다음에 처치 알림과 사출이 이어진다.
				_announce_gate("중립 기물", "중립 기물 출동!", "", Color("fa5252"), null, 0.7, {"key": "npc"})
			for report: Dictionary in data["reports"]:
				var npc_name: String = _npc_runner_name(report["display_id"])
				var caught: Array = report["caught"]
				var run_path: Array = report["path"]
				var result_text: String = ("%s %d칸 이동 - 말 %d개를 잡고 퇴장!" % [npc_name, run_path.size(), caught.size()]) if not caught.is_empty() else "%s %d칸 이동" % [npc_name, run_path.size()]
				if report["display_id"] == NpcSweep.BEAM_ID:
					result_text = _beam_result_text(report)
				_play_npc_run(report["display_id"], int(report.get("behavior", GameEnums.NpcBehavior.CHASE_NEAREST)), int(report.get("from", -1)), run_path, int(report["npc_id"]), func() -> void:
					_log_line("[중립 기물] %s" % result_text, Color("fa5252"))
					if not caught.is_empty():
						_record(-1, "%s" % result_text), not caught.is_empty())  # 잡은 말은 처치 컷인·사출로 보인다 (따로 [말을 잡았습니다!] 카드는 띄우지 않는다)
		&"nuke_detonated":  # 핵폭탄이 감지되었습니다 (1.4.0): 예고 칸과 앞뒤 1칸이 터졌다
			var victims: Array = data.get("victims", [])
			_log_line("[핵폭탄] %s의 핵폭탄이 %d번 칸에서 터졌습니다! 말 %d개 사출" % [_player_name(int(data["owner"])), int(data["tile"]), victims.size()], Color("ff6b6b"))
			_record(int(data["owner"]), "핵폭탄이 %d번 칸에서 터졌습니다!" % int(data["tile"]), "", true)
			if _fx_on():
				Sfx.play(&"hero_impact")
				screen_shake(14.0, 0.22)
				for blast_tile: Variant in data.get("tiles", []):
					var blast := NukeBlast.new()
					blast.big = int(blast_tile) == int(data["tile"])
					_pawn_layer.add_child(blast)
					blast.position = _tile_center(int(blast_tile))
					blast.z_index = 20  # 말 위로 피어오른다
					blast.create_tween().tween_property(blast, "progress", 1.0, NukeBlast.SECONDS * _motion_pace())
					blast.get_tree().create_timer(NukeBlast.SECONDS * _motion_pace() + 0.05).timeout.connect(blast.queue_free)
				_flash_screen(Color(1.0, 0.85, 0.6), 0.35)
			_refresh_structures()
		&"shadow_split":  # 그림자 분신술 (1.4.0)
			if _hero_counter != null and _hero_counter.moving:
				_hero_counter.split_chip(int(data["first"]), int(data["rest"]))
			_log_line("[그림자 분신술] %d칸 + %d칸으로 나눠 움직입니다. 나머지는 다른 말을 고르세요" % [int(data["first"]), int(data["rest"])], Color("ffd43b"))
		&"shared_hand_dissolved":  # 전원 공용 손패가 풀렸다 (1.4.0)
			_log_line("[전원 공용 손패] 공용 손패를 꼴찌부터 1장씩 나눠 가졌습니다", Color("ffd43b"))
			_record(-1, "공용 손패를 꼴찌부터 나눠 가졌습니다", "", true)
			if not (data.get("deliveries", []) as Array).is_empty():
				_fx_when_announced(_play_v140_augment_effect.bind(&"redistribute", data.duplicate(true)))
		&"spiky_hid":  # 유령 늪: 쉬던 스피키가 호박밭 어딘가에 다시 숨었다 (어디인지는 비밀)
			_log_line("[유령 늪] 스피키가 호박밭 어딘가에 다시 숨었습니다!", Color("ff922b"))
			_record(-1, "스피키가 호박밭 어딘가에 다시 숨었습니다!", "", true)
			if _fx_on():
				_enqueue_late(func() -> void: await _play_spiky_hide())
		&"spirits_shifted":  # 정령산: 매 라운드 정령이 자리를 바꾼다
			_log_line("[정령산] 정령들이 자리를 바꿨습니다", Color("63c7b2"))
			_record(-1, "정령들이 자리를 바꿨습니다! 칸 위의 정령을 확인하세요", "", true)
			_refresh_tiles()
		&"augment_offers":
			_super_changes.clear()
			_draft_open = true
			_queue_pawn_art_warm()
			_log_line("[증강] 라운드 %d 증강 드래프트가 열렸습니다." % data["round"], Color("ffa94d"))
		&"augment_reshuffled":
			var fiction_players: Array = data.get("players", [])
			_log_line("[올 픽션] 모두가 고른 증강을 버리고 새 3장 중에서 다시 고릅니다", Color("4dabf7"))
			_queue_pawn_art_warm()
			for fiction_player: Variant in fiction_players:
				_record(int(fiction_player), "[올 픽션] 전원 증강 재추첨!")
			if _fx_on():
				_floating_badge(_board_center(), str(UtilityAugments.CALLOUTS[UtilityAugments.REROLL_ALL_AUG]), AugmentDef.DISPLAY_COLORS[&"instant"], 30)
			_refresh_draft_overlay()
		&"hammer_result":
			var hammer_player: int = int(data["player_id"])
			var hammer_tool: String = _hammer_tool_name(hammer_player)
			if bool(data["success"]):
				_log_line("[강화 망치] P%d 강화 성공! +%d (확률 %d%%)" % [hammer_player, int(data["level"]), int(data["chance"])], Color("ffd43b"))
				_record(hammer_player, "%s +%d 강화 성공!" % [_bq(hammer_tool), int(data["level"])])
				# The local forge already shows the new level; a central stamp obscures its strike.
				if hammer_player != _dock_owner() or _is_bot_turn() or int(data["level"]) >= TurnManager.HAMMER_MAX:
					enqueue_step(_play_hammer_success.bind(hammer_tool,int(data["level"])))
					_announce_soft("강화 망치", "강화 성공!", "", Color("ffd43b"), null, 0.9, {"key": "hammer_up", "sub": "%s +%d" % [hammer_tool, int(data["level"])]})
				if not _fx_on(): Sfx.play(&"promote")
			else:
				_log_line("[강화 망치] P%d 강화 실패! %s 파괴 (턴 종료)" % [hammer_player,hammer_tool], Color("ff6b6b"))
				_record(hammer_player, "%s 강화 실패! 파괴 · 턴 종료" % _bq(hammer_tool))
				enqueue_step(_play_hammer_break.bind(hammer_tool,int(data["level"])))
				_announce("강화 망치", "강화 실패!", "", Color("ff6b6b"), null, 1.0, true, {"key": "hammer_broken", "sub": "턴 종료"})
			_refresh_hammer_panel()
		&"hammer_banked":
			_log_line("[강화 망치] P%d +%d에서 멈춤 → 다음 굴림 +%d" % [data["player_id"], data["level"], data["level"]], Color("ffd43b"))
			_record(int(data["player_id"]), "%s +%d 확정! 다음 굴림 +%d칸" % [_bq(_hammer_tool_name(int(data["player_id"]))), int(data["level"]), int(data["level"])])
			_refresh_hammer_panel()
		&"roll_penalized":
			_roll_total[int(data["player_id"])] = int(data["to"])
			_add_roll_reason(int(data["player_id"]), "방해령 메죵", int(data["to"]) - int(data["from"]))
		&"loan_repaid":
			_roll_total[int(data["player_id"])] = int(data["to"])
			_add_roll_reason(int(data["player_id"]), "피라 대출 상환", int(data["to"]) - int(data["from"]))
			_log_line("[피라 대출] P%d 상환: 눈금 %d → %d (남은 상환 %d턴)" % [data["player_id"], data["from"], data["to"], data["left"]], Color("ffa94d"))
			_record(int(data["player_id"]), "%s 상환! 눈금 %d → %d (남은 %d턴)" % [_bq("피라 대출"), int(data["from"]), int(data["to"]), int(data["left"])], "", true)
		&"appease_offered":
			var appeaser: int = int(data["player_id"])
			_log_line("[회유책] P%d: 디버프를 풀 수 있습니다" % appeaser, Color("8ce99a"))
			_refresh_appease_popup()
		&"hammer_applied":
			_roll_total[int(data["player_id"])] = int(data["to"])
			_add_roll_reason(int(data["player_id"]), "강화 망치", int(data["to"]) - int(data["from"]))
		&"revive_triggered":
			var revived: int = int(data["player_id"])
			_log_line("[다이스: 리바이브] P%d: 턴이 끝나도 한 턴 더 합니다" % revived, Color("4dabf7"))
			_record(revived, "[다이스: 리바이브] 발동 - 한 턴 더!")
			if _fx_on():
				_floating_badge(_board_center() + Vector2(0, -60), "[리바이브!] 한 턴 더!", AugmentDef.DISPLAY_COLORS[&"passive"], 30)
			_refresh_status_stamps(revived)
		&"augment_review":
			_show_augment_review(data["players"])
		&"augment_review_done":
			_paint_review_chip(int(data["player_id"]), true)
			_refresh_review_button()
		&"augment_picked":
			_log_line("[증강] P%d%s: %s - %s" % [data["player_id"], " (자동)" if data["auto"] else "", AugmentRegistry.get_def(data["augment_id"]).display_name, data["text"]], Color("ffa94d"))
			# 한 명씩 공개하면 늘어지므로 모아 두었다가 드래프트가 끝나면 한 장으로 한꺼번에 공개한다.
			_draft_summary.append({"player": int(data["player_id"]), "augment": data["augment_id"], "text": str(data["text"])})
			if int(data["player_id"]) == local_player_id and not bool(data["auto"]):
				Sfx.play_voice(AvatarCatalog.voice_path(_avatar_for(local_player_id), &"augment"))
			if int(data["player_id"]) == _telemetry_seat():
				var picked_def: AugmentDef = AugmentRegistry.get_def(data.get("augment_id", &""))
				_my_augments.append(picked_def.display_name if picked_def != null else str(data.get("augment_id", "")))
			_on_super_picked(int(data["player_id"]), data.get("augment_id", &""), data.get("presentation", {}))
			_on_utility_picked(int(data["player_id"]), data.get("augment_id", &""))
			_pick_serial += 1
			_super_changes.clear()
		&"bang_resolved":
			var target_name: String = _pawn_name(int(data["target"]))
			_log_line("[BANG!] P%d가 %s을(를) 저격! 출발선으로 장외 사출!" % [data["shooter"], target_name], Color("ff6b6b"))
			_fx_bang(int(data["shooter"]), int(data["target"]))
		&"duel_started", &"duel_pick_in", &"duel_revealed", &"duel_resolved":
			if kind == &"duel_started":
				_record(int(data["challenger"]), "%s에게 일기토 데스매치 신청!" % _log_who(int(data["defender"])))
			_on_duel_event(kind, data)
			if kind == &"duel_revealed" and int(data["winner"]) != -1:
				# 결투장이 공개를 받은 뒤라 공개 연출을 기다린다
				_record(int(data["winner"]), "[결투] %s vs %s : %s %s → %s 승리!" % [_bb(_player_name(int(data["challenger"]))), _bb(_player_name(int(data["defender"]))), _bq(DuelRules.game_name(int(data["game"]))), _bb(str(data["detail"])), _bb(_player_name(int(data["winner"])))])
		&"skill_preparing":
			_on_v140_skill_preparing(data)
		&"skill_used":
			var skill_pawn: PlayerPawn = state.get_pawn(int(data["pawn_id"]))
			_record(int(data["player_id"]), "%s 필살기 사용!" % _bq("%s - %s" % [skill_pawn.display_label() if skill_pawn != null else "말", PawnCatalog.skill_name(data["skill"])]))
			_on_skill_used(data)
		&"pawn_pushed_back":
			_log_line("[백돌 방어막] 백돌에 막혀 %s이(가) %d번 → %d번으로 밀려났습니다" % [_pawn_name(int(data["pawn_id"])), data["from"], data["to"]], Color("b197fc"))
		&"bomb_applied":
			_log_line("[UDO +4] P%d의 %s이(가) 출발선으로 장외 사출! 내 이번 이동 +%d칸" % [data["victim"], _pawn_name(int(data["pawn_id"])), PenaltyBombCommand.advance_steps()], Color("ffd43b"))
			_fx_simple_shot(int(data["shooter"]), int(data["pawn_id"]))  # 피격 반응은 사출이 끝난 뒤 (_play_capture_eject)
		&"player_ranked":
			var ranked: int = int(data["player_id"])
			var rank_no: int = int(data["rank"])
			if StringName(data["reason"]) != VictoryChecker.RACE_ORDER and StringName(data["reason"]) != VictoryChecker.LAST_PLACE:
				_decisive_rank = {"player": ranked, "rank": rank_no, "reason": StringName(data["reason"])}
			_report_player_ranked(ranked, rank_no)
			_log_line("[순위 확정] %s %d위 - %s" % [_player_name(ranked), rank_no, VictoryChecker.reason_text(data["reason"])], Color("ffd43b"))
			# 순위는 라운드가 끝나는 순간(마지막 차례의 이동·처치 뒤)에 확정된다: 그 처치 연출·기록이 끝난 뒤에 알린다.
			var reason_text: String = VictoryChecker.reason_text(data["reason"])
			var rank_reason: StringName = data["reason"]
			_record(ranked, "★ %d위 확정! (%s)" % [rank_no, _bb(reason_text)], "", true)
			_enqueue_late(func() -> void:
				if _uses_victory_cutscene(rank_reason):
					await _play_victory_cutscene(ranked, rank_no, rank_reason)  # 1.01: 특수 승리·완주 피니시는 컷신이 순위까지 보여 준다
					return
				if rank_no < _player_ids.size() - 1:  # 3위(마지막 졸업)부터는 결과 화면이 바로 이어진다 (팡파르도 시상대에 맡긴다)
					if _fx_on():
						Sfx.play_stinger(&"graduate")
					_announce(tr_ui("rank.tag"), "%d위 골인!" % rank_no, "", PLAYER_COLORS[ranked], null, RANK_BANNER_SECONDS, true, {"key": "rank_%d" % rank_no, "sub": _player_name(ranked)})
					_profile_react(ranked, true, "%d위" % rank_no)
					_start_beat(RANK_BEAT_SECONDS))
		&"counter_offer":
			_log_line("[방어 대기] %s: %s - 방어 카드 %d장" % [_player_name(int(data["victim"])), _attack_text(data), (data["cards"] as Array).size()], Color("bac8ff"))
		&"counter_passed":
			_log_line("[방어] %s이(가) 그냥 맞기로 했습니다" % _player_name(int(data["victim"])), Color("adb5bd"))
		&"counter_resolved":
			_log_line("[방어 성공] %s의 [%s]!" % [_player_name(int(data["victim"])), _card_name(data["card_id"])], Color("74c0fc"))
			_profile_react(int(data["victim"]), true)
			var saved_pawns: Array = (state.get_attack(int(data["attack"])).get("pawns", {}) as Dictionary).keys()
			_note_defense_success(saved_pawns, StringName(data["card_id"]) != &"CNT_09")
		&"turn_rewound":
			_roll_history.clear()
			_hero_pending = {}
			if _hero_counter != null: _hero_counter.reset()
			_record(int(data["player_id"]), "이번 턴이 통째로 되감겼습니다")
			# 되감기는 방어 카드의 효과다: [방어 발동!]이 이미 떴으니 따로 띄우지 않는다 (기록에만).
		&"extra_turn":
			_announce("XI. The World!!", "한 번 더!", "", PLAYER_COLORS[int(data["player_id"])], null, 0.9, true, {"key": "extra_turn", "sub": _player_name(int(data["player_id"]))})  # 막는 알림: 다음 굴림 판(야추·블랙잭·핀볼)이 이 도장 위에 겹쳐 뜨지 않게
		&"game_over":
			_last_reason = data["reason"]
			# 라운드 시작(증강 확인·드래프트) 중에 판이 끝났으면 그 창을 닫는다: [매치 종료!]·결과 화면이 그 위에 겹치지 않게.
			_close_augment_review()
			_close_draft_overlay()
	_refresh_all()


func _log_roll(data: Dictionary) -> String:
	var text: String = _roll_text(data)
	_log_line("[굴림] P%d [%s] " % [data["player_id"], state.tools[data["player_id"]].display_name] + text, Color("f1f3f5"))
	return text


## 굴림 결과 한 줄 (도구별 족보·칸수).
func _roll_text(data: Dictionary) -> String:
	var result: Dictionary = data["result"]
	var details: Dictionary = result["details"]
	var text: String = ""
	if int(details.get("stack_kept", 0)) > 0 and result["tool_id"] != &"YUT":
		return "0칸 - 쌓은 칩은 지키고 투척 끝"  # HANDOFF-093 보너스 굴림 실패
	match result["tool_id"]:
		&"YUT":
			if int(details.get("stack_kept", 0)) > 0:
				text += "낙! 윷가락이 판 밖으로 - 쌓은 윷은 지키고 던지기 끝"
			elif result["ends_turn"]:
				text += "낙! 윷가락이 판 밖으로 - 쌓인 윷도 모두 날아가고 턴 종료" if int(details.get("lost", 0)) > 0 else "낙! 윷가락이 판 밖으로 - 0칸, 턴 종료"
			elif bool(result.get("reroll", false)):
				text += "%s (%d칸 쌓음 · 한 번 더)" % [YUT_NAMES.get(int(details.get("face", result["steps"])), "?"), result["steps"]]
			else:
				text += "%s (%d칸)" % [YUT_NAMES.get(int(details.get("face", result["steps"])), "?"), result["steps"]]
		&"HOLDEM":
			if bool(result.get("can_continue", false)):
				text += "5장 받음: %s (교환 대기)" % HAND_NAMES.get(details["hand"], "?")
			else:
				var swapped: int = (details.get("exchanged", []) as Array).size()
				text += ("%d장 교환 → " % swapped if swapped > 0 else "그대로 → ") + "%s → %d칸" % [HAND_NAMES.get(details["hand"], "?"), result["steps"]]
		&"SLOT_777":
			var symbols: Array[String] = []
			for reel: int in details["reels"]:
				symbols.append(SLOT_SYMBOLS[reel])
			text += "%s → %d칸" % [" | ".join(symbols), result["steps"]]
		&"CHINCHIRO":
			var thrown: PackedStringArray = []
			for value: Variant in details.get("dice", []):
				thrown.append(str(value))
			text += "%s → %s" % [" · ".join(thrown), ToolChinchiro.hand_name(details)] + (" (0칸, 턴 종료)" if bool(details.get("shoben", false)) else " %d칸" % result["steps"])
		&"DICE_HWATU":
			var shown_names: Array[String] = []
			for card_number: Variant in details.get("new_cards", []):
				shown_names.append(ToolHwatu.card_name(int(card_number)))
			if result["ends_turn"]:
				text += "[%s] 망통! 0칸, 턴 종료" % ", ".join(shown_names)
			else:
				text += "[%s] %s → %d칸" % [", ".join(shown_names), details["label"], result["steps"]]
		&"DICE_MAHJONG":
			var tile_names: Array[String] = []
			for tile_number: Variant in details["tiles"]:
				tile_names.append(ToolMahjong.tile_name(int(tile_number)))
			text += "%s → %s %d칸" % [" ".join(tile_names), details["label"], result["steps"]]
		&"DICE_TAROT":
			text += ("%s → 0칸, 턴 종료" % details["name"]) if result["ends_turn"] else ("%s → %d칸" % [details["name"], result["steps"]])
			if details.has("bonus"):
				text += "  (매달린 남자의 축복 +%d칸 포함)" % int(details["bonus"])
			if details.has("blessing_booked"):
				text += "  다음 굴림에 +%d칸 축복 예약!" % int(details["blessing_booked"])
		&"DICE_YACHT":
			var dice_text: String = " ".join(PackedStringArray((details["dice"] as Array).map(func(face: Variant) -> String: return str(face))))
			if bool(result.get("can_continue", false)):
				text += "[%s] %s (예상 %d칸) 남은 다시 굴리기 %d회" % [dice_text, details["label"], int(details["preview_steps"]), int(details["rerolls_left"])]
			else:
				text += "[%s] %s → %d칸 이동 확정" % [dice_text, details["label"], result["steps"]]
		&"DICE_BLACKJACK":
			var card_text: String = " ".join(PackedStringArray((details["cards"] as Array).map(func(rank: Variant) -> String: return ToolBlackjack.card_name(int(rank)))))
			if bool(details.get("bust", false)):
				text += "[%s] 합계 %d - BUST! 0칸, 턴 종료" % [card_text, int(details["total"])]
			elif bool(details.get("blackjack", false)):
				text += "[%s] 합계 21 BLACKJACK! → %d칸" % [card_text, result["steps"]]
			elif bool(result.get("can_continue", false)):
				text += "[%s] 합계 %d (스탠드하면 %d칸)" % [card_text, int(details["total"]), int(details["preview_steps"])]
			else:
				text += "[%s] 스탠드: 합계 %d → %d칸 이동 확정" % [card_text, int(details["total"]), result["steps"]]
		&"DICE_PINBALL":
			text += "구슬이 [%s] 구멍에 골인 → %d칸" % ["★10" if int(details["value"]) == 10 else str(details["value"]), result["steps"]]
		&"DICE_STOCK":
			text += StockChartView.caption(details, int(result["steps"]))
		&"DICE_DARTS":
			text += ToolDarts.hit_text(details, int(result["steps"]))
		&"DICE_OMIKUJI":
			text += OmikujiView.caption(details, int(result["steps"]))
		&"DICE_ICECREAM":
			text += IceCreamView.caption(details, int(result["steps"]))
		&"DICE_COOKIE":
			text += FortuneCookieView.caption(details, int(result["steps"]))
		&"DICE_CAPSULE":
			text += CapsuleGachaView.caption(details, int(result["steps"]))
		&"DICE_PIRATE":
			text += PirateBarrelView.caption(details, int(result["steps"]), bool(result.get("can_continue", false)))
		&"DICE_SCRATCH":
			var faces: PackedStringArray = []
			for cell: int in (details["cells"] as Array).size():
				faces.append(("★" if bool((details["gold"] as Array)[cell]) else "") + ToolScratchLottery.SUITS[int((details["cells"] as Array)[cell])])
			text += "[%s] 당첨 %s · %s" % [" ".join(faces), ToolScratchLottery.SUITS[int(details["winning"])], ScratchTicketView.caption(details, int(result["steps"]))]
		&"REVOLVER":
			if details["fired"]:
				text += "뿅! 깃발 발사 · 누적 %d칸 사라짐, 턴 종료" % details["lost"]
			else:
				text += ("%d칸 이동 확정" if details.get("voluntary",false) or not result.get("can_continue",false) else "찰칵! 누적 %d칸") % result["steps"]
		_: text += "%d칸" % result["steps"]
	# HANDOFF-091·092: 화면 알약 문구에서 칸수를 뺐으므로 기록 줄에는 칸수를 덧붙여 남긴다.
	if LOG_STEP_SUFFIX_TOOLS.has(StringName(result["tool_id"])) and not bool(result.get("ends_turn", false)):
		text += " → %d칸" % int(result["steps"])
	if result["reroll"]:
		text += "  ★ 재굴림!"
	return text


const LOG_STEP_SUFFIX_TOOLS: Array[StringName] = [&"DICE_STOCK", &"DICE_DARTS", &"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE", &"DICE_PIRATE", &"DICE_SCRATCH"]


func _log_move(data: Dictionary) -> void:
	var pawn_id: int = data["pawn_id"]
	var text: String = "[이동] %s" % _pawn_name(pawn_id)
	if data["canceled"]:
		text += " 이동 취소됨" + (" (무인도에 갇혀 있음: 짝수 눈금이 필요)" if data["jailed"] else " (교칙)")
	else:
		text += " 경로 %s" % str(data["path"])
	if data["released"]:
		text += "  무인도 탈출!"
	if data["bounced"]:
		text += "  결승선에서 튕겨 나옴"
	if data["warped"]:
		text += "  점프·옷장 워프"
	if data["stopped_early"]:
		text += "  이동 중단"
	if not (data["captured"] as Array).is_empty():
		text += "  [잡기] %s" % str(data["captured"])
	if data["extra_turn"]:
		text += "  (추가 턴)"
	if data["bonus_roll"]:
		text += "  (사기 윷: 추가 굴림)"
	if not (data["law_notes"] as Array).is_empty():
		text += "  [법전] 이동 변조: %s" % ", ".join(data["law_notes"])
	if not (data["ability_notes"] as Array).is_empty():
		text += "  [능력] %s" % ", ".join(data["ability_notes"])
	if not (data["destroyed"] as Array).is_empty():
		text += "  [증기선] 상대 설치물 파괴 %d개" % (data["destroyed"] as Array).size()
	if int(data["dog_cards"]) > 0:
		text += "  [강아지] 지나친 특수 발판에서 카드 %d장" % data["dog_cards"]
	if int(data.get("booster_cards", 0)) > 0:
		text += "  [미니카] 부스터 발판: 카드 %d장" % data["booster_cards"]
	if int(data.get("defused_cards", 0)) > 0:
		text += "  [지뢰찾기] 함정 해체 카드 %d장" % data["defused_cards"]
	if data["pushed_back"]:
		text += "  [백돌 방어막] 잡을 수 없어 함께 섭니다"
	if data["hotel_built"]:
		text += "  호텔 건설"
	if int(data["salary_cards"]) > 0:
		text += "  [비행기] 반환점 통과: 카드 %d장" % data["salary_cards"]
	if data["drawn_card"] != &"":
		text += "  [빵집] 카드 획득"
	if not (data["effects"] as Array).is_empty():
		text += "  교칙 효과 %s" % str(data["effects"])
	_log_line(text, PLAYER_COLORS[state.get_pawn(pawn_id).owner_id])


func _log_line(text: String, color: Color) -> void:
	text = L10n.t(text)
	if _log == null:
		return
	if text.is_empty():
		return
	_log.append_text("[color=#%s]%s[/color]\n" % [color.to_html(false), text])
	# 메모리 보호: 디버그 전체 로그도 오래된 줄부터 버린다 (RichTextLabel은 지우지 않으면 끝없이 커진다)
	while _log.get_paragraph_count() > DEBUG_LOG_LINES:
		_log.remove_paragraph(0)
	# 상단 리본의 토스트: 가장 최근 이벤트 한 줄 요약
	if _toast_label != null:
		_toast_label.text = text
		_toast_label.add_theme_color_override("font_color", color.lightened(0.25))


func _pawn_name(pawn_id: int) -> String:
	var pawn: PlayerPawn = state.get_pawn(pawn_id) if state != null else null
	if pawn == null:
		return "말#%d" % pawn_id
	return "P%d-말%d" % [pawn.owner_id, pawn.slot]


# ---------------------------------------------------------------------------
# 액션 로그: 누가 무엇을 했는지 (굴림·카드·방어·함정·처치·필살기·증강·법전)
# ---------------------------------------------------------------------------

func _build_action_log() -> void:
	_action_log = ActionLogPanel.new()
	_action_log.link_clicked.connect(_on_log_link)
	add_child(_action_log)
	_action_log.place(ACTION_LOG_POS)
	# 내 프로필을 없애면서 [내 증강] 확인 버튼을 로그 머리로 옮겼다 (올리면 미리 보기, 누르면 고정).
	var augments_button: Button = _make_button("내 증강", Callable(), 12, Color("3b4a6b"), 4)
	augments_button.name = "MyAugmentsButton"
	augments_button.focus_mode = Control.FOCUS_NONE
	augments_button.pressed.connect(func() -> void: _tip_toggle(augments_button, func() -> void: _fill_profile_tip(local_player_id)))
	_bind_tip(augments_button, func() -> void: _fill_profile_tip(local_player_id))
	_action_log.add_header_button(augments_button)


## BBCode에 넣을 글자: 대괄호가 태그로 읽히지 않게 바꾼다.
func _bb(text: String) -> String:
	return text.replace("[", "[lb]")


## [이름] 꼴로 감싼다.
## 기록 속 카드 이름: 누르면 그 카드를 크게 보여 준다 (효과 글은 알림 대신 여기서 본다, 1.3.1).
func _card_link(card_id: StringName) -> String:
	var card: BaseCard = CardRegistry.get_card(card_id)
	if card == null:
		return ""
	return "[url=card:%s]%s[/url]" % [card_id, _bq(card.display_name)]


func _on_log_link(meta: String) -> void:
	if meta.begins_with("card:"):
		var card_id := StringName(meta.trim_prefix("card:"))
		if CardRegistry.get_card(card_id) != null:
			_open_zoom(local_player_id, card_id, true)


func _bq(text: String) -> String:
	if text.begins_with("["):
		return _bb(text)  # 이미 [분류] 이름 꼴이면 괄호를 겹치지 않는다
	return "[lb]%s]" % _bb(text)


## 🟦 컴퓨터 2 (플레이어 색).
## 사건 자막에 올릴 줄인가: 정말 큰 사건(처치·사출·법전·순위 확정·포위망·결투·게임 종료)만 올린다. 굴림·카드·함정 같은 나머지는 로그에만 남는다.
## 1.3.1 글 줄이기: 위쪽 자막은 쓰지 않는다. 자막에 오르던 처치·사출·법전·포위망·결투·순위는 모두 컷인·도장·알림이 따로 있고, 글은 기록 창에 남는다.
static func caption_worthy(_text: String) -> bool:
	return false



## 강조할 중요한 사건인가 (처치·사출·함정 밟음·방어·카드 발동·필살기·법전·순위 등).
static func is_important_record(text: String) -> bool:
	for word: String in IMPORTANT_WORDS:
		if text.contains(word):
			return true
	return false


## 지금 사람이 앉은 자리인가 (싱글의 컴퓨터·온라인의 봇 자리가 아님).
func _is_human_seat(player_id: int) -> bool:
	if net != null:
		return not net.is_bot(player_id)
	return not (ai_mode and _bot != null and _bot.is_bot(player_id))


func _log_who(player_id: int) -> String:
	if not PLAYER_COLORS.has(player_id):
		return "[color=#ced4da]중립[/color]"
	return "[color=#%s]%s[/color]" % [(PLAYER_COLORS[player_id] as Color).lightened(0.3).to_html(false), _bb(_player_name(player_id))]  # 이름 색이 곧 플레이어 표시 (■ 표식은 1.3.1에 뺐다)


## 액션 로그의 ──── N라운드 ──── 구분선: 그 라운드의 어떤 줄보다 먼저, 한 번만 적는다.
## 엔진은 라운드 시작 -> 템포 업 -> 증강 드래프트 순서지만, 화면의 증강 기록은 [선택한 증강] 공개 때(연출 큐) 적히므로
## 구분선을 라운드 알림 때 바로 적으면 증강 기록이 구분선 위아래로 갈라져 보였다.
func _log_round_divider(round_number: int) -> void:
	if _action_log == null or round_number <= _divider_round:
		return
	_divider_round = round_number
	_action_log.add_entry("[color=#ffd43b]──── %d라운드 ────[/color]" % round_number)


## 액션 로그 한 줄: [R3] 🟦 컴퓨터 2 : 내용 (player_id가 -1이면 이름 없이).
## 연출을 켠 화면에서는 연출 큐를 따라 그 장면이 나올 때 적는다 (결과를 먼저 흘리지 않는다). late는 사출처럼 맨 뒤 연출과 함께 적는다.
## now: 연출 큐의 한 단계 안에서 부를 때 (그 연출과 같은 순간에 바로 적는다).
func _record(player_id: int, text: String, tag: String = "", late: bool = false, now: bool = false, show_caption: bool = true) -> void:
	if _action_log == null or state == null:
		return
	# 1.3.1 글 줄이기: 줄마다 붙던 [R3]은 뺐다 (라운드 구분선이 있다). 증강처럼 꼬리표가 있는 줄만 [증강]을 붙인다.
	var round_tag: String = "[color=#868e96][lb]%s][/color] " % tag if tag != "" else ""
	var line: String = "%s%s : %s" % [round_tag, _log_who(player_id), text] if player_id >= 1 else "%s%s" % [round_tag, text]
	var log_panel: ActionLogPanel = _action_log
	var round_number: int = state.round_number
	var caption_line: String = "%s  %s" % [_log_who(player_id), text] if player_id >= 1 else text
	var shown: bool = show_caption and caption_worthy(text)
	var important: bool = shown and is_important_record(text)
	var caption: EventCaption = _caption
	var add: Callable = func() -> void:
		if is_instance_valid(log_panel):
			_log_round_divider(round_number)  # 그 라운드의 첫 줄보다 구분선이 먼저 (증강 공개는 라운드 알림보다 늦게 적힌다)
			log_panel.add_entry(line)
		if shown and is_instance_valid(caption):
			caption.push(caption_line, important)
	if not _fx_on() or now:
		add.call()
	elif important and pacing_enabled:
		# 중요한 사건: 자막을 띄운 뒤 다음 연출 전에 읽을 틈을 둔다 ("방금 뭐였지?" 방지)
		var read_then: Callable = func() -> void:
			add.call()
			await get_tree().create_timer(IMPORTANT_BEAT_SECONDS * minf(_pace(), 1.7)).timeout
		if late:
			_enqueue_late(read_then)
		else:
			enqueue_step(read_then)
	elif late:
		_enqueue_late(add)
	else:
		enqueue_step(add)


func _record_roll(data: Dictionary) -> void:
	var result: Dictionary = data["result"]
	if bool(result.get("can_continue", false)):
		return  # 이어지는 굴림(룰렛 생존·야추 다시 굴리기)은 최종 결과만 적는다
	var player_id: int = int(data["player_id"])
	_record(player_id, "%s 굴림 → %s" % [_bq(state.tools[player_id].display_name), _bb(_roll_text(data))])


## Own food is eaten in the center without a portrait; other seats use their avatar.
func _play_cucumber_eat(player_id: int, mint: bool = false) -> void:
	if not _fx_on() or not _profiles.has(player_id):
		return
	var avatar: Control = _profiles[player_id]["avatar"]
	var own_food := player_id == local_player_id
	if not own_food and not avatar.is_visible_in_tree():
		return
	var stage_name := "MintChocolateEat" if mint else "CucumberEat"
	var stage: Control = get_node_or_null(stage_name)
	if stage == null:
		stage = preload("res://scenes/cucumber_eat_fx.gd").new()
		stage.name = stage_name
		add_child(stage)
	stage.bite_sound = &"" if mint else &"cucumber_bite"
	stage.upright_food = mint or own_food
	stage.flesh_color = Color("b5f3ce") if mint else Color(0.84, 0.94, 0.61)
	var face: Rect2 = avatar.get_global_rect()
	var path := "res://assets/fx/mint_chocolate/cone.png" if mint else "res://assets/board/structures/CUCUMBER_V01.png"
	var art: Dictionary = PawnArt.load_sprite([path])
	var local_from_screen: Transform2D = get_global_transform_with_canvas().affine_inverse()
	var mouth: Vector2 = local_from_screen * (face.position + face.size * Vector2(0.43, 0.80))
	var toward := local_from_screen * (get_viewport_rect().size * 0.5)
	var height := clampf(face.size.y * 1.15, 90.0, 150.0)
	if own_food:
		height = 210.0
		mouth = toward - Vector2(0, height * 0.5)
		toward = mouth + Vector2.DOWN * height
	stage.begin(art, mouth, toward, height, _motion_pace())
	var generation: int = _fx_generation
	while generation == _fx_generation and is_instance_valid(stage) and stage.busy():
		await get_tree().process_frame
	if mint and is_instance_valid(stage):
		stage.queue_free()


func _play_emergency_repair(player_id: int) -> void:
	if not _fx_on() or not _profiles.has(player_id):
		return
	var stage := preload("res://scenes/emergency_repair_fx.gd").new()
	stage.name = "EmergencyRepair"
	stage.z_index = 45
	stage.pace = _motion_pace()
	stage.position = get_global_transform_with_canvas().affine_inverse() * (get_viewport_rect().size * 0.5)
	add_child(stage)
	var generation := _fx_generation
	while generation == _fx_generation and is_instance_valid(stage) and stage.busy():
		await get_tree().process_frame
	if is_instance_valid(stage):
		stage.queue_free()


func _play_appease_release(player_id: int) -> void:
	if not _fx_on() or not _profiles.has(player_id):
		return
	var stage := Control.new()
	stage.name = "AppeaseRelease"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.z_index = 45
	add_child(stage)
	var avatar: Control = _profiles[player_id]["avatar"]
	var profile: Control = _profiles[player_id]["panel"]
	var hosts: Array[Control] = [avatar, profile]
	if player_id == local_player_id and _dock != null:
		hosts.append(_dock)
	if player_id == local_player_id and _pawn_bar != null:
		hosts.append(_pawn_bar)
	var local_from_screen := get_global_transform_with_canvas().affine_inverse()
	var at := local_from_screen * _profile_center(player_id)
	var pace := _motion_pace()
	var tween := create_tween()
	tween.set_parallel(true)
	for host: Control in hosts:
		for node_name: String in ["Stamp_ban", "Stamp_skip", "HackStatus"]:
			var mark := host.get_node_or_null(node_name) as CanvasItem
			if mark == null:
				continue
			mark.reparent(stage, true)
			tween.tween_property(mark, "position:y", -36.0, 0.85 / pace).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tween.tween_property(mark, "modulate:a", 0.0, 0.65 / pace).set_delay(0.2 / pace)
	_impact_ring(at, Color("b5f3da"), 54.0)
	_burst_shards(at, Color("d8ffe9"), 9)
	tween.tween_interval(0.9 / pace)
	tween.chain().tween_callback(stage.queue_free)


func _play_pira_loan(player_id: int) -> void:
	if not _fx_on() or not _profiles.has(player_id):
		return
	var stage := Node2D.new()
	stage.name = "PiraLoan"
	stage.z_index = 45
	add_child(stage)
	var card := Sprite2D.new()
	card.texture = TextureCache.fetch("res://assets/fx/pira/business_card.png")
	stage.add_child(card)
	var local_from_screen := get_global_transform_with_canvas().affine_inverse()
	var center := local_from_screen * (get_viewport_rect().size * 0.5)
	var destination := local_from_screen * _profile_center(player_id)
	var width := minf(get_viewport_rect().size.x * 0.46, 440.0)
	var shown_scale := Vector2.ONE * width / card.texture.get_width()
	card.position = center + Vector2(0, 40)
	card.scale = shown_scale * 0.72
	card.rotation = -0.12
	card.modulate.a = 0.0
	var pace := _motion_pace()
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "position", center, 0.3 / pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "scale", shown_scale, 0.3 / pace).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "rotation", 0.0, 0.3 / pace)
	tween.tween_property(card, "modulate:a", 1.0, 0.2 / pace)
	tween.chain().tween_interval(0.7 / pace)
	tween.chain().tween_property(card, "position", destination, 0.48 / pace).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(card, "scale", shown_scale * 0.18, 0.48 / pace)
	tween.parallel().tween_property(card, "rotation", 0.18, 0.48 / pace)
	tween.parallel().tween_property(card, "modulate:a", 0.0, 0.18 / pace).set_delay(0.3 / pace)
	await tween.finished
	stage.queue_free()
	_number_pop(destination, "+%d" % CardRegistry.param(&"ACT_24", CardLoan.BONUS), Color("ffe066"))
	await get_tree().create_timer(0.35 / pace).timeout


func _record_card(data: Dictionary) -> void:
	var player_id: int = int(data["player_id"])
	var card: BaseCard = CardRegistry.get_card(data["card_id"])
	var params: Dictionary = data.get("params", {})
	if bool(data.get("counter", false)):
		var entry: Dictionary = state.get_attack(int(params.get("attack", -1)))
		_record(player_id, "방어 %s 발동! → %s을(를) 받아침" % [_card_link(card.card_id), _bb(_attack_text(entry)) if entry.has("kind") else "공격"])
		return
	if card.category == GameEnums.CardCategory.TRAP:
		if card.corner_only:
			_record(player_id, "코너 함정 %s 설치! (%d번 코너)" % [_card_link(card.card_id), int(params.get("tile", -1))])
		else:
			_record(player_id, "은신 함정 설치!")  # 은신 함정은 종류도 위치도 남기지 않는다
		return
	var detail: String = ""
	if params.has("target_player"):
		detail = " → %s" % _log_who(int(params["target_player"]))
		if _is_human_seat(int(params["target_player"])):
			_mark_spotlight()  # AI가 사람을 겨눈 카드: 그 턴은 보통 속도로 보여 준다
	elif params.has("tile"):
		detail = " (%d번 타일)" % int(params["tile"])
	_record(player_id, "%s 사용!%s" % [_card_link(card.card_id), detail], "", false, false, card.card_id != &"ACT_23")


## 말이 출발선으로 날아갔다: 다른 사람이 보냈으면 처치, 아니면 사출.
## now: 처치 연출 단계 안에서 부르면 그 순간 바로 적는다 (아니면 이동 연출이 끝난 뒤로 미룬다).
## cause: 함정으로 날아갔으면 그 함정 카드 ID (처치 기록 뒤에 [지뢰]처럼 원인을 붙인다).
func _record_ejection(pawn_id: int, by_player: int, now: bool = false, cause: StringName = &"") -> void:
	var victim: PlayerPawn = state.get_pawn(pawn_id)
	if victim == null:
		return
	var label: String = _bq("%d번 말" % victim.slot)
	if _player_ids.has(by_player) and by_player != victim.owner_id:
		var cause_card: BaseCard = CardRegistry.get_card(cause) if cause != &"" else null
		if cause_card != null and cause_card.category != GameEnums.CardCategory.TRAP:  # 단체 이동 카드(ACT_29·ACT_34)가 날렸다: 카드 이름을 붙인다
			_record(by_player, "%s의 %s 처치! (카드 [%s])" % [_log_who(victim.owner_id), label, L10n.t(cause_card.display_name)], "", true, now)
		elif cause_card != null:  # 직접 잡은 게 아니라 설치해 둔 함정이 잡았다: 원인을 밝힌다
			_record(by_player, "%s의 %s 처치! (설치한 [%s]에 걸림)" % [_log_who(victim.owner_id), label, L10n.t(cause_card.display_name)], "", true, now)
		else:
			_record(by_player, "%s의 %s 처치!" % [_log_who(victim.owner_id), label], "", true, now)
	else:
		_record(victim.owner_id, "%s이(가) 출발선으로 사출" % label, "", true, now)


func _card_name(card_id: StringName) -> String:
	var card: BaseCard = CardRegistry.get_card(card_id)
	return card.display_name if card != null else str(card_id)


func _attachment_name(attachment_id: String) -> String:
	match attachment_id:
		"TRP_01": return "거울의 힘"
		"TRP_02": return "나락"
		"TRP_03": return "지뢰"
		"TRP_05": return "도미노 연쇄"
		"TRP_06": return "바나나 껍질"
		"TRP_07": return "스파이크"
		"TRP_08": return "강제 환승 포탈"
		"TRP_09": return "목둔 : 사탕수수밭"
		"TRP_C01": return "무인도"
		"TRP_C02": return "우이의 소원빌기"
		"TRP_C03": return "지나가는 상인"
		"TRP_10": return "뾰족한 성게"
		"TRP_11": return "역주행 표지판"
		"TRP_12": return "미믹 상자"
		"TRP_13": return "전기자석파"
		"TRP_C05": return "이프리트의 분노"
		"TRP_C04": return "물의 세례를 받아라"
		"TRP_CUKE": return "오이"
		"TRP_SYRUP": return "끈적 시럽"
		"TRP_TACK": return "미니 압정"
		"HOTEL": return "호텔"
	return attachment_id


## 주사위·판정 도구 결과를 보드 한가운데에 큼직하게 띄웠다가 서서히 사라지게 한다.
func _show_center_banner(text: String, color: Color) -> void:
	if _center_banner == null:
		return
	_center_label.text = text
	_center_label.add_theme_color_override("font_color", color)
	_center_banner.reset_size()
	_center_banner.position = _board_center() - _center_banner.size / 2.0
	_center_banner.modulate = Color.WHITE
	_center_banner.visible = true
	if _center_banner.has_meta("fade"):
		var previous: Tween = _center_banner.get_meta("fade")
		if previous != null and previous.is_valid():
			previous.kill()
	var tween: Tween = create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(_center_banner, "modulate:a", 0.0, 0.45)
	tween.tween_callback(func() -> void: _center_banner.visible = false)
	_center_banner.set_meta("fade", tween)


## 굴림 결과 띠를 바로 걷는다: 중앙 알림 카드가 뜨면 같은 자리에 문구 두 개가 겹치지 않게 한다 (이동 실패·친치로 삐끗·한 번 더 등).
func _dismiss_center_banner() -> void:
	if _center_banner == null or not _center_banner.visible:
		return
	if _center_banner.has_meta("fade"):
		var previous: Tween = _center_banner.get_meta("fade")
		if previous != null and previous.is_valid():
			previous.kill()
	_center_banner.visible = false


## 파워 게이지(굴림 버튼 위)와 판정 도구 연출기를 만든다.
func _build_roll_fx() -> void:
	_build_tool_stages()
	_danger_label = _make_label("▲ 위험! 라운드 종료 시 NPC에게 잡힙니다!", 22, Color("ff3b30"))
	_danger_label.name = "DangerWarning"
	_danger_label.position = Vector2(283.0, 104.0)
	_danger_label.size = Vector2(800.0, 34.0)
	_danger_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_danger_label.add_theme_constant_override("outline_size", 8)
	_danger_label.add_theme_color_override("font_outline_color", Color("2b0000"))
	_danger_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_danger_label.z_index = 20
	_danger_label.visible = false
	add_child(_danger_label)
	_presenter = RollPresenter.new()
	_presenter.result_shown.connect(_on_presenter_result_shown)
	add_child(_presenter)
	_roll_history = RollHistory.new()
	add_child(_roll_history)
	_draw_fx = CardDrawFX.new()
	_draw_fx.name = "CardDrawFX"
	_draw_fx.z_index = 30
	_draw_fx.face_builder = _make_card_face
	_draw_fx.landed.connect(_on_drawn_card_landed)
	_draw_fx.drained.connect(_refresh_all)
	add_child(_draw_fx)
	_layout_card_deck()
	_super_fx = SuperFX.new(self)
	_announcer = EventAnnouncer.new()
	_announcer.center_busy = _center_busy_level
	add_child(_announcer)
	_announcer.drained.connect(func() -> void:
		if state != null:
			_fx_gate_open = false
			_fx_gates.clear()
			_fx_after_announcer()
			_refresh_all())
	_announcer.entry_finished.connect(_on_announcer_entry_finished)
	_announcer.entry_started.connect(func(_serial: int) -> void:
		_dismiss_center_banner()
		var extra:Control=_announcer._current.get("extra") as Control
		if extra!=null and extra.has_meta("card_preview_id") and _fx_on():
			var preview_id:StringName=StringName(extra.get_meta("card_preview_id"))
			if preview_id in [&"ACT_18",&"ACT_19",&"ACT_20"]:Sfx.play(&"meddle",-3.0)
			elif preview_id==&"CNT_08":Sfx.play(&"sword_cut",-5.0)
		var entry_tag: String = str(_announcer._current.get("tag", ""))
		if entry_tag == ATTACK_TAG and _fx_on():
			Sfx.play(&"attack_alert")
			screen_shake(10.0, 0.3)
		elif entry_tag == "함정 설치" and _fx_on():
			Sfx.play(&"trap_hidden"))


## 야추·블랙잭·핀볼의 중앙 오픈 스테이지를 만든다. 눈에 보이는 건 해당 도구를 쓰는 차례뿐이다.
func _build_tool_stages() -> void:
	_stage_yacht = YachtStage.new()
	_stage_yacht.position = Vector2(683.0, 282.0) - YachtStage.STAGE_SIZE / 2.0  # 2026-11: 족보 판을 위로 올려 아래쪽(기물 독·손패)과 멀어지게
	_stage_yacht.visible = false
	_stage_yacht.z_index = 5
	_stage_yacht.start_pressed.connect(_on_stage_start)
	call_deferred("_attach_yacht_gauges")  # 야추도 꾹 눌러 던지는 힘을 모은다 (버튼은 스테이지가 트리에 들어간 뒤 생긴다)
	_stage_yacht.reroll_pressed.connect(_on_yacht_reroll)
	_stage_yacht.confirm_pressed.connect(_on_stage_stand)
	add_child(_stage_yacht)
	_stage_blackjack = BlackjackStage.new()
	_stage_blackjack.position = Vector2(683.0, 335.0) - BlackjackStage.STAGE_SIZE / 2.0
	_stage_blackjack.visible = false
	_stage_blackjack.z_index = 5
	_stage_blackjack.start_pressed.connect(_on_stage_start)
	_stage_blackjack.hit_pressed.connect(_on_blackjack_hit)
	_stage_blackjack.stand_pressed.connect(_on_stage_stand)
	add_child(_stage_blackjack)
	_stage_pinball = PinballStage.new()
	_stage_pinball.launch_requested.connect(_on_roll_pressed)
	_stage_pinball.position = Vector2(683.0, 335.0) - PinballStage.STAGE_SIZE / 2.0
	_stage_pinball.visible = false
	_stage_pinball.z_index = 5
	add_child(_stage_pinball)


## 굴림 결과 연출기(리볼버·룰렛·주사위 투척 등)가 아직 화면에 남아 있는가.
## 화면 가운데를 다른 연출이 쓰고 있는가 (EventAnnouncer.center_busy): 다음 중앙 알림은 이것들이 비킬 때까지 기다린다.
## 2 = 사람이 고르는 방어 팝업 (닫힐 때까지), 1 = 잠깐 쓰는 연출 (최대 3초), 0 = 비었음.
func _center_busy_level() -> int:
	if _reaction_popup != null and is_instance_valid(_reaction_popup) and _reaction_popup.visible:
		return 2
	if _capture_cutin != null and _capture_cutin.busy():
		return 1
	if _presenter_showing():
		return 1
	if _duel_arena != null and is_instance_valid(_duel_arena) and _duel_arena.visible:
		return 1
	if _review_overlay != null and is_instance_valid(_review_overlay):
		return 1
	if _stack_overlay != null and is_instance_valid(_stack_overlay):
		return 1
	return 0


func _presenter_showing() -> bool:
	return _presenter != null and _presenter.visible


## 지금 차례가 아닌 사람의 굴림 연출이 아직 화면에 있는가: 결과 연출기, 또는 내 차례가 끝난 뒤에도 마저 도는 내 리볼버·룰렛 패드.
func _foreign_roll_fx() -> bool:
	return _presenter_showing() or (_roll_pad != null and _roll_pad.active and manager.current_player_id() != _dock_owner())


## 이 도구의 중앙 스테이지 (야추·블랙잭·핀볼이 아니면 null).
func _stage_for(tool_id: StringName) -> Control:
	match tool_id:
		&"DICE_YACHT": return _stage_yacht
		&"DICE_BLACKJACK": return _stage_blackjack
		&"DICE_PINBALL": return _stage_pinball
	return null


func _is_stage_tool(tool_id: StringName) -> bool:
	return tool_id == &"DICE_YACHT" or tool_id == &"DICE_BLACKJACK" or tool_id == &"DICE_PINBALL"


## 지금 굴리는 사람의 도구에 맞는 스테이지만 보여 주고 엔진 상태에 맞춘다 (남의 차례에도 굴리는 모습이 보인다).
func _refresh_tool_stage() -> void:
	if manager.is_game_over:
		for other: Control in [_stage_yacht, _stage_blackjack, _stage_pinball]:other.hide()
		return
	var current: int = manager.current_player_id()
	var tool: BaseJudgmentTool = state.tools[current]
	var stage: Control = _stage_for(tool.tool_id)
	for other: Control in [_stage_yacht, _stage_blackjack, _stage_pinball]:
		if other != null and other != stage and not other.get("active"):
			other.visible = false
	if stage == null:
		return
	var turn_key: String = "%d:%d:%s" % [state.round_number, current, tool.tool_id]
	if turn_key != _stage_turn_key and not tool.has_pending_state() and not bool(stage.get("active")):
		_stage_turn_key = turn_key
		stage.call("reset")
	# 굴리기 화면은 앞선 연출이 다 끝난 뒤에만 뜬다. 이미 굴리는 중(연출·야추 중간 상태)이면 그대로 둔다.
	# 앞 사람의 다른 스테이지가 아직 굴러가는 중이거나, 방어 팝업이 떠 있으면 이 스테이지를 겹쳐 띄우지 않는다.
	var other_rolling: bool = false
	for other: Control in [_stage_yacht, _stage_blackjack, _stage_pinball]:
		if other != null and other != stage and other.visible and bool(other.get("active")):
			other_rolling = true
	var popup_open: bool = _reaction_popup != null and is_instance_valid(_reaction_popup)
	var in_roll: bool = _roll_view_allowed() and not other_rolling and not popup_open
	if tool is ToolPinball and (_pinball_ready_key!=_pinball_key() or manager.current_state!=TurnManager.State.PHASE_ROLL_WAIT):in_roll=false
	# 굴림 연출(_fx_busy)이 다른 도구의 연출기(_presenter)라면 앞 사람의 굴림이다: 이 스테이지를 그 위에 겹쳐 띄우지 않는다.
	var mid_roll: bool = bool(stage.get("active")) or (not popup_open and not other_rolling and ((_fx_busy and not _foreign_roll_fx()) or (tool.has_pending_state() and not (_announcer != null and _announcer.holding()))))
	stage.set("instant", instant_roll_for_test)
	stage.visible = in_roll or mid_roll
	if _choice_overlay!=null or _zoom_view!=null or popup_open:stage.visible=false
	if stage == _stage_yacht:
		_sync_yacht_case()
	elif stage == _stage_blackjack:
		_sync_stage_card_view(_stage_blackjack, &"DICE_BLACKJACK")
	elif stage == _stage_pinball:
		_sync_stage_card_view(_stage_pinball, &"DICE_PINBALL")
	var acting: bool = not _roll_button.disabled
	if stage == _stage_pinball:
		_stage_pinball.set_waiting_caption(_is_bot_turn() or (net != null and current != local_player_id), _player_name(current))
	if stage == _stage_yacht:
		_stage_yacht.sync(tool as ToolYacht, acting)
	elif stage == _stage_blackjack:
		_stage_blackjack.sync(tool as ToolBlackjack, acting)


func _on_stage_start() -> void:
	var charged: float = _take_charge()
	_roll_with_power(charged if charged >= 0.0 else 0.5, charged >= 0.0)

func _pinball_key() -> String:
	# The host can acknowledge proceed later. Do not invalidate the local request
	# when phase_serial changes; an actual roll consumes readiness instead.
	return "%d:%d:%d:%d" % [state.get_instance_id(),state.round_number,manager.current_player_id(),state.tools[manager.current_player_id()].get_instance_id()]

## Godot caps CanvasItem z_index at 4096; use an independent high-priority canvas.
func _priority_modal(control: Control) -> void:
	var host:=CanvasLayer.new();host.name="PriorityModal";host.layer=10000
	add_child(host);control.reparent(host)
	control.tree_exited.connect(func() -> void:
		if is_instance_valid(host) and not host.is_queued_for_deletion():host.queue_free())


func _on_yacht_reroll(keep: Array) -> void:
	if manager.is_game_over or _ui_busy() or _is_bot_turn() or manager.current_state != TurnManager.State.PHASE_ROLL_WAIT:
		return
	var charged: float = _take_charge()
	_pending_power = charged if charged >= 0.0 else 0.5
	var yacht_params: Dictionary = {"keep": keep}
	if charged >= 0.0:
		yacht_params["power"] = charged
	_act(&"roll", yacht_params)


func _on_blackjack_hit() -> void:
	if manager.is_game_over or _ui_busy() or _is_bot_turn() or manager.current_state != TurnManager.State.PHASE_ROLL_WAIT:
		return
	Sfx.play(&"card_get")
	_act(&"roll")


## 야추의 [현재 족보로 이동 확정]과 블랙잭의 [스탠드].
func _on_stage_stand() -> void:
	if manager.is_game_over or _ui_busy() or _is_bot_turn() or manager.current_state != TurnManager.State.PHASE_ROLL_WAIT:
		return
	_act(&"stop")


## 엔진이 확정한 굴림 결과를 연출한 뒤 로그·중앙 배너로 공개한다. 연출 중에는 입력을 잠가 결과가 먼저 새지 않게 한다.
func _handle_roll_event(data: Dictionary) -> void:
	data = data.duplicate()
	data["_history_turn"] = _roll_turn_serial
	_hero_roll_serial += 1
	data["_hero_serial"] = _hero_roll_serial
	_hero_pending = data
	var result: Dictionary = data["result"]
	var tool_id: StringName = result["tool_id"]
	_roll_history.arm(_roll_turn_serial,int(data["player_id"]),tool_id)
	if _announcer != null:
		_announcer.dismiss_soft()  # 굴림이 시작되면 남아 있는 차례·라운드 안내 배너는 걷는다 (주사위와 겹치지 않게)
	_presenter.instant = instant_roll_for_test
	_presenter.toss_from = _profile_center(int(data["player_id"]))  # 기본 주사위·친치로·윷은 굴린 사람 프로필에서 마당으로 던진다
	# 1.3.1 제자리 점프: 굴리기 버튼 위 보드에 놓여 있던 내 주사위(소품)가 그 자리에서 튀어 오르며 구른다 (소품은 그 순간 숨긴다)
	_presenter.hop_from = Vector2(INF, INF)
	_presenter.hop_pose = null
	_presenter.place_from = Vector2(INF, INF)
	# 내가 꺼내 놓은 과녁·해적 통으로 굴렸으면 결과 연출이 다시 떨어뜨리지 않는다 (같은 자리에서 이어 간다)
	_presenter.skip_place = GATED_TAKE_OUT.has(tool_id) and int(data["player_id"]) == _dock_owner() and not _is_bot_turn()
	_presenter.anchor_view_at = Vector2(INF, INF)
	_presenter.dart_start_turn = 0.0
	if _presenter.skip_place and tool_id == &"DICE_DARTS" and _dart_idle != null:
		_presenter.anchor_view_at = _dart_idle.position + _dart_idle.size * 0.5
		_presenter.dart_start_turn = _dart_idle.face_turn()  # 돌던 과녁 판이 그 각도에서 이어 돈다
	elif _presenter.skip_place and tool_id == &"DICE_PIRATE" and _pirate_idle != null:
		_presenter.anchor_view_at = _pirate_idle.position + _pirate_idle.size * 0.5
	elif _presenter.skip_place and tool_id == &"DICE_FISHING" and _fishing_idle != null:
		_presenter.anchor_view_at = _fishing_idle.position + _fishing_idle.size * 0.5
	var rest: Dictionary = _rest_prop_seen
	if not rest.is_empty() and rest["tool"] == tool_id and tool_id in [&"D6", &"CHINCHIRO", &"YUT"] and int(data["player_id"]) == _dock_owner() \
			and int(data["player_id"]) == int(rest["player"]) and Time.get_ticks_msec() - int(rest["msec"]) < 2500:
		_presenter.hop_from = rest["center"]
		_presenter.hop_scale = rest["scale"]
		_presenter.hop_pose = rest["pose"]
		if _rest_prop != null:
			_rest_prop.visible = false
	_rest_prop_seen = {}
	var details: Dictionary = result["details"]
	if _choice_overlay is V140DirectControl and (_choice_overlay as V140DirectControl).tool_id == tool_id and int(data["player_id"]) == _dock_owner():
		if instant_roll_for_test:
			_close_choice()
			_reveal_roll(data)
		else: await _play_v140_control(data)
		return
	if _is_stage_tool(tool_id):
		_handle_stage_roll(data)
		return
	# Stopping is a cash-out, not another trigger pull or cylinder advance.
	if tool_id in [&"REVOLVER", &"DICE_PIRATE"] and bool(details.get("voluntary",false)):
		_fx_serial += 1
		_presenter.cancel()
		_fx_busy = false
		if tool_id == &"REVOLVER":
			_roll_pad.cancel_spin()
			_roll_pad.reset_revolver()
		_reveal_roll(data)
		_refresh_all()
		return
	# A quick second pull must not be covered by the previous safe-result banner.
	if _center_banner != null:
		_center_banner.hide()
		if _center_banner.has_meta("fade"):
			var fade: Tween = _center_banner.get_meta("fade")
			if fade != null and fade.is_valid(): fade.kill()
	var local_table := int(data["player_id"])==_dock_owner() and not _is_bot_turn()
	if not instant_roll_for_test and local_table and (tool_id==&"HOLDEM" or (tool_id==&"DICE_HWATU" and _tool_pick!=null and _tool_pick.revealing)):
		await _play_table_roll(data)
		return
	var on_pad: bool = int(data["player_id"]) == _dock_owner() and ((tool_id == &"LIFE_ROULETTE" and _roll_pad.kind == RollPad.Kind.ROULETTE) or (tool_id == &"REVOLVER" and _roll_pad.kind == RollPad.Kind.REVOLVER))
	if on_pad and not instant_roll_for_test:
		var pad_generation: int = _fx_generation
		_fx_serial += 1
		var pad_serial: int = _fx_serial
		_fx_busy = true
		_refresh_controls()
		if tool_id == &"LIFE_ROULETTE":
			await _roll_pad.play_spin(int(details["face"]), _pending_power)
		else:
			await _roll_pad.play_trigger(bool(details["fired"]),int(details.get("accumulated",0)),int(details.get("lost",0)),bool(result.get("can_continue",false)))
		if pad_generation != _fx_generation or pad_serial != _fx_serial:
			return
		_fx_busy = false
		_reveal_roll(data)
		_refresh_all()
		return
	if on_pad:
		if tool_id == &"LIFE_ROULETTE":
			_roll_pad.play_spin(int(details["face"]), _pending_power)
		else:
			_roll_pad.play_trigger(bool(details["fired"]),int(details.get("accumulated",0)),int(details.get("lost",0)),bool(result.get("can_continue",false)))
	if instant_roll_for_test or not RollPresenter.supports(tool_id):
		_reveal_roll(data)
		return
	var generation: int = _fx_generation
	_fx_serial += 1
	var serial: int = _fx_serial
	_fx_busy = true
	_refresh_controls()
	if tool_id in [&"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE", &"DICE_PIRATE", &"DICE_SCRATCH"]:
		_roll_button.hide()  # 중앙 소품을 덮는 굴리기 버튼은 연출 종료 후 다시 갱신한다.
	_presenter.hold_owner = int(data["player_id"])
	# 직접 조작 (1.3.1): 이 화면에서 굴린 사람이면 슬롯 릴을 직접 멈추고 복권을 직접 긁는다 (컴퓨터·다른 기기의 사람은 자동)
	var roller_id: int = int(data["player_id"])
	_presenter.interactive = roller_id == _dock_owner() and not _is_bot_turn() and (net == null or not net.is_bot(roller_id))
	if CARD_TABLE_TOOLS.has(tool_id):
		_enter_card_view(tool_id)  # 카드는 알까기 시점(위에서 내려다본 판)으로 펼친 판 위에 깐다
		_presenter.center = _card_table_center()
		_presenter.table_scale = 1.3  # 당겨 본 판 가운데: 판이 커진 만큼 카드도 크게
	_presenter.result_hold_time = HERO_COUNTER_HOLD * _motion_pace()  # 결과 소품과 칸수 카운터가 같이 사라진다
	await _presenter.play(tool_id, result, _pending_power, int(data.get("chain_index", 0)) > 0)
	if generation != _fx_generation or serial != _fx_serial:
		return
	if CARD_TABLE_TOOLS.has(tool_id) and not bool(result.get("can_continue", false)) and not _stack_continues(result):
		await _leave_card_view()
		if generation != _fx_generation or serial != _fx_serial:
			return
	_fx_busy = false
	_reveal_roll(data)
	_refresh_all()


## These cards stay on their table from the first deal until the final result.
func _play_table_roll(data: Dictionary) -> void:
	var result: Dictionary=data["result"]
	var details: Dictionary=result.get("details",{})
	var generation:=_fx_generation
	_fx_serial+=1
	var serial:=_fx_serial
	_fx_busy=true
	_refresh_controls()
	_roll_button.hide()
	if result["tool_id"]==&"HOLDEM":
		if bool(result.get("can_continue",false)):
			if _holdem_exchange==null: _create_holdem_exchange(details.get("cards",[]))
			await _holdem_exchange.play_deal()
		else:
			if _holdem_exchange==null:
				_create_holdem_exchange(details.get("before",details.get("cards",[])))
				await _holdem_exchange.play_deal()
			await _holdem_exchange.play_exchange(details.get("cards",[]),details.get("exchanged",[]))
	else:
		await _tool_pick.reveal_result(result)
		_close_tool_pick()
	if generation!=_fx_generation or serial!=_fx_serial: return
	if not bool(result.get("can_continue",false)):
		if _holdem_exchange!=null:
			_holdem_exchange.queue_free()
			_holdem_exchange=null
		if not _stack_continues(result):  # HANDOFF-093: 한 번 더!로 이어 굴리면 매트를 치우지 않는다
			await _leave_card_view()  # 카드를 다 본 뒤 보드 시점으로 돌아와서 말이 움직인다
		if generation!=_fx_generation or serial!=_fx_serial: return
	_fx_busy=false
	_reveal_roll(data)
	_refresh_all()


## 야추·블랙잭·핀볼: 중앙 스테이지가 결과를 연출한 뒤(테스트에서는 즉시) 로그·배너로 공개한다.
func _handle_stage_roll(data: Dictionary) -> void:
	var result: Dictionary = data["result"]
	var tool_id: StringName = result["tool_id"]
	var stage: Control = _stage_for(tool_id)
	if _center_banner != null:
		_center_banner.hide()
	stage.visible = true
	stage.set("instant", instant_roll_for_test)
	if instant_roll_for_test:
		_play_stage(stage, tool_id, result)
		_reveal_roll(data)
		return
	var generation: int = _fx_generation
	_fx_serial += 1
	var serial: int = _fx_serial
	_fx_busy = true
	_refresh_controls()
	await _play_stage(stage, tool_id, result)
	if generation != _fx_generation or serial != _fx_serial:
		return
	if CARD_VIEW_STAGES.has(tool_id) and not bool(result.get("can_continue", false)) and _card_view_tool == tool_id and not _stack_continues(result):
		await get_tree().create_timer(0.6).timeout  # 확정한 족보를 케이스에서 잠깐 보여 준 뒤
		if generation != _fx_generation or serial != _fx_serial:
			return
		stage.visible = false
		await _leave_card_view()  # 판 시점으로 돌아와 말이 움직인다
		if generation != _fx_generation or serial != _fx_serial:
			return
	_fx_busy = false
	_reveal_roll(data)
	_refresh_all()


## HANDOFF-093: 이 결과 뒤에 "한 번 더!"로 같은 사람이 바로 이어 굴리는가 (소품·카드 매트를 치우지 않고 같은 무대에서 이어 간다).
static func _stack_continues(result: Dictionary) -> bool:
	return bool(result.get("reroll", false)) and bool((result.get("details", {}) as Dictionary).get("stack_more", false))


func _play_stage(stage: Control, tool_id: StringName, result: Dictionary) -> void:
	if tool_id == &"DICE_PINBALL":
		await (stage as PinballStage).play(result, _pending_power)
	elif tool_id == &"DICE_YACHT":
		await (stage as YachtStage).play(result)
	else:
		await (stage as BlackjackStage).play(result)


## 블랙잭 버스트: 이동 없이 턴이 끝난다. 결과 카드를 0.9초 보여 주고 프로필이 피격 반응을 한다.
func _announce_bust(player_id: int, total: int) -> void:
	_profile_react(player_id, false)
	_announce("블랙잭", "이동 실패!", "", Color("ff6b6b"), null, 0.9, true, {"key": "move_failed", "sub": "BUST!"})
	_start_beat(0.9)


## 이동 실패 알림: 결과 카드를 0.9초 보여 주고 프로필이 피격 반응을 한다. 알림이 떠 있는 동안 입력과 봇 행동은 멈춰 있어 다음 차례가 먼저 시작되지 않는다.
func _announce_move_failed(headline: String, player_id: int, body: String = "") -> void:
	_profile_react(player_id, false)
	_announce("이동 실패", "이동 실패!", body, Color("ff6b6b"), null, 0.9, true, {"key": "move_failed", "sub": headline})
	_start_beat(0.9)


func _reveal_roll(data: Dictionary) -> void:
	_hero_counter_present(data)
	_roll_history.reveal(int(data.get("_history_turn",_roll_turn_serial)),int(data["player_id"]),data["result"])
	_place_roll_history()
	_show_gambler_flash(int(data["player_id"]),(data["result"] as Dictionary).get("tool_id",&""))
	_log_roll(data)  # 기록 줄을 적는다 (가운데 띠는 1.3.1부터 짧은 "N칸 전진!")
	var details: Dictionary = (data["result"] as Dictionary)["details"]
	var fired: bool = bool(details.get("fired", false))
	var roller: int = int(data["player_id"])
	var roll_steps: int = int((data["result"] as Dictionary).get("steps", 0))
	var roll_tool: StringName = (data["result"] as Dictionary).get("tool_id", &"")
	if int(details.get("stack_kept", 0)) > 0:
		# HANDOFF-093: 보너스 굴림 실패 — 이 굴림만 0칸, 앞서 쌓은 칩으로 이동한다. "이동 실패!" 카드 대신 카운터의 "0칸 · 투척 종료".
		_profile_react(roller, false)
		return
	if bool(details.get("shoben", false)):
		_profile_react(roller, false)
	elif (roll_tool == &"SLOT_777" and roll_steps >= 20) or (roll_tool == &"DICE_MAHJONG" and roll_steps >= 12) or (roll_tool == &"HOLDEM" and roll_steps >= 15):
		_profile_react(roller, true)
	if bool(data.get("_v140_direct", false)):
		if bool(data["result"].get("ends_turn", false)): _profile_react(roller, false)
		return  # The same toy stage already displayed the complete result.
	if _is_stage_tool(roll_tool):
		# 진행 중인 굴림(야추 다시 굴리기·블랙잭 히트)은 스테이지가 보여 주므로 중앙 배너를 띄우지 않는다.
		if bool((data["result"] as Dictionary).get("can_continue", false)):
			return
		if bool(details.get("bust", false)):
			_announce_bust(roller, int(details["total"]))
			return
		if HeroStepCounter.shows(roll_tool):
			return  # HANDOFF-092: 칸수는 우상단 카운터가 보여 준다 (가운데 "N칸 전진!" 띠 중복 금지)
		if roll_tool==&"DICE_BLACKJACK":
			var heading: String = "BLACKJACK!" if bool(details.get("blackjack",false)) else L10n.tf("합계 %d",[int(details["total"])])
			var summary: String = L10n.tf("%d칸 확정",[roll_steps])
			if bool((data["result"] as Dictionary).get("reroll",false)):
				summary = L10n.tf("%d칸 전진",[roll_steps])+" · "+L10n.t("한 번 더")
			_show_center_banner("%s\n%s" % [heading,summary],Color("fff3bf"))
			return
		_show_center_banner(_short_roll_banner(data["result"]), Color("ffd43b") if bool((data["result"] as Dictionary).get("reroll", false)) else Color("fff3bf"))
		return
	if bool((data["result"] as Dictionary).get("can_continue", false)):
		return  # 이어지는 굴림(러시안 룰렛 생존 등)은 패드가 누적을 보여 준다: 이동 칸수는 최종 결과가 나온 뒤 한 번만 띄운다
	if bool(details.get("shoben", false)):
		_announce_move_failed("쇼벤! (낙)", roller)  # 친치로: 주사위 하나가 그릇 밖으로 → 0칸 · 턴 종료 (기획서 PRESENTATION 2.1)
		return
	if bool((data["result"] as Dictionary).get("ends_turn", false)):
		# 이동 없이 턴이 끝나는 굴림(러시안 룰렛 실탄·화투 망통): 결과 알림과 피격 반응을 충분히 보여 준 뒤에야 다음 차례로 넘어간다.
		# 굴림 결과 띠와 실패 카드가 같은 말을 두 번 하지 않게, 결과 문구는 실패 카드 본문에만 싣는다.
		var fail_name: String = "폭죽 깃발!" if fired else str(MOVE_FAIL_NAMES.get(roll_tool, "이동 실패!"))
		_announce_move_failed(fail_name, roller)  # 1.3.1 글 줄이기: [낙!]·[망통!] 같은 큰 글자로 충분하다 (굴림 설명은 기록에)
		return
	if _presenter.tossing and not instant_roll_for_test and RollPresenter.TOSS_TOOLS.has(roll_tool):
		return
	if HeroStepCounter.shows(roll_tool):
		return  # HANDOFF-092: 칸수는 우상단 HeroStepCounter가 맡는다 (가운데 띠로 같은 숫자를 또 띄우지 않는다)  # 보드 위로 던진 주사위·윷이 바로 위에 "N칸 전진!"을 띄웠다: 같은 말을 띠로 또 하지 않는다
	_show_center_banner(_short_roll_banner(data["result"]), Color("ff8787") if fired else Color("fff3bf"))


## 이동 없이 턴이 끝나는 굴림의 큰 글자 (도구마다 그 도구의 실패 이름). "망통!"은 화투 전용이다 (제보: 다른 도구 실패에도 망통이 떴다).
## 목록에 없는 도구는 "이동 실패!". 러시안 룰렛 실탄은 위에서 "폭죽 깃발!", 친치로 쇼벤·블랙잭 버스트는 따로 알린다.
const MOVE_FAIL_NAMES: Dictionary = {
	&"DICE_HWATU": "망통!", &"YUT": "낙!", &"DICE_TAROT": "광대!", &"DICE_OMIKUJI": "대흉!",
	&"DICE_STOCK": "상장폐지!", &"DICE_PIRATE": "해적이다!", &"DICE_SCRATCH": "꽝!",
	&"DICE_CROC": "콰직!", &"DICE_SODA": "펑!",  # 1.4.0
}


## 굴림 결과 띠는 짧게 (1.3.1 글 줄이기): "N칸 전진!" (+ 한 번 더). 도구 이름·족보는 연출 그림과 기록에 있다.
func _short_roll_banner(result: Dictionary) -> String:
	var text: String = L10n.tf("%d칸 전진!", [int(result.get("steps", 0))])
	if bool(result.get("reroll", false)):
		text += " · " + L10n.t("한 번 더")
	return text


## 프로필 카드 한가운데의 화면 좌표 (투척·카드 비행의 출발·도착점). 프로필이 없으면 INF.
func _profile_center(player_id: int) -> Vector2:
	if not _profiles.has(player_id):
		return Vector2(INF, INF)
	var panel: Control = _profiles[player_id]["panel"]
	if not panel.is_visible_in_tree():
		# 내 프로필은 숨겼다: 내 쪽에서 나가는 카드·투척은 기물 독(중앙 하단)에서 출발한다.
		if player_id == local_player_id and _pawn_bar != null and is_visible_in_tree():
			return _pawn_bar.get_global_rect().get_center()
		return Vector2(INF, INF)
	return panel.get_global_rect().get_center()


## 윷놀이 기물의 [선택적 업기] 팝업: 화면 중앙에 [업기 (하나로 합체)] / [그냥 두기 (개별 유지)] 두 버튼을 띄운다.
func _refresh_stack_overlay() -> void:
	# 고르는 사람의 화면에만 띄운다 (컴퓨터는 봇이 정하고, 온라인은 그 사람 화면에만).
	var mine: bool = not _is_bot_turn() and (net == null or manager.current_player_id() == local_player_id)
	var pending: bool = manager.stack_offer_pending() and not manager.is_game_over and mine
	if not pending:
		_close_stack_overlay()
		return
	if _stack_overlay != null:
		return
	# 함정 발동 같은 알림 카드·연출이 끝난 뒤에 띄운다 (알림이 선택 창 제목을 가리지 않게). _process가 프레임마다 다시 확인한다.
	if (_announcer != null and _announcer.holding()) or _presentation_active() or _fx_busy:
		return
	var offer: Dictionary = manager.pending_stack_offer()
	var mover: PlayerPawn = state.get_pawn(int(offer["mover"]))
	var names: Array[String] = []
	for other_id: Variant in offer["others"]:
		names.append(state.get_pawn(int(other_id)).display_label())
	_stack_overlay = _new_overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stack_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color("131826"), COLOR_GOLD, 4, 18, 26, 20))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := _make_label("아군 말 합류 - 업기", 20, COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var body := _make_label("%s이(가) 아군 [%s]와(과) 같은 타일에 도착했습니다.\n하나로 합체할까요?" % [mover.display_label(), ", ".join(names)], 14, Color("dee2e6"))
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(buttons)
	var stack_button: Button = _make_button("[업기 (하나로 합체)]", _on_stack_choice.bind(true), 16, Color("2b8a3e"), 12)
	stack_button.custom_minimum_size = Vector2(230, 48)
	buttons.add_child(stack_button)
	var keep_button: Button = _make_button("[그냥 두기 (개별 유지)]", _on_stack_choice.bind(false), 16, Color("495057"), 12)
	keep_button.custom_minimum_size = Vector2(230, 48)
	buttons.add_child(keep_button)
	add_child(_stack_overlay)


func _on_stack_choice(stack: bool) -> void:
	_close_stack_overlay()
	_act(&"stack_choice", {"stack": stack})


func _close_stack_overlay() -> void:
	if _stack_overlay != null:
		_stack_overlay.queue_free()
		_stack_overlay = null


## 메뉴에 들어갈 버튼들을 만든다 (모드 전환·새 게임·치트·전체 로그는 이 오버레이 안에서만 보인다).
func _build_menu() -> void:
	_mode_toggle = _make_button("", _on_mode_toggle_pressed, 13, Color("2f5d50"), 8)
	_mode_toggle.tooltip_text = "AI 대전: 내 자리만 직접 조작하고 나머지는 봇이 플레이합니다. 4P 수동 조작: 한 화면에서 모두 직접 조작합니다."
	_refresh_mode_toggle()
	# 메뉴 항목을 누르면 메뉴를 닫는다 (모드 전환은 문구만 바뀌므로 열어 둔다).
	_new_game_button.pressed.connect(_close_menu)
	_debug_toggle.pressed.connect(_close_menu)
	_log_toggle.pressed.connect(_close_menu)


func _menu_is_open() -> bool:
	return _menu_overlay != null


func _toggle_menu() -> void:
	if not _accept_tap(&"menu"):
		return
	if _menu_is_open():
		_close_menu()
	else:
		_open_menu()


func _open_menu() -> void:
	if _menu_is_open():
		return
	_cancel_aim()
	_cancel_tile_pick()
	_menu_overlay = _new_overlay(0.6)
	_menu_overlay.z_index = 200
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	UiSkin.bind_light_text(panel)
	center.add_child(panel)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	_menu_box.custom_minimum_size = Vector2(440 if MobileSupport.touch_mode() else 380, 0)
	panel.add_child(_menu_box)
	add_child(_menu_overlay)
	_show_menu_page(&"main")


func _close_menu() -> void:
	if _menu_overlay == null:
		return
	_release_menu_buttons()
	_menu_overlay.queue_free()
	_menu_overlay = null
	_menu_box = null


## 오래 쓰는 버튼(새 게임·모드·치트·로그)은 지우지 않고 메뉴에서 떼어 둔다.
func _release_menu_buttons() -> void:
	if _menu_box == null:
		return
	for child: Node in _menu_box.get_children():
		_menu_box.remove_child(child)
		if not [_new_game_button, _mode_toggle, _debug_toggle, _log_toggle].has(child):
			child.queue_free()


func _menu_item(item: Button, font_size: int = 17) -> void:
	var touch: bool = MobileSupport.touch_mode()
	item.custom_minimum_size = Vector2(440, 64) if touch else Vector2(380, 46)  # 폰에서는 메뉴 항목을 크게 (화면이 약 0.5배로 줄어 보인다)
	item.add_theme_font_size_override("font_size", font_size + (4 if touch else 0))
	if touch:
		MobileSupport.touch_button(item, 64.0)
	_menu_box.add_child(item)


func _menu_title(text: String) -> void:
	var title: Label = _make_label(text, 26, COLOR_GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_box.add_child(title)
	UiSkin.title(title)


func _show_menu_page(page: StringName) -> void:
	_release_menu_buttons()
	_menu_page = page
	match page:
		&"settings": _build_settings_page()
		&"confirm_exit": _build_exit_page()
		_: _build_main_page()


func _build_main_page() -> void:
	_menu_title(tr_ui("menu.title"))
	_menu_item(_make_button(tr_ui("menu.continue"), _close_menu, 17, Color("2b8a3e"), 10))
	_menu_item(_make_button(tr_ui("menu.settings"), _show_menu_page.bind(&"settings"), 17, Color("3b4766"), 10))
	_menu_item(_make_button(tr_ui("menu.rulebook"), _open_rulebook, 17, Color("8a5a0a"), 10))
	# 위쪽 줄을 비우려고 [배속]·[피드백]은 메뉴로 옮겼다. 항목은 메뉴를 열 때마다 새로 만든다.
	_speed_button = _make_button("", _on_speed_pressed, 17, Color("3b4766"), 10)
	_speed_button.name = "SpeedButton"
	_menu_item(_speed_button)
	_refresh_speed_button()
	_feedback_button = _make_button(tr_ui("btn.feedback"), _on_menu_feedback_pressed, 17, Color("c2255c"), 10)
	_feedback_button.name = "FeedbackButton"
	_feedback_button.tooltip_text = tr_ui("btn.feedback_tip")
	_menu_item(_feedback_button)
	# 전체 로그·새 게임·모드 전환은 개발용이라 디버그를 켰을 때만 메뉴에 나온다 (평소엔 게임답게 숨긴다).
	if _debug_enabled:
		_menu_item(_log_toggle)
		if net == null:
			_menu_item(_new_game_button)
			_menu_item(_mode_toggle)
			_menu_item(_debug_toggle)
	_menu_item(_make_button(tr_ui("menu.exit"), _show_menu_page.bind(&"confirm_exit"), 17, Color("7a2a2a"), 10))


## 메뉴의 [피드백]: 메뉴를 닫고 피드백 창을 연다.
func _on_menu_feedback_pressed() -> void:
	_close_menu()
	_open_feedback("메뉴")


## 메뉴의 [규칙 책자]: 게임 위(메뉴보다 위)에 규칙 책자를 연다.
func _open_rulebook() -> void:
	var book: Rulebook = Rulebook.open(self)
	book.z_index = 250


func _build_settings_page() -> void:
	_menu_title(tr_ui("menu.settings"))
	LobbyTheme.add_settings_controls(_menu_box, LobbyTheme.INK)
	if net == null:
		var timer := CheckButton.new()
		timer.name = "TimerCheck"
		timer.text = "제한 시간 (시간이 지나면 자동 진행)"
		LobbyTheme.style_switch(timer, LobbyTheme.INK)
		timer.button_pressed = _timer_check != null and _timer_check.button_pressed
		timer.toggled.connect(_on_menu_timer_toggled)
		_menu_box.add_child(timer)
	else:
		var note: Label = _make_label("온라인 대전은 제한 시간이 항상 켜져 있습니다 (3배 길게).", 12, Color("868e96"))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_menu_box.add_child(note)
	var reset: Button = _make_button(tr_ui("menu.reset"), _on_menu_reset_settings, 16, Color("495057"), 10)
	reset.name = "ResetSettings"
	_menu_item(reset)
	_menu_item(_make_button(tr_ui("menu.back"), _show_menu_page.bind(&"main"), 16, Color("4a3a66"), 10))


func _build_exit_page() -> void:
	_menu_title(tr_ui("menu.exit_title"))
	var note: Label = _make_label("나가도 컴퓨터가 끝까지 대신 플레이해요" if net != null else "지금 나가면 이번 판 기록이 사라져요", 14, Color("ced4da"))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu_box.add_child(note)
	_menu_item(_make_button(tr_ui("menu.exit_confirm"), _on_menu_pressed, 17, Color("7a2a2a"), 10))
	_menu_item(_make_button(tr_ui("btn.cancel"), _show_menu_page.bind(&"main"), 17, Color("3b4766"), 10))


## [배속] 버튼: 1x -> 2x -> 3x -> 1x. 혼자 하는 판에서만 바뀐다 (온라인은 모두가 같은 화면 속도를 보도록 1x 고정).
## 같은 버튼이 아주 짧은 시간(TAP_GUARD_MSEC) 안에 두 번 눌리면 두 번째는 무시한다 (터치 한 번이 두 번 들어오는 기기 대비: 배속이 두 칸씩 넘어가거나 메뉴가 열렸다 닫히지 않게).
const TAP_GUARD_MSEC: int = 300
var _last_tap_msec: Dictionary = {}


func _accept_tap(key: StringName, always: bool = false) -> bool:
	if not always and not MobileSupport.touch_mode():
		return true
	var now: int = Time.get_ticks_msec()
	if now - int(_last_tap_msec.get(key, -100000)) < TAP_GUARD_MSEC:
		return false
	_last_tap_msec[key] = now
	return true


func _on_speed_pressed() -> void:
	if net != null or not _accept_tap(&"speed"):
		return
	_cycle_speed()


## UX-10 [1x ▶] 원탭 배속: 마우스에서도 300ms 안의 두 번째 누름은 무시한다.
func _on_speed_quick_pressed() -> void:
	if net != null or not _accept_tap(&"speed", true):
		return
	_cycle_speed()


func _cycle_speed() -> void:
	var speeds: Array[int] = GameSession.GAME_SPEEDS
	GameSession.game_speed = speeds[(speeds.find(GameSession.game_speed) + 1) % speeds.size()]
	GameSession.save_settings()
	_apply_game_speed()


## 배속을 엔진 전체에 건다: Engine.time_scale이 트윈·타이머·봇 대기·엔진 걸음을 함께 줄이고, 밀리초로 잡은 연출 잠금은 _msec_from_now가 맞춘다.
## 제한 시간은 TurnManager가 실제 초로 센다.
func _apply_game_speed() -> void:
	Engine.time_scale = 1.0 if net != null else float(GameSession.game_speed)
	_refresh_speed_button()


func _refresh_speed_button() -> void:
	var speed: int = 1 if net != null else GameSession.game_speed
	# UX-10: 지금 배속은 [메뉴] 왼쪽 원탭 버튼이 보여 준다 (메뉴 안의 [배속]과 같은 값).
	if _speed_quick != null:
		_speed_quick.visible = net == null and not GameSession.net_active
		_speed_quick.text = "%dx ▶" % speed
		_speed_quick.tooltip_text = tr_ui("btn.speed_tip")
		_speed_quick.self_modulate = Color(1.0, 0.86, 0.42) if speed > 1 else Color.WHITE
	_refresh_ai_turn_hint()
	if _speed_button == null or not is_instance_valid(_speed_button):
		return
	_speed_button.text = tr_ui("btn.speed", [speed])
	_speed_button.tooltip_text = tr_ui("btn.speed_online_tip") if net != null else tr_ui("btn.speed_tip")
	_speed_button.disabled = net != null
	_speed_button.modulate = Color(1.0, 0.92, 0.6) if speed > 1 else Color.WHITE


## 피드백 창을 연다 (상단 버튼 / 결과 화면). 이미 열려 있으면 그 창을 둔다.
## survey: 결과 화면에서 연 후기 창이면 체크리스트(즐긴 재미·막힌 곳) + 한 줄 질문으로 연다.
func _open_feedback(from: String = "", initial_kind: FeedbackModal.Kind = FeedbackModal.Kind.BUG, survey: bool = false) -> FeedbackModal:
	var existing: Node = find_child("FeedbackModal", false, false)
	if existing != null and not existing.is_queued_for_deletion():
		return existing as FeedbackModal
	return FeedbackModal.open(self, _build_diagnostic_snapshot, from, initial_kind, survey, MatchTelemetry.behavior_line(behavior_report()))


const SNAPSHOT_LOG_LINES: int = 15
static var _bbcode_tags: RegEx = null


## 개발자가 바로 재현할 수 있게 지금 판을 글로 요약한다: 진행 정보 / 사람별 완주·기물·도구·손패·증강 / 법전과 달성 정도 / 최근 액션 로그 15줄.
func _build_diagnostic_snapshot() -> String:
	if state == null or manager == null:
		return "(게임 상태 없음)"
	var lines: PackedStringArray = []
	var seconds: int = maxi(int((Time.get_ticks_msec() - _game_started_msec) / 1000.0), 0)
	var mode: String = "온라인" if net != null else ("AI 대전" if ai_mode else "핫시트")
	lines.append("[게임 스냅샷] 버전 %s · %s · 시드 %d · 언어 %s" % [GameSession.version(), mode, _game_seed, L10n.language_label()])
	var phase: String = _phase_name(manager.current_state) if not manager.is_game_over else "게임 종료"
	lines.append("라운드 %d (%s) · 템포 업 %d단계 · 현재 턴: %s · 플레이 타임 %02d:%02d" % [state.round_number, phase, TempoUp.level(state.round_number), _player_name(manager.current_player_id()), seconds / 60, seconds % 60])
	lines.append("-- 플레이어 --")
	for player_id: int in _player_ids:
		var rank_text: String = ""
		if state.rankings.has(player_id):
			rank_text = " [%d위 · %s]" % [state.rankings.find(player_id) + 1, VictoryChecker.short_reason(state.rank_reasons.get(player_id, &""))]
		# 졸업한 사람은 말이 보드에서 철수해 모두 '완주'로 바뀌어 있다: 졸업 직전에 남겨 둔 실제 위치·완주 수로 적는다
		var graduated_record: Dictionary = state.rank_stats.get(player_id, {}) if state.rankings.has(player_id) else {}
		var pawn_records: Array = graduated_record.get("pawns", [])
		# 특수 승리·완주 순간의 보드 기록(diagnostic_before_graduation)은 자기 졸업 기록이 없을 때만 쓴다.
		# 예전에는 늘 덮어써서, 특수 승리 뒤에도 판이 이어져 나중에 진행 순위로 졸업한 사람이 한참 전 말 위치와 최신 완주 수로
		# 어긋나게 찍혔다 (일본 유저 제보 스냅샷: "완주 2/4"인데 말 4개가 모두 대기·8번).
		if manager.is_game_over and pawn_records.is_empty() and not state.diagnostic_before_graduation.is_empty():
			pawn_records=state.diagnostic_before_graduation["pawns"].get(player_id,pawn_records)
		var pawn_texts: PackedStringArray = []
		for pawn: PlayerPawn in state.pawns_of(player_id):
			var finished: bool = pawn.is_finished
			var started: bool = pawn.has_left_start
			var tile: int = pawn.current_tile_idx
			var skill_used: bool = pawn.skill_used
			for saved: Dictionary in pawn_records:
				if int(saved["slot"]) == pawn.slot:
					finished = bool(saved["finished"])
					started = bool(saved["started"])
					tile = int(saved["tile"])
					skill_used = bool(saved["skill_used"])
			var where: String = "완주" if finished else ("대기" if not started else "%d번" % tile)
			pawn_texts.append("%d:%s(%s%s)" % [pawn.slot, pawn.display_label(), where, ",필살기 씀" if skill_used else ""])
		var finished_count: int = int(graduated_record.get("finished", state.finished_count(player_id)))
		var tool: BaseJudgmentTool = state.tools.get(player_id)
		var picked: PackedStringArray = []
		for augment_id: Variant in manager.augments.get(player_id, []):
			var definition: AugmentDef = AugmentRegistry.get_def(augment_id)
			picked.append(definition.display_name if definition != null else str(augment_id))
		lines.append("P%d %s%s · 완주 %d/%d · 도구 %s · 손패 %d장" % [player_id, _player_name(player_id), rank_text, finished_count, GameEnums.PAWNS_PER_PLAYER, tool.display_name if tool != null else "-", (state.hands.get(player_id, []) as Array).size()])
		lines.append("   기물%s: %s" % [" (졸업 직전)" if not pawn_records.is_empty() else "", ", ".join(pawn_texts)])
		lines.append("   증강: %s" % (", ".join(picked) if not picked.is_empty() else "없음"))
	if not state.npcs.is_empty():
		var npc_texts: PackedStringArray = []
		for npc: NeutralNPC in state.npcs:
			npc_texts.append(_npc_label(npc))
		lines.append("-- 중립 기물: %s --" % ", ".join(npc_texts))
	lines.append("-- 중앙 법전 --")
	# 달성되어 법전에서 지워진 교칙도 남긴다 (법전으로 판이 끝나면 슬롯이 비어 '비어 있음'만 보이던 문제)
	var achieved_lines: PackedStringArray = []
	for ranked: int in state.rankings:
		var law_record: Dictionary = (state.rank_stats.get(ranked, {}) as Dictionary).get("law", {})
		if law_record.is_empty():
			continue
		var achieved_law: LawResource = LawRegistry.create(str(law_record["id"]))
		achieved_lines.append("%s %s (달성 완료!): P%d %d/%d · %d위 졸업" % [law_record["id"], str(law_record.get("name",achieved_law.law_name if achieved_law != null else "")), ranked,
			int(law_record["value"]), int(law_record["goal"]), state.rankings.find(ranked) + 1])
	lines.append_array(achieved_lines)
	if state.rulebook.active_laws_queue.is_empty() and achieved_lines.is_empty():
		lines.append("(비어 있음)")
	var archived_laws: Array=state.diagnostic_before_graduation.get("laws",[]) if manager.is_game_over else []
	if not archived_laws.is_empty():
		for law: Dictionary in archived_laws:
			if state.rank_reasons.values().has(StringName(law["id"])):continue
			var counts: PackedStringArray=[]
			for player_id: int in _player_ids:
				if int(law["goal"])>0:counts.append("P%d %d/%d" % [player_id,int(law["values"].get(player_id,0)),int(law["goal"])])
			lines.append("%s %s: %s" % [law["id"],law["name"]," · ".join(counts)])
	else:
		for law: LawResource in state.rulebook.active_laws_queue:
			var victory: VictoryLaw = law as VictoryLaw
			if victory == null:
				lines.append("%s %s" % [law.law_id, law.law_name])
				continue
			var counts: PackedStringArray = []
			for player_id: int in _player_ids:
				counts.append("P%d %d/%d" % [player_id, victory.progress(state, player_id), victory.goal()])
			lines.append("%s %s: %s" % [law.law_id, law.law_name, " · ".join(counts)])
	lines.append("-- 최근 액션 로그 (%d줄) --" % SNAPSHOT_LOG_LINES)
	var recent: Array[String] = _action_log.lines() if _action_log != null else [] as Array[String]
	for entry: String in recent.slice(maxi(recent.size() - SNAPSHOT_LOG_LINES, 0)):
		lines.append(_plain_text(entry))
	return "\n".join(lines)


## BBCode 꾸밈을 지운 글자 (액션 로그 줄을 스냅샷에 옮길 때).
static func _plain_text(bbcode: String) -> String:
	if _bbcode_tags == null:
		_bbcode_tags = RegEx.create_from_string("\\[/?(color|b|i|u|s|font_size|bgcolor|outline_color|outline_size|url|center)(=[^\\]]*)?\\]")
	return _bbcode_tags.sub(bbcode, "", true).replace("[lb]", "[").replace("[rb]", "]")


func _on_menu_reset_settings() -> void:
	LobbyTheme.reset_settings()
	_show_menu_page(&"settings")


## 연출 속도 배율: 연출 멈춤이 켜져 있고 테스트용 즉시 모드가 아닐 때만 GameSession.pace_scale을 쓴다.
func _pace() -> float:
	if not pacing_enabled or instant_roll_for_test:
		return 1.0
	return GameSession.pace_scale * (TURBO_PACE_SCALE if _turbo_turn() else 1.0)


## 터보 AI 턴인가: 지금 차례가 AI(싱글의 컴퓨터 자리·온라인의 빈자리 봇)이고, 이번 턴에 주목할 장면(사람 말 처치·특수 승리·법전)이 없다.
func _turbo_turn() -> bool:
	if _spotlight_turn or manager == null or state == null or manager.is_game_over:
		return false
	var current: int = manager.current_player_id()
	if net != null:
		return net.is_bot(current)
	return ai_mode and _bot != null and _bot.is_bot(current)


## 처치 컷인 재생 빠르기: 터보 AI 턴(AI끼리의 처치)은 빠르게, 그 밖에는 보통.
func _cutin_speed() -> float:
	return minf(1.0 / TURBO_PACE_SCALE, 2.0) if _turbo_turn() else 1.0


## 이번 AI 턴을 주목 구간으로 돌린다 (그 턴의 남은 연출은 보통 속도). 다음 차례가 시작되면 풀린다.
func _mark_spotlight() -> void:
	_spotlight_turn = true


## 속도 설정이 바뀌면 걸음 간격·봇 대기에 바로 적용한다 (알림·호흡은 쓸 때마다 _pace()를 읽는다).
func _apply_pace() -> void:
	if manager != null:
		manager.step_delay_sec = MOVE_STEP_SECONDS if _pace() > 0.0 else 0.0
	if _bot != null:
		_bot.pace = 1.0


func _on_menu_timer_toggled(enabled: bool) -> void:
	if _timer_check != null:
		_timer_check.button_pressed = enabled  # 치트 서랍의 체크박스와 같은 값 (toggled 시그널이 manager.set_process를 켜고 끈다)


## 처음 화면(닉네임·모드 선택)으로 돌아간다.
## 온라인 대전을 설정한다: 매니저를 락스텝으로 돌리고, 방장만 봇을 돌린다.
func _setup_net() -> void:
	net = NetGame.new()
	net.name = "NetGame"
	add_child(net)
	net.setup(manager, GameSession.net_is_host, local_player_id, _player_ids, GameSession.net_bots, GameSession.net_names, GameSession.net_seed)
	_bot.bot_players.assign(GameSession.net_bots if net.is_host else [] as Array[int])
	if GameSession.net_autoplay:
		_bot.bot_players.append(local_player_id)
		_bot.wait_for_human_windows = false
	_bot.draft_waits_for_humans = false
	if GameSession.lobby_intent != &"quick":
		_bot.difficulty = int(GameSession.match_rules().get("bot_level", BotTemper.DEFAULT_LEVEL))  # 친선 방장이 고른 빈자리 컴퓨터 난이도
	_bot.enabled = _bot_active()
	net.started.connect(_on_net_started)
	net.seat_taken_over.connect(_on_net_seat_taken_over)
	net.seat_restored.connect(_on_net_seat_restored)
	net.desynced.connect(_on_net_desynced)
	net.connection_lost.connect(_on_net_connection_lost)
	net.peer_silent.connect(_on_net_peer_silent)
	net.emote_received.connect(_on_net_emote)


func _bot_active() -> bool:
	if net == null:
		return ai_mode
	return net.is_host or GameSession.net_autoplay


func _on_net_started(seed_value: int, players: Array, bots: Array) -> void:
	_game_seed = seed_value
	_player_ids.assign(players)
	if net.is_host:
		_bot.bot_players.assign(bots)
		if GameSession.net_autoplay:
			_bot.bot_players.append(local_player_id)
	_new_game()


func _on_net_seat_taken_over(seat: int) -> void:
	_log_line("[접속 끊김] %s 님이 나가 컴퓨터가 이어받습니다." % str(GameSession.net_names.get(seat, "P%d" % seat)), Color("ffa94d"))
	if net.is_host:
		_bot.bot_players.append(seat)
	if state != null:
		_refresh_all()


## 컴퓨터가 대신 두던 자리를 그 사람에게 돌려줬다: 방장의 봇은 그 자리에서 손을 떼고, 그 사람 화면은 다시 직접 조작(증강 선택 창 포함)한다.
func _on_net_seat_restored(seat: int) -> void:
	_log_line("[다시 연결] %s 님이 돌아와 직접 둡니다." % str(GameSession.net_names.get(seat, "P%d" % seat)), Color("8ce99a"))
	if net.is_host:
		_bot.bot_players.erase(seat)
	if state != null:
		_refresh_all()


func _on_net_desynced(detail: String) -> void:
	push_warning("온라인 동기화 오류: %s" % detail)
	_log_line("[동기화 오류] %s" % detail, Color("ff6b6b"))


## 상대 화면이 멈췄을 때(다른 창·탭으로 이동했거나 연결이 느릴 때) 상단에 안내를 띄운다.
func _on_net_peer_silent(seat: int, silent: bool) -> void:
	_silent_seats[seat] = silent
	var names: Array[String] = []
	for silent_seat: int in _silent_seats.keys():
		if bool(_silent_seats[silent_seat]):
			names.append("방장" if silent_seat == 1 and not net.is_host else _player_name(silent_seat))
	if _net_status_label == null:
		_net_status_label = _make_label("", 14, Color("1a1d24"))
		_net_status_label.add_theme_stylebox_override("normal", _style(Color("ffd43b"), Color("fff3bf"), 2, 8, 0, 6))
		_net_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_net_status_label.position = Vector2(333, 46)
		_net_status_label.size = Vector2(700, 30)
		_net_status_label.z_index = 100
		add_child(_net_status_label)
	_net_status_label.visible = not names.is_empty()
	_net_status_label.text = "%s 화면이 멈춘 것 같습니다 (다른 창·탭·앱으로 이동했거나 연결이 느림). 돌아오면 자동으로 이어집니다." % ", ".join(names)


func _on_net_connection_lost(reason: String) -> void:
	if _net_lost_overlay != null:
		return
	_net_lost_overlay = _new_overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_net_lost_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	UiSkin.bind_light_text(panel)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(520, 0)
	panel.add_child(box)
	var title: Label = _make_label(reason, 22, Color("ff8787"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(title)
	box.add_child(_make_button("메뉴로 돌아가기", _on_menu_pressed, 20))
	add_child(_net_lost_overlay)


func _leave_net() -> void:
	if net != null:
		net.leave()
	GameSession.clear_net()


func _on_menu_pressed() -> void:
	_leave_net()
	get_tree().change_scene_to_file("res://scenes/start_menu.tscn")


func _refresh_mode_toggle() -> void:
	_mode_toggle.text = "[모드: 1P vs 3AI 봇]" if ai_mode else "[모드: 4P 수동 조작]"
	_sync_race_end()


## AI 대전(혼자 하는 판)은 내가 졸업하는 즉시 끝낸다: 남은 컴퓨터는 레이스 진행 순서로 순위를 매긴다.
## 한 화면 4인 수동은 끝까지 진행한다. 온라인은 컴퓨터가 낀 방만 사람이 모두 졸업(또는 나감)하면 끝낸다 (NetGame.sync_end_watch).
func _sync_race_end() -> void:
	if manager == null:
		return
	manager.end_when_graduated.clear()
	manager.pacing_humans.clear()
	if net != null:
		net.sync_end_watch()  # 온라인: 컴퓨터가 낀 방은 사람이 모두 졸업(또는 나감)하면 바로 끝낸다
		return
	if net == null and ai_mode and not GameSession.net_active:
		manager.end_when_graduated.append(local_player_id)
		manager.pacing_humans.append(local_player_id)


func _on_mode_toggle_pressed() -> void:
	ai_mode = not ai_mode
	_bot.set_enabled(ai_mode)
	_dock_player = -1
	_log_line("[모드] %s" % ("1P vs 3AI 봇: P2~P4를 AI가 조작합니다." if ai_mode else "4P 수동 조작: 모든 플레이어를 직접 조작합니다."), Color("63e6be"))
	_refresh_mode_toggle()
	if manager != null and manager.state != null:
		_refresh_all()


## 이 자리가 컴퓨터(AI 대전의 봇·온라인의 빈자리 봇)인가.
func _is_computer_seat(player_id: int) -> bool:
	if net != null:
		return net.is_bot(player_id)
	return ai_mode and _bot != null and _bot.is_bot(player_id)


## 지금 턴이 AI 봇의 차례인가 (AI 모드에서 P2~P4).
func _is_bot_turn() -> bool:
	return ai_mode and manager.current_player_id() != local_player_id


## 사람(P1)이 지금 개입 창에서 낼 수 있는 카드를 들고 있는가.
func _human_can_intervene() -> bool:
	for card_id: StringName in state.hands[local_player_id]:
		var card: BaseCard = CardRegistry.get_card(card_id)
		if card.category != GameEnums.CardCategory.COUNTER and card.is_playable_in(manager.current_state) and card.could_play(state, local_player_id):
			return true
	return false


## 봇은 화면의 굴림 연출이 끝날 때까지 기다린다.
func _bot_should_wait() -> bool:
	# 혼자 하는 판은 메뉴를 여는 동안 봇도 쉰다 (온라인은 다른 사람이 기다리므로 멈추지 않는다).
	if _duel_arena != null and is_instance_valid(_duel_arena) and (_duel_arena.animating or not manager.duel_pending()):
		return true  # 결투가 끝나 결과를 보여 주는 동안에는 다음 사람이 굴리지 않는다 (굴림 연출이 결투장 뒤에 가려지지 않게)
	return _ui_busy() or (net == null and _menu_is_open())


## 리벤지 부스터 표시: 아래쪽과 양옆에서 질감 있는 화염 그림이 제각각 일렁인다.
class RevengeFire extends Control:
	const TONGUES: int = 7

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t: float = Time.get_ticks_msec() / 1000.0
		var w: float = size.x
		var h: float = size.y
		for index: int in TONGUES:
			var phase: float = index * 1.7
			var x: float = w * (index + 0.5) / TONGUES
			var height: float = h * (0.32 + 0.18 * sin(t * 7.0 + phase) + 0.08 * sin(t * 13.0 + phase * 2.0))
			var half: float = w / TONGUES * 0.62
			var sway: float = half * 0.45 * sin(t * 5.0 + phase)
			_tongue(Vector2(x, h + 2.0), half, height, sway, Color(1.0, 0.36, 0.05, 0.78))
			_tongue(Vector2(x, h + 2.0), half * 0.55, height * 0.6, sway * 0.7, Color(1.0, 0.83, 0.25, 0.85))
		# 양옆 가장자리를 타고 오르는 작은 불꽃
		for side: int in 2:
			var edge_x: float = 3.0 if side == 0 else w - 3.0
			var flick: float = h * (0.45 + 0.15 * sin(t * 9.0 + side * 2.3))
			_tongue(Vector2(edge_x, h), 5.0, flick, 3.0 * sin(t * 6.0 + side), Color(1.0, 0.45, 0.08, 0.6))

	func _tongue(base: Vector2, half: float, height: float, sway: float, color: Color) -> void:
		PaintedFx.flame(self,base,Vector2(sway,-maxf(height,0.1)).normalized(),height,half,color,base.x*0.13+Time.get_ticks_msec()*0.006)


## 설치형 기물: 호텔·지뢰와 실제 오이 그림. 오이에는 건물 받침을 그리지 않는다.
class BoardStructure extends Node2D:
	var kind: StringName = &"hotel"
	var color: Color = Color("ffd43b")
	const INK: Color = Color("2b2420")
	var artwork: Dictionary = {}

	func _ready() -> void:
		var filename: String = {&"mine": "MINE.png", &"hotel": "HOTEL.png", &"cucumber": "CUCUMBER_V01.png"}.get(kind, "")
		if filename != "":
			artwork = PawnArt.load_sprite(["res://assets/board/structures/" + filename])
		set_process(kind == &"mine")

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var shadow := Vector2(6, 2.5) if kind == &"cucumber" else Vector2(16, 6)
		_ellipse(Vector2(0, 2), shadow, Color(0, 0, 0, 0.28))
		if not artwork.is_empty():
			_draw_artwork()
			return
		if kind == &"mine":
			_draw_mine()
		elif kind == &"hotel":
			_draw_hotel()
		elif kind == &"syrup":
			_draw_syrup()
		elif kind == &"tack":
			_draw_tack()

	## 미니 압정 (1.5.0 M3): 바늘이 위로 선 압정 셋. 받침 색으로 누구 것인지 보인다.
	func _draw_tack() -> void:
		for at: Vector2 in [Vector2(0, -3), Vector2(-9, 1), Vector2(9, 2)]:
			draw_colored_polygon(PackedVector2Array([at + Vector2(-1.7, -1), at + Vector2(1.7, -1), at + Vector2(0, -13)]), Color("e9edf3"))
			draw_polyline(PackedVector2Array([at + Vector2(-1.7, -1), at + Vector2(0, -13), at + Vector2(1.7, -1)]), INK, 1.0, true)
			_ellipse(at, Vector2(6.2, 2.9), color, INK)
			_ellipse(at + Vector2(-1.6, -0.8), Vector2(2.0, 0.8), color.lightened(0.55))

	## 미니 도넛 끈적 시럽 (1.4.0): 반투명 분홍 웅덩이 + 설탕 알갱이.
	func _draw_syrup() -> void:
		_ellipse(Vector2(0, 0), Vector2(17, 6.5), Color(1.0, 0.45, 0.68, 0.62), Color(0.75, 0.2, 0.45, 0.9))
		_ellipse(Vector2(-4, -1.2), Vector2(6, 2), Color(1.0, 0.85, 0.92, 0.7))
		for dot: Vector2 in [Vector2(7, 1), Vector2(-9, 2), Vector2(2, -3)]:
			draw_circle(dot, 1.2, Color(1, 1, 1, 0.9))

	func _draw_artwork() -> void:
		# The foundation stays independent of the neutral sprite so all four
		# owners remain identifiable without tinting roofs, windows or the lamp.
		if kind != &"cucumber":
			_ellipse(Vector2(0, 2), Vector2(16, 5.5), color.darkened(0.5), INK)
			_ellipse(Vector2.ZERO, Vector2(16, 5), color, color.lightened(0.45))
		var region: Rect2 = artwork.region
		var bounds := Vector2(30, 27) if kind == &"mine" else Vector2(32, 40)
		if kind == &"cucumber":
			bounds = Vector2(18, 31)
		var factor: float = minf(bounds.x / region.size.x, bounds.y / region.size.y)
		var size: Vector2 = region.size * factor
		var rect := Rect2(Vector2(-size.x / 2.0, -size.y), size)
		draw_texture_rect_region(artwork.texture, rect, region)
		if kind == &"mine":
			# Native image's red dome is 18% down from the visible silhouette.
			# Pulse its light only; the mine itself stays planted on the tile.
			var lamp := Vector2(0, -size.y * 0.82)
			var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 6.0)
			_ellipse(lamp, Vector2(3.2, 2.1), Color(1.0, 0.12, 0.08, 0.18 * pulse))
			_ellipse(lamp, Vector2(1.4, 0.9), Color(1.0, 0.7, 0.5, 0.65 * pulse))

	func _draw_hotel() -> void:
		var front: Color = color.lightened(0.25)
		var side: Color = color.darkened(0.25)
		# 몸통: 앞면 + 오른쪽 옆면
		draw_colored_polygon(PackedVector2Array([Vector2(-11, 0), Vector2(5, 0), Vector2(5, -26), Vector2(-11, -26)]), front)
		draw_colored_polygon(PackedVector2Array([Vector2(5, 0), Vector2(13, -5), Vector2(13, -31), Vector2(5, -26)]), side)
		# 창문 (앞면 2열 x 3줄, 노란 불빛)
		for row: int in 3:
			for column: int in 2:
				var at := Vector2(-8 + column * 7, -22 + row * 7)
				draw_rect(Rect2(at, Vector2(4, 4)), Color("fff3bf"))
		# 지붕: 붉은 박공
		var roof := Color("e03131")
		draw_colored_polygon(PackedVector2Array([Vector2(-13, -26), Vector2(7, -26), Vector2(-3, -36)]), roof)
		draw_colored_polygon(PackedVector2Array([Vector2(7, -26), Vector2(15, -31), Vector2(5, -41), Vector2(-3, -36)]), roof.darkened(0.25))
		draw_polyline(PackedVector2Array([Vector2(-11, 0), Vector2(-11, -26), Vector2(-13, -26), Vector2(-3, -36), Vector2(5, -41), Vector2(15, -31), Vector2(13, -31), Vector2(13, -5), Vector2(5, 0), Vector2(-11, 0)]), INK, 1.2, true)
		draw_line(Vector2(5, 0), Vector2(5, -26), INK, 1.0, true)
		draw_line(Vector2(-13, -26), Vector2(7, -26), INK, 1.0, true)

	func _draw_mine() -> void:
		_ellipse(Vector2(0, 0), Vector2(12, 4.5), color, INK)
		var center := Vector2(0, -11)
		for index: int in 8:
			var direction := Vector2.RIGHT.rotated(TAU * index / 8.0)
			draw_line(center + direction * 8.0, center + direction * 13.0, INK, 2.5, true)
			draw_circle(center + direction * 13.0, 1.8, Color("495057"))
		draw_circle(center, 9.0, Color("343a40"))
		draw_circle(center + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.25))
		var blink: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 6.0)
		draw_circle(center + Vector2(0, -9), 2.6, Color(1.0, 0.15, 0.1, 0.45 + 0.55 * blink))

	func _ellipse(center: Vector2, radii: Vector2, fill: Color, edge: Color = Color(0, 0, 0, 0)) -> void:
		var points := PackedVector2Array()
		for index: int in 24:
			var angle: float = TAU * index / 24.0
			points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
		draw_colored_polygon(points, fill)
		if edge.a > 0.0:
			points.append(points[0])
			draw_polyline(points, edge, 1.2, true)


## 프로필 카드에 같은 크기의 테두리와 순위 잉크 레이어를 찍는다.
class RankStamp extends Node2D:
	const ART_DIR := "res://content_trickcal/illustrations/effects/profile_stamps/rank/"
	const NORMAL_RIM: Texture2D = preload(ART_DIR + "border-normal.png")
	const SPECIAL_RIM: Texture2D = preload(ART_DIR + "border-special.png")
	# The outer transparent margin is part of all six aligned images.
	const INK_HEIGHT_RATIO := 0.82
	const NUMERALS: Array[Texture2D] = [
		preload(ART_DIR + "1ST.png"), preload(ART_DIR + "2ND.png"),
		preload(ART_DIR + "3RD.png"), preload(ART_DIR + "4TH.png"),
	]

	var rank: int = 1
	var special: bool = false
	var _imprint := 1.0
	var _impact := 1.0
	var _border_art: Texture2D
	var _rank_art: Texture2D
	var _backdrop := StyleBoxFlat.new()

	func _ready() -> void:
		z_index = 4
		_border_art = SPECIAL_RIM if special else NORMAL_RIM
		_rank_art = NUMERALS[rank - 1]
		_backdrop.bg_color = Color(0.02, 0.025, 0.04, 0.66)
		_backdrop.set_corner_radius_all(11)
		(get_parent() as Control).resized.connect(queue_redraw)

	func slam_in() -> void:
		_set_imprint(0.0)
		var tween := create_tween()
		tween.tween_method(_set_imprint, 0.0, 1.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_callback(func() -> void: Sfx.play(&"slam", -4.0))
		tween.tween_method(_set_impact, 0.0, 1.0, 0.12)

	func _set_imprint(value: float) -> void:
		_imprint = value
		modulate.a = smoothstep(0.0, 0.42, value)
		queue_redraw()

	func _set_impact(value: float) -> void:
		_impact = value
		queue_redraw()

	func _draw() -> void:
		var card_size := (get_parent() as Control).size
		if card_size.x <= 0.0 or card_size.y <= 0.0 or _imprint <= 0.0:
			return
		# Darken the card under the stamp while leaving its seat border visible.
		draw_style_box(_backdrop, Rect2(Vector2.ZERO, card_size).grow(-3.0))
		var canvas := _border_art.get_size()
		var bounds := canvas * minf(card_size.x / canvas.x, card_size.y / (canvas.y * INK_HEIGHT_RATIO))
		var approach := 1.0 - _imprint
		var squash := sin(PI * _impact)
		var press := Vector2(1.0 + 0.05 * squash, 1.0 - 0.08 * squash)
		bounds *= press * (1.0 + 0.62 * approach)
		var center := card_size * 0.5 + Vector2(0, -10.0 * approach)
		var target := Rect2(center - bounds * 0.5, bounds)
		draw_texture_rect(_border_art, target, false)
		draw_texture_rect(_rank_art, target, false)


## The stamp is drawn over the profile without participating in container layout.
class HackStatus extends Node2D:
	const ART: Texture2D = preload("res://content_trickcal/illustrations/effects/profile_stamps/cracking_painted.png")
	const INK: Shader = preload("res://content_trickcal/illustrations/effects/profile_stamps/cracking_ink.gdshader")
	var glitch_enabled := false

	func _ready() -> void:
		z_index = 12
		var ink := ShaderMaterial.new()
		ink.shader = INK
		ink.set_shader_parameter("glitch_enabled", glitch_enabled)
		material = ink
		var host := get_parent() as Control
		host.resized.connect(_align)
		_align()

	func _align() -> void:
		var host := get_parent() as Control
		position = host.size * 0.5
		queue_redraw()

	func press_in() -> void:
		scale = Vector2.ONE * 1.35
		var ink := material as ShaderMaterial
		ink.set_shader_parameter("ink_opacity", 0.0)
		var tween := create_tween().set_parallel(true)
		tween.tween_property(self, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_property(ink, "shader_parameter/ink_opacity", 1.0, 0.11)

	func _draw() -> void:
		var host := get_parent() as Control
		var art_size := ART.get_size()
		var fit := minf(minf(host.size.x * 0.84, 178.0) / art_size.x, host.size.y * 0.72 / art_size.y)
		var size := art_size * fit
		draw_texture_rect(ART, Rect2(-size * 0.5, size), false)


class HackErrorIcon extends Control:
	func _draw() -> void:
		var center := size * 0.5
		draw_circle(center + Vector2(0, 1), 17.0, Color("9daba9"), true, -1.0, true)
		draw_circle(center, 16.0, Color("f6b2a7"), true, -1.0, true)
		draw_circle(center, 14.0, Color("aa231e"), true, -1.0, true)
		draw_circle(center - Vector2(0, 1), 12.0, Color("d44336"), true, -1.0, true)
		draw_line(center - Vector2(6, 6), center + Vector2(6, 6), Color("fff7f2"), 3.5, true)
		draw_line(center + Vector2(-6, 6), center + Vector2(6, -6), Color("fff7f2"), 3.5, true)


## 프로필 위에 찍히는 붓결·잉크 질감의 투명 상태 도장.
class StatusStamp extends Control:
	var kind: StringName = &"ban"
	var combined := false:
		set(value):
			if combined==value:
				return
			combined = value
			queue_redraw()
	const SKIP = preload("res://content_trickcal/illustrations/effects/profile_stamps/skip_painted.png")
	const SKIP_RING = preload("res://content_trickcal/illustrations/effects/profile_stamps/skip_ring_painted.png")
	const BAN = preload("res://content_trickcal/illustrations/effects/profile_stamps/ban_painted.png")
	const SKIP_REGION := Rect2(84.0/1254,89.0/1254,1092.0/1254,1076.0/1254)
	const BAN_REGION := Rect2(112.0/2172,105.0/724,1950.0/2172,507.0/724)

	func _ready() -> void:
		z_index = 3
		resized.connect(func() -> void:
			pivot_offset = size / 2.0
			queue_redraw())
		pivot_offset = size / 2.0

	## 위에서 크게 떨어져 쾅 찍힌다 (효과음과 짧은 화면 흔들림).
	func slam_in(board: MainBoard) -> void:
		scale = Vector2(2.6, 2.6)
		modulate.a = 0.0
		var tween: Tween = create_tween().set_parallel(true)
		tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.tween_property(self, "modulate:a", 1.0, 0.12)
		tween.chain().tween_callback(func() -> void:
			Sfx.play(&"slam", -3.0)
			board.screen_shake(5.0, 0.18))

	func _draw() -> void:
		var w: float = minf(size.x, size.y)
		if w <= 0.0:
			return
		var center: Vector2 = size / 2.0
		var skip: bool = kind==&"skip"
		var texture: Texture2D = SKIP if skip else BAN
		var normalized: Rect2 = SKIP_REGION if skip else BAN_REGION
		if combined and skip:
			texture = SKIP_RING
		var region := Rect2(normalized.position*texture.get_size(),normalized.size*texture.get_size())
		var width := w*(0.83 if skip else 0.96)
		var drawn := Vector2(width,width*region.size.y/region.size.x)
		var rect := Rect2(-drawn/2,drawn)
		var angle := 0.035 if skip else -0.20
		if combined and not skip:
			angle = PI / 4.0
		draw_set_transform(center+Vector2(1.0,1.5),angle)
		draw_texture_rect_region(texture,rect,region,Color(0.12,0.02,0.03,0.35))
		draw_set_transform(center,angle)
		draw_texture_rect_region(texture,rect,region,Color(1,1,1,0.94))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------------------
# 회유책(ACT_25) 창: 밴·스킵·해킹이 걸린 채 내 턴이 왔고 회유책이 있으면 [회유책 쓰기] / [그냥 두기]
# ---------------------------------------------------------------------------

var _appease_panel: PanelContainer = null


## 창을 띄우거나 닫는다 (내 자리 차례에 회유책 창이 떠 있을 때만 보인다).
func _refresh_appease_popup() -> void:
	var player: int = manager.current_player_id() if manager != null else -1
	var show: bool = manager != null and manager.appease_pending() and _is_human_seat(player) and (player == _dock_owner())
	if not show:
		if _appease_panel != null:
			_appease_panel.queue_free()
			_appease_panel = null
		return
	if _appease_panel != null:
		return
	var debuffs: PackedStringArray = []
	if state.is_banned(player):
		debuffs.append("밴")
	if bool(state.rest_next_turn.get(player, false)):
		debuffs.append("스킵")
	if manager.is_hack_turn(player):
		debuffs.append("해킹")
	_appease_panel = PanelContainer.new()
	_appease_panel.name = "AppeasePopup"
	_appease_panel.z_index = 60
	_appease_panel.add_theme_stylebox_override("panel", LobbyTheme.style(Color("fffaf0"), Color("2f9e44"), 4, 22, 10, 18))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_appease_panel.add_child(column)
	var title := LobbyTheme.label("회유책", 28, Color("2b8a3e"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var body := LobbyTheme.label("지금 걸린 %s을(를) 회유책으로 풀까요?" % " · ".join(debuffs), 20, LobbyTheme.INK)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(420, 0)
	column.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var use := LobbyTheme.big_button("회유책 쓰기", func() -> void: _act(&"play_card", {"card_id": &"ACT_25"}), 22, Color("2f9e44"))
	use.name = "AppeaseUse"
	row.add_child(use)
	var keep := LobbyTheme.big_button("그냥 두기", func() -> void: _act(&"appease_pass", {}), 22, Color("868e96"))
	keep.name = "AppeasePass"
	row.add_child(keep)
	add_child(_appease_panel)
	_appease_panel.reset_size()
	_appease_panel.position = (get_viewport_rect().size - _appease_panel.size) * 0.5


# ---------------------------------------------------------------------------
# 판정 도구 터치로 고르기 (1.3.1)
# ---------------------------------------------------------------------------

## 지금 굴리는 사람이 직접 고를 수 있는 도구면 고르기 창을 연다. 열었으면 true (굴림은 고른 뒤에 보낸다).
## 테스트·즉시 모드(instant_roll_for_test)와 이어지는 굴림 도중에는 열지 않는다.
func _open_tool_pick(tool: BaseJudgmentTool) -> bool:
	if _tool_pick != null:
		return true
	if instant_roll_for_test or tool == null or not ToolPick.supports(tool.tool_id) or tool.has_pending_state() or _is_bot_turn():
		return false
	_tool_pick = ToolPickModal.new()
	var on_table: bool = CARD_TABLE_TOOLS.has(tool.tool_id)
	_tool_pick.setup(tool.tool_id, on_table)
	_tool_pick_key = _tool_pick_state_key()
	_tool_pick.picked.connect(_on_tool_picked)
	add_child(_tool_pick)
	if on_table:
		_enter_card_view(tool.tool_id)
		_tool_pick.table_center = _card_table_center()
	return true


func _on_tool_picked(indices: Array[int]) -> void:
	var still_mine: bool = _tool_pick != null and _tool_pick_key == _tool_pick_state_key()
	if still_mine and _tool_pick.tool_id==&"DICE_HWATU": _tool_pick.revealing=true
	else: _close_tool_pick()
	if still_mine and manager.current_state == TurnManager.State.PHASE_ROLL_WAIT and not manager.is_game_over:
		_act(&"roll", {"pick": indices})


func _close_tool_pick() -> void:
	if _tool_pick != null:
		_tool_pick.queue_free()
		_tool_pick = null
	_tool_pick_key = ""


## 고르는 동안 차례·단계·도구가 바뀌면(시간 초과로 엔진이 자동으로 굴림 등) 창을 닫는다.
func _sync_tool_pick() -> void:
	_sync_v140_control()
	_sync_card_view()
	if _tool_pick!=null and _tool_pick.revealing and _fx_busy: return
	if _tool_pick != null and (manager == null or manager.is_game_over or _tool_pick_key != _tool_pick_state_key()):
		_close_tool_pick()


func _tool_pick_state_key() -> String:
	if manager == null or state == null or manager.current_state != TurnManager.State.PHASE_ROLL_WAIT:
		return ""
	var roller: int = manager.current_player_id()
	return "%d:%d:%s:%d" % [state.round_number, roller, str(state.tools[roller].tool_id), manager.move_queue.size()]


## 카드형 판정 도구 (1.3.1): 쓰는 동안 보드를 알까기 시점(위에서 내려다본 평평한 판)으로 펴고, 판 위에 카드를 바로 깐다.
const CARD_TABLE_TOOLS: Array[StringName] = [&"DICE_TAROT", &"DICE_HWATU", &"HOLDEM", &"DICE_SCRATCH", &"DICE_MAHJONG"]  # 1.3.1 스크래치 복권도 판 위 계산대에서 긁는다
var _card_view_on: bool = false
var _card_view_player: int = -1
## 카드를 쓰는 동안 판 가운데를 당겨 본다 (보드·말 층만 확대, 화면 UI는 그대로). 시점 전환과 같은 움직임으로 들어가고 나온다.
## 1.3.1: 판 가운데를 당겨 보고(2.2배, 보이는 화면이 넓거나 높으면 그만큼 더) 그 위에 카드 매트(CardMat)를 펼친다. 매트 밖 보드는 어둡게 덮인다.
var card_zoom: float = 2.2
var _card_mat: CardMat = null
## 지금 카드 시점을 쓰는 도구.
var _card_view_tool: StringName = &""

var _card_view_serial: int = 0
var _card_zoom_on: bool = false
## 판 가운데로 들어가고 나오는 시간 (크게 당기므로 알까기 0.26초보다 느긋하게).
const CARD_VIEW_TIME: float = 0.45


func _enter_card_view(tool_id: StringName = &"DICE_TAROT") -> void:
	if _card_view_on or _alkkagi_saved_view != -1 or state == null:
		return
	_card_view_tool = tool_id
	_open_card_mat(tool_id)
	_card_view_on = true
	_card_view_serial += 1
	_card_zoom_on = true
	_card_view_player = manager.current_player_id() if manager != null else -1
	_alkkagi_top_view(true, false, CARD_VIEW_TIME)


## 원래 시점으로 돌아온다 (돌아오는 움직임이 끝날 때까지 기다린다: 말 이동은 원래 시점에서).
func _leave_card_view() -> void:
	if not _card_view_on:
		return
	_card_view_on = false
	_card_view_player = -1
	_card_view_serial += 1
	var serial: int = _card_view_serial
	if _card_mat != null and is_instance_valid(_card_mat):
		await _card_mat.roll_up()  # 매트를 말아 넣은 뒤 판 밖으로 물러난다
		if serial != _card_view_serial or _card_view_on:
			return  # 말아 넣는 사이에 판이 초기화됐거나 다시 카드 시점에 들어왔다
	_alkkagi_top_view(false, false, CARD_VIEW_TIME)
	while _alkkagi_camera_tween != null and _alkkagi_camera_tween.is_running() and is_inside_tree():
		await get_tree().process_frame
	_release_card_zoom()
	if _presenter != null:
		_presenter.center = _board_center() + Vector2(0, -40)  # 평소 연출 자리 (_apply_layout과 같다)
		_presenter.table_scale = 1.0


## 카드 매트를 판 가운데에 펼친다 (보드·말보다 위, 화면 UI보다 아래). 카드가 놓일 자리는 열린 창에서 매 프레임 읽는다.
func _open_card_mat(tool_id: StringName) -> void:
	if not _fx_on() or instant_roll_for_test:
		return
	if _card_mat == null or not is_instance_valid(_card_mat):
		_card_mat = CardMat.new()
		add_child(_card_mat)
		_card_mat.slot_source = _card_slot_rects
	move_child(_card_mat, _pawn_layer.get_index() + 1)
	_card_mat.setup(tool_id)
	_card_mat.mat_scale = 1.25 if MobileSupport.touch_mode() else 1.0
	_card_mat.mat_center = _card_table_center()
	_card_mat.unroll(0.12)


## 열린 고르기·교환 창의 카드 자리 (매트 좌표).
func _card_slot_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var source: Array[Rect2] = []
	if _tool_pick != null and is_instance_valid(_tool_pick):
		source = _tool_pick.slot_rects()
	elif _holdem_exchange != null and is_instance_valid(_holdem_exchange):
		source = _holdem_exchange.slot_rects()
	var inverse: Transform2D = get_global_transform().affine_inverse()
	for rect: Rect2 in source:
		rects.append(Rect2(inverse * rect.position, rect.size / get_global_transform().get_scale()))
	return rects


## 판 가운데를 당겨 본다: weight 0~1 (알까기 시점 전환과 같은 값). 기차 연출의 카메라와 같은 방식 (보드·말 층을 같은 변환으로).
func _apply_card_zoom(weight: float) -> void:
	if _board_layer == null or _pawn_layer == null:
		return
	var zoom: float = lerpf(1.0, card_zoom * _visible_span_ratio(), weight)
	var center: Vector2 = BOARD_ORIGIN + Vector2.ONE * BOARD_SIZE * 0.5
	var offset: Vector2 = _off_center + center * (1.0 - zoom)
	_board_layer.scale = Vector2.ONE * zoom
	_pawn_layer.scale = Vector2.ONE * zoom
	_board_layer.position = offset
	_pawn_layer.position = offset
	if _draw_fx != null:
		_draw_fx.set_deck_view(offset, zoom, _off_center)  # 판 옆 카드 더미도 같은 변환으로 (줌인 때 따로 떠 보이지 않게)


## 지금 보이는 화면이 디자인 크기(1366x768)보다 몇 배 넓거나 높은가 (보드 좌표 기준, 1 이상).
func _visible_span_ratio() -> float:
	if not is_inside_tree():
		return 1.0
	var visible: Vector2 = get_viewport_rect().size / get_global_transform().get_scale()
	return maxf(1.0, maxf(visible.x / DESIGN_SIZE.x, visible.y / DESIGN_SIZE.y))


func _release_card_zoom() -> void:
	if not _card_zoom_on:
		return
	_card_zoom_on = false
	_apply_card_zoom(0.0)


## 펼친 판의 한가운데 (카드를 까는 자리).
func _card_table_center() -> Vector2:
	return _board_center()


## 야추 주사위 케이스 (1.3.1): 케이스가 뜨면 카드 시점(판 가운데 확대)으로 들어가 판 한가운데에 놓고, 사라지면 돌아온다.
func _sync_yacht_case() -> void:
	_sync_stage_card_view(_stage_yacht, &"DICE_YACHT")


## 카드 시점에서 쓰는 스테이지 (1.3.1: 야추 케이스·블랙잭 테이블). 스테이지가 뜨면 판 가운데로 다가가고, 사라지면 돌아온다.
const CARD_VIEW_STAGES: Array[StringName] = [&"DICE_YACHT", &"DICE_BLACKJACK", &"DICE_PINBALL"]  # 핀볼도 야추처럼 판 가운데에 내려놓고 쏜다


func _sync_stage_card_view(stage: Control, tool_id: StringName) -> void:
	if stage == null:
		return
	# 스테이지 자리는 화면 배치가 맡는다 (판 가운데 근처, 아래 기물 독·버튼과 겹치지 않는다).
	var rolling: bool = bool(stage.get("active"))
	if stage.visible and not manager.is_game_over:
		# 즉시 모드(테스트·자동 진행)에서는 시점을 옮기지 않는다. 확정 뒤(연출 중, 굴리는 중 아님)에는 다시 들어가지 않는다.
		if not _card_view_on and not instant_roll_for_test and (not _fx_busy or rolling):
			_enter_card_view(tool_id)
			if stage == _stage_pinball and not rolling and _fx_on():
				_stage_pinball.drop_in(CARD_VIEW_TIME * 0.6)  # 판 가운데로 다가가는 사이 핀볼대를 위에서 쿵 내려놓는다
	else:
		if _card_view_on and _card_view_tool == tool_id and not rolling and (not _fx_busy or instant_roll_for_test):
			_leave_card_view()


## 차례가 넘어가거나 게임이 끝났는데 카드 시점이 남았으면 돌려놓는다 (취소·시간 초과 대비).
func _sync_card_view() -> void:
	if not _card_view_on:
		return
	var showing: bool = _fx_busy or _tool_pick != null or _holdem_exchange != null or (_presenter != null and _presenter.active) or (_card_view_tool == &"DICE_YACHT" and _stage_yacht != null and _stage_yacht.visible) or (_card_view_tool == &"DICE_BLACKJACK" and _stage_blackjack != null and _stage_blackjack.visible) or (_card_view_tool == &"DICE_PINBALL" and _stage_pinball != null and _stage_pinball.visible)
	if manager == null or manager.is_game_over:
		_leave_card_view()
	elif showing:
		return  # 엔진은 연출보다 앞서 간다 (턴 종료 결과면 벌써 다음 차례다): 보여 주는 중에는 연출 쪽 _leave_card_view를 기다린다
	elif manager.current_player_id() != _card_view_player:
		_leave_card_view()
	elif not manager.current_state in [TurnManager.State.PHASE_MOVING_STEP, TurnManager.State.PHASE_RESOLUTION, TurnManager.State.PHASE_NEUTRAL_NPC]:
		return  # 굴림 대기·결과 직후(말 고르기 전): 결과 연출이 이어서 판 위에서 나오고, 다 보면 _leave_card_view가 돌려놓는다
	elif _tool_pick == null and _holdem_exchange == null and not _fx_busy and not (_presenter != null and _presenter.active) and not _holdem_round_open():
		_leave_card_view()


func _holdem_round_open() -> bool:
	var tool: BaseJudgmentTool = state.tools.get(manager.current_player_id()) if state != null and manager != null else null
	return tool != null and tool.tool_id == &"HOLDEM" and tool.has_pending_state()


## 고르기 창이 떠 있는가 (테스트용).
func tool_pick_modal() -> ToolPickModal:
	return _tool_pick


## 대기 과녁 위 끌기: 누르면 다트를 잡고, 끄는 대로 다트가 당겨지고, 위로 휙 끌어 놓으면 던진다 (결과는 평소처럼 엔진이 정한다).
func _on_dart_idle_input(event: InputEvent) -> void:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_dart_idle.accept_event()
		if button.pressed:
			_dart_drag = true
			_dart_press = button.position
			_dart_press_msec = Time.get_ticks_msec()
			return
		if not _dart_drag:
			return
		_dart_drag = false
		_dart_idle.set_pull(Vector2.ZERO)
		# 1.3.1: 꺼낸 과녁을 누르면(끌지 않고) 던진다. 위로 끌어 던지기도 그대로.
		var tapped: bool = button.position.distance_to(_dart_press) < 10.0
		if tapped or dart_throw_released(_dart_press, button.position, Time.get_ticks_msec() - _dart_press_msec, MobileSupport.touch_mode()):
			_on_roll_pressed()
		return
	if motion != null and _dart_drag:
		_dart_idle.accept_event()
		_dart_idle.set_pull(motion.position - _dart_press)


## 끌어 놓은 동작이 던지기인가: 위쪽으로 기준 거리 이상, 또는 짧고 빠르게 위로 튕겼다.
static func dart_throw_released(from: Vector2, to: Vector2, held_msec: int, touch: bool) -> bool:
	var upward: float = from.y - to.y
	var needed: float = DART_THROW_DISTANCE_TOUCH if touch else DART_THROW_DISTANCE
	if upward >= needed and upward >= absf(to.x - from.x) * 0.6:
		return true
	return touch and upward >= needed * 0.6 and held_msec <= 220


# ---------------------------------------------------------------------------
# 파워 게이지 (1.3.1 부활)
# ---------------------------------------------------------------------------

## 지금 굴릴 도구가 게이지를 쓰는가.
func _tool_has_gauge() -> bool:
	if state == null or manager == null:
		return false
	var tool: BaseJudgmentTool = state.tools.get(_dock_owner())
	return tool != null and GAUGE_TOOLS.has(tool.tool_id)


## 버튼에 게이지를 붙인다: 누르면 모으기 시작, 버튼 밖에서 떼면 취소.
func _attach_gauge(button: BaseButton) -> void:
	button.button_down.connect(func() -> void: _begin_charge(button, false))
	button.button_up.connect(func() -> void: call_deferred("_stop_charge_if_unconfirmed"))


func _attach_yacht_gauges() -> void:
	if _stage_yacht == null:
		return
	for gauge_button: Button in _stage_yacht.gauge_buttons():
		if gauge_button == null:
			if is_inside_tree():
				get_tree().process_frame.connect(_attach_yacht_gauges, CONNECT_ONE_SHOT)
			return
	for gauge_button: Button in _stage_yacht.gauge_buttons():
		_attach_gauge(gauge_button)


## 게이지를 띄울 기준 버튼 (스페이스로 모을 때).
func _gauge_anchor() -> Control:
	if state != null and state.tools.get(_dock_owner()) is ToolYacht and _stage_yacht != null:
		for button: Button in _stage_yacht.gauge_buttons():
			if button.visible and not button.disabled:
				return button
	return _roll_button


## 모으기 시작. 시작했으면 true.
func _begin_charge(anchor: Control, by_key: bool) -> bool:
	if _charging or instant_roll_for_test or not _tool_has_gauge() or manager.is_game_over or _is_bot_turn() or _ui_busy() or _stack_overlay != null or _tile_pick_active:
		return false
	if manager.current_state != TurnManager.State.PHASE_TURN_BEGIN and manager.current_state != TurnManager.State.PHASE_ROLL_WAIT:
		return false
	var tool: BaseJudgmentTool = state.tools[_dock_owner()]
	if tool is ToolPinball and _pinball_ready_key != _pinball_key():
		return false  # 핀볼은 [발사 준비] 뒤 발사 버튼을 꾹 눌러 스프링을 당긴다
	if anchor == null or not anchor.is_visible_in_tree() or (anchor is BaseButton and (anchor as BaseButton).disabled):
		return false
	_ensure_power_gauge()
	_charging = true
	_charge_by_key = by_key
	_charge_clock = 0.0
	_charge_value = 0.0
	_charge_anchor = anchor
	(_power_gauge.get_node("FullPowerZone") as Control).visible = bool(state.full_power_players.get(_dock_owner(), false))
	_power_gauge.visible = true
	_place_power_gauge()
	Sfx.play(&"charge", -4.0, 0.0)
	return true


## 모은 값을 꺼내고 게이지를 닫는다 (모으지 않았으면 -1).
func _take_charge() -> float:
	if not _charging:
		return -1.0
	var value: float = _charge_value
	_stop_charge()
	return value


func _stop_charge() -> void:
	_charging = false
	_charge_by_key = false
	_charge_anchor = null
	if _power_gauge != null:
		_power_gauge.visible = false
	if _stage_pinball != null and _stage_pinball.visible and not _stage_pinball.active:
		_stage_pinball.set_pull(0.0)


## 버튼 밖에서 손을 떼 pressed가 오지 않았으면 게이지를 취소한다.
func _stop_charge_if_unconfirmed() -> void:
	if _charging and not _charge_by_key:
		_stop_charge()


func _tick_charge(delta: float) -> void:
	if not _charging:
		return
	if _charge_anchor == null or not is_instance_valid(_charge_anchor) or not _charge_anchor.is_visible_in_tree() or manager.is_game_over or _is_bot_turn():
		_stop_charge()
		return
	_charge_clock += delta
	_charge_value = pingpong(_charge_clock * GAUGE_SPEED, 1.0)
	_power_bar.value = _charge_value * 100.0
	_power_label.text = "POWER %d%%" % int(_charge_value * 100.0)
	# UX-07 (HANDOFF-059): 빨강은 [풀 파워] 성공 구간 표시라서, 증강이 없으면 끝까지 노랑으로 둔다 (오해 방지)
	var full_power: bool = (_power_gauge.get_node("FullPowerZone") as Control).visible
	var hot: bool = full_power and _charge_value >= UtilityAugments.FULL_POWER_ZONE
	var fill: StyleBoxFlat = _style(Color("51cf66") if _charge_value < 0.4 else (Color("ff6b6b") if hot else Color("fcc419")), Color("fff3bf"), 2, 7, 0, 0)
	_power_bar.add_theme_stylebox_override("fill", fill)
	if _stage_pinball != null and _stage_pinball.visible and not _stage_pinball.active:
		_stage_pinball.set_pull(_charge_value)  # 발사대 스프링이 당겨진다
	_place_power_gauge()


const POWER_GAUGE_SIZE: Vector2 = Vector2(150, 36)
const POWER_GAUGE_GAP: float = 8.0


func _ensure_power_gauge() -> void:
	if _power_gauge != null:
		return
	_power_gauge = Control.new()
	_power_gauge.name = "PowerGauge"
	_power_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_gauge.z_index = 40
	_power_gauge.size = POWER_GAUGE_SIZE  # HUD-02: 바(H14)와 글자(H18)를 위아래로 나눠 겹치지 않게
	_power_bar = ProgressBar.new()
	_power_bar.size = Vector2(150, 14)
	_power_bar.min_value = 0.0
	_power_bar.max_value = 100.0
	_power_bar.show_percentage = false
	_power_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power_bar.add_theme_stylebox_override("background", _style(Color("fbf4df"), Color("a88660"), 2, 9, 0, 0))
	_power_gauge.add_child(_power_bar)
	# 풀 파워 (1.3.1): 증강을 가졌으면 게이지 끝 성공 구간을 금색 테두리로 보여 준다 (글 설명 없이 노릴 자리)
	var zone := Panel.new()
	zone.name = "FullPowerZone"
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.position = Vector2(150.0 * UtilityAugments.FULL_POWER_ZONE, -3)
	zone.size = Vector2(150.0 * (1.0 - UtilityAugments.FULL_POWER_ZONE), 20)
	var zone_style := StyleBoxFlat.new()
	zone_style.bg_color = Color(1.0, 0.83, 0.23, 0.18)
	zone_style.border_color = Color("ffd43b")
	zone_style.set_border_width_all(2)
	zone_style.set_corner_radius_all(5)
	zone.add_theme_stylebox_override("panel", zone_style)
	zone.visible = false
	_power_gauge.add_child(zone)
	_power_label = _make_label("POWER 0%", MobileSupport.text_px(13), Color("fff3bf"))
	_power_label.position = Vector2(0, POWER_GAUGE_SIZE.y - 18.0)
	_power_label.size = Vector2(150, 18)
	_power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_power_label.add_theme_constant_override("outline_size", 5)
	_power_label.add_theme_color_override("font_outline_color", Color("5c3a00"))
	_power_gauge.add_child(_power_label)
	_power_gauge.visible = false
	add_child(_power_gauge)
	_power_bar.size = Vector2(150, 14)  # 기본 테마 최소 높이(글자 포함)에 늘어나 있던 크기를 트리에 넣은 뒤 다시 맞춘다


## 게이지를 기준 버튼 바로 위 가운데에 둔다 (버튼 위에 도구 소품이 있으면 소품 위로).
func _place_power_gauge() -> void:
	if _power_gauge == null or _charge_anchor == null or not is_instance_valid(_charge_anchor):
		return
	# HUD-02 (HANDOFF-059): 소품 위로 띄우지 않고 기준 버튼 바로 위 8px에 붙인다 (보드 위에 떠 보이던 문제)
	var rect: Rect2 = _charge_anchor.get_global_rect()
	var at: Vector2 = get_global_transform().affine_inverse() * Vector2(rect.get_center().x, rect.position.y)
	_power_gauge.position = at - Vector2(_power_gauge.size.x * 0.5, _power_gauge.size.y + POWER_GAUGE_GAP)


## 게이지가 떠 있는가 (테스트용).
func power_charging() -> bool:
	return _charging


func power_value() -> float:
	return _charge_value


# ---------------------------------------------------------------------------
# 굴리기 전 도구 소품 (1.3.1)
# ---------------------------------------------------------------------------

## 내가 굴릴 차례면 굴리기 버튼 위에 내 판정 도구를 보드에 놓인 듯 세워 둔다. 굴리기 시작하면(연출·고르기 창) 숨긴다.
func _refresh_rest_prop() -> void:
	if manager == null or state == null or _roll_button == null:
		return
	var tool: BaseJudgmentTool = state.tools.get(_dock_owner())
	# 꺼내기 도구(1.3.1)는 미리 놓아 두지 않는다: 아무것도 없다가 [꺼내기]를 누르면 위에서 쿵 떨어진다
	var show: bool = tool != null and ToolRestProp.supports(tool.tool_id) and not TAKE_OUT_TOOLS.has(tool.tool_id) and not instant_roll_for_test and not manager.is_game_over \
		and _roll_button.is_visible_in_tree() and not _roll_button.disabled and not _is_bot_turn() and manager.current_player_id() == _dock_owner() \
		and (manager.current_state == TurnManager.State.PHASE_TURN_BEGIN or manager.current_state == TurnManager.State.PHASE_ROLL_WAIT) \
		and not tool.has_pending_state() and _tool_pick == null and not (_presenter != null and _presenter.active) and not _fx_busy
	if not show:
		if _rest_prop != null:
			_rest_prop.visible = false
		return
	if _rest_prop == null:
		_rest_prop = ToolRestProp.new()
		_rest_prop.name = "ToolRestProp"
		_rest_prop.z_index = 4
		add_child(_rest_prop)
	_rest_prop.visible = true
	_rest_prop.show_tool(tool.tool_id)
	var rect: Rect2 = _roll_button.get_global_rect()
	var at: Vector2 = get_global_transform().affine_inverse() * Vector2(rect.get_center().x, rect.position.y)
	_rest_prop.position = at - Vector2(_rest_prop.size.x * 0.5, _rest_prop.size.y - 6.0)
	_rest_prop_seen = {"tool": tool.tool_id, "player": _dock_owner(), "center": _rest_prop.hop_center(), "scale": _rest_prop.hop_scale(), "pose": _rest_prop.hop_pose(), "msec": Time.get_ticks_msec()}


## 굴리기 버튼 위 도구 소품 (테스트용).
func rest_prop() -> ToolRestProp:
	return _rest_prop


# ---------------------------------------------------------------------------
# HANDOFF-091 누적·다단계 판정 도구 대형 칸수 카운터 (HeroStepCounter · A안)
# ---------------------------------------------------------------------------

## 공개된 굴림 결과로 카운터를 갱신한다 (8종만). 끝난 결과(확정·실패)는 잠깐 보인 뒤 사라진다.
## HANDOFF-092: 판정 연출의 결과 글자가 처음 보인 순간 카운터도 함께 띄운다 (_reveal_roll은 같은 굴림이면 다시 세지 않는다).
const HERO_COUNTER_HOLD: float = 1.1

func _on_presenter_result_shown() -> void:
	if not _hero_pending.is_empty():
		_hero_counter_present(_hero_pending, true)


func _hero_counter_present(data: Dictionary, early: bool = false) -> void:
	if _hero_counter == null:
		return
	var result: Dictionary = data["result"]
	if not HeroStepCounter.shows(StringName(result.get("tool_id", &""))):
		return
	var roller: int = int(data["player_id"])
	var key: String = "%d:%d" % [roller, int(data.get("_history_turn", _roll_turn_serial))]
	var animate: bool = _fx_on() and not instant_roll_for_test
	_hero_counter.present(result, roller, key, _motion_pace(), animate, int(data.get("_hero_serial", -1)))
	_hero_counter_place(StringName(result["tool_id"]))
	if _hero_counter.settled and animate and not early:
		_hero_counter.fade_after(HERO_COUNTER_HOLD, _motion_pace())
	elif not early and not _hero_counter.chips.is_empty() and not _hero_counter.settled:
		# HANDOFF-093: 투척이 끝난 스택은 결과를 잠깐 보인 뒤 "이동 1/N"으로 바뀌어 칩을 쓰는 순서를 따라간다.
		var details: Dictionary = result.get("details", {})
		var more: bool = bool(result.get("reroll", false)) and bool(details.get("stack_more", true))
		if not more:
			if int((_gambler_flash.get(roller, {}) as Dictionary).get("multiplier", 0)) == -1:
				_hero_counter.drop_last_chip()  # 도박사 과열: 보너스 굴림의 눈금은 버려졌다
			_hero_counter.begin_moves(manager.move_queue, HERO_COUNTER_HOLD if animate else 0.0, _motion_pace())


func _hero_counter_use_chip() -> void:
	if _hero_counter != null and _hero_counter.moving:
		var animate: bool = _fx_on() and not instant_roll_for_test
		_hero_counter.use_chip(HERO_COUNTER_HOLD if animate else 0.0, _motion_pace())


## HANDOFF-095: 카드 매트를 펼친 채 카운터를 띄우는 4종. 매트 위 카드 행·스크래치 복권과 겹치지 않게 매트 우상단 바깥 안전 영역으로 옮긴다.
const HERO_COUNTER_MAT_TOOLS: Array[StringName] = [&"DICE_TAROT", &"DICE_HWATU", &"DICE_MAHJONG", &"DICE_SCRATCH"]
## 카드 매트 4종의 안전 영역 (보드 좌표): 상단 HUD(y ≤ 69) 아래, 우상단 프로필(x ≥ 1124) 왼쪽, 화면 가장자리 8px 안.
const HERO_COUNTER_SAFE_TOP: float = 74.0
const HERO_COUNTER_SAFE_RIGHT: float = 1112.0
const HERO_COUNTER_SCREEN_MARGIN: float = 8.0


## 자리: 기본 (876, 124). 카드 매트 4종(타로·화투·마작·스크래치)은 매트 우상단 바깥 안전 영역 (HANDOFF-095).
## (블랙잭·야추·홀덤·핀볼·D6은 카운터를 띄우지 않는다: HeroStepCounter.HERO_COUNTER_EXCLUDED_TOOLS)
func _hero_counter_place(tool_id: StringName) -> void:
	_hero_counter.position = hero_counter_spot(tool_id)


## 카운터가 놓일 자리 (보드 좌표). 테스트도 같은 길로 확인한다.
func hero_counter_spot(tool_id: StringName) -> Vector2:
	if not HERO_COUNTER_MAT_TOOLS.has(tool_id):
		return HeroStepCounter.POSITION
	var view: Rect2 = _hero_counter_view_rect()
	var right: float = minf(HERO_COUNTER_SAFE_RIGHT, view.end.x - HERO_COUNTER_SCREEN_MARGIN)
	var top: float = maxf(HERO_COUNTER_SAFE_TOP, view.position.y + HERO_COUNTER_SCREEN_MARGIN)
	for blocker: Rect2 in _hero_counter_top_right_panels(view):
		if blocker.position.y < top + HeroStepCounter.SIZE.y:
			right = minf(right, blocker.position.x - 12.0)  # 우상단 프로필과 12px 띄운다
	return Vector2(maxf(view.position.x + HERO_COUNTER_SCREEN_MARGIN, right - HeroStepCounter.SIZE.x), top)


## 지금 화면에 보이는 영역 (보드 좌표).
func _hero_counter_view_rect() -> Rect2:
	if not is_inside_tree():
		return Rect2(Vector2.ZERO, DESIGN_SIZE)
	var inverse: Transform2D = get_global_transform().affine_inverse()
	var screen: Rect2 = get_viewport_rect()
	return Rect2(inverse * screen.position, screen.size / get_global_transform().get_scale())


## 화면 우상단 사분면에 보이는 프로필 칸 (보드 좌표).
func _hero_counter_top_right_panels(view: Rect2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var inverse: Transform2D = get_global_transform().affine_inverse()
	for player_id: int in _profiles:
		var panel: Control = _profiles[player_id]["panel"]
		if panel == null or not is_instance_valid(panel) or not panel.is_visible_in_tree():
			continue
		var global: Rect2 = panel.get_global_rect()
		var rect := Rect2(inverse * global.position, global.size / get_global_transform().get_scale())
		if rect.get_center().x > view.get_center().x and rect.get_center().y < view.get_center().y:
			rects.append(rect)
	return rects


## 차례가 다른 사람에게 넘어갔는데 진행 중 카운터가 남아 있으면 치운다 (시간 초과·취소 대비).
func _hero_counter_sync(current: int) -> void:
	if _hero_counter == null or not _hero_counter.visible:
		return
	if manager.is_game_over or (_hero_counter.player_id != current and not _hero_counter.settled):
		_hero_counter.reset()
	elif _hero_counter.settled and not (_fx_on() and not instant_roll_for_test) and _hero_counter.player_id != current:
		_hero_counter.reset()


## 테스트용.
func hero_counter() -> HeroStepCounter:
	return _hero_counter
