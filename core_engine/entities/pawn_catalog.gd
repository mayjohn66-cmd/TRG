# File: res://core_engine/entities/pawn_catalog.gd
# Class: class_name PawnCatalog
# Role: 기물 세트(윷/체스/장기/모노폴리/바둑/쇼기/아케이드)의 이름·약어·호기 명칭·능력·필살기 데이터. 뷰와 로그가 같은 표기를 쓰도록 한곳에 모은다
class_name PawnCatalog
extends RefCounted

const SET_NAMES: Dictionary = {
	GameEnums.PawnKind.BASIC: "기본",
	GameEnums.PawnKind.YUT: "윷",
	GameEnums.PawnKind.CHESS: "체스",
	GameEnums.PawnKind.JANGGI: "장기",
	GameEnums.PawnKind.MONOPOLY: "모노폴리",
	GameEnums.PawnKind.GO: "바둑",
	GameEnums.PawnKind.SHOGI: "쇼기",
	GameEnums.PawnKind.ARCADE: "아케이드",
	GameEnums.PawnKind.TRPG: "TRPG",
	GameEnums.PawnKind.COLLECTIBLE: "수집품",
	GameEnums.PawnKind.SNACK: "간식",
	GameEnums.PawnKind.TOY: "미니 장난감",
	GameEnums.PawnKind.STATIONERY: "문방구",
	GameEnums.PawnKind.CAMPING: "캠핑",
}
const EVOLVABLE_SETS: Array[GameEnums.PawnKind] = [
	GameEnums.PawnKind.YUT,
	GameEnums.PawnKind.CHESS,
	GameEnums.PawnKind.JANGGI,
	GameEnums.PawnKind.MONOPOLY,
	GameEnums.PawnKind.GO,
	GameEnums.PawnKind.SHOGI,
	GameEnums.PawnKind.ARCADE,
	GameEnums.PawnKind.TRPG,
	GameEnums.PawnKind.COLLECTIBLE,
	GameEnums.PawnKind.SNACK,  # 1.4.0 (ReleaseGate.PAWN_KIND_SINCE)
	GameEnums.PawnKind.TOY,  # 1.4.0 M5
	GameEnums.PawnKind.STATIONERY,  # 1.5.0 M3
	GameEnums.PawnKind.CAMPING,  # 1.5.0 M3
]
const SubType := GameEnums.PawnSubType
## 세트별 1~4호기(체스는 5번째 = 승진한 퀸)의 세부 기물.
const SUB_TYPES: Dictionary = {
	GameEnums.PawnKind.YUT: [SubType.YUT_MAL, SubType.YUT_MAL, SubType.YUT_MAL, SubType.YUT_MAL],
	GameEnums.PawnKind.CHESS: [SubType.CHESS_PAWN, SubType.CHESS_KNIGHT, SubType.CHESS_BISHOP, SubType.CHESS_ROOK, SubType.CHESS_QUEEN],
	GameEnums.PawnKind.JANGGI: [SubType.JANGGI_PO, SubType.JANGGI_CHA, SubType.JANGGI_MA, SubType.JANGGI_SANG],
	GameEnums.PawnKind.MONOPOLY: [SubType.MONO_CAR, SubType.MONO_PLANE, SubType.MONO_SHIP, SubType.MONO_DOG],
	GameEnums.PawnKind.GO: [SubType.BADUK_BLACK, SubType.BADUK_WHITE, SubType.BADUK_BLACK, SubType.BADUK_WHITE],
	GameEnums.PawnKind.SHOGI: [SubType.SHOGI_FU, SubType.SHOGI_HISHA, SubType.SHOGI_KAKU, SubType.SHOGI_KEIMA],
	GameEnums.PawnKind.ARCADE: [SubType.CHECKERS_KING, SubType.LUDO_AVENGER, SubType.POOL_8BALL, SubType.KART_STAR, SubType.MINESWEEPER_FLAG, SubType.MOB_KYUI, SubType.ODD_MELON],
	GameEnums.PawnKind.TRPG: [SubType.TRPG_WARRIOR, SubType.TRPG_MAGE, SubType.TRPG_ARCHER, SubType.TRPG_ROGUE],
	GameEnums.PawnKind.COLLECTIBLE: [SubType.COLLECT_COROTTO, SubType.COLLECT_CHIBI],
	GameEnums.PawnKind.SNACK: [SubType.SNACK_JELLY_BEAR, SubType.SNACK_DONUT, SubType.SNACK_PUDDING, SubType.SNACK_MACARON],
	GameEnums.PawnKind.TOY: [SubType.TOY_DOMINO, SubType.TOY_BALL, SubType.TOY_SPINNER, SubType.TOY_LEGO],
	GameEnums.PawnKind.STATIONERY: [SubType.STATION_ERASER, SubType.STATION_DDAKJI, SubType.STATION_MAGNET, SubType.STATION_TACK],
	GameEnums.PawnKind.CAMPING: [SubType.CAMP_FIRE, SubType.CAMP_ACORN, SubType.CAMP_TENT, SubType.CAMP_BOOMERANG],
}
## 세부 기물 이름 / 보드 위 한 글자 라벨 / 한 줄 능력 설명.
const SUB_NAMES: Dictionary = {
	SubType.YUT_MAL: "윷말",
	SubType.CHESS_PAWN: "체스:폰", SubType.CHESS_KNIGHT: "체스:나이트", SubType.CHESS_BISHOP: "체스:비숍", SubType.CHESS_ROOK: "체스:룩", SubType.CHESS_QUEEN: "체스:퀸",
	SubType.JANGGI_PO: "장기:포", SubType.JANGGI_CHA: "장기:차", SubType.JANGGI_MA: "장기:마", SubType.JANGGI_SANG: "장기:상",
	SubType.MONO_CAR: "모노:미니카", SubType.MONO_PLANE: "모노:비행기", SubType.MONO_SHIP: "모노:증기선", SubType.MONO_DOG: "모노:강아지",
	SubType.BADUK_BLACK: "바둑:흑돌", SubType.BADUK_WHITE: "바둑:백돌",
	SubType.SHOGI_FU: "쇼기:보병", SubType.SHOGI_HISHA: "쇼기:비차", SubType.SHOGI_KAKU: "쇼기:각행", SubType.SHOGI_KEIMA: "쇼기:계마",
	SubType.CHECKERS_KING: "아케이드:킹 체커", SubType.LUDO_AVENGER: "아케이드:루도 복수자", SubType.POOL_8BALL: "아케이드:8번 공", SubType.KART_STAR: "아케이드:스타 카트", SubType.MINESWEEPER_FLAG: "아케이드:지뢰찾기 공병",
	SubType.MOB_KYUI: "아케이드:모브 큐이", SubType.ODD_MELON: "아케이드:괴상한 멜론",
	SubType.TRPG_WARRIOR: "TRPG:전사", SubType.TRPG_MAGE: "TRPG:마법사", SubType.TRPG_ARCHER: "TRPG:궁수", SubType.TRPG_ROGUE: "TRPG:도적",
	SubType.COLLECT_COROTTO: "수집품:코롯토", SubType.COLLECT_CHIBI: "수집품:치비구루미",
	SubType.SNACK_JELLY_BEAR: "간식:젤리 곰", SubType.SNACK_DONUT: "간식:미니 도넛", SubType.SNACK_PUDDING: "간식:미니 푸딩", SubType.SNACK_MACARON: "간식:마카롱",
	SubType.TOY_DOMINO: "미니 장난감:도미노 블록", SubType.TOY_BALL: "미니 장난감:탱탱볼", SubType.TOY_SPINNER: "미니 장난감:피젯 스피너", SubType.TOY_LEGO: "미니 장난감:레고 브릭",
	SubType.STATION_ERASER: "문방구:지우개", SubType.STATION_DDAKJI: "문방구:딱지", SubType.STATION_MAGNET: "문방구:말굽 자석", SubType.STATION_TACK: "문방구:압정",
	SubType.CAMP_FIRE: "캠핑:캠프파이어", SubType.CAMP_ACORN: "캠핑:도토리 주머니", SubType.CAMP_TENT: "캠핑:캠핑 텐트", SubType.CAMP_BOOMERANG: "캠핑:사냥 부메랑",
}
## 나리(成り) 승급 뒤 이름 / 한 글자 라벨 (보병 -> 토금, 비차 -> 용왕, 각행 -> 용마, 계마 -> 성계).
const PROMOTED_NAMES: Dictionary = {
	SubType.SHOGI_FU: "쇼기:토금", SubType.SHOGI_HISHA: "쇼기:용왕", SubType.SHOGI_KAKU: "쇼기:용마", SubType.SHOGI_KEIMA: "쇼기:성계",
}
const PROMOTED_LETTERS: Dictionary = {
	SubType.SHOGI_FU: "토", SubType.SHOGI_HISHA: "용", SubType.SHOGI_KAKU: "마", SubType.SHOGI_KEIMA: "금",
}
const SUB_LETTERS: Dictionary = {
	SubType.YUT_MAL: "윷",
	SubType.CHESS_PAWN: "폰", SubType.CHESS_KNIGHT: "나", SubType.CHESS_BISHOP: "비", SubType.CHESS_ROOK: "룩", SubType.CHESS_QUEEN: "퀸",
	SubType.JANGGI_PO: "포", SubType.JANGGI_CHA: "차", SubType.JANGGI_MA: "마", SubType.JANGGI_SANG: "상",
	SubType.MONO_CAR: "카", SubType.MONO_PLANE: "비", SubType.MONO_SHIP: "배", SubType.MONO_DOG: "개",
	SubType.BADUK_BLACK: "흑", SubType.BADUK_WHITE: "백",
	SubType.SHOGI_FU: "보", SubType.SHOGI_HISHA: "비", SubType.SHOGI_KAKU: "각", SubType.SHOGI_KEIMA: "계",
	SubType.CHECKERS_KING: "킹", SubType.LUDO_AVENGER: "루", SubType.POOL_8BALL: "8", SubType.KART_STAR: "★", SubType.MINESWEEPER_FLAG: "깃",
	SubType.MOB_KYUI: "큐", SubType.ODD_MELON: "멜",
	SubType.TRPG_WARRIOR: "전", SubType.TRPG_MAGE: "마", SubType.TRPG_ARCHER: "궁", SubType.TRPG_ROGUE: "도",
	SubType.COLLECT_COROTTO: "코", SubType.COLLECT_CHIBI: "치",
	SubType.SNACK_JELLY_BEAR: "곰", SubType.SNACK_DONUT: "넛", SubType.SNACK_PUDDING: "푸", SubType.SNACK_MACARON: "롱",
	SubType.TOY_DOMINO: "도", SubType.TOY_BALL: "볼", SubType.TOY_SPINNER: "스", SubType.TOY_LEGO: "레",
	SubType.STATION_ERASER: "지", SubType.STATION_DDAKJI: "딱", SubType.STATION_MAGNET: "자", SubType.STATION_TACK: "압",
	SubType.CAMP_FIRE: "불", SubType.CAMP_ACORN: "토", SubType.CAMP_TENT: "텐", SubType.CAMP_BOOMERANG: "붐",
}
## 영어 화면의 보드판 라벨 (한두 글자).
const PROMOTED_LETTERS_EN: Dictionary = {
	SubType.SHOGI_FU: "To", SubType.SHOGI_HISHA: "DK", SubType.SHOGI_KAKU: "DH", SubType.SHOGI_KEIMA: "NK",
}
const SUB_LETTERS_EN: Dictionary = {
	SubType.YUT_MAL: "Y",
	SubType.CHESS_PAWN: "P", SubType.CHESS_KNIGHT: "N", SubType.CHESS_BISHOP: "B", SubType.CHESS_ROOK: "R", SubType.CHESS_QUEEN: "Q",
	SubType.JANGGI_PO: "Ca", SubType.JANGGI_CHA: "Ch", SubType.JANGGI_MA: "Ho", SubType.JANGGI_SANG: "El",
	SubType.MONO_CAR: "MC", SubType.MONO_PLANE: "Pl", SubType.MONO_SHIP: "Sh", SubType.MONO_DOG: "Dg",
	SubType.BADUK_BLACK: "Bk", SubType.BADUK_WHITE: "Wt",
	SubType.SHOGI_FU: "Fu", SubType.SHOGI_HISHA: "Hi", SubType.SHOGI_KAKU: "Ka", SubType.SHOGI_KEIMA: "Ke",
	SubType.CHECKERS_KING: "K", SubType.LUDO_AVENGER: "Lu", SubType.POOL_8BALL: "8", SubType.KART_STAR: "★", SubType.MINESWEEPER_FLAG: "Ms",
	SubType.MOB_KYUI: "Ky", SubType.ODD_MELON: "Me",
	SubType.TRPG_WARRIOR: "Wr", SubType.TRPG_MAGE: "Mg", SubType.TRPG_ARCHER: "Ar", SubType.TRPG_ROGUE: "Rg",
	SubType.COLLECT_COROTTO: "Co", SubType.COLLECT_CHIBI: "Cg",
	SubType.SNACK_JELLY_BEAR: "Jb", SubType.SNACK_DONUT: "Dn", SubType.SNACK_PUDDING: "Pd", SubType.SNACK_MACARON: "Mc",
	SubType.TOY_DOMINO: "Dm", SubType.TOY_BALL: "Bb", SubType.TOY_SPINNER: "Fs", SubType.TOY_LEGO: "Lg",
	SubType.STATION_ERASER: "Er", SubType.STATION_DDAKJI: "Dj", SubType.STATION_MAGNET: "Mt", SubType.STATION_TACK: "Tk",
	SubType.CAMP_FIRE: "Cf", SubType.CAMP_ACORN: "Ac", SubType.CAMP_TENT: "Te", SubType.CAMP_BOOMERANG: "Bm",
}
## 일본어 화면의 보드판 라벨 (한 글자, 한자·가나).
const PROMOTED_LETTERS_JA: Dictionary = {
	SubType.SHOGI_FU: "と", SubType.SHOGI_HISHA: "竜", SubType.SHOGI_KAKU: "馬", SubType.SHOGI_KEIMA: "圭",
}
const SUB_LETTERS_JA: Dictionary = {
	SubType.YUT_MAL: "ユ",
	SubType.CHESS_PAWN: "ポ", SubType.CHESS_KNIGHT: "ナ", SubType.CHESS_BISHOP: "ビ", SubType.CHESS_ROOK: "ル", SubType.CHESS_QUEEN: "ク",
	SubType.JANGGI_PO: "包", SubType.JANGGI_CHA: "車", SubType.JANGGI_MA: "馬", SubType.JANGGI_SANG: "象",
	SubType.MONO_CAR: "カ", SubType.MONO_PLANE: "飛", SubType.MONO_SHIP: "船", SubType.MONO_DOG: "犬",
	SubType.BADUK_BLACK: "黒", SubType.BADUK_WHITE: "白",
	SubType.SHOGI_FU: "歩", SubType.SHOGI_HISHA: "飛", SubType.SHOGI_KAKU: "角", SubType.SHOGI_KEIMA: "桂",
	SubType.CHECKERS_KING: "キ", SubType.LUDO_AVENGER: "ド", SubType.POOL_8BALL: "8", SubType.KART_STAR: "★", SubType.MINESWEEPER_FLAG: "旗",
	SubType.MOB_KYUI: "瓜", SubType.ODD_MELON: "メ",
	SubType.TRPG_WARRIOR: "戦", SubType.TRPG_MAGE: "魔", SubType.TRPG_ARCHER: "弓", SubType.TRPG_ROGUE: "盗",
	SubType.COLLECT_COROTTO: "コ", SubType.COLLECT_CHIBI: "チ",
	SubType.SNACK_JELLY_BEAR: "熊", SubType.SNACK_DONUT: "輪", SubType.SNACK_PUDDING: "プ", SubType.SNACK_MACARON: "マ",
	SubType.TOY_DOMINO: "ド", SubType.TOY_BALL: "ボ", SubType.TOY_SPINNER: "ス", SubType.TOY_LEGO: "レ",
	SubType.STATION_ERASER: "消", SubType.STATION_DDAKJI: "札", SubType.STATION_MAGNET: "磁", SubType.STATION_TACK: "鋲",
	SubType.CAMP_FIRE: "火", SubType.CAMP_ACORN: "実", SubType.CAMP_TENT: "幕", SubType.CAMP_BOOMERANG: "弧",
}
## 언어별 보드판 라벨 표 (한국어는 SUB_LETTERS·PROMOTED_LETTERS).
const LETTERS_BY_LANG: Dictionary = {"en": [SUB_LETTERS_EN, PROMOTED_LETTERS_EN], "ja": [SUB_LETTERS_JA, PROMOTED_LETTERS_JA]}
const BASIC_LETTERS: Dictionary = {"ko": "말", "en": "P", "ja": "駒"}
const SUB_ABILITIES: Dictionary = {
	SubType.YUT_MAL: "처치 시 재굴림 +1",
	SubType.CHESS_PAWN: "반환점 이상 도달 시 퀸 승급",
	SubType.CHESS_KNIGHT: "코너 바로 앞에 멈추면 +2칸",
	SubType.CHESS_BISHOP: "코너 바로 앞에 멈추면 +1칸 코너 진입",
	SubType.CHESS_ROOK: "코너를 꺾지 않는 직진 +2칸",
	SubType.CHESS_QUEEN: "이동 +2칸 · 말·함정 관통",
	SubType.JANGGI_PO: "경로에 내 말이 있으면 +3칸",
	SubType.JANGGI_CHA: "코너를 꺾지 않는 직진 +2칸",
	SubType.JANGGI_MA: "앞 칸 비면 +2칸",
	SubType.JANGGI_SANG: "앞 칸 비면 +2칸",
	SubType.MONO_CAR: "부스터 발판을 밟으면 카드 +1",
	SubType.MONO_PLANE: "반환점 통과 시 카드 +1",
	SubType.MONO_SHIP: "첫 적 설치물 무시·파괴",
	SubType.MONO_DOG: "특수 발판 스침만 해도 카드 +1",
	SubType.BADUK_BLACK: "홀수 눈금으로 전진하면 +1칸",
	SubType.BADUK_WHITE: "잡기·함정 1회 방어",
	SubType.SHOGI_FU: "반환점 통과 시 승급",
	SubType.SHOGI_HISHA: "반환점 통과 시 승급",
	SubType.SHOGI_KAKU: "반환점 통과 시 승급",
	SubType.SHOGI_KEIMA: "반환점 통과 시 승급",
	SubType.CHECKERS_KING: "지나가는 칸의 적 처치",
	SubType.LUDO_AVENGER: "리벤지 부스터 발동 시 +4칸 전진",
	SubType.POOL_8BALL: "처치하면 +3칸",
	SubType.KART_STAR: "모든 추가 이동 +2칸 · 이동 중 함정 면역",
	SubType.MINESWEEPER_FLAG: "함정 면역 · 밟은 적 함정 해체 +카드 1장",
	SubType.MOB_KYUI: "함정 카드 획득·설치 시 필살기 충전 (35%)",
	SubType.ODD_MELON: "함정을 먹고 커진다 (3단계: 함정 면역 + 스친 적 처치)",
	SubType.TRPG_WARRIOR: "처치하면 레벨 업 → 곧바로 추가 전진 (Lv마다 +1칸, 최대 +3칸)",
	SubType.TRPG_MAGE: "처치하면 레벨 업 → 곧바로 추가 전진 (Lv마다 +1칸, 최대 +3칸)",
	SubType.TRPG_ARCHER: "처치하면 레벨 업 → 곧바로 추가 전진 (Lv마다 +1칸, 최대 +3칸)",
	SubType.TRPG_ROGUE: "처치하면 레벨 업 → 곧바로 추가 전진 (Lv마다 +1칸, 최대 +3칸)",
	SubType.COLLECT_COROTTO: "완주하면 수집 버프: 주사위 결과 +1 (영구)",
	SubType.COLLECT_CHIBI: "완주하면 수집 버프: 손패 상한 +1과 카드 1장",
	SubType.SNACK_JELLY_BEAR: "홀수 라운드: 도착 칸 다음 칸이 비면 +2칸 · 짝수 라운드: 잡기 1회 방어",
	SubType.SNACK_DONUT: "출격할 때마다 설탕 코팅(잡기·함정·스피키 1회 방어) · 깨지면 그 칸에 끈적 함정",
	SubType.SNACK_PUDDING: "출격 후 2라운드 숙성(이동 -1칸) → 3라운드째 각성해 영구 이동 +2칸",
	SubType.SNACK_MACARON: "지나가거나 멈춘 칸의 아군 말을 +2칸 밀어 준다 (차례당 1회)",
	SubType.TOY_DOMINO: "적 말을 잡으면 앞 1~2칸의 가장 가까운 적 1개도 연쇄 사출",
	SubType.TOY_BALL: "코너를 지나가거나 멈추면 +2칸 바운스 (이동당 1회)",
	SubType.TOY_SPINNER: "같은 차례 2번째 굴림 이동 +1칸 · 3번째부터 +2칸",
	SubType.TOY_LEGO: "다른 내 말이 굴림 이동을 마치면 +1칸 따라온다 (라운드당 2번, 31번 칸까지)",
	SubType.STATION_ERASER: "길에서 만난 첫 적 함정을 지우고 +1칸 (라운드당 1회)",
	SubType.STATION_DDAKJI: "적 말을 잡으면 +2칸 더 가고 상대 손패 1장 공개 (라운드당 1회)",
	SubType.STATION_MAGNET: "멈춘 칸 바로 뒤 1칸의 내 말을 끌어와 업는다",
	SubType.STATION_TACK: "떠난 칸에 1라운드 동안 미니 압정 · 밟은 적은 그 칸에서 멈춘다",
	SubType.CAMP_FIRE: "내 차례에 움직이지 않으면 불씨 +1 (최대 3) · 다음 이동에 불씨마다 +2칸",
	SubType.CAMP_ACORN: "상점·잔칫상·호박밭·정령 칸에 멈추면 도토리 1개 저장 · 다음 내 굴림 +2칸",
	SubType.CAMP_TENT: "코너에 정확히 멈추면 보호막 1회",
	SubType.CAMP_BOOMERANG: "이동 중 지나친 첫 적 말의 다음 이동 -1칸 (최소 1칸)",
}
## 1회용 필살기: 세부 기물 -> 스킬 ID / 이름 / 설명. 필살기가 없으면 스킬 ID가 빈 값이다.
const SKILL_IDS: Dictionary = {
	SubType.BADUK_BLACK: &"shoot",
	SubType.JANGGI_CHA: &"charge",
	SubType.CHESS_ROOK: &"castle",
	SubType.MONO_PLANE: &"warp",
	SubType.SHOGI_FU: &"drop",
	SubType.CHESS_BISHOP: &"fianchetto",
	SubType.JANGGI_SANG: &"quake",
	SubType.SHOGI_HISHA: &"slash",
	SubType.SHOGI_KAKU: &"horse",
	SubType.POOL_8BALL: &"bank_shot",
	SubType.MINESWEEPER_FLAG: &"plant_mine",
	SubType.MONO_CAR: &"hotel",
	SubType.YUT_MAL: &"extra_roll",
	SubType.CHESS_KNIGHT: &"knight_guard",
	SubType.JANGGI_PO: &"cannon",
	SubType.JANGGI_MA: &"back_kick",
	SubType.SHOGI_KEIMA: &"keima_jump",
	SubType.MOB_KYUI: &"cucumber",
	SubType.TRPG_WARRIOR: &"warrior_slash",
	SubType.TRPG_MAGE: &"fireball",
	SubType.TRPG_ARCHER: &"arrow_shot",
	SubType.TRPG_ROGUE: &"stealth",
	SubType.SNACK_JELLY_BEAR: &"jelly_snack",
	SubType.SNACK_DONUT: &"sugar_recoat",
	SubType.SNACK_PUDDING: &"pudding_rush",
	SubType.SNACK_MACARON: &"macaron_call",
	SubType.TOY_DOMINO: &"domino_push",
	SubType.TOY_BALL: &"wall_bounce",
	SubType.TOY_SPINNER: &"full_spin",
	SubType.TOY_LEGO: &"brick_join",
	SubType.STATION_ERASER: &"erase_cover",
	SubType.STATION_DDAKJI: &"ddakji_slam",
	SubType.STATION_MAGNET: &"polarity_flip",
	SubType.STATION_TACK: &"paper_pin",
	SubType.CAMP_FIRE: &"campfire_leap",
	SubType.CAMP_ACORN: &"acorn_throw",
	SubType.CAMP_TENT: &"camp_call",
	SubType.CAMP_BOOMERANG: &"boomerang_orbit",
}
## 나리 승급해야 쓸 수 있는 필살기 (용왕·용마).
const PROMOTED_SKILLS: Array[StringName] = [&"slash", &"horse"]
const SKILL_NAMES: Dictionary = {
	&"shoot": "진짜 알까기 슈팅",
	&"charge": "직선 전차 저격",
	&"castle": "단독 캐슬링",
	&"warp": "직항 워프",
	&"drop": "모치고마 낙하",
	&"fianchetto": "피앙케토",
	&"quake": "코끼리 지진",
	&"slash": "용왕 베기",
	&"horse": "용마 십자 베기",
	&"bank_shot": "뱅크샷",
	&"plant_mine": "지뢰 매설",
	&"hotel": "호텔 건설",
	&"extra_roll": "한 번 더!",
	&"knight_guard": "기사의 맹세",
	&"cannon": "포격",
	&"back_kick": "뒷발차기",
	&"keima_jump": "계마 도약",
	&"cucumber": "오이 설치",
	&"warrior_slash": "일자 베기",
	&"fireball": "파이어볼",
	&"arrow_shot": "애로우샷",
	&"stealth": "은밀기동",
	&"jelly_snack": "말랑 간식",
	&"sugar_recoat": "설탕 재코팅",
	&"pudding_rush": "즉시 완성",
	&"macaron_call": "마카롱 합류",
	&"domino_push": "도미노 밀기",
	&"wall_bounce": "벽 튕기기",
	&"full_spin": "풀 스핀",
	&"brick_join": "브릭 결합",
	&"erase_cover": "지우개 따먹기",
	&"ddakji_slam": "풀스윙 딱지치기",
	&"polarity_flip": "극성 반전",
	&"paper_pin": "종이 고정",
	&"campfire_leap": "모닥불 점화",
	&"acorn_throw": "도토리 투척",
	&"camp_call": "긴급 야영 소집",
	&"boomerang_orbit": "부메랑 궤도",
}
const SKILL_TEXTS: Dictionary = {
	&"shoot": "조준 발사 → 적 전원 출발선, 근처 안착",
	&"charge": "직선 돌진 → 선두 적 처치",
	&"castle": "굴리기 전 아군 1개와 위치 교환",
	&"warp": "반환점으로 직항",
	&"drop": "대기 말 1개를 보병 옆에 즉시 낙하",
	&"fianchetto": "대각선 코너로 즉시 이동",
	&"quake": "앞뒤 2칸의 설치물 모두 파괴",
	&"slash": "[용왕] 앞 2칸의 적 처치",
	&"horse": "[용마] 앞뒤 1칸의 적 처치",
	&"bank_shot": "앞쪽 가장 가까운 적에게 돌진",
	&"plant_mine": "지금 칸에 지뢰 설치",
	&"hotel": "지금 칸에 내 호텔 설치",
	&"extra_roll": "이번 차례에 주사위를 한 번 더 굴린다",
	&"knight_guard": "이번 차례 동안 사출 면역",
	&"cannon": "가장 앞에 있는 적의 말 처치",
	&"back_kick": "뒤 2칸의 적 처치",
	&"keima_jump": "+2칸 전진 · 처치하면 +1칸 더",
	&"cucumber": "지금 칸에 오이 · 밟은 적에게 먹을 수 있는 [오이 카드]",
	&"warrior_slash": "1칸 전진하며 그 칸의 적 처치",
	&"fireball": "가장 앞에 있는 적의 말 처치",
	&"arrow_shot": "가장 뒤에 있는 적의 말 처치",
	&"stealth": "이번 차례 동안 사출 면역",
	&"jelly_snack": "이 말을 뒤로 1칸 옮기고 카드 2장 획득 (1번 칸에서는 못 씀)",
	&"sugar_recoat": "설탕 코팅을 즉시 다시 입힌다",
	&"pudding_rush": "숙성을 건너뛰고 바로 각성 (영구 이동 +2칸)",
	&"macaron_call": "대기 말 1개를 이 말 바로 뒤 칸으로 즉시 출격",
	&"domino_push": "앞 1칸의 말(아군·적군) 덩어리를 3칸 앞으로 밀어낸다",
	&"wall_bounce": "앞 4칸 중 말이 없는 가장 먼 칸으로 점프 (중간 함정 무시)",
	&"full_spin": "이번 차례 다음 굴림 +2칸 · 그 굴림이 한 번 더면 카드 1장",
	&"brick_join": "가장 앞선 내 다른 말의 바로 뒤 칸으로 즉시 이동",
	&"erase_cover": "앞 1~2칸의 적 말 1개를 덮어 처치하고 그 칸으로 이동 (4라운드부터)",
	&"ddakji_slam": "앞 1칸의 적 말을 보호막까지 무시하고 출발선으로 (4라운드부터)",
	&"polarity_flip": "앞뒤 2칸의 모든 적 말을 바깥쪽으로 2칸 밀어낸다",
	&"paper_pin": "고른 적 말 1개의 다음 이동 -3칸 (최소 1칸)",
	&"campfire_leap": "바로 앞으로 4칸 도약 (중간 함정·말 무시, 결승선 앞까지)",
	&"acorn_throw": "앞 3칸의 적 말 1개를 뒤로 2칸 밀어낸다",
	&"camp_call": "대기 말 1개를 이 말의 칸으로 불러 바로 업는다",
	&"boomerang_orbit": "앞 3칸의 적 말 1개를 출발선으로 · 나는 제자리 (4라운드부터)",
}


## 지금 버전에서 고를 수 있는 기물 세트 (다음 버전 세트는 ReleaseGate.PAWN_KIND_SINCE로 잠긴다: 변이·돌연변이·도감이 미리 내주지 않게).
static func released_sets() -> Array[GameEnums.PawnKind]:
	var sets: Array[GameEnums.PawnKind] = []
	for kind: GameEnums.PawnKind in EVOLVABLE_SETS:
		if ReleaseGate.is_open(str(ReleaseGate.PAWN_KIND_SINCE.get(int(kind), ""))):
			sets.append(kind)
	return sets


## 말 하나의 이름/라벨: 나리 승급한 쇼기 기물은 승급 이름·글자를 쓴다.
static func name_of_pawn(kind: GameEnums.PawnKind, unit_no: int, promoted: bool) -> String:
	var sub: GameEnums.PawnSubType = sub_type_of(kind, unit_no)
	if promoted and PROMOTED_NAMES.has(sub):
		return PROMOTED_NAMES[sub]
	return SUB_NAMES.get(sub, "기본")


static func letter_of_pawn(kind: GameEnums.PawnKind, unit_no: int, promoted: bool) -> String:
	var sub: GameEnums.PawnSubType = sub_type_of(kind, unit_no)
	var tables: Array = LETTERS_BY_LANG.get(L10n.current_lang, [SUB_LETTERS, PROMOTED_LETTERS])
	if promoted and PROMOTED_LETTERS.has(sub):
		return (tables[1] as Dictionary)[sub]
	return (tables[0] as Dictionary).get(sub, "")


## 세부 기물의 필살기 ID. 없으면 빈 StringName.
static func skill_of(sub: GameEnums.PawnSubType) -> StringName:
	return SKILL_IDS.get(sub, &"")


static func skill_name(skill_id: StringName) -> String:
	return SKILL_NAMES.get(skill_id, "")


static func skill_text(skill_id: StringName) -> String:
	return SKILL_TEXTS.get(skill_id, "")


## 필살기 한 줄 (카드·툴팁의 구분선 아래): "이름: 설명". [1회]·필살기 같은 머리말은 붙이지 않는다.
static func skill_line(skill_id: StringName) -> String:
	if skill_id == &"":
		return ""
	return "%s: %s" % [skill_name(skill_id), skill_text(skill_id)]


## 패시브 설명 (카드·툴팁의 구분선 위): 패시브가 둘이면(" · "로 이은 것) 줄을 나눈다. 패시브가 없으면 빈 글.
## "패시브:" 같은 머리말은 붙이지 않는다.
static func passive_lines(kind: GameEnums.PawnKind, unit_no: int) -> String:
	return split_passive(ability_text(kind, unit_no))


static func split_passive(text: String) -> String:
	if text == "없음" or text == "능력 없음":
		return ""
	return text.replace(" · ", "\n")


## (세트, 호기)의 세부 기물. 기본 말은 NONE.
static func sub_type_of(kind: GameEnums.PawnKind, unit_no: int) -> GameEnums.PawnSubType:
	if not SUB_TYPES.has(kind):
		return SubType.NONE
	var list: Array = SUB_TYPES[kind]
	return list[clampi(unit_no - 1, 0, list.size() - 1)]


static func display_set_name(kind: GameEnums.PawnKind) -> String:
	return SET_NAMES[kind]


## 보드판 위 말에 붙이는 라벨 (폰·나·비·룩·퀸 / 포·차·마·상 / 카·비·배·개 / 흑·백 / 윷). 기본 말은 빈 문자열.
static func unit_letter(kind: GameEnums.PawnKind, unit_no: int) -> String:
	return (LETTERS_BY_LANG.get(L10n.current_lang, [SUB_LETTERS])[0] as Dictionary).get(sub_type_of(kind, unit_no), "")


## 진화하지 않은 기본 말의 보드판 라벨 (한국어 "말", 영어 "P", 일본어 "駒").
static func basic_letter() -> String:
	return str(BASIC_LETTERS.get(L10n.current_lang, "말"))


## "체스:폰" 형태의 말 표기 (윷은 "윷말"). 기본 말은 "기본".
static func unit_label(kind: GameEnums.PawnKind, unit_no: int) -> String:
	return SUB_NAMES.get(sub_type_of(kind, unit_no), "기본")


## 세부 기물의 한 줄 능력 설명. 기본 말은 "능력 없음".
static func ability_text(kind: GameEnums.PawnKind, unit_no: int) -> String:
	return SUB_ABILITIES.get(sub_type_of(kind, unit_no), "능력 없음")


## 툴팁용 기물 전체 이름: "[체스 3호기 - 비숍]", 기본 말은 "[기본 말]".
static func full_name(kind: GameEnums.PawnKind, unit_no: int) -> String:
	if kind == GameEnums.PawnKind.BASIC:
		return "[기본 말]"
	var sub_name: String = unit_label(kind, unit_no)
	if ":" in sub_name:
		sub_name = sub_name.split(":")[1]
	return "[%s %d호기 - %s]" % [display_set_name(kind), unit_no, sub_name]


## 세트에서 지급할 수 있는 호기 수: 대부분 4, 아케이드는 5 (체스 퀸은 승진으로만 생기므로 세지 않는다).
static func unit_count(kind: GameEnums.PawnKind) -> int:
	if not SUB_TYPES.has(kind):
		return 0
	return GameEnums.PAWNS_PER_PLAYER if kind == GameEnums.PawnKind.CHESS else (SUB_TYPES[kind] as Array).size()


## 세트의 '같은 세부 기물' 묶음: 호기 번호들을 세부 기물 종류별로 묶는다 (체스는 [[1],[2],[3],[4]], 바둑은 [[1,3],[2,4]], 윷은 [[1,2,3,4]]).
static func unit_groups(kind: GameEnums.PawnKind) -> Array:
	var groups: Array = []
	var seen: Array = []
	for unit: int in range(1, unit_count(kind) + 1):
		var sub: GameEnums.PawnSubType = sub_type_of(kind, unit)
		var index: int = seen.find(sub)
		if index == -1:
			seen.append(sub)
			groups.append([unit])
		else:
			(groups[index] as Array).append(unit)
	return groups
