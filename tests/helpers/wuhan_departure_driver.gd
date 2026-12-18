extends RefCounted
## Follow the actual backward stair thresholds, collect the moped, and reach the bridge.
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")

static func reach_bridge(game,phone:bool=false) -> void:
	assert(game.chapter.Onward.departing(game.book))
	for expected in ["yellow_crane_floor_04","yellow_crane_floor_03","yellow_crane_floor_02","yellow_crane_floor_01","yellow_crane_approach","wuhan_moped_departure"]:
		var goal:Vector2 = game.art.location_point("Exits/Previous",Vector2.INF)
		assert(goal.is_finite(),game.chapter.stage)
		assert(Drive.move_to(game,goal,phone),game.chapter.stage)
		if not game.fade.busy:assert(Drive.press(game,phone),game.chapter.stage)
		await game.get_tree().create_timer(.70).timeout
		assert(game.chapter.stage==expected,str([game.chapter.stage,expected]))
	assert(not game.art.riding_moped)
	assert(Drive.move_to(game,game.art.location_point("Objectives/ParkMoped",Vector2.INF),phone))
	assert(Drive.press(game,phone) and game.art.riding_moped)
	assert(game.book.file.get_value("onward_journey","departure_mounted",false))
	assert(Drive.move_to(game,game.art.location_point("SpawnPoints/Arrival",Vector2.INF),phone))
	assert(Drive.press(game,phone))
	assert(is_instance_valid(game.chapter.station_arrival_view))

static func reach_park(game,phone:bool=false) -> void:
	assert(game.chapter.stage=="road_hunan" and game.art.riding_moped)
	assert(Drive.move_to(game,game.art.location_point("Objectives/Next",Vector2.INF),phone))
	assert(Drive.press(game,phone))
