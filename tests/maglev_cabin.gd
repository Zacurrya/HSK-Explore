extends SceneTree
## Run with a throwaway XDG_DATA_HOME and PUDONG_TEST=1; SNAP=/path/ for GL captures.
const Book = preload("res://scripts/journey/word_book.gd")
const JOURNEY := "res://scenes/shared/journey.tscn"
var game
var phone := OS.get_environment("PHONE_VIEW")=="1"
var viewport_size := Vector2i(844,390) if phone else Vector2i(640,360)

func _initialize() -> void:
	call_deferred("_run")

func _button(text: String) -> Button:
	for b in game.ui.find_children("*","Button",true,false):
		if b.is_visible_in_tree() and not b.disabled and (b.text==text or b.name==text):
			return b
	return null

func _tap(text: String) -> void:
	var button := _button(text)
	assert(button!=null, "Missing button: "+text)
	var bounds := button.get_global_rect()
	assert(Rect2(0,0,640,360).encloses(bounds),"%s: %s"%[text,bounds])
	var click := InputEventMouseButton.new()
	click.position = bounds.get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click,true)
	click.pressed = false
	root.push_input(click,true)
	await process_frame

func _snap(id: String) -> void:
	if not OS.has_environment("SNAP"):
		return
	for frame in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	assert(image.get_size()==viewport_size,str(image.get_size()))
	assert(image.save_png(OS.get_environment("SNAP")+id+".png")==OK)

func _board() -> void:
	var art = game.art
	art._process(0)
	game.stop = game.book.route.stops.find_custom(func(item): return item.source=="S08")
	game._enter()
	game.maglev_phase = game.MaglevPhase.DOORS
	game.card = 2
	art.room = "maglev_platform"
	game._hud()
	art.feet = Vector2(425,231)
	game._maglev_interact()
	assert(art.ride==0 and game._near_carriage()==2)
	art.ride = 5.95
	game._process(.1)
	art._process(0)
	await process_frame
	assert(art.room=="maglev_cabin" and game.maglev_phase==game.MaglevPhase.CABIN)
	var coach = art.locations.current
	assert(coach.get_node("Environment/Carpet").get_used_cells().size()==240)
	assert(coach.get_node("NPCs").get_child_count()==19)
	assert(coach.get_node("SpawnPoints/PlayerSeat").position==art.feet)
	assert(coach.cast[coach.get_node("NPCs/Player")]==art.traveller)
	assert(not coach.get_node("NPCs/Service").visible)
	assert(coach.get_node("NPCs/Girl/Point").visible)
	for row in [1,2,3]:
		var left: Sprite2D = coach.get_node("Environment/LeftWindow%d/Pudong"%row)
		var right: Sprite2D = coach.get_node("Environment/RightWindow%d/Pudong"%row)
		assert(left.material.get_shader_parameter("motion") == -right.material.get_shader_parameter("motion"))

func _round(order: int) -> void:
	await _board()
	var coach = game.art.locations.current
	var cart: Node2D = coach.get_node("NPCs/Service")
	var seats: Node2D = coach.get_node("NPCs/Player")
	var responses: Array = game.book.route.service.responses
	var selection: Dictionary = responses[order]
	var full: bool = order==0
	if full:
		await _snap("01-child")
	await _tap("Continue")
	assert(coach.phase=="fast" and coach.get_node("NPCs/Girl/Speech").visible)
	assert(_button("Pronunciation"))
	if full:
		await _snap("02-fast")
	await _tap("Continue")
	if full:
		await _snap("02b-rule")
	await _tap("Continue")
	await _tap("Try it")
	var entry := root.gui_get_focus_owner() as LineEdit
	assert(entry and game.answer=="快")
	entry.text_submitted.emit("kuai")
	assert(game.book.records["快"].hits>=1 and coach.phase=="approach")
	assert(cart.visible and cart.position.y<0)
	var counter: Marker2D = coach.get_node("Objectives/ServeRow")
	var initial := cart.position
	if full:
		await create_timer(.76).timeout
		assert(cart.position.x==initial.x and cart.position.y>initial.y)
		await create_timer(.6).timeout
		assert(cart.position==counter.position)
	else:
		# Continue immediately; an edited fixture must still drive blocking.
		counter.position.y += 3
	await _tap("Continue")
	assert(coach.phase=="offer" and cart.position == counter.position)
	assert(_button("Pronunciation"))
	if full:
		await _snap("03-offer")
	await _tap("Ask for help")
	assert(coach.phase=="helper" and coach.get_node("NPCs/Mother/Speech").visible)
	if full:
		await _snap("04-seatmate")
	for i in 24:
		if _button(responses[0].meaning):
			break
		if _button("Pronunciation") and game.ui.find_children("*","Label",true,false).any(func(l):return l.text==game.book.route.service.bread_hint):
			if full:
				await _snap("04b-bread-hint")
		await _tap(game.lessons.target if game.lessons.target else "Continue")
	assert(coach.phase=="choose" and game.book.records.has("要") and game.book.records.has("不要"))
	var prior := Rect2()
	for response in responses:
		var button := _button(response.meaning)
		assert(button)
		var bounds := button.get_global_rect()
		assert(bounds.position.x>=prior.end.x and bounds.end.x<=640)
		prior = bounds
	if full:
		await _snap("05-choices")
	var before: Dictionary = game.book.records.duplicate(true)
	await _tap(selection.meaning)
	assert(coach.phase==selection.item and _button("Pronunciation"))
	assert(seats.get_node("Water").visible==(order==0))
	assert(seats.get_node("Bread").visible==(order==1))
	assert(before==game.book.records and not before.has("面包") and not before.has("包"))
	await _snap("06-"+selection.item)
	await _tap("Continue")
	assert(coach.phase=="leave")
	assert(coach.get_node("NPCs/Girl/Roll").visible == (order != 2))
	assert(coach.get_node("NPCs/Girl/Point").visible == (order == 2))
	await _snap("07-"+selection.item)
	if full:
		await create_timer(.57).timeout
		assert(cart.position.y>counter.position.y and cart.position.x==counter.position.x)
	await _tap("Longyang Road")
	assert(game.current.source=="S09-metro" and game.art.room=="S09-line2-approach")
	assert(game.walking and game.book.checkpoint()==game.stop)
	print("S08 ",selection.item,": fast recall, helper, voiced choice, seated handoff and Longyang transfer passed at ",viewport_size)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	root.content_scale_size = Vector2i(640,360)
	root.size = viewport_size
	game = load(JOURNEY).instantiate()
	root.add_child(game)
	game._choose(1)
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size = viewport_size
	for word in ["您","我","你","是","水","吗","谢谢","二","票"]:
		game.book.learn(word)
	await _round(0)
	game.queue_free()
	await process_frame
	# Pre-accessories save from an earlier build. Resume with a custom face
	# and already learned 要/不要; this must not grant bread or skip the order.
	var previous := Book.new()
	previous.look = [2,1,5,0,2]
	previous.avatar = 3
	previous.player_name = "Bao"
	previous.remember("S08")
	game = load(JOURNEY).instantiate()
	game.resume = true
	root.add_child(game)
	await process_frame
	assert(game.current.source=="S08" and game.book.look==[2,1,5,0,2,0,0,0,0])
	await _round(1)
	await _round(2)
	var restored := Book.new()
	assert(restored.avatar==3 and restored.player_name=="Bao")
	assert(not restored.records.has("面包") and not restored.records.has("包"))
	assert(restored.route.stops[restored.checkpoint()].source=="S09-metro")
	game.queue_free()
	await create_timer(1.6).timeout
	quit()
