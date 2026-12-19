extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## player motion: feature logic; Journey retains session and UI ownership.
var game
var touch_stick: Control
const TouchStick := preload("res://scenes/ui/touch_joystick.tscn")
const ExpressTrip := preload("res://scripts/chapter_03_suzhou/express_trip.gd")
const Art := preload("res://scripts/journey/world_renderer.gd")
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
var corridor_detour := PackedVector2Array()
var footing_retry := 0.0
const CLAIM_BOUNDS := Rect2(2582,84,596,606)
const MaglevPhase = preload("res://scripts/chapter_01_arrival/transit_journey.gd").MaglevPhase

func _init(host) -> void:
	game = host

func tick(delta: float) -> void:
	if OS.has_feature("mobile") or DisplayServer.is_touchscreen_available():
		if not is_instance_valid(touch_stick):
			touch_stick = TouchStick.instantiate()
			touch_stick.z_index = 20
			game.add_child(touch_stick)
		touch_stick.visible = game.walking and not game.fade.busy and not game.book_only
	var audible = false
	for passenger in game.art.traffic.people:
		if absf(passenger.feet.x-game.art.feet.x)<310 and absf(passenger.feet.y-game.art.feet.y)<110:
			audible = true
			break
	if not game.book_only and game.walking and audible:
		if not game.concourse_sound.playing:
			game.concourse_sound.play()
		game.concourse_sound.volume_db = move_toward(game.concourse_sound.volume_db,-17 if game.walking else -32,delta*52)
	elif game.concourse_sound.playing:
		game.concourse_sound.stop()
	if game.fade.busy:
		return
	if game.walking and game.art.room=="hotel_room" and game.phone_delay>=0:
		game.phone_delay -= delta
		if game.phone_delay<=0:
			game._note("",DialogueData.text_line("line/chapter_02_shanghai/player_motion/tick/the_phone_on_the_desk_7f3415cd"),game._night_call_prompt)
	if game.art.ride >= 0:
		game.art.ride += delta
		if game.art.ride >= 6:
			game.art.ride = -1
			game.art.room = "maglev_cabin"
			game.art.feet = game.art.location_point("SpawnPoints/PlayerSeat",Vector2(238,155))
			game.maglev_phase = MaglevPhase.CABIN
			game.maglev_lesson.look_out()
		return
	if not game.walking or game.art.express_seat!=Vector2.ZERO:
		return
	if game.art.room=="S09-curb":
		game.art.cab_time += delta
		if game.art.cab_time>=4.1:
			game.art.marker = game.current.x
			game.art.marker_y = 298
			game.ui.get_node("Objective").text = "Get in the taxi"
		else:
			game.art.marker = 0
	var direction = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if is_instance_valid(touch_stick) and touch_stick.visible:
		direction += touch_stick.direction
	var stick = Vector2(Input.get_joy_axis(0,JOY_AXIS_LEFT_X),Input.get_joy_axis(0,JOY_AXIS_LEFT_Y))
	if stick.length()>0.25:
		direction += stick
	direction += Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
	var manual_steering:bool=direction!=Vector2.ZERO
	if manual_steering:
		game.art.day.walks.path.clear()
		corridor_detour.clear()
		game.destination = Vector2.ZERO
	elif game.art.room=="hotel_corridor" and not corridor_detour.is_empty():
		while not corridor_detour.is_empty() and game.art.feet.distance_to(corridor_detour[0])<4:
			corridor_detour.remove_at(0)
		if not corridor_detour.is_empty():
			direction = game.art.feet.direction_to(corridor_detour[0])
	elif not game.art.day.walks.path.is_empty():
		game.destination = game.art.day.walks.waypoint(game.art.feet)
		direction = game.art.feet.direction_to(game.destination) if game.destination!=Vector2.ZERO else Vector2.ZERO
	elif game.destination != Vector2.ZERO:
		if game.art.feet.distance_to(game.destination) < 4 or (game.art.room=="day_balcony" and absf(game.art.feet.x-game.destination.x)<4):
			game.destination = Vector2.ZERO
		else:
			direction = game.art.feet.direction_to(game.destination)
			if game.art.room=="day_balcony":
				direction = Vector2(signf(game.destination.x-game.art.feet.x),0)
	if game.art.room=="day_balcony":
		direction.y = 0
	if game.art.room=="day_cycle":
		direction.y = 0
	game.art.moving = direction != Vector2.ZERO
	if game.art.moving:
		if absf(direction.x)>absf(direction.y):
			game.art.face = 3 if direction.x>0 else 1
		else:
			game.art.face = 0 if direction.y>0 else 2
	var speed := 146.0
	if game.art.room=="S09-night-street" and game.art.mounted_bike>=0:
		speed = 260.0
	elif game.art.room=="day_cycle":
		speed = 230.0
	elif game.art.room=="day_suzhou_noodle_alley" and game.art.mounted_bike>=0:
		speed = 154.0
	elif game.art.room=="day_bund":
		speed = 96.0 * clampf(0.85+(game.art.feet.y-213.0)/420.0,0.85,1.5)
	elif game.art.riding_moped:
		speed = 210.0
	var velocity = direction.limit_length()*speed
	var standing := standing_footing()
	var interior: bool = is_instance_valid(game.art.locations) and game.art.locations.authored_world_size()!=Vector2.ZERO
	var obstacles: Array[Rect2] = []
	if interior:
		obstacles = game.art.locations.authored_collisions()
	var walkable := Callable()
	if not obstacles.is_empty():
		walkable = _walker_can_step.bind(obstacles,3.0)
	if game.art.room!="S02-water" or game.art.feet.x>=640:
		game.art.traffic.advance(delta,game.art.feet,standing,walkable)
	if game.art.room=="hotel_corridor" and game.art.hotel.guest!=null:
		game.art.hotel.guest.advance(delta,game.art.feet,[],standing)
	if game.art.airport() or game.art.room=="day_rail":
		if game.art.room=="S02-water" and Rect2(704,210,1024,64).has_point(game.art.feet):
			velocity.x += 76
	var next = (game.art.feet + velocity*delta).clamp(Vector2(22,(186 if game.in_lobby else 185) if game.current.source=="S09-hotel" else 213),Vector2(game.art.limit(),313))
	if game.art.room=="S09-night-street":
		var stride: Vector2 = velocity*delta
		if not game.art.day.walks.path.is_empty():
			# A rental bike at 30 fps travels farther than one navigation cell.
			stride = stride.limit_length(game.art.feet.distance_to(game.destination))
		next = (game.art.feet+stride).clamp(Vector2(22,213),Vector2(1898,313))
	if game.art.room=="day_station_rank":
		next.y = minf(next.y,258)
	if game.art.room=="S09-curb":
		next.y = minf(next.y,276)
	if game.art.room in ["S02-water","S03","maglev_link","maglev_platform","S09-metro"]:
		next = game.art.traffic.resolve(game.art.feet,next,game.current.source=="S03")
	if game.art.room in ["S09-hotel","S09-night-street"]:
		var street: Node2D = game.art.locations.hotel_street_stage()
		next = street.collide(game.art.feet,next) if street != null else Art.RainyArrival.tree_collision(game.art.feet,next)
		if next.distance_to(game.art.feet)<0.01:
			game.destination = Vector2.ZERO
	if game.art.room=="convenience_store":
		next = game.art.shop.collide(game.art.feet,next)
	if game.art.room=="hotel_room":
		next = _hotel_bed_collision(game.art.feet,next.clamp(Vector2(144,201),Vector2(495,290)))
		if next.distance_to(game.art.feet)<0.01 and game.destination != Vector2.ZERO and not (game.chapter.active and game.chapter.stage=="bed"):
			game.destination = Vector2.ZERO
	if game.art.airport():
		# The lesson changes to S02-water before the player leaves the jet bridge.
		var aisle := _bridge_aisle()
		if aisle.has_area():
			next = next.clamp(aisle.position,aisle.end)
		if game.current.source=="S02":
			if next.x>=game.current.x-34:
				game.art.feet = Vector2(game.current.x-34,next.y)
				game._meet_attendant()
				return
		elif game.current.source=="S02-water":
			if game.art.feet.x<640 and next.x>=544:
				game._cross_exit(game._enter_corridor)
				return
			next.x = clampf(next.x,665 if game.art.feet.x>=640 else 22,1900)
			var steps: Dictionary = game.book.route.arrival_steps
			var objective: String = game.current.objective
			if not game.current.get("filled",false):
				objective = steps.gate if next.x<640 else (steps.corridor if next.x<1728 else objective)
			game.ui.get_node("Objective").text = objective
			game.ui.get_node("Objective/Name").text = game.book.route.stops[0].room if next.x<640 else ("ARRIVALS  •  LINK" if next.x<1728 else game.current.room)
		elif game.current.source=="link_walk":
			game.ui.get_node("Objective/Name").text = "ARRIVALS  •  "+game.current.areas[int(next.x/640)]
		elif game.current.source=="S03":
			next = game.art.feet+velocity*delta
			if game.art.cleared:
				next = next.clamp(Vector2(2096,166),Vector2(2210,225))
				if next.x<2134:
					next.y = maxf(next.y,205)
			else:
				next = next.clamp(Vector2(2061,game.current.y-3),Vector2(2130,585))
		else:
			next.x = maxf(next.x,3222 if game.current.source in ["S07","S08"] else 1942)
			if game.current.source=="S07":
				game.ui.get_node("Objective/Name").text = "PUDONG  •  CUSTOMS" if next.x<3840 else game.current.room
				game.ui.get_node("Objective").text = "Follow the green channel to arrivals" if next.x<3840 else game.current.objective
	if game.art.room=="hotel_corridor":
		next = next.clamp(Vector2(22,213),Vector2(1054,270))
	if game.art.room=="S05":
		var stride: Vector2 = velocity*delta
		if not game.art.day.walks.path.is_empty():
			stride = stride.limit_length(game.art.feet.distance_to(game.destination))
		next = (game.art.feet+stride).clamp(CLAIM_BOUNDS.position,CLAIM_BOUNDS.end)
		for i in range(6):
			var center = Vector2(2720+320*(i%2),105+180*int(i/2))
			var obstacle = Rect2(center-Vector2(126,42),Vector2(252,84))
			if is_instance_valid(game.art.locations) and game.art.locations.has_chunk("native_baggage_signs"):
				obstacle = game.art.locations.baggage_rect(i)
				obstacle.position.x += 2560
			if obstacle.has_point(next):
				if not obstacle.has_point(Vector2(game.art.feet.x,next.y)):
					next.x = game.art.feet.x
				elif not obstacle.has_point(Vector2(next.x,game.art.feet.y)):
					next.y = game.art.feet.y
				else:
					next = game.art.feet
	if game.art.room=="day_balcony":
		next = game.art.locations.current.at_x(game.art.feet.x+velocity.x*delta)
	if game.art.room=="day_rail":
		next = game.art.hongqiao.move(game.art.feet,(game.art.feet+velocity*delta).clamp(Vector2(22,213),Vector2(game.art.limit(),604)))
		if next==game.art.feet:
			game.destination = Vector2.ZERO
	if game.art.room in ["day_street","day_cycle"]:
		next.y = maxf(251,next.y)
	if game.art.room in game.art.day.walks.rooms:
		var motion = velocity*delta
		if game.destination!=Vector2.ZERO:
			motion = motion.limit_length(game.art.feet.distance_to(game.destination))
		next = game.art.day.walks.move(game.art.feet,motion)
		if next==game.art.feet and game.art.moving:
			game.art.day.walks.path.clear()
			game.destination = Vector2.ZERO
	if is_instance_valid(game.art.locations) and game.art.locations.authored_world_size()!=Vector2.ZERO:
		var size: Vector2 = game.art.locations.authored_world_size()
		var origin: Vector2 = game.art.feet
		var motion: Vector2 = velocity*delta
		if not game.art.day.walks.path.is_empty() and game.art.locations.uses_native_click_navigation():
			motion = motion.limit_length(origin.distance_to(game.destination))
		var proposed: Vector2 = (origin+motion).clamp(Vector2(22,game.art.locations.authored_walk_top()),size-Vector2(22,35))
		next = origin
		for axis in [0,1]:
			var candidate: Vector2 = next
			candidate[axis] = proposed[axis]
			var blocked := false
			for box in obstacles:
				if box.grow(5).has_point(candidate):
					blocked = true
					break
			if not blocked:
				next = candidate
	if game.art.room in ["day_coffee","day_tea"]:
		for table in game.art.locations.collision_rects():
			var area: Rect2 = table.grow(7)
			if area.has_point(Vector2(next.x,game.art.feet.y)):
				next.x = game.art.feet.x
			if area.has_point(next):
				next.y = game.art.feet.y
		if next==game.art.feet:
			game.destination = Vector2.ZERO
	if game.art.room in game.art.reader.ROOMS:
		next = game.art.reader.resolve(game.art,next)
		if next==game.art.feet and game.art.reader.state!="open":
			game.destination = Vector2.ZERO
	# Feet-only contacts are shared after the scene's existing static solver.
	# Skybridge rails and vehicle-specific constraints never move as a result.
	var attempted: Vector2 = next
	for passenger in game.art.traffic.people:
		if not passenger.exited:
			standing.append(Footing.box(passenger.feet))
	if game.art.room=="hotel_corridor" and game.art.hotel.guest!=null:
		standing.append(Footing.box(game.art.hotel.guest.feet))
	var district_navigation: bool = game.art.day.walks.rooms.has(game.art.room)
	var footing_floor := _walker_can_step.bind(obstacles,5.0) if not obstacles.is_empty() else Callable()
	if district_navigation:
		footing_floor = Callable(game.art.day.walks,"walkable")
	next = Footing.slide(game.art.feet,next,standing,footing_floor)
	footing_retry = maxf(0.0,footing_retry-delta)
	if not game.art.day.walks.path.is_empty() and (interior or district_navigation) and next.distance_to(attempted)>.05 and footing_retry==0.0:
		_repath_around_crowd(game.art.feet,standing)
	if game.art.room=="hotel_corridor" and game.destination!=Vector2.ZERO and corridor_detour.is_empty() and next.distance_to(attempted)>0.05:
		_route_corridor_around(game.art.feet,game.destination,standing)
	var before: Vector2 = game.art.feet
	game.art.feet = next
	if not before.is_equal_approx(next):
		if game.chapter.walk_through(before,next):return
		if game.hotel_journey.walk_through(before,next):return
	if game.chapter.active:
		game.chapter.tick(delta)
		if not game.walking:
			return
	if game.current.source=="S12-night-price-guest" and game.art.feet.x <= 1072 and game.art.feet.y<320:
		game._night_price_guest()
		return
	game._update_interaction()
	# A waypoint against an NPC can keep requesting motion even when the
	# traveller is stationary. It must not cancel the HUD tap between down/up.
	var focused=game.get_viewport().gui_get_focus_owner()
	if manual_steering and focused!=null and not (focused is BaseButton and focused.button_pressed):
		focused.release_focus()

func handle_input(event: InputEvent) -> void:
	if not game.walking and not game.fade.busy and is_instance_valid(game.chat_primary):
		if event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
			game.get_viewport().set_input_as_handled()
			game.chat_primary.pressed.emit()
			return
	# Leave tiles neutral until a keyboard/controller player starts navigating.
	if is_instance_valid(game.tile_focus) and not game.get_viewport().gui_get_focus_owner():
		for direction in ["ui_left","ui_right","ui_up","ui_down","ui_focus_next"]:
			if event.is_action_pressed(direction):
				var initial = game.tile_focus
				if event.is_action_pressed("ui_right") and not game.tile_focus.focus_neighbor_right.is_empty():
					var neighbor = game.tile_focus.get_node_or_null(game.tile_focus.focus_neighbor_right) as Button
					if is_instance_valid(neighbor):
						initial = neighbor
				initial.grab_focus()
				game.get_viewport().set_input_as_handled()
				return
	if not game.walking or game.fade.busy:
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
		game._book()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		game._interact()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		game._book()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_P:
		game._phone()
	elif (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (
			event is InputEventScreenTouch and event.pressed and (game.chapter.has_walking_door() or game.hotel_journey.has_walking_door() or game.art.room in ["day_pingjiang","day_suzhou_dongshan"] or ExpressTrip.authored(game) or game.chapter.CityArrivals.handles(game.chapter) or game.art.room=="ceramics_district" or game.art.room in ["S02","S02-water","day_welcome","day_documents","day_balcony","day_claim","S03","S04","S05","S07","maglev_longyang_platform","S09-night-street","day_yuyuan_bazaar","day_lujiazui","day_pearl_forecourt","day_pearl_lobby","day_pearl_deck","day_canal","day_suzhou_garden","day_suzhou_pond","day_suzhou_station","day_suzhou_information","day_suzhou_waiting_room","day_station_rank","day_rail_platform"])):
		corridor_detour.clear()
		var point: Vector2 = game.get_global_transform_with_canvas().affine_inverse()*event.position + Vector2(game.art.scroll(),game.art.vertical_scroll())
		if game.art.room=="day_balcony":
			game.destination = game.art.locations.current.at_x(point.x)
			return
		var aisle := _bridge_aisle()
		if aisle.has_area():
			# A tap on the sign, a passenger or the wall should lead onto the
			# clear strip in front of the standing travellers, never behind them.
			game.destination = point.clamp(aisle.position,aisle.end)
			game.destination.y = maxf(game.destination.y,aisle.get_center().y)
			return
		if game.art.room=="S02-water" and absf(point.x-game.current.x)<45 and point.y<=game.current.y+20.0:
			game.destination = Vector2(game.current.x,game.current.y)
			return
		if ExpressTrip.authored(game):
			if game.art.express_seat==Vector2.ZERO:
				game.destination = ExpressTrip.touch_aim(game,point)
			return
		if game.art.room=="day_cycle":
			game.destination = Vector2(clampf(point.x,22,game.art.limit()),game.art.feet.y)
			return
		if game.art.room=="hotel_room":
			game.destination = point.clamp(Vector2(144,207),Vector2(495,290))
			if game.current.has("y") and absf(point.x-game.current.x)<48:
				game.destination = Vector2(game.current.x,game.current.y)
			elif point.distance_to(Vector2(208,140))<36:
				game.destination = Vector2(208,214)
			return
		if game.art.room=="day_station_rank":
			point.y = minf(point.y,258)
		if game.art.room in game.art.day.walks.rooms:
			game.destination = game.art.day.walks.route(game.art.feet,point,game.art.day.exits)
			return
		if is_instance_valid(game.art.locations) and game.art.locations.authored_world_size()!=Vector2.ZERO:
			game.destination = point.clamp(Vector2(22,game.art.locations.authored_walk_top()),game.art.locations.authored_world_size()-Vector2(22,35))
			if game.art.room in ["day_suzhou_garden","day_suzhou_pond"]:
				game.destination = game.art.day.suzhou.walk_target(game.art,point,Vector2(game.current.x,game.current.y),game.destination)
			elif game.chapter.active and not game.chapter.resident.is_empty():
				if game.chapter.taps_resident(point):
					game.destination = Vector2(game.current.x,game.current.y)
			elif point.distance_to(Vector2(game.current.x,game.current.y-45))<70:
				game.destination = Vector2(game.current.x,game.current.y)
			if game.art.locations.uses_native_click_navigation():
				game.art.day.walks.path = game.art.locations.authored_walk_path(game.art.feet,game.destination,standing_footing())
				game.destination = game.art.day.walks.waypoint(game.art.feet)
			return
		if game.chapter.active:
			game.destination = point.clamp(Vector2(25,213),Vector2(game.art.limit(),604 if game.art.room=="day_rail" else 313))
			if (absf(point.x-game.current.x)<64 and (game.art.room!="day_rail" or point.y<300)) or (game.chapter.stage=="bed" and point.x>343):
				game.destination = Vector2(game.current.x,game.current.y)
			return
		if game.art.room=="hotel_corridor":
			game.destination = point.clamp(Vector2(22,213),Vector2(1054,270))
			# Tapping the housekeeper stops in talking range, not on her feet.
			if absf(point.x-448.0)<17 and point.y<240:
				game.destination = Vector2(448,245)
			return
		if game.art.room=="S09-night-street":
			var target := point.clamp(Vector2(22,213),Vector2(1898,313))
			if game.current.source in ["S12-night-street","S12-night-home"] and absf(point.x-game.current.x)<40 and point.y<=game.current.y+8:
				target = Vector2(game.current.x,game.current.y)
			else:
				for neighbour in game.art.neighbours:
					if absf(neighbour.x-point.x)<22 and point.y<=neighbour.y:
						target = Vector2(neighbour.x-32,241)
						break
			game.art.day.walks.path.clear()
			game.destination = target
			# Keep unobstructed taps exact. A long tap across the street must
			# route around the same ten authored grates as keyboard movement.
			var street: Node2D = game.art.locations.hotel_street_stage()
			if street != null:
				var span := Rect2(game.art.feet,target-game.art.feet).abs().grow(2)
				for tree in street.footprint_rects:
					if span.intersects(tree):
						game.art.day.walks.path = game.art.locations.walk_grid_path(
							game.art.feet,target,Rect2(22,213,1877,101),street.footprint_rects,standing_footing(),Vector2(1920,320))
						game.destination = game.art.day.walks.waypoint(game.art.feet)
						break
			return
		if game.current.get("source","").begins_with("S12-night"):
			game.destination = point.clamp(Vector2(22,213),Vector2(game.art.limit(),313))
			return
		if game.art.room=="S05":
			game.art.day.walks.path = _claim_path(point)
			game.destination = game.art.day.walks.waypoint(game.art.feet)
			return
		if game.art.room=="S03":
			if game.art.cleared:
				game.destination = Vector2(game.current.x,166)
			else:
				game.destination = Vector2(game.current.x,game.current.y) if point.y<game.current.y+7 else point.clamp(Vector2(2066,game.current.y-3),Vector2(2126,585))
			return
		for item in game.art.encounters:
			var npc_x: float = Art.zone(item.section)*640+item.x
			if game.art.airport() and absf(point.x-npc_x)<19 and point.y>item.y-65 and point.y<item.y+7:
				game.destination = Vector2(npc_x-29,item.y+12) if game.art.room=="link_walk" else Vector2(npc_x,231)
				return
		if absf(point.x-game.current.x)<56 and point.y<254:
			game.destination = Vector2(game.current.x,(194 if game.in_lobby else 196) if game.current.source=="S09-hotel" else (270 if game.current.source=="S03" else 234))
		else:
			game.destination = point.clamp(Vector2(22,(186 if game.in_lobby else 185) if game.current.source=="S09-hotel" else 213),Vector2(game.art.limit(),313))

func _claim_path(point: Vector2) -> PackedVector2Array:
	var host = game.art.locations
	var origin := Vector2(game.art.scroll(),0)
	var bounds := Rect2(CLAIM_BOUNDS.position-origin,CLAIM_BOUNDS.size)
	var target := point-origin
	var obstacles: Array[Rect2] = []
	for i in 6:
		obstacles.append(host.baggage_rect(i))
	# Only a tap on the actual belt or a character's sprite gets an
	# approach waypoint. The walkable floor around them stays directly
	# tappable instead of snapping the player to the centre of the aisle.
	if game.current.source=="S05" and obstacles[2].has_point(target):
		var belt := obstacles[2]
		var from:Vector2 = game.art.feet-origin
		var edge := from.clamp(belt.position,belt.end)
		target = (edge+edge.direction_to(from)*17).clamp(bounds.position,bounds.end)
	elif game.current.source=="S06":
		var actor = host.current.get_node_or_null("NPCs/CountingTraveller")
		if is_instance_valid(actor):
			var foot:Vector2 = host.dialogue_position(actor)-origin
			if Rect2(foot-Vector2(18,59),Vector2(36,63)).has_point(target):
				target = foot+Vector2(28 if game.art.feet.x>foot.x+origin.x else -28,0)
	elif game.current.source=="S06-exit" and absf(point.x-game.current.x)<64 and point.y<105:
		target = Vector2(game.current.x,game.current.y)-origin
	for item in game.art.encounters:
		if Rect2(item.x-18,item.y-68,36,73).has_point(point-origin):
			target = Vector2(item.x+(34 if item.x<bounds.get_center().x else -34),item.y)
			break
	var people := standing_footing()
	for i in people.size():
		people[i].position -= origin
	var path: PackedVector2Array = host.walk_grid_path(game.art.feet-origin,target,bounds,obstacles,people,bounds.end)
	for i in path.size():
		path[i] += origin
	return path

func _bridge_aisle() -> Rect2:
	if game.art.room not in ["S02","S02-water"] or game.art.feet.x>=640:
		return Rect2()
	var bridge = game.art.locations.current.get_node_or_null("Environment/pudong_gate/Environment/T2")
	return bridge.get_meta("feet_bounds",Rect2()) if bridge != null else Rect2()

func standing_footing() -> Array[Rect2]:
	var art = game.art
	var boxes: Array[Rect2] = []
	if is_instance_valid(art.locations):
		boxes = art.locations.standing_footing(art.feet)
	# Several original characters are still painted by legacy scene renderers.
	# Their hitboxes use the same authored/rendered story coordinates.
	if art.room == "hotel_corridor":
		boxes.append(Footing.box(Vector2(448,232)))
	if art.room == "S09-night-street":
		if art.night_price_guest:
			boxes.append(Footing.box(Vector2(1036,209)))
		for neighbour in art.neighbours:
			if not neighbour.get("native_actor",false) and not (art.night_price_guest and neighbour.x==1036):
				boxes.append(Footing.box(Vector2(neighbour.x,neighbour.y)))
	elif art.airport():
		for encounter in art.encounters:
			if not encounter.get("native_actor",false):
				boxes.append(Footing.box(Vector2(Art.zone(encounter.section)*640+encounter.x,encounter.y)))
	if not art.boss.is_empty() and not art.boss.get("native_actor",false):
		boxes.append(Footing.box(Vector2(art.boss.at[0],art.boss.at[1])))
	if art.room=="S05":
		for i in range(6):
			var center := Vector2(2720+320*(i%2),105+180*int(i/2))
			if is_instance_valid(art.locations) and art.locations.has_chunk("native_baggage_signs"):
				center = art.locations.baggage_rect(i).get_center()+Vector2(2560,0)
			boxes.append(Footing.box(center+Vector2(104,69)))
			if i==2 or i==3:
				boxes.append(Footing.box(center+Vector2(-95,68)))
	return boxes

func _walker_can_step(point: Vector2, obstacles: Array[Rect2], padding: float) -> bool:
	for box in obstacles:
		if box.grow(padding).has_point(point):
			return false
	return true

func _repath_around_crowd(feet: Vector2, boxes: Array[Rect2]) -> void:
	var host = game.art.locations
	var nav = game.art.day.walks
	var district: bool = nav.rooms.has(game.art.room)
	if not district and not host.uses_native_click_navigation():
		return
	var goal: Vector2 = nav.path[-1]
	var nearby: Array[Rect2] = []
	for box in boxes:
		if box.get_center().distance_squared_to(feet)<155.0*155.0:
			nearby.append(box)
	var route: PackedVector2Array = nav.route_around(feet,goal,nearby) if district else host.authored_walk_path(feet,goal,nearby)
	if not route.is_empty() and route[-1].distance_to(goal)<12:
		game.art.day.walks.path = route
	footing_retry = .32

func _route_corridor_around(feet: Vector2, target: Vector2, boxes: Array[Rect2]) -> void:
	var side := signf(target.x-feet.x)
	if side==0.0:
		return
	for body in boxes:
		if Geometry2D.segment_intersects_segment(feet,target,Vector2(body.get_center().x,body.position.y),Vector2(body.get_center().x,body.end.y))==null:
			continue
		# The hallway's walls leave open passing room above or below the
		# shoulders. Do not perturb keyboard or virtual joystick movement.
		var y := body.end.y+6.0 if feet.y>=body.get_center().y else body.position.y-6.0
		if y<215.0 or y>267.0:
			y = body.end.y+6.0 if y<215.0 else body.position.y-6.0
		var first := Vector2(feet.x,y)
		var second := Vector2(body.get_center().x+side*(body.size.x*.5+9),y)
		if y>=215.0 and y<=267.0 and Footing.allows(feet,first,boxes) and Footing.allows(first,second,boxes):
			corridor_detour = PackedVector2Array([first,second])
			return

func _hotel_bed_collision(previous: Vector2, target: Vector2) -> Vector2:
	var bed = Rect2(363,146,94,68).grow(5)
	var result = previous
	var horizontal = Vector2(target.x,previous.y)
	if not bed.has_point(horizontal):
		result.x = target.x
	var vertical = Vector2(result.x,target.y)
	if not bed.has_point(vertical):
		result.y = target.y
	return result

