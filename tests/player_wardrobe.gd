extends SceneTree
## Run against a disposable save: PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d).
const Player := preload("res://scripts/characters/player_wardrobe.gd")
const Legacy := preload("res://scripts/characters/traveller.gd")
const Stick := preload("res://scenes/ui/touch_joystick.tscn")
const Book := preload("res://scripts/journey/word_book.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	var default := [1, 0, 0, 0, 0, 0, 0]
	var saved_look := [4, 3, 7, 5, 4, 2, 3]
	var original := Player.sheet(3, default).get_image()
	var fallback := Player.sheet(3, [1,0,0,0]).get_image()
	assert(original.get_data() == fallback.get_data())
	var variants := {}
	for i in 4:
		var sprite := Player.sheet(i, saved_look)
		assert(sprite.get_size() == Vector2(256,384))
		assert(sprite != Legacy.sheet(i, saved_look))
		var idle: Texture2D = Legacy.idle(sprite, 3.4)
		assert(idle.get_size() == Vector2(256,96) and idle != sprite)
		var mounted: Texture2D = sprite.get_meta("mounted")
		assert(mounted.get_size() == Vector2(256,96))
		assert(mounted.get_image().get_data() != sprite.get_image().get_region(Rect2i(0,0,256,96)).get_data())
		for face in 4:
			var ids := {}
			for phase in 4:
				var frame := sprite.get_image().get_region(Rect2i(face*64, phase*96,64,96))
				var b := frame.get_used_rect()
				assert(b.position.x > 0 and b.end.x < 64 and b.end.y >= 90)
				ids[hash(frame.get_data())] = true
			assert(ids.size() == 4, str([i, face, ids]))
		variants[hash(sprite.get_image().get_data())] = true
	assert(variants.size() == 4)
	var option_counts := [5,5,9,6,5,3,4]
	for option in option_counts.size():
		var option_images := {}
		for v in option_counts[option]:
			var settings := default.duplicate()
			settings[option] = v
			var tint := Player.sheet(3, settings).get_image()
			option_images[hash(tint.get_data())] = true
			if option == 3:
				# Changing hair colour leaves eyes, brows, skin, and wardrobe alone.
				var mask := Player.HAIR[0].get_image()
				for phase in 4:
					for y in 96:
						for x in 256:
							if y >= Player.HEAD or mask.get_pixel(x,phase*Player.HEAD+y).a == 0:
								assert(tint.get_pixel(x,phase*96+y) == original.get_pixel(x,phase*96+y))
		assert(option_images.size() == option_counts[option], str([option, option_images.size()]))
	assert(Player.sheet(3,default).get_image().get_data() == original.get_data())
	assert(Player.sheet(3,[-1,99,99,-1,99,-1,99]).get_size() == Vector2(256,384))

	var journey := load("res://scenes/shared/journey.tscn") as PackedScene
	var game = journey.instantiate()
	root.add_child(game)
	game._select()
	assert(game.passport.photo.texture.atlas == Player.sheet(game.book.avatar,game.draft))
	game._edit(3)
	game.draft = saved_look.duplicate()
	game._refresh_preview()
	assert(game.passport.photo.texture.atlas == Player.sheet(3,saved_look))
	game.book.look = saved_look.duplicate()
	game.book.player_name = "Ari"
	game._choose(3)
	assert(game.art.traveller == Player.sheet(3,saved_look))
	assert(game.art.room == "S02")
	var start: Vector2 = game.art.feet
	Input.action_press("ui_right")
	for n in 13:
		game._process(1.0/60.0)
	Input.action_release("ui_right")
	assert(game.art.feet.x > start.x and game.art.face == 3)
	var stick = Stick.instantiate()
	game.add_child(stick)
	game.player_motion.touch_stick = stick
	var east: Vector2 = game.art.feet
	# The same joystick node used by phone input, with a finger dragged left.
	stick._update_stick(Vector2(10,44))
	for n in 8:
		game._process(1.0/60.0)
	stick.direction = Vector2.ZERO
	assert(game.art.feet.x < east.x and game.art.face == 1)
	var restored = journey.instantiate()
	restored.resume = true
	game.queue_free()
	await process_frame
	root.add_child(restored)
	assert(restored.book.avatar == 3 and restored.book.look == saved_look)
	assert(restored.book.player_name == "Ari")
	assert(restored.art.traveller == Player.sheet(3,saved_look))
	restored.queue_free()
	await process_frame
	print("Four avatars, full wardrobe, four-direction strides, blink, mounted art, keyboard, joystick and saved look passed")
	quit()
