# File: res://core_engine/release_gate.gd
# Class: class_name ReleaseGate
# Role: 다음 버전용 내용 잠금. 데이터에 "공개 버전"(since)을 적어 두면 게임 버전(project.godot의 config/version)이 그보다 낮을 때는
#       보드 목록·증강 풀·도감에서 빠진다. 버전을 올리면 따로 손대지 않아도 열린다.
#       테스트는 preview를 켜서 잠긴 내용도 검사한다.
class_name ReleaseGate
extends RefCounted

## 잠긴 내용도 연다 (테스트 실행기·미리보기).
static var preview: bool = false

## 판정 도구별 공개 버전 (여기 없으면 이미 공개).
const TOOL_SINCE: Dictionary = {
	&"DICE_PIRATE": "1.3.0",
	&"DICE_SCRATCH": "1.3.0",
	&"DICE_CROC": "1.4.0", &"DICE_FUKUBIKI": "1.4.0", &"DICE_SODA": "1.4.0", &"DICE_KARAOKE": "1.4.0", &"DICE_PUNCH": "1.4.0",
	&"DICE_PENCIL": "1.5.0", &"DICE_CLAW": "1.5.0", &"DICE_FISHING": "1.5.0",
}


## 생떼 카드별 공개 버전 (덱 구성·카드 패키지·도감에서 그 버전 전에는 빠진다).
const CARD_SINCE: Dictionary = {
	&"ACT_28": "1.4.0", &"ACT_31": "1.4.0", &"ACT_32": "1.4.0", &"ACT_36": "1.4.0",
	&"CNT_16": "1.4.0", &"TRP_11": "1.4.0", &"TRP_12": "1.4.0", &"TRP_13": "1.4.0",
	&"ACT_09A": "1.4.0", &"ACT_09B": "1.4.0", &"ACT_09C": "1.4.0", &"ACT_09D": "1.4.0", &"ACT_09E": "1.4.0", &"ACT_09F": "1.4.0", &"ACT_09G": "1.4.0",
	&"SUM_05": "1.4.0",
	&"ACT_29": "1.5.0", &"ACT_30": "1.5.0", &"ACT_34": "1.5.0",  # OMR 밀려 쓰기 · 트릭 · 옥상으로 따라와! (HANDOFF-101 M4)
}
## 그 버전부터 덱·카드 패키지·도감에서 빠지는 카드. (1.4.0 HANDOFF-083: 일기토 데스매치 ACT_09는 다시 덱에 돌아와 종목별 일기토 7종과 공존한다.)
const CARD_UNTIL: Dictionary = {}

## 증강별 공개 버전 (드래프트 풀·도감). 기물 진화는 계열 단위로 PAWN_KIND_SINCE를 본다.
const AUGMENT_SINCE: Dictionary = {
	&"SUPER_20": "1.4.0", &"SUPER_21": "1.4.0",
	&"AUG_LAW_10": "1.4.0",  # 5중 나생문 (M5)
	&"AUG_LAW_11": "1.4.0",  # 천원돌파 (M6)
	&"AUG_INST_RELOAD": "1.4.0", &"AUG_INST_MOBILIZE": "1.4.0",  # 리로딩·총동원령 (M6)
	&"SUPER_22": "1.5.0", &"SUPER_23": "1.5.0",  # 역주행 라운드 · 보드 대환장 셔플 (HANDOFF-101 M4)
	&"AUG_LAW_12": "1.5.0", &"AUG_LAW_13": "1.5.0",  # 완벽한 균형 · 배로 갚아준다! (HANDOFF-101 M4)
}

## 기물 계열별 공개 버전 (그 계열의 진화 증강 전부).
const PAWN_KIND_SINCE: Dictionary = {
	GameEnums.PawnKind.SNACK: "1.4.0",
	GameEnums.PawnKind.TOY: "1.4.0",  # 미니 장난감 세트 (M5: 도미노 블록·탱탱볼·피젯 스피너·레고 브릭)
	GameEnums.PawnKind.STATIONERY: "1.5.0",  # 문방구 세트 (HANDOFF-101 M3: 지우개·딱지·말굽 자석·압정)
	GameEnums.PawnKind.CAMPING: "1.5.0",  # 수인 숲 캠핑 세트 (HANDOFF-101 M3: 캠프파이어·도토리 주머니·캠핑 텐트·사냥 부메랑)
}


## 지금 게임 버전 ("1.2.1+abc1234" 같은 빌드 꼬리표는 뗀다).
static func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0")).split("+")[0].split("-")[0]


## since 버전이 공개되었는가 (빈 문자열이면 늘 공개).
static func is_open(since: String) -> bool:
	if preview or since.strip_edges() == "":
		return true
	return compare(current_version(), since) >= 0


static func tool_open(tool_id: StringName) -> bool:
	return is_open(str(TOOL_SINCE.get(tool_id, "")))


static func card_open(card_id: StringName) -> bool:
	if CARD_UNTIL.has(card_id) and is_open(str(CARD_UNTIL[card_id])):
		return false  # 새 카드로 교체되어 물러났다
	return is_open(str(CARD_SINCE.get(card_id, "")))


## 증강이 공개되었는가 (판정 도구 교체는 TOOL_SINCE, 기물 진화는 PAWN_KIND_SINCE도 본다).
## 이 법전 교칙이 공개됐는가 (증강 이름표 AUG_<법전 id>를 같이 쓴다. 자동 법전·방 규칙 목록도 이걸 본다).
static func law_open(law_id: String) -> bool:
	return is_open(str(AUGMENT_SINCE.get(StringName("AUG_" + law_id), "")))


static func augment_open(definition: AugmentDef) -> bool:
	if not is_open(str(AUGMENT_SINCE.get(definition.augment_id, ""))):
		return false
	match definition.category:
		GameEnums.AugmentCategory.TOOL_SWAP:
			return tool_open(StringName(str(definition.payload)))
		GameEnums.AugmentCategory.PAWN_EVOLUTION:
			return is_open(str(PAWN_KIND_SINCE.get(int(definition.payload), "")))
	return true


## 점으로 나눈 버전 비교: a < b면 -1, 같으면 0, 크면 1.
static func compare(a: String, b: String) -> int:
	var left: PackedStringArray = a.split(".")
	var right: PackedStringArray = b.split(".")
	for index: int in maxi(left.size(), right.size()):
		var x: int = int(left[index]) if index < left.size() else 0
		var y: int = int(right[index]) if index < right.size() else 0
		if x != y:
			return -1 if x < y else 1
	return 0
