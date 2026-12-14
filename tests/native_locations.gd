extends SceneTree
## Headless smoke test: all checked-in recipes resolve to actual PackedScene roots.
const Host := preload("res://scripts/world/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/editor_location_recipes.json"))
	recipes.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/editor_transit_location_recipes.json")))
	var errors := 0
	for key in recipes:
		var path := "res://scenes/world/locations/"+str(key)+".tscn"
		var packed := load(path) as PackedScene
		if packed == null:
			push_error("Could not load "+path)
			errors += 1
			continue
		var place := packed.instantiate() as Node2D
		if place == null or not place.has_node("Environment") or not place.has_node("SpawnPoints") or not place.has_node("Objectives"):
			push_error("Invalid native location "+path)
			errors += 1
		if place != null:
			place.free()
	var host := Host.new()
	root.add_child(host)
	host.select("hotel_lobby")
	assert(host.has_chunk("hotel_reception"))
	assert(host.current.has_node("Environment/Receptionist"))
	assert(host.current.has_node("Environment/ReceptionDesk"))
	var receptionist := host.current.get_node("Environment/Receptionist") as Node2D
	assert(receptionist.position==Vector2(320,153))
	host.select("S05")
	assert(host.current_key=="baggage_claim")
	assert(host.baggage_rect(0).size==Vector2(252,84))
	var belt := host.current.get_node("Environment/BaggageLayout/Carousel1") as TextureRect
	belt.position.x += 16
	assert(host.baggage_rect(0).get_center().x==176)
	host.select("convenience_store")
	assert(host.collision_rects().size()==4)
	host.select("day_pingjiang")
	assert(host.current.has_node("NPCs/Local_0"))
	host.select("S02")
	assert(host.current.has_node("Environment/pudong_gate"))
	assert(host.current.has_node("Environment/pudong_customs"))
	host.select("day_train","west_train")
	assert(host.current_key=="day_train_west")
	host.free()
	print("Native location load test: ",recipes.size()," scenes, ",errors," load failures.")
	quit(0 if errors==0 else 1)
