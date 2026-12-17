extends RefCounted
const Lessons := preload("res://scripts/ui/lesson_cards.gd")
const SAVE := "visited_suzhou"
const WUMEN := "wumen_bridge"
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_03_suzhou/suzhou.json"))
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
		game._button("Journey passport",Rect2(149,291,154,27),passport)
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
	var first := not visited("complete")
	game.book.file.set_value(SAVE,"complete",true)
	game.book.save()
	game.current.source = "J-together"
	game.art.day.departed = true
	game.art.day.pose = ""
	game.art.show()
	game.ui.z_index = 0
	view.queue_free()
	view = null
	if first:
		game.chapter.enter("together",true)
		run("transfer",passport)
	else:
		game.chapter.hud()

func passport() -> void:
	game._clear()
	var book := preload("res://scripts/ui/passport.gd").new()
	game.ui.add_child(book)
	book.position = Vector2(76,49)
	book.opened()
	book.identity(game.art.traveller,game.book.player_name)
	book.suzhou()
	game._button("Explore Suzhou",Rect2(100,275,130,30),game.chapter.hud,true)
	game._button("Route map",Rect2(255,275,130,30),_map)
	game._button("Find a moped",Rect2(410,275,130,30),_seek_moped)

func _seek_moped() -> void:
	game.chapter._transition("suzhou_moped_shop")

func _map() -> void:
	game._clear()
	game._panel(Rect2(81,43,478,274))
	game._label("NATIONWIDE JOURNEY  •  ROUTE MAP",Rect2(95,58,450,26),15,game.GOLD)
	var route := Control.new()
	game.ui.add_child(route)
	route.draw.connect(func():
		route.draw_line(Vector2(161,139),Vector2(312,139),game.MINT,3)
		route.draw_dashed_line(Vector2(312,139),Vector2(477,139),game.GOLD,2,6)
		for x in [161,312,477]:
			route.draw_circle(Vector2(x,139),7,game.GOLD if x==477 else game.MINT)
	)
	for i in 3:
		var place: String = ["上海","苏州","香港"][i]
		var x: int = [161,312,477][i]
		var label: Dictionary = game.book.understood([place])
		game._ruby(place,Rect2(x-65,89,130,45),17,11,label.reading)
		game._label(["Shanghai","Suzhou","Hong Kong"][i],Rect2(x-65,151,130,22),14)
		game._label(["ARRIVAL","HERE","FINAL MEETING"][i],Rect2(x-65,177,130,19),11,game.MINT)
	game._label("Overland route: Hangzhou → Huangshan → Jingdezhen → Wuhan.",Rect2(125,208,390,46),13)
	game._button("Passport",Rect2(245,266,150,30),passport,true)
