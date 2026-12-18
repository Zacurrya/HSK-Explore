extends SceneTree
## Actual campaign entry with eligible prior story flags SEEDED in an empty disposable profile.
## Also validate that every background band uses a native pixel footprint smaller than its near equivalent.
const Onward := preload("res://scripts/journey/beyond_wuhan.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const DIR := "res://scenes/chapter_09_chongqing/"
const DETAILS := {
	"shibati_lower": ["HomesAboveUpperStairs","CourtyardOnFirstLanding","FaceBelowUpperTerrace","FaceBelowTeaTerrace","LowerMarketWorkshops"],
	"hongyadong_upper": ["CangbaiTimberGallery"], "hongyadong_river": ["JiabinTimberArcade"],
	"jiefangbei": ["MinquanRetailPodium","LiberationMonument"], "food_lane":["CoveredTeaCounter"],
	"yuzhong_roads": ["CourtBehindStationCanopy","MarketEave1472"], "jiaochangkou_upper":["HomesAboveStation"],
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
			assert(env.get_node("HomesAboveUpperStairs").get_index()<env.get_node("PaintedHillside").get_index())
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
	print("Eight connected Chongqing maps have grounded architecture, native skyline depth, unobstructed Liziba exits, and the real eligible campaign entry with no unearned learning.")
	quit()
