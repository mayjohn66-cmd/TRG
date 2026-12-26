extends SceneTree
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: run.call_deferred()
func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)
func setting(key: String) -> Variant:
	return {"master_volume":GameSession.master_volume,"sfx_volume":GameSession.sfx_volume,"bgm_volume":GameSession.bgm_volume,"voice_volume":GameSession.voice_volume,"audio_muted":GameSession.audio_muted,"sfx_muted":GameSession.sfx_muted,"bgm_muted":GameSession.bgm_muted,"voice_muted":GameSession.voice_muted}[key]
func run() -> void:
	L10n.install()
	ReleaseGate.preview = true
	var box := VBoxContainer.new()
	box.size = Vector2(380,500)
	root.add_child(box)
	LobbyTheme.add_audio_controls(box,LobbyTheme.INK)
	await process_frame
	for row: Array in [["Master", "master_volume", "audio_muted"], ["Sfx", "sfx_volume", "sfx_muted"], ["Bgm", "bgm_volume", "bgm_muted"], ["Voice", "voice_volume", "voice_muted"]]:
		var mute := box.find_child(row[0]+"Mute",true,false) as Button
		var slider := box.find_child(row[0]+"Volume",true,false) as HSlider
		var bounds := mute.get_rect()
		mute.button_pressed = true
		expect(slider.modulate == Color.WHITE, "%s muted slider stays opaque" % row[0])
		expect((slider.get_theme_stylebox("grabber_area") as StyleBoxFlat).bg_color.a == 1.0, "%s muted fill stays opaque" % row[0])
		expect(slider.get_theme_icon("grabber").get_image().get_pixel(10,10).a == 1.0, "%s muted knob stays opaque" % row[0])
		expect(bool(setting(row[2])), "%s still mutes the correct channel" % row[0])
		slider.value = 0.35
		expect(is_equal_approx(float(setting(row[1])),0.35), "%s volume remains live while muted" % row[0])
		mute.button_pressed = false
		expect(not bool(setting(row[2])) and is_equal_approx(slider.value,0.35), "%s restores without resetting volume" % row[0])
		expect(mute.get_rect() == bounds and mute.custom_minimum_size == Vector2(74,28), "%s toggle preserves geometry" % row[0])
		expect(slider.get_theme_icon("grabber").get_size() == Vector2(20,20), "%s knob fits the existing 28px row" % row[0])
	box.queue_free()
	await process_frame
	var board := load("res://scenes/main_board.tscn").instantiate() as MainBoard
	board.instant_roll_for_test = true
	root.add_child(board)
	for i: int in 3: await process_frame
	board._bot.set_enabled(false)
	board.manager.set_process(false)
	var pawn := board.state.get_pawn(board.local_player_id*10+1)
	var host: Button = board._pawn_buttons[0]
	var original_tip := host.tooltip_text
	var rng := board.state.rng.state
	pawn.revenge_boost = true
	board._refresh_all()
	var badge := host.get_node("RevengeBadge") as Label
	expect(badge.text == "+%d" % board._revenge_steps(pawn) and not badge.text.contains("\n"), "badge shows only the actual bonus")
	expect(badge.size.y <= 28 and host.get_rect().size == Vector2(76,88), "compact badge preserves the pawn slot")
	var place := board._pawn_slot_parts[0]["place"] as Label
	expect(badge.visible and not place.visible, "waiting label cannot duplicate the revenge badge")
	pawn.restrained_turns = 1
	board._refresh_all()
	var steps: int = board._revenge_steps(pawn)
	expect(place.visible and place.text == "구속 (+%d)" % steps and not badge.visible and (host.get_node("RevengeGlow") as Control).visible, "bound pawn keeps the flame frame and states the bonus on one line (%s)" % place.text)
	pawn.restrained_turns = 0
	pawn.is_imprisoned = true
	board._refresh_all()
	expect(place.visible and place.text == "감옥 (+%d)" % steps and not badge.visible, "jailed pawn states the bonus on one line (%s)" % place.text)
	for lang: String in ["ko","en","ja"]:
		L10n.set_language(lang)
		board._refresh_all()
		expect(place.get_theme_font("font").get_string_size(place.atr(place.text),HORIZONTAL_ALIGNMENT_LEFT,-1,place.get_theme_font_size("font_size")).x <= 76.0, "%s jailed line fits the 76px slot (%s)" % [lang,place.atr(place.text)])
		expect(lang == "ko" or place.atr(place.text) != place.text, "%s jailed line is translated" % lang)
	L10n.set_language("ko")
	pawn.is_imprisoned = false
	board._refresh_all()
	expect(badge.visible and not place.visible, "released pawn returns to the badge")
	expect(host.tooltip_text.contains(L10n.tf("리벤지 +%d칸 대기중",[board._revenge_steps(pawn)])), "full explanation remains in the tooltip")
	pawn.revenge_boost = false
	board._refresh_all()
	expect(not badge.visible and host.tooltip_text == original_tip, "cleared bonus restores the original tooltip")
	expect(place.visible and place.text != "", "cleared bonus restores the waiting label")
	board._paint_revenge_glow(host, true, 4)
	expect(badge.visible and not place.visible, "painting the badge directly also hides the waiting label")
	board._paint_revenge_glow(host, false)
	expect(not badge.visible and place.visible, "clearing it directly restores the waiting label")
	expect(board.state.rng.state == rng, "badge never rolls gameplay RNG")
	var skin := load("res://scenes/roll_button_skin.gd")
	var normal: AtlasTexture = skin._face(false)
	var pressed: AtlasTexture = skin._face(true)
	expect(normal.region.size == pressed.region.size and not normal.region.intersects(pressed.region), "roll states keep equal separate painted faces")
	expect(normal.atlas.get_width() <= 512 and normal.atlas.get_height() <= 512, "roll sheet stays lightweight")
	expect(board._roll_button.size == Vector2(120,120), "new roll art cannot resize the hit area")
	board.queue_free()
	await process_frame
	for message: String in failures: printerr("UI_POLISH_FAIL ",message)
	print("UI_SETTINGS_BADGE: %d checks, %d failures" % [checks,failures.size()])
	quit(0 if failures.is_empty() else 1)
