## Ghost swamp painted props. Presentation clock only, no gameplay/RNG access.
extends RefCounted
const SPEAKI := "res://assets/fx/swamp_v140/speaki.png"
const SHADY := "res://content_trickcal/avatars/avatar_05/fullbody.png"
const RIM := "res://assets/fx/swamp_v140/rim.webp"
const PUMPKIN := "res://assets/ui/trickcal/duel/pumpkin/pumpkin.png"

class SpikyPop extends Node2D:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var blocked := false
	var girl: Texture2D
	var shell: Texture2D
	func _ready() -> void:
		add_to_group("v140_swamp_motion")
		girl = TextureCache.fetch(SPEAKI)
		shell = TextureCache.fetch(PUMPKIN)
	func _draw() -> void:
		if girl == null or shell == null: return
		var p := clampf(progress, 0, 1)
		var fade := 1.0 - smoothstep(0.78, 1, p)
		var split := smoothstep(0.06, 0.32, p)
		var region := PaintedFx.region(shell)
		for side: int in 2:
			var at := Vector2((side * 2 - 1) * (17 + 34 * split), split * split * 20)
			var half := Rect2(region.position + Vector2(region.size.x * side * 0.5, 0), region.size * Vector2(0.5, 1))
			draw_set_transform(at, (side * 2 - 1) * split * 0.6)
			draw_texture_rect_region(shell, Rect2(-18, -22, 36, 50), half, Color(1, 1, 1, fade))
			draw_set_transform(Vector2.ZERO)
		var rise := smoothstep(0.14, 0.43, p)
		if rise > 0:
			PaintedFx.stamp(self, girl, Vector2(0, -26 - 64 * rise), Vector2(158, 147) * lerpf(0.42, 1, rise), Color(1, 1, 1, fade), sin(p * 25) * 0.035 * (1.0 - rise))
		PaintedFx.stamp(self, PaintedFx.SMOKE, Vector2(0, -8 - split * 15), Vector2(115, 60) * lerpf(0.6, 1.2, split), Color(0.83, 0.72, 1, sin(split * PI) * 0.8))
		if blocked and p > 0.52:
			PaintedFx.stamp(self, PaintedFx.RIPPLE, Vector2.ZERO, Vector2(112, 62), Color(0.48, 1, 0.87, sin(clampf((p - 0.52) / 0.4, 0, 1) * PI)))

class RiftPortal extends Control:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var shady := true
	var effect: StringName
	var card_count := 0
	var source := Vector2(220, 500)
	var target := Vector2(920, 350)
	var portrait: Texture2D
	var cards: Array[Control] = []
	func _ready() -> void:
		add_to_group("v140_swamp_motion")
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait = TextureCache.fetch(SHADY if shady else RIM)
		if effect == GhostSwamp.HAND_SWAP:
			for i: int in mini(card_count, 10):
				var card := CardDrawFX.CardBack.new()
				card.size = Vector2(54, 76)
				card.pivot_offset = card.size * 0.5
				add_child(card)
				cards.append(card)
	func _draw() -> void:
		if portrait == null: return
		var p := clampf(progress, 0, 1)
		var c := size * Vector2(0.5, 0.46)
		var tone := Color("ac80ee") if shady else Color("72dfbf")
		var fade := smoothstep(0, 0.12, p) * (1.0 - smoothstep(0.84, 1, p))
		var opened := smoothstep(0, 0.23, p)
		for k: int in 3:
			PaintedFx.stamp(self, PaintedFx.RIPPLE, c + Vector2(0, 70), Vector2(285 - k * 45, 120 - k * 15) * opened, Color(tone, fade * (0.8 - k * 0.15)), p * (1.0 if k % 2 == 0 else -1.0))
		PaintedFx.stamp(self, PaintedFx.SMOKE, c + Vector2(0, 15), Vector2(310, 210) * opened, Color(tone, fade * 0.38), -p * 0.3)
		var pop := smoothstep(0.16, 0.36, p)
		var region := PaintedFx.region(portrait)
		PaintedFx.stamp(self, portrait, c - Vector2(0, 25 * pop), region.size * (230.0 / region.size.y) * lerpf(0.65, 1, pop), Color(1, 1, 1, fade * pop))
		var action := smoothstep(0.48, 0.80, p)
		match effect:
			GhostSwamp.TURN_END:
				var stamp := sin(action * PI * 0.72) * fade
				PaintedFx.streak(self, c + Vector2(107, -35), c + Vector2(165, 30), 15, Color(1, 0.24, 0.32, stamp))
				PaintedFx.streak(self, c + Vector2(165, -35), c + Vector2(107, 30), 15, Color(1, 0.24, 0.32, stamp))
			GhostSwamp.HAND_SWAP:
				for i: int in cards.size():
					var t := smoothstep(0.43 + i * 0.012, 0.78 + i * 0.012, p)
					cards[i].position = source.lerp(c + Vector2(sin(t * TAU) * 35, 60), t) - cards[i].size * 0.5
					cards[i].rotation = t * TAU * 0.55
					cards[i].scale = Vector2.ONE * (1.0 - t * 0.94)
					cards[i].modulate.a = fade * (1.0 - t)
			GhostSwamp.SHIELD:
				PaintedFx.stamp(self, PaintedFx.RIPPLE, c.lerp(target, action), Vector2(114, 88) * lerpf(1.3, 0.7, action), Color(tone, fade * action), p * 2)
			GhostSwamp.WARP, GhostSwamp.PAWN_SWAP:
				PaintedFx.stamp(self, PaintedFx.RIPPLE, target, Vector2(105, 54) * action, Color(tone, fade), -p)
			GhostSwamp.CARDS:
				# Envelope opens; only actual engine draw jobs deliver cards afterwards.
				var at := c + Vector2(150, 28)
				draw_set_transform(at, -0.08, Vector2.ONE * lerpf(0.7, 1, action))
				draw_style_box(CardSkin.style(Color(0.98, 0.94, 0.79, fade * action), Color("806747"), 2, 6), Rect2(-43, -27, 86, 54))
				draw_polyline(PackedVector2Array([Vector2(-40, -23), Vector2(0, lerpf(10, -53, action)), Vector2(40, -23)]), Color(tone, fade * action), 3, true)
				draw_set_transform(Vector2.ZERO)

class RiftRing extends Node2D:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	func _ready() -> void: add_to_group("v140_swamp_motion")
	func _draw() -> void:
		var fade := sin(clampf(progress, 0, 1) * PI)
		PaintedFx.stamp(self, PaintedFx.RIPPLE, Vector2.ZERO, Vector2(110, 53), Color(0.69, 0.48, 1, fade), progress * 0.7)
		PaintedFx.stamp(self, PaintedFx.SMOKE, Vector2(0, -12), Vector2(95, 50), Color(0.64, 0.43, 0.91, fade * 0.4))

class PatchHide extends Node2D:
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()
	var pumpkin: Texture2D
	func _ready() -> void:
		add_to_group("v140_swamp_motion")
		pumpkin = TextureCache.fetch(PUMPKIN)
	func _draw() -> void:
		if pumpkin == null: return
		var p := clampf(progress, 0, 1)
		var alpha := sin(p * PI)
		PaintedFx.stamp(self, pumpkin, Vector2(sin(p * 35) * 4, -10), Vector2(47, 45), Color(1, 1, 1, alpha))
		PaintedFx.stamp(self, PaintedFx.SMOKE, Vector2(0, -12 - 20 * p), Vector2(78, 50) * (0.6 + p), Color(0.78, 0.7, 0.9, alpha * 0.7))
