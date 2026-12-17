extends SceneTree
## Exercises actual station movement, paid gates, independent connector choices
## and the unchanged city continuation in a disposable save profile.
var g

func _initialize() -> void:
	call_deferred("_run")

func walk(at: Vector2) -> void:
	g.destination = at
	for i in 560:
		g._process(1.0/60.0)
		g.art._process(1.0/60.0)
		if g.art.feet.distance_to(at)<7.0:
			g.destination = Vector2.ZERO
			return
	assert(false,str([g.art.room,g.art.feet,at]))

func move_room(key: String) -> void:
	for i in 150:
		await process_frame
		if g.art.room==key and not g.fade.busy and g.walking:
			return
	assert(false,str([key,g.art.room,g.walking]))

func choose(node: Node, title: String) -> void:
	for child in node.find_children("*","Button",true,false):
		if child.text==title:
			child.pressed.emit()
			return
	assert(false,title)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	Engine.time_scale = 3.0
	g=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(g)
	g._choose(1)
	g.set_process(false)
	var a = g.art
	for i in g.book.route.stops.size():
		if g.book.route.stops[i].source=="S08":
			g.stop=i
			g._enter()
			break
	a.picked = true
	g.maglev_phase = g.MaglevPhase.CABIN
	g._next_stop()
	assert(g.current.source=="S09-metro" and a.room=="S09-line2-approach")
	assert(a.reader.state=="" and a.traffic.people.size()==1)
	assert(a.locations.current.has_node("Exits/Line2Entrance"))
	Input.action_press("ui_right")
	for i in 25: g._process(1.0/60.0)
	Input.action_release("ui_right")
	assert(a.feet.x>120)
	walk(a.location_point("Exits/Line2Entrance",Vector2.ZERO))
	assert(g._near())
	g._interact()
	await move_room("S09-metro")
	assert(a.reader.state=="machine" and g.current.cards[0][1]=="地铁" and g.current.cards[1][2]=="票")
	walk(a.reader.target(a))
	assert(g._near() and a.reader.state=="machine")
	g._interact()
	assert(not g.walking)
	g.card=g.current.cards.size()-1
	g._next()
	g._hud()
	assert(a.reader.state=="ticket" and g.current.x==a.reader.target(a).x)
	var checkpoint=g.book.file.get_value("book","checkpoint","")
	assert(checkpoint=="S09-metro")
	for key: String in ["Escalator","Stairs"]:
		if key=="Stairs":
			g.transit_journey._line2_ticket_hall()
			g.card=g.current.cards.size()-1
			g._next()
			g._hud()
		walk(a.reader.target(a))
		assert(a.reader.resolve(a,a.feet+Vector2(100,0)).x<420)
		g._interact()
		assert(a.reader.state=="open")
		a._process(.45)
		walk(a.location_point("Exits/"+key,Vector2.ZERO))
		assert(g._near() and g.transit_journey._line2_connector()==key)
		g._interact()
		await move_room("S09-line2-platform")
		var spawn := "FromEscalator" if key=="Escalator" else "Line2Arrival"
		assert(a.feet==a.location_point("SpawnPoints/"+spawn,Vector2.ZERO))
		assert(a.reader.state=="" and a.locations.current.has_node("Environment/Architecture/ViewportFrame/Render/Set/LineTwoTrain"))
	walk(a.location_point("Objectives/Line2Board",Vector2.ZERO))
	assert(g._near())
	g._interact()
	choose(g.ui,"Get off at East Nanjing Road")
	await move_room("S09-nanjing-platform")
	assert(a.locations.current.has_node("Environment/Architecture/ViewportFrame/Render/Set/LineTwoTrain"))
	walk(a.location_point("Exits/ExitHall",Vector2.ZERO))
	g._interact()
	await move_room("S09-exit")
	assert(a.reader.state=="ticket")
	walk(a.reader.target(a))
	assert(a.reader.resolve(a,a.feet+Vector2(100,0)).x<420)
	g._interact()
	assert(a.reader.state=="open")
	a._process(.45)
	walk(a.location_point("Exits/ToStreet",Vector2.ZERO))
	g._interact()
	await move_room("S09-curb")
	assert(g.current.source=="S09-metro" and a.picked)
	g.queue_free()
	await create_timer(2.0).timeout
	print("Longyang Maglev transfer, keyboard movement, Line 2 ticket, two physical connector paths, westbound boarding, East Nanjing Exit 2 and onward curb OK.")
	quit()
