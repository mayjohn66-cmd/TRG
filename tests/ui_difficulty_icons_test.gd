## Difficulty selection only: actual button input, image states, records and idle cleanup.
extends SceneTree

var failures: Array[String] = []
var picker: FireLevelPicker
var selected: Array[int] = []

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func capture(label: String) -> void:
	var folder := OS.get_environment("DIFFICULTY_ICONS_CAPTURE_DIR")
	if folder.is_empty(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label+".png"))

func click(button: Button) -> void:
	var at := button.get_global_transform_with_canvas()*(button.size*0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	root.push_input(motion,true)
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.global_position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.pressed = down
		root.push_input(event,true)
		await process_frame

func run() -> void:
	create_timer(35).timeout.connect(func() -> void: printerr("UI_DIFFICULTY_ICONS_FAIL timeout"); quit(1))
	# Test-only in-memory profile: status rendering must not write player records.
	PlayerSave.use_browser = false
	PlayerSave._data = PlayerSave.blank()
	PlayerSave._data["cleared_buldak"] = {"2":{"clears":1,"best_round":18},"4":{"clears":1,"best_round":24}}
	PlayerSave._loaded = true
	var records := PlayerSave.data().duplicate(true)
	var bg := ColorRect.new()
	bg.color = Color("fbf6df")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	picker = FireLevelPicker.create(1)
	picker.position = Vector2(365,190)
	picker.size = Vector2(620,350)
	root.add_child(picker)
	picker.level_chosen.connect(func(value: int) -> void: selected.append(value))
	await process_frame
	await process_frame
	root.notify_mouse_entered()
	check(picker._carousel,"1.4.0 builds use the arrow + badge carousel")
	check(DifficultyArt.FACES.get_width()<=1024,"face atlas stays within its bounded UI import size")
	for texture: Texture2D in [DifficultyArt.FLAME,DifficultyArt.CROWN,DifficultyArt.LOCK]:
		check(texture.get_width()<=128 and texture.get_image().detect_alpha()!=Image.ALPHA_NONE,"small status art retains alpha and bounded import size")
	var levels: Array[int] = BotTemper.training_levels()
	check(levels==[1,2,3,4,5,BotTemper.LAVA],"six steps including Lv.6 lava")
	check(picker._cells.size()==levels.size(),"one badge per step")
	var plate: Label = picker.find_child("FirePlateText",true,false)
	var hint: Label = picker.find_child("LavaHint",true,false)
	for level: int in levels:
		await click(picker._cells[level])
		check(picker.level==level and picker._face.level==mini(level,5) and picker._bowl.level==mini(level,5),"badge input updates face, bowl and selected difficulty together (Lv.%d)" % level)
		check(plate.text==BotTemper.label(level),"centre plate shows only the level name (Lv.%d)" % level)
		check(picker._record_icon.visible==(level in [2,4]),"the record pill shows a crown only for conquered steps (Lv.%d)" % level)
		check(picker._record_icon.kind==(&"crown" if level in [2,4] else &"lock"),"the selected record uses the actual completion state (Lv.%d)" % level)
		for step: int in levels:
			var badge: Button = picker._cells[step]
			check(badge.button_pressed==(step==level),"only the chosen badge is pressed")
			var art: Texture2D = DifficultyArt.LOCK if step==BotTemper.LAVA else (DifficultyArt.CROWN if step in [2,4] else null)
			var shown: Texture2D = (badge.icon as AtlasTexture).atlas if badge.icon!=null else null
			check(badge.text=="Lv.%d" % step and shown==art,"badge Lv.%d shows its state as an icon independently of selection (got %s)" % [step,badge.text])
		check(hint.text.is_empty()==(level!=BotTemper.LAVA),"lava lock hint shows only on the locked Lv.6")
		check(picker.can_start()==(level!=BotTemper.LAVA),"locked lava can be browsed but not started")
		for alternate: bool in [false,true]:
			var region := DifficultyArt.face_region(mini(level,5),alternate)
			check(region.has_area() and Rect2(Vector2.ZERO,DifficultyArt.FACES.get_size()).encloses(region),"all ten expression frames are nonempty and inside their atlas")
		picker._face._reaction = 1.0
		picker._face._time = 0.2
		picker._face.queue_redraw()
		await capture("level_%d" % level)
	check(picker._conquer_label.text.contains("2 / %d" % levels.size()),"conquest count reads 2 of 6")
	# 화살표: 끝에서 끝으로 돌아간다
	var before := selected.size()
	await click(picker.find_child("FireNext",true,false))
	check(picker.level==1,"next arrow wraps from Lv.6 to Lv.1")
	await click(picker.find_child("FirePrev",true,false))
	check(picker.level==BotTemper.LAVA,"previous arrow wraps from Lv.1 to Lv.6")
	check(selected.size()==before+2,"each arrow click emits one selection")
	selected.resize(before)
	check(selected==levels,"each actual badge click emits exactly one selection")
	check(PlayerSave.data()==records,"selection and animated icons never alter completion records")
	picker.hide()
	await process_frame
	check(not picker._face.is_processing() and not picker._bowl.is_processing(),"hidden selector stops animated face and bowl")
	picker.show()
	await process_frame
	check(picker._face.is_processing(),"visible selector resumes its facial animation")
	picker.queue_free()
	await process_frame
	# The production menu must route the same real button clicks to GameSession.
	var menu: StartMenu = (load("res://scenes/start_menu.tscn") as PackedScene).instantiate()
	menu.change_scene_enabled = false
	root.add_child(menu)
	menu.open_training()
	for index: int in 4: await process_frame
	var embedded: FireLevelPicker = menu.find_child("FireLevelPicker",true,false)
	check(embedded!=null and embedded.is_visible_in_tree(),"the actual training menu embeds the painted selector")
	for level: int in [2,5]:
		await click(embedded._cells[level])
		check(GameSession.bot_difficulty()==level and embedded.level==level,"production menu input persists the requested difficulty")
		embedded._face._reaction = 1.0
		embedded._face.queue_redraw()
		await capture("training_level_%d" % level)
	check(PlayerSave.data().get("cleared_buldak")==records.get("cleared_buldak"),"production selection preserves the user's completion records")
	menu.queue_free()
	await process_frame
	if failures.is_empty():
		print("UI_DIFFICULTY_ICONS_OK")
		quit(0)
	else:
		for failure: String in failures: printerr("UI_DIFFICULTY_ICONS_FAIL: "+failure)
		quit(1)
