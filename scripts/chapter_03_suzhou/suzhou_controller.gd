extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
const Lessons := preload("res://scripts/ui/lesson_cards.gd")
const SAVE := "visited_suzhou"
const WUMEN := "wumen_bridge"
const AFTERGLOW := "wumen_afterglow"
var data: Dictionary = DialogueData.document("chapter_03_suzhou/suzhou")
var quiz := preload("res://scripts/chapter_03_suzhou/suzhou_recall.gd").new()
var game
var view: Node2D

func visited(key: String) -> bool:
	return game.book.file.get_value(SAVE,key,false)

func ready() -> bool:
	return visited("complete") or (visited("suzhou_market") and visited("suzhou_pond"))

func enter(route) -> void:
	game = route.game
	quiz.game = game
	var day = game.art.day
	day.departed = route.stage=="south_end" or (visited("complete") and route.stage!="bridge")
	day.suzhou.served = visited("suzhou_market")
	if route.stage in [WUMEN,AFTERGLOW]:
		# Same room and camera before and after the painted shot. Do not
		# leave Lin Tao's standing collision or orange prompt on the crest.
		game.art.locations.current.get_node("NPCs/LinTao").visible = route.stage==WUMEN

func objective() -> void:
	var stage: String = game.chapter.stage
	if stage=="together" and ready():
		game.current.x = game.chapter.data.target[0]
		game.current.y = game.chapter.data.target[1]
		game.current.objective = data.objectives.dock
		if visited("boat"):
			game.current.objective = data.objectives.bridge
		if visited("complete"):
			game.current.objective = data.objectives.complete
	elif stage in ["suzhou_market","suzhou_pond","suzhou_garden"] and ready():
		game.current.objective = data.objectives.return if not visited("complete") else data.objectives.free
	elif stage=="together" and visited("suzhou_market"):
		game.current.objective = data.objectives.garden
	elif stage=="together" and visited("suzhou_pond"):
		game.current.objective = data.objectives.market

func run(key: String, next: Callable) -> void:
	game.chapter.run(data[key],0,next)

func begin() -> void:
	if visited("complete"):
		game._panel(Rect2(135,213,370,117))
		game._label("PINGJIANG ROAD  •  MEMORIES",Rect2(149,224,342,21),13,game.MINT)
		game._button("Keep exploring",Rect2(149,256,154,28),game.chapter.hud,true)
		game._button("Replay escape",Rect2(326,256,164,28),_bridge)
		game._button("Stamp book",Rect2(149,291,154,27),passport)
		game._button("Ride again",Rect2(326,291,164,27),_board)
	elif visited("boat"):
		_moat_landing()
	else:
		run("dock",_board)

func _board() -> void:
	game._clear()
	game.art.hide()
	game.ui.z_index = 4
	game.current.source = "J-canal"
	view = preload("res://scenes/chapter_03_suzhou/canal_ride.tscn").instantiate()
	game.add_child(view)
	view.start(self)

func land() -> void:
	game.book.file.set_value(SAVE,"boat",true)
	game.book.save()
	if visited("complete"):
		finish()
	else:
		_moat_landing()

func _moat_landing() -> void:
	game._clear()
	await game.fade.cross(func():
		if is_instance_valid(view):
			view.queue_free()
			view = null
		game.art.show()
		game.ui.z_index = 0
		game.chapter.enter("panmen_quay")
	,.38)

func at_wumen_crest() -> void:
	# Retain the editable live bridge during recall; only the reveal itself
	# changes to the existing painted close-up and escape.
	game._clear()
	game.current.source = "J-stone-bridge"
	run("landing",quiz.bridge.bind(quiz.select(data.rounds),0,_bridge))

func _bridge() -> void:
	game._clear()
	await game.fade.cross(func():
		if is_instance_valid(view):
			view.queue_free()
		game.art.hide()
		game.ui.z_index = 4
		game.current.source = "J-stone-bridge"
		view = preload("res://scenes/chapter_03_suzhou/bridge_escape_cinematic.tscn").instantiate()
		game.add_child(view)
		view.start(self)
		# The first visible frame after the fade is the painted close-up,
		# not a flash of the old Pingjiang wide shot.
		view.shot = 4
	,.45)
	view.reveal()

func finish() -> void:
	game._clear()
	game.art.day.departed = true
	game.art.day.pose = ""
	game.art.show()
	game.ui.z_index = 0
	view.queue_free()
	view = null
	if visited("complete"):
		# A memory, including a repeated boat trip, always returns to its host.
		game.current.source = "J-"+game.chapter.stage
		game.chapter.hud()
		return
	# Save the reveal and its continuation together in enter(), not as a
	# completed bridge with a stale pre-escape checkpoint.
	game.book.file.set_value(SAVE,"complete",true)
	game.chapter.enter(AFTERGLOW)

func afterglow() -> void:
	if visited("stamp_checked"):
		game.chapter.hud()
	elif visited("message_read"):
		_react()
	elif visited("message_delivered"):
		_message()
	else:
		game._note("",data.afterglow.first,_message,"Continue",game.THOUGHT)

func _remember(key: String) -> void:
	game.book.file.set_value(SAVE,key,true)
	game.book.save()

func _message() -> void:
	var resume_open := visited("message_delivered")
	if not resume_open:
		_remember("message_delivered")
	game._tao_message(data.afterglow.message,_react,resume_open)

func _react() -> void:
	if not visited("message_read"):
		_remember("message_read")
	game._clear()
	game._panel(Rect2(128,238,384,98))
	game._label(data.afterglow.call if visited("called_tao") else data.afterglow.reaction,Rect2(141,244,358,47),13,game.THOUGHT)
	if not visited("called_tao"):
		game._button("Call Tao",Rect2(152,298,142,28),_call)
	game._button("Check the pocket",Rect2(320,298,166,28),_pocket,true)

func _call() -> void:
	_remember("called_tao")
	_react()

func _pocket() -> void:
	game._note("",data.afterglow.check,passport.bind(true),"Open cover",game.THOUGHT)

func _down_to_quay() -> void:
	_remember("stamp_checked")
	game._note("",data.afterglow.resolve,game.chapter.hud,"Continue",game.THOUGHT)

func passport(reveal_cover := false) -> void:
	game._clear()
	var book := preload("res://scripts/ui/passport.gd").new()
	game.ui.add_child(book)
	book.position = Vector2(76,49)
	book.opened()
	book.identity(game.art.traveller,game.book.player_name)
	book.suzhou()
	if game.chapter.stage==AFTERGLOW:
		book.position.y = 36
		if reveal_cover:
			await book.unfold()
		game._panel(Rect2(133,247,374,25))
		game._label(data.afterglow.verified,Rect2(141,248,358,23),14,game.THOUGHT)
		game._button("Route map",Rect2(149,275,150,30),_map)
		game._button("Find help",Rect2(341,275,150,30),_down_to_quay,true)
		return
	# Original completed saves can still continue from the Pingjiang memory.
	game._button("Explore Suzhou",Rect2(100,275,130,30),game.chapter.hud,true)
	game._button("Route map",Rect2(255,275,130,30),_map)
	game._button("Find a moped",Rect2(410,275,130,30),_seek_moped)

func _seek_moped() -> void:
	game.chapter._transition("suzhou_moped_shop")

func _map() -> void:
	game._clear()
	game._panel(Rect2(81,43,478,274))
	game._label("STAMP BOOK  •  ROUTE MAP",Rect2(95,58,450,26),15,game.GOLD)
	var route := Control.new()
	game.ui.add_child(route)
	route.draw.connect(func():
		route.draw_line(Vector2(161,139),Vector2(312,139),game.MINT,3)
		route.draw_dashed_line(Vector2(312,139),Vector2(477,139),game.GOLD,2,6)
		for x in [161,312]:
			route.draw_circle(Vector2(x,139),7,game.MINT)
		route.draw_circle(Vector2(477,139),7,game.GOLD,false,2)
	)
	for i in 3:
		var place: String = ["上海","苏州","北京"][i]
		var x: int = [161,312,477][i]
		var label: Dictionary = game.book.understood([place])
		game._ruby(place,Rect2(x-65,89,130,45),17,11,label.reading)
		game._label(["Shanghai","Suzhou","Beijing"][i],Rect2(x-65,151,130,22),14)
		game._label(["ARRIVAL","HERE","TAO’S NOTE: FORBIDDEN CITY"][i],Rect2(x-80,174,160,20),10,game.GOLD if i==2 else game.MINT)
	# These are pages in the keepsake, not travel buttons or learned words.
	game._label("PAGES AFTER SUZHOU",Rect2(97,201,446,16),10,game.MINT)
	var stops: Array=data.stamp_route
	for i in range(0,stops.size(),3):
		var line: String="  →  ".join(stops.slice(i,i+3))
		game._label(line,Rect2(94,220+int(i/3.0)*19,452,19),13)
	game._button("Stamp book",Rect2(245,266,150,30),passport,true)
