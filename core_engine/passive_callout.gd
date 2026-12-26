# File: res://core_engine/passive_callout.gd
# Class: class_name PassiveCallout
# Role: 기물 고유 능력이 발동했을 때 보드 위 그 말 머리에 띄우는 원인 뱃지 문구 ("[나이트] 함정 관통!").
#       엔진은 GameState.passive_triggered(pawn_id, 키)만 알리고, 화면은 이 표에서 문구를 꺼낸다. 영어·일본어는 translations.csv.
class_name PassiveCallout
extends RefCounted

## 키 -> 한국어 문구 ([기물] 원인!). 길이는 한 줄로 읽히게 짧게.
const TEXTS: Dictionary = {
	&"queen_bonus": "[퀸] 이동 +2칸!",
	&"black_odd": "[흑돌] 홀수 눈금 +1칸!",
	&"nari_bonus": "[나리 승급] 이동 +2칸!",
	&"straight_cha": "[장기:차] 직진 +2칸!",
	&"knight_corner": "[나이트] 코너 도약 +2칸!",
	&"knight_guard": "[나이트] 맹세 방어!",
	&"trpg_level": "[TRPG] 레벨 업!",
	&"straight_rook": "[룩] 직진 +2칸!",
	&"straight_hisha": "[비차] 직진 +2칸!",
	&"straight_ryuo": "[용왕] 직진 +2칸!",
	&"corner_kaku": "[각행] 코너 스침 +2칸!",
	&"corner_ryuma": "[용마] 코너 스침 +3칸!",
	&"bishop_corner": "[비숍] 코너 진입 +1칸!",
	&"po_jump": "[장기:포] 뛰어넘기 +3칸!",
	&"ma_leap": "[장기:마] 빈칸 도약 +2칸!",
	&"sang_leap": "[장기:상] 빈칸 도약 +2칸!",
	&"kart_follow": "[스타 카트] 추가 이동 +2칸!",
	&"ludo_revenge": "[루도 복수자] 복수 질주 +4칸!",
	&"knight_pass": "[나이트] 함정 관통!",
	&"queen_pass": "[퀸] 함정 관통!",
	&"keima_pass": "[계마] 함정 관통!",
	&"kart_immune": "[스타 카트] 함정 면역!",
	&"sweeper_defuse": "[지뢰찾기 공병] 함정 해체!",
	&"checker_slide": "[킹 체커] 스침 처치!",
	&"shield_block": "[백돌] 보호막 방어!",
	&"dog_pad": "[강아지] 특수 발판 스침 카드+1!",
	&"ship_sink": "[증기선] 설치물 파괴!",
	&"car_booster": "[미니카] 부스터 카드+1!",
	&"plane_halfway": "[비행기] 반환점 카드+1!",
	&"plane_warp": "[비행기] 옷장 장거리 워프!",
	&"yut_reroll": "[윷말] 처치 재굴림 +1!",
	&"stack_magnet": "[업기] 옆 칸 아군과 합류!",
	&"melon_grow": "[괴상한 멜론] 함정 냠냠! 커졌다!",
	&"melon_immune": "[괴상한 멜론] 거대 멜론은 함정 무시!",
	&"melon_roll": "[괴상한 멜론] 굴러가며 처치!",
	&"kyui_charge": "[큐이] 함정 카드로 필살기 충전!",
	&"amnesia_block": "[기억상실빔] 사출 면역!",
	&"drift": "[관성 드리프트] 코너 +2칸!",
	&"collect_corotto": "[코롯토] 수집 완료! 주사위 +1!",
	&"collect_chibi": "[치비구루미] 수집 완료! 손패 +1 · 카드 1장!",
	&"jelly_leap": "[젤리 곰] 쫀득 탄력 +2칸!",
	&"jelly_cushion": "[젤리 곰] 말랑 쿠션 방어!",
	&"sugar_coat": "[미니 도넛] 설탕 코팅 방어!",
	&"pudding_aging": "[미니 푸딩] 숙성 중 -1칸",
	&"pudding_awake": "[미니 푸딩] 각성! 이동 +2칸!",
	&"macaron_push": "[마카롱] 아군 +2칸 밀어주기!",
	&"domino_chain": "[도미노 블록] 연쇄 사출!",
	&"ball_bounce": "[탱탱볼] 코너 바운스 +2칸!",
	&"spinner_boost": "[피젯 스피너] 가속!",
	&"spin_card": "[피젯 스피너] 풀 스핀 카드+1!",
	&"lego_follow": "[레고 브릭] 딸깍! +1칸",
	&"erase_trap": "[지우개] 함정 쓱싹! +1칸",
	&"ddakji_flip": "[딱지] 넘겼다! +2칸",
	&"magnet_pull": "[말굽 자석] 착! 아군 합류",
	&"paper_pinned": "[압정] 종이 고정 -3칸",
	&"boomerang_slow": "[사냥 부메랑] 스친 자국 -1칸",
	&"ember_dash": "[캠프파이어] 불씨 폭발!",
	&"acorn_store": "[도토리 주머니] 도토리 저장!",
	&"tent_ward": "[캠핑 텐트] 야영 방어!",
	&"boomerang_graze": "[사냥 부메랑] 스치기 견제!",
}
## 뱃지 테두리 색: 이동 보너스(노랑) / 방어·면역(하늘) / 처치(빨강) / 카드(초록) / 승급·워프(보라).
const COLORS: Dictionary = {
	&"checker_slide": Color("ff6b6b"), &"melon_roll": Color("ff6b6b"), &"melon_immune": Color("74c0fc"), &"melon_grow": Color("8ce99a"), &"kyui_charge": Color("b197fc"), &"amnesia_block": Color("b197fc"),
	&"shield_block": Color("74c0fc"), &"kart_immune": Color("74c0fc"), &"knight_pass": Color("74c0fc"), &"queen_pass": Color("74c0fc"), &"keima_pass": Color("74c0fc"), &"ship_sink": Color("74c0fc"),
	&"dog_pad": Color("8ce99a"), &"car_booster": Color("8ce99a"), &"plane_halfway": Color("8ce99a"), &"sweeper_defuse": Color("8ce99a"), &"yut_reroll": Color("8ce99a"),
	&"plane_warp": Color("b197fc"), &"knight_guard": Color("74c0fc"), &"stack_magnet": Color("b197fc"),
	&"jelly_cushion": Color("74c0fc"), &"sugar_coat": Color("74c0fc"), &"pudding_awake": Color("b197fc"), &"macaron_push": Color("b197fc"),
	&"magnet_pull": Color("b197fc"), &"tent_ward": Color("74c0fc"), &"acorn_store": Color("8ce99a"),
	&"paper_pinned": Color("ff6b6b"), &"boomerang_slow": Color("ff6b6b"), &"boomerang_graze": Color("ff6b6b"),
}


static func text(passive: StringName) -> String:
	return str(TEXTS.get(passive, ""))


static func color(passive: StringName) -> Color:
	return COLORS.get(passive, Color("ffd43b"))
