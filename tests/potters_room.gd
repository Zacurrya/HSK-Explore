extends "res://tests/jingdezhen_journey.gd"
## Test the side door from a chapter 6 save and the permanent night/morning checkpoint.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/potters_room.gd
const BOOK := preload("res://scripts/journey/word_book.gd")

func snap(name:String) -> void:
	var dir := OS.get_environment("OUT")
	if dir.is_empty():return
	game.art.locations.sync_camera(game.art)
	game.art.queue_redraw()
	for i in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dir.path_join(name+".png"))==OK)

func resume(id:String) -> void:
	game.book=BOOK.new()
	assert(game.book.file.get_value("book","electric_moped",false))
	assert(game.book.file.get_value("visited_suzhou","complete",false))
	assert(game.book.file.get_value("book","jiangnan","")==id)
	game.chapter.start(game)
	assert(game.chapter.stage==id and not game.art.riding_moped)

func door(id:String) -> void:
	var at:Vector2 = game.art.locations.current.get_node("Exits/"+game.chapter.stage+"_"+id).position
	assert(_go(at,31))
	assert(game.chapter.near_exit()==id)
	game._interact()
	await create_timer(.83).timeout
	assert(game.chapter.stage==id)

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var mobile := OS.get_environment("PHONE_VIEW")=="1"
	control = "stick" if mobile else "tap"
	root.size = Vector2i(844,390) if mobile else Vector2i(640,360)
	if mobile:root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	game._choose(0)
	game.stop = game.book.route.stops.size()
	game.book.file.set_value("book","electric_moped",true)
	game.book.file.set_value("visited_suzhou","complete",true)
	game.book.file.set_value("book","jiangnan","ceramics_district")
	game.book.save()
	stick = preload("res://scenes/ui/touch_joystick.tscn").instantiate()
	game.add_child(stick)
	game.player_motion.touch_stick=stick
	resume("ceramics_district")
	await door("potters_room")
	await snap("10_guest_room")
	resume("potters_room")
	await door("ceramics_district")
	assert(game.art.feet==Vector2(336,145))
	await snap("11_return")
	await door("potters_room")
	assert(_go(Vector2(game.current.x,game.current.y)))
	game._interact()
	assert(_button("Continue"))
	assert(_button("Continue"))
	await create_timer(1.8).timeout
	resume("potters_morning")
	assert(game.art.locations.current.get_node("Environment/Morning").visible)
	await snap("12_sunrise")
	assert(_go(Vector2(game.current.x,game.current.y)))
	game._interact()
	assert(_button("Continue"))
	await create_timer(.83).timeout
	assert(game.chapter.stage=="ceramics_district" and game.art.feet==Vector2(336,145) and game.art.day.exits.is_empty())
	await snap("13_sketch")
	await _transfer(1,false)
	resume("porcelain_workshop")
	assert(game.book.file.get_value("book","potters_rested",false))
	assert(game.book.attempts==0)
	print("Potter’s room: opted out, rested, saved night and morning, continued to workshop; errors: ",errors)
	game._clear()
	for audio in game.find_children("*","AudioStreamPlayer",true,false):audio.stop()
	game.queue_free()
	for i in 16:await process_frame
	# Let the 1.8 s porcelain sound finish on the shared audio bus.
	await create_timer(2.2).timeout
	quit(errors)
