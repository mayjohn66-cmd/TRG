# File: res://core_engine/tools/tool_pencil.gd
# Class: class_name ToolPencil
# Role: 육각 연필 굴리기 (1.5.0, V1_5 3.1) - 시험지 찍기. 노란 육각 연필을 굴려 윗면이 정답이다. 0칸 없음 (최소 1칸).
#       6면 균등: 1~5번 = 1~5칸 · ★주관식 적중(1/6) = 10칸 + 한 번 더. 1회 EV 25/6 = 4.17, 한 번 더 포함 5.00.
#       공용 파워 게이지 7번째 도구 (세기는 연출에만 쓰고, [풀 파워] 85%+ → +2칸은 TurnManager가 붙인다).
class_name ToolPencil
extends BaseJudgmentTool

## 별 면의 번호 (1~5는 숫자 면)
const STAR_FACE: int = 6
const STAR_STEPS: int = 10


func _init() -> void:
	tool_id = &"DICE_PENCIL"
	display_name = "육각 연필 굴리기"


func roll(rng: RandomNumberGenerator) -> RollResult:
	return of_face(rng.randi_range(1, STAR_FACE))


## 윗면으로 결과를 만든다 (시험·연출 공용).
static func of_face(face: int) -> RollResult:
	var star: bool = face == STAR_FACE
	var result: RollResult = RollResult.make(&"DICE_PENCIL", STAR_STEPS if star else face, {"face": face, "star": star})
	result.reroll = star
	return result


static func caption(details: Dictionary, _steps: int) -> String:
	if bool(details.get("star", false)):
		return "★주관식 적중! 한 번 더!"
	return "정답은 %d번!" % int(details.get("face", 1))
