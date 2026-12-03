## Immutable visual jobs from resolved augment effects; no rule state or global clock changes.
class_name V140AugmentMotion
extends Control

const TIMES := {&"shared": 1.65, &"snap": 1.40, &"reload": 1.05, &"mobilize": 0.90}
const ASH := preload("res://scenes/augment_card_ash.gdshader")
const GAUNTLET := "res://assets/fx/augment_v140/gauntlet.png"
const BUGLE := "res://assets/fx/augment_v140/bugle.png"
const ICONS := {&"shared": "SUPER_20", &"snap": "SUPER_21", &"reload": "AUG_INST_RELOAD", &"mobilize": "AUG_INST_MOBILIZE"}
const TITLES := {&"shared": "전원 공용 손패", &"snap": "핑거 스냅", &"reload": "리로딩", &"mobilize": "총동원령"}

class CardFace extends Node2D:
	var art: Texture2D
	var title := ""
	var front := false
	var allowed := false
	var back: Control
	var ash := ShaderMaterial.new()
	func setup(id: StringName, may_reveal: bool) -> void:
		allowed = may_reveal
		if allowed and id != &"":
			art = TextureCache.fetch(CardSkin.art_path(id))
			var definition := CardRegistry.get_card(id)
			if definition != null: title = L10n.t(definition.display_name)
		ash.shader = V140AugmentMotion.ASH
		material = ash
		back = CardDrawFX.CardBack.new()
		back.position = Vector2(-42, -59)
		back.size = Vector2(84, 118)
		back.use_parent_material = true
		add_child(back)
	func sample(reveal: bool, dissolve: float) -> void:
		front = reveal and allowed and art != null
		back.visible = not front
		ash.set_shader_parameter("amount", dissolve)
		queue_redraw()
	func _draw() -> void:
		if not front: return
		draw_style_box(CardSkin.style(Color("f5edce"), Color("795334"), 2, 6), Rect2(-42, -59, 84, 118))
		draw_texture_rect(art, Rect2(-37, -35, 74, 55.5), false)
		var px := CardSkin.fit_title_px(title, 72, 17, 11, 8)
		var width := CardSkin.FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		draw_string(CardSkin.FONT, Vector2(-width / 2, -43), title, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color("493529"))

var kind: StringName
var center := Vector2(683, 350)
var deck := Vector2(1030, 510)
var duration := 1.0
var elapsed := 0.0
var complete := false
var caption := ""
var jobs: Array[Dictionary] = []
var _pace := 1.0
var _audio := PresentationAudio.new()
var _prop: Texture2D
var _icon: Texture2D

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 82

static func cues(effect: StringName) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	match effect:
		&"shared": result.assign([PresentationAudio.cue(0.10, &"card_throw", -8.0), PresentationAudio.cue(1.08, &"paper_unfold", -7.0)])
		&"snap": result.assign([PresentationAudio.cue(0.39, &"augment_snap", -7.0)])
		&"reload": result.assign([PresentationAudio.cue(0.08, &"card_throw", -8.0), PresentationAudio.cue(0.78, &"card_pick", -9.0)])
		&"mobilize": result.assign([PresentationAudio.cue(0.10, &"mobilize_call", -9.0)])
	return result

func add_card(id: StringName, start: Vector2, end: Vector2, allowed: bool, index: int = 0) -> void:
	var card := CardFace.new()
	card.setup(id, allowed)
	card.position = start
	card.hide()
	add_child(card)
	jobs.append({"node": card, "from": start, "to": end, "index": index, "reveal": allowed, "junk": id == &"JNK_CUKE"})

func play(effect: StringName, text: String = "", pace: float = 1.0) -> void:
	kind = effect
	caption = text
	_pace = maxf(0.1, pace)
	duration = float(TIMES[effect]) * _pace
	# Fast presentation settings may shorten motion, but never cut a cue's tail.
	for cue: Dictionary in cues(effect):
		var stream := Sfx._stream_for(cue.event)
		if stream != null:
			duration = maxf(duration, float(cue.at) * _pace + stream.get_length() + 0.02)
	elapsed = 0
	complete = false
	_icon = TextureCache.fetch("res://content_trickcal/illustrations/augments/%s.png" % ICONS[effect])
	_prop = TextureCache.fetch(GAUNTLET if effect == &"snap" else BUGLE) if effect in [&"snap", &"mobilize"] else null
	_audio.start(self, cues(effect))
	show()
	set_process(true)
	seek(0)

func seek(time: float) -> void:
	elapsed = time
	var p := clampf(time / duration, 0, 1)
	var fade := smoothstep(0, 0.08, p) * (1.0 - smoothstep(0.88, 1, p))
	for job: Dictionary in jobs:
		var card: CardFace = job.node
		var i: int = job.index
		var lag := minf(i * 0.012, 0.18)
		var travel := smoothstep(0.08 + lag, 0.63 + lag, p)
		card.show()
		card.position = (job.from as Vector2).lerp(job.to, travel) - Vector2(0, sin(travel * PI) * 34)
		card.rotation = lerpf((i % 5 - 2) * 0.10, (i - 4.5) * 0.025 if kind == &"shared" else 0.0, travel)
		card.scale = Vector2.ONE * lerpf(0.64, 0.84 if kind == &"shared" else 0.36, travel)
		card.modulate.a = fade
		var reveal := p >= 0.66 if kind == &"shared" else false
		var ash := 0.0
		if kind == &"snap":
			var gather := smoothstep(0, 0.25, p)
			card.position = (job.from as Vector2).lerp(job.to, gather)
			card.scale = Vector2.ONE * 0.65
			card.rotation = (i % 5 - 2) * 0.08
			ash = smoothstep(0.30 + lag, 0.82 + lag * 0.35, p)
			reveal = true
		elif kind == &"reload":
			# Return old cards only. New cards are the real queued CardDrawFX jobs.
			card.rotation = travel * 0.30
			if job.junk:
				card.position = (job.from as Vector2).lerp(center, travel)
				ash = smoothstep(0.35, 0.80, p)
		card.sample(reveal, ash)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	_audio.advance(elapsed / _pace)
	if elapsed >= duration: cancel()
	else: seek(elapsed)

func _draw() -> void:
	if complete: return
	var p := clampf(elapsed / duration, 0, 1)
	var fade := smoothstep(0, 0.08, p) * (1.0 - smoothstep(0.88, 1, p))
	var title := L10n.t(str(TITLES[kind]))
	var top := center + Vector2(0, -160)
	var px := CardSkin.fit_title_px(title, 560, 48, 36, 24)
	var width := CardSkin.FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_text(title, top - Vector2(width / 2, 0), px, Color(1, 1, 1, fade))
	if caption != "":
		var sub_width := CardSkin.FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var sub_y := 151.0
		if kind == &"snap" and jobs.size() > 12:
			sub_y = minf(269, 113 + floorf((jobs.size() - 1) / 12.0) * 78)
		_text(caption, center + Vector2(-sub_width / 2, sub_y), 24, Color(1, 0.94, 0.72, fade))
	if kind == &"snap":
		var snap := smoothstep(0.22, 0.29, p)
		PaintedFx.stamp(self, _prop, center - Vector2(0, 64), Vector2(156, 188) * lerpf(0.88, 1, smoothstep(0, 0.16, p)), Color(1, 1, 1, fade), lerpf(-0.12, 0.06, snap))
		var flash := sin(smoothstep(0.26, 0.35, p) * PI) * fade
		PaintedFx.stamp(self, PaintedFx.FLECK, center + Vector2(41, -100), Vector2(40, 40), Color(1, 0.95, 0.7, flash))
		for job: Dictionary in jobs:
			var ash := smoothstep(0.30, 0.88, p)
			if ash <= 0 or ash >= 1: continue
			for k: int in 5:
				var at: Vector2 = job.to + Vector2(12 + 65 * ash + sin(k * 4.3 + job.index) * 16, -20 - 43 * ash + k * 9)
				draw_circle(at, 1.2 + (k % 2) * 0.8, Color(0.8, 0.7, 0.62, fade * sin(ash * PI)))
	elif kind == &"mobilize":
		PaintedFx.stamp(self, _prop, center, Vector2(225, 136), Color(1, 1, 1, fade), sin(p * 30) * 0.025)
		for k: int in 3:
			var pulse := sin(clampf((p - k * 0.13) / 0.34, 0, 1) * PI)
			var at := center + Vector2(107 + k * 13, -45 - k * 12)
			draw_line(at, at + Vector2(16, -8), Color(1, 0.84, 0.4, pulse * fade), 4, true)
	elif _icon != null:
		PaintedFx.stamp(self, _icon, center + Vector2(-238, -155), Vector2(68, 68), Color(1, 1, 1, fade))

func _text(text: String, at: Vector2, px: int, tint: Color) -> void:
	draw_string_outline(CardSkin.FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0.1, 0.06, 0.07, tint.a))
	draw_string(CardSkin.FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)

func cancel() -> void:
	_audio.cancel()
	complete = true
	hide()
	set_process(false)

func _exit_tree() -> void: _audio.cancel()
