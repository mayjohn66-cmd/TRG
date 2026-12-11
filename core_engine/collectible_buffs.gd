# File: res://core_engine/collectible_buffs.gd
# Class: class_name CollectibleBuffs
# Role: 수집품 기물 세트(코롯토·치비구루미)의 공통 패시브 [완주하면 버프]. 그 말이 완주한 사람은 영구 버프를 얻는다.
#       버프는 저장하지 않고 "완주한 수집품 말이 있는가"로 그때그때 계산한다 (스냅샷·되감기에 따로 담을 것이 없다).
#       - 코롯토: 주사위 결과 +1 (영구, 말 하나당 +1)
#       - 치비구루미: 손패 상한 +1 (영구, 말 하나당 +1) + 완주하는 순간 생떼 카드 1장 (GameState.finish_stack)
#         (1.4.0 피드백: 예전 "턴 종료 눈금 절반 확률 재굴림"은 다시 굴려도 안전한 도구 7종에서만 돌아 발동을 거의 느낄 수 없었다)
class_name CollectibleBuffs
extends RefCounted

## 치비구루미 완주 하나당 손패 상한 증가.
const CHIBI_HAND_BONUS: int = 1
const COROTTO_ROLL_BONUS: int = 1


static func _finished_count(state: GameState, player_id: int, sub: GameEnums.PawnSubType) -> int:
	var count: int = 0
	for pawn: PlayerPawn in state.pawns_of(player_id):
		if pawn.is_finished and pawn.kind == GameEnums.PawnKind.COLLECTIBLE and pawn.sub_type() == sub:
			count += 1
	return count


## 코롯토 완주 버프: 모든 굴림 결과에 더해지는 칸수.
static func roll_bonus(state: GameState, player_id: int) -> int:
	return _finished_count(state, player_id, GameEnums.PawnSubType.COLLECT_COROTTO) * COROTTO_ROLL_BONUS


## 치비구루미를 완주시켰는가.
static func chibi_active(state: GameState, player_id: int) -> bool:
	return _finished_count(state, player_id, GameEnums.PawnSubType.COLLECT_CHIBI) > 0


## 치비구루미 완주 버프: 손패 상한에 더해지는 장수.
static func hand_bonus(state: GameState, player_id: int) -> int:
	return _finished_count(state, player_id, GameEnums.PawnSubType.COLLECT_CHIBI) * CHIBI_HAND_BONUS
