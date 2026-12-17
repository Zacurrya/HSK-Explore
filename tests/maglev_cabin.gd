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

func _window_motion() -> void:
	var shot := game.ui.get_node("ChuanshaWindow") as Control
	var exterior := shot.get_node("Exterior") as Sprite2D
	var guideway := shot.get_node("Guideway") as Sprite2D
	var frame := shot.get_node("WindowFrame") as Sprite2D
	var far_x := exterior.position.x
	var near_x := guideway.position.x
	var fixed := frame.position
	await create_timer(.25).timeout
	assert(guideway.position.x-near_x < exterior.position.x-far_x)
	assert(exterior.position.x<far_x and frame.position==fixed)
	if OS.has_environment("SNAP"):
		await _snap("00-chuansha")
		await create_timer(.48).timeout
		await _snap("00b-chuansha-pan")

func _wait_until(check: Callable, error: String) -> void:
	for i in range(140):
		if check.call():
			return
		await create_timer(.05).timeout
	assert(false,error)

func _walk_by(action: String, duration: float) -> void:
	Input.action_press(action)
	await create_timer(duration).timeout
	Input.action_release(action)

func _platform(order: int) -> void:
	var room := "maglev_longyang_platform"
	await _wait_until(func():return game.art.room==room and not game.fade.busy,"The train never reached Longyang.")
	var stage: Node2D = game.art.locations.current
	var dock: Marker2D = stage.get_node("Objectives/CarTwoSill")
	assert(game.current.source=="S09-metro" and game.art.reader.state=="")
	assert(game.book.file.get_value("book","maglev_arrival_stage","")=="platform")
	assert(stage.has_node("Environment/Paving") and stage.has_node("Environment/TactileStrip") and not stage.has_node("Environment/Reader"))
	assert(not game.walking and not stage.traveller_visible and not stage.docked)
	var first: Vector2 = stage.sill()
	assert(first.x > dock.position.x+260)
	if order==0:
		await _snap("08-longyang-approach")
		await create_timer(.65).timeout
		assert(stage.sill().x<first.x and not stage.docked)
		assert(is_equal_approx(stage.sill().y,first.y))
		await _snap("08b-longyang-roll-in")
	else:
		await _tap("Skip arrival")
	await _wait_until(func():return game.walking and not game.fade.busy,"Arrival did not restore movement.")
	assert(stage.docked and stage.traveller_visible and not stage.leaf.visible)
	assert(stage.sill().distance_to(dock.position)<1.0,"Car two did not align with the authored threshold.")
	assert(game.art.feet == stage.get_node("SpawnPoints/PlatformLanding").position)
	if order==0:
		await _snap("09-longyang-alighted")
		await _walk_by("ui_up",.65)
		assert(game.art.feet.y>=229.0 and game.art.feet.y<246.0,"Keyboard did not reach the safe edge: "+str(game.art.feet))
		await _walk_by("ui_down",.25)
		var aim := stage.get_node("Exits/ToTransfer") as Marker2D
		var touch := InputEventScreenTouch.new()
		touch.pressed = true
		touch.position = aim.position + game.position
		game.player_motion.handle_input(touch)
		await _wait_until(func():return game._near(),"Touch could not route through the platform to the stairs.")
		await _snap("10-longyang-transfer-stairs")
	else:
		game.destination = stage.get_node("Exits/ToTransfer").position
		await _wait_until(func():return game._near(),"Tap route did not reach the exit stairs.")
	game._interact()
	await _wait_until(func():return game.art.room=="S09-line2-approach" and not game.fade.busy,"Missing transfer landing.")
	assert(game.walking and game.art.reader.state=="")
	assert(game.book.file.get_value("book","maglev_arrival_stage","")=="transfer")
func _board(order: int) -> void:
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
	var door: Sprite2D = coach.get_node("Connector")
	assert(door.texture.get_size()==Vector2(144,104))
	assert(coach.get_node("Environment/PortRack").position.x+coach.get_node("Environment/PortRack").texture.get_width()==door.position.x)
	assert(coach.get_node("Environment/StarboardRack").position.x==door.position.x+door.texture.get_width())
	assert(coach.get_node("Objectives/ServeRow").position.x==door.position.x+door.texture.get_width()/2.0)
	assert(coach.has_node("Environment/PortSideWall") and coach.has_node("Environment/StarboardSideWall"))
	assert(coach.find_children("*Window*","Node",true,false).is_empty())
	if order==0:
		await _window_motion()
		await _wait_until(func():return _button("Continue")!=null,"Window shot did not advance automatically.")
	else:
		await _tap("Skip view")
	assert(game.ui.get_node_or_null("ChuanshaWindow")==null)

func _round(order: int) -> void:
	await _board(order)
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
		if _button(responses[0].intent):
			break
		if _button("Pronunciation") and game.ui.find_children("*","Label",true,false).any(func(l):return l.text==game.book.route.service.bread_hint):
			if full:
				await _snap("04b-bread-hint")
		await _tap(game.lessons.target if game.lessons.target else "Continue")
	assert(coach.phase=="choose" and game.book.records.has("要") and game.book.records.has("不要"))
	if full:
		await _snap("04c-intent")
	await _tap(selection.intent)
	var bounds: Array[Rect2] = []
	var labels: Array = game.ui.find_children("*","Label",true,false)
	for response in responses:
		var button := _button(response.line)
		assert(button and _button(response.meaning)==null)
		assert(not labels.any(func(l):return l.text==response.meaning),"Don’t give away English gloss before grading")
		var rect := button.get_global_rect()
		assert(rect.end.x<=640 and not bounds.any(func(rect2):return rect2.intersects(rect)))
		bounds.append(rect)
	for i in range(1,4):
		assert(_button("HearOption%d"%i))
	assert(_button("HearQuestion"))
	await _tap("HearQuestion")
	await _tap("HearOption1")
	var voices: Array = game.ui.get_children().filter(func(child):return child is AudioStreamPlayer and child.playing)
	assert(voices.size()==1,"The answer and question must not talk over each other.")
	if full:
		await _snap("05-choices")
	var before: Dictionary = game.book.records.duplicate(true)
	var stats_before := _service_counts()
	if order==0:
		await _tap(responses[1].line)
		assert(coach.phase=="helper" and _button("Try again"))
		assert(not seats.get_node("Water").visible and not seats.get_node("Bread").visible)
		assert(_service_counts()==stats_before+Vector2i(0,1))
		await _snap("05b-correction")
		await _tap("Try again")
	elif order==2:
		await _tap("Hint")
		assert(coach.phase=="helper" and _button("Try again"))
		await _snap("05c-hint")
		await _tap("Try again")
	await _tap(selection.line)
	var expected := [Vector2i(0,1),Vector2i(1,0),Vector2i.ZERO]
	assert(_service_counts()==stats_before+expected[order])
	assert(is_instance_valid(game.feedback))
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
	await _platform(order)
	assert(game.current.source=="S09-metro" and game.art.room=="S09-line2-approach")
	assert(game.walking and game.book.checkpoint()==game.stop)
	print("S08 ",selection.item,": recall, intent, voiced Mandarin-only quiz, single score or hint, handoff and Longyang passed at ",viewport_size)

func _service_counts() -> Vector2i:
	var save: ConfigFile = game.book.file
	return Vector2i(save.get_value("chapter_1","correct",0),save.get_value("chapter_1","incorrect",0))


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
	await process_frame
	for state in ["platform","transfer",""]:
		var prior := Book.new()
		if state.is_empty():
			prior.file.erase_section_key("book","maglev_arrival_stage")
		else:
			prior.file.set_value("book","maglev_arrival_stage",state)
		prior.save()
		game = load(JOURNEY).instantiate()
		game.resume = true
		root.add_child(game)
		await process_frame
		var expect: String = {"platform":"maglev_longyang_platform", "transfer":"S09-line2-approach","":"S09-metro"}[state]
		assert(game.walking and game.art.room==expect and game.book.player_name=="Bao")
		assert(game.art.reader.state==("machine" if state.is_empty() else ""))
		assert(game.book.checkpoint()==game.stop and game.art.picked)
		game.queue_free()
		await process_frame
	await create_timer(1.6).timeout
	print("Longyang platform, transfer and legacy ticket-hall saves each resumed in place.")
	quit()
