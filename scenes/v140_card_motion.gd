## Visual-only consequences of resolved cards. No timers, game mutations or RNG in seek().
class_name V140CardMotion
extends Control

const TIMES := {&"copy": 1.12, &"rollback": 1.18, &"shadow": 0.88, &"reverse": 0.82, &"emp": 0.78, &"aim": 1.0, &"truck": 0.72, &"place": 0.62}
const FACE_SIZE := Vector2(140, 196)
var kind: StringName
var origin := Vector2.ZERO
var destination := Vector2.ZERO
var focus := Vector2(683, 350)
var other := Vector2.ZERO
var duration := 1.0
var elapsed := 0.0
var complete := false
var _pace := 1.0
var _audio := PresentationAudio.new()
var _cards: Array[Node2D] = []
var _tokens: Array[Node2D] = []
var _backs: Array[Control] = []
var _faces: Array[Control] = []
var prop: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 79

static func cues(effect: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	match effect:
		&"copy": result.assign([PresentationAudio.cue(0.20, &"card_pick", -8.0), PresentationAudio.cue(0.56, &"copy_morph", -8.0)])
		&"rollback": result.assign([PresentationAudio.cue(0.36, &"rollback_glitch", -8.0), PresentationAudio.cue(0.70, &"card_throw", -7.0), PresentationAudio.cue(1.05, &"card_pick", -9.0)])
		&"shadow": result.assign([PresentationAudio.cue(0.15, &"shadow_poof", -8.0)])
		&"reverse": result.assign([PresentationAudio.cue(0.35, &"reverse_flip", -7.0)])
		&"emp": result.assign([PresentationAudio.cue(0.08, &"emp_pulse", -8.0)])
		&"aim": result.assign([PresentationAudio.cue(0.52, &"target_lock", -8.0)])
		&"truck": result.assign([PresentationAudio.cue(0.02, &"truck_horn", -8.0)])
		&"place": result.assign([PresentationAudio.cue(0.43, &"trap_set", -9.0)])
	return result

func play(effect: StringName, start: Vector2, end: Vector2, pace: float = 1.0) -> void:
	kind = effect
	origin = start
	destination = end
	_pace = maxf(0.1, pace)
	duration = float(TIMES[effect]) * _pace
	elapsed = 0.0
	complete = false
	show()
	var plan := cues(effect)
	duration=maxf(duration,PresentationAudio.tail(plan,_pace))
	_audio.start(self, plan)
	set_process(true)
	seek(0.0)

func add_card(id: StringName, reveal: bool) -> void:
	var pivot := Node2D.new()
	var frame := PanelContainer.new()
	frame.position = -FACE_SIZE / 2
	frame.size = FACE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := CardRegistry.get_card(id) if reveal else null
	if card != null:
		frame.add_theme_stylebox_override("panel", CardSkin.frame(card.category, false, 8))
		frame.add_child(CardSkin.body(card, FACE_SIZE, MainBoard.card_summary(id), "", false))
	else:
		frame.add_theme_stylebox_override("panel", CardSkin.style(Color("17283d"), Color("dec071"), 2, 8))
	pivot.add_child(frame)
	var back := CardDrawFX.CardBack.new()
	back.position = -FACE_SIZE / 2
	back.size = FACE_SIZE
	pivot.add_child(back)
	back.visible = card == null
	_cards.append(pivot)
	_faces.append(frame)
	_backs.append(back)
	add_child(pivot)

func add_pawn(pawn: PlayerPawn, tint: Color) -> void:
	var token := PawnToken.new()
	token.shield_motion = false
	token.configure(pawn, tint)
	_tokens.append(token)
	add_child(token)
	token.set_process(false)

func add_truck() -> void:
	var token := PawnToken.new()
	token.configure_npc(GameEnums.NpcBehavior.CHASE_NEAREST, NpcSweep.TRUCK_ID)
	_tokens.append(token)
	add_child(token)
	token.set_process(false)

func _process(delta: float) -> void:
	elapsed += delta
	_audio.advance(elapsed / _pace)
	if elapsed >= duration:
		cancel()
	else:
		seek(elapsed)

func seek(time: float) -> void:
	elapsed = time
	var p := clampf(time / duration, 0, 1)
	var fade := smoothstep(0, 0.10, p) * (1.0 - smoothstep(0.83, 1.0, p))
	match kind:
		&"copy":
			for i: int in _cards.size():
				var duplicate_at := focus + Vector2(-80 + i * 160, -35)
				var split := smoothstep(0.12, 0.48, p)
				var fly := smoothstep(0.57, 0.95, p) if i == 1 else 0.0
				_cards[i].position = focus.lerp(duplicate_at, split).lerp(destination, fly)
				_cards[i].scale = Vector2.ONE * lerpf(0.92, 0.30, fly)
				_cards[i].rotation = lerpf((-0.08 if i == 0 else 0.08) * split, 0, fly)
				_cards[i].modulate.a = fade * (smoothstep(0.10, 0.30, p) if i == 1 else 1.0)
		&"rollback":
			if not _cards.is_empty():
				var take := smoothstep(0.0, 0.28, p)
				var return_to_deck := smoothstep(0.60, 0.96, p)
				var at := origin.lerp(focus, take).lerp(destination + Vector2(0, 10), return_to_deck)
				var glitch := (1.0 - smoothstep(0.30, 0.54, p)) if p >= 0.30 else 0.0
				_cards[0].position = at + Vector2(sin(p * 170) * 6 * glitch, -sin(return_to_deck * PI) * 32)
				var flip := smoothstep(0.46, 0.64, p)
				_cards[0].scale = Vector2(maxf(0.05, absf(cos(flip * PI))), 1) * lerpf(1.0, 0.28, return_to_deck)
				_cards[0].rotation = return_to_deck * 0.28
				_backs[0].visible = flip >= 0.5 or not _faces[0].has_node("CardBody")
				_cards[0].modulate.a = fade
		&"shadow":
			for i: int in _tokens.size():
				var to := destination if i == 0 else other
				_tokens[i].position = origin.lerp(to, smoothstep(0.12, 0.65, p)) - Vector2(0, sin(p * PI) * 12)
				_tokens[i].scale = Vector2.ONE * 1.55
				_tokens[i].modulate = Color(0.80, 0.90, 1.0, fade * 0.78)
		&"truck":
			for token: Node2D in _tokens:
				token.position = origin.lerp(destination, 1.0 - pow(1.0 - smoothstep(0.0, 0.87, p), 3))
				token.scale = Vector2.ONE * lerpf(2.4, 1.0, smoothstep(0.15, 0.87, p))
				token.rotation = sin(p * 49) * 0.018 * (1.0 - p)
				token.modulate.a = fade
	queue_redraw()

func _draw() -> void:
	if complete or duration <= 0.0: return
	var p := clampf(elapsed / duration, 0, 1)
	var fade := smoothstep(0, 0.08, p) * (1.0 - smoothstep(0.83, 1, p))
	match kind:
		&"reverse":
			var turn := smoothstep(0.15, 0.65, p)
			var at := destination - Vector2(0, 42)
			draw_set_transform(at, 0, Vector2(-cos(turn * PI), 1))
			if prop != null:
				draw_texture_rect_region(prop, Rect2(-47, -47, 94, 94), PaintedFx.region(prop), Color(1, 1, 1, fade))
			draw_set_transform(Vector2.ZERO)
			for i: int in 3:
				var f := fposmod(p * 1.3 - i * 0.16, 1.0)
				if p > 0.45:
					var c := destination.lerp(other, f)
					var d := (other - destination).normalized()
					var normal := d.orthogonal()
					draw_polyline(PackedVector2Array([c - d * 8 + normal * 5, c, c - d * 8 - normal * 5]), Color(1, 0.9, 0.6, fade * (1.0 - f)), 3, true)
		&"emp":
			_stamp(prop, destination - Vector2(0, 32), Vector2(42, 42), fade)
			for pulse: int in 3:
				var wave := (p - pulse * 0.18) / 0.48
				if wave < 0 or wave > 1: continue
				var line := PackedVector2Array()
				for k: int in 29:
					var a := k * TAU / 28.0
					var radius := (18 + 67 * wave) * (1 + sin(k * 7.3 + pulse) * 0.11)
					line.append(destination + Vector2(cos(a), sin(a) * 0.48) * radius)
				draw_polyline(line, Color(0.14, 0.32, 0.55, fade * (1.0 - wave)), 6, true)
				draw_polyline(line, Color(0.67, 1, 1, fade * (1.0 - wave)), 2.5, true)
		&"aim":
			var beam := origin.lerp(destination, smoothstep(0, 0.4, p))
			draw_line(origin, beam, Color(1, 0.16, 0.16, fade * 0.65), 2, true)
			var radius := lerpf(80, 23, smoothstep(0.15, 0.58, p))
			for x: int in [-1, 1]:
				for y: int in [-1, 1]:
					var corner := destination + Vector2(x, y) * radius
					draw_polyline(PackedVector2Array([corner - Vector2(x * 12, 0), corner, corner - Vector2(0, y * 12)]), Color(0.2, 0.02, 0.03, fade), 7, true)
					draw_polyline(PackedVector2Array([corner - Vector2(x * 12, 0), corner, corner - Vector2(0, y * 12)]), Color(1, 0.38, 0.25, fade), 3, true)
			draw_circle(destination, 4 + sin(p * 45) * 1.2, Color(1, 0.2, 0.15, fade))
		&"place":
			var arrive := smoothstep(0.05, 0.72, p)
			var at := origin.lerp(destination, arrive) - Vector2(0, sin(arrive * PI) * 45)
			_stamp(prop, at, Vector2.ONE * lerpf(70, 35, arrive), fade)
		&"shadow":
			for side: int in [-1, 1]:
				var puff := smoothstep(0, 0.4, p)
				PaintedFx.stamp(self, PaintedFx.RIPPLE, origin + Vector2(side * 30 * puff, 10), Vector2(80, 30) * puff, Color(0.78, 0.88, 1, fade * (1 - p)))

func _stamp(texture: Texture2D, at: Vector2, extent: Vector2, alpha: float) -> void:
	if texture != null:
		PaintedFx.stamp(self, texture, at, extent, Color(1, 1, 1, alpha))

func cancel() -> void:
	_audio.cancel()
	complete = true
	hide()
	set_process(false)

func _exit_tree() -> void:
	_audio.cancel()
