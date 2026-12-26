# File: res://scenes/sfx.gd
# Class: class_name Sfx
# Role: 효과음·배경음 재생기. 사용자 파일 → 큐레이션 목록 → 기존 파일 → 합성 폴백 순서로 찾는다. 음량·음소거는 GameSession 설정을 따른다.
class_name Sfx
extends RefCounted

const SFX_DIR: String = "res://assets/sfx"
const CURATED = preload("res://assets/sfx/curated/catalog.gd")
const BGM_DIR: String = "res://assets/bgm"
## 사용자가 직접 소리 파일을 넣는 폴더 (assets/ 와 똑같이 이름 규칙으로 찾는다). 파일이 있으면 합성음보다 우선한다.
const USER_SFX_DIR: String = "res://content_trickcal/audio/sfx"
const USER_BGM_DIR: String = "res://content_trickcal/audio/bgm"
const LOBBY_TRACK: StringName = &"lobby_daylife"
const BATTLE_TRACK: StringName = &"battle_monatium_night"
const MIX_RATE: int = 22050
const BUS_SFX: StringName = &"SFX"
const BUS_BGM: StringName = &"BGM"
const BUS_VOICE: StringName = &"Voice"
const VOICE_GAINS = preload("res://assets/sfx/curated/voice_gains.gd")
const POOL_SIZE: int = 12

## 이벤트 -> (설명, 파일 이름에 들어 있으면 쓰는 키워드들). 파일 이름이 이벤트 이름으로 시작하면(예: hop_01.ogg) 그것이 우선이고, 없으면 키워드(Kenney 팩 이름 등)로 찾는다.
const EVENTS: Dictionary = {
	&"cane_snare": ["cane snare", []],
	&"cookie_crack": ["cookie crack", []],
	&"cover_drop": ["cover drop", []],
	&"hack_crack": ["hack crack", []],
	&"hack_window": ["hack window", []],
	&"icecream_reveal": ["icecream reveal", []],
	&"lantern_carve": ["lantern carve", []],
	&"lantern_ignite": ["lantern ignite", []],
	&"monatium_cash_drop": ["monatium cash drop", []],
	&"monatium_cash_reward": ["monatium cash reward", []],
	&"omikuji_draw": ["omikuji draw", []],
	&"penguin_hit": ["penguin hit", []],
	&"penguin_slide": ["penguin slide", []],
	&"pinball_launch": ["pinball launch", []],
	&"pumpkin_pop": ["pumpkin pop", []],
	&"rations_wrap": ["rations wrap", []],
	&"rift_open": ["rift open", []],
	&"rim_chime": ["rim chime", []],
	&"shady_laugh": ["shady laugh", []],
	&"spiky_hide": ["spiky hide", []],
	&"feast_meat": ["feast meat", []],
	&"feast_jackpot": ["feast jackpot", []],
	&"tig_roar": ["tig roar", []],
	&"lupo_snatch": ["lupo snatch", []],
	&"diana_bonk": ["diana bonk", []],
	&"spiky_pop": ["spiky pop", []],
	&"spirit_bomb_burst": ["spirit bomb burst", []],
	&"spirit_orb_gather": ["spirit orb gather", []],
	&"stick_land": ["stick land", []],
	&"top_hit": ["top hit", []],
	&"top_spin": ["top spin", []],
	&"trpg_level": ["trpg level", []],
	&"trpg_parry": ["trpg parry", []],
	&"wrapper_tear": ["wrapper tear", []],
	&"yacht_cup_shake": ["yacht cup shake", []],
	&"croc_tooth_click": ["croc tooth click", []],
	&"croc_bite": ["croc bite", []],
	&"fukubiki_spin": ["fukubiki spin", []],
	&"fukubiki_ball": ["fukubiki ball", []],
	&"fukubiki_bell": ["fukubiki bell", []],
	&"soda_shake": ["soda shake", []],
	&"soda_open": ["soda open", []],
	&"soda_burst": ["soda burst", []],
	&"karaoke_riff": ["karaoke riff", []],
	&"karaoke_count": ["karaoke count", []],
	&"karaoke_100": ["karaoke 100", []],
	&"karaoke_fail": ["karaoke fail", []],
	&"punch_hit": ["punch hit", []],
	&"punch_fault": ["punch fault", []],
	&"pencil_roll": ["pencil roll", []],
	&"claw_motor": ["claw motor", []],
	&"claw_grab": ["claw grab", []],
	&"claw_drop": ["claw drop", []],
	&"claw_slip": ["claw slip", []],
	&"fish_cast": ["fish cast", []],
	&"fish_plop": ["fish plop", []],
	&"fish_reel": ["fish reel", []],
	&"fish_splash": ["fish splash", []],
	&"copy_morph": ["copy morph", []],
	&"rollback_glitch": ["rollback glitch", []],
	&"shadow_poof": ["shadow poof", []],
	&"reverse_flip": ["reverse flip", []],
	&"emp_pulse": ["emp pulse", []],
	&"target_lock": ["target lock", []],
	&"truck_horn": ["truck horn", []],
	&"mimic_chomp": ["mimic chomp", []],

	&"giga_drill_break": ["giga drill break", ["giga-drill-break"]],
	&"giga_drill_rise": ["giga drill rise", ["giga-drill-rise"]],
	&"giga_drill_charge": ["giga drill charge", ["giga-drill-charge"]],
	&"rashomon_deflect": ["rashomon deflect", ["rashomon-deflect"]],
	&"rashomon_slam": ["rashomon slam", ["rashomon-slam"]],
	&"icecream_snap": ["icecream snap", ["icecream-snap"]],
	&"trpg_stealth": ["trpg stealth", ["trpg-stealth"]],
	&"trpg_arrow": ["trpg arrow", ["trpg-arrow"]],
	&"trpg_fireball": ["trpg fireball", ["trpg-fireball"]],
	&"trpg_slash": ["trpg slash", ["trpg-slash"]],
	&"cover_rip": ["cover rip", ["cover-rip"]],
	&"paper_unfold": ["paper unfold", ["paper-unfold"]],
	&"augment_snap": ["finger snap", ["augment-snap"]],
	&"stopwatch_hide": ["blind stopwatch display off", ["stopwatch-hide"]],
	&"mobilize_call": ["mobilize bugle", ["mobilize-call"]],
	&"dart_throw": ["dart throw", ["dart-throw"]],
	&"dart_hit": ["dart hit", ["dart-hit"]],
	&"dart_bull": ["dart bull", ["dart-bull"]],
	&"stock_up": ["stock up", ["stock-up"]],
	&"stock_down": ["stock down", ["stock-down"]],
	&"stock_bull": ["stock bull", ["stock-bull"]],
	&"stock_bear": ["stock bear", ["stock-bear"]],
	&"hammer_swing": ["hammer swing", ["hammer-swing"]],
	&"hammer_hit": ["hammer hit", ["hammer-hit"]],
	&"hammer_success": ["hammer success", ["hammer-success"]],
	&"hammer_break": ["hammer break", ["hammer-break"]],
	&"neuralizer_charge": ["neuralizer charge", ["neuralizer-charge"]],
	&"neuralizer_flash": ["neuralizer flash", ["neuralizer-flash"]],
	&"proton_descend": ["proton descend", ["proton-descend"]],
	&"proton_land": ["proton land", ["proton-land"]],
	&"proton_hum": ["proton hum", ["proton-hum"]],
	&"proton_burn": ["proton burn", ["proton-burn"]],
	&"cucumber_plant": ["cucumber plant", ["cucumber-plant"]],
	&"cucumber_bite": ["cucumber bite", ["cucumber-bite"]],
	&"rolling_body": ["rolling body", ["rolling-body"]],
	&"bounty_mark": ["bounty mark", ["bounty-mark"]],
	&"meddle": ["meddle", ["meddle"]],
	&"law_confirm": ["law confirm", ["law-confirm"]],
	&"magic_draw": ["magic draw", ["magic-draw"]],
	&"magic_complete": ["magic complete", ["magic-complete"]],
	&"ticket_rustle": ["ticket rustle", ["ticket-rustle"]],
	&"ticket_join": ["ticket join", ["ticket-join"]],
	&"trap_embed": ["trap embed", ["trap-embed"]],
	&"hero_impact": ["hero impact", ["hero-impact"]],
	&"casino_win": ["casino win", ["casino-win"]],
	&"die_rain": ["die rain", ["die-rain"]],
	&"pawn_fall": ["pawn fall", ["pawn-fall"]],
	&"sword_cut": ["sword cut", ["sword-cut"]],
	&"sword_plant": ["sword plant", ["sword-plant"]],
	&"hurricane_wind": ["hurricane wind", ["hurricane-wind"]],
	&"race_skid": ["race skid", ["race-skid"]],
	&"result_title": ["result title", ["result-title"]],
	&"result_panel": ["result panel", ["result-panel"]],
	&"page_flip": ["page flip", ["page-flip"]],
	&"report_slam": ["report slam", ["report-slam"]],
	&"rail_lay": ["기관차 레일 금속 연결", ["rail-lay"]],
	&"train_chug": ["기관차 가속 구동음", ["train-chug"]],
	&"train_whistle": ["기관차 출발 기적", ["train-whistle"]],
	&"chain_pull": ["연대책임 사슬 당기기", ["chain-pull"]],
	&"chain_lock": ["연대책임 자물쇠 결속", ["chain-lock"]],
	&"bakery_door": ["빵집 문 열기", ["bakery-door"]],
	&"bakery_rummage": ["빵집 안 우당탕 소동", ["bakery-rummage"]],
	&"cutin_slash": ["도적단 컷인 날카로운 베기", ["cutin-slash"]],
	&"pinball_hit": ["핀볼 쇠구슬 금속 범퍼 충돌", ["pinball-hit"]],
	&"ui_click": ["버튼 클릭", ["click", "button", "select", "tap"]],
	&"notice_open": ["공지사항 열기 (짧은 상승 팝)", ["notice-open"]],
	&"notice_close": ["공지사항 닫기 (짧은 하강 팝)", ["notice-close"]],
	&"hop": ["말 점프 착지 (톡)", ["chip-lay", "chips-stack", "card-place", "place"]],
	&"slam": ["내리찍기 (잡을 때 쾅)", ["impact", "thud", "slam", "chips-collide"]],
	&"launch": ["잡힌 말 장외 홈런·점프 코너 비행 (위로 솟는 소리)", ["whoosh", "swoosh", "phase-jump", "slide"]],
	&"rocket": ["리벤지 부스터 로켓 출격 (분사 화염)", ["rocket", "thruster"]],
	&"warp": ["옷장 포탈 워프 (빨려 들어감)", ["warp", "portal", "phaser-down"]],
	&"trap_set": ["은신 함정 설치 (조용한 걸쇠)", ["trap-set", "latch"]],
	&"thud": ["출발선에 쿵 떨어짐", ["thud", "chips-handle", "place"]],
	&"dice_roll": ["주사위·친치로 굴림", ["dice-throw", "die-throw", "dice"]],
	&"roll_other": ["기타 도구 보조 넘김음", ["card-fan", "shuffle"]],
	&"card_pick": ["카드 집어 듦", ["card-fan", "card-slide", "card-shove"]],
	&"card_throw": ["카드 던짐", ["card-shove", "card-slide", "whoosh"]],
	&"card_get": ["카드 획득·드로우", ["card-place", "card-fan"]],
	&"card_impact": ["카드 발동 임팩트", ["card-place", "impact", "thud"]],
	&"halli_bell": ["할리갈리 데스벨 (딩!)", ["halli-bell"]],
	&"mahjong_tap": ["마작패 단단한 착지 (탁)", ["mahjong-tap", "tile-clack"]],
	&"yut_clack": ["나무 윷가락 착지 (따닥)", ["yut-clack", "wood-clack"]],
	&"yut_toss": ["네 윷가락을 함께 던지는 바람", ["yut-toss"]],
	&"toy_click": ["장난감 총 빈 약실 (찰칵)", ["toy-click"]],
	&"toy_party_pop": ["스프링 깃발과 색종이 폭죽 (뿅)", ["toy-party-pop"]],
	&"slot_spin": ["슬롯 릴 회전 기계음", ["slot-spin"]],
	&"slot_stop": ["슬롯 릴 정지 (철컥)", ["slot-stop"]],
	&"roulette_tick": ["룰렛 포인터 눈금 클릭", ["roulette-tick"]],
	&"roulette_stop": ["룰렛 정착", ["roulette-stop"]],
	&"augment_show": ["증강 카드 등장", ["card-fan", "card-shuffle", "shuffle"]],
	&"augment_pick": ["증강 선택", ["card-place", "select", "click"]],
	&"law": ["새 교칙 찍힘", ["impact", "stamp", "thud", "chips-collide"]],
	&"law_drop": ["오래된 교칙 밀려남", ["whoosh", "slide"]],
	&"promote": ["승급 반짝임", ["sparkle", "magic", "chime", "powerup"]],
	&"charge": ["돌진 차징", ["charge", "whoosh"]],
	&"dash": ["부스터 발판·처치 컷인 돌진", ["dash", "whoosh", "swoosh", "shot"]],
	&"shot": ["뱅! 장난감 총 발사", ["shot", "gun", "laser"]],
	&"good": ["좋은 일 (나이스/골인)", ["win", "coin", "chime", "success"]],
	&"achievement_unlock": ["도전과제 달성 전용 차임 (1.4.0)", ["chime", "success", "coin"]],
	&"bad": ["나쁜 일 (억까/으악)", ["lose", "fail", "buzz", "error"]],
	&"game_start": ["GAME START 배너", ["start", "fanfare", "impact"]],
	&"win": ["승리", ["win", "fanfare", "victory"]],
	&"trap": ["함정 발동 (경보·폭발)", ["explosion", "alarm", "trap"]],
	&"ui_hover": ["버튼에 올림", ["hover"]],
	&"turn_start": ["[OO 차례] 배너", ["turn-start"]],
	&"round_start": ["[N라운드 시작!] 배너", ["round-start"]],
	&"review_open": ["증강 확인 창 열림", ["review-open"]],
	&"review_confirm": ["증강 [확인] 누름", ["review-confirm"]],
	&"attack_alert": ["공격 카드 발동! 경보", ["attack-alert"]],
	&"trap_hidden": ["비밀 함정 설치 알림", ["trap-hidden"]],
	&"build_hotel": ["호텔 건물이 솟아오름", ["build-hotel"]],
	&"build_mine": ["필살기 지뢰 설치", ["build-mine"]],
	&"revenge_ignite": ["리벤지 부스터 불꽃 점화", ["revenge-ignite"]],
	&"tempo_warning": ["템포 업 경고", ["tempo-warning"]],
	&"emote_pop": ["이모트 말풍선", ["emote-pop"]],
	&"timer_tick": ["제한 시간 임박 (째깍)", ["timer-tick"]],
	&"timeout": ["시간 초과·강제 턴 패스", ["timeout"]],
	&"graduate": ["특수 승리·순위 확정", ["graduate"]],
	&"podium": ["결과 시상대 등장", ["podium"]],
}

## 기획서의 사운드 이름 -> 실제 이벤트 이름 (어느 이름으로 불러도 같은 소리가 난다).
const ALIASES: Dictionary = {
	&"pawn_step": &"hop", &"pawn_capture": &"slam", &"card_slam": &"card_impact", &"trap_trigger": &"trap",
	&"skill_ult": &"promote", &"law_enact": &"law", &"fanfare_win": &"win", &"dice_charge": &"charge",
}

## 파일이 없는 이벤트를 코드로 합성하는 방법. 마디(segment)마다 [시작초, 길이초, 시작Hz, 끝Hz, 파형, 음량, 잡음비율(0~1)] 이고,
## 파형은 sine/tri/square/noise. 소리 크기는 마디 안에서 지수로 줄어든다 (decay는 클수록 빨리 사라짐).
const SYNTH: Dictionary = {
	&"croc_tooth_click": [[0, 0.055, 850, 430, "tri", 0.32, 0.2, 7]],
	&"croc_bite": [[0, 0.06, 0, 0, "noise", 0.5, 1, 5], [0, 0.18, 140, 55, "tri", 0.4, 0.2, 6]],
	&"fukubiki_spin": [[0.0, 0.028, 650, 260, "tri", 0.22, 0.45, 7], [0.045, 0.028, 720, 260, "tri", 0.22, 0.45, 7], [0.09, 0.028, 790, 260, "tri", 0.22, 0.45, 7], [0.135, 0.028, 860, 260, "tri", 0.22, 0.45, 7]],
	&"fukubiki_ball": [[0, 0.065, 1300, 550, "tri", 0.26, 0.15, 7], [0.075, 0.06, 880, 440, "tri", 0.18, 0.1, 7]],
	&"fukubiki_bell": [[0, 0.25, 1200, 1200, "sine", 0.3, 0, 5], [0, 0.2, 2890, 2890, "sine", 0.12, 0, 6]],
	&"soda_shake": [[0.0, 0.065, 0, 0, "noise", 0.25, 1, 5], [0.075, 0.065, 0, 0, "noise", 0.25, 1, 5], [0.15, 0.065, 0, 0, "noise", 0.25, 1, 5]],
	&"soda_open": [[0, 0.025, 2200, 750, "tri", 0.3, 0.3, 8], [0.025, 0.3, 0, 0, "noise", 0.25, 1, 5]],
	&"soda_burst": [[0, 0.12, 210, 55, "sine", 0.4, 0.1, 6], [0, 0.4, 0, 0, "noise", 0.4, 1, 5], [0.12, 0.23, 0, 0, "noise", 0.25, 1, 5]],
	&"karaoke_riff": [[0.0, 0.14, 330, 330, "tri", 0.18, 0, 2], [0.1, 0.14, 392, 392, "tri", 0.18, 0, 2], [0.2, 0.14, 440, 440, "tri", 0.18, 0, 2], [0.30000000000000004, 0.14, 523, 523, "tri", 0.18, 0, 2]],
	&"karaoke_count": [[0.0, 0.035, 600, 600, "sine", 0.18, 0, 4], [0.085, 0.035, 665, 665, "sine", 0.18, 0, 4], [0.17, 0.035, 730, 730, "sine", 0.18, 0, 4], [0.255, 0.035, 795, 795, "sine", 0.18, 0, 4], [0.34, 0.035, 860, 860, "sine", 0.18, 0, 4], [0.42500000000000004, 0.035, 925, 925, "sine", 0.18, 0, 4], [0.51, 0.035, 990, 990, "sine", 0.18, 0, 4]],
	&"karaoke_100": [[0.0, 0.22, 523, 523, "tri", 0.18, 0, 3], [0.1, 0.22, 659, 659, "tri", 0.18, 0, 3], [0.2, 0.22, 784, 784, "tri", 0.18, 0, 3], [0.30000000000000004, 0.22, 1046, 1046, "tri", 0.18, 0, 3]],
	&"karaoke_fail": [[0, 0.2, 392, 330, "tri", 0.2, 0, 4], [0.18, 0.23, 294, 220, "tri", 0.2, 0, 4]],
	&"punch_hit": [[0, 0.18, 135, 45, "sine", 0.5, 0, 7], [0, 0.055, 0, 0, "noise", 0.4, 1, 5]],
	&"punch_fault": [[0, 0.04, 0, 0, "noise", 0.25, 1, 5], [0.08, 0.025, 0, 0, "noise", 0.25, 1, 5], [0.15, 0.065, 0, 0, "noise", 0.25, 1, 5], [0.28, 0.03, 0, 0, "noise", 0.25, 1, 5], [0.34, 0.06, 0, 0, "noise", 0.25, 1, 5]],
	&"copy_morph": [[0, 0.23, 420, 1100, "sine", 0.25, 0, 4], [0.06, 0.23, 630, 1650, "sine", 0.15, 0, 4]],
	&"rollback_glitch": [[0.0, 0.04, 1200, 350, "square", 0.12, 0.35, 6], [0.06, 0.04, 1040, 350, "square", 0.12, 0.35, 6], [0.12, 0.04, 880, 350, "square", 0.12, 0.35, 6], [0.18, 0.04, 720, 350, "square", 0.12, 0.35, 6], [0.24, 0.04, 560, 350, "square", 0.12, 0.35, 6]],
	&"shadow_poof": [[0, 0.19, 0, 0, "noise", 0.3, 1, 5], [0, 0.2, 220, 80, "sine", 0.25, 0, 4]],
	&"reverse_flip": [[0, 0.1, 0, 0, "noise", 0.18, 1, 5], [0.05, 0.08, 800, 260, "tri", 0.26, 0.1, 6]],
	&"emp_pulse": [[0, 0.3, 1500, 100, "sine", 0.2, 0.3, 3], [0.04, 0.16, 0, 0, "noise", 0.2, 1, 5]],
	&"target_lock": [[0, 0.07, 880, 880, "sine", 0.2, 0, 4], [0.11, 0.1, 1320, 1320, "sine", 0.2, 0, 4]],
	&"truck_horn": [[0, 0.3, 220, 220, "tri", 0.24, 0, 4], [0, 0.3, 277, 277, "tri", 0.16, 0, 4]],
	&"mimic_chomp": [[0, 0.055, 0, 0, "noise", 0.35, 1, 5], [0, 0.18, 250, 70, "tri", 0.32, 0.1, 6]],

	&"augment_snap": [[0.0,0.025,1400,400,"tri",0.36,0.5,9.0],[0.002,0.055,0,0,"noise",0.33,1.0,8.0]],
	&"stopwatch_hide": [[0.0,0.065,920,460,"sine",0.25,0.0,5.0]],
	&"mobilize_call": [[0.0,0.14,392,392,"tri",0.24,0.04,1.0],[0.15,0.14,523,523,"tri",0.23,0.04,1.0],[0.30,0.25,659,659,"tri",0.22,0.04,2.0]],
	&"paper_unfold": [[0.0,0.13,0.0,0.0,"noise",0.28,1.0,3.0],[0.04,0.09,1050.0,620.0,"tri",0.10,0.7,5.0]],
	&"wrapper_tear": [[0.0,0.18,0.0,0.0,"noise",0.36,1.0,4.0],[0.025,0.065,2100.0,950.0,"tri",0.13,0.7,6.0]],
	&"cookie_crack": [[0.0,0.035,0.0,0.0,"noise",0.56,1.0,8.0],[0.003,0.065,1350.0,410.0,"tri",0.28,0.5,7.0],[0.055,0.045,0.0,0.0,"noise",0.20,1.0,7.0]],
	&"stick_land": [[0.0,0.025,1700.0,730.0,"tri",0.25,0.2,7.0],[0.002,0.065,320.0,160.0,"sine",0.26,0.0,7.0]],
	&"pinball_launch": [[0.0,0.12,180.0,460.0,"tri",0.22,0.25,2.0],[0.15,0.08,900.0,180.0,"tri",0.40,0.1,6.0]],
	# 정령 원기옥 (HANDOFF-015): 빛방울이 핵에 합류하는 맑은 상승 차징 톤 / 착탄 저음 충격파 + 시안 잔향
	## 야추 컵 흔들기 (HANDOFF-017): 컵 안에서 주사위가 딸그락거리는 짧은 부딪힘 여러 번 (0~0.34초).
	&"yacht_cup_shake": [[0.0, 0.035, 1450, 820, "tri", 0.34, 0.55, 6.0], [0.05, 0.03, 1900, 1100, "tri", 0.28, 0.6, 6.5], [0.09, 0.04, 1250, 700, "tri", 0.32, 0.5, 6.0], [0.15, 0.03, 2100, 1200, "tri", 0.26, 0.6, 6.5], [0.19, 0.035, 1600, 900, "tri", 0.30, 0.55, 6.0], [0.25, 0.03, 1800, 1000, "tri", 0.27, 0.6, 6.5], [0.29, 0.04, 1350, 760, "tri", 0.30, 0.5, 6.0], [0.0, 0.34, 210, 160, "sine", 0.12, 0.2, 1.5]],
	## 유령 늪 (1.4.0, V1_4 9.1): 호박 수확 톡 · 스피키 깜짝 · 스피키 숨기 · 차원문 열림 · 셰이디 웃음 · 림 종소리 · 잭 오 랜턴 합류·점화·폭발
	&"pumpkin_pop": [[0.0, 0.09, 520, 260, "sine", 0.55, 0.0, 4.0], [0.02, 0.07, 1300, 900, "tri", 0.22, 0.2, 5.0]],
	## 판정 도구 3종 (1.5.0): 연필 모서리 톡 · 크레인 모터 · 집게 철컥 · 인형 톡 · 집게 풀림 툭 · 낚싯대 휙 · 찌 풍덩 · 릴 드르륵 · 첨벙
	&"pencil_roll": [[0.0, 0.030, 980, 520, "tri", 0.40, 0.35, 7.0], [0.002, 0.045, 420, 260, "sine", 0.26, 0.0, 6.0]],
	&"claw_motor": [[0.0, 0.46, 118, 150, "square", 0.10, 0.12, 1.0], [0.0, 0.46, 236, 300, "tri", 0.12, 0.10, 1.0]],
	&"claw_grab": [[0.0, 0.035, 1700, 760, "tri", 0.34, 0.5, 7.0], [0.055, 0.05, 1150, 420, "tri", 0.36, 0.45, 7.0]],
	&"claw_drop": [[0.0, 0.12, 300, 120, "sine", 0.55, 0.0, 5.0], [0.09, 0.09, 380, 190, "sine", 0.28, 0.0, 5.0]],
	&"claw_slip": [[0.0, 0.04, 1500, 500, "tri", 0.30, 0.5, 7.0], [0.05, 0.26, 640, 210, "sine", 0.30, 0.0, 2.5], [0.30, 0.10, 180, 80, "sine", 0.46, 0.0, 5.0]],
	&"fish_cast": [[0.0, 0.22, 0, 0, "noise", 0.26, 1.0, 3.0], [0.0, 0.20, 420, 980, "sine", 0.10, 0.0, 2.0]],
	&"fish_plop": [[0.0, 0.11, 340, 820, "sine", 0.46, 0.0, 4.0], [0.03, 0.09, 0, 0, "noise", 0.18, 1.0, 5.0]],
	&"fish_reel": [[0.0, 0.025, 1500, 900, "tri", 0.24, 0.5, 6.0], [0.06, 0.025, 1540, 900, "tri", 0.24, 0.5, 6.0], [0.12, 0.025, 1580, 900, "tri", 0.24, 0.5, 6.0], [0.18, 0.025, 1620, 900, "tri", 0.24, 0.5, 6.0], [0.24, 0.025, 1660, 900, "tri", 0.24, 0.5, 6.0], [0.30, 0.025, 1700, 900, "tri", 0.24, 0.5, 6.0]],
	&"fish_splash": [[0.0, 0.34, 0, 0, "noise", 0.42, 1.0, 4.0], [0.0, 0.14, 260, 700, "sine", 0.34, 0.0, 4.0], [0.12, 0.10, 480, 980, "sine", 0.18, 0.0, 5.0]],
	## 수인 숲 (1.5.0): 고기 툭 · 잔칫상 대박 팡파르 · 티그 포효 · 루포 낚아채기 · 디아나 꿀밤
	&"feast_meat": [[0.0, 0.10, 240, 90, "sine", 0.60, 0.0, 4.0], [0.01, 0.06, 0, 0, "noise", 0.18, 1.0, 6.0]],
	&"feast_jackpot": [[0.0, 0.12, 784, 784, "tri", 0.34, 0.0, 3.0], [0.10, 0.12, 988, 988, "tri", 0.34, 0.0, 3.0], [0.20, 0.14, 1175, 1175, "tri", 0.34, 0.0, 3.0], [0.32, 0.40, 1568, 1568, "tri", 0.36, 0.0, 2.4], [0.32, 0.40, 784, 784, "sine", 0.24, 0.0, 2.4]],
	&"tig_roar": [[0.0, 0.42, 190, 95, "square", 0.26, 0.5, 2.0], [0.02, 0.36, 0, 0, "noise", 0.22, 1.0, 2.4]],
	&"lupo_snatch": [[0.0, 0.12, 620, 1500, "tri", 0.30, 0.1, 3.0], [0.14, 0.07, 1700, 1200, "square", 0.18, 0.1, 5.0], [0.23, 0.07, 1500, 1000, "square", 0.16, 0.1, 5.0]],
	&"diana_bonk": [[0.0, 0.16, 210, 70, "sine", 0.75, 0.0, 3.5], [0.0, 0.05, 1400, 600, "tri", 0.34, 0.3, 6.0], [0.06, 0.26, 1250, 1180, "sine", 0.16, 0.0, 3.0]],
	&"spiky_pop": [[0.0, 0.06, 900, 1800, "square", 0.32, 0.3, 4.0], [0.05, 0.12, 1700, 2400, "tri", 0.30, 0.1, 3.5], [0.14, 0.18, 2400, 1500, "sine", 0.26, 0.0, 3.0]],
	&"spiky_hide": [[0.0, 0.10, 700, 420, "tri", 0.30, 0.5, 4.0], [0.10, 0.10, 640, 380, "tri", 0.26, 0.5, 4.0], [0.20, 0.10, 580, 340, "tri", 0.22, 0.5, 4.0]],
	&"rift_open": [[0.0, 0.32, 180, 620, "sine", 0.45, 0.15, 2.0], [0.04, 0.30, 360, 1240, "tri", 0.22, 0.1, 2.5]],
	&"shady_laugh": [[0.0, 0.08, 420, 380, "square", 0.24, 0.1, 5.0], [0.10, 0.08, 400, 360, "square", 0.22, 0.1, 5.0], [0.20, 0.08, 380, 330, "square", 0.20, 0.1, 5.0], [0.30, 0.14, 300, 200, "square", 0.18, 0.1, 4.0]],
	&"rim_chime": [[0.0, 0.30, 1568, 1568, "sine", 0.36, 0.0, 3.0], [0.08, 0.34, 2093, 2093, "sine", 0.28, 0.0, 3.0], [0.16, 0.40, 2637, 2637, "sine", 0.22, 0.0, 3.0]],
	&"pumpkin_gather": [[0.0, 0.10, 380, 640, "sine", 0.40, 0.0, 3.5], [0.03, 0.08, 1100, 1500, "tri", 0.18, 0.1, 4.0]],
	&"giga_drill_charge": [[0.0, 0.88, 110, 480, "tri", 0.20, 0.15, 2.0], [0.04, 0.80, 220, 740, "sine", 0.12, 0.0, 2.0]],
	&"giga_drill_rise": [[0.0, 0.45, 320, 1250, "tri", 0.26, 0.25, 3.0], [0.02, 0.36, 0, 0, "noise", 0.17, 1.0, 4.0]],
	&"giga_drill_break": [[0.0, 0.25, 95, 38, "sine", 0.45, 0.0, 3.5], [0.0, 0.28, 0, 0, "noise", 0.30, 1.0, 5.0]],
	&"rashomon_slam": [[0.0, 0.18, 78, 34, "sine", 0.65, 0.0, 4.0], [0.005, 0.10, 0, 0, "noise", 0.23, 1.0, 6.0]],
	&"rashomon_deflect": [[0.0, 0.19, 1900, 700, "tri", 0.25, 0.2, 4.0], [0.02, 0.22, 0, 0, "noise", 0.19, 1.0, 5.0]],
	&"lantern_carve": [[0.0, 0.13, 0, 0, "noise", 0.24, 1.0, 4.5], [0.02, 0.10, 620, 210, "tri", 0.13, 0.2, 4.0]],
	&"lantern_ignite": [[0.0, 0.36, 90, 160, "sine", 0.45, 0.6, 2.0], [0.0, 0.30, 0, 0, "noise", 0.30, 1.0, 3.0]],
	&"lantern_burst": [[0.0, 0.42, 130, 46, "sine", 0.80, 0.15, 2.5], [0.0, 0.26, 0, 0, "noise", 0.42, 1.0, 4.0], [0.06, 0.48, 1800, 1300, "tri", 0.20, 0.05, 2.5]],
	&"spirit_orb_gather": [[0.0, 0.16, 520, 1040, "sine", 0.42, 0.0, 3.0], [0.04, 0.18, 1560, 2080, "tri", 0.22, 0.1, 3.5], [0.10, 0.14, 2350, 2640, "sine", 0.16, 0.0, 4.0]],
	&"spirit_bomb_burst": [[0.0, 0.42, 140, 48, "sine", 0.80, 0.15, 2.5], [0.0, 0.25, 0, 0, "noise", 0.45, 1.0, 4.0], [0.06, 0.50, 2200, 1500, "tri", 0.20, 0.05, 2.5], [0.12, 0.40, 2960, 2600, "sine", 0.14, 0.0, 2.2]],
	&"monatium_cash_drop": [[0.0, 0.10, 280, 95, "sine", 0.67, 0.0, 4], [0.005, 0.085, 1050, 430, "tri", 0.43, 0.69, 4.5]],
	&"monatium_cash_reward": [[0.0, 0.14, 1660, 1300, "tri", 0.44, 0.0, 3.5], [0.07, 0.17, 2093, 2093, "sine", 0.40, 0.0, 3.0], [0.14, 0.28, 2637, 2637, "sine", 0.39, 0.0, 3.3], [0.23, 0.16, 1820, 1660, "tri", 0.24, 0.0, 4.5], [0.31, 0.11, 2260, 1980, "sine", 0.26, 0.0, 4.1]],
	&"penguin_slide": [[0, 0.12, 440, 970, "tri", 0.37, 0.26, 2], [0.08, 0.21, 1160, 480, "tri", 0.43, 0.51, 2.5]],
	&"penguin_hit": [[0, 0.075, 285, 114, "sine", 0.65, 0, 4], [0, 0.12, 1550, 350, "tri", 0.43, 0.54, 5]],
	&"cover_drop": [[0, 0.1, 180, 88, "sine", 0.72, 0, 4], [0, 0.08, 630, 330, "tri", 0.53, 0.35, 5], [0.055, 0.06, 460, 280, "tri", 0.24, 0.43, 5]],
	&"cover_rip": [[0, 0.11, 820, 260, "tri", 0.68, 0.52, 3], [0.036, 0.067, 1520, 780, "tri", 0.4, 0.68, 5], [0.081, 0.1, 310, 85, "sine", 0.49, 0, 4]],
	&"rations_wrap": [[0, 0.076, 1800, 670, "tri", 0.47, 0.72, 4], [0.052, 0.06, 1150, 530, "tri", 0.5, 0.75, 5], [0.093, 0.1, 760, 1050, "sine", 0.3, 0, 4]],
	&"cane_snare": [[0, 0.1, 690, 180, "tri", 0.52, 0.24, 3], [0.055, 0.1, 240, 125, "sine", 0.5, 0, 5], [0.064, 0.06, 960, 680, "tri", 0.46, 0.56, 5]],
	&"top_spin": [[0, 0.27, 850, 325, "tri", 0.38, 0.34, 2.7], [0.013, 0.2, 1180, 550, "sine", 0.2, 0, 4]],
	&"top_hit": [[0, 0.055, 1880, 710, "tri", 0.47, 0.15, 5], [0.009, 0.11, 310, 125, "sine", 0.53, 0, 4]],
	&"hack_crack": [[0, 0.048, 790, 490, "square", 0.34, 0.2, 2], [0.06, 0.041, 890, 430, "square", 0.29, 0.18, 2], [0.102, 0.12, 400, 136, "tri", 0.49, 0.4, 3.5]],
	&"hack_window": [[0, 0.115, 523, 523, "tri", 0.44, 0, 3], [0.086, 0.18, 349, 349, "tri", 0.42, 0, 3]],
	&"trpg_slash": [[0, 0.15, 1490, 325, "tri", 0.52, 0.58, 2.9], [0.05, 0.2, 1020, 620, "sine", 0.34, 0, 4], [0.055, 0.12, 210, 84, "sine", 0.43, 0, 4]],
	&"trpg_fireball": [[0, 0.22, 160, 450, "tri", 0.46, 0.25, 1.4], [0.145, 0.21, 132, 48, "sine", 0.7, 0, 3], [0.145, 0.19, 0, 0, "noise", 0.43, 1, 4]],
	&"trpg_arrow": [[0, 0.041, 940, 530, "tri", 0.64, 0.12, 5], [0.037, 0.14, 1830, 720, "sine", 0.41, 0.1, 3], [0.135, 0.105, 600, 315, "tri", 0.36, 0.28, 5]],
	&"trpg_stealth": [[0, 0.21, 480, 126, "tri", 0.41, 0.31, 2.2], [0.05, 0.23, 784, 522, "sine", 0.24, 0, 3]],
	&"trpg_parry": [[0.0, 0.047, 1500, 770, "tri", 0.49, 0.25, 5], [0.033, 0.14, 930, 510, "sine", 0.32, 0.0, 4]],
	&"trpg_level": [[0, 0.11, 659, 659, "sine", 0.47, 0, 3], [0.067, 0.12, 880, 880, "tri", 0.42, 0, 3], [0.145, 0.22, 1319, 1319, "sine", 0.5, 0, 3], [0.15, 0.14, 1760, 1760, "sine", 0.17, 0, 4]],
	&"omikuji_draw": [[0, 0.1, 550, 290, "tri", 0.54, 0.2, 4], [0.045, 0.073, 1000, 640, "tri", 0.4, 0.38, 4]],
	&"icecream_snap": [[0, 0.063, 2100, 780, "tri", 0.46, 0.69, 5], [0.015, 0.09, 370, 125, "sine", 0.58, 0, 4], [0.069, 0.066, 1060, 490, "tri", 0.29, 0.6, 4]],
	&"icecream_reveal": [[0, 0.095, 720, 1050, "sine", 0.46, 0, 4], [0.06, 0.095, 1320, 1568, "sine", 0.33, 0, 4]],
	&"ui_click": [[0.0, 0.05, 800.0, 1200.0, "sine", 0.6, 0.0, 5.0]],
	&"ui_hover": [[0.0, 0.03, 1000.0, 1300.0, "sine", 0.25, 0.0, 6.0]],
	&"charge": [[0.0, 0.35, 300.0, 1100.0, "tri", 0.45, 0.05, 1.2]],
	&"neuralizer_charge": [[0.0,1.27,420.0,1480.0,"sine",0.30,0.0,0.05],[0.0,1.27,840.0,2960.0,"sine",0.025,0.0,0.05]],
	&"dice_roll": [[0.0, 0.03, 1800.0, 900.0, "square", 0.35, 0.5, 6.0], [0.07, 0.03, 1500.0, 800.0, "square", 0.35, 0.5, 6.0], [0.13, 0.03, 2000.0, 1000.0, "square", 0.35, 0.5, 6.0], [0.2, 0.03, 1600.0, 900.0, "square", 0.3, 0.5, 6.0], [0.28, 0.04, 1900.0, 700.0, "square", 0.3, 0.5, 6.0]],
	&"roll_other": [[0.0, 0.03, 1400.0, 700.0, "square", 0.3, 0.6, 6.0], [0.09, 0.03, 1700.0, 800.0, "square", 0.3, 0.6, 6.0], [0.17, 0.04, 1500.0, 700.0, "square", 0.3, 0.6, 6.0]],
	&"hop": [[0.0, 0.1, 300.0, 650.0, "sine", 0.65, 0.0, 3.0]],
	&"slam": [[0.0, 0.25, 150.0, 40.0, "sine", 0.9, 0.0, 4.0], [0.0, 0.18, 0.0, 0.0, "noise", 0.6, 1.0, 7.0]],
	&"thud": [[0.0, 0.16, 110.0, 45.0, "sine", 0.85, 0.0, 5.0]],
	# Fast hard-resin click plus a short table-body resonance; separate from paper/card SFX.
	&"mahjong_tap": [[0.0,0.024,2700.0,1650.0,"tri",0.60,0.22,9.0], [0.0,0.014,0.0,0.0,"noise",0.32,1.0,9.0], [0.002,0.075,620.0,270.0,"sine",0.67,0.0,6.5], [0.005,0.095,185.0,120.0,"sine",0.21,0.0,7.0]],
	&"yut_clack": [[0.0,0.018,1700.0,950.0,"tri",0.42,0.18,8.0], [0.001,0.082,460.0,235.0,"sine",0.76,0.0,6.5], [0.003,0.058,820.0,590.0,"sine",0.20,0.0,8.0], [0.0,0.012,0.0,0.0,"noise",0.22,1.0,9.0]],
	&"yut_toss": [[0.0,0.20,360.0,650.0,"tri",0.11,0.85,3.2]],
	&"toy_click": [[0.0,0.020,1300.0,800.0,"tri",0.42,0.10,8.0],[0.002,0.045,330.0,190.0,"sine",0.35,0.0,8.0]],
	&"toy_party_pop": [[0.0,0.025,0.0,0.0,"noise",0.10,1.0,9.0],[0.0,0.13,350.0,460.0,"tri",0.24,0.0,2.0],[0.10,0.13,466.0,466.0,"tri",0.22,0.0,2.0],[0.20,0.15,587.0,587.0,"tri",0.22,0.0,2.0],[0.32,0.34,698.0,660.0,"tri",0.25,0.0,3.0],[0.32,0.32,349.0,330.0,"sine",0.17,0.0,3.0]],
	&"slot_spin": [[0.0,0.17,130.0,140.0,"tri",0.18,0.35,0.5]],
	&"slot_stop": [[0.0,0.018,1600.0,700.0,"tri",0.35,0.22,8.0],[0.002,0.075,240.0,110.0,"sine",0.65,0.0,8.0]],
	&"roulette_tick": [[0.0,0.017,2500.0,1200.0,"tri",0.48,0.10,8.0],[0.001,0.032,700.0,430.0,"sine",0.30,0.0,7.0]],
	&"roulette_stop": [[0.0,0.045,640.0,290.0,"tri",0.44,0.08,7.0],[0.008,0.085,290.0,180.0,"sine",0.50,0.0,8.0]],
	&"card_impact": [[0.0, 0.2, 240.0, 90.0, "square", 0.45, 0.2, 5.0], [0.0, 0.12, 0.0, 0.0, "noise", 0.45, 1.0, 8.0]],
	&"card_throw": [[0.0, 0.16, 500.0, 1000.0, "tri", 0.25, 0.7, 3.5]],
	&"card_pick": [[0.0, 0.06, 500.0, 760.0, "sine", 0.5, 0.0, 5.0]],
	&"card_get": [[0.0, 0.05, 520.0, 780.0, "sine", 0.5, 0.0, 4.0], [0.05, 0.08, 780.0, 1040.0, "sine", 0.5, 0.0, 4.0]],
	&"augment_show": [[0.0, 0.18, 400.0, 900.0, "tri", 0.35, 0.15, 3.0]],
	&"augment_pick": [[0.0, 0.07, 660.0, 880.0, "sine", 0.5, 0.0, 4.0], [0.07, 0.12, 880.0, 1320.0, "sine", 0.5, 0.0, 4.0]],
	&"trap": [[0.0, 0.14, 880.0, 880.0, "square", 0.35, 0.0, 2.0], [0.14, 0.14, 620.0, 620.0, "square", 0.35, 0.0, 2.0], [0.0, 0.3, 0.0, 0.0, "noise", 0.55, 1.0, 5.0]],
	&"shot": [[0.0, 0.12, 900.0, 200.0, "square", 0.45, 0.4, 6.0], [0.0, 0.1, 0.0, 0.0, "noise", 0.5, 1.0, 8.0]],
	&"dash": [[0.0, 0.22, 400.0, 1500.0, "tri", 0.3, 0.7, 3.0]],
	&"launch": [[0.0, 0.25, 1400.0, 300.0, "tri", 0.3, 0.7, 3.0]],
	&"promote": [[0.0, 0.14, 660.0, 660.0, "sine", 0.5, 0.0, 3.0], [0.09, 0.14, 880.0, 880.0, "sine", 0.5, 0.0, 3.0], [0.18, 0.3, 1320.0, 1320.0, "sine", 0.5, 0.0, 3.0]],
	&"law": [[0.0, 0.28, 130.0, 55.0, "sine", 0.95, 0.0, 4.0], [0.0, 0.06, 0.0, 0.0, "noise", 0.55, 1.0, 12.0]],
	&"law_drop": [[0.0, 0.22, 900.0, 250.0, "tri", 0.3, 0.7, 4.0]],
	&"good": [[0.0, 0.1, 523.0, 523.0, "sine", 0.5, 0.0, 3.0], [0.09, 0.1, 659.0, 659.0, "sine", 0.5, 0.0, 3.0], [0.18, 0.24, 784.0, 784.0, "sine", 0.5, 0.0, 3.0]],
	&"achievement_unlock": [[0.0, 0.12, 784.0, 784.0, "sine", 0.45, 0.0, 3.0], [0.11, 0.3, 1047.0, 1047.0, "sine", 0.45, 0.0, 3.0]],
	&"bad": [[0.0, 0.14, 392.0, 392.0, "tri", 0.5, 0.0, 3.0], [0.13, 0.3, 311.0, 247.0, "tri", 0.5, 0.0, 3.0]],
	&"game_start": [[0.0, 0.12, 392.0, 392.0, "square", 0.3, 0.0, 2.0], [0.12, 0.12, 523.0, 523.0, "square", 0.3, 0.0, 2.0], [0.24, 0.45, 784.0, 784.0, "square", 0.3, 0.0, 2.0], [0.0, 0.2, 100.0, 50.0, "sine", 0.7, 0.0, 4.0]],
	&"win": [[0.0, 0.16, 523.0, 523.0, "sine", 0.5, 0.0, 2.0], [0.16, 0.16, 659.0, 659.0, "sine", 0.5, 0.0, 2.0], [0.32, 0.16, 784.0, 784.0, "sine", 0.5, 0.0, 2.0], [0.48, 0.6, 1047.0, 1047.0, "sine", 0.55, 0.0, 2.0]],
}

static var _synth_cache: Dictionary = {}
static var _index: Dictionary = {}
static var _scanned: bool = false
static var _cache: Dictionary = {}
static var _last_variant: Dictionary = {}
static var _last_play_ms: Dictionary = {}
## Only repetitive controls/ticks are gated; tile and Yut landings stay independent.
const MIN_INTERVAL_MS: Dictionary = {&"bounty_mark": 180, &"meddle": 150, &"rolling_body": 140, &"proton_burn": 100, &"ui_click": 45, &"ui_hover": 90, &"roulette_tick": 24, &"slot_spin": 120, &"hack_crack": 120}
static var _pool: Array[AudioStreamPlayer] = []
## Optional inspection hook: requests, including muted/headless ones; never gameplay RNG.
static var test_event_observer: Callable = Callable()

static func observe_request(event: StringName, db: float) -> void:
	if test_event_observer.is_valid(): test_event_observer.call(event, db)
static var _next: int = 0
static var _host: Node = null
static var _bgm: AudioStreamPlayer = null
static var _bgm_name: StringName = &""
## Character voices have their own mix bus; a new line replaces the previous one.
static var _voice: AudioStreamPlayer = null
static var _voice_serial := 0
static var _voice_pending := false
## 대사를 기다리는 연출(잡기·오프닝)의 안전장치: 대사 길이 + 1.5초가 지나면 재생 중이어도 끝난 것으로 본다.
## 웹에서 브라우저가 오디오를 멈추면(휴대폰 백그라운드·iOS 끊김) 재생 위치가 멈춰 playing이 계속 true라 판이 멈출 수 있다.
static var _voice_deadline_ms := 0
const VOICE_WAIT_SLACK_MS := 1500
const VOICE_WAIT_FALLBACK_MS := 6000
## 승리 장면의 긴 팡파르(법전 달성·졸업·시상대·우승) 전용 재생기 두 개. 한 번에 하나만 들리게,
## 새 팡파르가 나오면 앞 것은 STINGER_FADE초에 걸쳐 줄이고 멈춘다 (겹쳐서 웅성거리지 않게).
static var _stingers: Array[AudioStreamPlayer] = []
static var _stinger_index: int = 0
static var _stinger_fades: Array = [null, null]
const STINGER_FADE: float = 0.25


## 소리를 낼 수 있는 환경인가 (헤드리스 테스트에서는 항상 꺼져 있다).
static func enabled() -> bool:
	return DisplayServer.get_name() != "headless"


## 이벤트 소리를 낸다. volume_db는 그 소리만의 보정, pitch_variance는 반복 소리가 지루하지 않게 음높이를 조금 흔드는 폭이다.
## pitch는 기본 음높이 배율이다 (말이 연달아 걸을 때 한 칸마다 조금씩 높여 다다다닥 달리는 느낌을 낸다).
static func play(event: StringName, volume_db: float = 0.0, pitch_variance: float = 0.06, pitch: float = 1.0) -> void:
	observe_request(ALIASES.get(event,event), volume_db)
	if not enabled() or GameSession.audio_muted:
		return
	event = ALIASES.get(event, event)
	var now: int = Time.get_ticks_msec()
	if MIN_INTERVAL_MS.has(event) and now - int(_last_play_ms.get(event, -10000)) < int(MIN_INTERVAL_MS[event]):
		return
	var stream: AudioStream = _stream_for(event)
	if stream == null or not _ensure_ready():
		return
	_last_play_ms[event] = now
	var player: AudioStreamPlayer = _pool[_next % _pool.size()]
	# Reuse idle voices before stealing one: rail/chug ticks must not truncate
	# the locomotive whistle merely because the round-robin index wraps.
	for offset: int in _pool.size():
		var candidate: AudioStreamPlayer = _pool[(_next+offset) % _pool.size()]
		if not candidate.playing:
			player = candidate
			_next += offset
			break
	_next += 1
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch * (1.0 + randf_range(-pitch_variance, pitch_variance))
	player.play()


## 같은 소리를 interval초 간격으로 count번 되풀이한다 (템포 업 경고처럼 "삐용 삐용" 반복되는 경고음). 첫 번째는 바로 난다.
## pitch_step만큼 번호마다 음높이를 조금씩 올려 점점 급해지는 느낌을 준다. 호출한 쪽은 기다리지 않아도 된다.
static func play_repeated(event: StringName, count: int, interval: float, volume_db: float = 0.0, pitch_step: float = 0.0) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	for index: int in maxi(count, 1):
		if index > 0:
			if tree == null:
				return
			await tree.create_timer(interval).timeout
		play(event, volume_db, 0.0, 1.0 + pitch_step * index)


## 캐릭터 대사 한 줄을 낸다 (아바타 선택 대사 등). 앞 대사가 아직 나오는 중이면 끊고 새 대사를 낸다.
## 승리 장면 팡파르: 앞 팡파르를 부드럽게 끊고 새 것을 낸다 (play와 같은 이벤트 이름·별칭을 쓴다).
static func play_stinger(event: StringName, volume_db: float = 0.0) -> void:
	if not enabled() or GameSession.audio_muted:
		return
	event = ALIASES.get(event, event)
	var stream: AudioStream = _stream_for(event)
	if stream == null or not _ensure_ready() or _stingers.size() < 2:
		return
	var old: AudioStreamPlayer = _stingers[_stinger_index]
	if old.playing:
		var fade: Tween = old.create_tween()
		fade.tween_property(old, "volume_db", -40.0, STINGER_FADE)
		fade.tween_callback(old.stop)
		_stinger_fades[_stinger_index] = fade
	_stinger_index = (_stinger_index + 1) % _stingers.size()
	var player: AudioStreamPlayer = _stingers[_stinger_index]
	var pending: Tween = _stinger_fades[_stinger_index]
	if pending != null and pending.is_valid():
		pending.kill()  # 이 재생기에 남은 페이드가 새 소리를 줄이거나 멈추지 않게
	_stinger_fades[_stinger_index] = null
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0
	player.play()
	_last_play_ms[event] = Time.get_ticks_msec()


static func play_voice(path: String, volume_db: float = 0.0) -> int:
	if path.is_empty() or not _voice_enabled():
		return 0
	volume_db += float(VOICE_GAINS.DB.get(path, -6.0))
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return 0
	_voice_serial += 1
	var token := _voice_serial
	_voice_pending = true
	var length_ms: int = int(stream.get_length() * 1000.0)
	_voice_deadline_ms = Time.get_ticks_msec() + (length_ms + VOICE_WAIT_SLACK_MS if length_ms > 0 else VOICE_WAIT_FALLBACK_MS)
	if not _ensure_ready():
		_play_voice_when_ready.call_deferred(stream, volume_db, token)
	else:
		_play_voice_when_ready(stream, volume_db, token)
	return token


static func _voice_enabled() -> bool:
	return enabled() and not GameSession.audio_muted and not GameSession.voice_muted and GameSession.voice_volume > 0.0 and GameSession.master_volume > 0.0


static func voice_is_active(token: int) -> bool:
	if token == 0 or token != _voice_serial or not _voice_enabled() or Time.get_ticks_msec() > _voice_deadline_ms:
		return false
	return _voice_pending or (is_instance_valid(_voice) and _voice.playing)


static func stop_voice(token: int) -> void:
	if token == 0 or token != _voice_serial:
		return
	_voice_serial += 1
	_voice_pending = false
	if is_instance_valid(_voice):
		_voice.stop()


static func _play_voice_when_ready(stream: AudioStream, volume_db: float, token: int) -> void:
	if token != _voice_serial:
		return
	_voice_pending = false
	if not _voice_enabled() or not is_instance_valid(_voice) or not _voice.is_inside_tree():
		return
	_voice.stop()
	_voice.stream = stream
	_voice.volume_db = volume_db
	_voice.play()


## 웹 브라우저의 소리 자동 재생 차단 해제: 사용자가 처음 클릭할 때 호출한다 (오디오 장치와 버스를 미리 깨워 둔다).
static func unlock() -> void:
	if enabled():
		_ensure_ready()
		apply_settings()


## 지금 이 이벤트에 연결된 소리 파일이 있는가 (설정 화면 시험 버튼 등에서 쓴다).
static func has_sound(event: StringName) -> bool:
	return _files_for(ALIASES.get(event, event)).size() > 0


## 이미지 스킨을 다시 입혀도 클릭음은 한 번만 연결한다.
static func bind_button(button: BaseButton, event: StringName = &"") -> void:
	var previous: StringName = button.get_meta("button_sfx_event", &"ui_click")
	if event == &"":
		event = previous  # Reskinning retains an explicitly assigned button sound.
	if event != previous:
		var old_callback: Callable = play.bind(previous)
		if button.pressed.is_connected(old_callback):
			button.pressed.disconnect(old_callback)
	button.set_meta("button_sfx_event", event)
	var callback: Callable = play.bind(event)
	if not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


## 배경음 재생 (assets/bgm/<이름>.ogg). 같은 곡이 이미 나오면 그대로 둔다. 파일이 없으면 아무것도 하지 않는다.
static func bgm_play(track: StringName) -> void:
	if not enabled() or not _ensure_ready():
		return
	if track == _bgm_name and _bgm != null and _bgm.playing:
		return
	var path: String = _find_bgm(track)
	if path == "":
		return
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_bgm_name = track
	_bgm.stream = stream
	_bgm.play()


static func bgm_stop() -> void:
	if _bgm != null:
		_bgm.stop()
	_bgm_name = &""


## GameSession의 음량·음소거 설정을 오디오 버스에 적용한다 (설정을 바꿀 때마다 부른다).
static func apply_settings() -> void:
	if not enabled():
		return
	_ensure_buses()
	var sfx_index: int = AudioServer.get_bus_index(BUS_SFX)
	var bgm_index: int = AudioServer.get_bus_index(BUS_BGM)
	var voice_index: int = AudioServer.get_bus_index(BUS_VOICE)
	AudioServer.set_bus_volume_db(sfx_index, linear_to_db(maxf(GameSession.sfx_volume, 0.0001)))
	AudioServer.set_bus_volume_db(bgm_index, linear_to_db(maxf(GameSession.bgm_volume, 0.0001)))
	AudioServer.set_bus_volume_db(voice_index, linear_to_db(maxf(GameSession.voice_volume, 0.0001)))
	AudioServer.set_bus_mute(sfx_index, GameSession.audio_muted or GameSession.sfx_muted)
	AudioServer.set_bus_mute(bgm_index, GameSession.audio_muted or GameSession.bgm_muted)
	AudioServer.set_bus_mute(voice_index, GameSession.audio_muted or GameSession.voice_muted or GameSession.voice_volume<=0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(GameSession.master_volume, 0.0001)))


# --- 내부 -----------------------------------------------------------------------

static func _ensure_buses() -> void:
	for bus_name: StringName in [BUS_SFX, BUS_BGM, BUS_VOICE]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var index: int = AudioServer.get_bus_count()
			# Web Sample playback: add_bus() forwards append as -1 and the
			# 4.7 JS bridge reorders Master, disconnecting every sample.
			# Growing the count appends without that buggy bus-move path.
			# https://github.com/godotengine/godot/issues/119026
			AudioServer.set_bus_count(index + 1)
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, &"Master")


static func _ensure_ready() -> bool:
	if _host != null and is_instance_valid(_host) and _host.is_inside_tree():
		return true
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return false
	if _host == null or not is_instance_valid(_host):
		_ensure_buses()
		_host = Node.new()
		_host.name = "SfxHost"
		_pool.clear()
		for i: int in POOL_SIZE:
			var player := AudioStreamPlayer.new()
			player.bus = BUS_SFX
			_host.add_child(player)
			_pool.append(player)
		_bgm = AudioStreamPlayer.new()
		_bgm.bus = BUS_BGM
		_host.add_child(_bgm)
		_voice = AudioStreamPlayer.new()
		_voice.name = "Voice"
		_voice.bus = BUS_VOICE
		_host.add_child(_voice)
		_stingers.clear()
		for i: int in 2:
			var stinger := AudioStreamPlayer.new()
			stinger.name = "Stinger%d" % i
			stinger.bus = BUS_SFX
			_host.add_child(stinger)
			_stingers.append(stinger)
		tree.root.add_child.call_deferred(_host)
		apply_settings()
	return _host.is_inside_tree()


## 소리 파일 목록을 다시 훑게 한다: 웹 게임 묶음(game.pck)을 붙이면 메뉴 때 없던 효과음이 생긴다 (GamePack이 부른다).
static func rescan() -> void:
	_scanned = false
	_index.clear()
	_cache.clear()


static func _scan() -> void:
	_scanned = true
	_index.clear()
	_scan_dir(SFX_DIR)
	_scan_dir(USER_SFX_DIR)  # 나중에 스캔하므로 같은 이름이면 사용자가 넣은 파일이 이긴다


static func _scan_dir(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_scan_dir("%s/%s" % [path, sub])
	for file_name: String in dir.get_files():
		# 내보낸 빌드에서는 파일이 *.ogg.import / *.ogg.remap 이름으로 보인다
		var clean: String = file_name.trim_suffix(".import").trim_suffix(".remap")
		var lower: String = clean.to_lower()
		if not (lower.ends_with(".ogg") or lower.ends_with(".wav") or lower.ends_with(".mp3")):
			continue
		var full: String = "%s/%s" % [path, clean]
		_index[lower.get_basename()] = full


static func _files_for(event: StringName) -> Array[String]:
	if not _scanned:
		_scan()
	if _cache.has(event):
		return _cache[event]
	var found: Array[String] = []
	# 기획서 이름(pawn_step.ogg 등)으로 넣은 파일도 같은 이벤트로 찾는다.
	var prefixes: Array[String] = [String(event).to_lower()]
	for alias: Variant in ALIASES.keys():
		if ALIASES[alias] == event:
			prefixes.append(String(alias).to_lower())
	for base: String in _index.keys():
		# law 와 law_drop 처럼 이름이 겹치는 이벤트가 섞이지 않게, 이벤트 이름 뒤에는 번호만 올 수 있다 (law_01, law-2 ...).
		for prefix: String in prefixes:
			if base == prefix or _is_numbered_variant(base, prefix):
				found.append(_index[base])
				break
	# An event override replaces the whole curated set, even with a different
	# variant suffix. Legacy random candidates never mix with curated effects.
	var overrides: Array[String] = []
	for path: String in found:
		if path.begins_with(USER_SFX_DIR + "/"):
			overrides.append(path)
	if not overrides.is_empty():
		found = overrides
	elif CURATED.FILES.has(event):
		found.assign(CURATED.FILES[event])
	if found.is_empty() and EVENTS.has(event):
		for keyword: String in (EVENTS[event] as Array)[1]:
			for base: String in _index.keys():
				if base.contains(keyword.to_lower()):
					found.append(_index[base])
			if not found.is_empty():
				break
	found.sort()
	_cache[event] = found
	return found


static func _is_numbered_variant(base: String, prefix: String) -> bool:
	if not base.begins_with(prefix) or base.length() == prefix.length():
		return false
	var rest: String = base.substr(prefix.length()).lstrip("_-")
	return rest.is_valid_int()


static func _stream_for(event: StringName) -> AudioStream:
	var files: Array[String] = _files_for(event)
	if files.is_empty():
		return synth(event)  # 소리 파일이 아직 없으면 코드로 만든 합성음을 쓴다
	var index: int = randi() % files.size()
	if files.size() > 1 and index == int(_last_variant.get(event, -1)):
		index = (index + 1 + randi() % (files.size() - 1)) % files.size()
	_last_variant[event] = index
	return load(files[index]) as AudioStream


## 파일 없이 코드로 만든 효과음(16비트 PCM). 이벤트마다 한 번만 만들어 캐시한다. 합성법이 없는 이벤트는 null.
static func synth(event: StringName) -> AudioStreamWAV:
	event = ALIASES.get(event, event)
	if _synth_cache.has(event):
		return _synth_cache[event]
	if not SYNTH.has(event):
		return null
	var segments: Array = SYNTH[event]
	var length: float = 0.0
	for segment: Array in segments:
		length = maxf(length, float(segment[0]) + float(segment[1]))
	var count: int = int(length * MIX_RATE) + 1
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(event))  # 같은 이벤트는 늘 같은 잡음
	for segment: Array in segments:
		_render_segment(mix, segment, rng)
	var peak: float = 0.0001
	for value: float in mix:
		peak = maxf(peak, absf(value))
	var data := PackedByteArray()
	data.resize(count * 2)
	var gain: float = minf(1.0, 0.9 / peak)
	for i: int in count:
		data.encode_s16(i * 2, int(clampf(mix[i] * gain, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	_synth_cache[event] = stream
	return stream


static func _render_segment(mix: PackedFloat32Array, segment: Array, rng: RandomNumberGenerator) -> void:
	var start: int = int(float(segment[0]) * MIX_RATE)
	var samples: int = int(float(segment[1]) * MIX_RATE)
	var f0: float = segment[2]
	var f1: float = segment[3]
	var wave: String = segment[4]
	var volume: float = segment[5]
	var noise_mix: float = segment[6]
	var decay: float = segment[7]
	var phase: float = 0.0
	for i: int in samples:
		var index: int = start + i
		if index >= mix.size():
			break
		var progress: float = float(i) / float(maxi(samples - 1, 1))
		phase += TAU * lerpf(f0, f1, progress) / MIX_RATE
		var tone: float = 0.0
		match wave:
			"sine": tone = sin(phase)
			"tri": tone = asin(sin(phase)) * 2.0 / PI
			"square": tone = 1.0 if sin(phase) >= 0.0 else -1.0
		var noise: float = rng.randf_range(-1.0, 1.0)
		var sample: float = lerpf(tone, noise, noise_mix) if wave != "noise" else noise
		var envelope: float = exp(-decay * progress) * minf(1.0, float(i) / 90.0)  # 첫 몇 ms는 서서히 켜 '딱' 소리를 막는다
		mix[index] += sample * volume * envelope


static func _find_bgm(track: StringName) -> String:
	for folder: String in [USER_BGM_DIR, BGM_DIR]:
		for extension: String in ["ogg", "mp3", "wav"]:
			var path: String = "%s/%s.%s" % [folder, track, extension]
			if ResourceLoader.exists(path):
				return path
	return ""
