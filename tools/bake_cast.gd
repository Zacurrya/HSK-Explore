extends SceneTree
## Offline NPC atlas. Preserve legacy facing/occupation slots for older scene recipes.
const Uniform := preload("res://scripts/characters/workwear.gd")
const Actor := preload("res://scripts/characters/world_people.gd")
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		push_error("Pass an existing, empty output directory after --")
		quit(2)
		return
	var atlas := Image.create(256,32*96,false,Image.FORMAT_RGBA8)
	for i in Actor.CAST.size():
		var look: Array = Actor.CAST[i]
		var picture: Texture2D
		if i>=4 and i<20:
			picture = Uniform.sheet(Uniform.ROLES[i-4],look)
		else:
			picture = Actor.sheet(look)
		atlas.blit_rect(picture.get_image(),Rect2i(0,0,256,96),Vector2i(0,i*96))
	var legacy := atlas.get_region(Rect2i(0,0,256,384))
	for i in 3:
		legacy.blit_rect(atlas,Rect2i(0,[17,16,14][i]*96,64,96),Vector2i(i*64,288))
	legacy.resize(512,768,Image.INTERPOLATE_NEAREST)
	var pudong := String(args[0]).path_join("pudong_people.png")
	var residents := String(args[0]).path_join("residents.png")
	if FileAccess.file_exists(pudong) or FileAccess.file_exists(residents):
		quit(2)
		return
	var status := legacy.save_png(pudong)
	if status==OK:
		status = atlas.save_png(residents)
	quit(status)
