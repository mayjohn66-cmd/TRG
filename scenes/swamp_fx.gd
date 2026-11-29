# File: res://scenes/swamp_fx.gd
# Role: 유령 늪(1.4.0, V1_4 9.1) 연출 그림. 그림 파일 없이 그린다 (2D 아트 AI 정식 그림 전까지).
#       SpikyPop: 호박밭 위에서 호박이 갈라지며 보라-연두 섬광과 함께 스피키가 튀어나온다 (progress 0→1, 약 0.9초).
#       RiftPortal: 보라·청록 이중 소용돌이 차원문 (spin 0→1), 셰이디(보라 혼돈) / 림(청록 질서) 실루엣.
extends RefCounted


class SpikyPop extends Node2D:
	var progress: float = 0.0:
		set(value):
			progress = value
			queue_redraw()
	## 1회 보호막이 막았으면 마지막에 파쇄 링.
	var blocked: bool = false

	func _draw() -> void:
		var t: float = clampf(progress, 0.0, 1.0)
		# 0~0.2 섬광 (보라·연두)
		if t < 0.25:
			var flash: float = 1.0 - t / 0.25
			draw_circle(Vector2.ZERO, 30.0 + 50.0 * (1.0 - flash), Color(0.66, 0.47, 1.0, 0.55 * flash))
			draw_circle(Vector2.ZERO, 18.0 + 30.0 * (1.0 - flash), Color(0.55, 0.95, 0.45, 0.6 * flash))
		# 갈라진 호박 조각 두 쪽
		var split: float = minf(t / 0.3, 1.0) * 16.0
		for side: int in [-1, 1]:
			var c := Vector2(side * (10.0 + split), 6.0)
			draw_circle(c, 13.0, Color("e8590c"))
			draw_arc(c, 13.0, 0.0, TAU, 24, Color("7a3306"), 2.5)
		# 스피키: 가시 달린 동그란 유령이 위로 튀어나온다
		var rise: float = sin(clampf((t - 0.12) / 0.5, 0.0, 1.0) * PI * 0.5)
		var body := Vector2(0.0, -10.0 - 44.0 * rise)
		var radius: float = 12.0 + 8.0 * rise
		if rise > 0.0:
			var spikes := PackedVector2Array()
			for k: int in 16:
				var angle: float = TAU * float(k) / 16.0
				var r: float = radius * (1.35 if k % 2 == 0 else 1.0)
				spikes.append(body + Vector2(cos(angle), sin(angle)) * r)
			draw_colored_polygon(spikes, Color("8ce99a"))
			draw_polyline(spikes + PackedVector2Array([spikes[0]]), Color("2b5a2e"), 2.0, true)
			draw_circle(body, radius * 0.86, Color("d3f9d8"))
			for side: int in [-1, 1]:
				draw_circle(body + Vector2(side * radius * 0.32, -radius * 0.1), radius * 0.14, Color("1b1b1b"))
			draw_arc(body + Vector2(0, radius * 0.2), radius * 0.35, 0.2, PI - 0.2, 10, Color("1b1b1b"), 2.0)
		if blocked and t > 0.55:
			var ring: float = (t - 0.55) / 0.45
			draw_arc(Vector2.ZERO, 24.0 + 26.0 * ring, 0.0, TAU, 32, Color(0.45, 0.85, 1.0, 1.0 - ring), 4.0)


class RiftPortal extends Control:
	var spin: float = 0.0:
		set(value):
			spin = value
			queue_redraw()
	var shady: bool = true

	func _draw() -> void:
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.46
		var outer: Color = Color("7048e8") if shady else Color("12b886")
		var inner: Color = Color("20c997") if shady else Color("9775fa")
		draw_circle(center, radius, Color(0.08, 0.05, 0.16))
		for ring: int in 7:
			var r: float = radius * (1.0 - float(ring) / 8.0)
			var start: float = spin * TAU * (1.5 + ring * 0.2) * (1.0 if ring % 2 == 0 else -1.0) + ring
			draw_arc(center, r, start, start + PI * 1.3, 32, outer.lerp(inner, float(ring) / 7.0), 7.0 - ring * 0.6, true)
		draw_circle(center, radius * 0.16, Color(0.95, 0.93, 1.0, 0.9))
		# 실루엣: 셰이디(뿔 달린 혼돈의 유령) / 림(후광 두른 질서의 유령)
		var appear: float = clampf((spin - 0.12) / 0.3, 0.0, 1.0)
		if appear <= 0.0:
			return
		var ghost: Color = Color(1, 1, 1, 0.85 * appear)
		var head := center + Vector2(0, -radius * 0.05)
		draw_circle(head, radius * 0.24, ghost)
		var tail := PackedVector2Array([head + Vector2(-radius * 0.24, 0), head + Vector2(radius * 0.24, 0), head + Vector2(radius * 0.18, radius * 0.42), head + Vector2(0, radius * 0.32), head + Vector2(-radius * 0.18, radius * 0.42)])
		draw_colored_polygon(tail, ghost)
		var eye: Color = Color("5f3dc4") if shady else Color("087f5b")
		for side: int in [-1, 1]:
			draw_circle(head + Vector2(side * radius * 0.08, -radius * 0.02), radius * 0.035, eye)
		if shady:
			for side: int in [-1, 1]:
				draw_colored_polygon(PackedVector2Array([head + Vector2(side * radius * 0.12, -radius * 0.18), head + Vector2(side * radius * 0.22, -radius * 0.4), head + Vector2(side * radius * 0.04, -radius * 0.22)]), Color(0.7, 0.5, 1.0, appear))
		else:
			draw_arc(head + Vector2(0, -radius * 0.3), radius * 0.16, 0.0, TAU, 24, Color(1.0, 0.92, 0.5, appear), 3.0)
