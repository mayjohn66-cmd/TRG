# File: res://core_engine/tools/tool_registry.gd
# Class: class_name ToolRegistry
# Role: 판정 도구 ID -> 인스턴스 팩토리. 확정된 13종(친치로·화투·마작·타로·야추·블랙잭·핀볼 포함) 목록을 제공한다.
class_name ToolRegistry
extends RefCounted

const ALL_IDS: Array[StringName] = [
	&"D6", &"YUT", &"LIFE_ROULETTE", &"HOLDEM", &"CHINCHIRO", &"SLOT_777", &"REVOLVER",
	&"DICE_HWATU", &"DICE_MAHJONG", &"DICE_TAROT", &"DICE_YACHT", &"DICE_BLACKJACK", &"DICE_PINBALL",
	&"DICE_STOCK", &"DICE_DARTS", &"DICE_OMIKUJI", &"DICE_ICECREAM", &"DICE_COOKIE", &"DICE_CAPSULE",
	&"DICE_PIRATE", &"DICE_SCRATCH",
	&"DICE_CROC", &"DICE_FUKUBIKI", &"DICE_SODA", &"DICE_KARAOKE", &"DICE_PUNCH",  # 1.4.0 (ReleaseGate.TOOL_SINCE)
	&"DICE_PENCIL", &"DICE_CLAW", &"DICE_FISHING",  # 1.5.0
]


static func create(id: StringName) -> BaseJudgmentTool:
	var tool: BaseJudgmentTool = _create_default(id)
	if tool != null:
		tool.display_name = GameData.text("dice", id, "name", tool.display_name)  # dice_table.csv의 name
	return tool


static func _create_default(id: StringName) -> BaseJudgmentTool:
	match id:
		&"D6": return ToolDiceD6.new()
		&"YUT": return ToolYut.new()
		&"LIFE_ROULETTE": return ToolLifeRoulette.new()
		&"HOLDEM": return ToolHoldem.new()
		&"CHINCHIRO": return ToolChinchiro.new()
		&"SLOT_777": return ToolSlot777.new()
		&"REVOLVER": return ToolRussianRoulette.new()
		&"DICE_HWATU": return ToolHwatu.new()
		&"DICE_MAHJONG": return ToolMahjong.new()
		&"DICE_TAROT": return ToolTarot.new()
		&"DICE_YACHT": return ToolYacht.new()
		&"DICE_BLACKJACK": return ToolBlackjack.new()
		&"DICE_PINBALL": return ToolPinball.new()
		&"DICE_STOCK": return ToolStockChart.new()
		&"DICE_DARTS": return ToolDarts.new()
		&"DICE_OMIKUJI": return ToolOmikuji.new()
		&"DICE_ICECREAM": return ToolIceCream.new()
		&"DICE_COOKIE": return ToolFortuneCookie.new()
		&"DICE_CAPSULE": return ToolCapsuleGacha.new()
		&"DICE_PIRATE": return ToolPirateRoulette.new()
		&"DICE_SCRATCH": return ToolScratchLottery.new()
		&"DICE_CROC": return ToolCrocRoulette.new()
		&"DICE_FUKUBIKI": return ToolFukubiki.new()
		&"DICE_SODA": return ToolSodaShake.new()
		&"DICE_KARAOKE": return ToolKaraoke.new()
		&"DICE_PUNCH": return ToolPunch.new()
		&"DICE_PENCIL": return ToolPencil.new()
		&"DICE_CLAW": return ToolClaw.new()
		&"DICE_FISHING": return ToolFishing.new()
	push_error("ToolRegistry: 알 수 없는 도구 ID '%s'" % id)
	return null


## 증강 선택 카드에 보여 줄 눈금·족보별 이동 칸수 표 (한 줄). 어떤 주사위인지 모르고 고르지 않도록 모든 도구의 칸수를 구체적으로 적는다.
const TABLES: Dictionary = {
	&"D6": "눈금표: 1~6 (나온 눈금만큼 전진)",
	&"YUT": "눈금표: 낙(0칸+턴 종료 · 보너스 던지기면 쌓은 윷은 지킴) / 도(1) / 개(2) / 걸(3) / 윷(4칸+한번더) / 모(5칸+한번더) · 윷·모는 최대 3번 더 쌓았다가 나온 순서대로 이동",
	&"LIFE_ROULETTE": "눈금표: 1~10 균등 (나온 숫자만큼) / ★7 당첨(7칸+한번더)",
	&"HOLDEM": "족보표: 노페어(1) / 원페어(3) / 투페어(5) / 트리플(7) / 스트레이트(10) / 플러시+(15칸)",
	&"CHINCHIRO": "족보표: 쇼벤(낙, 1/6) 0칸+턴 종료 / 4·5·6의 눈(4·5·6) / 시고로 4·5·6(8) / 아라시 444·555(10) / ★666 아라시(12칸+한번더)",
	&"SLOT_777": "족보표: 꽝(1) / 2일치(4) / 3일치(8) / ★777 잭팟(20칸!)",
	&"REVOLVER": "누적표: 방아쇠 1회 +3칸(최대 15) / 폭죽(6분의 1) 0칸·턴 종료 / 멈추면 누적 칸만큼",
	&"DICE_HWATU": "족보표: 망통(0칸·턴 종료) / 1~3끗(2) / 4~6끗(3) / 7~9끗(4) / 1~6땡(6) / 7~9땡(7) / 장땡·광땡(8칸)",
	&"DICE_MAHJONG": "족보표: 핑후(2) / 또이츠(3) / 슌쯔(5) / 커쯔(8) / ★역만(12칸+한번더)",
	&"DICE_TAROT": "족보표: 광대(0칸+턴 종료) / 전차(6) / 수레바퀴(4+한번더) / 매달린 남자(1+다음 +8) / 세계(9칸)",
	&"DICE_YACHT": "족보표: 찬스(1~3) / 트리플(5) / 풀하·4연속(7) / 포카드·5연속(9) / ★야추(12칸+한번더)",
	&"DICE_BLACKJACK": "족보표: 11~20 스탠드 시 (합계-10)칸 / ★21 달성(11칸+한번더) / 22↑ 버스트(0칸)",
	&"DICE_PINBALL": "구멍표: [2][4][6][★10][5][3][1] 골인한 숫자만큼 (1~10칸)",
	&"DICE_STOCK": "시세표: 주가(시작 6)만큼 전진 · 매번 ±3 등락 / ★상한가 20칸 / 상장폐지: 0칸 + 선두 말 사출",
	&"DICE_DARTS": "과녁표: 숫자 1~6 × 싱글·더블·트리플 / ★불스아이 10칸 + 한 번 더",
	&"DICE_OMIKUJI": "점괘표: ★대길(8칸+한번더) / 중길(6) / 소길(4) / 길(3) / 말길(2) / 흉(1) / 대흉(0칸+턴 종료)",
	&"DICE_ICECREAM": "막대표: 드러난 칸 1~6만큼 전진 / ★한번 더!(3칸+새 아이스크림)",
	&"DICE_COOKIE": "종이표: 쿠키 속 종이에 적힌 1~6칸 / ★대박 쿠키(8칸)",
	&"DICE_CAPSULE": "미니어처표: 버터(2) / 셰이디(3) / 벨리타(4) / 죠안(6) / ★시크릿 에르핀(8칸+한번더)",
	&"DICE_PIRATE": "누적표: 칼 1개 +2칸(최대 14) / 해적(8구멍 중 1개) 0칸·턴 종료 / 멈추면 누적 칸만큼",
	&"DICE_SCRATCH": "당첨표: 문양 3개 일치(12칸+한번더) / 2개(5) / 1개(1) / 꽝(0) / ★일치한 칸이 황금 문양이면 2배",
	&"DICE_CROC": "누적표: 이빨 누를 때마다 +2 → +3 → +3 → +4 (누적 2·5·8·12, 최대 4번) / 함정 이빨(8개 중 1개) 0칸·턴 종료 / 멈추면 누적 칸만큼",
	&"DICE_FUKUBIKI": "구슬표: 흰(2) / 파랑(5) / 빨강(7) / 금(9) / ★무지개 특등(11칸+한번더)",
	&"DICE_SODA": "누적표: 기본 2칸, 흔들 때마다 +3칸(최대 4번 = 14칸) / 폭발 확률 10·20·35·50% → 0칸·턴 종료 / 따면 누적 칸만큼",
	&"DICE_KARAOKE": "점수표: 60점대(1) / 70점대(3) / 80점대(5) / 90점대(7) / ★100점(9칸+한번더)",
	&"DICE_PUNCH": "점수표: ~299점(2) / 300~599(4) / 600~799(6) / 800~949(8) / ★950~999 기계 과부하(12)",
	&"DICE_PENCIL": "정답표: 1~5번(1~5칸) / ★주관식 적중(10칸+한번더)",
	&"DICE_CLAW": "인형표: 소형 90%(3~4) / 중형 70%(6~8) / ★대형 황금 45%(12) · 놓치면 1칸",
	&"DICE_FISHING": "조과표: 낡은 장화(1) / 피라미(3) / 붕어(5) / 대형 잉어(8) / ★황금 대어(12칸+한번더)",
}


## 눈금·족보 표 문구: dice_table.csv의 spec_table이 있으면 그것, 없으면 코드 기본값.
static func spec_text(id: StringName) -> String:
	return GameData.text("dice", id, "spec_table", str(TABLES.get(id, "눈금표: 나온 눈금만큼 전진")))


static func table_line(id: StringName) -> String:
	return "• %s" % spec_text(id)


## 0칸(대부분 턴 종료)이 나올 수 있는 도구: 증강 카드·도구 설명의 [최소 N칸 ~ 최대 M칸]이 최소 0칸으로 보인다.
## (dice_table.csv의 min_step은 결과를 끌어올리는 하한에도 쓰여 0으로 둘 수 없어 따로 적는다. 목록이 실제와 맞는지는 test_tools가 굴려서 확인한다)
const ZERO_OUTCOME: Array[StringName] = [
	&"YUT",  # 낙: 0칸 + 턴 종료
	&"CHINCHIRO",  # 쇼벤(낙): 0칸 + 턴 종료
	&"REVOLVER",  # 폭죽: 누적 0칸 + 턴 종료
	&"DICE_HWATU",  # 망통: 0칸 + 턴 종료
	&"DICE_TAROT",  # 광대: 0칸 + 턴 종료
	&"DICE_BLACKJACK",  # 버스트: 0칸 + 턴 종료
	&"DICE_STOCK",  # 상장폐지: 0칸 + 선두 말 사출
	&"DICE_OMIKUJI",  # 대흉: 0칸 + 턴 종료
	&"DICE_PIRATE",  # 해적: 누적 0칸 + 턴 종료
	&"DICE_SCRATCH",  # 꽝: 0칸
	&"DICE_CROC",  # 함정 이빨: 누적 0칸 + 턴 종료
	&"DICE_SODA",  # 캔 폭발: 누적 0칸 + 턴 종료
]


## 각 도구에서 가장 높은 결과(잭팟)의 기본 칸 수. dice_table.csv의 jackpot_step이 비어 있지 않으면 이 칸 수 결과를 그 값으로 바꾼다.
const NATURAL_JACKPOT: Dictionary = {
	&"YUT": 5, &"HOLDEM": 15, &"SLOT_777": 20, &"DICE_HWATU": 8, &"DICE_MAHJONG": 12,
	&"DICE_YACHT": 12, &"DICE_BLACKJACK": 11, &"DICE_PINBALL": 10, &"DICE_STOCK": 20, &"DICE_DARTS": 10, &"DICE_OMIKUJI": 8, &"DICE_COOKIE": 8, &"DICE_CAPSULE": 8, &"DICE_SCRATCH": 12,
	&"DICE_FUKUBIKI": 11, &"DICE_KARAOKE": 9, &"DICE_PUNCH": 12,
	&"DICE_PENCIL": 10, &"DICE_CLAW": 12, &"DICE_FISHING": 12,
}


## dice_table.csv의 min_step·max_step·jackpot_step을 한 번의 굴림 결과에 적용한다. 이동이 있는 확정 결과(칸 수 > 0)에만 작용하고, 표 값이 비어 있으면 아무것도 바꾸지 않는다.
static func adjust_result(result: RollResult) -> void:
	if result == null or result.ends_turn or result.can_continue or result.steps <= 0:
		return
	var id: StringName = result.tool_id
	var natural: int = result.steps
	var floor_steps: int = GameData.param("dice", id, 1, 0)
	var cap_steps: int = GameData.param("dice", id, 2, 0)
	if floor_steps > 0:
		result.steps = maxi(result.steps, floor_steps)
	if cap_steps > 0:
		result.steps = mini(result.steps, cap_steps)
	# 잭팟 칸 수는 max_step 상한과 상관없이 정확히 jackpot_step이 된다 (잭팟을 올리려고 max_step까지 같이 고치지 않아도 된다).
	var jackpot: int = GameData.param("dice", id, 3, 0)
	if jackpot > 0 and NATURAL_JACKPOT.has(id) and natural == int(NATURAL_JACKPOT[id]):
		result.steps = jackpot
