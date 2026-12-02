## Eight 2D pawn skills share the announcer clock, including skip and pacing.
class_name V140PawnSkillCutin
extends PawnSkillCutin

const SKILLS: Array[StringName] = [&"jelly_snack", &"sugar_recoat", &"pudding_rush", &"macaron_call", &"domino_push", &"wall_bounce", &"full_spin", &"brick_join"]
var skill: StringName
var partner: TextureRect
var _audio := PresentationAudio.new()
var _audio_started := false
var _fleck: Texture2D
var _mist: Texture2D
var _action := 0.0
var _fade := 0.0
var _powder: Array[TextureRect] = []

func setup_skill(art: Dictionary, tint: Color, id: StringName, other: Dictionary = {}) -> void:
	skill = id
	_fleck = _trimmed_fx("res://assets/fx/common/spark_fleck_v01.png")
	_mist = _trimmed_fx("res://assets/fx/atmosphere/steam_puff_v01.png")
	super.setup(art, tint)
	if id == &"sugar_recoat":
		for i: int in 20:
			var grain := TextureRect.new()
			grain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			grain.texture = _fleck
			grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(grain)
			_powder.append(grain)
	if id in [&"macaron_call", &"domino_push", &"brick_join"]:
		if other.is_empty(): other = PawnArt.load_sprite([PawnArt.BASIC_PATH])
		var atlas := AtlasTexture.new()
		atlas.atlas = other.texture
		atlas.region = other.region
		partner = TextureRect.new()
		partner.texture = atlas
		partner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		partner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		partner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		partner.size = Vector2(86,86)
		partner.pivot_offset = Vector2(43,86)
		add_child(partner)
	set_presentation_time(0, 1.3)

static func sound_cues(id: StringName) -> Array[Dictionary]:
	var first: StringName = {&"jelly_snack": &"hop", &"sugar_recoat": &"ticket_rustle", &"pudding_rush": &"good", &"macaron_call": &"hop", &"domino_push": &"toy_click", &"wall_bounce": &"hop", &"full_spin": &"warp", &"brick_join": &"toy_click"}.get(id, &"hop")
	return [PresentationAudio.cue(.29, first, -9), PresentationAudio.cue(.76, &"toy_click" if id in [&"domino_push", &"brick_join"] else &"card_pick", -10)]

## Pure pose sampling; sounds advance only while the visible announcer is playing.
func set_presentation_time(time: float, duration: float) -> void:
	super.set_presentation_time(time, duration)
	if _sprite == null: return
	_sprite.size = Vector2(190,190)
	_action = clampf((_time - .26) / .66, 0, 1)
	_fade = smoothstep(.12,.26,_time) * (1-smoothstep(1.1,1.3,_time))
	var p := _action
	var bump := sin(p * PI)
	_sprite.rotation = 0
	_sprite.pivot_offset = Vector2(95,190)
	match skill:
		&"jelly_snack":
			var squeeze := sin(clampf(p/.28,0,1)*PI)
			_sprite.scale *= Vector2(1+.18*squeeze,1-.28*squeeze)
			_sprite.position += Vector2(-38*smoothstep(.28,.8,p),-30*sin(clampf((p-.25)/.65,0,1)*PI))
		&"sugar_recoat":
			_sprite.scale *= Vector2(1+.045*bump,1-.035*bump)
		&"pudding_rush":
			_sprite.scale *= Vector2(1+.10*sin(p*PI*4)*(1-p),1-.09*sin(p*PI*4)*(1-p))
			_sprite.modulate = Color(1,1-.08*smoothstep(.4,.7,p),1-.3*smoothstep(.4,.7,p),_sprite.modulate.a)
		&"macaron_call":
			_sprite.scale *= Vector2(1+.08*bump,1-.1*bump)
		&"domino_push":
			_sprite.position.x -= 25
			_sprite.rotation = deg_to_rad(75)*smoothstep(.05,.48,p)*(1-smoothstep(.7,1,p))
		&"wall_bounce":
			_sprite.pivot_offset = Vector2(95,95)
			_sprite.position += Vector2(-65+130*p,-80*sin(p*PI))
			_sprite.rotation = p*TAU
			_sprite.scale *= Vector2(1-.1*bump,1+.16*bump)
		&"full_spin":
			_sprite.pivot_offset = Vector2(95,95)
			_sprite.rotation = TAU*4*smoothstep(0,1,p)
		&"brick_join":
			_sprite.position += Vector2(35,-115*(1-smoothstep(.05,.68,p)))
			var land := sin(clampf((p-.68)/.32,0,1)*PI)
			_sprite.scale *= Vector2(1+.10*land,1-.12*land)
	if partner != null:
		partner.size = Vector2(86,86)
		partner.rotation = 0
		partner.modulate.a = _fade
		match skill:
			&"macaron_call": partner.position = Vector2(lerpf(-90,215,smoothstep(.05,.85,p)),78-88*sin(p*PI))
			&"domino_push":
				partner.position = Vector2(220+85*smoothstep(.42,.88,p),78-17*sin(clampf((p-.42)/.46,0,1)*PI))
				partner.rotation = .15*sin(clampf((p-.42)/.46,0,1)*PI)
			&"brick_join": partner.position = Vector2(45,86)
	for i: int in _powder.size():
		var fall := clampf((p-float(i%5)*.055)/.7,0,1)
		_powder[i].position = Vector2(72+(i*37)%176,-58+fall*220)
		_powder[i].size = Vector2(12,20)
		_powder[i].rotation = float(i%4)*.7
		_powder[i].modulate.a = _fade*sin(fall*PI)
	if is_inside_tree() and is_visible_in_tree():
		if not _audio_started:
			_audio.start(self,sound_cues(skill))
			_audio_started = true
		_audio.advance(_time)
	queue_redraw()

func _draw() -> void:
	super._draw()
	if _fade < .001: return
	var p := _action
	match skill:
		&"sugar_recoat":
			_cloud(Vector2(160,156),Vector2(180,50),Color(1,1,1,.5*_fade*sin(p*PI)))
		&"pudding_rush":
			for i: int in 12:
				var a := i*TAU/12+p*.8
				_spark(Vector2(160,85)+Vector2(cos(a)*110,sin(a)*66),30,Color(1,.77,.17,_fade*smoothstep(.35,.6,p)))
		&"full_spin":
			for i: int in range(1,4):
				draw_set_transform(Vector2(160,81),_sprite.rotation-i*.32)
				draw_texture_rect(_sprite.texture,Rect2(-Vector2.ONE*95,Vector2.ONE*190),false,Color.from_hsv(float(i)/4,.7,1,.15*_fade*sin(p*PI)))
			draw_set_transform(Vector2.ZERO)
			for i: int in 12:
				var a := i*TAU/12-p*TAU*2
				_spark(Vector2(160,81)+Vector2(cos(a)*116,sin(a)*57),28,Color.from_hsv(float(i)/12,.65,1,_fade*sin(p*PI)))
		&"jelly_snack", &"wall_bounce":
			_cloud(Vector2(160,169),Vector2(150,32),Color(.92,.96,1,_fade*.4*sin(p*PI)))
		&"macaron_call":
			_cloud(Vector2(228,160),Vector2(130,34),Color(1,.7,.85,_fade*.55*sin(p*PI)))
		&"brick_join", &"domino_push":
			var at := .68 if skill==&"brick_join" else .44
			var hit := sin(clampf((p-at)/.25,0,1)*PI)
			for i: int in 5: _spark(Vector2(240,154)+Vector2((i-2)*21,-absf(i-2)*13),25,Color(1,.84,.35,_fade*hit))

func _spark(at: Vector2, width: float, tint: Color) -> void:
	if _fleck != null and tint.a > .001: draw_texture_rect(_fleck,Rect2(at-Vector2.ONE*width/2,Vector2.ONE*width),false,tint)

func _cloud(at: Vector2, extent: Vector2, tint: Color) -> void:
	if _mist != null and tint.a > .001: draw_texture_rect(_mist,Rect2(at-extent/2,extent),false,tint)

static func _trimmed_fx(path: String) -> Texture2D:
	var texture: Texture2D = TextureCache.fetch(path)
	if texture == null: return null
	var image: Image = texture.get_image()
	if image.is_compressed(): image.decompress()
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = PawnArt.visible_region(image)
	return atlas

func _exit_tree() -> void:
	_audio.cancel()
