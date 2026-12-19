extends SceneTree
## Keep the same authored sprite before and after Mei starts walking, even
## on visits that skip the gate greeting. Run with Godot --headless.
const Appearance := preload("res://scripts/chapter_08_zhangjiajie/mei_appearance.gd")
const ROOT := "res://scenes/chapter_08_zhangjiajie/"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var frames := Appearance.sheet()
	assert(frames.get_size()==Vector2(256,384))
	for name in ["wulingyuan_south_gate","golden_whip_stream","yuanjiajie_ridge","tianmen_ladder"]:
		var scene := (load(ROOT+name+".tscn") as PackedScene).instantiate()
		var sprite := scene.get_node("NPCs/Mei/Sprite") as Sprite2D
		assert(sprite.texture==frames and sprite.hframes==4 and sprite.vframes==4)
		assert(not sprite.region_enabled)
		assert(sprite.frame_coords==Vector2i(1 if name=="tianmen_ladder" else 0,0))
		Appearance.use_walk_frames(sprite)
		assert(sprite.texture==frames and sprite.hframes==4 and sprite.vframes==4)
		for npc in scene.get_node("NPCs").get_children():
			if npc.name!="Mei" and npc.has_node("Sprite"):
				assert(npc.get_node("Sprite").texture!=frames)
		scene.free()
	var sheet := frames.get_image()
	for direction in 4:
		var head := sheet.get_region(Rect2i(direction*64,0,64,47))
		assert(head.get_used_rect().size.x>18)
		for step in range(1,4):
			var other := sheet.get_region(Rect2i(direction*64,step*96,64,47))
			for y in 47:
				for x in 64:
					var pixel := head.get_pixel(x,y)
					var next := other.get_pixel(x,y)
					# Ignore RGB in fully transparent import padding.
					assert((pixel.a==0.0 and next.a==0.0) or pixel==next)
	print("Mei uses the dedicated portrait and four-direction walk throughout all four native locations.")
	quit()
