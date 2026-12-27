# File: res://core_engine/achievement_catalog.gd
# Class: class_name AchievementCatalog
# Role: 스팀식 도전과제 정의표: 1.4.0 30종 (HANDOFF-073) + 1.5.0 10종 (HANDOFF-101 M5, 그 버전이 열려야 보이고 달성된다). 칭호·보상 없는 순수 수집.
#       ID 순서가 곧 기록 코드의 비트 순서다 (ACH_01이 0번 비트). 순서를 바꾸거나 중간에 끼우지 말 것.
#       누적 카운터(사출·방어·풀 파워)와 보드 완주 기록은 PlayerSave가 저장하고, 진행 바는 여기 목표치를 쓴다.
class_name AchievementCatalog
extends RefCounted

const SINCE: String = "1.4.0"

const INTRO: StringName = &"intro"
const CONQUER: StringName = &"conquer"
const LAW: StringName = &"law"
const SCENE: StringName = &"scene"
const GRIND: StringName = &"grind"
const HIDDEN: StringName = &"hidden"

## 오버레이의 카테고리 필터 6종 (전체 · 입문 · 정복 · 법전 · 명장면 · 누적·히든).
const FILTERS: Array[StringName] = [&"all", INTRO, CONQUER, LAW, SCENE, GRIND]
const FILTER_NAMES: Dictionary = {&"all": "전체", INTRO: "입문", CONQUER: "정복", LAW: "법전", SCENE: "명장면", GRIND: "누적·히든"}

## 누적 카운터 키와 목표치 (기록 코드에는 목표치에서 멈춘 값이 들어간다).
const KILLS: String = "kills"
const DEFENSES: String = "defenses"
const FULL_POWER: String = "full_power"
const V150_SKILLS: String = "v150_skills"
const COUNTER_GOALS: Dictionary = {KILLS: 30, DEFENSES: 20, FULL_POWER: 10, V150_SKILLS: 5}

## 엘리아스 일주(ACH_06)의 보드 수 (BoardCatalog.BOARDS 앞에서부터 = 에르핀·모나티엄·벨라티엔·정령산·유령 늪, 기록 코드 5비트).
const TOUR_COUNT: int = 5

## 정의: id, 분류, 이름, 조건, 히든, 소급 가능, 진행 바(카운터 키 또는 "boards").
const DEFS: Array[Dictionary] = [
	{"id": &"ACH_01", "cat": INTRO, "name": "첫 승리", "desc": "아무 모드에서나 1위로 경기 승리", "retro": true},
	{"id": &"ACH_02", "cat": INTRO, "name": "첫 사출!", "desc": "적 말을 처음으로 출발선으로 사출시키기"},
	{"id": &"ACH_03", "cat": INTRO, "name": "같이 가자!", "desc": "내 말 2개 이상을 처음으로 업기"},
	{"id": &"ACH_04", "cat": INTRO, "name": "철벽 방어", "desc": "방어 카드로 공격·잡기·함정 1회 막기"},
	{"id": &"ACH_05", "cat": INTRO, "name": "결투의 승자", "desc": "일기토 데스매치에서 1회 승리"},
	{"id": &"ACH_06", "cat": INTRO, "name": "엘리아스 일주", "desc": "보드판 5종을 모두 결과 화면까지 1판 이상 플레이", "progress": "boards"},
	{"id": &"ACH_07", "cat": CONQUER, "name": "오리지널 맛 좀 봐라", "desc": "놀이터 Lv.3 오리지널 1위 정복", "retro": true},
	{"id": &"ACH_08", "cat": CONQUER, "name": "핵불닭 완식", "desc": "놀이터 Lv.5 핵불닭 1위 정복", "retro": true},
	{"id": &"ACH_09", "cat": CONQUER, "name": "용암 정복자", "desc": "놀이터 Lv.6 용암 1위 정복", "retro": true},
	{"id": &"ACH_10", "cat": CONQUER, "name": "정석 레이서", "desc": "특수 승리 없이 내 말 4개 완주로 1위"},
	{"id": &"ACH_11", "cat": LAW, "name": "법전 개척자", "desc": "아무 특수 승리 법전이나 1회 달성", "retro": true},
	{"id": &"ACH_12", "cat": LAW, "name": "호박밭의 주인", "desc": "유령 늪 전용 법전 「잭 오 랜턴」 달성"},
	{"id": &"ACH_13", "cat": LAW, "name": "절대 방어막", "desc": "공용 법전 「5중 나생문」 달성", "retro": true},
	{"id": &"ACH_14", "cat": LAW, "name": "천원돌파!", "desc": "공용 법전 「천원돌파」 달성", "retro": true},
	{"id": &"ACH_15", "cat": LAW, "name": "연성진 완성", "desc": "공용 법전 「보드연성진」 달성", "retro": true},
	{"id": &"ACH_16", "cat": LAW, "name": "엘리아스 법전왕", "desc": "특수 승리 법전 %d종 전체 수집", "retro": true, "progress": "laws"},
	{"id": &"ACH_17", "cat": SCENE, "name": "기계 파괴자", "desc": "펀치 머신 950점+ (기계 과부하) 달성"},
	{"id": &"ACH_18", "cat": SCENE, "name": "인간 스톱워치", "desc": "5초의 심판에서 오차 0.05초 이내 기록"},
	{"id": &"ACH_19", "cat": SCENE, "name": "도박사의 심장", "desc": "악어 룰렛 4회 성공 또는 탄산캔 4회 성공"},
	{"id": &"ACH_20", "cat": SCENE, "name": "모두 계획대로", "desc": "「계획대로」를 발동해 카드 3장 받기"},
	{"id": &"ACH_21", "cat": SCENE, "name": "상자 열었더니…", "desc": "내가 설치한 미믹 상자로 적 말 사출시키기"},
	{"id": &"ACH_22", "cat": SCENE, "name": "완벽한 균형", "desc": "초증강 「핑거 스냅」 발동하기"},
	{"id": &"ACH_23", "cat": SCENE, "name": "풀 파워 마스터", "desc": "풀 파워 85%+ 보너스를 누적 10회 적중", "progress": FULL_POWER},
	{"id": &"ACH_24", "cat": SCENE, "name": "기적의 대역전", "desc": "완주한 말 0개에서 특수 승리로 1위 졸업"},
	{"id": &"ACH_25", "cat": GRIND, "name": "백전노장", "desc": "적 말을 누적 30회 사출시키기", "progress": KILLS},
	{"id": &"ACH_26", "cat": GRIND, "name": "수호 교주", "desc": "방어 카드·보호막으로 누적 20회 방어", "progress": DEFENSES},
	{"id": &"ACH_27", "cat": GRIND, "name": "무쌍 난무", "desc": "한 판 안에 적 말을 3회 이상 사출시키기"},
	{"id": &"ACH_28", "cat": HIDDEN, "name": "호박밭 희생양", "desc": "유령 늪 숨겨진 스피키에게 사출당하기", "hidden": true},
	{"id": &"ACH_29", "cat": HIDDEN, "name": "이세계 전생 체험", "desc": "상대의 이세계 트럭에 치여 전생 특전 카드 받기", "hidden": true},
	{"id": &"ACH_30", "cat": HIDDEN, "name": "오늘 운세 대흉", "desc": "한 판 안에 0칸 + 턴 종료 굴림 3회 당하기", "hidden": true},
	{"id": &"ACH_31", "cat": INTRO, "name": "수인 숲 첫 걸음", "desc": "「수인 숲」 보드판에서 1위로 승리", "since": "1.5.0"},
	{"id": &"ACH_32", "cat": LAW, "name": "잔칫상 막타 장인", "desc": "수인 숲 전용 법전 「수인 마을 대잔치」 달성", "since": "1.5.0"},
	{"id": &"ACH_33", "cat": LAW, "name": "완벽한 균형", "desc": "공용 법전 「완벽한 균형」 달성", "retro": true, "since": "1.5.0"},
	{"id": &"ACH_34", "cat": LAW, "name": "배로 갚아준다!", "desc": "공용 법전 「배로 갚아준다!」 달성", "retro": true, "since": "1.5.0"},
	{"id": &"ACH_35", "cat": SCENE, "name": "찍기 신공", "desc": "육각 연필로 주관식 적중 (10칸+한번더)", "since": "1.5.0"},
	{"id": &"ACH_36", "cat": SCENE, "name": "전설의 월척", "desc": "강태공 낚싯대로 황금 대어 (12칸+한번더) 낚기", "since": "1.5.0"},
	{"id": &"ACH_37", "cat": SCENE, "name": "인형뽑기 고수", "desc": "인형뽑기 크레인에서 대형 황금 인형 (12칸) 뽑기", "since": "1.5.0"},
	{"id": &"ACH_38", "cat": GRIND, "name": "수인 마을 인싸", "desc": "수인 마을 광장에서 티그·베니·루포·디아나 모두 만나기", "progress": "plaza", "since": "1.5.0"},
	{"id": &"ACH_39", "cat": GRIND, "name": "문방구와 캠핑", "desc": "문방구·캠핑 기물의 필살기를 누적 5회 발동", "progress": V150_SKILLS, "since": "1.5.0"},
	{"id": &"ACH_40", "cat": HIDDEN, "name": "역주행 무법자", "desc": "역주행 라운드에 뒤로 달리며 적 말 처치", "hidden": true, "since": "1.5.0"},
]

const HIDDEN_NAME: String = "???"
const HIDDEN_DESC: String = "숨겨진 도전과제 — 특별한 순간을 발견해 보세요!"


## 엘리아스 일주 보드 id (비트 순서). 보드 id는 BoardCatalog 데이터에서 읽는다.
static func tour_boards() -> Array[StringName]:
	var result: Array[StringName] = []
	for board: Dictionary in BoardCatalog.BOARDS:
		if result.size() < TOUR_COUNT:
			result.append(board["id"])
	return result


static func is_open() -> bool:
	return ReleaseGate.is_open(SINCE)


## 지금 버전에 열린 정의만 (비트 순서 유지).
static func open_defs() -> Array[Dictionary]:
	return DEFS.filter(func(def: Dictionary) -> bool: return ReleaseGate.is_open(str(def.get("since", SINCE))))


static func is_open_id(id: Variant) -> bool:
	var def: Dictionary = def_of(id)
	return not def.is_empty() and ReleaseGate.is_open(str(def.get("since", SINCE)))


static func count() -> int:
	return open_defs().size()


static func ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for def: Dictionary in open_defs():
		result.append(def["id"])
	return result


## 정의표에 있는 id인가 (아직 안 열린 것도 기록으로는 받아 둔다).
static func has(id: Variant) -> bool:
	return index_of(id) != -1


## 비트 순서 (없으면 -1).
static func index_of(id: Variant) -> int:
	var wanted: StringName = StringName(str(id))
	for index: int in DEFS.size():
		if DEFS[index]["id"] == wanted:
			return index
	return -1


static func def_of(id: Variant) -> Dictionary:
	var index: int = index_of(id)
	return DEFS[index] if index != -1 else {}


## 필터에 들어가는가 ("누적·히든" 필터는 누적과 히든을 함께 보여 준다).
static func in_filter(id: Variant, filter: StringName) -> bool:
	var cat: StringName = def_of(id).get("cat", &"")
	if filter == &"all":
		return cat != &""
	if filter == GRIND:
		return cat == GRIND or cat == HIDDEN
	return cat == filter


static func filter_count(filter: StringName) -> int:
	var total: int = 0
	for def: Dictionary in open_defs():
		if in_filter(def["id"], filter):
			total += 1
	return total


## 이 필터에서 이미 달성한 수.
static func filter_unlocked(filter: StringName) -> int:
	return open_defs().filter(func(def: Dictionary) -> bool: return in_filter(def["id"], filter) and PlayerSave.has_achievement(def["id"])).size()


static func is_hidden(id: Variant) -> bool:
	return bool(def_of(id).get("hidden", false))


static func is_retro(id: Variant) -> bool:
	return bool(def_of(id).get("retro", false))


## 화면에 보일 이름·조건 (히든은 달성 전 ???). 번역은 L10n이 맡는다.
static func display_name(id: Variant, unlocked: bool) -> String:
	if is_hidden(id) and not unlocked:
		return HIDDEN_NAME
	return L10n.t(str(def_of(id).get("name", "")))


static func display_desc(id: Variant, unlocked: bool) -> String:
	if is_hidden(id) and not unlocked:
		return L10n.t(HIDDEN_DESC)
	var desc: String = str(def_of(id).get("desc", ""))
	if str(def_of(id).get("progress", "")) == "laws":
		return L10n.tf(desc, [LawRegistry.open_ids().size()])  # 법전 수는 버전마다 다르다 (1.4: 11종 · 1.5: 13종)
	return L10n.t(desc)


## 진행 바: {"value": 현재, "goal": 목표} (진행 바가 없는 업적은 빈 사전).
static func progress_of(id: Variant) -> Dictionary:
	var key: String = str(def_of(id).get("progress", ""))
	match key:
		"":
			return {}
		"boards":
			return {"value": PlayerSave.toured_boards().size(), "goal": TOUR_COUNT}
		"laws":
			return {"value": PlayerSave.law_count(), "goal": LawRegistry.open_ids().size()}
		"plaza":
			return {"value": PlayerSave.plaza_hosts().size(), "goal": BeastForest.HOSTS.size()}
	return {"value": PlayerSave.achievement_counter(key), "goal": int(COUNTER_GOALS.get(key, 0))}
