# File: res://core_engine/game_state.gd
# Class: class_name GameState
# Role: 한 판의 모든 권위 상태(보드·기물·NPC·법전·손패·판정 도구)와 상태 변경 헬퍼. 모든 변화는 시그널로만 외부에 알린다.
class_name GameState
extends RefCounted

# --- 뷰/네트워크 계층이 구독하는 시그널 (코어는 UI를 직접 참조하지 않는다) ---
signal pawn_stepped(pawn_id: int, from_tile: int, to_tile: int)
signal pawn_warped(pawn_id: int, from_tile: int, to_tile: int)
signal pawn_sent_to_start(pawn_id: int, by_player: int)
## UX-02 (HANDOFF-059, 표시 전용): 방어 카드(또는 수은 보호막)를 쥐고도 막을 수 없었던 사출. reason: ban / mercury / neutral / domino / super.
## 규칙·RNG에는 영향이 없다 (화면이 말 위에 [왜 방어가 안 됐는지] 한 줄을 띄운다).
signal hit_undefendable(pawn_id: int, reason: StringName)
signal necklace_exploded(pawn_id: int, tile: int)  ## 사출 목걸이가 라운드 끝에 터지기 직전 (화면이 [펑!]을 보여 준다)
## 출발선으로 날아간 말의 원인 한 줄 (함정 이름 등): 로그가 "누가 처치"가 아니라 "누구의 어떤 함정에 걸려"로 쓰도록 쓴다. 로그가 읽으면 지운다 (게임 규칙에는 쓰지 않는다).
var ejection_causes: Dictionary = {}
## 🏆 법전에 걸린 특수 승리 기록이 올랐다 (1.01 진행도 연출): 기록 키, 올라간 뒤 값, 일이 일어난 칸(-1이면 모름).
signal law_stat_gained(player_id: int, key: StringName, value: int, tile: int)
## A real player-pawn capture, once per victim stack, before reset signals.
## Traps, self-recalls and NPC attacks deliberately do not emit this.
signal pawn_captured(attacker_pawn_id: int, victim_pawn_id: int)
signal pawn_finished(pawn_id: int)
signal pawn_evolved(pawn_id: int, kind: int, unit_no: int)
## 체스 폰이 반환점(BoardSpec.halfway_tile) 이상에 도달해 퀸으로 영구 승진했다.
signal pawn_promoted(pawn_id: int)
signal pawns_stacked(leader_id: int, member_ids: Array[int])
signal pawns_swapped(pawn_a_id: int, pawn_b_id: int)
signal pawn_teleported(pawn_id: int, to_tile: int)
signal npc_spawned(npc_id: int, tile: int)
signal npc_vanished(npc_id: int, tile: int)
signal npc_stepped(npc_id: int, from_tile: int, to_tile: int)
signal attachment_placed(tile: int, attachment_id: String, owner_id: int)
signal attachment_triggered(tile: int, attachment_id: String, pawn_id: int, cutscene_id: StringName)
signal card_drawn(player_id: int, card_id: StringName)
## Read-only presentation snapshot, before redistribution changes pieces/hands.
signal redistribution_started(hand_counts: Dictionary, reference_player: int)
signal card_stolen(player_id: int, card_id: StringName)
## 딱지(1.5.0 문방구): 잡힌 사람(victim)의 손패 1장이 모두에게 공개됐다 (카드는 그대로 손에 남는다).
signal card_peeked(by_player: int, victim: int, card_id: StringName)
## 서버 롤백(ACT_31, 1.4.0): attacker가 victim의 손패 card_id를 덱 맨 밑으로 태웠다.
signal card_rolled_back(attacker: int, victim: int, card_id: StringName)
## 전원 공용 손패(SUPER_20, 1.4.0): 각자 넣은 장수 {player: n}와 합친 공용 손패 장수.
signal shared_hand_merged(counts: Dictionary, pool_size: int)
## 핑거 스냅(SUPER_21, 1.4.0): {player: [소각한 카드]} (공용 손패 동안은 고른 사람 하나에 공용 손패분).
signal finger_snapped(burned: Dictionary)
## ACT_01이 턴 순서 반전을 요청했다. 턴 순서는 TurnManager가 소유하므로 TurnManager가 구독해 처리한다.
signal turn_order_reverse_requested()
## 단체 이동 카드 (1.5.0: ACT_29 OMR 밀려 쓰기 · ACT_34 옥상으로 따라와!): 말을 옮기기 직전. moves [{pawn, from, to}] (to 0 = 완주), info {by, direction | corner}.
signal mass_shifted(kind: StringName, moves: Array[Dictionary], info: Dictionary)
## 단체 이동 뒤 겹친 칸의 정산: 밀려난 말 id들.
signal mass_settled(kind: StringName, ejected: Array[int])
## 트릭 (ACT_30, 1.5.0): target의 다음 차례 판정 도구가 tool_id로 바뀐다.
signal tool_tricked(by_player: int, target: int, tool_id: StringName)
## 보드 대환장 셔플 (SUPER_23, 1.5.0): 자리를 바꾸기 직전. moves [{pawn, from, to}], traps [{id, from, to}].
signal board_shuffled(moves: Array[Dictionary], traps: Array)
## ACT_03 우노 +4 결과: victim 플레이어의 선두 말이 from_tile에서 to_tile로 4칸 후퇴했다.
signal bomb_resolved(shooter: int, victim: int, pawn_id: int, from_tile: int, to_tile: int)
## ACT_02 뱅! 저격 결과: 저격당한 선두 말이 from_tile에서 to_tile로 2칸 밀려났다.
## 긴급 엄폐(ACT_22): 말 하나가 택배 박스를 뒤집어썼다. 펭짱 8호(ACT_21): 펭귄이 날아가 부딪힌 말들. 전문적 해킹(ACT_23): 대상의 다음 턴이 자동 진행으로 바뀐다.
signal cover_applied(pawn_id: int)
## 수은 가드(ACT_26): 말 하나에 수은 보호막이 씌워졌다 / 공격 카드 사출을 막고 보호막이 사라졌다.
signal mercury_applied(pawn_id: int)
signal mercury_blocked(pawn_id: int, tile: int)
## 이프리트의 분노(TRP_C05): 지나간 말 주인의 카드 1장이 불탔다 (카드는 덱 맨 밑으로).
signal card_burned(player_id: int, card_id: StringName, tile: int)
signal penguin_flew(player_id: int, pawn_id: int, from: Vector2, to: Vector2, hits: Array[int])
signal hack_applied(player_id: int, target_player: int)
signal bang_resolved(shooter: int, target_pawn_id: int, from_tile: int, to_tile: int)
## 기물 능력 알림: 룩 캐슬링(위치 교환) / 백돌 무적에 막혀 밀려남.
signal pawns_castled(pawn_a_id: int, pawn_b_id: int)
signal dash_pad_triggered(pawn_id: int, tile: int)
## 리벤지 부스터가 장전된 말이 출발한다 (첫 걸음 직전). base: 기본 눈금, bonus: 추가 칸, total: 최종 계획 칸 수.
signal revenge_boost_fired(pawn_id: int, base_steps: int, bonus: int, total: int)
signal pawn_pushed_back(pawn_id: int, from_tile: int, to_tile: int)
## 바둑 백돌 방어막이 잡기·함정을 막고 깨졌다 / 다시 차올랐다.
signal shield_broken(pawn_id: int, tile: int)
## 나이트 [기사의 맹세]가 이번 차례의 잡기·함정 사출을 막았다 (방어는 남는다).
signal guard_blocked(pawn_id: int, tile: int)
signal shield_recharged(pawn_id: int)
## 지뢰찾기 공병이 적 함정을 해체했다.
signal trap_defused(tile: int, attachment_id: String, pawn_id: int)
## TRP_05 도미노 연쇄: 밟은 말(pawn_id)이 멈췄고 chain 칸들의 함정이 연쇄로 터졌다. passed는 예전 형식 호환용(항상 빈 배열).
signal domino_collapsed(pawn_id: int, passed: Array[int], chain: Array[int])
## ACT_07 무너지는 탑이 tile에 벼락을 쳐 말들을 흩어 놓았다 (scattered: {"pawn_id", "from", "to"}).
signal tower_struck(tile: int, scattered: Array[Dictionary])
## ACT_07 무너지는 탑: 한 변의 설치물이 무너졌다. / ACT_10 빠루를 휘둘렀다.
signal side_collapsed(side: int, tiles: Array[int], destroyed: int)
signal crowbar_swung(player_id: int, tiles: Array[int])
## 소환 카드·폭주 기관차: 사료스탕스·와구와구 유령·기관차가 길을 쓸었다.
signal npc_swept(display_id: StringName, path: Array[int], ejected: Array[int])
## Presentation snapshot point, before the one-shot sweep resets pawns or removes traps.
signal npc_sweep_started(display_id: StringName, path: Array[int])
## ACT_08 운명의 수레바퀴: outcome은 "swap"(내 말 mine_id와 적 말 enemy_id의 위치 교환) 또는 "retreat"(적 말 후퇴, mine_id = -1).
signal wheel_turned(player_id: int, mine_id: int, enemy_id: int, outcome: StringName)
## ACT_09 일기토 데스매치 신청: challenger가 defender에게 결투를 걸었다 (진행은 TurnManager가 입력을 받아 한다).
signal duel_requested(challenger: int, defender: int)
## 다음 결투의 종목 (종목별 일기토 카드 ACT_09A~F, -1 = 무작위). TurnManager가 결투를 시작하며 비운다.
var duel_game_request: int = -1
## 랜덤 도구 스타트로 정해진 시작 도구 {player: 도구 id} (규칙이 꺼져 있으면 빈 값).
var start_tools: Dictionary = {}
signal snapshot_restored()
signal victory_declared(player_id: int, reason: StringName)
## 강제 연대책임: 두 말이 묶였다 / 묶인 짝이 같이 골인(&"finish")·탈락(&"eject")했다.
signal pawns_bonded(pawn_a_id: int, pawn_b_id: int)
signal bond_resolved(kind: StringName, pawn_id: int, partner_id: int)
## 초증강 아우토반 니트로: 말이 코너를 향해 직진한다 (움직이기 전에 방송한다). path: 지날 칸들(마지막이 멈출 칸, 결승이면 0), blocked: 말이 서 있어 멈춘 칸(-1이면 막힘 없음).
signal nitro_dashed(pawn_id: int, path: Array[int], blocked: int)
## 점프 부스트: 눈금 이동으로 도착한 경유지(waypoint)에서 처치 판정을 마치고 bonus칸 더 간다 (이동 4단계 중 4단계).
signal leapfrog_boosted(pawn_id: int, waypoint: int, bonus: int)
## 8번 공: 처치한 자리에서 steps칸 더 굴러간다 (추가 이동 시작).
signal capture_charge_started(pawn_id: int, steps: int)
## 기물 고유 능력이 발동했다 (보드 위 원인 뱃지용 표시 이벤트). passive는 PassiveCallout.TEXTS의 키.
signal passive_triggered(pawn_id: int, passive: StringName)
## v1.1 모브 큐이의 오이를 밟아 [오이 카드]를 받았다.
signal cucumber_given(player_id: int, tile: int)
## v1.1 기억상실빔이 사출을 막았다.
signal amnesia_blocked(pawn_id: int, tile: int)
signal roll_penalty_set(player_id: int, amount: int)  ## 방해령 메죵: 그 사람의 다음 눈금에서 깎을 칸 수가 정해졌다
signal haunt_shifted(pawn_id: int, direction: int)  ## 방해령 베루(-1)·사리(+1)가 말을 1칸 옮기기 직전 (화면이 짧은 작은 점프로 보여 준다)
signal haunt_boost_set(player_id: int)  ## 방해령 허리케인 포스 제정: 이 사람의 카드 드로우에 방해령 가중치가 붙었다
## v1.1 현상금 수배서: 수배된 말을 잡아 현상금을 받았다.
signal bounty_claimed(hunter: int, pawn_id: int, steps: int)
signal spirits_shifted  ## 정령산: 정령 칸의 정령을 다시 배치했다 (판 시작·매 라운드)
## 도착 칸 효과가 정해진 순간 (자판기 음료·가마솥 물약·차원문·스피키). 화면은 이 원인을 먼저 보여 준 뒤에 이어지는 이동·처치를 재생한다
## (HANDOFF-058 원인 선행: 신호는 효과의 이동·사출보다 먼저 나간다). kind: &"vending"·&"cauldron"·&"rift"·&"spiky"·&"feast"·&"plaza", info: 종류별 내용.
signal tile_event(pawn_id: int, tile: int, kind: StringName, info: Dictionary)
signal spirit_triggered(pawn_id: int, tile: int, spirit: StringName)  ## 정령산: 말이 정령 칸의 효과를 받았다 (불·물·바람은 도착, 땅은 지나가다 멈춤)

var board: BoardGraph = BoardGraph.new()


func _init() -> void:
	pawn_captured.connect(_trpg_level_up)


## TRPG 공통 패시브: 처치하면 레벨 업 (방어로 처치가 취소되면 되돌릴 수 있게 기록한다).
func _trpg_level_up(attacker_pawn_id: int, victim_pawn_id: int) -> void:
	var attacker: PlayerPawn = get_pawn(attacker_pawn_id)
	var victim: PlayerPawn = get_pawn(victim_pawn_id)
	if attacker == null or victim == null or not attacker.is_trpg() or attacker.owner_id == victim.owner_id:
		return
	if attacker.trpg_level >= PlayerPawn.TRPG_MAX_LEVEL:
		return
	var entry := record_effect(victim.owner_id, "trpg:%d" % attacker.entity_id, attacker.trpg_level)
	attacker.trpg_level += 1
	# Keep the provisional level available to movement logic, but wait to present it if a defense can undo it.
	if not bool(entry.get("stats_committed", true)):
		return
	passive_triggered.emit(attacker.entity_id, &"trpg_level")

## Node 기반 법전. 씬 트리에 붙이지 않고 GameState가 수명을 관리한다.
var rulebook: RuleBookManager = RuleBookManager.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var player_ids: Array[int] = []
var pawns: Array[PlayerPawn] = []
var npcs: Array[NeutralNPC] = []
var _next_npc_id: int = 100
## 연출 힌트(결과와 무관, 저장하지 않음): 지금 뽑는 카드가 이 말의 능력에서 나왔다 (-1 = 덱에서). 화면이 카드를 그 말에서 날린다.
var draw_source_pawn: int = -1

## 플레이어 ID -> Array[StringName] 손패 / 플레이어 ID -> BaseJudgmentTool. (스냅샷에 포함되지 않는다.)
var hands: Dictionary = {}
var tools: Dictionary = {}
var card_deck: Array[StringName] = []

## 폭풍 전진 가속 기믹(부스터 발판 · 말 밟고 점프 · 리벤지 부스터)을 켠다. 규칙 판정용 스위치라 단위 테스트가 기본 이동 규칙만 따로 검증할 때 끈다.
var boost_gimmicks: bool = true
## 이 판의 규칙 설정 (MatchRules: 함정 공개·초증강 빈도·법전·속도·입문 드래프트). setup 전에 넣는다.
var match_rules: Dictionary = MatchRules.defaults()
var current_player: int = -1
var round_number: int = 1
## 남은 '전체 역주행' 라운드 수 (ACT_01).
var reverse_move_rounds_left: int = 0
## 이번 턴 첫 굴림 결과에 더할 값 (ACT_04 긴급 로켓 부스터). 굴림에 쓰이거나 턴이 시작되면 0으로 돌아간다.
var roll_bonus: int = 0
## 코너에 정확히 도착해 얻은 버프: 플레이어 -> 다음 굴림 결과에 더할 칸 수 (굴림에 쓰이면 사라진다).
var corner_buff: Dictionary = {}
## [초증강] 악마의 계약: 플레이어별 영구 굴림 보너스 칸수.
var permanent_roll_bonus: Dictionary = {}
## [범용] 증강의 영구 기록: 손패 상한 추가(에심당 뽈사탕) · 굴림 운(손은 눈보다 빨라) · 리바이브 장전 수 · 이동 +1을 받은 횟수(슈파볼트).
var hand_bonus: Dictionary = {}
var lucky_dice: Dictionary = {}
var revive_charges: Dictionary = {}
var utility_move_plus: Dictionary = {}
## [범용] 슬슬 지루한데...: 모두의 결승선이 영구로 당겨진 칸 수 (템포 업 당기기와 더한다).
var goal_shrink_bonus: int = 0
## [범용] 올 픽션을 이미 쓴 라운드 (라운드당 1회).
var reshuffle_round: int = -1
## [범용] 즉발 증강의 보드 콜아웃 대기열 (화면이 읽고 비운다, 저장하지 않는다).
var utility_fx: Array[Dictionary] = []
## [초증강] 주사위 도박사의 영혼: 플레이어 -> 효과가 켜진 라운드 번호 (그 라운드 동안만 이동 2배).
var gambler_round: Dictionary = {}
## 기간이 있는 초증강 상태 (평화주의자·날조와 선동·눈먼 자의 도시·사출 목걸이): SuperStatus가 읽고 쓴다. 스냅샷에 담긴다.
var super_status: Dictionary = {}
## 정령산: 정령 칸 -> 깃든 정령 (MountainSpirits: fire/water/earth/wind). 판 시작과 매 라운드 시작마다 다시 배치한다.
var spirits: Dictionary = {}
## 유령 늪 (1.4.0): 스피키가 숨은 호박밭 칸 (-1이면 지금은 쉬는 중 또는 유령 늪이 아님). 모두에게 비공개 (GhostSwamp).
var spiky_tile: int = -1
## 쉬던 스피키가 다시 숨는 라운드 (0이면 쉬지 않음).
var spiky_wake_round: int = 0
## 수인 숲 (1.5.0): 잔칫상 네 칸이 함께 쓰는 게이지 (0~3, 4가 되는 순간 막타 보상을 주고 0으로. BeastForest).
var feast_stack: int = 0
## 수인 숲: 말 -> 광장을 마지막으로 겪은 차례 (turn_serial). 한 말은 한 차례에 한 번만.
var plaza_turns: Dictionary = {}
## 핵폭탄 예고 (ACT_36, 1.4.0): [{"tile": 칸, "owner": 시전자}]. 시전자의 다음 차례 시작에 그 칸과 앞뒤 1칸이 터진다. 설치물이 아니다.
var nukes: Array[Dictionary] = []
## 변신! (ACT_28, 1.4.0): 게임 전체에서 낸 발동 카드 기록 [{"player": 낸 사람, "card": 카드}] (최근 8장, 변신! 자신 제외).
var instant_log: Array[Dictionary] = []
## 단체 이동 카드의 남은 정산 (MassShift): 방어 여부가 모두 정해진 뒤 겹친 칸·완주·도착 함정을 마저 처리한다. 비어 있으면 없음.
var mass_pending: Dictionary = {}
## 트릭 (ACT_30, 1.5.0): 플레이어 -> 다음 차례에 쓸 바뀐 판정 도구 ID (그 차례가 시작될 때 지워진다).
var tool_tricks: Dictionary = {}
## 트릭으로 바뀐 차례 동안 맡아 둔 원래 판정 도구 {플레이어: BaseJudgmentTool} (차례가 끝나면 돌려준다, 스냅샷에는 담지 않는다).
var swapped_tools: Dictionary = {}
## 그림자 분신술 (ACT_32, 1.4.0): 이번 차례 굴림을 내 말 2개에 나눌 수 있는 사람 {player_id: true}. 차례가 끝나면 사라진다.
var shadow_clone: Dictionary = {}
## 분신술로 나눈 첫 이동을 한 말 (두 번째 이동은 다른 말로) {player_id: 말 id}.
var shadow_first: Dictionary = {}
## 지금이 판 전체에서 몇 번째 차례인가 (TurnManager가 차례를 시작할 때 1 늘린다): "차례당 1회" 기물 능력(젤리 곰·마카롱)이 본다.
var turn_serial: int = 0
## v1.1 기억상실빔: 이 라운드 동안 모든 말이 사출 면역 (-1이면 꺼짐).
var amnesia_round: int = -1
## v1.1 강화 망치: 강화를 고르는 중인 사람 -> 지금 강화 단계(+N) / 멈춰서 다음 굴림에 더할 +N.
var hammer_pending: Dictionary = {}
var hammer_bonus: Dictionary = {}
## v1.1 관성 드리프트를 가진 사람 / 현상금 수배서: 사냥꾼 -> 수배된 말 ID.
var drift_players: Dictionary = {}
## 1.3.1 [범용] 풀 파워를 가진 사람 (파워 게이지 빨간 끝에서 던지면 +2칸).
var full_power_players: Dictionary = {}
## v1.1 방해령 메죵: 플레이어 -> 다음 이동 눈금에서 깎을 칸 수 (그 사람의 다음 굴림에 한 번 적용되고 사라진다).
## 전문적 해킹(ACT_23): 플레이어 -> 자동 진행으로 보낼 남은 턴 수 (그 사람의 다음 턴에 한 번 소모된다).
var hacked_turns: Dictionary = {}
var roll_penalty: Dictionary = {}
## 피라 대출(ACT_24): 플레이어 -> 남은 상환 턴 수 (내 턴의 첫 굴림 -3칸). loan_fresh: 빌린 그 턴이라 아직 갚지 않는다.
var loan_debt: Dictionary = {}
var loan_fresh: Dictionary = {}
## 회유책(ACT_25): 차례 시작에 [회유책 쓰기] 창을 띄운 플레이어 -> 1 (답하면 지운다).
var appease_offer: Dictionary = {}
## v1.1 방해령 허리케인 포스(LAW_09)를 제정한 사람: 카드 드로우에서 손패에 없는 방해령 종류가 더 잘 나온다.
var haunt_boost: Dictionary = {}
## 자동 법전(템포 1단계 중반 법전 보장)으로 열릴 법전 id를 미리 정해 둔 것 (빈 문자열 = 아직 안 정함). TurnManager._preview_auto_law.
var auto_law_preview: String = ""
## 특수 승리 판정 중인 차례 플레이어 (-1이면 차례 끝 판정이 아님). 내 차례 끝에만 달성되는 법전(방해령 허리케인 포스!!)이 본다.
var judge_turn_player: int = -1
var bounties: Dictionary = {}


func amnesia_active() -> bool:
	return amnesia_round == round_number
## UDO 스킵(ACT_15)으로 다음 내 턴을 쉬어야 하는 플레이어들 (강제 턴 패스).
var rest_next_turn: Dictionary = {}
var winner: int = -1
## 서바이벌 순위제: 승리 조건을 먼저 달성한 순서대로 쌓이는 플레이어 ID (0번째 = 1위). 졸업한 플레이어는 레이스에서 빠지고 턴을 건너뛴다.
var rankings: Array[int] = []
## 플레이어 ID -> 순위를 확정한 사유 (all_home / 특수 승리 교칙 ID / last_place)
var rank_reasons: Dictionary = {}
## 순위가 확정된 순간의 레이스 진행 (말을 철수하기 전): 플레이어 ID -> {"finished", "remaining", "progress"}. 결과 화면이 쓴다.
var rank_stats: Dictionary = {}
## Immutable, serializable board/law facts before ranking retires any pieces.
var diagnostic_before_graduation: Dictionary = {}
## 방어 카드의 되갚기(거울의 힘 공격자 사출·우노 리버스 선두 사출) 중인가: 이때의 사출은 처치·사출 법전 기록에 넣지 않는다.
## 방어는 처치를 막은 것이지 처치를 한 것이 아니다 (2026-10-30 제보: 방어하자마자 투기장의 지배자 달성).
var counter_retaliation: bool = false
## 이번 턴의 공격 기록 (방어 카드 대상). 턴이 시작될 때 비운다. 원소: {id, kind(capture/card/trap), victim, attacker, attacker_pawn,
## card_id, trap_id, trap_tile, trap_owner, trap_data, pawns: {말 ID: 피해 직전 상태}, stats: {kills, ejected, underdog}, effects: {}, offered, countered}
var attack_log: Array[Dictionary] = []
## 지금 진행 중인 공격의 출처 (begin_attack ~ end_attack 사이). 비어 있으면 공격으로 기록하지 않는다.
var attack_source: Dictionary = {}
var _attack_stack: Array[Dictionary] = []
var _attack_serial: int = 0
var _attack_next_id: int = 1
## ACT_14 알고리즘 밴: 플레이어 ID -> 남은 내 턴 수 (카드·필살기·주사위 리롤 금지).
var banned_turns: Dictionary = {}
## ACT_11 밑장빼기: 플레이어 ID -> 다음 굴림 결과로 쓸 칸 수.
var forced_roll: Dictionary = {}
## ACT_12 더 월드: 이번 턴이 끝나면 한 턴을 더 하는 플레이어들.
var extra_turns: Dictionary = {}
## 🏆 특수 승리 교칙 진행도: 플레이어 ID -> {kills, bakery, ejected, underdog, best_move, best_chain}.
## 누적 기록(kills·bakery·ejected·underdog)은 게임 시작부터 세고, 순간 기록(best_*)은 해당 교칙이 법전에 있는 동안만 센다.
var law_stats: Dictionary = {}
## 🏆 사도 포위망 경보 (1.01): 자기 차례 끝에 포위망을 처음 완성한 사람 -> 완성한 라운드. 다음 자기 차례가 끝날 때까지 유지해야 졸업한다 (SpecialVictory.update_siege).
var siege_armed: Dictionary = {}
## 이번 판정에서 포위망 졸업 자격을 얻은 사람 (판정이 끝나면 비운다).
var siege_ready: Dictionary = {}
## law_stat_gained에 실을 칸 (기록이 오르는 순간의 위치: 처치·사출된 자리, 빵집 칸). 쓰고 나면 -1로 돌린다.
var stat_tile: int = -1
## 히든 페이싱: 사람 자리(AI 대전의 내 자리, TurnManager.pacing_humans에서 받는다)와 사람별 턴 종료를 당한 횟수 (크림 보정). 화면에는 보이지 않는다.
var pacing_humans: Array[int] = []
var pacing_turn_ends: Dictionary = {}

## 이번 턴 시작 시점 스냅샷 (ACT_05 롤백 대상).
var turn_snapshot: TurnSnapshot = null
## 이번 턴에 말이 잡히거나 함정을 밟은 플레이어들 (ACT_05 발동 조건).
var hurt_players: Array[int] = []
## 초증강 강제 연대책임: 일심동체로 묶인 두 말 (말 ID -> 짝 말 ID, 양쪽 모두 적는다). 하나가 골인·탈락하면 짝도 같이, 그 뒤 풀린다.
var bonds: Dictionary = {}
## 턴 진행 방향 미러 (TurnManager가 소유·갱신한다): 1 정방향 / -1 역방향. next_player_after가 사용한다.
var turn_direction: int = 1
## ACT_03 우노 +4: 플레이어 ID -> 다음 자기 턴 시작에 받을 후퇴 페널티(음수 칸 수). 0이면 없음.
## ACT_05가 실행되었음을 TurnManager에 알리는 플래그.
var rollback_requested: bool = false
## CNT_01: 되감은 뒤 그 턴을 바로 끝낸다 (공격한 사람의 턴 종료).
var rollback_ends_turn: bool = false


## BoardGraph·RuleBookManager·기물·NPC는 Node라 씬 트리에 붙이지 않고 GameState가 수명을 관리한다.
## (PREDELETE 중에는 자기 메서드를 호출할 수 없으므로 멤버만 직접 정리한다.)
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for npc: NeutralNPC in npcs:
		if is_instance_valid(npc):
			npc.free()
	for pawn: PlayerPawn in pawns:
		if is_instance_valid(pawn):
			pawn.free()
	if is_instance_valid(rulebook):
		rulebook.free()
	if is_instance_valid(board):
		board.free()


func clear_npcs() -> void:
	for npc: NeutralNPC in npcs:
		if is_instance_valid(npc):
			npc.free()
	npcs.clear()


# ---------------------------------------------------------------------------
# 초기화
# ---------------------------------------------------------------------------

## loadouts: 플레이어 ID -> 말 4개의 시작 구성(테스트·시나리오용). 각 원소는 PawnKind 정수 또는 Vector2i(세트, 호기).
## 생략하면 모두 진화하지 않은 기본 말이다.
func setup(ids: Array[int], seed_value: int = 0, loadouts: Dictionary = {}) -> void:
	player_ids = ids.duplicate()
	match_rules = MatchRules.sanitize(match_rules)
	BoardCatalog.apply_for_match(match_rules.get("board", BoardCatalog.DEFAULT_ID))  # 고른 보드판의 모양(칸 수·특수 칸)을 이 판에 적용한다
	board.rebuild()  # 고른 보드의 칸 종류(편의점·자판기 등)가 그래프에 반영되도록 다시 만든다
	TempoUp.stage_rounds = MatchRules.stage_rounds(match_rules)  # 템포 업은 라운드 번호만 보는 순수 함수라 판마다 규칙의 라운드를 넣어 둔다
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	MountainSpirits.shuffle(self)  # 정령산: 정령 칸에 정령을 놓는다 (다른 보드는 아무것도 하지 않는다)
	BeastForest.setup(self)  # 수인 숲: 잔칫상 게이지와 광장 기록을 비운다 (rng를 쓰지 않는다)
	GhostSwamp.setup(self)  # 유령 늪: 1라운드 시작에 스피키가 호박밭 한 곳에 숨는다 (다른 보드는 아무것도 하지 않는다)
	for old_pawn: PlayerPawn in pawns:
		old_pawn.free()
	pawns.clear()
	clear_npcs()
	hands.clear()
	tools.clear()
	for player_id: int in player_ids:
		hands[player_id] = [] as Array[StringName]
		tools[player_id] = ToolRegistry.create(&"D6")
		var kinds: Array = loadouts.get(player_id, [])
		for slot: int in range(1, GameEnums.PAWNS_PER_PLAYER + 1):
			var pawn := PlayerPawn.new()
			pawn.entity_id = player_id * 10 + slot
			pawn.owner_id = player_id
			pawn.slot = slot
			if kinds.size() >= slot:
				var entry: Variant = kinds[slot - 1]
				if entry is Vector2i:
					pawn.evolve(entry.x, entry.y)
				else:
					pawn.evolve(int(entry), 0 if int(entry) == GameEnums.PawnKind.BASIC else 1)
			pawns.append(pawn)
	current_player = player_ids[0] if not player_ids.is_empty() else -1
	card_deck = allowed_cards(CardRegistry.default_deck())
	_shuffle(card_deck)
	# 랜덤 도구 스타트 (방 규칙, 1.4.0 M5): 덱을 섞은 뒤에 뽑아 규칙이 꺼져 있으면 난수 순서가 예전과 같다
	start_tools.clear()
	if bool(MatchRules.of(self).get("random_start_tool", false)):
		start_tools = MatchRules.random_start_tools(self)
		for player_id: Variant in start_tools:
			tools[int(player_id)] = ToolRegistry.create(StringName(start_tools[player_id]))


func _shuffle(items: Array) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = items[i]
		items[i] = items[j]
		items[j] = swap


# ---------------------------------------------------------------------------
# 조회
# ---------------------------------------------------------------------------

func get_pawn(pawn_id: int) -> PlayerPawn:
	for pawn: PlayerPawn in pawns:
		if pawn.entity_id == pawn_id:
			return pawn
	return null


## 기물을 한 번 잡은 NPC를 판에서 제거한다.
func remove_npc(npc: NeutralNPC) -> void:
	if npc == null or not npcs.has(npc):
		return
	npcs.erase(npc)
	npc_vanished.emit(npc.entity_id, npc.current_tile_idx)
	if is_instance_valid(npc):
		npc.free()


func get_npc(npc_id: int) -> NeutralNPC:
	for npc: NeutralNPC in npcs:
		if npc.entity_id == npc_id:
			return npc
	return null


## 플레이어가 소유한 해당 세트의 말 수 (세트 시너지 판정). 완주한 말도 세트에 포함한다.
func set_count(player_id: int, kind: GameEnums.PawnKind) -> int:
	var count: int = 0
	for pawn: PlayerPawn in pawns:
		if pawn.owner_id == player_id and pawn.kind == kind:
			count += 1
	return count


## 아직 진화하지 않은 플레이어의 기본 말들.
func basic_pawns_of(player_id: int) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for pawn: PlayerPawn in pawns:
		if pawn.owner_id == player_id and pawn.kind == GameEnums.PawnKind.BASIC:
			result.append(pawn)
	return result


## 기본 말 하나를 세트의 다음 호기로 영구 진화시킨다. 기본 말이 아니거나 세트가 이미 4호기까지 찼으면 false.
func evolve_pawn(pawn: PlayerPawn, kind: GameEnums.PawnKind) -> bool:
	if pawn == null or pawn.kind != GameEnums.PawnKind.BASIC or kind == GameEnums.PawnKind.BASIC:
		return false
	var next_unit: int = set_count(pawn.owner_id, kind) + 1
	if next_unit > GameEnums.PAWNS_PER_PLAYER:
		return false
	pawn.evolve(kind, next_unit)
	pawn_evolved.emit(pawn.entity_id, kind, next_unit)
	return true


## 이 플레이어가 이 세트에서 아직 받지 않은 호기 목록 (대부분 1~4, 아케이드는 1~5). 승진한 퀸(5호기)은 세지 않는다.
func free_units(player_id: int, kind: GameEnums.PawnKind) -> Array[int]:
	var taken: Array[int] = []
	for pawn: PlayerPawn in pawns:
		if pawn.owner_id == player_id and pawn.kind == kind:
			taken.append(pawn.unit_no)
	var result: Array[int] = []
	for unit: int in range(1, PawnCatalog.unit_count(kind) + 1):
		if not taken.has(unit):
			result.append(unit)
	return result


## 기본 말 하나를 지정한 세부 기물로 영구 교체해 지급한다 (candidates 중 첫 호기). 이미 받은 호기뿐이면 false.
func give_unit(pawn: PlayerPawn, kind: GameEnums.PawnKind, candidates: Array[int]) -> bool:
	if pawn == null or pawn.kind != GameEnums.PawnKind.BASIC or kind == GameEnums.PawnKind.BASIC:
		return false
	var free: Array[int] = free_units(pawn.owner_id, kind)
	for unit: int in candidates:
		if free.has(unit):
			pawn.evolve(kind, unit)
			pawn_evolved.emit(pawn.entity_id, kind, unit)
			return true
	return false


func pawns_of(player_id: int) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for pawn: PlayerPawn in pawns:
		if pawn.owner_id == player_id:
			result.append(pawn)
	return result


func get_active_pawns() -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for pawn: PlayerPawn in pawns:
		if not pawn.is_finished:
			result.append(pawn)
	return result


## 해당 타일의 '업은 말(대표 말)'들. 완주한 말·업혀 있는 말은 제외한다.
func leaders_at(tile: int) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for pawn: PlayerPawn in pawns:
		if pawn.current_tile_idx == tile and not pawn.is_finished and pawn.carrier == null:
			result.append(pawn)
	return result


## dice_value는 이번에 적용할 눈금이다 (0이면 눈금 제한 없이 고른다).
func selectable_pawns(player_id: int, dice_value: int = 0) -> Array[PlayerPawn]:
	var result: Array[PlayerPawn] = []
	for pawn: PlayerPawn in pawns_of(player_id):
		if can_pick(pawn, dice_value):
			result.append(pawn)
	return result


## 지금 눈금으로 이 말을 고를 수 있는가 (후퇴가 없어서 눈금과 상관없이 움직일 수 있는 말이면 누구나 가능).
func can_pick(pawn: PlayerPawn, _dice_value: int) -> bool:
	return pawn.is_selectable()


func pawn_progress_distance(pawn: PlayerPawn) -> int:
	var distance: int = board.distance_to_goal(pawn.current_tile_idx, pawn.has_left_start)
	if not pawn.can_finish(self):
		distance += BoardSpec.tile_count
	return distance


## 꼴찌(결승까지 가장 먼) 대표 말. excluding_owner의 말은 제외한다. 없으면 null.
func last_place_pawn(excluding_owner: int) -> PlayerPawn:
	var last: PlayerPawn = null
	var last_distance: int = -1
	for pawn: PlayerPawn in pawns:
		if pawn.is_finished or pawn.carrier != null or pawn.owner_id == excluding_owner:
			continue
		var distance: int = pawn_progress_distance(pawn)
		if distance > last_distance:
			last_distance = distance
			last = pawn
	return last


# ---------------------------------------------------------------------------
# 기물 상태 변경
# ---------------------------------------------------------------------------

## 곧 출발선으로 보낼 말(과 그 말에 업힌 말들)에 원인(함정 카드 ID)을 적어 둔다.
func note_ejection_cause(pawn: PlayerPawn, cause_card_id: StringName) -> void:
	if pawn == null:
		return
	for member: PlayerPawn in pawn.stack_members():
		ejection_causes[member.entity_id] = cause_card_id


## 말 하나의 사출 원인을 꺼내며 지운다 (없으면 빈 이름).
func take_ejection_cause(pawn_id: int) -> StringName:
	var cause: StringName = ejection_causes.get(pawn_id, &"")
	ejection_causes.erase(pawn_id)
	return cause


## UX-02: 방어 카드로 받아칠 수 없는 출처(중립 기물·도미노 연쇄·초증강)의 사출. 화면에 이유를 보이려고 원인만 잠깐 적는다 (판정은 send_to_start 그대로).
var unblockable_cause: StringName = &""


func send_unblockable(pawn: PlayerPawn, by_player: int, cause: StringName) -> void:
	var outer: StringName = unblockable_cause
	unblockable_cause = cause
	send_to_start(pawn, by_player)
	unblockable_cause = outer


## UX-02: 이 사출을 왜 막지 못했는지 (빈 이름이면 말할 것이 없다: 방어 카드가 없거나, 방어 팝업이 뜨는 공격).
func undefendable_reason(victim: int, by_player: int, had_mercury: bool) -> StringName:
	if by_player == victim or counter_retaliation:
		return &""
	if had_mercury:
		return &"mercury"  # 수은 보호막은 공격 카드 사출만 막는다 (잡기·함정·중립 기물은 그대로 맞는다)
	var holds_counter: bool = false
	for card_id: StringName in hands.get(victim, []):
		if CardRegistry.get_card(card_id) is CardCounter:
			holds_counter = true
			break
	if not holds_counter:
		return &""
	if is_banned(victim):
		return &"ban"
	if not attack_source.is_empty():
		return &""  # 공격 기록이 남는 피해: 방어 팝업이 뜬다
	if unblockable_cause != &"":
		return unblockable_cause
	return &"neutral" if by_player < 1 else &""


func send_to_start(pawn: PlayerPawn, by_player: int) -> void:
	if pawn==null:return
	if amnesia_active() and pawn.has_left_start and not pawn.is_finished:
		amnesia_blocked.emit(pawn.entity_id, pawn.current_tile_idx)  # 기억상실빔: 이번 라운드는 아무도 사출되지 않는다
		return
	if SuperStatus.blocks_capture_by(self, by_player, pawn):return  # 평화주의자는 아무도 잡을 수 없다
	if by_player!=pawn.owner_id and break_mercury(pawn):return  # 수은 가드: 공격 카드 사출만 1회 막는다
	if by_player!=pawn.owner_id and break_shield(pawn):return
	var members: Array[PlayerPawn] = pawn.stack_members()
	var undefended: StringName = undefendable_reason(pawn.owner_id, by_player, pawn.mercury and pawn.has_left_start)
	# 특수 승리 기록: 다크호스 판정은 사출 전에 선두를 정한다.
	var enemy_kill: bool = by_player >= 1 and by_player != pawn.owner_id
	var underdog: bool = enemy_kill and finished_count(by_player) == 0 and race_leader(by_player) == pawn.owner_id
	var entry: Dictionary = record_hit(pawn) if enemy_kill else {}
	var hit_tile: int = pawn.current_tile_idx if pawn.has_left_start else -1
	for member: PlayerPawn in members:
		# 보드 위에 나와 있던 말만 복수심을 얻는다 (이미 출발선에 있던 말은 해당 없음).
		var was_out: bool = member.has_left_start and not member.is_finished
		stat_tile = hit_tile
		member.reset_to_start()
		member.revenge_boost = member.revenge_boost or was_out
		member.comeback_run = member.comeback_run or was_out
		if member.sub_type() == GameEnums.PawnSubType.BADUK_WHITE and not member.shield:
			member.shield_broken_hit = true  # 방어막이 깨진 채로 잡혔다: 다음 증강 라운드에 재충전되지 않는다
		if was_out and not counter_retaliation:
			_note_entry_stat(entry, &"ejected",pawn.owner_id)
			# 통계 알림용 킬/데스 (교칙 기록과 달리 [이의 있음!]으로 지워지지 않는다). 데스는 어떤 이유로든 보드에서 출발선으로 날아간 횟수
			_note_entry_stat(entry, TALLY_DEATHS,pawn.owner_id)
			if enemy_kill and (entry.is_empty() or bool(entry.get("stats_committed",true))):
				law_stats[pawn.owner_id][LAST_HIT_ROUND] = round_number  # 봇의 연속 처치 자비(BotTemper)가 본다
			if enemy_kill:
				_note_entry_stat(entry, &"kills",by_player)
				_note_entry_stat(entry, TALLY_KILLS,by_player)
			if underdog:
				_note_entry_stat(entry, &"underdog",by_player)
	if enemy_kill:
		count_revenge(entry)
	stat_tile = -1
	if not hurt_players.has(pawn.owner_id):
		hurt_players.append(pawn.owner_id)
	if undefended != &"":
		hit_undefendable.emit(pawn.entity_id, undefended)
	for member: PlayerPawn in members:
		pawn_sent_to_start.emit(member.entity_id, by_player)
	# 강제 연대책임: 묶인 짝도 함께 탈락한다
	for member: PlayerPawn in members:
		var partner: PlayerPawn = _take_bond(member)
		if partner != null and partner.has_left_start and not partner.is_finished:
			bond_resolved.emit(&"eject", member.entity_id, partner.entity_id)
			send_to_start(partner.carrier if partner.carrier != null else partner, by_player)


func finish_stack(leader: PlayerPawn, via_bond: bool = false) -> void:
	var members: Array[PlayerPawn] = leader.stack_members()
	if not via_bond:
		# 천원돌파 (LAW_11, 1.4.0 M6 · 10.8 P2~P3): 업기로 한 덩어리가 된 내 말이 한 번에 몇 개 들어왔나 (연대책임으로 딸려 온 짝은 세지 않는다)
		var own: int = members.filter(func(member: PlayerPawn) -> bool: return member.owner_id == leader.owner_id and not member.is_finished).size()
		if own >= 2:
			max_stat(leader.owner_id, VictoryLaw.GIGA, own)
	for member: PlayerPawn in members:
		member.is_finished = true
		member.carrier = null
		member.current_tile_idx = GameEnums.GOAL_TILE
		pawn_finished.emit(member.entity_id)
		if member.kind == GameEnums.PawnKind.COLLECTIBLE:  # 수집품: 완주하면 버프 (화면이 [수집품 획득!]을 알린다)
			var chibi: bool = member.sub_type() == GameEnums.PawnSubType.COLLECT_CHIBI
			passive_triggered.emit(member.entity_id, &"collect_chibi" if chibi else &"collect_corotto")
			if chibi:
				# 치비구루미: 상한 +1(이미 완주로 셈) + 카드 1장. 말에서 날리는 연출(draw_card_from_pawn)은 쓰지 않는다:
				# 완주한 말은 이동 단계가 더 오지 않아 그 말 뒤에 줄 선 카드 비행이 안 떠나고 손패 자리 예약이 남아 판이 멈췄다 (ui_smoke)
				draw_card(member.owner_id)
	leader.carried.clear()
	# 강제 연대책임: 묶인 짝도 함께 골인한다
	for member: PlayerPawn in members:
		var partner: PlayerPawn = _take_bond(member)
		if partner != null and not partner.is_finished:
			bond_resolved.emit(&"finish", member.entity_id, partner.entity_id)
			finish_stack(partner.carrier if partner.carrier != null else partner, true)


## 두 말을 일심동체로 묶는다 (강제 연대책임).
func bind_pawns(a: PlayerPawn, b: PlayerPawn) -> void:
	bonds[a.entity_id] = b.entity_id
	bonds[b.entity_id] = a.entity_id
	pawns_bonded.emit(a.entity_id, b.entity_id)


## 이 말의 짝을 돌려주고 묶음을 푼다 (없으면 null).
func _take_bond(pawn: PlayerPawn) -> PlayerPawn:
	if not bonds.has(pawn.entity_id):
		return null
	var partner_id: int = int(bonds[pawn.entity_id])
	bonds.erase(pawn.entity_id)
	bonds.erase(partner_id)
	return get_pawn(partner_id)


## member를 leader에 업힌 상태로 합친다 (member가 업고 있던 말들도 함께).
func stack_pawns(leader: PlayerPawn, member: PlayerPawn) -> void:
	var absorbed: Array[PlayerPawn] = member.stack_members()
	for absorbed_pawn: PlayerPawn in absorbed:
		absorbed_pawn.carried.clear()
		absorbed_pawn.carrier = leader
		absorbed_pawn.current_tile_idx = leader.current_tile_idx
		absorbed_pawn.step_history.assign(leader.step_history)
		absorbed_pawn.has_left_start = leader.has_left_start
		leader.carried.append(absorbed_pawn)
	var ids: Array[int] = []
	for stacked: PlayerPawn in leader.stack_members():
		ids.append(stacked.entity_id)
	pawns_stacked.emit(leader.entity_id, ids)


## 대표 말과 업힌 말들의 위치 정보를 한꺼번에 동기화한다.
func sync_stack_position(leader: PlayerPawn) -> void:
	for member: PlayerPawn in leader.carried:
		member.current_tile_idx = leader.current_tile_idx
		member.step_history.assign(leader.step_history)
		member.has_left_start = leader.has_left_start
		member.retreated_run = leader.retreated_run


## 두 대표 말(업은 말 포함)의 위치를 교환한다.
func swap_stacks(a: PlayerPawn, b: PlayerPawn) -> void:
	var a_tile: int = a.current_tile_idx
	var a_history: Array[int] = a.step_history.duplicate()
	var a_started: bool = a.has_left_start
	a.current_tile_idx = b.current_tile_idx
	a.step_history.assign(b.step_history)
	a.has_left_start = b.has_left_start
	b.current_tile_idx = a_tile
	b.step_history.assign(a_history)
	b.has_left_start = a_started
	sync_stack_position(a)
	sync_stack_position(b)
	pawns_swapped.emit(a.entity_id, b.entity_id)


func teleport_stack(leader: PlayerPawn, tile: int) -> void:
	leader.place_at(tile)
	sync_stack_position(leader)
	pawn_teleported.emit(leader.entity_id, tile)


# ---------------------------------------------------------------------------
# NPC / 설치물 / 카드
# ---------------------------------------------------------------------------

func spawn_npc(tile: int, behavior: GameEnums.NpcBehavior, summoner_id: int, display_id: StringName) -> NeutralNPC:
	var npc := NeutralNPC.new()
	npc.entity_id = _next_npc_id
	_next_npc_id += 1
	npc.owner_id = summoner_id
	npc.place_at(tile)
	npc.behavior = behavior
	npc.display_id = display_id
	if display_id == NpcSweep.BEAM_ID:
		npc.rounds_left = NpcSweep.BEAM_ROUNDS
	elif display_id == NpcSweep.TRUCK_ID:
		npc.rounds_left = NpcSweep.TRUCK_ROUNDS
	npcs.append(npc)
	npc_spawned.emit(npc.entity_id, tile)
	return npc


func place_attachment(tile: int, attachment: TileAttachment) -> void:
	board.get_tile(tile).add_attachment(attachment)
	attachment_placed.emit(tile, attachment.attachment_id, attachment.owner_id)


## 이 사람의 손패 상한 (기본 7장 + 에심당 뽈사탕 + 완주한 치비구루미).
func hand_limit(player_id: int) -> int:
	if SharedHand.active(self):
		return SharedHand.POOL_LIMIT  # 전원 공용 손패 (SUPER_20): 공용 10장
	return GameEnums.MAX_HAND_SIZE + int(hand_bonus.get(player_id, 0)) + CollectibleBuffs.hand_bonus(self, player_id)


func give_card(player_id: int, card_id: StringName) -> bool:
	var hand: Array = hands[player_id]
	if hand.size() >= hand_limit(player_id) or not MatchRules.card_allowed(self, card_id):
		return false
	hand.append(card_id)
	card_drawn.emit(player_id, card_id)
	if CardRegistry.type_of(card_id).begins_with("TRAP"):
		note_trap_card(player_id)  # 모브 큐이: 함정 카드를 얻으면 필살기 충전 기회
	return true


func allowed_cards(pool: Array[StringName]) -> Array[StringName]:
	if (match_rules.get("card_bans", []) as Array).is_empty():
		return pool
	return pool.filter(func(id: StringName) -> bool: return MatchRules.card_allowed(self, id))


## 모브 큐이 (v1.1): 내가 함정 카드를 얻거나 설치할 때마다, 필살기를 이미 쓴 큐이마다 35% 확률로 필살기가 다시 찬다.
const KYUI_CHARGE_CHANCE: float = 0.35
func note_trap_card(player_id: int) -> void:
	for pawn: PlayerPawn in pawns_of(player_id):
		if pawn.sub_type() != GameEnums.PawnSubType.MOB_KYUI or not pawn.skill_used:
			continue
		if rng.randf() < KYUI_CHARGE_CHANCE:
			pawn.skill_used = false
			passive_triggered.emit(pawn.entity_id, &"kyui_charge")


## 방해령 허리케인 포스를 제정한 사람의 드로우: 손패에 없는 방해령 종류는 다른 카드보다 이만큼 더 잘 뽑힌다 (이미 가진 종류는 보통 확률).
const HAUNT_DRAW_WEIGHT: float = 6.0
## 법전을 제정하지 않았어도 방해령을 하나라도 손패에 쥐고 있으면, 없는 종류가 이만큼 더 잘 뽑힌다 (모으기 시작하면 이어서 모아지게).
const HAUNT_HELD_DRAW_WEIGHT: float = 3.0
## 방해령을 하나도 쥐고 있지 않은 사람도 첫 장은 이만큼 더 잘 뽑힌다 (처음 한 장을 얻기 쉽게).
const HAUNT_FIRST_DRAW_WEIGHT: float = 1.5


## 말 능력으로 카드 1장: 화면이 그 말에서 카드를 날리도록 힌트를 걸고 뽑는다.
func draw_card_from_pawn(player_id: int, pawn_id: int) -> StringName:
	draw_source_pawn = pawn_id
	var card_id: StringName = draw_card(player_id)
	draw_source_pawn = -1
	return card_id


func draw_card(player_id: int) -> StringName:
	if card_deck.is_empty():
		return &""
	var held: int = HauntCommand.held_kinds(self, player_id)
	var weight: float = HAUNT_DRAW_WEIGHT if haunt_boost.has(player_id) else (HAUNT_HELD_DRAW_WEIGHT if held in [1, 2] else (HAUNT_FIRST_DRAW_WEIGHT if held == 0 else 1.0))
	var card_id: StringName = _pick_boosted_card(player_id, weight) if weight > 1.0 else card_deck.pop_back()
	if not give_card(player_id, card_id):
		card_deck.push_front(card_id)
		return &""
	return card_id


## 가중치 드로우: 덱에서 손패에 없는 방해령(HAUNT_DRAW_WEIGHT배)과 나머지(1배) 중 하나를 고른다. 같은 시드·같은 행동이면 모든 화면이 같은 카드를 뽑는다.
## 덱을 한 번 훑으며 뽑힌 자리를 빼므로 덱 순서는 그대로 두고, 뽑을 카드가 없으면(방해령이 덱에 없으면) 맨 위 카드를 뽑는다.
func _pick_boosted_card(player_id: int, boost: float = HAUNT_DRAW_WEIGHT) -> StringName:
	var missing: Array[StringName] = HauntCommand.missing_kinds(self, player_id)
	var total: float = 0.0
	var weights: Array[float] = []
	for card_id: StringName in card_deck:
		var weight: float = boost if missing.has(card_id) else 1.0
		weights.append(weight)
		total += weight
	var roll: float = rng.randf() * total
	for index: int in weights.size():
		roll -= weights[index]
		if roll < 0.0:
			var picked: StringName = card_deck[index]
			card_deck.remove_at(index)
			return picked
	return card_deck.pop_back()


func has_card(player_id: int, card_id: StringName) -> bool:
	return (hands[player_id] as Array).has(card_id)


## 손패에서 카드 1장을 소모한다. 스냅샷 롤백으로도 복구되지 않는다.
func consume_card(player_id: int, card_id: StringName) -> bool:
	var hand: Array = hands[player_id]
	var index: int = hand.find(card_id)
	if index == -1:
		return false
	hand.remove_at(index)
	_note_instant(player_id, card_id)
	return true


## 낸 발동 카드를 변신!이 따라 할 수 있도록 적어 둔다 (방어·함정·소환·변신! 자신은 제외).
func _note_instant(player_id: int, card_id: StringName) -> void:
	if card_id == &"ACT_28" or not CardRegistry.DECK_COMPOSITION.has(card_id):
		return
	var card: BaseCard = CardRegistry.get_card(card_id)
	if card == null or card.category != GameEnums.CardCategory.INSTANT:
		return
	instant_log.append({"player": player_id, "card": card_id})
	if instant_log.size() > 8:
		instant_log.pop_front()


## 이 사람이 아닌 누군가가 마지막으로 낸 발동 카드 (없으면 &"").
func last_instant_by_others(player_id: int) -> StringName:
	for index: int in range(instant_log.size() - 1, -1, -1):
		if int(instant_log[index]["player"]) != player_id:
			return StringName(instant_log[index]["card"])
	return &""


func steal_random_card(player_id: int, source_rng: RandomNumberGenerator) -> StringName:
	var hand: Array = hands.get(player_id, [])
	if hand.is_empty():
		return &""
	var index: int = source_rng.randi_range(0, hand.size() - 1)
	var card_id: StringName = hand[index]
	hand.remove_at(index)
	card_stolen.emit(player_id, card_id)
	return card_id


## 손패에서 무작위 1장을 버린다 (ACT_02 회피). 손패가 비었으면 &"".
func discard_random_card(player_id: int, source_rng: RandomNumberGenerator) -> StringName:
	var hand: Array = hands.get(player_id, [])
	if hand.is_empty():
		return &""
	var index: int = source_rng.randi_range(0, hand.size() - 1)
	var card_id: StringName = hand[index]
	hand.remove_at(index)
	return card_id


func hand_has_category(player_id: int, category: GameEnums.CardCategory) -> bool:
	return first_card_of_category(player_id, category) != &""


## 손패에서 해당 분류의 첫 카드 ID (없으면 &"").
func first_card_of_category(player_id: int, category: GameEnums.CardCategory) -> StringName:
	for card_id: StringName in hands.get(player_id, []):
		var card: BaseCard = CardRegistry.get_card(card_id)
		if card != null and card.category == category:
			return card_id
	return &""


func any_hand_has_cards() -> bool:
	for player_id: int in player_ids:
		if not (hands[player_id] as Array).is_empty():
			return true
	return false


# ---------------------------------------------------------------------------
# 턴 진행 방향
# ---------------------------------------------------------------------------

## 이번 라운드의 굴림 이동 방향: 평소 +1, 초증강 역주행 라운드(SUPER_22) 동안 -1 (우노 리버스는 턴 순서만 뒤집는다).
## 출발선에서 나가는 말은 역주행 라운드에도 앞으로 간다 (MoveExecutor.plan_path).
func movement_direction() -> int:
	return -1 if SuperStatus.reverse_active(self) else 1


## 현재 진행 방향 기준으로 player_id 다음에 턴을 잡는 플레이어.
func next_player_after(player_id: int) -> int:
	var index: int = player_ids.find(player_id)
	if index == -1:
		return -1
	return player_ids[posmod(index + turn_direction, player_ids.size())]


## 가장 앞선(결승에 가장 가까운) 출발한 내 대표 말. 없으면 null.
func front_pawn_of(player_id: int) -> PlayerPawn:
	var best: PlayerPawn = null
	var best_distance: int = 1 << 30
	for pawn: PlayerPawn in pawns_of(player_id):
		if pawn.is_finished or pawn.carrier != null or not pawn.has_left_start or pawn.current_tile_idx == GameEnums.GOAL_TILE:
			continue
		var distance: int = pawn_progress_distance(pawn)
		if distance < best_distance:
			best_distance = distance
			best = pawn
	return best




## 대표 말 하나를 한 칸 뒤로 물린다 (포석 무적에 막힌 침입자). 이동 이력의 마지막 걸음을 취소한다.
func step_back_one(pawn: PlayerPawn) -> int:
	var from_tile: int = pawn.current_tile_idx
	var to_tile: int = board.step_back(pawn)
	sync_stack_position(pawn)
	pawn_pushed_back.emit(pawn.entity_id, from_tile, to_tile)
	return to_tile


# ---------------------------------------------------------------------------
# 서바이벌 순위제
# ---------------------------------------------------------------------------

func is_graduated(player_id: int) -> bool:
	return rankings.has(player_id)


## 다음 순위로 졸업시킨다: 남은 말은 보드에서 철수(완주 처리)하고 업기·구속을 푼다. 확정된 순위(1부터)를 돌려준다.
func graduate(player_id: int, reason: StringName) -> int:
	if rankings.has(player_id):
		return rankings.find(player_id) + 1
	if reason==VictoryChecker.ALL_HOME or VictoryLaw.is_victory_id(String(reason)):
		capture_diagnostic_board()
	rankings.append(player_id)
	rank_reasons[player_id] = reason
	# 졸업하면 말을 보드에서 철수시키므로(아래), 졸업 직전의 실제 보드 상태와 달성한 법전 수치를 함께 남긴다 (결과·스냅샷용).
	var record: Dictionary = VictoryChecker.progress_of(self, player_id)
	var pawn_records: Array = []
	for pawn: PlayerPawn in pawns_of(player_id):
		pawn_records.append({"slot": pawn.slot, "tile": pawn.current_tile_idx, "started": pawn.has_left_start, "finished": pawn.is_finished, "skill_used": pawn.skill_used})
	record["pawns"] = pawn_records
	for law: LawResource in rulebook.active_laws_queue:
		if law is VictoryLaw and law.law_id == String(reason):
			record["law"] = {"id": law.law_id, "name":law.law_name, "value": (law as VictoryLaw).progress(self, player_id), "goal": (law as VictoryLaw).goal()}
	rank_stats[player_id] = record
	# 레이스에서 빠진다: 내 설치물(호텔·함정)은 보드에서 치우고(내 턴이 다시 오지 않아 남은 턴이 줄지 않는다), 강제 연대책임 묶음도 푼다.
	for tile: TileNode in board.tiles:
		for attachment: TileAttachment in tile.attachments.duplicate():
			if attachment.owner_id == player_id:
				tile.remove_attachment(attachment)
	for pawn: PlayerPawn in pawns_of(player_id):
		_take_bond(pawn)
	for pawn: PlayerPawn in pawns_of(player_id):
		if pawn.carrier != null:
			pawn.carrier.carried.erase(pawn)
			pawn.carrier = null
		pawn.carried.clear()
		pawn.is_finished = true
		pawn.has_left_start = true
		pawn.is_imprisoned = false
		pawn.restrained_turns = 0
		pawn.blocked_this_turn = false
		pawn.revenge_boost = false
		pawn.current_tile_idx = GameEnums.GOAL_TILE
	return rankings.size()

func capture_diagnostic_board() -> void:
	var pieces: Dictionary={};var finished: Dictionary={};var laws: Array=[]
	for player: int in player_ids:
		pieces[player]=[];finished[player]=finished_count(player)
		for pawn: PlayerPawn in pawns_of(player):
			pieces[player].append({"slot":pawn.slot,"tile":pawn.current_tile_idx,"started":pawn.has_left_start,"finished":pawn.is_finished,"skill_used":pawn.skill_used})
	for law: LawResource in rulebook.active_laws_queue:
		var values: Dictionary={}
		if law is VictoryLaw:
			for player: int in player_ids:values[player]=(law as VictoryLaw).progress(self,player)
		laws.append({"id":law.law_id,"name":law.law_name,"values":values,"goal":(law as VictoryLaw).goal() if law is VictoryLaw else 0})
	diagnostic_before_graduation={"pawns":pieces,"finished":finished,"laws":laws,"round":round_number}


## 아직 레이스 중인 플레이어 (주어진 순서 그대로).
func active_players(order: Array[int]) -> Array[int]:
	var active: Array[int] = []
	for player_id: int in order:
		if not rankings.has(player_id):
			active.append(player_id)
	return active


# ---------------------------------------------------------------------------
# 🏆 특수 승리 기록
# ---------------------------------------------------------------------------

## 통계 알림용 누적 킬·데스 (law_stats에 같이 담겨 스냅샷·방어 되감기를 따른다).
const TALLY_KILLS: StringName = &"tally_kills"
const TALLY_DEATHS: StringName = &"tally_deaths"
## 이 사람의 말이 적에게 마지막으로 잡힌 라운드 (봇의 연속 처치 자비).
const LAST_HIT_ROUND: StringName = &"last_hit_round"


func stat(player_id: int, key: StringName) -> int:
	return int((law_stats.get(player_id, {}) as Dictionary).get(key, 0))


func add_stat(player_id: int, key: StringName, amount: int = 1) -> void:
	if not law_stats.has(player_id):
		law_stats[player_id] = {}
	law_stats[player_id][key] = stat(player_id, key) + amount
	if amount > 0 and not VictoryLaw.SESSION_KEYS.has(key) and _law_watches(key):
		law_stat_gained.emit(player_id, key, stat(player_id, key), stat_tile)


## 법전에 이 기록을 세는 특수 승리 교칙이 걸려 있는가.
func _law_watches(key: StringName) -> bool:
	if rulebook == null:
		return false
	for law: LawResource in rulebook.active_laws_queue:
		if law is VictoryLaw and (law as VictoryLaw).stat_key == key:
			return true
	return false


## 최고 기록을 갱신한다 (더 클 때만).
func max_stat(player_id: int, key: StringName, value: int) -> void:
	if value > stat(player_id, key):
		add_stat(player_id, key, value - stat(player_id, key))


func reset_stat(player_id: int, key: StringName) -> void:
	if law_stats.has(player_id):
		(law_stats[player_id] as Dictionary).erase(key)


func finished_count(player_id: int) -> int:
	var count: int = 0
	for pawn: PlayerPawn in pawns_of(player_id):
		if pawn.is_finished:
			count += 1
	return count


## 레이스 선두 플레이어 (excluding을 뺀, 아직 졸업하지 않은 사람 중 완주 수가 많고 → 남은 거리 합이 작은 사람). 없으면 -1.
func race_leader(excluding: int) -> int:
	var best: int = -1
	var best_finished: int = -1
	var best_remaining: int = 0
	for player_id: int in player_ids:
		if player_id == excluding or rankings.has(player_id):
			continue
		var finished: int = finished_count(player_id)
		var remaining: int = 0
		for pawn: PlayerPawn in pawns_of(player_id):
			if not pawn.is_finished:
				remaining += pawn_progress_distance(pawn)
		if finished > best_finished or (finished == best_finished and remaining < best_remaining):
			best = player_id
			best_finished = finished
			best_remaining = remaining
	return best


## 이 플레이어가 보드에 깔아 둔 설치물(호텔·함정) 수.
func owned_attachment_count(player_id: int, include_exempt: bool = true) -> int:
	var count: int = 0
	for tile: TileNode in board.tiles:
		for attachment: TileAttachment in tile.attachments:
			if attachment.owner_id == player_id and (include_exempt or not attachment.law_exempt):
				count += 1
	return count


## 특수 승리가 제정된 시점에 이미 깔려 있던 설치물은 그 승리의 개수에서 뺀다 (이미 채워진 채로 시작해 바로 달성되는 것을 막는다).
func exempt_existing_attachments() -> void:
	for tile: TileNode in board.tiles:
		for attachment: TileAttachment in tile.attachments:
			attachment.law_exempt = true


## 바둑 백돌 방어막(또는 [범용] 관심사도 지정 보호막)이 있으면 깨뜨리고 true (잡기·함정을 막았다).
## cause: 부른 쪽이 아는 피해 종류 (잡기 판정은 begin_attack 전에 방어막을 보므로 &"capture"를 넘긴다).
func break_shield(pawn: PlayerPawn, cause: StringName = &"") -> bool:
	if pawn != null and amnesia_active():
		amnesia_blocked.emit(pawn.entity_id, pawn.current_tile_idx)  # 기억상실빔: 잡기·함정 사출을 막는다 (닳지 않는다)
		note_block(pawn.owner_id)
		return true
	if pawn != null and SuperStatus.pawn_protected(self, pawn):
		guard_blocked.emit(pawn.entity_id, pawn.current_tile_idx)  # 평화주의자·사출 목걸이: 잡기·사출을 막는다 (닳지 않는다)
		return true
	if pawn != null and pawn.turn_guard:
		guard_blocked.emit(pawn.entity_id, pawn.current_tile_idx)  # 나이트 [기사의 맹세]: 이번 차례 동안은 막아도 사라지지 않는다
		return true
	if pawn != null and pawn.ward:
		pawn.ward = false
		pawn.ward_box = false
		shield_broken.emit(pawn.entity_id, pawn.current_tile_idx)
		note_block(pawn.owner_id)
		return true
	var source_kind: StringName = cause if cause != &"" else StringName(attack_source.get("kind", &""))
	# 젤리 곰 (1.4.0, C1): 짝수 라운드마다 잡기를 한 번 막는다 (말랑 쿠션)
	if pawn != null and pawn.sub_type() == GameEnums.PawnSubType.SNACK_JELLY_BEAR and source_kind == &"capture" \
			and round_number % 2 == 0 and pawn.jelly_guard_round != round_number:
		pawn.jelly_guard_round = round_number
		passive_triggered.emit(pawn.entity_id, &"jelly_cushion")
		note_block(pawn.owner_id)
		return true
	# 미니 도넛 (1.4.0, C3·C4): 설탕 코팅이 잡기·함정·스피키를 한 번 막는다 (공격 카드는 못 막는다). 깨지면 그 칸에 끈적 함정을 남긴다
	if pawn != null and pawn.sugar_coat and (source_kind == &"capture" or source_kind == &"trap" or source_kind == &""):
		pawn.sugar_coat = false
		passive_triggered.emit(pawn.entity_id, &"sugar_coat")
		SnackPawns.drop_syrup(self, pawn)
		note_block(pawn.owner_id)
		return true
	if pawn == null or not pawn.shield or pawn.sub_type() != GameEnums.PawnSubType.BADUK_WHITE:
		return false
	pawn.shield = false
	pawn.shield_broken_hit = false
	shield_broken.emit(pawn.entity_id, pawn.current_tile_idx)
	note_block(pawn.owner_id)
	return true


## 5중 나생문 (LAW_10, 1.4.0 M5 · 10.7 H1~H4): 1회성 방어(방어 카드·보호막·젤리 쿠션·설탕 코팅·백돌·수은)와 기억상실빔으로 막을 때마다 막은 사람에게 +1.
## 한 공격(같은 출처 serial)에서 여러 말을 막아도 1번만 센다. 상시 면역(기사의 맹세·평화주의자·사출 목걸이)은 부르지 않는다.
var _counted_blocks: Dictionary = {}


## 이 공격(serial)에서 이 사람의 막기를 이미 셌는가 (방어 카드가 보호막과 겹쳐 두 번 세지 않게). 세지 않았으면 센 것으로 적는다.
func stat_counted_block(player_id: int, serial: int) -> bool:
	var key: String = "%d:%d" % [player_id, serial]
	if _counted_blocks.has(key):
		return true
	_counted_blocks[key] = true
	return false


func note_block(player_id: int) -> void:
	if player_id < 1:
		return
	if not attack_source.is_empty():
		var key: String = "%d:%d" % [player_id, int(attack_source.get("serial", -1))]
		if _counted_blocks.has(key):
			return
		_counted_blocks[key] = true
	add_stat(player_id, VictoryLaw.BLOCKS)


## 수은 가드(ACT_26): 지금 피해가 공격 카드(출처 kind &"card")에서 왔고 이 말에 수은 보호막이 있으면 깨뜨리고 true.
## 잡기·함정 사출은 막지 않는다 (그건 긴급 엄폐·백돌 방어막).
func break_mercury(pawn: PlayerPawn) -> bool:
	if pawn == null or not pawn.mercury or StringName(attack_source.get("kind", &"")) != &"card":
		return false
	pawn.mercury = false
	mercury_blocked.emit(pawn.entity_id, pawn.current_tile_idx)
	note_block(pawn.owner_id)
	return true


## 증강 라운드: 방어막이 깨진 뒤 잡히지 않은 백돌은 방어막이 다시 차오른다.
func recharge_shields() -> void:
	for pawn: PlayerPawn in pawns:
		if pawn.sub_type() != GameEnums.PawnSubType.BADUK_WHITE or pawn.shield:
			continue
		if not pawn.shield_broken_hit:
			pawn.shield = true
			shield_recharged.emit(pawn.entity_id)
		pawn.shield_broken_hit = false


# ---------------------------------------------------------------------------
# 공격 기록 (방어 카드)
# ---------------------------------------------------------------------------

## 공격 출처를 연다: {"kind": &"capture"/&"card"/&"trap", "attacker": 플레이어, ...}. 같은 출처 안의 피해는 피해자별로 한 기록에 모인다.
func begin_attack(source: Dictionary) -> void:
	_attack_serial += 1
	_attack_stack.append(attack_source)
	attack_source = source.duplicate()
	attack_source["serial"] = _attack_serial


## 출처를 닫고 바깥 출처(카드가 일으킨 이동 속의 잡기 등)로 돌아간다.
func end_attack() -> void:
	attack_source = _attack_stack.pop_back() if not _attack_stack.is_empty() else {}


## 피해 직전에 부른다: 지금 출처 아래에서 pawn(과 업힌 말)의 상태를 피해자 기록에 담는다. 출처가 없거나 자기 공격이면 빈 값.
func record_hit(pawn: PlayerPawn) -> Dictionary:
	if attack_source.is_empty() or pawn == null or int(attack_source.get("attacker", -1)) == pawn.owner_id:
		return {}
	var entry: Dictionary = _entry_for(pawn.owner_id)
	var saved: Dictionary = entry["pawns"]
	for member: PlayerPawn in pawn.stack_members():
		if not saved.has(member.entity_id):
			saved[member.entity_id] = pawn_state(member)
	return entry


## 지금 출처 아래에서 피해자 플레이어의 말 이외의 피해(휴식·밴·기록 초기화)를 기록에 남긴다. 되돌릴 때 previous 값으로 복원한다.
func record_effect(victim: int, key: String, previous: Variant) -> Dictionary:
	if attack_source.is_empty() or int(attack_source.get("attacker", -1)) == victim:
		return {}
	var entry := _entry_for(victim)
	var effects: Dictionary = entry["effects"]
	if not effects.has(key):
		effects[key] = previous
	return entry


func _entry_for(victim: int) -> Dictionary:
	for entry: Dictionary in attack_log:
		if int(entry["serial"]) == int(attack_source["serial"]) and int(entry["victim"]) == victim:
			return entry
	var entry: Dictionary = attack_source.duplicate()
	entry["id"] = _attack_next_id
	_attack_next_id += 1
	entry["victim"] = victim
	entry["pawns"] = {}
	entry["stats"] = {}
	entry["effects"] = {}
	entry["offered"] = false
	entry["countered"] = false
	entry["stats_committed"] = true
	if not is_banned(victim):
		for counter: StringName in hands.get(victim,[]):
			if CardCounter.answers(self,counter,entry):entry["stats_committed"]=false;break
	attack_log.append(entry)
	return entry


func _note_entry_stat(entry: Dictionary, key: StringName, owner: int) -> void:
	if entry.is_empty() or bool(entry.get("stats_committed",true)):add_stat(owner,key)
	if entry.is_empty():
		return
	var stats: Dictionary = entry["stats"]
	stats[key] = int(stats.get(key, 0)) + 1

## 배로 갚아준다! (LAW_13, 1.5.0): 리벤지 부스터 출발 이동의 처치 사건을 센다. 한 출발에서 몇을 잡아도 +1이고, 방어 여부가 정해지지 않은 처치는 확정될 때 센다.
func count_revenge(entry: Dictionary) -> void:
	if not entry.has("revenge_event") or bool(entry["countered"]) or not bool(entry.get("stats_committed", true)):
		return
	var stats: Dictionary = entry["stats"]
	if int(stats.get(&"kills", 0)) <= 0:
		return
	for other: Dictionary in attack_log:
		if str(other.get("revenge_event", "")) == str(entry["revenge_event"]) and bool(other.get("revenge_counted", false)):
			return
	entry["revenge_counted"] = true
	stats[VictoryLaw.DOUBLE_BACK] = 1
	add_stat(int(entry.get("attacker", -1)), VictoryLaw.DOUBLE_BACK)


## 리벤지 부스터 출발 이동 하나의 번호 (같은 차례에 잡혔다 다시 나와도 다르다).
func revenge_event_id(pawn: PlayerPawn) -> String:
	return "%d:%d:%d" % [turn_serial, pawn.entity_id, _attack_serial]


## 이미 닫은 공격 출처를 같은 번호로 다시 연다 (단체 이동 카드의 정산: 같은 피해자 기록에 이어서 남는다).
func resume_attack(source: Dictionary) -> void:
	_attack_stack.append(attack_source)
	attack_source = source.duplicate()


## Confirm counters only after the victim declines/has no usable defence.
func commit_attack(entry: Dictionary) -> void:
	if entry.is_empty() or bool(entry["countered"]) or bool(entry.get("stats_committed",true)):return
	entry["stats_committed"]=true
	var victim:=int(entry["victim"]);var attacker:=int(entry.get("attacker",-1))
	for key: StringName in entry["stats"]:
		var owner:=victim if key in [&"ejected",TALLY_DEATHS] else attacker
		if owner>=1:add_stat(owner,key,int(entry["stats"][key]))
	if int(entry["stats"].get(&"kills",0))>0:
		law_stats[victim][LAST_HIT_ROUND]=round_number
	count_revenge(entry)
	for key: String in entry["effects"]:
		if key.begins_with("trpg:"):
			var pawn := get_pawn(int(key.trim_prefix("trpg:")))
			if pawn != null and pawn.trpg_level > int(entry["effects"][key]):
				passive_triggered.emit(pawn.entity_id, &"trpg_level")


## 아무 피해도 남지 않은 기록(발동하지 않은 함정 등)을 지운다.
func discard_empty_attacks() -> void:
	var kept: Array[Dictionary] = []
	for entry: Dictionary in attack_log:
		if not (entry["pawns"] as Dictionary).is_empty() or not (entry["effects"] as Dictionary).is_empty() or bool(entry.get("keep", false)):
			kept.append(entry)
	attack_log = kept


func get_attack(attack_id: int) -> Dictionary:
	for entry: Dictionary in attack_log:
		if int(entry["id"]) == attack_id:
			return entry
	return {}


## 말 하나의 위치·상태 (공격 직전 저장용).
func pawn_state(pawn: PlayerPawn) -> Dictionary:
	var carried_ids: Array[int] = []
	for carried_pawn: PlayerPawn in pawn.carried:
		carried_ids.append(carried_pawn.entity_id)
	return {"tile": pawn.current_tile_idx, "history": pawn.step_history.duplicate(), "started": pawn.has_left_start,
		"finished": pawn.is_finished, "revenge": pawn.revenge_boost, "comeback": pawn.comeback_run, "restrained": pawn.restrained_turns,
		"imprisoned": pawn.is_imprisoned, "shield": pawn.shield, "ward": pawn.ward, "ward_box": pawn.ward_box, "mercury": pawn.mercury, "turn_guard": pawn.turn_guard, "sugar_coat": pawn.sugar_coat, "jelly_guard_round": pawn.jelly_guard_round, "pudding_round": pawn.pudding_round, "embers": pawn.embers, "acorn": pawn.acorn, "move_penalty": pawn.move_penalty, "carrier": pawn.carrier.entity_id if pawn.carrier != null else -1, "carried": carried_ids}


## 방어으로 피해를 되돌린다: 저장한 말 상태·휴식·밴·기록을 복원하고, 공격으로 오른 특수 승리 기록을 되돌린다.
func undo_attack(entry: Dictionary) -> void:
	var saved: Dictionary = entry["pawns"]
	for pawn_id: Variant in saved.keys():
		var pawn: PlayerPawn = get_pawn(int(pawn_id))
		var data: Dictionary = saved[pawn_id]
		if pawn.carrier != null:
			pawn.carrier.carried.erase(pawn)
		pawn.carrier = null
		pawn.carried.clear()
		var from_tile: int = pawn.current_tile_idx
		pawn.current_tile_idx = int(data["tile"])
		pawn.step_history.assign(data["history"])
		pawn.has_left_start = bool(data["started"])
		pawn.is_finished = bool(data["finished"])
		pawn.revenge_boost = bool(data["revenge"])
		pawn.comeback_run = bool(data.get("comeback", false))
		pawn.restrained_turns = int(data["restrained"])
		pawn.is_imprisoned = bool(data["imprisoned"])
		pawn.shield = bool(data["shield"])
		pawn.ward = bool(data.get("ward", false))
		pawn.ward_box = bool(data.get("ward_box", false))
		pawn.mercury = bool(data.get("mercury", false))
		pawn.turn_guard = bool(data.get("turn_guard", false))
		pawn.sugar_coat = bool(data.get("sugar_coat", pawn.sugar_coat))
		pawn.jelly_guard_round = int(data.get("jelly_guard_round", pawn.jelly_guard_round))
		pawn.pudding_round = int(data.get("pudding_round", pawn.pudding_round))
		pawn.embers = int(data.get("embers", pawn.embers))
		pawn.acorn = bool(data.get("acorn", pawn.acorn))
		pawn.move_penalty = int(data.get("move_penalty", pawn.move_penalty))
		if from_tile != pawn.current_tile_idx:
			pawn_teleported.emit(pawn.entity_id, pawn.current_tile_idx)
	for pawn_id: Variant in saved.keys():
		var data: Dictionary = saved[pawn_id]
		var pawn: PlayerPawn = get_pawn(int(pawn_id))
		var carrier: PlayerPawn = get_pawn(int(data["carrier"]))
		if carrier != null and not carrier.carried.has(pawn):
			pawn.carrier = carrier
			carrier.carried.append(pawn)
	var victim: int = int(entry["victim"])
	var attacker: int = int(entry.get("attacker", -1))
	var stats: Dictionary = entry["stats"]
	if bool(entry.get("stats_committed",true)):
		add_stat(victim, &"ejected", -int(stats.get(&"ejected", 0)))
		add_stat(victim, TALLY_DEATHS, -int(stats.get(TALLY_DEATHS, 0)))
		if attacker >= 1:
			add_stat(attacker, &"kills", -int(stats.get(&"kills", 0)))
			add_stat(attacker, TALLY_KILLS, -int(stats.get(TALLY_KILLS, 0)))
			add_stat(attacker, &"underdog", -int(stats.get(&"underdog", 0)))
	var effects: Dictionary = entry["effects"]
	if effects.has("rest"):
		rest_next_turn[victim] = bool(effects["rest"])
	if effects.has("ban"):
		banned_turns[victim] = int(effects["ban"])
	if effects.has("hack"):
		hacked_turns[victim] = int(effects["hack"])
	if effects.has("roll_penalty"):  # 전기자석파 (1.4.0 M6): 다음 굴림 -2칸을 되돌린다
		if int(effects["roll_penalty"]) > 0:
			roll_penalty[victim] = int(effects["roll_penalty"])
		else:
			roll_penalty.erase(victim)
	if effects.has("reward"):  # 미믹 상자 (1.4.0 M6): 막았으면 설치자가 받은 카드를 덱 맨 밑으로 회수한다
		var attacker_id: int = int(entry.get("attacker", -1))
		var reward: StringName = StringName(effects["reward"])
		if attacker_id >= 1 and (hands.get(attacker_id, []) as Array).has(reward):
			(hands[attacker_id] as Array).erase(reward)
			card_deck.push_front(reward)
	if effects.has("burned"):  # 서버 롤백 (1.4.0): 덱 맨 밑으로 간 카드를 손패로 되돌린다
		var burned: StringName = StringName(effects["burned"])
		var at: int = card_deck.find(burned)
		if at != -1:
			card_deck.remove_at(at)
			(hands[victim] as Array).append(burned)
	for key: String in effects.keys():
		if key.begins_with("trpg:"):
			var leveler: PlayerPawn = get_pawn(int(key.trim_prefix("trpg:")))
			if leveler != null:
				leveler.trpg_level = int(effects[key])
		if key.begins_with("stat:"):
			law_stats[victim] = law_stats.get(victim, {})
			(law_stats[victim] as Dictionary)[StringName(key.trim_prefix("stat:"))] = int(effects[key])
	if effects.has("tool_trick"):  # 트릭 (1.5.0): 다음 차례의 도구 바꿔치기를 되돌린다
		if StringName(effects["tool_trick"]) == &"":
			tool_tricks.erase(victim)
		else:
			tool_tricks[victim] = StringName(effects["tool_trick"])
	stats.clear()
	entry["countered"] = true
	if bool(entry.get("revenge_counted", false)):  # 배로 갚아준다!: 막은 처치가 센 사건이면 빼고, 같은 출발에서 잡은 다른 말이 있으면 그것으로 다시 센다
		entry["revenge_counted"] = false
		add_stat(attacker, VictoryLaw.DOUBLE_BACK, -1)
		for other: Dictionary in attack_log:
			count_revenge(other)


func is_banned(player_id: int) -> bool:
	return int(banned_turns.get(player_id, 0)) > 0

