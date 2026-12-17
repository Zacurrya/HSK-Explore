extends RefCounted
## Only the Hongqiao–Suzhou CR400AF train. Do not reuse for the airport Maglev.
const SEATS := "day_express"
const VESTIBULE := "day_express_vestibule"
const DINER := "day_express_dining"
const ROOMS := [SEATS,VESTIBULE,DINER]
const AISLE := Rect2(35,219,570,30)
const GROUP := "suzhou_express"
const REACH := 32.0

static func authored(game) -> bool:
	return game.chapter.active and game.art.room in ROOMS and is_instance_valid(game.art.locations.current)

static func near(game) -> String:
	if game.art.express_seat!=Vector2.ZERO:
		return "Stand"
	var nearest := ""
	var best := REACH
	for marker in game.art.locations.current.get_node("Interactions").get_children():
		if marker.name=="SeatPose" or (marker.name=="Luggage" and baggage(game)):
			continue
		var distance: float = game.art.feet.distance_to(marker.position)
		if distance<best:
			best = distance
			nearest = marker.name
	return nearest

static func touch_aim(game, point: Vector2) -> Vector2:
	var hitboxes := {
		"Seat":Rect2(211,146,52,61), "ToVestibule":Rect2(571,177,59,108), "ToSeats":Rect2(14,177,51,108),
		"ToDiner":Rect2(571,177,59,108), "Toilet":Rect2(66,67,105,144), "Luggage":Rect2(447,73,139,139),
		"PlatformDoor":Rect2(248,67,105,145), "Server":Rect2(72,128,274,88), "Passenger":Rect2(448,128,74,78)
	}
	if game.art.room==DINER:
		hitboxes.ToVestibule = Rect2(14,177,51,108)
	for marker in game.art.locations.current.get_node("Interactions").get_children():
		if hitboxes.has(marker.name) and hitboxes[marker.name].has_point(point):
			return marker.position
	return point.clamp(AISLE.position,AISLE.end)

static func baggage(game) -> bool:
	return game.book.file.get_value(GROUP,"luggage",false)

static func sync(game) -> void:
	game.art.marker = 0
	var cab := game.art.locations.current as Node2D
	if game.art.room==VESTIBULE:
		cab.get_node("Environment/PlayerCase").visible = not baggage(game)
	var name := near(game)
	if name!="":
		var verb: String = {
			"Seat":"Sit", "Stand":"Stand", "ToVestibule":"Go through", "ToSeats":"Return",
			"ToDiner":"Go through", "Toilet":"Washroom", "Luggage":"Take bag",
			"PlatformDoor":"Get off", "Server":"Order", "Passenger":"Talk",
		}[name]
		game.action.accessibility_name = verb
		game.action.text = verb if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") else ("E" if Input.get_connected_joypads().is_empty() else "A")+"  "+verb
		game.action.position.x = 501
		game.action.size.x = 121
	var objective := game.ui.get_node_or_null("Objective") as Label
	if objective==null:
		return
	var target := "ToVestibule"
	if game.art.express_seat!=Vector2.ZERO:
		objective.text = "Seat 06D · Stand when you’re ready"
		target = ""
	elif game.art.room==VESTIBULE:
		objective.text = "Take the suitcase from the rack" if not baggage(game) else "Leave the train for Suzhou Station"
		target = "PlatformDoor" if baggage(game) else "Luggage"
	elif game.art.room==DINER:
		objective.text = "Order at the counter or return through the gangway"
		target = "ToVestibule" if game.book.file.get_value(GROUP,"served",false) else "Server"
	else:
		objective.text = "Take seat 06D or follow the aisle to the end of the car"
		target = "ToVestibule" if game.book.file.get_value(GROUP,"seated",false) else "Seat"
	# Compatible with the game's objective HUD. Do not attach floating beacons.
	var heading := objective.get_node_or_null("GoalHeading")
	if heading!=null:
		var delta: Vector2 = game.art.location_point("Interactions/"+target,game.art.feet)-game.art.feet if target!="" else Vector2.ZERO
		heading.point(delta,delta.length()>36)
		objective.position.x = 32 if heading.visible else 12

static func enter(game, previous: String, restoring: bool) -> void:
	game.art.express_seat = Vector2.ZERO
	if game.art.room not in ROOMS:
		game.art.express_started = -1.0
		return
	if game.art.express_started<0:
		game.art.express_started = game.art.elapsed
	# Re-enter the correct side of Car 04/05, never on the wrong end of the train.
	# Retain the existing chapter save and prevent collected luggage respawning.
	var stage: String = game.chapter.stage
	match [previous,stage]:
		["express_vestibule","express"]: game.art.feet = Vector2(565,235)
		["express_dining","express_vestibule"]: game.art.feet = Vector2(566,234)
	if stage=="express" and previous=="rail_platform" and not restoring and game.book.file.has_section(GROUP):
		game.book.file.erase_section(GROUP)
	game.art.face = 1 if previous=="express_dining" or (previous=="express_vestibule" and stage=="express") else 3
	game.art.picked = baggage(game)

static func interact(game) -> bool:
	var marker := near(game)
	match marker:
		"Stand":
			game.art.express_seat = Vector2.ZERO
			game.destination = Vector2.ZERO
			game.chapter.hud()
		"Seat":
			game.book.file.set_value(GROUP,"seated",true)
			game.book.save()
			game.art.feet = game.art.location_point("Interactions/Seat",Vector2(239,222))
			game.art.express_seat = game.art.location_point("Interactions/SeatPose",Vector2(212,152))
			game.art.face = 3
			game.art.moving = false
			game.destination = Vector2.ZERO
			game.chapter.hud()
		"ToVestibule": game.chapter._transition("express_vestibule")
		"ToDiner": game.chapter._transition("express_dining")
		"ToSeats": game.chapter._transition("express")
		"Toilet": toggle_lavatory(game)
		"Luggage":
			if baggage(game):
				return false
			game.book.file.set_value(GROUP,"luggage",true)
			game.book.save()
			game.art.picked = true
			game._note("","That’s mine. The wheels rattle across the join in the floor.",game.chapter.hud)
		"PlatformDoor":
			if not baggage(game):
				game._note("","My suitcase is still on the rack. I should grab it before getting off.",game.chapter.hud)
			else:
				game.art.picked = false
				# Keep the original 桥 lesson, conditional apology and Hanzi beat.
				game.chapter.run(game.chapter.stops.express.beats,0,func():
					game._before_exit(game.chapter._transition.bind("suzhou_station")))
		"Server": order(game)
		"Passenger":
			if not game.book.records.has("谢谢"):
				game._note("Passenger","You can set your lunch here. I’m getting off at Suzhou too.",game.chapter.hud)
			else:
				game._note("Passenger","Here, you can put your tray next to mine.",func():
					game._recall("谢谢","What could you say to thank the passenger for making room?",game.chapter.hud))
		_: return false
	return true


static func toggle_lavatory(game) -> void:
	var door := game.art.locations.current.get_node("Environment/Lavatory/DoorLeaf") as Sprite2D
	var motion: Tween = door.get_meta("slide") if door.has_meta("slide") else null
	if is_instance_valid(motion):
		motion.kill()
	var opening: bool = not door.get_meta("open",false)
	door.set_meta("open",opening)
	door.region_enabled = true
	var slide := door.create_tween()
	door.set_meta("slide",slide)
	# Crop to the pocket: the solid leaf travels horizontally, never scales.
	slide.tween_method(func(x: float):
		door.position.x = roundf(x)
		door.visible = x<74.0
		door.region_rect = Rect2(0,0,maxf(1.0,75.0-roundf(x)),126),door.position.x,75.0 if opening else 0.0,.26)

static func order(game) -> void:
	if not game.book.records.has("面包") or not game.book.records.has("水"):
		game._note("Attendant","There’s bread on the shelf and water in the cooler. What would you like?",game.chapter.hud)
		return
	var second: bool = game.book.file.get_value(GROUP,"served",false)
	var request := "水" if second else "面包"
	var opening := "The bread will take a minute. I can bring you something to drink while you wait." if second else "There’s a bottle and a roll left. I’ll put the bottle on the tray."
	var prompt := "Ask for a drink to go with the bread." if second else "Ask for something to eat to go with the bottle."
	game._note("Attendant",opening,func():
		game._recall(request,prompt,func():
			game.book.file.set_value(GROUP,"served",true)
			if second:
				game.book.file.set_value(GROUP,"served_drink",true)
			game.book.save()
			var response := "Here’s your water." if second else "Here’s the bread. The water is yours, too."
			game._note("Attendant",response,game.chapter.hud)))
