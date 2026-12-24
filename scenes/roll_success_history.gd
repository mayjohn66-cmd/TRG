## Success presentation layered on the existing public-outcome history.
class_name RollSuccessHistory
extends "res://scenes/roll_history.gd"

var success_count := 0
var _success: RollSuccessDisplay

func _ready() -> void:
	super._ready()
	_success = RollSuccessDisplay.new()
	var column: Node = _rows.get_parent()
	column.add_child(_success)
	column.move_child(_success,_rows.get_index()+1)
	_success.hide()

func clear() -> void:
	super.clear()
	success_count = 0
	if _success != null: _success.clear()

func arm(turn: int, player: int, tool: StringName) -> void:
	super.arm(turn,player,tool)
	if _success != null: _success.configure(tool)


func reveal(turn: int, player: int, result: Dictionary) -> void:
	if turn!=turn_id or player!=player_id or result.get("tool_id",&"")!=tool_id: return
	if SINGLE_SHOT.has(tool_id): return  # 한 번에 끝나는 도구는 연속 굴림 기록판을 띄우지 않는다 (결과는 굴림 연출이 보여 준다)
	if not TRACKED.has(tool_id) and entries.is_empty() and not bool(result.get("reroll",false)) and not bool(result.get("ends_turn",false)) and not bool(result.get("can_continue",false)): return
	var details: Dictionary = result.get("details",{})
	var confirm := bool(details.get("voluntary",false))
	if tool_id==&"DICE_YACHT" and bool(details.get("confirmed",false)) and (details.get("rolled",[]) as Array).is_empty(): confirm = true
	if tool_id==&"DICE_BLACKJACK" and bool(details.get("confirmed",false)) and not bool(details.get("bust",false)) and not bool(details.get("blackjack",false)) and (details.get("new_cards",[]) as Array).is_empty(): confirm = true
	var appended := not confirm or entries.is_empty()
	if appended:
		entries.append({"text":_outcome(result),"tone":BAD if bool(result.get("ends_turn",false)) else (AGAIN if bool(result.get("reroll",false)) else GOOD),"success":tool_id==&"REVOLVER" and not bool(details.get("fired",false))})
	# Reroll awards can arrive on a Yacht confirmation without appending a row.
	var award := _is_success(result,confirm)
	if award: success_count += 1
	last_result = result.duplicate(true)
	_refresh(award if RollSuccessDisplay.supports(tool_id) else appended)
	# 왼쪽 기록판은 [한 번 더]가 나온 턴에만 띄운다 (2026-11 요청): 한 번 굴리고 끝나는 결과·턴 종료 결과는 굴림 연출과 알림이 이미 보여 준다.
	# 성공 표식을 쓰는 도구(리볼버 생존·7 당첨·역만·수레바퀴·불스아이·21)는 성공이 쌓였을 때, 그 밖의 도구(윷 등)는 한 번 더가 나온 뒤부터.
	if bool(result.get("reroll",false)): chained = true
	visible = success_count>0 if RollSuccessDisplay.supports(tool_id) else chained
	# HANDOFF-094: 리볼버의 누적 칸 숫자는 우상단 HeroStepCounter가 맡고, 왼쪽에는 생존 격발마다 황동 탄피가 쌓인다.
	# 윷 말고는 글자판(1  3칸 …)을 쓰지 않으므로, 성공 표식이 없는 도구는 보여 줄 것이 없다
	if not RollSuccessDisplay.supports(tool_id) and tool_id != &"YUT": visible = false

func _is_success(result: Dictionary, confirmation: bool) -> bool:
	if not RollSuccessDisplay.supports(tool_id) or bool(result.get("ends_turn",false)): return false
	var details: Dictionary = result.get("details",{})
	# 칸을 더해 가는 도구(리볼버·탄산·악어·해적): 안전하게 넘긴 시도마다 하나. [따기]·[멈추기]로 스스로 확정한 결과는 넣지 않는다.
	if tool_id in RollSuccessDisplay.SUM_TOOLS:
		return not confirmation and not bool(details.get("fired",false))
	return bool(result.get("reroll",false))

func uses_success_markers() -> bool:
	return RollSuccessDisplay.supports(tool_id)

func _refresh(animate_latest: bool = false) -> void:
	for row: Node in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	var heading := L10n.tf("%d회 굴림",[entries.size()])
	if uses_success_markers(): heading = L10n.tf("%d회 성공",[success_count])
	var printed := RollSuccessDisplay.is_ink_stamp(tool_id) or tool_id == &"YUT"
	_header.text = "" if printed else ("P%d" % player_id if tool_id==&"REVOLVER" else "P%d · %s" % [player_id,heading])
	_header.get_parent().visible = not printed  # Collapse the entire player/count heading above ink stamps.
	_tool_icon.texture = AugmentArt.load_first(AugmentArt.tool_candidates(tool_id))
	_tool_icon.visible = not printed
	_rows.visible = not uses_success_markers()
	_success.visible = uses_success_markers() and success_count>0
	if uses_success_markers(): _success.set_count(success_count,animate_latest)
	for index: int in range(maxi(0,entries.size()-MAX_VISIBLE),entries.size()) if not uses_success_markers() else []:
		var latest := index==entries.size()-1
		var row := _label(24,entries[index].tone)
		var tint := Color.WHITE
		if latest:
			tint = Color("ffd6ca") if entries[index].tone==BAD else (Color("fff0bb") if entries[index].tone==AGAIN else Color("e0f0cf"))
		row.add_theme_stylebox_override("normal",_plaque_style(tint))
		row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.max_lines_visible = 2
		var ink_stamp := tool_id==&"YUT" and str(entries[index].text) in ["윷","모"]
		if ink_stamp:
			row.set_meta("ink_stamp",true)
			row.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
			row.add_theme_font_size_override("font_size",50)
			row.add_theme_color_override("font_color",Color("ad3445") if str(entries[index].text)=="윷" else Color("337354"))
			row.add_theme_color_override("font_outline_color",Color.WHITE)
			row.add_theme_constant_override("outline_size",6)
			row.clip_text = false
			row.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.text = L10n.word(entries[index].text)
			row.rotation = deg_to_rad(-7.0 if str(entries[index].text)=="윷" else 5.0)
			var ink := ShaderMaterial.new()
			ink.shader = preload("res://scenes/roll_ink.gdshader")
			row.material = ink
		else:
			row.text = "%d  %s" % [index+1,L10n.t(entries[index].text)]
			row.visible = false  # 기록판에는 윷·모 도장만 남긴다: 마지막 낙·도·개·걸은 굴림 알약과 칸수 카운터가 보여 준다
		_rows.add_child(row)
		if latest and animate_latest:
			row.modulate.a = 0.25
			row.scale = Vector2(1.8,1.8) if ink_stamp else Vector2(0.94,0.94)
			var attach := row.create_tween().set_parallel()
			attach.tween_property(row,"modulate:a",1.0,0.15)
			if ink_stamp:
				var slam := row.create_tween()
				slam.tween_property(row,"scale",Vector2(0.9,0.9),0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				slam.tween_property(row,"scale",Vector2.ONE,0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			else:
				attach.tween_property(row,"scale",Vector2.ONE,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if bool(last_result.get("ends_turn",false)):
		_footer.text = L10n.t("턴 종료")
	elif bool(last_result.get("reroll",false)):
		_footer.text = ""
	elif bool(last_result.get("can_continue",false)):
		_footer.text = L10n.tf("%d칸 누적",[int(last_result.get("steps",0))]) if tool_id==&"REVOLVER" else L10n.t("계속 도전 가능")
	else:
		_footer.text = L10n.tf("%d칸 확정",[int(last_result.get("steps",0))])
	# 1.3.1 정리: 머리줄(P# · N회 성공·도구 그림)과 꼬리 글자판(N칸 누적·N칸 확정·턴 종료)은 띄우지 않는다.
	# 결과는 굴림 연출·알림이 보여 주고, 기록판에는 성공 표식(칩·도장)과 윷 도장만 남긴다. 글자는 기록·테스트용으로 계속 채운다.
	_footer.visible = false
	_header.get_parent().visible = false
	_tool_icon.visible = false
	if tool_id != &"YUT":
		_rows.visible = false
	_footer.add_theme_color_override("font_color",BAD if bool(last_result.get("ends_turn",false)) else UiSkin.INK)
	set_width(custom_minimum_size.x,true)
	reset_size()

func set_width(width: float, force: bool = false) -> void:
	if _success != null and RollSuccessDisplay.is_ink_stamp(tool_id):
		width = maxf(width,_success.custom_minimum_size.x)
	super.set_width(width,force)
	if _rows == null: return
	for row: Control in _rows.get_children():
		if row.has_meta("ink_stamp"):
			row.custom_minimum_size = Vector2(floorf((width-16.0)/3.0),62)
			row.pivot_offset = row.custom_minimum_size*0.5
			var font := row.get_theme_font("font")
			var glyph_width := font.get_string_size(row.text,HORIZONTAL_ALIGNMENT_LEFT,-1,50).x
			row.add_theme_font_size_override("font_size",mini(50,int(50.0*(row.custom_minimum_size.x-4.0)/maxf(glyph_width,1.0))))
		else:
			row.custom_minimum_size = Vector2(floorf((width-16.0)/3.0) if _wide else width,34)
	reset_size()
