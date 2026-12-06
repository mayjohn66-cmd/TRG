# File: res://core_engine/cards/card_duel.gd
# Class: class_name CardDuel
# Role: 일기토 카드. ACT_09 일기토 데스매치(7종 랜덤 미니게임, 1.4.0 HANDOFF-083으로 덱 복귀)와
#       1.4.0 종목별 일기토 6종 ACT_09A~F (V1_4 6.4-b · 10.7 I1~I3: 카드에 적힌 종목을 바로 시작, 랜덤 슬롯 생략).
#       내 턴 시작에 상대 1명과 결투(DuelRules): 이긴 사람의 말은 +3칸, 진 사람의 선두 말은 출발선으로 (대상을 안 고르면 가장 앞선 상대)
class_name CardDuel
extends BaseCard

## 종목별 일기토 카드 -> DuelRules.Game (카드 이름 = 결투장 종목 이름).
const GAME_OF: Dictionary = {
	&"ACT_09A": DuelRules.Game.RPS, &"ACT_09B": DuelRules.Game.QUICKDRAW, &"ACT_09C": DuelRules.Game.CURLING,
	&"ACT_09D": DuelRules.Game.ECARD, &"ACT_09E": DuelRules.Game.HALLI, &"ACT_09F": DuelRules.Game.BARREL,
	&"ACT_09G": DuelRules.Game.STOPWATCH,  # 1.4.0 M6 5초의 심판
}


func _init(id: StringName = &"ACT_09") -> void:
	card_id = id
	display_name = "일기토 데스매치" if id == &"ACT_09" else "일기토 : %s" % DuelRules.game_name(int(GAME_OF[id]))
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


## 일기토 카드인가 (ACT_09·ACT_09A~F).
static func is_duel(id: StringName) -> bool:
	return id == &"ACT_09" or GAME_OF.has(id)


## 이 카드가 정한 종목 (ACT_09는 -1 = 무작위).
static func game_of(id: StringName) -> int:
	return int(GAME_OF.get(id, -1))


func could_play(state: GameState, player_id: int) -> bool:
	return not DuelRules.targets(state, player_id).is_empty()


## params: {"target_player": int} (생략하면 가장 앞선 상대)
func can_play(state: GameState, player_id: int, params: Dictionary) -> bool:
	return DuelRules.targets(state, player_id).has(_target_of(state, player_id, params))


func create_command(state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return DuelCommand.new(player_id, _target_of(state, player_id, params), game_of(card_id))


func _target_of(state: GameState, player_id: int, params: Dictionary) -> int:
	var target: int = int(params.get("target_player", -1))
	return target if target != -1 else DuelRules.default_target(state, player_id)
