# File: res://core_engine/player_save.gd
# Class: class_name PlayerSave
# Role: 로그인 없이 같은 브라우저에서 이어지는 영구 기록 (익명 #태그·닉네임·언어·누적 판 수·특수 승리 법전 달성·불닭 난이도별 클리어).
#       user://player_save.json(웹은 IndexedDB)과 브라우저 localStorage["trg_player_save_v1"] 두 곳에 같은 JSON을 쓰고,
#       읽을 때는 둘을 합친다 (한쪽이 지워져도 다른 쪽에서 살린다). 옛 저장(user://profile.cfg·settings.cfg)은 처음 한 번 옮긴다.
#       기록 코드(TRG1.<Base64>)로 다른 기기·브라우저에 옮길 수 있다. 게임 규칙에는 영향이 없다 (표시용 기록).
class_name PlayerSave
extends RefCounted

const STORAGE_KEY: String = "trg_player_save_v1"
const VERSION: int = 1
const CODE_PREFIX: String = "TRG1."
## 시작 화면의 [최근 플레이] 배지가 가리키는 모드: 놀이터 / 친선 줘팸터 / 익명 줘팸터.
const PLAY_MODES: Array[String] = ["train", "friend", "quick"]
## 웹이 아닐 때 이어하기 링크의 주소 (배포 주소).
## 웹이 아닐 때, 또는 itch.io 안에서(주소가 itch 전용 임시 주소라 즐겨찾기·공유에 못 쓴다) 이어하기 링크의 기준이 되는 대표 주소.
const SHARE_BASE_URL: String = "https://hypereliasmarble.xyz/"
const LEGACY_PROFILE: String = "user://profile.cfg"
const LEGACY_SETTINGS: String = "user://settings.cfg"

## 저장 파일 경로 (검사는 다른 경로를 쓴다).
static var storage_path: String = "user://player_save.json"
## 브라우저 localStorage에도 쓰는가 (웹에서만, 검사는 끈다).
static var use_browser: bool = OS.has_feature("web")

static var _data: Dictionary = {}
static var _loaded: bool = false
static var _url_checked: bool = false
static var _url_applied: bool = false


## 비어 있는 기록.
static func blank() -> Dictionary:
	return {
		"v": VERSION,
		"player_tag": "",
		"nickname": "",
		"lang": "",
		"match_count": 0,
		"finished_count": 0,
		"win_count": 0,
		"cleared_laws": [],
		"cleared_buldak": {},
		"notes_seen": "",
		"last_mode": "",
		"achievements": [],
		"ach_counts": {},
		"toured_boards": [],
		"law_boards": [],
		"saved_at": 0,
	}


static func data() -> Dictionary:
	_ensure_loaded()
	return _data


static func get_value(key: String, fallback: Variant = null) -> Variant:
	return data().get(key, fallback)


## 값을 바꾸고 바로 저장한다.
static func set_value(key: String, value: Variant) -> void:
	_ensure_loaded()
	if _data.get(key) == value:
		return
	_data[key] = value
	save()


static func save() -> void:
	_ensure_loaded()
	_data["saved_at"] = int(Time.get_unix_time_from_system())
	var text: String = JSON.stringify(_data)
	var file: FileAccess = FileAccess.open(storage_path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)
		file.close()
	if use_browser:
		JavaScriptBridge.eval("try { window.localStorage.setItem(%s, %s); } catch (e) {}" % [JSON.stringify(STORAGE_KEY), JSON.stringify(text)], true)
		sync_browser_url()  # 주소창도 지금 기록의 이어하기 링크로


## 다시 읽게 한다 (검사·기록 코드 불러오기 뒤).
static func reset_cache() -> void:
	_data = {}
	_loaded = false


# --- 특수 승리 법전 -----------------------------------------------------------------------------

static func cleared_laws() -> Array:
	return (data().get("cleared_laws", []) as Array).duplicate()


static func law_count() -> int:
	return cleared_laws().size()


static func has_law(law_id: String) -> bool:
	return cleared_laws().has(law_id)


## 이 법전으로 졸업했다: 처음이면 기록하고 true.
static func mark_law(law_id: String) -> bool:
	if not LawRegistry.ALL_IDS.has(law_id) or has_law(law_id):
		return false
	var laws: Array = cleared_laws()
	laws.append(law_id)
	laws.sort()
	_data["cleared_laws"] = laws
	save()
	return true


# --- 불닭 난이도 ------------------------------------------------------------------------------

## 난이도의 기록: {"clears": 1위 횟수, "best_round": 가장 빨리 1위한 라운드} (없으면 빈 사전).
static func buldak_record(level: int) -> Dictionary:
	var records: Dictionary = data().get("cleared_buldak", {})
	return (records.get(str(level), {}) as Dictionary).duplicate()


static func buldak_cleared(level: int) -> bool:
	return int(buldak_record(level).get("clears", 0)) > 0


## 놀이터에서 1위: 클리어 횟수를 올리고 최단 라운드를 고친다. 최단 기록을 새로 세웠으면 true.
static func record_buldak(level: int, round_number: int) -> bool:
	if not BotTemper.training_levels().has(level) or round_number <= 0:
		return false
	var records: Dictionary = (data().get("cleared_buldak", {}) as Dictionary).duplicate(true)
	var entry: Dictionary = records.get(str(level), {})
	var best: int = int(entry.get("best_round", 0))
	var improved: bool = best <= 0 or round_number < best
	entry["clears"] = int(entry.get("clears", 0)) + 1
	entry["best_round"] = round_number if improved else best
	records[str(level)] = entry
	_data["cleared_buldak"] = records
	save()
	return improved


# --- 도전과제 (1.4.0, HANDOFF-073) -----------------------------------------------------------
# 달성한 도전과제 ID 목록 · 누적 카운터(목표치에서 멈춘다) · 결과 화면까지 마친 보드 · 보드별 법전(LAW_02:G 등, 1.4.0부터).
# 소급(ACH_01·07·08·09·11·13~16)은 기존 법전·불닭 기록에서 조용히 채운다 (토스트 없음). ACH_12는 보드가 기록에 없어 소급하지 않는다.

static func achievements() -> Array:
	return (data().get("achievements", []) as Array).duplicate()


static func has_achievement(id: Variant) -> bool:
	return achievements().has(str(id))


## 달성한 수 (지금 버전에 열린 것만 센다).
static func achievement_count() -> int:
	return achievements().filter(func(id: Variant) -> bool: return AchievementCatalog.is_open_id(id)).size()


## 도전과제를 달성 처리한다: 처음이면 기록하고 true. save=false면 저장은 부른 쪽이 한다.
static func unlock_achievement(id: Variant, save_now: bool = true) -> bool:
	if not AchievementCatalog.has(id) or has_achievement(id):
		return false
	var list: Array = achievements()
	list.append(str(id))
	list.sort()
	_data["achievements"] = list
	if save_now:
		save()
	return true


static func achievement_counter(key: String) -> int:
	return int((data().get("ach_counts", {}) as Dictionary).get(key, 0))


## 누적 카운터를 더한다 (목표치에서 멈춘다). 바뀐 뒤 값.
static func add_achievement_counter(key: String, amount: int, save_now: bool = true) -> int:
	var goal: int = int(AchievementCatalog.COUNTER_GOALS.get(key, 0))
	if goal <= 0 or amount <= 0:
		return achievement_counter(key)
	var counts: Dictionary = (data().get("ach_counts", {}) as Dictionary).duplicate()
	var value: int = mini(int(counts.get(key, 0)) + amount, goal)
	counts[key] = value
	_data["ach_counts"] = counts
	if save_now:
		save()
	return value


## 결과 화면까지 마친 보드 (엘리아스 일주).
static func toured_boards() -> Array:
	return (data().get("toured_boards", []) as Array).duplicate()


static func mark_toured_board(board_id: Variant, save_now: bool = true) -> bool:
	var id: String = str(board_id)
	if not AchievementCatalog.tour_boards().has(StringName(id)) or toured_boards().has(id):
		return false
	var list: Array = toured_boards()
	list.append(id)
	list.sort()
	_data["toured_boards"] = list
	if save_now:
		save()
	return true


## 보드별 법전 달성 (예: "LAW_02:G"). 1.4.0부터 쌓는다.
static func law_boards() -> Array:
	return (data().get("law_boards", []) as Array).duplicate()


static func mark_law_board(key: String, save_now: bool = true) -> bool:
	if key == "" or law_boards().has(key):
		return false
	var list: Array = law_boards()
	list.append(key)
	list.sort()
	_data["law_boards"] = list
	if save_now:
		save()
	return true


## 수인 마을 광장에서 만난 사람 (1.5.0, ACH_38).
static func plaza_hosts() -> Array:
	return (data().get("plaza_hosts", []) as Array).duplicate()


static func mark_plaza_host(host: Variant, save_now: bool = true) -> bool:
	var id: String = str(host)
	if not BeastForest.HOSTS.has(StringName(id)) or plaza_hosts().has(id):
		return false
	var list: Array = plaza_hosts()
	list.append(id)
	list.sort()
	_data["plaza_hosts"] = list
	if save_now:
		save()
	return true


## 달성 마스크 (AchievementCatalog 순서: 0~29 = 1.4.0 30종, 30~39 = 1.5.0 10종).
static func achievements_mask() -> int:
	var mask: int = 0
	for id: Variant in achievements():
		var index: int = AchievementCatalog.index_of(id)
		if index != -1:
			mask |= 1 << index
	return mask


static func toured_mask() -> int:
	var mask: int = 0
	for index: int in AchievementCatalog.tour_boards().size():
		if toured_boards().has(str(AchievementCatalog.tour_boards()[index])):
			mask |= 1 << index
	return mask


## 기존 기록(법전 수집·놀이터 정복·1위 횟수)에 대응하는 도전과제를 조용히 채운다. 새로 채웠으면 true (저장은 부른 쪽이).
static func apply_retroactive() -> bool:
	_ensure_loaded()
	var wanted: Array[String] = []
	if int(_data.get("win_count", 0)) > 0 or buldak_mask() != 0 or buldak_cleared(BotTemper.LAVA):
		wanted.append("ACH_01")
	if buldak_cleared(3):
		wanted.append("ACH_07")
	if buldak_cleared(5):
		wanted.append("ACH_08")
	if buldak_cleared(BotTemper.LAVA):
		wanted.append("ACH_09")
	if law_count() > 0:
		wanted.append("ACH_11")
	if has_law("LAW_10"):
		wanted.append("ACH_13")
	if has_law("LAW_11"):
		wanted.append("ACH_14")
	if has_law("LAW_05"):
		wanted.append("ACH_15")
	if has_law("LAW_12"):
		wanted.append("ACH_33")
	if has_law("LAW_13"):
		wanted.append("ACH_34")
	if law_count() >= LawRegistry.open_ids().size():
		wanted.append("ACH_16")
	var changed: bool = false
	for id: String in wanted:
		changed = unlock_achievement(id, false) or changed
	return changed


# --- 도전과제 기록 코드 꼬리 (짧은 코드 뒤 "-" + base32 10글자) ----------------------------------
# 비트: 0~29 달성 마스크 · 30~34 사출(0~30) · 35~39 방어(0~20) · 40~43 풀 파워(0~10) · 44~48 보드 일주 = 49비트 -> base32 10글자(50비트).
const ACH_ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"  # Crockford base32 (I·L·O·U 없음)
const ACH_CHARS: int = 10
# 1.5.0 확장 (HANDOFF-101 M5): ACH_31~40을 하나라도 달성했으면 꼬리 끝에 base32 2글자(10비트 = 달성 마스크 30~39)를 더 붙인다.
# 그때는 셋째 바이트를 00이어도 항상 넣는다: 하이픈이 빠진 코드도 길이(18)만으로 예전 코드(4·6·14·16)와 구별된다. 하나도 없으면 1.4.0 코드 그대로다.
const ACH_BASE_COUNT: int = 30
const ACH_EXTRA_CHARS: int = 2


static func achievement_bits() -> int:
	var bits: int = achievements_mask() & 0x3FFFFFFF
	bits |= mini(achievement_counter(AchievementCatalog.KILLS), 31) << 30
	bits |= mini(achievement_counter(AchievementCatalog.DEFENSES), 31) << 35
	bits |= mini(achievement_counter(AchievementCatalog.FULL_POWER), 15) << 40
	bits |= (toured_mask() & 31) << 44
	return bits


## ACH_31~40 달성 비트 (10비트).
static func achievement_extra_bits() -> int:
	return (achievements_mask() >> ACH_BASE_COUNT) & 0x3FF


static func encode_achievement_bits(bits: int, chars: int = ACH_CHARS) -> String:
	var text: String = ""
	for i: int in chars:
		text = ACH_ALPHABET[(bits >> (5 * i)) & 31] + text
	return text


## 꼬리 글자를 비트로 (잘못되면 -1).
static func decode_achievement_bits(text: String, chars: int = ACH_CHARS) -> int:
	var raw: String = text.strip_edges().to_upper()
	if raw.length() != chars:
		return -1
	var bits: int = 0
	for ch: String in raw:
		var value: int = ACH_ALPHABET.find(ch)
		if value == -1:
			return -1
		bits = (bits << 5) | value
	return bits


## 비트를 기록 사전 조각으로 ({"achievements", "ach_counts", "toured_boards"}). 목표치를 넘는 값은 목표치로.
## extra = ACH_31~40 비트 (구형 코드는 0 = 미달성).
static func achievement_fields(bits: int, extra: int = 0) -> Dictionary:
	var list: Array = []
	var mask: int = (bits & 0x3FFFFFFF) | (extra << ACH_BASE_COUNT)
	for index: int in AchievementCatalog.DEFS.size():
		if mask & (1 << index):
			list.append(str(AchievementCatalog.DEFS[index]["id"]))
	var counts: Dictionary = {}
	var raw: Dictionary = {AchievementCatalog.KILLS: (bits >> 30) & 31, AchievementCatalog.DEFENSES: (bits >> 35) & 31, AchievementCatalog.FULL_POWER: (bits >> 40) & 15}
	for key: String in raw:
		if int(raw[key]) > 0:
			counts[key] = mini(int(raw[key]), int(AchievementCatalog.COUNTER_GOALS[key]))
	var boards: Array = []
	for index: int in AchievementCatalog.tour_boards().size():
		if (bits >> 44) & (1 << index):
			boards.append(str(AchievementCatalog.tour_boards()[index]))
	return {"achievements": list, "ach_counts": counts, "toured_boards": boards}


# --- 짧은 기록 코드 · 이어하기 링크 ------------------------------------------------------------
# 짧은 코드: 태그 4자 + '-' + 법전 앞 8종 비트(16진 2자) + [9번째 이후 법전 비트(상위 3비트) + 불닭 5단계 비트(하위 5비트)](16진 2자). 예: 4BGC-A51F (닉네임까지면 에르핀#4BGC-A51F).
# LAW_09(방해령 허리케인 포스!!)부터는 법전 비트가 8개를 넘어서, 불닭 비트 바이트의 남는 상위 비트에 넣는다 (9번째 법전이 없으면 예전 코드와 똑같다).
# 담는 것은 태그와 클리어 여부뿐이다 (최단 라운드·판 수는 이 브라우저의 기록에만 남는다).

## 법전 달성 비트 (LawRegistry.ALL_IDS 순서, LAW_01이 1비트). 8번째 비트(LAW_09)부터는 코드에서 불닭 바이트 상위 비트로 옮겨 담는다.
static func laws_mask() -> int:
	var mask: int = 0
	for index: int in LawRegistry.ALL_IDS.size():
		if has_law(LawRegistry.ALL_IDS[index]):
			mask |= 1 << index
	return mask


## 불닭 5단계 클리어 비트 (Lv.1이 1비트).
static func buldak_mask() -> int:
	var mask: int = 0
	for level: int in BotTemper.ALL:
		if buldak_cleared(level):
			mask |= 1 << (level - 1)
	return mask


## 지금 기록의 짧은 코드 (예: 4BGC-A51F). 1.4.0: Lv.6 용암을 정복했거나 12번째 법전부터는 셋째 바이트가 붙는다 (예: 4BGC-A51F01).
## 셋째 바이트 = Lv.6 용암 비트(0) + 12번째 이후 법전 비트(1~). 없으면 예전 코드 그대로다.
static func short_code() -> String:
	var laws: int = laws_mask()
	var code: String = "%s-%02X%02X" % [str(get_value("player_tag", "")), laws & 0xFF, buldak_mask() | (((laws >> 8) & 7) << 5)]
	var extra: int = (1 if buldak_cleared(BotTemper.LAVA) else 0) | ((laws >> 11) << 1)
	var ach_extra: int = achievement_extra_bits()
	code += "%02X" % extra if extra != 0 or ach_extra != 0 else ""
	# 1.4.0 도전과제: 업적·카운터가 하나라도 있으면 "-" + base32 10글자 (없으면 예전 코드 그대로, HANDOFF-073 Q3)
	var bits: int = achievement_bits()
	if bits == 0 and ach_extra == 0:
		return code
	return code + "-" + encode_achievement_bits(bits) + (encode_achievement_bits(ach_extra, ACH_EXTRA_CHARS) if ach_extra != 0 else "")


## 짧은 코드를 읽는다: "4BGC-A51F" 또는 "닉네임#4BGC-A51F" (대소문자·앞뒤 공백 무시). 잘못되면 빈 사전.
static func parse_short(text: String) -> Dictionary:
	var raw: String = text.strip_edges()
	var nickname: String = ""
	var hash_at: int = raw.rfind("#")
	if hash_at >= 0:
		nickname = raw.substr(0, hash_at).strip_edges()
		raw = raw.substr(hash_at + 1)
	var regex := RegEx.create_from_string("^([A-Za-z0-9]{4})-([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})?(?:-([0-9A-Za-z]{10})([0-9A-Za-z]{2})?)?$")
	var found: RegExMatch = regex.search(raw.strip_edges())
	if found == null:
		return {}
	var tag: String = found.get_string(1).to_upper()
	var laws: int = found.get_string(2).hex_to_int()
	var packed: int = found.get_string(3).hex_to_int()
	var buldak: int = packed & 31
	laws |= (packed >> 5) << 8  # 9번째 이후 법전 비트
	var extra: int = found.get_string(4).hex_to_int() if found.get_string(4) != "" else 0
	if extra & 1:
		buldak |= 1 << (BotTemper.LAVA - 1)  # Lv.6 용암
	laws |= (extra >> 1) << 11  # 12번째 이후 법전 비트
	if not GameSession.is_valid_tag(tag) or (laws >> LawRegistry.ALL_IDS.size()) != 0:
		return {}
	var ach_bits: int = 0
	if found.get_string(5) != "":
		ach_bits = decode_achievement_bits(found.get_string(5))
		if ach_bits < 0 or (ach_bits >> 49) != 0:
			return {}
	var ach_extra: int = 0
	if found.get_string(6) != "":
		ach_extra = decode_achievement_bits(found.get_string(6), ACH_EXTRA_CHARS)
		if ach_extra < 0:
			return {}
	var parsed: Dictionary = {"player_tag": tag, "laws": laws, "buldak": buldak, "nickname": nickname}
	if ach_bits != 0:
		parsed["ach_bits"] = ach_bits  # 1.4.0 도전과제 꼬리가 있을 때만
	if ach_extra != 0:
		parsed["ach_extra"] = ach_extra  # 1.5.0 ACH_31~40
	return parsed


## 짧은 코드·닉네임으로 기록을 되살린다: 그 #태그를 쓰고(닉네임이 있으면 닉네임도) 법전·불닭 클리어는 지금 기록과 합친다(더 높은 기록 유지).
static func import_short(text: String, nickname: String = "") -> bool:
	var parsed: Dictionary = parse_short(text)
	if parsed.is_empty():
		return false
	_ensure_loaded()
	var incoming: Dictionary = blank()
	incoming["player_tag"] = parsed["player_tag"]
	var chosen: String = nickname if nickname != "" else str(parsed["nickname"])
	if GameSession.validate_nickname(chosen) == "":
		incoming["nickname"] = chosen.strip_edges()
	var laws: Array = []
	for index: int in LawRegistry.ALL_IDS.size():
		if int(parsed["laws"]) & (1 << index):
			laws.append(LawRegistry.ALL_IDS[index])
	incoming["cleared_laws"] = laws
	var buldak: Dictionary = {}
	for level: int in BotTemper.ALL + [BotTemper.LAVA]:
		if int(parsed["buldak"]) & (1 << (level - 1)):
			buldak[str(level)] = {"clears": 1, "best_round": 0}  # 최단 라운드는 코드에 없다
	incoming["cleared_buldak"] = buldak
	incoming.merge(achievement_fields(int(parsed.get("ach_bits", 0)), int(parsed.get("ach_extra", 0))), true)
	var merged: Dictionary = merge(_data, incoming)
	merged["player_tag"] = incoming["player_tag"]
	if str(incoming["nickname"]) != "":
		merged["nickname"] = incoming["nickname"]
	_data = merged
	apply_retroactive()  # 구형 1.3.x 코드: 법전·정복 기록에 맞는 도전과제를 조용히 채운다
	save()
	return true


## 짧은 코드든 예전 긴 코드(TRG1.…)든 받아서 불러온다.
static func import_any(text: String) -> bool:
	if text.strip_edges().begins_with(CODE_PREFIX):
		return import_code(text)
	return import_short(tidy_short(text))


## UX-13 (HANDOFF-096): 사람이 치거나 붙여 넣은 짧은 코드를 표준 모양(4BGC-A51F, 4BGC-A51F01-XXXXXXXXXX)으로 다듬는다.
## 공백·전각 글자·소문자·빠지거나 겹친 하이픈을 고친다. [닉네임#]은 그대로 두고, 긴 코드(TRG1.)는 대소문자가 뜻을 가지므로 손대지 않는다.
static func tidy_short(text: String) -> String:
	if text.strip_edges().to_upper().begins_with(CODE_PREFIX):
		return text
	var hash_at: int = text.rfind("#")
	var head: String = text.substr(0, hash_at + 1)
	var tail: String = RoomCode.half_width(text.substr(hash_at + 1)).to_upper()
	var plain: String = RegEx.create_from_string("[^A-Z0-9]").sub(tail, "", true)
	var record: int = plain.length() - 4
	if record not in [4, 6, 14, 16, 18]:
		# 아직 다 치지 않았다: 공백만 걷고 겹친 하이픈을 하나로
		tail = RegEx.create_from_string("[^A-Z0-9-]").sub(tail, "", true)
		return head + RegEx.create_from_string("-{2,}").sub(tail, "-", true)
	var body: int = record if record <= 6 else (6 if record == 18 else record - 10)
	var code: String = "%s-%s" % [plain.substr(0, 4), plain.substr(4, body)]
	return head + (code if record <= 6 else "%s-%s" % [code, plain.substr(4 + body)])


## 이어하기 링크의 쿼리: ?s=4BGC-A51F&n=닉네임 (닉네임이 없으면 s만).
static func share_query() -> String:
	var query: String = "?s=%s" % short_code()
	var nickname: String = str(get_value("nickname", ""))
	if nickname != "":
		query += "&n=%s" % nickname.uri_encode()
	return query


## 내 기록 전용 이어하기 링크 (웹은 지금 페이지 주소, 그 밖은 배포 주소).
static func share_url() -> String:
	var base: String = SHARE_BASE_URL
	if OS.has_feature("web"):
		var here: Variant = JavaScriptBridge.eval("window.location.origin + window.location.pathname", true)
		if here != null:
			base = share_base_for(str(here))
	return base + share_query()


## 지금 페이지 주소(origin + path)에서 이어하기 링크의 기준 주소를 정한다: 빈 값이거나 itch.io 안(*.itch.zone: 주소가 임시 주소이고 쿼리도 전달되지 않는다)이면 대표 주소.
static func share_base_for(page_url: String) -> String:
	var url: String = page_url.strip_edges()
	if url == "" or url.contains("itch.zone") or url.contains("itch.io"):
		return SHARE_BASE_URL
	return url


## 웹: 주소창을 지금 기록의 이어하기 링크로 바꾼다 (새로고침 없이 history.replaceState). 이대로 즐겨찾기하면 기록이 남는다.
static func sync_browser_url() -> void:
	if not use_browser or not GameSession.is_valid_tag(str(get_value("player_tag", ""))):
		return
	JavaScriptBridge.eval("try { history.replaceState(history.state, '', window.location.pathname + %s + window.location.hash); } catch (e) {}" % JSON.stringify(share_query()), true)


## 이어하기 링크로 들어와 기록을 합쳤는가 (시작 메뉴가 한 번 읽고 지운다).
static func consume_url_applied() -> bool:
	_ensure_loaded()
	var applied: bool = _url_applied
	_url_applied = false
	return applied


## 웹 부팅: 주소의 ?s=코드&n=닉네임이 있으면 이 브라우저 기록에 합친다 (링크를 눌러 들어오면 바로 내 기록으로). 합쳤으면 true.
## 기록을 처음 읽을 때 한 번 부른다: 그 전에 무엇이든 저장하면 주소창이 이 브라우저의 기록으로 바뀌어 링크가 사라진다.
static func _apply_url_params() -> bool:
	if not use_browser:
		return false
	var raw: Variant = JavaScriptBridge.eval("(function () { try { var p = new URLSearchParams(window.location.search); return JSON.stringify({ s: p.get('s') || '', n: p.get('n') || '' }); } catch (e) { return '{}'; } })()", true)
	var params: Variant = JSON.parse_string(str(raw)) if raw != null else null
	if not params is Dictionary or str((params as Dictionary).get("s", "")) == "":
		return false
	return import_short(str(params["s"]), str(params.get("n", "")))


# --- 긴 기록 코드 (예전 형식, 불러오기만) ---------------------------------------------------------

## 다른 기기로 옮기는 짧은 코드: TRG1.<JSON Base64>.
static func export_code() -> String:
	var shared: Dictionary = data().duplicate(true)
	shared.erase("saved_at")
	return CODE_PREFIX + Marshalls.utf8_to_base64(JSON.stringify(shared))


## 기록 코드를 읽는다 (잘못되면 빈 사전).
static func decode(code: String) -> Dictionary:
	var text: String = code.strip_edges().replace(" ", "").replace("\n", "")
	if not text.begins_with(CODE_PREFIX):
		return {}
	var raw: String = Marshalls.base64_to_utf8(text.substr(CODE_PREFIX.length()))
	var parsed: Variant = JSON.parse_string(raw)
	if not parsed is Dictionary or not GameSession.is_valid_tag(str((parsed as Dictionary).get("player_tag", ""))):
		return {}
	return parsed


## 기록 코드를 불러온다: 그 코드의 #태그·닉네임을 쓰고, 진행(법전·불닭·판 수)은 지금 기록과 합친다. 성공하면 true.
static func import_code(code: String) -> bool:
	var incoming: Dictionary = decode(code)
	if incoming.is_empty():
		return false
	_ensure_loaded()
	var merged: Dictionary = merge(_data, incoming)
	merged["player_tag"] = str(incoming["player_tag"])
	if GameSession.validate_nickname(str(incoming.get("nickname", ""))) == "":
		merged["nickname"] = str(incoming["nickname"])
	_data = merged
	apply_retroactive()  # 구형 1.3.x 코드: 법전·정복 기록에 맞는 도전과제를 조용히 채운다
	save()
	return true


## 두 기록을 합친다: 태그·닉네임·언어는 a를 우선(비어 있으면 b), 판 수는 큰 쪽, 법전은 합집합, 불닭은 클리어 횟수 큰 쪽·최단 라운드 작은 쪽.
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var result: Dictionary = blank()
	for key: String in ["player_tag", "nickname", "lang", "notes_seen"]:
		var first: String = str(a.get(key, ""))
		result[key] = first if first != "" else str(b.get(key, ""))
	for source: Dictionary in [b, a]:  # 마지막으로 플레이한 모드 (HANDOFF-096): 모르는 값은 버린다
		if PLAY_MODES.has(str(source.get("last_mode", ""))):
			result["last_mode"] = str(source["last_mode"])
	for key: String in ["match_count", "finished_count", "win_count"]:
		result[key] = maxi(int(a.get(key, 0)), int(b.get(key, 0)))
	var laws: Array = []
	for source: Dictionary in [a, b]:
		for law: Variant in source.get("cleared_laws", []):
			if LawRegistry.ALL_IDS.has(str(law)) and not laws.has(str(law)):
				laws.append(str(law))
	laws.sort()
	result["cleared_laws"] = laws
	var buldak: Dictionary = {}
	for source: Dictionary in [a, b]:
		var records: Variant = source.get("cleared_buldak", {})
		if not records is Dictionary:
			continue
		for level: Variant in records:
			var entry: Variant = records[level]
			if not entry is Dictionary or not (BotTemper.ALL + [BotTemper.LAVA]).has(int(str(level))):
				continue
			var key: String = str(int(str(level)))
			var current: Dictionary = buldak.get(key, {"clears": 0, "best_round": 0})
			var best_now: int = int(current["best_round"])
			var best_new: int = int(entry.get("best_round", 0))
			current["clears"] = maxi(int(current["clears"]), int(entry.get("clears", 0)))
			current["best_round"] = best_new if best_now <= 0 else (best_now if best_new <= 0 else mini(best_now, best_new))
			buldak[key] = current
	result["cleared_buldak"] = buldak
	# 도전과제: 달성·보드·보드별 법전은 합집합, 카운터는 큰 쪽 (목표치에서 멈춘다)
	for key: String in ["achievements", "toured_boards", "law_boards", "plaza_hosts"]:
		var union: Array = []
		for source: Dictionary in [a, b]:
			var items: Variant = source.get(key, [])
			if not items is Array:
				continue
			for item: Variant in items:
				var text: String = str(item)
				var valid: bool = text != ""
				match key:
					"achievements":
						valid = AchievementCatalog.has(text)
					"toured_boards":
						valid = AchievementCatalog.tour_boards().has(StringName(text))
					"plaza_hosts":
						valid = BeastForest.HOSTS.has(StringName(text))
				if valid and not union.has(text):
					union.append(text)
		union.sort()
		if key != "plaza_hosts" or not union.is_empty():  # 1.5.0 항목은 있을 때만 (빈 기록은 1.4.x와 똑같다)
			result[key] = union
	var counts: Dictionary = {}
	for source: Dictionary in [a, b]:
		var values: Variant = source.get("ach_counts", {})
		if not values is Dictionary:
			continue
		for key: Variant in values:
			var goal: int = int(AchievementCatalog.COUNTER_GOALS.get(str(key), 0))
			if goal > 0:
				counts[str(key)] = clampi(maxi(int(counts.get(str(key), 0)), int(values[key])), 0, goal)
	result["ach_counts"] = counts
	result["saved_at"] = maxi(int(a.get("saved_at", 0)), int(b.get("saved_at", 0)))
	return result


# --- 읽기 -------------------------------------------------------------------------------------

static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_load_stores()
	if not _url_checked:
		_url_checked = true
		_url_applied = _apply_url_params()
	if apply_retroactive() and not use_browser:
		save()  # 최초 로드 소급 (웹은 다음 저장 때 함께 남는다: 링크를 읽기 전에 주소창을 바꾸지 않게)


static func _load_stores() -> void:
	var from_file: Dictionary = _read_json(_read_file())
	var from_browser: Dictionary = _read_json(_read_browser())
	if from_file.is_empty() and from_browser.is_empty():
		_data = _from_legacy()
		if not use_browser:
			save()  # 웹은 주소의 이어하기 링크를 먼저 읽은 뒤 저장한다 (_ensure_loaded)
		return
	# 더 최근에 저장한 쪽의 태그·닉네임·언어를 우선하고 진행은 합친다
	var newer_first: bool = int(from_file.get("saved_at", 0)) >= int(from_browser.get("saved_at", 0))
	_data = merge(from_file, from_browser) if newer_first else merge(from_browser, from_file)
	if (from_file.is_empty() or from_browser.is_empty()) and not use_browser:
		save()  # 한쪽이 지워졌으면 다시 채운다 (웹은 시작 메뉴가 링크를 읽은 뒤 저장한다)


static func _read_file() -> String:
	if not FileAccess.file_exists(storage_path):
		return ""
	var file: FileAccess = FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text


static func _read_browser() -> String:
	if not use_browser:
		return ""
	var value: Variant = JavaScriptBridge.eval("(function () { try { return window.localStorage.getItem(%s) || ''; } catch (e) { return ''; } })()" % JSON.stringify(STORAGE_KEY), true)
	return str(value) if value != null else ""


static func _read_json(text: String) -> Dictionary:
	if text.strip_edges().is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return {}
	return merge(parsed, blank())  # 빠진 항목을 채우고 값을 정리한다


## 예전 저장(profile.cfg의 닉네임·태그·판 수, settings.cfg의 언어)을 옮긴다.
static func _from_legacy() -> Dictionary:
	var result: Dictionary = blank()
	var profile := ConfigFile.new()
	if profile.load(LEGACY_PROFILE) == OK:
		result["nickname"] = str(profile.get_value("profile", "nickname", ""))
		result["player_tag"] = str(profile.get_value("stats", "tag", ""))
		result["match_count"] = maxi(int(profile.get_value("stats", "match_count", 0)), 0)
		result["finished_count"] = maxi(int(profile.get_value("stats", "finished_count", 0)), 0)
		result["win_count"] = maxi(int(profile.get_value("stats", "win_count", 0)), 0)
	var settings := ConfigFile.new()
	if settings.load(LEGACY_SETTINGS) == OK:
		result["lang"] = str(settings.get_value("game", "language", ""))
	return result
