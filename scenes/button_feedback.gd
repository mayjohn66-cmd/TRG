## Global, event-driven feedback for custom buttons not built by UiSkin.
## Keeps their art, semantic/selection colors, hitboxes and original style margins.
extends Node

## 눌림·올림 그늘 한 장. 반투명 StyleBoxFlat은 원·캡슐처럼 곧은 변이 없는 모양에서 테두리 조각이 겹쳐 검은 점과 끊긴 선이 생겼다.
## 겹치지 않는 고리로 이어 그려 어느 크기·배율에서도 이음매가 없다. 고리: 바깥 번짐 → 그늘 → 안쪽 색 → 가운데.
class SoftShade extends RefCounted:
	const ARC_STEPS := 10
	const FEATHER := 0.8
	var fill := Color.TRANSPARENT
	var edge := Color.TRANSPARENT
	var depth := Vector2.ZERO  # 안쪽 그늘 두께 (왼쪽, 위쪽)
	var radius := 12.0

	func draw(canvas: RID, rect: Rect2) -> void:
		var mesh:=build(rect)
		RenderingServer.canvas_item_add_triangle_array(canvas,mesh.indices,mesh.points,mesh.colors)

	func build(rect: Rect2) -> Dictionary:
		var half:=minf(rect.size.x,rect.size.y)*.5
		var inner:=minf(maxf(depth.x,depth.y)+FEATHER,half)
		var r:=clampf(radius,inner,half)
		var core:=rect.grow(-r)
		var corners: Array[Vector2]=[core.position,Vector2(core.end.x,core.position.y),core.end,Vector2(core.position.x,core.end.y)]
		var points:=PackedVector2Array()
		var colors:=PackedColorArray()
		var indices:=PackedInt32Array()
		var clear:=Color(fill,0.0)
		for corner: int in 4:
			for step: int in ARC_STEPS+1:
				var normal:=Vector2.from_angle(PI+corner*PI*.5+PI*.5*step/ARC_STEPS)
				# 빛이 오른쪽 아래에서 든 것처럼 위·왼쪽을 보는 변만 어둡다. 두께가 0인 쪽은 그늘색도 안쪽 색과 같아 턱이 없다.
				var sink:=Vector2(maxf(0.0,-normal.x)*depth.x,maxf(0.0,-normal.y)*depth.y)
				var most:=maxf(depth.x,depth.y)
				var weight:=sink.length()/most if most>0.0 else 0.0
				var rim:=fill.lerp(edge,weight)
				var outer:=corners[corner]+normal*r
				var lip:=outer-normal*FEATHER
				points.append_array([outer,lip,lip+sink])
				colors.append_array([clear,rim,fill])
		var count:=4*(ARC_STEPS+1)
		for i: int in count:
			var next:=(i+1)%count
			for ring: int in 2:
				var a:=i*3+ring
				var b:=next*3+ring
				indices.append_array([a,b,b+1,a,b+1,a+1])
		points.append(rect.get_center())
		colors.append(fill)
		for i: int in count: indices.append_array([count*3,i*3+2,((i+1)%count)*3+2])
		return {"points":points,"colors":colors,"indices":indices}

class StateStyle extends StyleBox:
	var base: StyleBox
	var normal: StyleBox
	var shade: SoftShade  # 단색 단추용
	var art: StyleBoxTexture  # 그림 단추용: 그림 자체의 밝기만 바꾼 사본
	var pressed := false
	var radius := 12

	func _get_minimum_size() -> Vector2:
		return base.get_minimum_size()

	func _get_style_margin(side: Side) -> float:
		var margin:=base.get_margin(side)
		var shift:=minf(2.0,base.get_margin(SIDE_BOTTOM)) if pressed else 0.0
		return margin+shift if side==SIDE_TOP else (margin-shift if side==SIDE_BOTTOM else margin)

	func _draw(canvas: RID, rect: Rect2) -> void:
		if art!=null:
			art.draw(canvas,rect)
			return
		base.draw(canvas,rect)
		if shade!=null and rect.size.x>2 and rect.size.y>2: shade.draw(canvas,rect.grow(-1))

class Driver extends Node:
	var button: Button
	var pending := false
	var applying := false
	var original_modulate := Color.WHITE
	var tinted := false

	func _ready() -> void:
		button=get_parent() as Button
		button.theme_changed.connect(schedule)
		button.resized.connect(schedule)
		button.mouse_entered.connect(update_tint)
		button.mouse_exited.connect(update_tint)
		button.button_down.connect(update_tint)
		button.button_up.connect(update_tint)
		button.visibility_changed.connect(update_tint)
		# Disabled/toggle state changes also redraw without mouse movement.
		button.draw.connect(update_tint)
		schedule()

	func schedule() -> void:
		if applying or pending: return
		pending=true
		sync.call_deferred()

	func sync() -> void:
		pending=false
		if not is_instance_valid(button) or not button.is_inside_tree(): return
		var normal:=button.get_theme_stylebox("normal")
		if normal is StyleBoxEmpty:
			update_tint()
			return
		var radius:=roundi(minf(button.size.x,button.size.y)*.25)
		# 단추 자체의 모서리 둥글기를 먼저 따른다: 정사각에 가까운 네모 단추(난이도 칸 88×80 등)에 동그란 눌림 그림자를 덧그리면
		# 선택(토글)된 칸 안에 타원이 떠 보였다 (1.3.1). 둥글기를 모르는 그림 단추만 정사각이면 원으로 본다.
		if normal is StyleBoxFlat:
			radius=(normal as StyleBoxFlat).corner_radius_top_left
		elif button.size.x>0 and absf(button.size.x-button.size.y)<button.size.y*.15:
			radius=roundi(button.size.y*.5)
		applying=true
		for state: String in ["hover","pressed","hover_pressed"]:
			var current:=button.get_theme_stylebox(state)
			if current.has_meta("ui_button_feedback"): continue
			if current is StateStyle and current.normal==normal and current.radius==radius: continue
			var base: StyleBox=current.base if current is StateStyle else current
			# An absent hover_pressed uses the button's actual pressed artwork.
			if state=="hover_pressed" and not button.has_theme_stylebox_override(state):
				base=button.get_theme_stylebox("pressed")
				if base is StateStyle: base=base.base
			var wrapper:=StateStyle.new()
			wrapper.base=base
			wrapper.normal=normal
			wrapper.radius=radius
			wrapper.pressed=state!="hover"
			# 원래 스킨의 안쪽 여백을 그대로 옮긴다: 가상 _get_style_margin만으로는 get_margin이 0을 돌려줘
			# 마우스를 올리면 글자·아이콘이 왼쪽으로 쏠렸다 (1.3.1 허브 언어 버튼 제보). 눌림은 위로 2px 내려앉는다.
			var shift:=minf(2.0,base.get_margin(SIDE_BOTTOM)) if wrapper.pressed else 0.0
			wrapper.content_margin_left=base.get_margin(SIDE_LEFT)
			wrapper.content_margin_right=base.get_margin(SIDE_RIGHT)
			wrapper.content_margin_top=base.get_margin(SIDE_TOP)+shift
			wrapper.content_margin_bottom=base.get_margin(SIDE_BOTTOM)-shift
			if base is StyleBoxTexture:
				# 그림의 모서리 모양은 알 수 없다: 어림한 도형을 덧그리면 모서리에 다른 호가 비치거나 밖으로 샜다. 그림째 밝기를 바꾼다.
				wrapper.art=base.duplicate() as StyleBoxTexture
				wrapper.art.modulate_color*=Color(.89,.89,.89) if wrapper.pressed else Color(1.05,1.04,1.0)
			else:
				wrapper.shade=SoftShade.new()
				wrapper.shade.radius=maxf(0.0,radius-1.0)
				wrapper.shade.fill=Color(0,0,0,.075) if wrapper.pressed else Color(1,.94,.73,.12)
				wrapper.shade.edge=wrapper.shade.fill
				if wrapper.pressed:
					wrapper.shade.edge=Color(0,0,0,.30)
					wrapper.shade.depth=Vector2(2,3)
			button.add_theme_stylebox_override(state,wrapper)
		applying=false
		update_tint()

	## Transparent hit areas paint their real shape in child controls (profile,
	## avatar and illustrated cards). Tint that content instead of drawing a box.
	func update_tint() -> void:
		if not is_instance_valid(button): return
		var active:=button.is_visible_in_tree() and not button.disabled
		var transparent:=button.get_theme_stylebox("normal") is StyleBoxEmpty
		var down:=active and button.is_pressed()
		var hover:=active and button.is_hovered()
		if transparent and (down or hover):
			if not tinted: original_modulate=button.modulate
			tinted=true
			var target:=original_modulate*(Color(.84,.84,.82) if down else Color(1.1,1.08,1.03))
			if button.modulate!=target: button.modulate=target
		elif tinted:
			button.modulate=original_modulate
			tinted=false

func _ready() -> void:
	get_tree().node_added.connect(added)
	visit(get_tree().root)

func visit(node: Node) -> void:
	added(node)
	for child: Node in node.get_children(): visit(child)

func added(node: Node) -> void:
	if not node is Button or node.has_meta("global_button_feedback"): return
	node.set_meta("global_button_feedback",true)
	attach.call_deferred(node)

## A menu can free a control before this deferred call arrives. Accept the
## stale Variant so validity is checked before Godot tries a typed conversion.
func attach(button: Variant) -> void:
	if not is_instance_valid(button) or not button.is_inside_tree(): return
	var driver:=Driver.new()
	driver.name="ButtonFeedback"
	button.add_child(driver)
