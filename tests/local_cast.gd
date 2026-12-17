extends SceneTree
## Editor placements, untouched visitor roles, and runtime crowd binding.
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/local_cast.gd
const Host := preload("res://scripts/journey/location_host.gd")
const Traffic := preload("res://scripts/chapter_01_arrival/arrival_traffic.gd")
const RESIDENTS := preload("res://assets/art/characters/crowds/local_residents.png")
const WALKERS := preload("res://assets/art/characters/crowds/local_walkers.png")
const TRADES := preload("res://assets/art/characters/uniforms/local_trades.png")
const ROOMS := {
	"day_suzhou_market":4, "day_suzhou_information":1, "suzhou_moped_shop":1,
	"hangzhou_station":4, "hangzhou_guesthouse_lane":3, "hangzhou_guesthouse":7,
	"longjing_tea_shop":6, "longjing_tea_village":7,
	"huangshan_rail_arrival":1, "huangshan_lodge":5, "huangshan_clinic":1,
	"jingdezhen_station":2, "ceramics_district":7, "porcelain_workshop":7,
	"porcelain_showroom":5, "jingdezhen_lunch_shop":5, "kiln_courtyard":4,
	"wuhan_station":2, "optics_valley_pedestrian_street":13, "optics_valley_skybridge":5,
	"dream_plaza_ground_floor":11, "dream_plaza_upper_gallery":10, "dream_plaza_food_entertainment":10,
	"cq_jiaochangkou_upper":4, "cq_food_lane":3, "cq_hotpot_shop":3,
	"cq_yuzhong_roads":11, "cq_inn_lobby":1, "cq_bayi_lane":5, "cq_jiefangbei":7
}
const VISITORS := {
	"hangzhou_guesthouse":["photo_guest","returning_guest","tired_guest"],
	"longjing_tea_shop":["tea_guests"], "huangshan_lodge":["hiker"],
	"optics_valley_pedestrian_street":["street_guide","VisitorsByTheDuomo"],
	"optics_valley_skybridge":["viewpoint_visitor"], "ceramics_district":["PorcelainMarketVisitor"],
	"cq_food_lane":["Guide"], "cq_bayi_lane":["Guide"],
	"cq_yuzhong_roads":["CangbaiGuest","Tourist"], "cq_jiefangbei":["Sightseer","Visitor"]
}

func _initialize() -> void:
	call_deferred("_test")

func _cells(sheet: Texture2D, rows: int) -> void:
	var source := sheet.get_image()
	assert(not source.has_mipmaps() and source.get_size()==Vector2i(256,rows*96))
	for y in rows:
		for x in 4:
			var cell := source.get_region(Rect2i(x*64,y*96,64,96))
			assert(cell.get_used_rect().has_area(),"%s empty cell %d,%d"%[sheet.resource_path,x,y])

func _inspect(scene: Node2D, key: String) -> int:
	var names := {}
	for actor in scene.find_children("*","Node2D",true,false):
		if not actor.has_meta("local_resident"):
			continue
		var resident := String(actor.get_meta("local_resident"))
		assert(not resident.is_empty() and not names.has(resident),key+"/"+resident)
		names[resident] = true
		assert(not actor.name.to_lower().contains("guide") and not actor.name.to_lower().contains("tourist") and actor.name!="LinTao")
		if key=="day_suzhou_market":
			var image := actor.get_node(str(actor.name)+"Sprite") as TextureRect
			assert(image.texture.atlas==RESIDENTS and image.texture.region.size==Vector2(64,96))
			assert(image.position+image.size*Vector2(0.5,1)==Vector2.ZERO)
			continue
		var sprite := actor.get_node("Sprite") as Sprite2D
		assert(sprite.region_enabled and sprite.region_rect.size==Vector2(64,96))
		assert(sprite.region_rect.position.posmodv(Vector2(64,96))==Vector2.ZERO)
		assert(Rect2(Vector2.ZERO,sprite.texture.get_size()).encloses(sprite.region_rect))
		if actor.has_meta("crowd_room"):
			assert(sprite.texture is AtlasTexture and sprite.texture.atlas==WALKERS)
			assert(sprite.texture.get_size()==Vector2(256,384))
		else:
			assert(sprite.texture==RESIDENTS)
	for exception in VISITORS.get(key,[]):
		var guest := scene.get_node("NPCs/"+exception)
		assert(not guest.has_meta("local_resident"),key+"/"+exception)
		var sprite := guest.get_node_or_null("Sprite") as Sprite2D
		assert(not sprite or sprite.texture!=RESIDENTS)
	assert(names.size()==ROOMS.get(key,0),key+" "+str(names))
	return names.size()

func _test() -> void:
	_cells(RESIDENTS,42)
	_cells(WALKERS,8*4)
	_cells(TRADES,6*4)
	var locals := 0
	var walkers := 0
	var traffic := Traffic.new()
	var host := Host.new()
	root.add_child(host)
	for key: String in ROOMS.keys()+["night_street","day_pingjiang","west_lake_walk","huangshan_summit","yellow_crane_approach","yuanjiajie_ridge"]:
		if key.begins_with("cq_"):
			var scene := (load("res://scenes/chapter_09_chongqing/"+key+".tscn") as PackedScene).instantiate() as Node2D
			locals += _inspect(scene,key)
			scene.free()
			continue
		host.select(key)
		assert(is_instance_valid(host.current),key)
		locals += _inspect(host.current,key)
		var authored := {}
		for actor in host.crowd_nodes(key):
			if actor.has_meta("local_resident"):
				authored[actor] = actor.get_node("Sprite").texture
		traffic.populate(key,host)
		traffic.advance(.35, Vector2(-300,-200))
		for person in traffic.people:
			if authored.has(person.actor):
				assert(person.look==authored[person.actor] and person.actor.get_node("Sprite").texture==person.look)
				authored.erase(person.actor)
				walkers += 1
			else:
				assert(person.look==traffic.skins[person.actor.get_meta("skin_index",0)])
		assert(authored.is_empty(),key+" lost a walking actor")
		await process_frame
	assert(walkers==16)
	host.queue_free()
	await process_frame
	print("Local cast: %d native roles, %d walkers, %d locations; visitor and attraction exceptions preserved."%[locals,walkers,ROOMS.size()])
	quit()
