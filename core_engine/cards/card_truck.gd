# File: res://core_engine/cards/card_truck.gd
# Class: class_name CardTruck
# Role: SUM_05 이세계 트럭 (1.4.0 M5, V1_4 6.4 · 10.7 I4~I7) - 상단 코너(반환점)에 소환. 라운드 끝마다 정방향 3칸 질주하며 적 말을 사출하고
#       사출된 상대에게 「전생 특전」 카드 1장. 2번 부딪히거나 2라운드 달리면 퇴장 (NeutralNPC._run_truck -> NpcSweep.truck_run). 중립 기물은 한 번에 하나만
class_name CardTruck
extends BaseCard


func _init() -> void:
	card_id = NpcSweep.TRUCK_ID
	display_name = "이세계 트럭"
	category = GameEnums.CardCategory.SUMMON
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func needs_tile() -> bool:
	return true


func could_play(state: GameState, _player_id: int) -> bool:
	return SweepCommand.can_summon(state)


## params: {"tile": 상단 코너(반환점)}
func can_play(state: GameState, _player_id: int, params: Dictionary) -> bool:
	return SweepCommand.can_summon(state) and SweepCommand.spawn_tiles().has(int(params.get("tile", -1)))


func create_command(_state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return SweepCommand.new(player_id, int(params["tile"]), card_id)
