extends SceneTree
## Run with a disposable user data directory and PUDONG_TEST=1.
const Book := preload("res://scripts/journey/word_book.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	var catalog := Catalog.new()
	# The catalogue now spans multiple chapters. Check every registered
	# collection rather than pinning the count to the original 47 entries.
	var expected := 0
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Catalog.MANIFEST))
	for source in manifest.sources:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source.path))
		if source.has("nested"):
			for room in data.values():
				expected += room.get(source.nested,[]).size()
		else:
			for collection in source.collections:
				expected += data[collection].size()
	assert(expected>=47 and catalog.entries.size()==expected)
	var book := Book.new()
	assert(book.coverage().total==300)
	book.learn("水")
	assert(book.coverage().introduced==1 and book.coverage().recalled==0)
	var prompt := book.begin_prompt()
	book.grade("水",false,"test",false,prompt)
	book.grade("水",true,"test",false,prompt)
	assert(book.records["水"].hits==0 and book.attempts==1)
	book.grade("水",true,"test",false,book.begin_prompt())
	assert(book.coverage().recalled==1)
	var id := "shanghai.street.0"
	book.complete_encounter(id)
	assert(Book.new().encounter_completed(id))
	var host := Host.new()
	root.add_child(host)
	var cases := {"link_walk":"arrival.encounter.0","pudong_terminal":"arrival.encounter.9","baggage_claim":"arrival.encounter.15","night_street":"shanghai.street.0","day_rail":"shanghai.hongqiao.0","day_pingjiang":"suzhou.day_pingjiang.0","day_suzhou_market":"suzhou.day_suzhou_market.0"}
	for room in cases:
		host.select(room)
		var actor := host.dialogue_node(cases[room])
		assert(actor!=null,room)
		assert(host.has_dialogue_bubble(cases[room]),room)
		var bubble = host.bubble_ids[cases[room]]
		var bubble_before: Vector2 = host.dialogue_position(bubble)
		var before := host.dialogue_position(actor)
		actor.position += Vector2(12,6)
		var bound := host.bind_dialogue([catalog.get_entry(cases[room])])
		assert(bound.size()==1)
		assert(host.dialogue_position(actor)==before+Vector2(12,6))
		assert(host.dialogue_position(bubble)==bubble_before+Vector2(12,6))
		var previous := actor.position
		actor.position -= Vector2(12,6)
		assert(actor.position!=previous)
	host.select("day_rail")
	assert(host.crowd_nodes("day_rail").size()==16)
	host.select("pudong_terminal")
	assert(host.crowd_nodes("terminal").size()==8)
	assert(host.dialogue_node("boss.S08")!=null)
	assert(host.nearby_object_bubble("S02",Vector2(62,219))==null)
	assert(host.nearby_object_bubble("S02-water",Vector2(62,219))==null)
	var object = host.nearby_object_bubble("S02-water",Vector2(1634,220))
	assert(object!=null and object.vocabulary_word=="椅子")
	object.position.x += 100
	assert(host.nearby_object_bubble("S02-water",Vector2(1634,220))==null)
	assert(host.nearby_object_bubble("S02-water",Vector2(1734,220))==object)
	host.free()
	print("NPC catalogue, native placement and learning progress smoke test passed")
	quit()
