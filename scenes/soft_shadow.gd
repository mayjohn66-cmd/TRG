# File: res://scenes/soft_shadow.gd
# Class: class_name SoftShadow
# Role: HUD-03 (HANDOFF-059) 보드·카드 더미 아래의 부드러운 접촉 그림자. 다각형을 조금씩 넓히며 옅은 층을 겹쳐 가장자리가 번져 보이게 그린다.
class_name SoftShadow
extends Control

## 그림자를 드리울 다각형 (부모 좌표).
var polygon: PackedVector2Array = PackedVector2Array():
	set(value):
		polygon = value
		queue_redraw()
var offset: Vector2 = Vector2(0, 16)
var spread: float = 18.0
var steps: int = 5
var color: Color = Color(0.16, 0.09, 0.03, 0.34)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	paint(self, polygon, offset, spread, steps, color)


## 다각형 무게중심에서 바깥으로 by 픽셀만큼 넓힌다 (볼록한 보드·카드 윤곽용).
static func grow(points: PackedVector2Array, by: float) -> PackedVector2Array:
	if points.is_empty():
		return points
	var center := Vector2.ZERO
	for point: Vector2 in points:
		center += point
	center /= float(points.size())
	var out := PackedVector2Array()
	for point: Vector2 in points:
		var away: Vector2 = point - center
		out.append(point + (away.normalized() * by if away.length() > 0.001 else Vector2.ZERO))
	return out


## 가운데는 진하고 가장자리로 갈수록 옅은 그림자 (층 steps개, 바깥 층일수록 넓고 옅다). 전체 진하기는 color.a 정도가 된다.
static func paint(canvas: CanvasItem, points: PackedVector2Array, shift: Vector2, width: float, layers: int, tint: Color) -> void:
	if points.size() < 3 or layers < 1:
		return
	var moved := PackedVector2Array()
	for point: Vector2 in points:
		moved.append(point + shift)
	var each: float = tint.a / float(layers)
	for layer: int in layers:
		var t: float = 1.0 - float(layer) / float(maxi(layers - 1, 1))  # 바깥(1) → 안쪽(0)
		canvas.draw_colored_polygon(grow(moved, width * t - width * 0.35), Color(tint, each))
