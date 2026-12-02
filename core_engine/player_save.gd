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
	return code + ("%02X" % extra if extra != 0 else "")


## 짧은 코드를 읽는다: "4BGC-A51F" 또는 "닉네임#4BGC-A51F" (대소문자·앞뒤 공백 무시). 잘못되면 빈 사전.
static func parse_short(text: String) -> Dictionary:
	var raw: String = text.strip_edges()
	var nickname: String = ""
	var hash_at: int = raw.rfind("#")
	if hash_at >= 0:
		nickname = raw.substr(0, hash_at).strip_edges()
		raw = raw.substr(hash_at + 1)
	var regex := RegEx.create_from_string("^([A-Za-z0-9]{4})-([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})([0-9A-Fa-f]{2})?$")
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
	return {"player_tag": tag, "laws": laws, "buldak": buldak, "nickname": nickname}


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
	var merged: Dictionary = merge(_data, incoming)
	merged["player_tag"] = incoming["player_tag"]
	if str(incoming["nickname"]) != "":
		merged["nickname"] = incoming["nickname"]
	_data = merged
	save()
	return true


## 짧은 코드든 예전 긴 코드(TRG1.…)든 받아서 불러온다.
static func import_any(text: String) -> bool:
	if text.strip_edges().begins_with(CODE_PREFIX):
		return import_code(text)
	return import_short(text)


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
	save()
	return true


## 두 기록을 합친다: 태그·닉네임·언어는 a를 우선(비어 있으면 b), 판 수는 큰 쪽, 법전은 합집합, 불닭은 클리어 횟수 큰 쪽·최단 라운드 작은 쪽.
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var result: Dictionary = blank()
	for key: String in ["player_tag", "nickname", "lang", "notes_seen"]:
		var first: String = str(a.get(key, ""))
		result[key] = first if first != "" else str(b.get(key, ""))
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
