# File: res://core_engine/rules/laws/victory_law.gd
# Class: class_name VictoryLaw
# Role: 🏆 중앙 법전의 특수 승리 교칙 9종 (LAW_01~09). 판을 변조하지 않고, 조건을 먼저 달성한 사람이 다음 순위로 졸업한다 (SpecialVictory)
class_name VictoryLaw
extends LawResource

const KILLS: StringName = &"kills"
const BAKERY: StringName = &"bakery"
const ESTATE: StringName = &"estate"
const BEST_MOVE: StringName = &"best_move"
const SPREAD: StringName = &"spread"
const EJECTED: StringName = &"ejected"
const BEST_CHAIN: StringName = &"best_chain"
const UNDERDOG: StringName = &"underdog"
const HAUNT: StringName = &"haunt"
const BLOCKS: StringName = &"blocks"
## 천원돌파 (LAW_11): 업은 채 한 번에 동시 완주한 내 말 수의 최고 기록.
const GIGA: StringName = &"giga"
## 수인 마을 대잔치 (LAW_02의 수인 숲판, 1.5.0): 잔칫상 막타(4번째) 횟수.
const FEAST: StringName = &"feast"
## 완벽한 균형 (LAW_12, 1.5.0): 내 말 2개가 정확히 BALANCE_GAP칸 간격인 채 끝낸 내 차례 수.
const BALANCE: StringName = &"balance"
const BALANCE_GAP: int = 16
## 배로 갚아준다! (LAW_13, 1.5.0): 리벤지 부스터 출발 이동으로 적 말을 잡은 사건 수 (한 출발에 최대 +1).
const DOUBLE_BACK: StringName = &"double_back"
## 사도 포위망: 말 사이에 필요한 최소 간격.
const SPREAD_GAP: int = 4

## 교칙 ID -> [이름, 조건 문구({p1}=목표), 기본 목표, 기록 키, 단위]
const DEFS: Dictionary = {
	"LAW_01": ["기물 슬레이어", "적 말을 {p1}회 처치", 10, KILLS, "처치"],
	"LAW_02": ["봉인된 에르핀의 식권", "빵집에 {p1}회 방문", 6, BAKERY, "회"],
	"LAW_03": ["무한의 함정", "내 설치물 {p1}개를 보드에 동시 유지", 5, ESTATE, "개"],
	"LAW_04": ["JACK POT", "한 차례에 말 하나로 {p1}칸 이상 전진", 16, BEST_MOVE, "칸"],
	"LAW_05": ["보드연성진", "말 {p1}개가 트랙 위에서 서로 4칸 이상 간격", 3, SPREAD, "개"],
	"LAW_06": ["멈추지 말라고...", "내 말이 {p1}회 장외 사출당함", 12, EJECTED, "회"],
	"LAW_07": ["다이스 소울", "한 턴에 주사위 {p1}연속 굴림", 3, BEST_CHAIN, "연속"],
	"LAW_08": ["구축해 주겠어!", "완주 0개인 채로 선두의 말을 {p1}회 처치", 3, UNDERDOG, "처치"],
	"LAW_09": ["방해령 허리케인 포스!!", "방해령 {p1}종(베루·사리·메죵)을 모두 손패에 모은 채 내 차례 종료", 3, HAUNT, "종"],
	"LAW_10": ["5중 나생문", "공격·잡기·함정·스피키를 {p1}회 막아내기 (방어 카드·보호막·사출 면역)", 5, BLOCKS, "회"],  # 1.4.0 M5
	"LAW_11": ["천원돌파", "내 말 {p1}개 이상을 업은 채 한 번에 동시 완주", 3, GIGA, "말"],  # 1.4.0 M6
	"LAW_12": ["완벽한 균형", "내 말 2개가 정확히 16칸 간격인 채 내 차례를 {p1}회 종료", 2, BALANCE, "회"],  # 1.5.0 M4
	"LAW_13": ["배로 갚아준다!", "리벤지 부스터 출발 이동으로 적 말 처치 {p1}회 (한 번 출발에 최대 1회)", 2, DOUBLE_BACK, "회"],  # 1.5.0 M4
}
## 보드마다 같은 자리(같은 기록·같은 목표)를 바꿔 쓰는 판은 BoardCatalog.BOARDS의 law_variants에 있다 (규칙·저장·도장은 원래 교칙과 같다).
## 판 항목 키: name·condition(교칙 이름·조건 문구) / card_title{ko,en,ja}(선택 카드 제목) / win_reason·result_phrase(결과 문구)
##   (선택) icon(illustrations/ 아래 아이콘, 없으면 원래 교칙 그림) / stage(승리 도입 연출: LawVictoryPrelude의 STAGES 키, 없으면 원래 교칙 무대)
##   (선택) goal·stat_key(목표 수치·기록 키: 원래 교칙과 다를 때만) / card_condition(선택 카드의 조건 한 줄, {p1}=목표, 번역표에 행이 있어야 한다)
##   (선택) theme·paper·comic_title·geometry_key(승리 제목 무대: 넣으면 넷 다)


## 도감에서 다른 보드의 특수 승리를 잠깐 보여 줄 때만 쓴다: &"" = 지금 판의 보드 그대로, 아니면 그 보드(BoardCatalog id)의 판을 본다.
## 보여 준 뒤에는 반드시 &""로 되돌린다.
static var preview_board: StringName = &""


## 지금 보여 줄 보드 (미리보기 중이면 그 보드).
static func shown_board() -> StringName:
	return preview_board if preview_board != &"" else BoardSpec.board_id


## 지금 보여 줄 보드에서 이 교칙을 바꿔 쓰는 판 ({} = 원래 교칙). 보드별 연출·문구·아이콘은 모두 여기서 읽는다.
static func variant(id: String) -> Dictionary:
	return BoardCatalog.law_variant(shown_board(), id)


## 이 교칙을 어느 보드든 바꿔 쓰는가.
static func has_board_variant(id: String) -> bool:
	return BoardCatalog.has_law_variant(id)


static func name_of(id: String) -> String:
	var board_variant: Dictionary = variant(id)
	return str(board_variant["name"]) if not board_variant.is_empty() else str((DEFS[id] as Array)[0])


static func condition_template(id: String) -> String:
	var board_variant: Dictionary = variant(id)
	return str(board_variant["condition"]) if not board_variant.is_empty() else str((DEFS[id] as Array)[1])


## 법전에 있는 동안만 세는 순간 기록 (교칙이 제정되면 모두 0부터 다시 센다). 누적 기록(처치·빵집·사출·꼴찌 처치)도 제정 시점에 0부터 다시 센다 (SpecialVictory.on_law_enacted).
const SESSION_KEYS: Array[StringName] = [BEST_MOVE, BEST_CHAIN]
## ACT_06 이의 있음으로 0으로 되돌릴 수 있는 기록 (지금 보드 상태로 정해지는 설치물·포위망은 제외).
const RESETTABLE_KEYS: Array[StringName] = [KILLS, BAKERY, BEST_MOVE, EJECTED, BEST_CHAIN, UNDERDOG, BLOCKS, FEAST, BALANCE, DOUBLE_BACK]

var stat_key: StringName = &""
## 보드별 판이 정한 목표 (0이면 표의 목표).
var variant_goal: int = 0


func _init(id: String = "LAW_01") -> void:
	law_id = id
	var row: Array = DEFS[id]
	law_name = name_of(id)
	var board_variant: Dictionary = variant(id)
	stat_key = StringName(str(board_variant.get("stat_key", row[3])))
	variant_goal = int(board_variant.get("goal", 0))
	description = condition_text()
	trigger_timing = ""  # 판을 변조하지 않는다


static func is_victory_id(id: String) -> bool:
	return DEFS.has(id)


## 목표 수치 (augments_table.csv AUG_LAW_0N param_1, 보드별 판이 따로 정했으면 그 값).
func goal() -> int:
	if variant_goal > 0:
		return variant_goal
	return maxi(GameData.param("augments", "AUG_%s" % law_id, 1, int(DEFS[law_id][2])), 1)


func condition_text() -> String:
	return condition_template(law_id).replace("{p1}", str(goal()))


func unit() -> String:
	return str(DEFS[law_id][4])


func resettable() -> bool:
	return RESETTABLE_KEYS.has(stat_key)


## 지금 진행도 (0~goal로 자르지 않는다).
func progress(state: GameState, player_id: int) -> int:
	match stat_key:
		ESTATE:
			return state.owned_attachment_count(player_id, false)  # 제정 전부터 깔려 있던 설치물은 세지 않는다
		SPREAD:
			return spread_count(state, player_id)
		HAUNT:
			return HauntCommand.held_kinds(state, player_id)  # 지금 손패에 있는 방해령 종류 수 (실시간)
	return state.stat(player_id, stat_key)


## 달성 여부.
func achieved(state: GameState, player_id: int) -> bool:
	return progress(state, player_id) >= goal()


## 위험 표시: 목표까지 한 걸음(목표의 80% 이상 또는 1 남음).
func is_danger(state: GameState, player_id: int) -> bool:
	var value: int = progress(state, player_id)
	return value < goal() and (value >= goal() - 1 or value * 5 >= goal() * 4)


## 사도 포위망: 트랙 위(출발선·결승 제외)에 따로 서 있는 내 말 중 서로 SPREAD_GAP칸 이상 떨어진 말의 최대 수 (앞에서부터 욕심껏 센다).
static func spread_count(state: GameState, player_id: int) -> int:
	return spread_pawn_ids(state, player_id).size()


## 완벽한 균형: 트랙 위(대기·완주 제외)에서 정확히 BALANCE_GAP칸 떨어진 내 말 한 쌍 [뒤 말 id, 앞 말 id] (없으면 빈 배열). 업힌 말은 업은 말 하나로 본다.
static func balance_pair(state: GameState, player_id: int) -> Array[int]:
	var by_tile: Dictionary = {}
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.is_finished or not pawn.has_left_start or pawn.carrier != null or pawn.current_tile_idx == GameEnums.GOAL_TILE:
			continue
		if not by_tile.has(pawn.current_tile_idx):
			by_tile[pawn.current_tile_idx] = pawn.entity_id
	var tiles: Array = by_tile.keys()
	tiles.sort()
	for tile: int in tiles:
		if by_tile.has(tile + BALANCE_GAP):
			return [int(by_tile[tile]), int(by_tile[tile + BALANCE_GAP])] as Array[int]
	return [] as Array[int]


## 사도 포위망에 지금 세어지는 내 말들 (화면에서 그 말에 표시를 붙인다).
static func spread_pawn_ids(state: GameState, player_id: int) -> Array[int]:
	var placed: Array[PlayerPawn] = []
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.is_finished or not pawn.has_left_start or pawn.current_tile_idx == GameEnums.GOAL_TILE:
			continue
		if pawn.carrier != null or not pawn.carried.is_empty():
			continue  # 업힌 말은 한 칸에 겹쳐 있으니 포위망이 아니다
		placed.append(pawn)
	placed.sort_custom(func(a: PlayerPawn, b: PlayerPawn) -> bool: return a.current_tile_idx < b.current_tile_idx)
	var ids: Array[int] = []
	var last: int = -SPREAD_GAP
	for pawn: PlayerPawn in placed:
		if pawn.current_tile_idx - last >= SPREAD_GAP:
			ids.append(pawn.entity_id)
			last = pawn.current_tile_idx
	return ids
