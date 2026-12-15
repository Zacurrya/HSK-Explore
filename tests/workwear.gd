extends SceneTree
const W := preload("res://scripts/characters/workwear.gd")
const Generator := preload("res://tools/build_workwear.gd")
func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var preview := Image.create(64*8,96*8,false,Image.FORMAT_RGBA8)
	preview.fill(Color("#f5f1e2"))
	var seen := {}
	for i in W.ROLES.size():
		var role: String = W.ROLES[i]
		assert(Generator.ROLES[i][0]==role)
		var sheet := W.sheet(role,[i%5,0,i%3,0,0,1,0])
		var im := sheet.get_image()
		assert(im.get_size()==Vector2i(256,384))
		assert(sheet.get_meta("blink").get_size()==Vector2(256,96))
		var key := W.GARMENTS.get_image().get_region(Rect2i(0,i*384,64,96)).get_data().hex_encode().md5_text()
		assert(not seen.has(key))
		seen[key] = true
		for face in 4:
			for step in 4:
				var box := Rect2i(face*64,step*96,64,96)
				assert(im.get_region(box).get_used_rect().size.y>55)
				assert(W.GARMENTS.get_image().get_region(Rect2i(box.position+Vector2i(0,i*384),box.size)).get_used_rect().size.y>20)
			preview.blend_rect(im,Rect2i(face*64,0,64,96),Vector2i((i%2)*256+face*64,floori(i/2.0)*96))
	if OS.has_environment("WORKWEAR_PREVIEW"):
		preview.save_png(OS.get_environment("WORKWEAR_PREVIEW"))
	for entry in [["chapter_02_shanghai/convenience_store","Cashier","seven_eleven"],["chapter_03_suzhou/day_suzhou_market","Cook","chef"]]:
		var scene = load("res://scenes/"+entry[0]+".tscn").instantiate()
		root.add_child(scene)
		var worker = scene.get_node("Environment/"+entry[1])
		assert(worker.uniform==entry[2] and worker.texture is AtlasTexture)
		assert(worker.size==Vector2(38,57))
		worker.facing = 3
		assert(worker.texture.region.position.x==192)
		worker.uniform = "florist"
		assert(worker.texture.atlas.get_size()==Vector2(256,384))
		scene.free()
	print("Passed 16 uniforms, 256 frames, blink layers and both authored workers")
	quit()
