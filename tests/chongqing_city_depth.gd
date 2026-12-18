extends SceneTree
## Actual campaign entry with eligible prior story flags SEEDED in an empty disposable profile.
## Also validate that every background band uses a native pixel footprint smaller than its near equivalent.
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const DIR := "res://scenes/chapter_09_chongqing/"
const DETAILS := {
	"shibati_lower": ["NorthCourtyardMain","TerraceWallFaces","StairFlights","QuietSideCourtyard","LowerMainTeaShop"],
	"hongyadong_upper": ["CangbaiTimberGallery"], "hongyadong_river": ["JiabinTimberArcade"],
	"jiefangbei": ["NorthDepartmentStore","CrossOfGraniteStreets","LiberationMonument"], "food_lane":["TwoMarketLevels","CoveredServiceCounter","FamilyHotpotEntrance"],
	"yuzhong_roads": ["LinjiangmenEntrance","CangbaiApproachShops","LowerRoadBalustrade"], "jiaochangkou_upper":["MainStationEntry","DownhillSteps"],
	"liziba_viewpoint": ["JialingLookoutRail","LookoutGraniteApron","DeckEntries"]}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	for key in DETAILS:
		var room = load(DIR+"cq_"+key+".tscn").instantiate()
		var env:Node=room.get_node("Environment")
		for id in DETAILS[key]: assert(env.has_node(id),key+"/"+id)
		if key=="shibati_lower":
			assert(env.get_node("SkylineAssets").get_index()<env.get_node("HillstoneBacking").get_index())
			assert(room.get_meta("world_height")==960 and room.get_node("Exits/to_food_lane").position.y>850)
			assert(not env.has_node("BridgeLanterns26"))
		if key=="food_lane": assert(not env.has_node("Pottery"))
		if key=="liziba_viewpoint":
			var rail:TileMapLayer=env.get_node("JialingLookoutRail")
			assert(rail.get_used_rect().end.x*32 < room.get_node("Exits/Stairs").position.x)
		var horizon=env.get_node_or_null("SkylineAssets/Far")
		if horizon:
			for tower in horizon.get_children():
				var tex:Texture2D=tower.texture
				assert(tower.scale==Vector2.ONE and tex.resource_path.get_file().begins_with("far_"))
				var near:Texture2D=load(tex.resource_path.replace("/far_","/"))
				assert(tex.get_height()<near.get_height() and tex.get_width()<near.get_width())
		room.free()
	var book=Book.new()
	book.file.set_value("wuhan_finale","complete",true)
	book.file.set_value(Onward.SECTION,"mountain_photo_trip",true)
	var old:Dictionary=book.records.duplicate(true)
	Onward.go(self,book,9)
	await scene_changed
	await process_frame
	assert(current_scene.campaign and not book.memory_only and current_scene.rail.room_id=="cq_liziba_viewpoint")
	assert(current_scene.rail.space.has_node("Environment/JialingLookoutRail"))
	assert(book.records==old and Onward.number(book)==9)
	# A player who saved on the old lower lane must not spawn inside the
	# rebuilt retaining wall. Existing rehearsal/completion flags survive.
	book.file.set_value("chongqing_food_draft","confirm_levels",true)
	Onward.remember(book,9,{"room":"cq_shibati_lower","spawn":"from_food_lane","view":false,"feet":Vector2(1074,564)})
	Onward.go(self,book,9)
	await scene_changed
	await process_frame
	assert(current_scene.art.room=="cq_shibati_lower")
	assert(current_scene.art.feet==Vector2(1326,890) and current_scene.nav.clear(current_scene.art.feet))
	assert(book.file.get_value("chongqing_food_draft","confirm_levels") and book.records==old)
	print("Chongqing native city layers, eligible campaign entry, and legacy Shibati save recovery with unchanged learning.")
	current_scene.ambience.stop()
	current_scene.queue_free()
	for i in 16: await process_frame
	await create_timer(.50).timeout
	quit()
