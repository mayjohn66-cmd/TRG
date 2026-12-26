# File: res://core_engine/move_report.gd
# Class: class_name MoveReport
# Role: 한 번의 이동(MOVING_STEP~도착 처리) 결과 보고서. 호스트가 계산해 클라이언트에 브로드캐스트하고 뷰가 연출에 사용한다.
class_name MoveReport
extends RefCounted

var pawn_id: int = -1
## 한 칸씩 밟은 타일 순서 (워프 도착 칸 포함).
var path: Array[int] = []
var canceled: bool = false
var jailed: bool = false
var released: bool = false
var hotel_built: bool = false
var salary_cards: int = 0
var bonus_roll: bool = false
var bounced: bool = false
var finished: bool = false
var trapped: bool = false
var stopped_early: bool = false
var warped: bool = false
var captured_pawn_ids: Array[int] = []
var stacked_pawn_ids: Array[int] = []
var extra_turn: bool = false
var drawn_card: StringName = &""
var attachment_events: Array[Dictionary] = []
var effect_names: Array[String] = []
## 장기 [포 넘기]로 이동 거리에 +2칸이 붙었는가.
var cannon_bonus: bool = false
## 백돌 무적에 막혀 한 칸 밀려난 이동자.
var pushed_back: bool = false
## 이번 이동의 눈금·경로를 실제로 바꾼 교칙들의 요약 문구 ("LAW_08 결승선 문턱 높이기" 형식).
var law_notes: Array[String] = []
## 업기 선택이 필요한 도착: {"mover": 이동한 말 ID, "others": 합칠 수 있는 아군 대표 말 ID들}. 없으면 빈 Dictionary.
var stack_offer: Dictionary = {}
## 세부 기물 능력 보고: 보너스/제약 문구, 승진한 폰, 들이받힌 말, 증기선이 파괴한 설치물, 강아지가 스쳐서 얻은 카드 수.
var ability_notes: Array[String] = []
## 경로 계산에서 발동한 기물 능력 (PassiveCallout 키). 실제 이동이 시작될 때 passive_triggered로 한 번 알린다 (미리보기는 알리지 않는다).
var passives: Array[StringName] = []
var promoted_pawn_ids: Array[int] = []
var destroyed_attachments: Array[Dictionary] = []
var dog_cards: int = 0
## 미니카가 부스터 발판에서 받은 카드 수 (1.3.1).
var booster_cards: int = 0
## 무인도에서 카드 1장을 내고 탈출했다.
var paid_bail: bool = false
## 지뢰찾기 공병이 적 함정을 해체하고 받은 카드 수.
var defused_cards: int = 0
## 말 밟고 점프하기로 늘어난 칸수와 부스터 발판이 터진 타일들.
var leapfrog_bonus: int = 0
## 눈금 이동 뒤 이어 갈 점프 부스트 칸수 (finalize가 경유지 처치 판정 뒤 추가 이동으로 쓴다).
var leapfrog_pending: int = 0
var dash_tiles: Array[int] = []
## 도착 칸에 함정이 있었다 (코너 버프 대신 함정이 발동한다).
var trap_at_landing: bool = false
## 코너에 정확히 도착해 다음 굴림 +N 버프를 받았다 (0이면 없음).
var corner_buff: int = 0
## 자판기에서 뽑은 음료수 id (VendingDrinks, 비어 있으면 없음).
var vending_drink: StringName = &""
## 마녀의 가마솥에서 끓인 물약 id (WitchPotions, 비어 있으면 없음).
var cauldron_potion: StringName = &""
## 정령산: 이 이동에서 효과를 받은 정령 (fire/water/earth/wind, 없으면 &"").
var spirit: StringName = &""
## 그 정령이 있던 칸 (불 정령으로 뒤로 밀려도 원래 칸).
var spirit_tile: int = -1
## 유령 늪: 스피키가 튀어나온 칸 (-1이면 없음)과 결과 (막았으면 spiky_blocked, 사출된 말 id들).
var spiky_tile: int = -1
## 역주행 표지판으로 뒤로 걸은 칸 수 (-1이면 발동 안 함, 1.4.0).
var reversed_steps: int = -1
## 미니 장난감 (1.4.0 M5): 도미노 연쇄로 사출한 말 id들 · 따라온 레고 말 id들.
var domino_chained: Array[int] = []
var lego_followed: Array[int] = []
## 문방구·캠핑 (1.5.0 M3): 지우개가 함정을 지워 더 갈 칸 수 · 말굽 자석이 끌어온 아군 말 id들.
var erase_bonus: int = 0
## 역주행 라운드(SUPER_22, 1.5.0)에 뒤로 간 이동인가.
var backward: bool = false
var magnet_pulled: Array[int] = []
## 마카롱이 밀어 준 아군 말 id (-1이면 없음, 1.4.0).
var macaron_pushed: int = -1
var spiky_blocked: bool = false
var spiky_ejected: Array[int] = []
## 유령 늪: 차원문이 열린 칸 (-1이면 없음) · 나온 쪽(shady/rim) · 효과 · 결과 세부 (교체 대상 말·새로 받은 카드 수·워프 도착 칸).
var rift_tile: int = -1
var rift_side: StringName = &""
var rift_effect: StringName = &""
var rift_detail: Dictionary = {}
## 수인 숲 (1.5.0): 멈춘 잔칫상 칸(-1이면 없음)과 그때의 게이지(4 = 막타) · 광장 칸 · 나온 사람 · 결과 세부.
var feast_tile: int = -1
var feast_stack: int = 0
var plaza_tile: int = -1
var plaza_host: StringName = &""
var plaza_detail: Dictionary = {}
## 셰이디 [그대로 턴 종료]: 이번 차례에 남은 굴림(재굴림·한 번 더·쌓인 눈금)을 모두 취소한다.
var end_turn_now: bool = false
## 리벤지 부스터로 더해진 칸 수 (0이면 발동하지 않음)와 그때의 최종 계획 칸 수.
var revenge_bonus: int = 0
var revenge_total: int = 0


func merge(other: MoveReport) -> void:
	path.append_array(other.path)
	if spirit == &"":
		spirit = other.spirit
		spirit_tile = other.spirit_tile
	canceled = canceled or other.canceled
	jailed = jailed or other.jailed
	released = released or other.released
	hotel_built = hotel_built or other.hotel_built
	salary_cards += other.salary_cards
	bonus_roll = bonus_roll or other.bonus_roll
	bounced = bounced or other.bounced
	finished = finished or other.finished
	trapped = trapped or other.trapped
	stopped_early = stopped_early or other.stopped_early
	warped = warped or other.warped
	captured_pawn_ids.append_array(other.captured_pawn_ids)
	stacked_pawn_ids.append_array(other.stacked_pawn_ids)
	extra_turn = extra_turn or other.extra_turn
	if drawn_card == &"":
		drawn_card = other.drawn_card
	attachment_events.append_array(other.attachment_events)
	trap_at_landing = trap_at_landing or other.trap_at_landing
	corner_buff = maxi(corner_buff, other.corner_buff)
	if vending_drink == &"":
		vending_drink = other.vending_drink
	if cauldron_potion == &"":
		cauldron_potion = other.cauldron_potion
	if reversed_steps == -1:
		reversed_steps = other.reversed_steps
	domino_chained.append_array(other.domino_chained)
	lego_followed.append_array(other.lego_followed)
	magnet_pulled.append_array(other.magnet_pulled)
	if macaron_pushed == -1:
		macaron_pushed = other.macaron_pushed
	if spiky_tile == -1:
		spiky_tile = other.spiky_tile
		spiky_blocked = other.spiky_blocked
		spiky_ejected = other.spiky_ejected
	if rift_tile == -1:
		rift_tile = other.rift_tile
		rift_side = other.rift_side
		rift_effect = other.rift_effect
		rift_detail = other.rift_detail
	if feast_tile == -1 or other.feast_stack >= BeastForest.FEAST_GOAL:
		feast_tile = other.feast_tile
		feast_stack = other.feast_stack
	if plaza_tile == -1:
		plaza_tile = other.plaza_tile
		plaza_host = other.plaza_host
		plaza_detail = other.plaza_detail
	end_turn_now = end_turn_now or other.end_turn_now
	effect_names.append_array(other.effect_names)
	cannon_bonus = cannon_bonus or other.cannon_bonus
	pushed_back = pushed_back or other.pushed_back
	law_notes.append_array(other.law_notes)
	if stack_offer.is_empty():
		stack_offer = other.stack_offer
	ability_notes.append_array(other.ability_notes)
	passives.append_array(other.passives)
	promoted_pawn_ids.append_array(other.promoted_pawn_ids)
	destroyed_attachments.append_array(other.destroyed_attachments)
	dog_cards += other.dog_cards
	booster_cards += other.booster_cards
	defused_cards += other.defused_cards
	paid_bail = paid_bail or other.paid_bail
	leapfrog_bonus += other.leapfrog_bonus
	dash_tiles.append_array(other.dash_tiles)


func to_dict() -> Dictionary:
	return {
		"pawn_id": pawn_id,
		"revenge_bonus": revenge_bonus,
		"path": path,
		"canceled": canceled,
		"jailed": jailed,
		"released": released,
		"hotel_built": hotel_built,
		"salary_cards": salary_cards,
		"bonus_roll": bonus_roll,
		"bounced": bounced,
		"finished": finished,
		"trapped": trapped,
		"stopped_early": stopped_early,
		"warped": warped,
		"captured": captured_pawn_ids,
		"stacked": stacked_pawn_ids,
		"extra_turn": extra_turn,
		"drawn_card": drawn_card,
		"attachment_events": attachment_events,
		"effects": effect_names,
		"cannon_bonus": cannon_bonus,
		"pushed_back": pushed_back,
		"law_notes": law_notes,
		"stack_offer": stack_offer,
		"ability_notes": ability_notes,
		"promoted": promoted_pawn_ids,
		"destroyed": destroyed_attachments,
		"dog_cards": dog_cards,
		"booster_cards": booster_cards,
		"defused_cards": defused_cards,
		"paid_bail": paid_bail,
		"leapfrog_bonus": leapfrog_bonus,
		"dash_tiles": dash_tiles,
		"corner_buff": corner_buff,
		"vending_drink": vending_drink,
		"cauldron_potion": cauldron_potion,
		"spirit": spirit,
		"spirit_tile": spirit_tile,
		"spiky_tile": spiky_tile,
		"macaron_pushed": macaron_pushed,
		"domino_chained": domino_chained,
		"lego_followed": lego_followed,
		"magnet_pulled": magnet_pulled,
		"reversed_steps": reversed_steps,
		"spiky_blocked": spiky_blocked,
		"spiky_ejected": spiky_ejected,
		"rift_tile": rift_tile,
		"rift_side": rift_side,
		"rift_effect": rift_effect,
		"rift_detail": rift_detail,
		"feast_tile": feast_tile,
		"feast_stack": feast_stack,
		"plaza_tile": plaza_tile,
		"plaza_host": plaza_host,
		"plaza_detail": plaza_detail,
		"end_turn_now": end_turn_now,
		"backward": backward,
	}
