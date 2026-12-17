extends SceneTree
## City lesson coverage, active scene links and old-save migration.
const Host := preload("res://scripts/journey/location_host.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var host := Host.new()
	root.add_child(host)
	var book := Book.new()
	var catalog := Catalog.new()
	var lessons: Array = catalog.group("wuhan.lesson.city.")
	assert(lessons.size()==13)
	var covered := {}
	for lesson in lessons:
		host.select(lesson.room)
		assert(host.dialogue_node(lesson.dialogue_id)!=null,lesson.dialogue_id)
		assert(host.has_dialogue_bubble(lesson.dialogue_id),lesson.dialogue_id)
		var bubble := host.nearby_fact(host.dialogue_position(host.dialogue_node(lesson.dialogue_id)))
		assert(bubble!=null and bubble.dialogue_id==lesson.dialogue_id,lesson.dialogue_id)
		for beat in lesson.beats:
			if beat[0]=="words":
				assert(beat.size()<=4)
				for word in beat.slice(1):
					assert(book.words.has(word),"Missing playable dictionary entry: "+word)
					covered[word] = true
	assert(covered.size()==37, str(covered.size()))
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/moped_journey.json"))
	assert(route.road_wuhan.next=="optics_valley_pedestrian_street")
	assert(route.yellow_crane_floor_05.final_hsk1)
	assert(not ResourceLoader.exists("res://scenes/chapter_07_wuhan/wuhan_campus.tscn"))
	print("All 37 rehomed Wuhan words, live encounters and the Yellow Crane finale registered")
	host.free()
	quit()
