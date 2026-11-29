# File: res://core_engine/commands/nuke_command.gd
# Class: class_name NukeCommand
# Role: ACT_36 핵폭탄 예고를 건다 (GameState.nukes). 폭발은 TurnManager가 시전자의 다음 차례 시작에 처리한다 (detonate).
class_name NukeCommand
extends GameCommand

var tile: int = -1


func _init(acting_player: int = -1, target_tile: int = -1) -> void:
	super()
	sender_id = acting_player
	tile = target_tile
	command_name = "Nuke"


func can_execute(_ctx: RuleContext) -> bool:
	return state != null and CardNuke.is_target_tile(state, tile)


func _run() -> void:
	state.nukes.append({"tile": tile, "owner": sender_id})


## 시전자 owner의 예고를 모두 터뜨린다 (졸업한 사람의 예고는 터지지 않고 사라진다). 맞은 사람은 각자 공격 방어로 막을 수 있다.
## 반환: [{"tile", "owner", "tiles", "victims": [말 id]}] (화면 연출용).
static func detonate(state: GameState, owner: int) -> Array[Dictionary]:
	var blasts: Array[Dictionary] = []
	var kept: Array[Dictionary] = []
	for nuke: Dictionary in state.nukes:
		var by: int = int(nuke["owner"])
		if state.is_graduated(by):
			continue  # 폭발 전 졸업: 소멸 (D2)
		if by != owner:
			kept.append(nuke)
			continue
		var tiles: Array[int] = CardNuke.blast_tiles(int(nuke["tile"]))
		var victims: Array[int] = []
		state.begin_attack({"kind": &"card", "card_id": &"ACT_36", "attacker": owner})
		for at: int in tiles:
			for leader: PlayerPawn in state.leaders_at(at):
				if not leader.has_left_start or leader.is_finished:
					continue
				for member: PlayerPawn in leader.stack_members():
					victims.append(member.entity_id)
				state.note_ejection_cause(leader, &"ACT_36")
				state.send_to_start(leader, owner)
		state.end_attack()
		blasts.append({"tile": int(nuke["tile"]), "owner": owner, "tiles": tiles, "victims": victims})
	state.nukes.assign(kept)
	return blasts
