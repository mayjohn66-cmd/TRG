# File: res://core_engine/commands/tool_trick_command.gd
# Class: class_name ToolTrickCommand
# Role: ACT_30 트릭 (1.5.0, HANDOFF-101 M4) - 대상의 다음 차례 판정 도구를 공개된 다른 도구 중 하나로 바꾼다 (GameState.rng). 공격 방어·만능 방어로 막을 수 있다.
#       TurnManager가 그 차례를 실제로 시작할 때 begin(원래 도구를 맡아 두고 교체), 차례가 넘어갈 때 restore(되돌림)를 부른다. 쉬는 차례에는 쓰이지 않고 다음 차례로 미뤄진다.
class_name ToolTrickCommand
extends GameCommand

var target_player: int = -1


func _init(acting_player: int = -1, target: int = -1) -> void:
	super()
	sender_id = acting_player
	target_player = target
	command_name = "ToolTrick"


## 걸 수 있는 상대: 레이스에 남아 있고 아직 트릭에 걸리지 않은 다른 사람.
static func targets(game: GameState, player_id: int) -> Array[int]:
	return StatusCardCommand.targets(game, player_id).filter(func(other: int) -> bool: return not game.tool_tricks.has(other))


## 바꿀 수 있는 도구: 공개된 도구 중 지금 가진 것과 다른 것.
static func candidates(game: GameState, player_id: int) -> Array[StringName]:
	var held: BaseJudgmentTool = game.swapped_tools.get(player_id, game.tools.get(player_id))
	var result: Array[StringName] = []
	for id: StringName in ToolRegistry.ALL_IDS:
		if ReleaseGate.tool_open(id) and GameData.enabled("dice", id) and (held == null or held.tool_id != id):
			result.append(id)
	return result


static func curse(game: GameState, by_player: int, target: int) -> void:
	var pool: Array[StringName] = candidates(game, target)
	if pool.is_empty():
		return
	game.record_effect(target, "tool_trick", game.tool_tricks.get(target, &""))
	game.tool_tricks[target] = pool[game.rng.randi_range(0, pool.size() - 1)]
	game.tool_tricked.emit(by_player, target, StringName(game.tool_tricks[target]))


## 차례 시작: 걸린 트릭이 있으면 판정 도구를 바꾼다. 그사이 증강으로 같은 도구를 얻었으면 다시 뽑는다. 바꿨으면 true.
static func begin(game: GameState, player_id: int) -> bool:
	if not game.tool_tricks.has(player_id):
		return false
	var id: StringName = StringName(game.tool_tricks[player_id])
	game.tool_tricks.erase(player_id)
	if (game.tools[player_id] as BaseJudgmentTool).tool_id == id:
		var pool: Array[StringName] = candidates(game, player_id)
		if pool.is_empty():
			return false
		id = pool[game.rng.randi_range(0, pool.size() - 1)]
	game.swapped_tools[player_id] = game.tools[player_id]
	game.tools[player_id] = ToolRegistry.create(id)
	return true


## 차례가 넘어갈 때: 맡아 둔 원래 도구를 돌려준다. 돌려받은 사람들.
static func restore(game: GameState) -> Array[int]:
	var back: Array[int] = []
	for player_id: int in game.swapped_tools:
		game.tools[player_id] = game.swapped_tools[player_id]
		back.append(player_id)
	game.swapped_tools.clear()
	return back


func can_execute(_ctx: RuleContext) -> bool:
	return state != null and targets(state, sender_id).has(target_player)


func _run() -> void:
	curse(state, sender_id, target_player)
