# File: res://core_engine/cards/card_nuke.gd
# Class: class_name CardNuke
# Role: ACT_36 핵폭탄이 감지되었습니다 (1.4.0, V1_4 6절 · 10.4 D2) - [공격 발동] 빈 칸 1곳에 폭격 예고. 다음 내 차례 시작에 그 칸과 앞뒤 1칸의
#       모든 말(내 말 포함)을 출발선으로 사출. 예고는 설치물이 아니라 함정 제거로 해체할 수 없다. 시전자가 먼저 졸업하면 사라진다.
class_name CardNuke
extends BaseCard

const BLAST_RADIUS: int = 1


func _init() -> void:
	card_id = &"ACT_36"
	display_name = "핵폭탄이 감지되었습니다"
	playable_phases = [TurnManager.State.PHASE_TURN_BEGIN]


func needs_tile() -> bool:
	return true


## 예고할 수 있는 칸: 1~마지막 칸 중 말·함정이 없고 아직 예고되지 않은 칸 (D2).
static func is_target_tile(state: GameState, tile: int) -> bool:
	if tile < 1 or tile >= BoardSpec.tile_count or not state.board.is_valid_tile(tile):
		return false
	if state.board.get_tile(tile).has_trap() or not state.leaders_at(tile).is_empty():
		return false
	for nuke: Dictionary in state.nukes:
		if int(nuke["tile"]) == tile:
			return false
	return true


## 터지는 칸: 중심과 앞뒤 1칸 (출발선 0번 제외).
static func blast_tiles(tile: int) -> Array[int]:
	var result: Array[int] = []
	for offset: int in range(-BLAST_RADIUS, BLAST_RADIUS + 1):
		var at: int = posmod(tile + offset, BoardSpec.tile_count)
		if at != GameEnums.GOAL_TILE:
			result.append(at)
	return result


func could_play(state: GameState, _player_id: int) -> bool:
	for tile: int in range(1, BoardSpec.tile_count):
		if is_target_tile(state, tile):
			return true
	return false


## params: {"tile": int}
func can_play(state: GameState, _player_id: int, params: Dictionary) -> bool:
	return is_target_tile(state, int(params.get("tile", -1)))


func create_command(_state: GameState, player_id: int, params: Dictionary) -> GameCommand:
	return NukeCommand.new(player_id, int(params.get("tile", -1)))
