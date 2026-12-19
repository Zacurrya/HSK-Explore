extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Feet, exits and fixtures share world coordinates. Taps use the same bounds as walking.
const CELL := 8
const STREET := "day_pingjiang"
const SHOP := "day_suzhou_market"
var rooms: Dictionary = DialogueData.document("chapter_03_suzhou/suzhou_walks")
var layout: Dictionary
var bounds: Rect2
var blocks: Array[Rect2] = []
var regions: Array[Rect2] = []
var room_key := ""
var grid := AStarGrid2D.new()
var path := PackedVector2Array()
var trail: Array[Vector2] = []
var last := {}
var street := false

func enter(room: String, feet: Vector2, day, host = null) -> void:
	room_key = room
	layout = rooms.get(room,{})
	path.clear()
	trail.clear()
	blocks.clear()
	regions.clear()
	street = false
	if layout.is_empty():
		return
	street = room==STREET
	var b: Array = layout.bounds
	bounds = Rect2(b[0],b[1],b[2],b[3])
	if layout.get("native_regions",false) and is_instance_valid(host):
		regions.assign(host.region_rects("Walkable"))
		blocks.assign(host.collision_rects())
	if street:
		for y in layout.blocks:
			for x in [0,320,960,1344]:
				blocks.append(Rect2(x-10,y-3,212,169))
		for x in layout.stalls:
			blocks.append(Rect2(x-12,425,152,54))
		for x in layout.willows:
			blocks.append(Rect2(x+32,160,46,34))
		for x in layout.flowers:
			blocks.append(Rect2(x-2,426,100,35))
	else:
		for table in layout.tables:
			blocks.append(Rect2(table[0]-7,table[1]+14,142,80))
	for person in layout.locals:
		blocks.append(Rect2(person.x-19,person.y-10,38,21))
	grid.region = Rect2i(0,0,int(layout.size[0]/CELL),int(layout.size[1]/CELL))
	grid.cell_size = Vector2(CELL,CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for id in grid.region.size.x:
		for row in grid.region.size.y:
			if not walkable(Vector2(id,row)*CELL):
				grid.set_point_solid(Vector2i(id,row))
	for offset in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN,Vector2.UP]:
		var start: Vector2 = feet + offset*40
		if walkable(start):
			day.follow = start
			break
	trail.append(feet)

func walkable(p: Vector2) -> bool:
	if not regions.is_empty():
		if not regions.any(func(region): return region.has_point(p)):
			return false
	elif not bounds.has_point(p):
		return false
	if street and p.y>=544 and p.x>598 and p.x<874:
		for crossing in layout.crossings:
			if absf(p.y-crossing)<=35:
				return true
		return false
	if street and p.y>240 and p.y<440:
		for bridge in layout.bridges:
			if absf(p.x-bridge)<=36:
				return true
		return false
	for block in blocks:
		if block.has_point(p):
			return false
	return true

func move(feet: Vector2, motion: Vector2) -> Vector2:
	var steps := maxi(1,ceili(motion.length()/4))
	for i in steps:
		var dx := feet+Vector2(motion.x/steps,0)
		if walkable(dx):
			feet = dx
		var dy := feet+Vector2(0,motion.y/steps)
		if walkable(dy):
			feet = dy
	return feet

func _nearest(p: Vector2) -> Vector2i:
	var best := Vector2i.ZERO
	var distance := INF
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id := Vector2i(x,y)
			var d := p.distance_squared_to(Vector2(id)*CELL)
			if d<distance and not grid.is_point_solid(id):
				distance = d
				best = id
	return best

func route(feet: Vector2, point: Vector2, exits: Array) -> Vector2:
	for gate in exits:
		if Rect2(gate.x-40,gate.y-110,80,122).has_point(point):
			point = Vector2(gate.x,gate.y)
	for person in layout.locals:
		if Rect2(person.x-17,person.y-55,34,61).has_point(point):
			point = Vector2(person.x,person.y+26)
	if room_key==SHOP and Rect2(266,47,108,123).has_point(point):
		point = Vector2(320,192)
	path = grid.get_point_path(_nearest(feet),_nearest(point))
	return waypoint(feet)

func route_around(feet: Vector2, goal: Vector2, people: Array[Rect2]) -> PackedVector2Array:
	# Respect the canal and storefront solver when adding temporary crowd feet.
	# Remove only cells this retry marked, never baked railings or water.
	var changed: Array[Vector2i] = []
	for person in people:
		var box := person.grow(3.0)
		var lower := Vector2i(floori(box.position.x/CELL),floori(box.position.y/CELL))
		var upper := Vector2i(ceili(box.end.x/CELL),ceili(box.end.y/CELL))
		for x in range(lower.x,upper.x+1):
			for y in range(lower.y,upper.y+1):
				var cell := Vector2i(x,y)
				if grid.region.has_point(cell) and not grid.is_point_solid(cell) and box.has_point(Vector2(cell)*CELL):
					grid.set_point_solid(cell,true)
					changed.append(cell)
	var detour := grid.get_point_path(_nearest(feet),_nearest(goal))
	for cell in changed:
		grid.set_point_solid(cell,false)
	return detour

func waypoint(feet: Vector2) -> Vector2:
	while not path.is_empty() and feet.distance_to(path[0])<2:
		path.remove_at(0)
	return path[0] if not path.is_empty() else Vector2.ZERO

func follow(a, delta: float) -> void:
	# Follow the walked route around tables and corners instead of cutting across water.
	var day = a.day
	if trail.back().distance_to(a.feet)>4:
		trail.append(a.feet)
	var before: Vector2 = day.follow
	var budget := 165*delta
	while trail.size()>1 and budget>0:
		var distance: float = day.follow.distance_to(trail[0])
		if trail.size()<9 and day.follow.distance_to(a.feet)<40:
			break
		day.follow = day.follow.move_toward(trail[0],budget)
		budget -= distance
		if day.follow==trail[0]:
			trail.pop_front()
	day.walking = day.follow!=before
	if day.walking:
		var v: Vector2 = day.follow-before
		day.direction = (1 if v.x<0 else 3) if absf(v.x)>absf(v.y) else (2 if v.y<0 else 0)

func nearby(feet: Vector2) -> Dictionary:
	var best := {}
	var radius := 43.0
	for person in layout.get("locals",[]):
		var d := feet.distance_to(Vector2(person.x,person.y))
		if d<radius:
			best = person
			radius = d
	return best

func visit(game, person: Dictionary) -> void:
	if String(person.dialogue_id) in [game.chapter.fruit.SELLER,game.chapter.fruit.GROWER]:
		game.chapter.fruit.talk(game,person.dialogue_id)
		return
	var book = game.book
	var checks := {}
	for task in person.checks:
		if not book.records.has(task[0]) or not book.words.has(task[0]):
			continue
		if task.size()>2:
			if task[2]=="written":
				if not book.records.has(task[3]):
					continue
			elif not task[4].all(func(w): return book.records.has(w)):
				continue
		checks[task[0]] = task
	var back: Callable = game.chapter.hud
	if checks.is_empty():
		game._note(person.name,person.intro,back)
		return
	var pool := checks.keys()
	if pool.size()>1:
		pool.erase(last.get(person.dialogue_id,""))
	var word: String = book.contextual_review(pool)
	if word.is_empty():
		word = pool.pick_random()
	var task: Array = checks[word]
	var finish := func():
		preload("res://scripts/journey/dialogue_catalog.gd").complete(game.book,person)
		back.call()
	var practice := func():
		last[person.dialogue_id] = word
		if task.size()==2:
			game._recall(word,task[1],finish)
		elif task[2]=="written":
			game.chapter.Lessons.written(game,["written",word,task[3],task[1]],finish)
		else:
			game._recall(word,task[1],finish,[task[2],task[3]])
	game._clear()
	game._panel(Rect2(107,209,426,128))
	game._label(person.name,Rect2(118,216,404,20),12,game.MINT)
	game._label(person.intro,Rect2(122,239,396,48),14)
	game._button("Keep walking",Rect2(126,296,124,29),back)
	game._button("Practice",Rect2(395,296,118,29),practice,true)
