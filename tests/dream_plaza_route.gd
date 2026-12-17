extends SceneTree
## Retire the snow-park stage without stranding existing saves or words.
const Host := preload("res://scripts/journey/location_host.gd")
const FOOD := "dream_plaza_food_entertainment"
const SNOW := "dream_plaza_snow_leisure"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/moped_journey.json"))
	assert(not route.has(SNOW))
	var migration := FileAccess.get_file_as_string("res://scripts/journey/chapter_route.gd")
	assert(migration.contains('"dream_plaza_snow_leisure":"dream_plaza_food_entertainment"'))
	assert(route["dream_plaza_ground_floor"].next=="dream_plaza_upper_gallery")
	assert(route["dream_plaza_upper_gallery"].next==FOOD)
	assert(route[FOOD].next=="yellow_crane_approach" and route[FOOD].marker=="Exits/ToRiver")
	var host := Host.new()
	root.add_child(host)
	host.select(FOOD)
	var exit := host.current.get_node("Exits/ToRiver")
	assert(exit.get_meta("destination")=="yellow_crane_approach")
	assert(host.dialogue_node("wuhan.lesson.city.08")!=null)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_07_wuhan/city_lessons.json"))
	for book in data.encounters:
		if book.dialogue_id=="wuhan.lesson.city.08":
			assert(book.room==FOOD and book.beats[1].slice(1)==["读","读书","写"])
	host.select("yellow_crane_approach")
	assert(host.current.get_node("Exits/Previous").get_meta("destination")==FOOD)
	host.queue_free()
	await process_frame
	print("Dream Plaza uses three connected areas, postcard recall and the straight river exit; old saves redirect.")
	quit()
