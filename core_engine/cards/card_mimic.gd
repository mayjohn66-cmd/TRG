# File: res://core_engine/cards/card_mimic.gd
# Class: class_name CardMimic
# Role: ACT_28 변신! (흉내쟁이) (1.4.0, V1_4 6절 · 10.4 D4) - [기타 발동] 게임 전체에서 남이 마지막으로 낸 발동 카드 1장을 그대로 따라 쓴다.
#       대상이 필요한 카드면 대상은 내가 새로 고른다(params를 그 카드 규칙대로 받는다). 따라 할 카드가 없거나 지금 쓸 수 없으면 카드 2장 획득.
#       변신! 자신·방어·함정·소환 카드는 따라 하지 않는다. 기록에는 [변신!(원본 이름)]으로 남는다.
class_name CardMimic
extends BaseCard

const FALLBACK_DRAW: int = 2


func _init() -> void:
	card_id = &"ACT_28"
	display_name = "변신!"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


## 지금 따라 할 카드 (따라 할 수 없으면 &"": 카드 2장).
static func source(state: GameState, player_id: int) -> StringName:
	var copied: StringName = state.last_instant_by_others(player_id)
	if copied == &"":
		return &""
	var card: BaseCard = CardRegistry.get_card(copied)
	if card == null or not card.is_playable_in(TurnManager.State.PHASE_TURN_BEGIN) or not card.could_play(state, player_id) \
			or SuperStatus.card_blocked(state, player_id, copied):
		return &""
	return copied


func needs_tile() -> bool:
	return false  # 칸을 고르는 카드를 따라 할 때는 화면이 따라 한 카드의 고르기 흐름을 연다 (MainBoard)


func could_play(_state: GameState, _player_id: int) -> bool:
	return true  # 따라 할 카드가 없어도 카드 2장


func can_play(state: GameState, player_id: int, params: Dictionary) -> bool:
	var copied: StringName = source(state, player_id)
	return copied == &"" or CardRegistry.get_card(copied).is_legal(state, player_id, params)


func create_command(state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	var copied: StringName = source(state, player_id)
	if copied == &"":
		return MimicDrawCommand.new(player_id)
	return CardRegistry.get_card(copied).create_command(state, player_id, params)
