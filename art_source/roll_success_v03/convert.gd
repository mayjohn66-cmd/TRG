extends SceneTree
func _initialize() -> void:
	var base := "C:/Users/john9/Documents/Codex/2026-10-16/new-chat/work/trg-v140-art/"
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("C:/Users/john9/Documents/Codex/2026-10-16/new-chat/output/roll-shelf-v03/sources.json"))
	for id: String in manifest:
		var img := Image.load_from_file(manifest[id])
		# Ignore negligible alpha fringes when computing crop bounds; retain source pixels.
		var left := img.get_width()
		var right := 0
		var top := img.get_height()
		var bottom := 0
		for y: int in img.get_height():
			for x: int in img.get_width():
				if img.get_pixel(x,y).a > 0.10:
					left = mini(left,x)
					right = maxi(right,x)
					top = mini(top,y)
					bottom = maxi(bottom,y)
		var used := Rect2i(left,top,right-left+1,bottom-top+1)
		img = img.get_region(used)
		if id in ["rope", "tray"]:
			img.resize(256, 12 if id == "rope" else 40, Image.INTERPOLATE_LANCZOS)
		else:
			# Preserve the art's aspect and put it in a fixed square runtime canvas.
			var factor := minf(228.0/img.get_width(), 228.0/img.get_height())
			img.resize(maxi(1,roundi(img.get_width()*factor)),maxi(1,roundi(img.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
			var canvas := Image.create(256,256,false,Image.FORMAT_RGBA8)
			canvas.fill(Color.TRANSPARENT)
			canvas.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),Vector2i((256-img.get_width())/2,(256-img.get_height())/2))
			img = canvas
		img.save_webp(base+"assets/ui/trickcal/roll_success_v03/"+id+".webp",true,0.85)
	quit()
