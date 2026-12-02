## Every active pawn skill shares the same entrance/action/exit clock, including skip.
class_name V140PawnSkillCutin
extends PawnSkillCutin

const SKILLS: Array[StringName] = [&"jelly_snack", &"sugar_recoat", &"pudding_rush", &"macaron_call", &"domino_push", &"wall_bounce", &"full_spin", &"brick_join",
 &"shoot", &"charge", &"castle", &"warp", &"drop", &"fianchetto", &"quake", &"slash", &"horse", &"bank_shot", &"plant_mine", &"hotel", &"extra_roll", &"knight_guard", &"cannon", &"back_kick", &"keima_jump", &"cucumber", &"warrior_slash", &"fireball", &"arrow_shot", &"stealth"]
var skill: StringName
var partner: TextureRect
var _audio := PresentationAudio.new()
var _audio_started := false
## Only load an overlay when it describes the action, never as filler.
const ACTION_FX := {
 &"slash":"res://assets/fx/capture/scythe_slash.png",
 &"warrior_slash":"res://assets/fx/capture/scythe_slash.png",
 &"horse":"res://assets/fx/capture/scythe_slash.png",
 &"quake":"res://assets/fx/atmosphere/ground_dust_v01.png",
 &"brick_join":"res://assets/fx/atmosphere/ground_dust_v01.png",
 &"cannon":"res://assets/fx/bang/muzzle_flash_v01.png",
 &"fireball":"res://assets/fx/priority/flame_plume_v01.png",
}
var _action_fx: Texture2D
var _action := 0.0
var _fade := 0.0
var prop: TextureRect
var prop_art: Texture2D

func setup_skill(art: Dictionary, tint: Color, id: StringName, other: Dictionary = {}) -> void:
	skill = id
	var fx_path: String = ACTION_FX.get(id, "")
	if not fx_path.is_empty(): _action_fx = _trimmed_fx(fx_path)
	super.setup(art, tint)
	if id in [&"macaron_call", &"domino_push", &"brick_join", &"castle", &"drop"]:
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
	var prop_path: String = {&"plant_mine":"res://assets/board/structures/MINE.png", &"hotel":"res://assets/fx/law_fx/hotel.png", &"cucumber":"res://assets/board/structures/CUCUMBER_V01.png", &"extra_roll":"res://assets/ui/trickcal/emoji/dice.png"}.get(id, "")
	if prop_path != "":
		prop_art = _trimmed_fx(prop_path)
		prop = TextureRect.new()
		prop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		prop.texture = prop_art
		prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(prop)
	set_presentation_time(0, 1.3)

static func sound_cues(id: StringName) -> Array[Dictionary]:
	var event: StringName = {
		&"jelly_snack":&"hop", &"sugar_recoat":&"ticket_rustle", &"pudding_rush":&"good", &"macaron_call":&"hop", &"domino_push":&"toy_click", &"wall_bounce":&"hop", &"full_spin":&"warp", &"brick_join":&"toy_click",
		&"shoot":&"toy_click", &"charge":&"dash", &"castle":&"warp", &"warp":&"warp", &"drop":&"hop", &"fianchetto":&"warp", &"quake":&"slam", &"slash":&"trpg_slash", &"horse":&"trpg_slash", &"bank_shot":&"toy_click", &"plant_mine":&"toy_click", &"hotel":&"build_hotel", &"extra_roll":&"dice_roll", &"knight_guard":&"promote", &"cannon":&"slam", &"back_kick":&"slam", &"keima_jump":&"hop", &"cucumber":&"cucumber_plant", &"warrior_slash":&"trpg_slash", &"fireball":&"trpg_fireball", &"arrow_shot":&"trpg_arrow", &"stealth":&"trpg_stealth"
	}.get(id,&"hop")
	var cues: Array[Dictionary] = [PresentationAudio.cue(.38,event,-9)]
	if id in SKILLS.slice(0,8): cues.append(PresentationAudio.cue(.76,&"toy_click" if id in [&"domino_push",&"brick_join"] else &"card_pick",-10))
	return cues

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
		&"shoot":
			_sprite.position.x += -22*sin(clampf(p/.38,0,1)*PI)+60*smoothstep(.4,.7,p)*(1-smoothstep(.75,1,p))
			_sprite.scale *= Vector2(1+.08*bump,1-.08*bump)
		&"charge":
			_sprite.position.x += -24*sin(p*PI)+80*smoothstep(.32,.75,p)
			_sprite.rotation = .12*bump
		&"castle":
			# Same-sized pieces exchange the exact same two seats.
			var shift := _sprite.position.x-65.0
			var exchange := smoothstep(.1,.8,p)
			_sprite.size = Vector2(140,140)
			_sprite.pivot_offset = Vector2(70,140)
			_sprite.position = Vector2(lerpf(15,165,exchange)+shift,10-30*sin(exchange*PI))
			_sprite.z_index = 0 if exchange<.5 else 1
		&"warp":
			_sprite.position += Vector2(80*smoothstep(.1,.85,p),-60*bump)
			_sprite.rotation = -.24*bump
		&"drop": _sprite.rotation = .09*bump
		&"fianchetto":
			_sprite.position += Vector2(70*p,-44*sin(p*PI))
			_sprite.modulate.a *= 1-.55*sin(p*PI)
		&"quake":
			var stomp := absf(sin(p*PI*2))*(1-p)
			_sprite.position.y -= 30*stomp
			_sprite.scale *= Vector2(1+.16*stomp,1-.12*stomp)
		&"slash", &"warrior_slash":
			_sprite.rotation = -.25*sin(p*PI)+.38*sin(clampf((p-.3)/.5,0,1)*PI)
			_sprite.position.x += 42*sin(clampf((p-.3)/.65,0,1)*PI)
		&"horse": _sprite.rotation = .3*sin(p*TAU)
		&"bank_shot":
			_sprite.pivot_offset = Vector2(95,95)
			_sprite.rotation = p*TAU
			_sprite.position += Vector2(90*sin(p*PI),-28*absf(sin(p*TAU)))
		&"plant_mine", &"hotel", &"cucumber":
			_sprite.rotation = .13*bump
			_sprite.position.y += 18*bump
		&"extra_roll":
			_sprite.position.y -= 26*bump
			_sprite.rotation = -.1*sin(p*TAU)
		&"knight_guard":
			_sprite.rotation = -.12*bump
			_sprite.scale *= 1+.07*bump
			_sprite.modulate = Color(1-.15*bump,1-.05*bump,1,_sprite.modulate.a)
		&"cannon":
			_sprite.position.x -= 24*sin(clampf((p-.3)/.55,0,1)*PI)
			_sprite.rotation = -.15*bump
		&"back_kick":
			_sprite.position.x -= 40*bump
			_sprite.rotation = -.32*sin(p*TAU)
		&"keima_jump":
			_sprite.position += Vector2(60*p,-70*bump)
			_sprite.rotation = .13*bump
		&"fireball": _sprite.position.y -= 20*bump
		&"arrow_shot":
			_sprite.scale *= Vector2(1-.1*bump,1+.02*bump)
			_sprite.rotation = -.08*sin(p*TAU)
		&"stealth":
			_sprite.modulate.a *= 1-.85*bump
			_sprite.position.x += 50*bump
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
			&"castle":
				var exchange := smoothstep(.1,.8,p)
				# Apply the same entrance/exit offset to both pieces; no leftover jump.
				var shift := _sprite.position.x-lerpf(15,165,exchange)
				partner.size = Vector2(140,140)
				partner.pivot_offset = Vector2(70,140)
				partner.scale = _sprite.scale
				partner.position = Vector2(lerpf(165,15,exchange)+shift,10+18*sin(exchange*PI))
				partner.modulate.a = _sprite.modulate.a
				partner.z_index = 1 if exchange<.5 else 0
			&"drop": partner.position = Vector2(230,-80+158*smoothstep(.1,.72,p))
	if prop != null:
		prop.size = Vector2(82,82)
		prop.pivot_offset = Vector2(41,82)
		var appear := smoothstep(.32,.7,p)
		prop.position = Vector2(220,86+40*(1-appear))
		prop.scale = Vector2.ONE*(.35+.65*appear)
		prop.modulate.a = _fade*appear
		if skill == &"extra_roll":
			prop.position.y -= 80*bump
			prop.rotation = p*TAU*2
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
			# Fine icing grains fall onto the donut; no star confetti or steam.
			for i: int in 22:
				var fall := clampf((p-float(i%5)*.045)/.65,0,1)
				var at := Vector2(100+(i*37)%120,-35+fall*172)
				draw_line(at,at+Vector2(.7,2.2),Color(1,.97,.88,_fade*sin(fall*PI)),1.6,true)
		&"full_spin":
			# Only the spinner leaves a restrained afterimage of its own silhouette.
			for i: int in range(1,3):
				draw_set_transform(Vector2(160,81),_sprite.rotation-i*.26)
				draw_texture_rect(_sprite.texture,Rect2(-Vector2.ONE*95,Vector2.ONE*190),false,Color(1,1,1,.13*_fade*sin(p*PI)))
			draw_set_transform(Vector2.ZERO)
		&"brick_join", &"quake":
			var start := .68 if skill==&"brick_join" else .24
			var hit := clampf((p-start)/.30,0,1)
			var center := Vector2(205,165) if skill==&"brick_join" else Vector2(160,168)
			_action_overlay(center,Vector2(90+85*hit,30+12*hit),Color(.9,.83,.7,_fade*.6*sin(hit*PI)))
		&"slash", &"warrior_slash", &"horse":
			var swing := clampf((p-.26)/.5,0,1)
			var strike := sin(swing*PI)
			draw_set_transform(Vector2(195,90),lerpf(-.7,.45,swing))
			_action_overlay(Vector2.ZERO,Vector2(95,152),Color(1,.95,.83,_fade*strike))
			draw_set_transform(Vector2.ZERO)
		&"cannon":
			var flash := sin(clampf((p-.30)/.23,0,1)*PI)
			# The muzzle flash points outwards from the cannon, not a travelling cloud.
			draw_set_transform(Vector2(224,93),PI)
			_action_overlay(Vector2.ZERO,Vector2(95,50),Color(1,1,1,_fade*flash))
			draw_set_transform(Vector2.ZERO)
		&"fireball":
			var flight := clampf((p-.27)/.61,0,1)
			draw_set_transform(Vector2(180+130*flight,89-12*sin(flight*PI)),PI/2)
			_action_overlay(Vector2.ZERO,Vector2(45,94),Color(1,.46,.10,_fade*sin(flight*PI)))
			draw_set_transform(Vector2.ZERO)
		&"arrow_shot":
			var x := 180+130*smoothstep(.28,.85,p)
			var alpha := _fade*sin(clampf((p-.28)/.57,0,1)*PI)
			# A physical shaft, head and fletching instead of a glowing magic trail.
			draw_line(Vector2(x-58,75),Vector2(x-7,75),Color(.92,.77,.48,alpha),3,true)
			draw_colored_polygon(PackedVector2Array([Vector2(x,75),Vector2(x-12,70),Vector2(x-10,80)]),Color(.85,.9,.94,alpha))
			for side: int in [-1,1]:
				draw_line(Vector2(x-51,75),Vector2(x-60,75+side*6),Color(.9,.85,.72,alpha),3,true)
		# Movement, swapping, guarding and stealth read through the pawn pose itself.
		# No cloud/star filler on the other skills.

func _action_overlay(at: Vector2, extent: Vector2, tint: Color) -> void:
	if _action_fx != null and tint.a > .001:
		draw_texture_rect(_action_fx,Rect2(at-extent/2,extent),false,tint)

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
