# File: res://tests/test_player_save.gd
# Class: class_name TestPlayerSave
# Role: 영구 기록(PlayerSave) 검사 - 태그 유지, 옛 저장 이전, 두 저장소 합치기, 법전·불닭 기록, 기록 코드 왕복
class_name TestPlayerSave
extends TestCase

const PATH: String = "user://test_player_save.json"

var _saved_path: String = ""
var _saved_browser: bool = false


func setup() -> void:
	_saved_path = PlayerSave.storage_path
	_saved_browser = PlayerSave.use_browser
	PlayerSave.storage_path = PATH
	PlayerSave.use_browser = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()


func cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.storage_path = _saved_path
	PlayerSave.use_browser = _saved_browser
	PlayerSave.reset_cache()
	super()


func test_record_survives_a_reload() -> void:
	setup()
	PlayerSave.set_value("player_tag", "AB23")
	PlayerSave.set_value("nickname", "말랑")
	PlayerSave.set_value("lang", "ja")
	PlayerSave.reset_cache()  # 새로고침
	check_eq(str(PlayerSave.get_value("player_tag")), "AB23", "태그를 다시 읽는다")
	check_eq(str(PlayerSave.get_value("nickname")), "말랑", "닉네임을 다시 읽는다")
	check_eq(str(PlayerSave.get_value("lang")), "ja", "언어를 다시 읽는다")
	cleanup()


func test_laws_and_buldak_records() -> void:
	setup()
	check(PlayerSave.mark_law("LAW_04"), "처음 달성한 법전은 기록한다")
	check(not PlayerSave.mark_law("LAW_04"), "같은 법전은 두 번 세지 않는다")
	check(not PlayerSave.mark_law("NOT_A_LAW"), "모르는 법전은 무시한다")
	PlayerSave.mark_law("LAW_01")
	check_eq(PlayerSave.law_count(), 2, "법전 2/8")
	check(PlayerSave.record_buldak(4, 18), "첫 클리어는 최단 기록")
	check(not PlayerSave.record_buldak(4, 22), "더 늦은 클리어는 최단 기록이 아니다")
	check(PlayerSave.record_buldak(4, 15), "더 빠른 클리어는 최단 기록을 고친다")
	check_eq(PlayerSave.buldak_record(4), {"clears": 3, "best_round": 15}, "클리어 3회, 최고 15라운드")
	check(not PlayerSave.buldak_cleared(5), "핵불닭은 아직 미정복")
	PlayerSave.reset_cache()
	check(PlayerSave.has_law("LAW_04") and PlayerSave.buldak_cleared(4), "새로고침 뒤에도 남는다")
	cleanup()


func test_merge_keeps_progress_from_both_stores() -> void:
	var a: Dictionary = PlayerSave.blank()
	a.merge({"player_tag": "AAAA", "cleared_laws": ["LAW_02"], "cleared_buldak": {"1": {"clears": 2, "best_round": 20}}, "win_count": 3}, true)
	var b: Dictionary = PlayerSave.blank()
	b.merge({"player_tag": "BBBB", "nickname": "교주", "cleared_laws": ["LAW_05", "LAW_02"], "cleared_buldak": {"1": {"clears": 1, "best_round": 12}, "3": {"clears": 1, "best_round": 25}}, "win_count": 1}, true)
	var merged: Dictionary = PlayerSave.merge(a, b)
	check_eq(str(merged["player_tag"]), "AAAA", "태그는 앞쪽을 쓴다")
	check_eq(str(merged["nickname"]), "교주", "비어 있으면 다른 쪽으로 채운다")
	check_eq(merged["cleared_laws"], ["LAW_02", "LAW_05"], "법전은 합집합")
	check_eq(merged["cleared_buldak"]["1"], {"clears": 2, "best_round": 12}, "불닭은 큰 횟수·작은 라운드")
	check_eq(int(merged["win_count"]), 3, "판 수는 큰 쪽")
	check(merged["cleared_buldak"].has("3"), "한쪽에만 있는 난이도도 남는다")


func test_save_code_round_trip() -> void:
	setup()
	PlayerSave.set_value("player_tag", "K7PQ")
	PlayerSave.set_value("nickname", "모바일")
	PlayerSave.mark_law("LAW_08")
	PlayerSave.record_buldak(2, 19)
	var code: String = PlayerSave.export_code()
	check(code.begins_with(PlayerSave.CODE_PREFIX) and code.length() < 400, "짧은 기록 코드 (%d자)" % code.length())
	# 다른 기기: 다른 태그와 다른 진행
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	PlayerSave.set_value("player_tag", "ZZZZ")
	PlayerSave.mark_law("LAW_03")
	check(not PlayerSave.import_code("엉뚱한 글"), "잘못된 코드는 거절한다")
	check(not PlayerSave.import_code(PlayerSave.CODE_PREFIX + "%%%"), "깨진 코드는 거절한다")
	check(PlayerSave.import_code("  " + code + "\n"), "붙여 넣은 코드를 불러온다 (앞뒤 공백 허용)")
	check_eq(str(PlayerSave.get_value("player_tag")), "K7PQ", "원래 기기의 태그를 쓴다")
	check_eq(str(PlayerSave.get_value("nickname")), "모바일", "원래 기기의 닉네임을 쓴다")
	check_eq(PlayerSave.cleared_laws(), ["LAW_03", "LAW_08"], "법전은 합친다")
	check(PlayerSave.buldak_cleared(2), "불닭 기록도 옮겨진다")
	cleanup()


func test_legacy_profile_is_migrated_once() -> void:
	setup()
	var legacy := ConfigFile.new()
	var legacy_existed: bool = legacy.load(PlayerSave.LEGACY_PROFILE) == OK
	var backup: String = legacy.encode_to_text() if legacy_existed else ""
	var config := ConfigFile.new()
	config.set_value("profile", "nickname", "옛교주")
	config.set_value("stats", "tag", "OLD2")
	config.set_value("stats", "win_count", 4)
	config.save(PlayerSave.LEGACY_PROFILE)
	PlayerSave.reset_cache()
	check_eq(str(PlayerSave.get_value("player_tag")), "OLD2", "옛 태그를 그대로 옮긴다 (새로 뽑지 않는다)")
	check_eq(str(PlayerSave.get_value("nickname")), "옛교주", "옛 닉네임을 옮긴다")
	check_eq(int(PlayerSave.get_value("win_count")), 4, "옛 1위 횟수를 옮긴다")
	check(FileAccess.file_exists(PATH), "옮긴 뒤 새 저장 파일을 만든다")
	if legacy_existed:
		var restore := ConfigFile.new()
		restore.parse(backup)
		restore.save(PlayerSave.LEGACY_PROFILE)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerSave.LEGACY_PROFILE))
	cleanup()


func test_short_code_is_ten_characters_and_round_trips() -> void:
	setup()
	PlayerSave.set_value("player_tag", "4BGC")
	PlayerSave.set_value("nickname", "에르핀")
	for law: String in ["LAW_01", "LAW_03", "LAW_06", "LAW_08"]:
		PlayerSave.mark_law(law)
	for level: int in [1, 2, 3, 4, 5]:
		PlayerSave.record_buldak(level, 20)
	check_eq(PlayerSave.laws_mask(), 0xA5, "법전 비트: LAW_01·03·06·08 = A5")
	check_eq(PlayerSave.buldak_mask(), 0x1F, "불닭 5단계 비트 = 1F")
	check_eq(PlayerSave.short_code(), "4BGC-A51F", "짧은 코드 9자")
	check_eq(PlayerSave.share_query(), "?s=4BGC-A51F&n=%s" % "에르핀".uri_encode(), "이어하기 링크 쿼리")
	check_eq(PlayerSave.parse_short(" 에르핀#4bgc-a51f "), {"player_tag": "4BGC", "laws": 0xA5, "buldak": 0x1F, "nickname": "에르핀"}, "닉네임#코드, 소문자도 읽는다")
	check(PlayerSave.parse_short("4BG0-A51F").is_empty(), "태그에 없는 글자(0)는 거절")
	check_eq(int(PlayerSave.parse_short("4BGC-A580")["laws"]), 0x4A5, "11번째 법전 비트 = 천원돌파 (1.4.0 M6)")
	check_eq(int(PlayerSave.parse_short("4BGC-A50006")["laws"]), 0x18A5, "12·13번째 법전 비트 = 셋째 바이트 (1.5.0 M4)")
	check(PlayerSave.parse_short("4BGC-A50008").is_empty(), "없는 14번째 법전 비트는 거절")
	check_eq(PlayerSave.parse_short("4BGC-A520"), {"player_tag": "4BGC", "laws": 0x1A5, "buldak": 0, "nickname": ""}, "불닭 바이트 상위 비트 = 9번째 법전 (LAW_09)")
	check(PlayerSave.parse_short("4BGC-A5").is_empty(), "길이가 다르면 거절")
	# 다른 기기: 기록이 적은 브라우저에서 짧은 코드를 넣는다 -> 더 높은 기록으로 합쳐진다
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	PlayerSave.set_value("player_tag", "ZZZZ")
	PlayerSave.mark_law("LAW_02")
	PlayerSave.record_buldak(2, 15)
	check(PlayerSave.import_short("4BGC-A51F", "에르핀"), "짧은 코드로 불러온다")
	check_eq(str(PlayerSave.get_value("player_tag")), "4BGC", "코드의 태그를 쓴다")
	check_eq(str(PlayerSave.get_value("nickname")), "에르핀", "링크의 닉네임을 쓴다")
	check_eq(PlayerSave.law_count(), 5, "법전은 합친다 (4 + 이 브라우저의 1)")
	check_eq(PlayerSave.buldak_mask(), 0x1F, "불닭 5단계 모두 클리어")
	check_eq(int(PlayerSave.buldak_record(2)["best_round"]), 15, "이 브라우저의 최단 라운드는 남는다")
	check_eq(int(PlayerSave.buldak_record(4)["best_round"]), 0, "코드로 온 단계는 최단 라운드 없음")
	check(PlayerSave.import_any("4BGC-0000"), "import_any는 짧은 코드도 받는다")
	check_eq(PlayerSave.law_count(), 5, "더 낮은 코드를 넣어도 기록이 줄지 않는다")
	cleanup()


## 법전이 9종이 되며 법전 비트가 8개를 넘었다: 9번째(LAW_09)는 불닭 바이트의 남는 상위 비트에 담아 예전 코드와 그대로 호환된다.
func test_ninth_law_rides_in_the_spare_bits_of_the_buldak_byte() -> void:
	setup()
	PlayerSave.set_value("player_tag", "4BGC")
	for law: String in ["LAW_01", "LAW_03", "LAW_06", "LAW_08"]:
		PlayerSave.mark_law(law)
	for level: int in [1, 2, 3, 4, 5]:
		PlayerSave.record_buldak(level, 20)
	check_eq(PlayerSave.short_code(), "4BGC-A51F", "9번째 법전이 없으면 예전 코드와 똑같다")
	check(PlayerSave.mark_law("LAW_09"), "방해령 허리케인 포스!! 도장")
	check_eq(PlayerSave.laws_mask(), 0x1A5, "법전 비트 9개")
	check_eq(PlayerSave.short_code(), "4BGC-A53F", "LAW_09는 불닭 바이트 상위 비트 (0x1F | 0x20)")
	check_eq(int(PlayerSave.parse_short("4BGC-A53F")["laws"]), 0x1A5, "읽을 때 다시 9비트로 합친다")
	check_eq(int(PlayerSave.parse_short("4BGC-A53F")["buldak"]), 0x1F, "불닭 비트는 하위 5비트")


func test_share_link_base_is_the_page_but_never_an_itch_temp_address() -> void:
	check_eq(PlayerSave.share_base_for("https://hypereliasmarble.xyz/"), "https://hypereliasmarble.xyz/", "내 도메인에서는 지금 페이지 주소로 이어하기 링크를 만든다")
	check_eq(PlayerSave.share_base_for("https://mayjohn66-cmd.github.io/TRG/"), "https://mayjohn66-cmd.github.io/TRG/", "다른 웹 주소도 지금 페이지 주소를 쓴다")
	check_eq(PlayerSave.share_base_for("https://html-classic.itch.zone/html/123/index.html"), PlayerSave.SHARE_BASE_URL, "itch.io 안(임시 주소)에서는 대표 주소로 링크를 만든다")
	check_eq(PlayerSave.share_base_for(""), PlayerSave.SHARE_BASE_URL, "주소를 못 읽으면 대표 주소")
	check(PlayerSave.SHARE_BASE_URL.begins_with("https://") and not PlayerSave.SHARE_BASE_URL.contains("vercel"), "대표 주소는 죽은 vercel 주소가 아니다")



## 1.4.0 M6 Lv.6 용암: 정복하면 짧은 코드에 셋째 바이트(01)가 붙고, Lv.6을 깨지 않았으면 예전 코드와 똑같다. 옛 코드는 그대로 읽힌다.
func test_lava_level_rides_in_an_optional_third_byte() -> void:
	setup()
	ReleaseGate.preview = true
	PlayerSave.set_value("player_tag", "4BGC")
	for level: int in [1, 2, 3, 4, 5]:
		PlayerSave.record_buldak(level, 20)
	check_eq(PlayerSave.short_code(), "4BGC-001F", "Lv.6을 안 깼으면 예전 9자 코드")
	check(BotTemper.lava_unlocked(), "Lv.5를 깨면 Lv.6 해금")
	check(PlayerSave.record_buldak(BotTemper.LAVA, 30), "Lv.6 정복 기록")
	check_eq(PlayerSave.short_code(), "4BGC-001F01", "셋째 바이트 01 = Lv.6 용암")
	var parsed: Dictionary = PlayerSave.parse_short("4BGC-001F01")
	check_eq(int(parsed["buldak"]), 0x3F, "6단계 모두")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	PlayerSave.reset_cache()
	check(PlayerSave.import_short("4BGC-001F01"), "불러오기")
	check(PlayerSave.buldak_cleared(BotTemper.LAVA), "Lv.6 기록도 옮겨진다")
	cleanup()
