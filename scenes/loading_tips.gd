# File: res://scenes/loading_tips.gd
# Class: class_name LoadingTips
# Role: HANDOFF-096 UX-14: 기다리는 화면의 진행 단계 문구 3개와 돌아가며 보여 줄 한 줄 팁. 첫 화면(web/shell.html)의 표와 같은 내용이다 (tests/ui_ux_laws_test.gd가 대조한다).
class_name LoadingTips
extends RefCounted

const STAGES: Array[String] = ["보드판 펼치는 중...", "주사위 닦는 중...", "사도들 자리 잡는 중..."]
const TIPS: Array[String] = [
	"1~3라운드는 준비 단계! 말끼리 밟아도 잡히지 않아요.",
	"카드는 내 차례 굴리기 전에 1장만 낼 수 있어요.",
	"카드를 보드판 위로 끌어다 놓으면 발동해요.",
	"필살기는 기물마다 게임당 한 번! 아껴 두었다가 쓰세요.",
	"3라운드마다 증강을 골라 기물이나 판정 도구를 바꿔요.",
	"윷말끼리 만나면 업혀서 한 번에 이동해요.",
	"혼자 할 때는 우상단 [1x ▶]로 진행 속도를 높일 수 있어요.",
	"방 코드 5자리만 있으면 친구와 바로 만날 수 있어요.",
]
## 팁이 바뀌는 간격(초).
const ROTATE_SECONDS: float = 4.0


## 받은 비율(0~1)에 맞는 단계 문구. 크기를 모르면(음수) 첫 단계.
static func stage(ratio: float) -> String:
	return STAGES[clampi(int(ratio * STAGES.size()), 0, STAGES.size() - 1)]
