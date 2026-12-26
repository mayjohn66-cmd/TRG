# File: res://core_engine/commands/counter_command.gd
# Class: class_name CounterCommand
# Role: 방어 카드 CNT_02~08 실행 - 공격 기록 하나의 피해를 되돌리고(말 위치·휴식·밴·기록 복원) 카드별 후속 효과를 적용한다.
class_name CounterCommand
extends GameCommand

var card_id: StringName = &""
var attack_id: int = -1


func _init(acting_player: int = -1, counter_id: StringName = &"", target_attack: int = -1) -> void:
	super()
	sender_id = acting_player
	card_id = counter_id
	attack_id = target_attack
	command_name = "Counter"


func can_execute(_ctx: RuleContext) -> bool:
	return state != null and CardCounter.answers(state, card_id, state.get_attack(attack_id))


func _run() -> void:
	var entry: Dictionary = state.get_attack(attack_id)
	var attacker: int = int(entry.get("attacker", -1))
	if card_id == &"CNT_16":
		# 계획대로 [기타 방어]: 피해는 그대로 두고(되돌리지 않음) 카드 3장 (손패가 가득 차면 넘치는 만큼 못 받는다)
		entry["countered"] = true
		entry["absorbed"] = true  # 그대로 맞았다: 단체 이동 카드의 정산에서 빠지지 않는다 (MassShift)
		for _i: int in CardRegistry.param(&"CNT_16", CardCounter.PLANNED_DRAW):
			state.draw_card(sender_id)
		return
	if entry["kind"] == CardCounter.TRAP:
		_remove_trap(entry)
	state.undo_attack(entry)
	if not state.stat_counted_block(sender_id, int(entry.get("serial", -1))):
		state.add_stat(sender_id, VictoryLaw.BLOCKS)  # 5중 나생문: 방어 카드로 막았다 ([기타 방어]는 위에서 빠졌다)
	match card_id:
		&"CNT_08":
			pass  # 이쪽을 봐라!: 잡기 피해만 복원하며 공격자에게 되갚지 않는다.
		&"CNT_09", &"CNT_10":
			state.draw_card(sender_id)  # 비상 식량(잡기)·민트초코(공격 카드): 막고 카드 1장을 얻는다 (손패가 가득 차면 얻지 못한다)
		&"CNT_11":
			# 긴급수리: 막은 공격 카드를 내 손패로 가져온다 (손패가 가득 차면 못 가져온다)
			var attack_card: StringName = StringName(entry.get("card_id", &""))
			if CardRegistry.DECK_COMPOSITION.has(attack_card):
				state.give_card(sender_id, attack_card)
		&"CNT_02":
			var striker: PlayerPawn = state.get_pawn(int(entry["attacker_pawn"]))
			if striker != null and striker.has_left_start and not striker.is_finished:
				state.counter_retaliation = true  # 되갚기 사출은 처치·사출 법전 기록에 넣지 않는다
				state.send_to_start(striker, sender_id)
				state.counter_retaliation = false
		&"CNT_03":
			reflect(state, entry, sender_id)
		&"CNT_05":
			var mover: PlayerPawn = _victim_leader(entry)
			if mover != null:
				MoveExecutor.forced_advance(state, mover, CardRegistry.param(&"CNT_05", CardCounter.CYCLONE_STEPS))
		&"CNT_06":
			if attacker >= 1:
				var stolen: StringName = state.steal_random_card(attacker, state.rng)
				if stolen != &"" and not state.give_card(sender_id, stolen):
					(state.hands[attacker] as Array).append(stolen)  # 내 손패가 가득 차면 돌려준다
		&"CNT_07":
			# 도굴꾼: 걸린 함정은 발동하지 않고(되돌림) 그 함정 카드를 내 패로 가져온다
			var trap_card: StringName = StringName(entry.get("trap_id", ""))
			if CardRegistry.get_card(trap_card) != null:
				state.give_card(sender_id, trap_card)


## 우노 리버스: 되돌린 공격 카드를 공격한 사람에게 돌려준다 (해킹은 같은 효과, 그 밖의 카드는 공격자 선두 말 사출).
## 1.3.1: 밴·스킵·이의 있음은 [너프 발동]이라 공격이 아니다 (반사할 일이 없다).
static func reflect(game: GameState, entry: Dictionary, reflector: int) -> void:
	var attacker: int = int(entry.get("attacker", -1))
	if attacker < 1:
		return
	match StringName(entry.get("card_id", &"")):
		&"ACT_23":
			game.hacked_turns[attacker] = int(game.hacked_turns.get(attacker, 0)) + 1  # 전문적 해킹 반사: 해킹을 건 사람의 다음 턴이 자동 진행
		&"ACT_30":
			ToolTrickCommand.curse(game, reflector, attacker)  # 트릭 반사: 건 사람의 다음 차례 판정 도구가 바뀐다
		_:
			var front: PlayerPawn = game.front_pawn_of(attacker)
			if front != null:
				game.counter_retaliation = true  # 되갚기 사출은 처치·사출 법전 기록에 넣지 않는다
				game.send_to_start(front, reflector)
				game.counter_retaliation = false


func _victim_leader(entry: Dictionary) -> PlayerPawn:
	for pawn_id: Variant in (entry["pawns"] as Dictionary).keys():
		var pawn: PlayerPawn = state.get_pawn(int(pawn_id))
		if pawn != null and pawn.carrier == null and pawn.has_left_start and not pawn.is_finished:
			return pawn
	return null


func _remove_trap(entry: Dictionary) -> void:
	var tile_index: int = int(entry.get("trap_tile", -1))
	if not state.board.is_valid_tile(tile_index):
		return
	var tile: TileNode = state.board.get_tile(tile_index)
	for attachment: TileAttachment in tile.attachments.duplicate():
		if attachment.attachment_id == String(entry.get("trap_id", "")) and attachment.owner_id == int(entry.get("attacker", -1)):
			tile.remove_attachment(attachment)
			return
