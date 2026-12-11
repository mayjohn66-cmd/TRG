## Rulebook-only pointer, touch and responsive card layout checks.
extends SceneTree

var book: Rulebook
var failures: Array[String] = []
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok and not failures.has(message): failures.append(message)

func frames(count: int = 5) -> void:
	for index: int in count: await process_frame

func point(control: Control) -> Vector2:
	return control.get_global_transform_with_canvas()*(control.size*0.5)

func mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	event.pressed = down
	root.push_input(event,true)
	await frames(1)

func drag(from: Vector2, to: Vector2, touch: bool = false) -> void:
	if touch:
		var press := InputEventScreenTouch.new()
		press.position = from
		press.index = 0
		press.pressed = true
		root.push_input(press,true)
	else: await mouse(from,true)
	await frames(1)
	for step: int in range(1,9):
		var at := from.lerp(to,float(step)/8.0)
		if touch:
			var motion := InputEventScreenDrag.new()
			motion.index = 0
			motion.position = at
			motion.relative = (to-from)/8.0
			root.push_input(motion,true)
		else:
			var motion := InputEventMouseMotion.new()
			motion.position = at
			motion.global_position = at
			motion.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(motion,true)
		await frames(1)
	if touch:
		var release := InputEventScreenTouch.new()
		release.position = to
		release.index = 0
		release.pressed = false
		root.push_input(release,true)
	else: await mouse(to,false)
	await frames()

func capture(label: String) -> void:
	var folder := OS.get_environment("RULEBOOK_CAPTURE_DIR")
	if folder.is_empty(): return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(label+".png"))

func run() -> void:
	create_timer(160).timeout.connect(func() -> void: printerr("UI_RULEBOOK_SCROLL_FAIL timeout"); quit(1))
	PlayerSave.use_browser = false
	PlayerSave._data = PlayerSave.blank()
	PlayerSave._loaded = true
	var saved := PlayerSave.data().duplicate(true)
	AudioServer.set_bus_mute(0,true)
	root.content_scale_size = Vector2i(1366,768)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.notify_mouse_entered()
	# 1.4.0: 유령 늪 호박밭·차원문 그림이 도감 그림 표에 없어 보드판 장 전체가 비었다. 모든 보드 칸 종류의 도감 그림이 있어야 한다.
	for kinds: Dictionary in [BoardCatalog.SHOP_KINDS, BoardCatalog.PORTAL_KINDS]:
		for kind_id: StringName in kinds:
			var art: StringName = (kinds[kind_id] as Dictionary).get("rulebook", {}).get("art", &"")
			check(Rulebook.VISUALS.has(art) and Rulebook.VISUALS.texture(art) != null, "board tile %s rulebook art %s exists" % [kind_id, art])
	# Approved icon family once existed only in an uncommitted art checkout.
	# Exercise the actual rulebook renderer, not merely file presence.
	var art_book := Rulebook.new()
	var smooth_chip := art_book._chip("32칸",Color("65b9d7"))
	var chip_style := smooth_chip.get_theme_stylebox("normal") as StyleBoxFlat
	check(chip_style!=null and chip_style.anti_aliasing and chip_style.corner_detail>=16,"Small chips use smooth live borders without raster nine-slice shrinkage")
	smooth_chip.free()
	for id: StringName in [&"classic",&"monatium",&"belatien",&"spirit_mountain"]:
		var mini := Rulebook.MiniBoard.new()
		mini.board_id=id
		var layout := BoardCatalog.layout_of(id)
		var definition := BoardCatalog.def_of(id)
		for slot: String in ["shop","portal"]:
			var kind := BoardCatalog.tile_kind(definition[slot])
			for index: int in layout.get(str(kind.get("tiles_key","bakery_tiles")),[]):
				check(mini.tile_art(index,layout)==kind["rulebook"]["art"],"Special map tile shares its catalog artwork: %s/%s/%d" % [id,slot,index])
		for index: int in layout["dash_tiles"]:
			check(mini.tile_art(index,layout)==&"boost","Map boosters use the approved booster icon")
		check(mini.tile_art(1,layout)==&"","Ordinary map tile stays blank")
		var links := Rulebook.MiniBoard.warp_links(layout)
		check(links.size()==(1 if id==&"classic" else 0),"Wardrobe link is drawn once; non-warp boards have none")
		for link: Vector2i in links:
			check(layout["portal_warp_targets"][link.x]==link.y,"Displayed warp follows the authoritative board layout")
		for item: Array in Rulebook.MiniBoard.contrast_legend(id):
			check(item.size()==3 and Rulebook.VISUALS.has(item[2]),"Every map legend uses an existing approved picture")
		for contrast_mode: bool in [false,true]:
			mini.contrast=contrast_mode
			for extent: float in [300.0,301.0,360.0]:
				mini.size=Vector2.ONE*extent
				var first_rect := mini._tile_rect(0)
				var inset := extent-first_rect.end.x
				var previous_gap := -1.0
				for tile_index: int in BoardSpec.tile_count:
					var r := mini._tile_rect(tile_index)
					var opposite := mini._tile_rect((tile_index+BoardSpec.side*2)%BoardSpec.tile_count)
					check(r.size.is_equal_approx(opposite.size) and r.get_center().is_equal_approx(mini.size-opposite.get_center()),"Map cells are centrally symmetric at %.0fpx" % extent)
					var edge := int(tile_index/BoardSpec.side)
					var outer_margin: float = [extent-r.end.x,r.position.y,r.position.x,extent-r.end.y][edge]
					check(absf(outer_margin-inset)<0.001,"Corners and ordinary cells share an equal outer inset")
					var next := mini._tile_rect((tile_index+1)%BoardSpec.tile_count)
					var actual_gap: float = [r.position.y-next.end.y,r.position.x-next.end.x,next.position.y-r.end.y,next.position.x-r.end.x][edge]
					if previous_gap>=0.0:check(absf(actual_gap-previous_gap)<0.001,"Every corner-adjacent and ordinary cell gap is equal")
					previous_gap=actual_gap
		mini.free()
	for role: StringName in [&"board", &"capture", &"hidden_trap", &"pawn_ability", &"corner", &"halfway", &"bread", &"wardrobe", &"store", &"vending", &"witch_shop", &"cauldron", &"spirit", &"boost", &"pawn_basics"]:
		var image := Rulebook._art(role, Vector2(40, 40))
		var atlas := image.texture as AtlasTexture
		check(atlas != null, "Rulebook uses cropped artwork for %s" % role)
		if atlas != null:
			check(atlas.atlas.resource_path == "res://assets/ui/trickcal/rulebook/v04/%s.png" % role, "Approved v04 artwork remains connected: %s" % role)
			check(atlas.region.has_area() and Rect2(Vector2.ZERO, atlas.atlas.get_size()).encloses(atlas.region), "Imported artwork crop stays inside %s" % role)
		check(image.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Artwork never intercepts a chapter or entry click")
		image.free()
	for role: StringName in [&"roll", &"play_card", &"lawbook", &"supply", &"super"]:
		var image := Rulebook._art(role, Vector2(40, 40))
		var atlas := image.texture as AtlasTexture
		check(atlas != null and atlas.atlas.resource_path == "res://assets/ui/trickcal/rulebook/v05/%s.png" % role, "Unified chapter icon uses approved v05 artwork: %s" % role)
		if atlas != null:
			check(atlas.atlas.get_size() == Vector2(256, 256), "Chapter icons remain lightweight at runtime")
			check(atlas.region.has_area() and Rect2(Vector2.ZERO, atlas.atlas.get_size()).encloses(atlas.region), "Unified chapter crop remains valid")
		image.free()
	var defense_sources: Dictionary = {}
	for item: Dictionary in art_book._ch_capture()["entries"]:
		if item["title"] in ["방어 카드", "잡기 방어", "공격 방어", "함정 방어", "만능 방어"]:
			var texture: Texture2D = item.get("texture")
			if texture == null: texture = Rulebook.VISUALS.texture(item["art"])
			defense_sources[(texture.atlas if texture is AtlasTexture else texture).resource_path] = true
	check(defense_sources.size() == 5, "Defense overview and its four types have distinguishable illustrations")
	for chapter: int in [5,6,8,9,10]:
		for entry: Dictionary in art_book._chapter(chapter)["entries"]:
			if not entry.has("augment"): continue
			var definition: AugmentDef = AugmentRegistry.get_def(StringName(entry["augment"]))
			if definition == null: continue
			var expected: Texture2D = AugmentArt.load_first(AugmentArt.candidates(definition))
			var detail: Texture2D = entry.get("texture")
			if detail is AtlasTexture: detail = detail.atlas
			check(detail == expected, "Detail uses the draft artwork, including versioned/table overrides: %s" % entry["augment"])
			check(expected != null and maxi(expected.get_width(),expected.get_height()) >= 512, "360px detail has sufficient source resolution: %s" % entry["augment"])
	art_book.free()
	var card_book := Rulebook.new()
	for entry: Dictionary in card_book._ch_cards()["entries"]:
		if not entry.has("card"): continue
		var id: StringName = entry["card"]
		var card: BaseCard = CardRegistry.get_card(id)
		var face := CardSkin.body(card, Vector2(300,420),MainBoard.card_summary(id),MainBoard.category_label(card),true)
		var actual := face.find_child("CardArt",true,false) as TextureRect
		check(actual != null and actual.texture == entry["texture"], "Card detail uses the live card art, including table versions: %s" % id)
		face.free()
	check(CardSkin.art_path(&"ACT_16").ends_with("ACT_16_LETHE_MIB_V04.png"), "Amnesia Beam never falls back to the old IMMUNE placeholder")
	card_book.free()
	for role: StringName in [&"back", &"page_next", &"photo_corner"]:
		var texture: AtlasTexture = Rulebook.NAV_ART.texture(role)
		check(texture.atlas.get_width() <= 256 and texture.atlas.get_height() <= 256, "Painted navigation remains lightweight: %s" % role)
		check(Rect2(Vector2.ZERO, texture.atlas.get_size()).encloses(texture.region), "Painted navigation crop stays inside its source: %s" % role)
	var parent := Control.new()
	parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(parent)
	LobbyTheme.add_background(parent)
	L10n.install()
	for resolution: Vector2i in [Vector2i(844,390),Vector2i(740,360),Vector2i(1366,768)]:
		L10n.set_language("ko")
		root.size = resolution
		MobileSupport.force_touch = resolution.x<1000
		await frames()
		book = Rulebook.open(parent,4)
		await frames(10)
		check(is_equal_approx(book._stage.size.x,root.get_visible_rect().size.x),"Book uses available canvas width at %s" % resolution)
		for chapter: int in range(Rulebook.BOARD_SPREAD,Rulebook.TAB_NAMES.size()):
			book.show_spread(chapter)
			await frames(10)
			var scroll := book._right_scroll
			var grid := book._right_holder.get_node("EntryGrid") as GridContainer
			var board_chapter: bool = chapter==Rulebook.BOARD_SPREAD
			var expected_columns: int = 2 if board_chapter else (4 if MobileSupport.touch_mode() else 5)
			check(grid.columns==expected_columns,"UI-25 columns for chapter %d (%d)" % [chapter,grid.columns])
			check(not scroll.get_h_scroll_bar().visible,"No sideways overflow in chapter %d" % chapter)
			check(grid.get_theme_constant("v_separation")==(Rulebook.GRID_SEP if board_chapter else Rulebook.LIST_V_SEP),"List rows are 18px apart (UI-25), board showcase 20px")
			check(grid.get_theme_constant("h_separation")==(24 if board_chapter else Rulebook.LIST_H_SEP),"List columns are 20px apart (UI-25)")
			# UI-14: 격자는 안쪽 여백(왼 12 · 오른 24) 안에서 좌우 대칭
			var inner := book._right_margin.get_global_rect()
			var scale_x: float = book._right_margin.get_global_transform_with_canvas().get_scale().x
			var left_gap: float = grid.get_global_rect().position.x-(inner.position.x+12.0*scale_x)
			var bar_w: float = scroll.get_v_scroll_bar().size.x if scroll.get_v_scroll_bar().visible else 0.0
			var right_gap: float = (inner.end.x-(24.0-bar_w)*scale_x)-grid.get_global_rect().end.x
			check(left_gap>=-1.0 and right_gap>=-1.0 and absf(left_gap-right_gap)<3.0,"Grid sits centered inside its safe margins (chapter %d: %.0f vs %.0f)" % [chapter,left_gap,right_gap])
			check(absf(book._summary_banner.get_global_rect().get_center().x-grid.get_global_rect().get_center().x)<3.0 or chapter==Rulebook.CARD_SPREAD,"Banner shares the grid's centre line (chapter %d)" % chapter)
			for tile: Control in book._tiles:
				var face := tile.get_child(0) as Button
				var extent: Vector2 = Rulebook.BOARD_WIDE_CARD if board_chapter else Rulebook.list_card_size()
				check(face.size.is_equal_approx(extent) and tile.custom_minimum_size.is_equal_approx(extent),"List card keeps its fixed size (chapter %d: %s)" % [chapter,face.size])
				if not board_chapter:
					check(face.find_children("*","RichTextLabel",true,false).is_empty(),"UI-25: list cards carry no long description (chapter %d)" % chapter)
					check(face.find_child("ListName",true,false)!=null and face.find_child("CategoryBadge",true,false)!=null and face.find_child("ListArt",true,false)!=null,"UI-25: picture + name plate + category badge (chapter %d)" % chapter)
					var paper := face.get_node("PaintedCardPaper") as TextureRect
					var art := face.get_node("ListArt") as Control
					var marker := tile.get_meta("marker") as Control
					check(Rect2(Vector2.ZERO,extent).encloses(Rect2(marker.position,marker.size)), "Selection never protrudes outside the card")
					check(face.get_theme_stylebox("normal") is StyleBoxEmpty and marker.get_theme_stylebox("panel") is StyleBoxEmpty, "One painted rim replaces stacked geometric card borders")
					check(not (art.get_node("Outline") as Control).visible and not (art.get_node("Shadow") as Control).visible, "No duplicate illustration outline or shadow")
					marker.show()
					check(bool((paper.material as ShaderMaterial).get_shader_parameter("selected")), "Selection changes the existing painted rim")
					marker.hide()
					check(not bool((paper.material as ShaderMaterial).get_shader_parameter("selected")), "Deselection restores the category rim")
			await capture("chapter_%d_%d" % [chapter,resolution.x])
		book.show_spread(Rulebook.LAW_SPREAD)
		await frames()
		var switch_button := book._right_holder.find_child("BoardVariantButton", true, false) as Button
		check(switch_button != null, "The bakery law has a board variant button")
		check(book._right_holder.find_children("CollectionStamp","",true,false).is_empty(),"No stamp before any law is achieved")
		if switch_button != null:
			var variant_index := book._tiles.find(switch_button.get_parent())
			check(switch_button.text.begins_with(L10n.t("보드 %d/%d ▶").get_slice("%", 0)) and switch_button.text.ends_with("▶"), "The switch is a [Board 1/4 ▶] chip (%s)" % switch_button.text)
			check(switch_button.size.y >= (44.0 if MobileSupport.touch_mode() else 36.0) - 0.5 and absf(switch_button.size.x-108.0)<0.5, "The board chip keeps W108 and its touch height")
			var switch_point := point(switch_button)
			await drag(switch_point, switch_point + Vector2.ONE, MobileSupport.touch_mode())
			check(book.entry == -1, "The switch flips the card without opening its detail")
			check((book._content.entries[variant_index]["texture"] as Texture2D).resource_path == AugmentArt.ROOT + str(BoardCatalog.law_variant(&"monatium", "LAW_02")["icon"]), "Detail art switches with the card")
			var reverse_button := book._tiles[variant_index].get_node("BoardVariantButton") as Button
			check(reverse_button.text.contains("2/%d" % BoardCatalog.ids().size()), "The chip counts the board it shows (%s)" % reverse_button.text)
			switch_point = point(reverse_button)
			await drag(switch_point, switch_point + Vector2.ONE, MobileSupport.touch_mode())
			check(str(book._content.entries[variant_index].get("title", "")) == "Bad Carrot", "The second press shows the Belatien witch-shop card (%s)" % book._content.entries[variant_index].get("title", ""))
			var variant_boards: int = 0
			for board: Dictionary in BoardCatalog.available():
				if (board.get("law_variants", {}) as Dictionary).has("LAW_02"):
					variant_boards += 1
			for press: int in range(variant_boards - 1):
				var next_button := book._tiles[variant_index].get_node("BoardVariantButton") as Button
				switch_point = point(next_button)
				await drag(switch_point, switch_point + Vector2.ONE, MobileSupport.touch_mode())
				var flipped: bool = bool(book._content.entries[variant_index].get("variant_flipped", false))
				check(flipped == (press < variant_boards - 2), "Press %d shows %s" % [press + 3, "the next board card" if press < variant_boards - 2 else "the bakery card again"])
			# 상세 오른쪽 박스 1의 같은 칩 (UI-24·HANDOFF-019 답변 8)
			await drag(point(book._tiles[variant_index]),point(book._tiles[variant_index])+Vector2.ONE,MobileSupport.touch_mode())
			check(book.in_detail() and book.entry==variant_index,"Tapping the law card opens its spread")
			var detail_chip := book._page_column.find_child("DetailVariantButton",true,false) as Button
			check(detail_chip!=null and absf(detail_chip.size.x-108.0)<0.5,"Law detail box 1 carries the [Board 1/4 ▶] chip")
			if detail_chip!=null:
				var before_title: String = str(book._content.entries[variant_index]["title"])
				await drag(point(detail_chip),point(detail_chip)+Vector2.ONE,MobileSupport.touch_mode())
				check(book.in_detail() and str(book._content.entries[variant_index]["title"])!=before_title and (book.find_child("DetailName",true,false) as Label).text==str(book._content.entries[variant_index]["title"]),"The detail chip flips the shown board law")
			var titles: Array = book._page_column.find_children("BoxTitle","",true,false).map(func(label: Node) -> String: return (label as Label).text)
			check(titles==["특수 승리 조건","판정 시점 & 규칙","내 달성 기록"],"Law boxes follow the spec order (%s)" % [titles])
			book.show_entry(-1)
			await frames()
		book.show_spread(Rulebook.BOARD_SPREAD+1)
		await frames()
		var scroll := book._right_scroll
		var start := point(book._tiles[0])
		await drag(start,start-Vector2(0,180))
		check(scroll.scroll_vertical>=170 and book.entry==-1,"Mouse drag on a card scrolls without opening details")
		var before := scroll.scroll_vertical
		var middle := point(scroll)
		await drag(middle,middle+Vector2(0,100),true)
		check(scroll.scroll_vertical<=before-90 and book.entry==-1,"Finger drag scrolls back without selecting")
		scroll.scroll_vertical = 0
		await frames()
		await drag(point(book._tiles[0]),point(book._tiles[0])+Vector2(1,1))
		# UI-21: 팝업 없이 책 내곽이 양면 스프레드로
		check(book.entry==0 and book.in_detail(),"A short tap still opens exactly that card")
		check(book._spread_root.visible and not book._right_scroll.visible and not book._notebook_root.visible,"Detail replaces the list inside the book (no popup)")
		for gone: String in ["NotebookPopupDim","ClosePopupX","CloseEntry","PrevEntry","NextEntry"]:
			check(book.find_child(gone,true,false)==null,"Popup part %s is gone (UI-21)" % gone)
		check(book.find_children("*","Ribbon",true,false).is_empty() and book._spread_root.find_children("*","LinedPaper",true,false).is_empty(),"No ribbon and no lined paper in the spread")
		check(book._spread_root.get_node("PhotoSheet").position==Rulebook.SHEET_POS and book._spread_root.get_node("PhotoSheet").size==Rulebook.PAGE_SIZE,"Left white sheet at (284,144) 468x564 (UI-22)")
		check(book._page.position==Rulebook.RIGHT_PAGE_POS and is_equal_approx(book._page.size.y,Rulebook.PAGE_SIZE.y) and book._page.size.x>=Rulebook.PAGE_SIZE.x-0.5,"Right cream page at (792,144) 468x564 (UI-24)")
		check((book._page.get_theme_stylebox("panel") as StyleBoxFlat).bg_color==Rulebook.PAPER,"Right page is plain cream #fbf4df")
		check(is_equal_approx(book._spread_root.get_node("Spine").position.x+1.0,Rulebook.SPREAD_SPINE_X),"Spine sits at x 772")
		var inset := book._book_inset.get_global_rect()
		check(inset.encloses(book._spread_root.get_node("PhotoSheet").get_global_rect()) and inset.encloses(book._page.get_global_rect()),"Both pages stay inside the book")
		check(book._spread_root.get_node("PhotoSheet/PhotoCorners")!=null,"Sheet has the four photo corners")
		for navigation: Button in [book._stage.get_node("CloseBook"), book._arrow_prev, book._arrow_next]:
			var image := navigation.get_node("PaintedNavigation") as TextureRect
			check(navigation.get_theme_stylebox("normal") is StyleBoxEmpty, "Complete painted buttons bypass nine-slice deformation")
			check(image.stretch_mode == TextureRect.STRETCH_KEEP_ASPECT_CENTERED and image.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Navigation keeps artwork proportions and passes pointer input")
			navigation.button_down.emit()
			check(is_equal_approx(image.position.y, 2.0), "Pressed artwork settles without moving its hitbox")
			navigation.button_up.emit()
			check(is_zero_approx(image.position.y), "Released artwork returns to center")
		check((book._arrow_prev.get_node("PaintedNavigation") as TextureRect).flip_h and not (book._arrow_next.get_node("PaintedNavigation") as TextureRect).flip_h, "Page directions share one matching painted source")
		var visual := book._sheet_column.find_child("DetailVisual",true,false) as Control
		check(visual!=null and visual.size.x>=359.5 and visual.size.y>=359.5,"Left visual frame is 360x360")
		var boxes := book._page_column.find_children("InfoBox","",true,false)
		check(boxes.size()>=1 and boxes.size()<=3,"Right page holds 1-3 beige boxes")
		for box: Node in boxes:
			check(((box as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat).bg_color==Rulebook.BOX_FILL,"Boxes are #f1e9d2")
		check(book._page_scroll.vertical_scroll_mode==ScrollContainer.SCROLL_MODE_AUTO,"Right page scrolls only when needed")
		for tab: Button in book._group_tabs:
			check(not tab.visible,"Top group tabs hide in detail (UI-21)")
		check(book._title.text==("규칙 도감 - %s" % book._content.entries[0]["title"]) and is_equal_approx(book._title.size.x,Rulebook.TITLE_DETAIL_W) and is_equal_approx(book._title.position.x,110.0),"Detail title spans x 110-1030")
		var title_px := book._title.get_theme_font_size("font_size")
		check(title_px>=26 and title_px<=40,"Detail title shrinks within 40-26px (%d)" % title_px)
		var badge := book._list_buttons[book.spread].get_node("PositionBadge") as Label
		check(badge.visible and badge.text=="1 / %d" % book.entry_count(),"Active chapter tab shows 1 / n (%s)" % badge.text)
		check(book._list_box.visible and book._list_buttons[Rulebook.CARD_SPREAD].visible,"Left 7 chapter tabs stay in detail")
		var arrow_size: Vector2 = Rulebook.ARROW_TOUCH_SIZE if MobileSupport.touch_mode() else Rulebook.ARROW_SIZE
		check(book._arrow_prev.visible and book._arrow_next.visible and book._arrow_prev.size==arrow_size and book._arrow_next.size==arrow_size,"Edge arrows are %s" % arrow_size)
		check(is_equal_approx(book._arrow_prev.position.y,394.0) and is_equal_approx(book._arrow_prev.position.x+book._arrow_prev.size.x,272.0) and is_equal_approx(book._arrow_next.position.x,book._inset_right()-52.0),"Arrows sit at x 228 / 1272, y 394")
		check(not book._arrow_prev.get_global_rect().intersects(book._spread_root.get_node("PhotoSheet").get_global_rect()) and not book._arrow_next.get_global_rect().intersects(book._page.get_global_rect()),"Arrows do not overlap the pages")
		await capture("detail_%d" % resolution.x)
		# 실제 클릭·터치: [>] [<] 와 [←] 2단계 복귀
		for touch: bool in [false, true]:
			book.show_entry(0)
			await frames()
			await drag(point(book._arrow_next),point(book._arrow_next)+Vector2.ONE,touch)
			check(book.entry==1 and badge.text=="2 / %d" % book.entry_count(),"[>] responds to a real %s" % ("touch" if touch else "click"))
			await drag(point(book._arrow_prev),point(book._arrow_prev)+Vector2.ONE,touch)
			check(book.entry==0,"[<] responds to a real %s" % ("touch" if touch else "click"))
			await drag(point(book._arrow_prev),point(book._arrow_prev)+Vector2.ONE,touch)
			check(book.entry==book.entry_count()-1,"[<] wraps to the last entry")
			var back_button := book._stage.get_node("CloseBook") as Button
			await drag(point(back_button),point(back_button)+Vector2.ONE,touch)
			check(is_instance_valid(book) and book.entry==-1 and not book.in_detail() and book._right_scroll.visible,"[←] returns from detail to the list first")
		book.show_entry(0)
		await frames()
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.pressed = true
		root.push_input(esc,true)
		await frames()
		check(is_instance_valid(book) and book.entry==-1,"Esc returns from detail to the list")
		book.show_entry(0)
		await frames()
		var other_tab := book._list_buttons[Rulebook.CARD_SPREAD]
		await drag(point(other_tab),point(other_tab)+Vector2.ONE)
		check(book.spread==Rulebook.CARD_SPREAD and book.entry==-1,"A chapter tab in detail jumps straight to that list")
		book.show_spread(Rulebook.BOARD_SPREAD+1)
		await frames()
		await drag(point(book._tiles[0]),point(book._tiles[0])+Vector2(1,1),true)
		check(book.entry==0,"Native touch tap opens the same card without a mouse click")
		# 카테고리별 박스 구성 (RULEBOOK_SPEC 4.2 표)
		var expected_boxes: Dictionary = {Rulebook.BOARD_SPREAD: ["보드 전용 특수 칸","공용 트랙 & 부스터","연동 특수 승리 법전"], Rulebook.BOARD_SPREAD+1: ["조작 & 핵심 규칙","전체 족보 표"], Rulebook.BOARD_SPREAD+2: ["상시 능력","1회 필살기","진화 / 특수 조건"]}
		for chapter: int in expected_boxes:
			book.show_spread(chapter, 0)
			await frames()
			var names: Array = book._page_column.find_children("BoxTitle","",true,false).map(func(label: Node) -> String: return (label as Label).text)
			check(names==expected_boxes[chapter],"Chapter %d boxes follow the spec (%s)" % [chapter,names])
		book.show_spread(Rulebook.CARD_SPREAD)
		for index: int in book.entry_count():
			book.show_entry(index)
			var names: Array = book._page_column.find_children("BoxTitle","",true,false).map(func(label: Node) -> String: return (label as Label).text)
			var quoted: bool = book._content.entries[index].has("note")
			check(names==["카드 효과","세부 규칙 / 주의사항"],"Card boxes: effect and details (%s)" % [names])
			var doodle := book._page_column.find_child("QuoteDoodle",true,false)
			check((doodle!=null)==quoted and (doodle==null or doodle.find_children("*","PanelContainer",true,false).is_empty()),"A card quote is a short doodle line, not a titled box")
		for chapter: int in [Rulebook.LAW_SPREAD+1, Rulebook.LAW_SPREAD+2]:
			book.show_spread(chapter)
			for index: int in book.entry_count():
				book.show_entry(index)
				var data: Dictionary = book._content.entries[index]
				var names: Array = book._page_column.find_children("BoxTitle","",true,false).map(func(label: Node) -> String: return (label as Label).text)
				check(names==(["핵심 효과","리스크 / 발동 조건"] if not (data.get("rows",[]) as Array).is_empty() else ["핵심 효과"]),"Supply/super: effect box, then risk only when there is one (%s)" % [names])
				var first: Node = book._page_column.find_children("InfoBox","",true,false)[0]
				check((data.get("points",[]) as Array).is_empty() or first.find_children("BulletDot","",true,false).size()==(data["points"] as Array).size(),"HANDOFF-019 review 3: result bullets stay in the effect box with their lead sentence")
		# HANDOFF-019 검수 1·2: 목록 칩은 짧게, 자해 초증강은 경고 배지
		book.show_spread(Rulebook.BOARD_SPREAD+1)
		for tile: Control in book._tiles:
			check((tile.find_child("CategoryBadge",true,false) as Label).text=="도구","Tool list badge is just 도구")
		book.show_spread(Rulebook.LAW_SPREAD+2)
		var risky := 0
		for tile: Control in book._tiles:
			var badge_label := tile.find_child("CategoryBadge",true,false) as Label
			check(badge_label.text=="초증강","Super list badge is just 초증강")
			check(badge_label.get_combined_minimum_size().x<=tile.size.x*0.5,"List badge stays well inside the card")
			if tile.find_child("SelfRiskBadge",true,false)!=null: risky += 1
		check(risky==SuperAugments.SELF_RISK.filter(func(id: StringName) -> bool: return ReleaseGate.is_open(str(ReleaseGate.AUGMENT_SINCE.get(id, "")))).size(),"Self-risk supers carry the warning badge (%d)" % risky)
		# UI-23: 보드판 [3D 전경 | 칸 지도]
		book.show_spread(Rulebook.BOARD_SPREAD, 0)
		await frames()
		var toggle := book._sheet_column.find_child("BoardViewToggle",true,false) as Control
		check(toggle!=null and absf(toggle.size.x-Rulebook.BOARD_TOGGLE.x)<0.5 and toggle.size.y>=(Rulebook.BOARD_TOGGLE_TOUCH_H if MobileSupport.touch_mode() else Rulebook.BOARD_TOGGLE.y)-0.5,"Board detail has the 240-wide view toggle")
		check(book.board_view==0 and book._sheet_column.find_child("BoardPreview",true,false)!=null and book._sheet_column.find_child("ContrastBoard",true,false)==null,"3D view is the default")
		var map_button := book._sheet_column.find_child("BoardViewMap",true,false) as Button
		await drag(point(map_button),point(map_button)+Vector2.ONE,MobileSupport.touch_mode())
		var map := book._sheet_column.find_child("ContrastBoard",true,false) as Control
		check(book.board_view==1 and map!=null and book._sheet_column.find_child("BoardPreview",true,false)==null,"[Tile map] swaps the 3D view for the map in place")
		var legend := book._sheet_column.find_child("MapLegend",true,false) as Control
		check(legend!=null and legend.size.y<=44.0,"Map legend stays within two short lines (%.0f)" % (legend.size.y if legend!=null else -1.0))
		check(book._spread_root.get_node("PhotoSheet").get_global_rect().encloses(book._sheet_column.get_global_rect()),"Toggle, map, name and chips fit inside the sheet")
		book.step(1)
		await frames()
		check(book.entry==1 and book.board_view==1,"The map stays chosen while flipping boards")
		await capture("board_map_%d" % resolution.x)
		book.show_spread(Rulebook.CARD_SPREAD)
		await frames()
		var long_index := 0
		var rows := 0
		for index: int in book.entry_count():
			var count: int = book._content.entries[index].get("rows",[]).size()
			if count>rows:
				rows = count
				long_index = index
		# 1.4.0부터 카드 장에 저절로 넘칠 만큼 긴 항목이 없다 (일기토가 종목별 7장으로 나뉘었다): 가장 긴 항목에 줄을 덧붙여 스크롤·끌기를 검사한다
		var long_rows: Array = book._content.entries[long_index].get("rows", [])
		for extra: int in 12:
			long_rows.append(["시험 줄 %d" % (extra + 1), "긴 상세 설명이 오른쪽 페이지 아래로 넘치는지 확인하는 시험용 줄"])
		book._content.entries[long_index]["rows"] = long_rows
		book.show_entry(long_index)
		await frames(10)
		var detail := book._page_scroll
		check(detail.get_v_scroll_bar().max_value>detail.size.y,"Long real card rules scroll on the right page")
		await drag(point(detail),point(detail)-Vector2(0,150),true)
		check(detail.scroll_vertical>0 and book.entry==long_index,"Long entry detail supports finger dragging")
		book.show_entry(-1)
		await frames()
		var bar := scroll.get_v_scroll_bar()
		scroll.scroll_vertical = int(bar.max_value)
		await frames()
		check(book._tiles.back().get_global_rect().end.y<=scroll.get_global_rect().end.y+2.0,"The last card can be reached without clipping its bottom")
		var tab := book._list_buttons[Rulebook.CARD_SPREAD]
		await mouse(point(tab),true)
		await mouse(point(tab),false)
		check(book.spread==Rulebook.CARD_SPREAD,"Chapter tabs still receive normal button input")
		for lang: String in ["ko","en","ja"]:
			L10n.set_language(lang)
			book.show_spread(Rulebook.CARD_SPREAD)
			await frames()
			check(book._right_scroll.size.x<=book._book_inset.size.x,"Translated card grid stays in book")
			book.show_entry(0)
			await frames()
			check(not book._page_scroll.get_h_scroll_bar().visible,"Translated card detail has no sideways clipping")
			var font: Font = book._title.get_theme_font("font")
			var title_px2 := book._title.get_theme_font_size("font_size")
			check(title_px2>=26 and (font.get_string_size(L10n.t(book._title.text),HORIZONTAL_ALIGNMENT_LEFT,-1,title_px2).x<=book._title.size.x or title_px2==26),"Translated detail title fits or ellipsizes at 26px (%s)" % lang)
		L10n.set_language("ko")
		# UI-01: 카드 장 분류 필터 5종 (배너 대신), [<][>]는 필터 안에서만
		book.show_spread(Rulebook.CARD_SPREAD)
		await frames()
		check(book._filter_row.visible and not book._summary_banner.visible,"Card chapter shows the filter row instead of the banner")
		check(not book._arrow_prev.visible and not book._arrow_next.visible,"Catalog list has no edge arrows")
		check(book._filter_buttons.size()==5,"Five card filter pills")
		check(Rulebook.card_filter_count(-1)==book._tiles.size(),"[All] counts every card tile")
		check(book._right_scroll.get_global_rect().position.y>=book._filter_row.get_global_rect().end.y-2.0,"Card grid starts below the filter pills")
		book._right_scroll.scroll_vertical = 300
		await mouse(point(book._filter_buttons[3]),true)
		await mouse(point(book._filter_buttons[3]),false)
		await frames()
		check(book.card_filter==GameEnums.CardCategory.TRAP and book._tiles.size()==Rulebook.card_filter_count(GameEnums.CardCategory.TRAP),"Trap filter keeps only trap cards")
		check(book._right_scroll.scroll_vertical==0,"Switching filter scrolls back to the top")
		book.show_entry(book.entry_count()-1)
		await frames()
		check(not book._filter_row.visible,"Filter pills hide in the detail spread")
		book._arrow_next.pressed.emit()
		await frames()
		check(book.entry==0 and CardRegistry.get_card(book._content.entries[0]["card"]).category==GameEnums.CardCategory.TRAP,"[>] wraps inside the filtered cards")
		book.show_entry(-1)
		book.set_card_filter(-1)
		await frames()
		check(book._tiles.size()==Rulebook.card_filter_count(-1),"[All] restores the full card grid")
		book.show_spread(Rulebook.BOARD_SPREAD)
		await frames()
		check(book._summary_banner.visible and not book._filter_row.visible,"Other catalog chapters keep the summary banner")
		# UI-03: 백업 팝업 [x]와 바깥 누르기
		book._toggle_save_popup()
		await frames()
		check(book._save_close.size.x>=36.0 and book._save_popup.get_global_rect().encloses(book._save_close.get_global_rect()),"Backup popup has an [x] button")
		check((book._code_field.get_theme_stylebox("normal") as StyleBoxFlat).bg_color==LobbyTheme.INPUT_BG,"Backup code field uses the bright input skin")
		await mouse(point(book._save_close),true)
		await mouse(point(book._save_close),false)
		check(not book._save_popup.visible,"[x] closes the backup popup")
		book._toggle_save_popup()
		await frames()
		var away := book._stage.get_global_transform_with_canvas()*Vector2(700,600)
		await mouse(away,true)
		await mouse(away,false)
		check(not book._save_popup.visible and book.entry==-1,"Clicking outside closes the backup popup without opening a tile")
		# UI-04·UI-10: 기본 규칙 노트는 첫 화면에 판 전체·꿀팁까지
		book.show_spread(3)
		await frames(8)
		var board := book._left_holder.find_child("BoardPanel",true,false).get_child(0) as Control
		check(board.size.x<=Rulebook.BASIC_BOARD_PX+0.5 and book._left_scroll.get_global_rect().encloses(board.get_global_rect()),"Special-tile board shows down to the start line without scrolling")
		book.show_spread(1)
		await frames(8)
		var turn_bar := book._left_scroll.get_v_scroll_bar()
		check(turn_bar.max_value<=turn_bar.page+1.0,"One-turn overview shows its tip box without scrolling")
		for index: int in book._list_buttons.size():
			if book._list_buttons[index].visible:
				check(book._list_buttons[index].size.y>=48.0,"Chapter buttons stay touch-sized")
		# HANDOFF-016 (UI-11~20): 좌우 24px 대칭 · 탭 분리 · 헤더 끝선 · 격자 간격 · 보드판 2열 · 기본 규칙 타일 · 아이콘
		var outer := book._book_outer.get_global_rect()
		var view := root.get_visible_rect()
		var tabs_rect := book._list_box.get_global_rect()
		check(absf((view.end.x-outer.end.x)-(tabs_rect.position.x-view.position.x))<2.0 and absf(tabs_rect.position.x-view.position.x-24.0)<2.0,"Tabs and book keep equal 24px screen gutters (UI-11: %s / %s in %s)" % [tabs_rect, outer, view])
		check(book._list_box.get_global_rect().end.x<=book._book_inset.get_global_rect().position.x-4.0,"Chapter tabs never reach into the cream page (UI-11)")
		var backup_rect := (book._stage.get_node("SaveBackup") as Control).get_global_rect()
		check(absf(backup_rect.end.x-outer.end.x)<2.0,"Backup button shares the book's right edge (UI-13)")
		var tabs_center := (book._group_tabs[0].get_global_rect().position.x+book._group_tabs[1].get_global_rect().end.x)*0.5
		check(absf(tabs_center-outer.get_center().x)<2.0,"Top tabs are centred on the book (UI-13)")
		book.show_spread(Rulebook.BOARD_SPREAD)
		await frames(6)
		var board_card := book._tiles[0].get_node("BoardCard") as Control
		check(board_card.size==Rulebook.BOARD_WIDE_CARD and board_card.find_child("BoardLawChip",true,false)!=null,"Board chapter shows 2-column wide showcase cards with a law chip (UI-18)")
		var chip := board_card.find_child("BoardLawChip",true,false) as Control
		check(chip.size.x>=80.0,"Law chip keeps a readable width")
		book.show_spread(0)
		await frames(6)
		check((book._right_holder.get_node("EntryGrid") as GridContainer).columns==2 and book._tiles[0].size.x>=Rulebook.BASIC_TILE_LARGE.x-0.5 and book._tiles[0].size.y>=Rulebook.BASIC_TILE_LARGE.y-0.5,"Four-entry chapters use 2x2 226x148 tiles (UI-26)")
		book.show_spread(2)
		await frames(6)
		var grid2 := book._right_holder.get_node("EntryGrid") as GridContainer
		check(grid2.columns==3 and grid2.get_theme_constant("h_separation")==Rulebook.BASIC_TILE_SEP,"Basic rule tiles keep 14px gaps (UI-19)")
		var badges := 0
		var doubled := false
		var masked := false
		for tile: Control in book._tiles:
			if tile.find_child("ShieldBadge",true,false)!=null: badges += 1
			if tile.name=="Entry_업기": doubled = tile.find_children("PiggybackPawn*","",true,false).size()==2
			if tile.name=="Entry_만능 방어": masked = tile.find_child("RoundMask",true,false)!=null
		check(badges==3,"Capture/attack/trap guard tiles carry the mini shield badge (UI-20: %d)" % badges)
		var names: Array = []
		for tile: Control in book._tiles: names.append(str(tile.name))
		check(doubled,"Piggyback tile shows two overlapping pawns (UI-20: %s)" % [names])
		check(masked,"All-round guard art is clipped to the round plate (UI-20)")
		book.show_spread(3)
		await frames(8)
		var panel := book._left_holder.find_child("BoardPanel",true,false) as Control
		check(panel is HBoxContainer,"Special tiles: mini board and legend sit side by side (UI-17)")
		check(book._left_scroll.get_global_rect().encloses(panel.get_global_rect()),"Mini board and the whole legend show without scrolling (UI-17)")
		check(book._detail_margin.get_theme_constant("margin_right")==24,"HANDOFF-019 review 4: basic note text keeps clear of the leather edge")
		# UI-26: 기본 규칙 [<] 노트 · 타일 [>] 비겹침, 4장 순환
		check(book._note_leather.position==Rulebook.NOTE_POS and book._note_leather.size==Rulebook.NOTE_SIZE,"Basic note at (280,142) 500x564")
		check(book._right_scroll.position==Rulebook.BASIC_TILES_POS and is_equal_approx(book._right_scroll.size.y,564.0) and book._right_scroll.size.x>=Rulebook.BASIC_TILES_SIZE.x-0.5,"Basic tiles at (796,142) 468 wide")
		check(book._arrow_prev.visible and book._arrow_next.visible and not book._arrow_prev.get_global_rect().intersects(book._note_leather.get_global_rect()) and not book._arrow_next.get_global_rect().intersects(book._right_scroll.get_global_rect()),"Basic arrows never overlap the note or tiles (UI-26)")
		await drag(point(book._arrow_next),point(book._arrow_next)+Vector2.ONE,MobileSupport.touch_mode())
		check(book.spread==0,"[>] on the last basic chapter wraps to the first")
		await drag(point(book._arrow_prev),point(book._arrow_prev)+Vector2.ONE,MobileSupport.touch_mode())
		check(book.spread==3,"[<] on the first basic chapter wraps to the last")
		check(book.find_child("PositionBadge",true,false)==null or not book._list_buttons[3].get_node("PositionBadge").visible,"Basic chapters show no detail position badge")
		book.queue_free()
		await frames()
	check(PlayerSave.data()==saved,"Browsing and dragging do not change saved records")
	parent.queue_free()
	await frames()
	if failures.is_empty(): print("UI_RULEBOOK_SCROLL_OK: %d checks" % checks); quit(0)
	else:
		for failure: String in failures: printerr("UI_RULEBOOK_SCROLL_FAIL: "+failure)
		quit(1)
