extends SceneTree
## Takes the original west entrance through the ride, order room and return.
var g

func _initialize() -> void:
	call_deferred("_run")

func _press(caption: String) -> void:
	for button in g.ui.find_children("*","Button",true,false):
		if button.text==caption:
			button.pressed.emit()
			return
	assert(false,caption)

func _stage(name: String) -> void:
	for unused in range(50):
		await create_timer(.035).timeout
		if not g.fade.busy and g.chapter.stage==name:
			return
	assert(false,"Route did not reach "+name)

func _ride(point: Vector2) -> void:
	var a = g.art
	a.day.walks.path=a.locations.authored_walk_path(a.feet,point)
	assert(not a.day.walks.path.is_empty())
	for frame in 1600:
		g._process(1.0/60.0)
		for wall: Rect2 in a.locations.authored_collisions():
			assert(not wall.has_point(a.feet))
		if a.feet.distance_to(point)<8:
			a.day.walks.path.clear()
			g.destination=Vector2.ZERO
			return
	assert(false,"Could not reach "+str(point)+" from "+str(a.feet))

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	g=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(g)
	g._choose(1)
	g.set_process(false)
	g.stop=g.book.route.stops.size()
	g.chapter.active=true
	g.chapter.game=g
	# Leave the existing curriculum intact: keep the fixture out of the Tao
	# introduction, then interact at exactly the unchanged west entrance.
	g.book.file.set_value("visited_suzhou","tao_walk_review",true)
	g.chapter.enter("together")
	g.art.feet=Vector2(288,176)
	assert(g.chapter.near_exit()=="suzhou_market")
	g._interact()
	_press("Ride with Tao")
	await _stage("suzhou_noodle_alley")
	var a=g.art
	var alley=g.chapter.noodle_alley
	assert(a.room=="day_suzhou_noodle_alley" and a.locations.uses_native_click_navigation())
	assert(a.mounted_bike>=0 and alley.corners.size()==3 and g.walking)
	assert(a.feet==Vector2(114,518) and a.day.follow==Vector2(165,513))
	# Use the same Input action consumed by keyboard, controller and touch.
	Input.action_press("ui_right")
	for unused in range(46):
		g._process(1.0/60.0)
	Input.action_release("ui_right")
	assert(a.feet.x>190)
	_ride(Vector2(327,513))
	assert(alley.shown==0 and g.ui.has_node("BicycleCue"))
	var waiting: Vector2=a.feet
	for i in range(160):
		g._process(1.0/60.0)
	assert(a.feet==waiting and a.day.follow.distance_to(a.feet)<130)
	_ride(Vector2(386,513))
	_ride(Vector2(386,349))
	assert(alley.shown==1 and g.ui.has_node("BicycleCue"))
	_ride(Vector2(386,280))
	_ride(Vector2(748,280))
	assert(alley.shown==2 and g.ui.has_node("BicycleCue"))
	_ride(Vector2(835,280))
	_ride(Vector2(835,423))
	_ride(Vector2(887,428))
	assert(alley.ready(g) and a.mounted_bike<0 and not g.ui.has_node("BicycleCue"))
	g._interact()
	_press("Go inside")
	await _stage("suzhou_market")
	assert(a.room=="day_suzhou_market" and a.mounted_bike<0 and g.walking)
	assert(g.book.file.get_value("visited_suzhou","noodle_alley_ride",false))
	assert(preload("res://scripts/journey/word_book.gd").new().file.get_value("visited_suzhou","noodle_alley_ride",false))
	assert(not g.chapter.suzhou.visited("suzhou_market")) # Visiting is not completing the order.
	a.feet=Vector2(320,420)
	g._interact()
	await _stage("together")
	assert(a.feet==Vector2(288,216))
	a.feet=Vector2(288,176)
	g._interact()
	_press("Go to the shop")
	await _stage("suzhou_market")
	a.feet=Vector2(606,284)
	g._interact()
	await _stage("suzhou_garden")
	g.queue_free()
	await create_timer(1.3).timeout
	print("Suzhou alley: original entry, three cues, keyboard and tap ride, optional wait, family shop, shortcut and garden passed")
	quit()
