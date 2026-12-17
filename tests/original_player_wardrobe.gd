extends SceneTree
## Run with PUDONG_TEST=1 and an isolated user:// directory.
const Traveller := preload("res://scripts/characters/traveller.gd")
const Book := preload("res://scripts/journey/word_book.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	for preset in 3:
		assert(Traveller.player_sheet(preset,[]).get_image().get_data() == Traveller.sheet(preset,[]).get_image().get_data())
	var classic := [1,0,1,0,0,0,2]
	var extended := classic.duplicate()
	extended.append_array([0,0])
	var expected := Traveller.player_sheet(3,classic).get_image()
	assert(expected.get_data() == Traveller.player_sheet(3,extended).get_image().get_data())
	var shirts := {}
	for top in Traveller.SHIRTS.size():
		extended[4] = top
		var dressed := Traveller.player_sheet(3,extended).get_image()
		shirts[hash(dressed.get_data())] = true
		for phase in 4:
			for face in 4:
				var head := Rect2i(face*64,phase*96,64,49)
				assert(dressed.get_region(head).get_data() == expected.get_region(head).get_data())
				if top >= Traveller.LEGACY_SHIRTS:
					var torso := Rect2i(face*64,phase*96+52,64,28)
					assert(dressed.get_region(torso).get_data() != expected.get_region(torso).get_data())
	assert(shirts.size() == Traveller.SHIRTS.size())
	# Glasses work with blink and do not duplicate eyes on the rear view.
	for hair in [0,6,10,14]:
		extended[2] = hair
		var no_glasses := Traveller.player_sheet(3,extended).get_image()
		for frames in [1,2]:
			var look := extended.duplicate()
			look[7] = frames
			var sprite := Traveller.player_sheet(3,look)
			assert(sprite.get_size() == Vector2(256,384))
			var open := sprite.get_image()
			var blink := Traveller.idle(sprite,3.4).get_image()
			assert(blink.get_size() == Vector2i(256,96))
			for phase in 4:
				var rear := Rect2i(128,phase*96,64,49)
				var front := Rect2i(0,phase*96,64,49)
				assert(open.get_region(rear).get_data() == no_glasses.get_region(rear).get_data())
				assert(open.get_region(front).get_data() != no_glasses.get_region(front).get_data())
	# Bags have pixels in every cadence, not just a single idle-facing overlay.
	var head := Rect2i(0,0,256,49)
	var baseline := Traveller.player_sheet(3,extended).get_image()
	for bag in [1,2]:
		var look := extended.duplicate()
		look[8] = bag
		var sprite := Traveller.player_sheet(3,look).get_image()
		assert(sprite.get_region(head).get_data() == baseline.get_region(head).get_data())
		for phase in 4:
			for face in 4:
				var torso := Rect2i(face*64,phase*96+52,64,28)
				assert(sprite.get_region(torso).get_data() != baseline.get_region(torso).get_data())
	var earlier := ConfigFile.new()
	earlier.set_value("book","avatar",3)
	earlier.set_value("book","look",classic)
	assert(earlier.save(Book.SAVE) == OK)
	var migrated := Book.new()
	assert(migrated.avatar == 3 and migrated.look == [1,0,1,0,0,0,2,0,0])
	# Controller uses the saved paper layout and actual atlas in preview/gameplay.
	var journey := load("res://scenes/shared/journey.tscn") as PackedScene
	var game = journey.instantiate()
	root.add_child(game)
	game._select()
	game._edit(3)
	var worn := [3,1,14,2,8,0,1,2,2]
	game.draft = worn.duplicate()
	game.traveller_customisation._edit(3,true)
	var controls: Node = game.ui.get_node("WardrobePicker/Rows")
	assert(controls.get_node("Option0/Choice").text == "Rain shell")
	assert(controls.get_node("Option1/Choice").text == "Square")
	assert(controls.get_node("Option2/Choice").text == "Daypack")
	controls.get_node("Direction/Back").pressed.emit()
	assert(game.passport.photo.texture.region == Rect2(128,0,64,96))
	controls.get_node("Option1/Previous").pressed.emit()
	assert(game.draft[7] == 1)
	worn[7] = 1
	game.name_input.text = "Ari"
	game.book.look = game.draft.duplicate()
	game.book.player_name = "Ari"
	game._choose(3)
	var dressed: PackedByteArray = game.art.traveller.get_image().get_data()
	game.queue_free()
	await process_frame
	var returned = journey.instantiate()
	returned.resume = true
	root.add_child(returned)
	assert(returned.book.avatar == 3 and returned.book.look == worn)
	assert(returned.book.player_name == "Ari")
	assert(returned.art.traveller.get_image().get_data() == dressed)
	returned.queue_free()
	await process_frame
	print("Original wardrobe, four new shirts, eyes/blink, bags, direction preview and compatible saves passed")
	quit()
