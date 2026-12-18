extends RefCounted
## One physical parking spot shared by the approach and the departure.
## The vehicle is the same atlas used by PlayerMoped, not a second design.
const APPROACH := "road_jingdezhen"
const INTERIOR := "road_jingdezhen_shelter"
const DEPARTURE := "road_jingdezhen_departure"
const NEXT := "ceramics_district"
const SAVE_GROUP := "jingdezhen_shelter_parking"
const PARKED := "parked_in_rain"
const REMOUNTED := "remounted_after_rain"
const PARK_POINT := "Objectives/ParkMoped"
const WALK_UP := "Objectives/MopedApproach"
const DOOR := "Objectives/RainShelter"
const ONWARD := "Objectives/Next"
const PLAYER_BIKE := "Environment/ParkedPlayerMoped"

static func uses(stage: String) -> bool:
	return stage in [APPROACH,DEPARTURE]

static func enter(chapter, previous: String, restoring: bool) -> void:
	if not uses(chapter.stage):
		return
	var game = chapter.game
	var art = game.art
	var approached: bool = game.book.file.get_value(SAVE_GROUP,PARKED,false)
	var departed: bool = game.book.file.get_value(SAVE_GROUP,REMOUNTED,false)
	art.riding_moped = (not approached) if chapter.stage == APPROACH else departed
	if previous == INTERIOR and not restoring:
		# Both indoor exits are on foot. A revisit always leaves the bike in
		# its original bay, never at a road exit or in the shelter.
		game.book.file.set_value(SAVE_GROUP,PARKED,true)
		game.book.file.set_value(SAVE_GROUP,REMOUNTED,false)
		art.riding_moped = false
		art.feet = art.location_point("SpawnPoints/RainShelterArrival",art.feet)
	elif restoring:
		if chapter.stage == DEPARTURE and art.riding_moped:
			art.feet = art.location_point("SpawnPoints/MountedResume",art.feet)
		elif chapter.stage == APPROACH and not art.riding_moped:
			art.feet = art.location_point("SpawnPoints/ParkDismount",art.feet)
	_sync_vehicle(game)

static func _sync_vehicle(game) -> void:
	var parked = game.art.locations.current.get_node_or_null(PLAYER_BIKE)
	if parked != null:
		parked.visible = not game.art.riding_moped
	var footing = game.art.locations.current.get_node_or_null("Collisions/ParkedMopedFootprint/Shape")
	if footing != null:
		footing.disabled = game.art.riding_moped

static func show_target(chapter) -> void:
	if not uses(chapter.stage):
		return
	var game = chapter.game
	var marker := PARK_POINT
	var text := "Pull into the shelter bay and park"
	if chapter.stage == APPROACH and not game.art.riding_moped:
		marker = DOOR
		text = "Walk up to the shelter door"
	elif chapter.stage == DEPARTURE:
		if game.art.riding_moped:
			marker = ONWARD
			text = "Ride onward to Jingdezhen"
		else:
			marker = WALK_UP
			text = "Walk over to your parked moped"
	var target: Vector2 = game.art.location_point(marker,Vector2(game.current.x,game.current.y))
	game.current.x = target.x
	game.current.y = target.y
	game.current.objective = text

static func _near(game, marker: String, distance: float) -> bool:
	var target: Vector2 = game.art.location_point(marker,Vector2.INF)
	return game.art.feet.distance_to(target) < distance

static func verb(chapter) -> String:
	var game = chapter.game
	if not uses(chapter.stage):
		return ""
	if game.art.riding_moped:
		if _near(game,PARK_POINT,38.0):
			return "Park moped"
		if chapter.stage == DEPARTURE and _near(game,ONWARD,38.0):
			return "Ride onward"
	elif _near(game,DOOR,31.0):
		return "Enter shelter"
	elif _near(game,WALK_UP,29.0):
		return "Mount moped"
	return ""

static func near_exit(chapter) -> String:
	var action := verb(chapter)
	if action == "Enter shelter":
		return INTERIOR
	if action == "Ride onward":
		return NEXT
	return ""

static func interact(chapter) -> bool:
	if not uses(chapter.stage):
		return false
	var game = chapter.game
	var art = game.art
	match verb(chapter):
		"Park moped":
			art.riding_moped = false
			art.feet = art.location_point("SpawnPoints/ParkDismount",art.feet)
			game.book.file.set_value(SAVE_GROUP,PARKED,true)
			game.book.file.set_value(SAVE_GROUP,REMOUNTED,false)
		"Mount moped":
			art.riding_moped = true
			art.face = 1
			art.feet = art.location_point("SpawnPoints/MountedResume",art.feet)
			game.book.file.set_value(SAVE_GROUP,PARKED,false)
			game.book.file.set_value(SAVE_GROUP,REMOUNTED,chapter.stage == DEPARTURE)
			Sound.play("moped_ready")
		"Enter shelter":
			chapter._transition(INTERIOR)
			return true
		"Ride onward":
			game._before_exit(chapter._transition.bind(NEXT))
			return true
		_:
			return true # An off-bike player cannot leave Chapter 6 along the road.
	_sync_vehicle(game)
	game.book.save()
	chapter.hud()
	return true
