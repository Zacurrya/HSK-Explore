extends Node2D
## Loads the authored location as an actual child scene. Static transforms belong to the scene.
const GREYBOX_CHAPTERS := {
  "arrival_donghe": "chapter_04_hangzhou",
  "arrival_tangkou": "chapter_05_huangshan",
  "arrival_kiln_lane": "chapter_06_jingdezhen",
  "road_hunan": "chapter_08_zhangjiajie",
  "arrival_forest_gate": "chapter_08_zhangjiajie",
  "arrival_liziba": "chapter_09_chongqing",
  "hangzhou_station": "chapter_04_hangzhou",
  "hangzhou_guesthouse_lane": "chapter_04_hangzhou",
  "hangzhou_guesthouse": "chapter_04_hangzhou",
  "west_lake_walk": "chapter_04_hangzhou",
  "longjing_tea_village": "chapter_04_hangzhou",
  "longjing_tea_shop": "chapter_04_hangzhou",
  "huangshan_rail_arrival": "chapter_05_huangshan",
  "road_river_descent": "chapter_05_huangshan",
  "huangshan_lodge": "chapter_05_huangshan",
  "huangshan_trailhead": "chapter_05_huangshan",
  "huangshan_shelter": "chapter_05_huangshan",
  "huangshan_clinic": "chapter_05_huangshan",
  "huangshan_summit": "chapter_05_huangshan",
  "jingdezhen_station": "chapter_06_jingdezhen",
  "jingdezhen_rain_interior": "chapter_06_jingdezhen",
  "potters_room": "chapter_06_jingdezhen",
  "ceramics_district": "chapter_06_jingdezhen",
  "porcelain_workshop": "chapter_06_jingdezhen",
  "porcelain_showroom": "chapter_06_jingdezhen",
  "jingdezhen_lunch_shop": "chapter_06_jingdezhen",
  "kiln_courtyard": "chapter_06_jingdezhen",
  "wuhan_station": "chapter_07_wuhan",
  "yellow_crane_approach": "chapter_07_wuhan",
  "yellow_crane_floor_01": "chapter_07_wuhan",
  "yellow_crane_floor_02": "chapter_07_wuhan",
  "yellow_crane_floor_03": "chapter_07_wuhan",
  "yellow_crane_floor_04": "chapter_07_wuhan",
  "yellow_crane_floor_05": "chapter_07_wuhan",
  "dream_plaza_ground_floor": "chapter_07_wuhan",
  "dream_plaza_upper_gallery": "chapter_07_wuhan",
  "dream_plaza_food_entertainment": "chapter_07_wuhan",
  "optics_valley_pedestrian_street": "chapter_07_wuhan",
  "optics_valley_skybridge": "chapter_07_wuhan"
}
const DIRECTORY := "res://scenes/"
const Reach := preload("res://scripts/journey/interaction_reach.gd")
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
const ExpressWindow := preload("res://scripts/chapter_03_suzhou/express_window.gd")
static func scene_path(key: String) -> String:
	if key in ["wulingyuan_south_gate", "golden_whip_stream", "shuirao_simen", "bailong_station", "yuanjiajie_ridge", "tianmen_ladder"]:
		return DIRECTORY+"chapter_08_zhangjiajie/"+key+".tscn"
	if key in ["suzhou_moped_shop","road_hangzhou","road_huangshan","road_jingdezhen","road_wuhan"]:
		return DIRECTORY+"shared/road_stops/"+key+".tscn"
	if GREYBOX_CHAPTERS.has(key):
		return DIRECTORY+String(GREYBOX_CHAPTERS[key])+"/"+key+".tscn"
	var chapter := "chapter_02_shanghai"
	if key.begins_with("day_suzhou") or key in ["day_pingjiang","day_station_rank","day_express","day_express_vestibule","day_express_dining","day_canal"]:
		chapter = "chapter_03_suzhou"
	elif key.begins_with("S09") or key.begins_with("pudong") or key.begins_with("link") or key.begins_with("maglev") or key in ["immigration","baggage_claim","day_welcome","day_documents","day_claim","day_balcony","nanjing_road_exit"]:
		chapter = "chapter_01_arrival"
	# Continuous terminal sections are subassemblies, not transition destinations.
	var folder := chapter+"/"
	if key in ["pudong_gate","pudong_corridor","pudong_rest_area","pudong_information","pudong_baggage_passage","pudong_customs","pudong_rail_link","link_walk_section_0","link_walk_section_1","link_walk_section_2"]:
		folder += "parts/"
	var basename: String = SCENE_FILES.get(key,key)
	return DIRECTORY+folder+basename+".tscn"

## Stable curriculum/room keys are independent of descriptive scene filenames.
const SCENE_FILES := {
	"S09-metro":"longyang_road_platform",
	"S09-line2-approach":"longyang_maglev_transfer",
	"S09-nanjing-platform":"east_nanjing_line2_arrival",
	"S09-line2-platform":"longyang_line2_boarding",
	"S09-exit":"east_nanjing_road_exit",
	"day_exit_exit":"line_10_exit",
	"day_hall_normal":"line_10_concourse",
	"day_platform_normal":"line_10_platform",
	"day_station_rank":"suzhou_south_square",
	"day_express_vestibule":"express_vestibule",
	"day_express_dining":"express_dining"
}

const KoiSwim := preload("res://scripts/chapter_03_suzhou/koi_swim.gd")
const ALIASES := {"S03":"immigration","S05":"baggage_claim","S09-night-street":"night_street","S09-hotel":"hotel_exterior","S09-curb":"nanjing_road_exit","S02":"pudong_terminal","S02-water":"pudong_terminal","S04":"pudong_terminal","S07":"pudong_terminal","S08":"pudong_terminal","customs":"pudong_terminal","corridor":"pudong_terminal"}
var required_actor: Node2D
var current: Node2D
var depth_traveller: Node2D
var current_key := ""
var chunks := PackedStringArray()
const Dialogue := preload("res://scripts/journey/dialogue_catalog.gd")
const InteractionBubble := preload("res://scripts/journey/interaction_bubble.gd")
var interaction_bubbles: Array[InteractionBubble] = []
var bubble_ids: Dictionary = {}
var pedestrian_sprites: Array[Sprite2D] = []

func select(room: String, stage: String = "") -> void:
	var key: String = ALIASES.get(room, room)
	if room in ["day_hall","day_platform","day_exit"]:
		key += "_exit" if room=="day_exit" else "_normal"
	elif room=="day_train":
		key += "_west" if stage=="west_train" else "_normal"
	if current_key==key:
		return
	current_key = key
	if is_instance_valid(current):
		remove_child(current)
		current.queue_free()
	current = null
	chunks.clear()
	interaction_bubbles.clear()
	bubble_ids.clear()
	pedestrian_sprites.clear()
	depth_traveller = null
	if key.is_empty():
		return
	var path := scene_path(key)
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	current = packed.instantiate() as Node2D
	add_child(current)
	depth_traveller = current.find_child("DepthTraveller",true,false) as Node2D
	chunks = current.get_meta("native_chunks",PackedStringArray())
	for node in current.find_children("*","Node2D",true,false):
		if node is InteractionBubble and not node.get_meta("manual_prompt",false):
			var bubble := node as InteractionBubble
			interaction_bubbles.append(bubble)
			if not bubble.dialogue_id.is_empty():
				bubble_ids[bubble.dialogue_id] = bubble

	# Collect real actors, not dialogue-only markers, doors or ambient props.
	for group in current.find_children("NPCs","Node2D",true,false):
		for actor in group.get_children():
			if actor.has_meta("crowd_room") or not actor.get_meta("pedestrian_solid",true):
				continue
			var sprite := actor.get_node_or_null("Sprite") as Sprite2D
			if sprite != null:
				pedestrian_sprites.append(sprite)

func standing_footing(at: Vector2) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if not visible or not is_instance_valid(current):
		return boxes
	var world_offset := Vector2(float(current.get_meta("world_origin_x",0)),0)
	for sprite in pedestrian_sprites:
		if not sprite.is_visible_in_tree() or sprite.texture==null or sprite.modulate.a<.1:
			continue
		var frame := sprite.get_rect()
		var ground := current.to_local(sprite.to_global(Vector2(frame.get_center().x,frame.end.y)))+world_offset
		# Long scene strips need only nearby footing. The anchor comes from
		# the feet on-screen, including deliberately offset authored sprites.
		if ground.distance_squared_to(at)>768.0*768.0:
			continue
		var width := frame.size.x*sprite.global_scale.abs().x
		boxes.append(Footing.box(ground,Vector2(clampf(width*.37+3,13,23),8)))
	return boxes


func has_chunk(key: String) -> bool:
	return is_instance_valid(current) and key in chunks

func point(path: String, fallback: Vector2) -> Vector2:
	if not is_instance_valid(current):
		return fallback
	var marker := current.get_node_or_null(path) as Marker2D
	if marker == null:
		marker = current.get_node_or_null("Environment/Expansion/"+path) as Marker2D
	# Older recipes uniquified names across groups, even though Godot only requires
	# sibling names to be unique. Honour those authored objective markers too.
	if marker == null and path.begins_with("Objectives/"):
		var key := path.trim_prefix("Objectives/")
		if current.has_node("SpawnPoints/"+key):
			marker = current.get_node_or_null(path+"_2") as Marker2D
	if marker == null:
		return fallback
	return current.to_local(marker.global_position)+Vector2(float(current.get_meta("world_origin_x",0)),0)

func hotel_street_stage() -> Node2D:
	return current.get_node_or_null("Environment/StreetDistrict") if has_chunk("native_hotel_street") else null

func sync_camera(art) -> void:
	select(art.room,art.day.stage)
	visible = is_instance_valid(current) and not ((art.descending and art.room!="day_balcony") or art.desk or art.taxi_ride or (art.ride>=0 and not art.maglev_rolling_on_platform()))
	if not visible:
		return
	sync_story_actors(art)
	var lane_traffic := current.get_node_or_null("Environment/CycleLaneTraffic")
	if lane_traffic != null:
		lane_traffic.priority_position = art.feet - Vector2(float(current.get_meta("world_origin_x", 0)), 0)
	sync_interaction_bubbles(art)
	var origin := float(current.get_meta("world_origin_x",0))
	var horizontal: bool = current.get_meta("scroll_x",true)
	position = Vector2(origin-art.scroll() if horizontal else 0.0,-art.vertical_scroll())
	if is_instance_valid(depth_traveller):
		depth_traveller.track(art,origin)
	var hotel_street := hotel_street_stage()
	if hotel_street != null:
		hotel_street.track(-position,art.feet)
	if has_chunk("maglev_platform") or current_key in ["day_rail_platform","day_suzhou_station"]:
		var rolling_stock := current.get_node_or_null("Environment/RollingStock")
		if rolling_stock != null:
			rolling_stock.track_map(-position)
			if has_chunk("maglev_platform"):
				var train := rolling_stock.get_node("Render/Maglev") as Node3D
				train.position.x = art.maglev_platform_shift()/24.0
				# The Train Door is a mesh in section 2, not a platform overlay.
				var door := train.get_node("Section2/DepartureDoor") as MeshInstance3D
				door.visible = art.ride>=0.0
				var open_fraction := 1.0-smoothstep(0.0,0.18,art.ride)
				door.position.x = -2.25*open_fraction if door.visible else 0.0
				door.position.z = -.24*open_fraction if door.visible else 0.0
	if has_chunk("native_terminal_strip"):
		var jet := current.get_node_or_null("Environment/pudong_corridor/Environment/ApronJet") as TextureRect
		if jet != null:
			# The authored size and height stay fixed; only the aircraft motion changes.
			var x := roundf(fposmod(art.elapsed*34,802))-158
			if not jet.has_meta("base_size"):
				jet.set_meta("base_size",jet.size)
				jet.texture = jet.texture.duplicate()
			var base_size: Vector2 = jet.get_meta("base_size")
			var left := maxf(0,-x)
			var width := minf(base_size.x-left,640-x-left)
			jet.visible = width>0
			if width>0:
				var crop := jet.texture as AtlasTexture
				jet.position.x = x+left
				jet.size.x = width
				if crop != null:
					crop.region = Rect2(left*304/base_size.x,0,width*304/base_size.x,126)
	if has_chunk("native_metro") and art.room=="day_train":
		var pillars := current.get_node_or_null("Environment/MovingPillars") as Node2D
		if pillars != null:
			pillars.position.x = -int(fposmod((art.elapsed-art.day.started)*130,160))
	if has_chunk("native_express"):
		var elapsed: float = art.elapsed-(art.express_started if art.express_started>=0.0 else art.day.started)
		var index := 0
		for child in current.get_node("Environment").get_children():
			if child.name.begins_with("ExpressWindow") and child is TextureRect:
				var window := child as TextureRect
				var t := window.texture as AtlasTexture
				if t == null:
					continue
				if not window.has_meta("animated"):
					t = t.duplicate() as AtlasTexture
					window.texture = t
					window.set_meta("animated",true)
				t.region = ExpressWindow.region(elapsed, index)
				index += 1
	if has_chunk("native_shop_clerk"):
		art.shop.set_obstacles(collision_rects())
	if has_chunk("native_hongqiao") and art.room=="day_rail":
		art.hongqiao.blocks.assign(collision_rects())
	if has_chunk("native_hotel_state"):
		_sync_hotel(art)
	if has_chunk("native_pingjiang_full"):
		var district_view := current.get_node_or_null("Environment/DistrictView")
		if district_view != null:
			district_view.track_sampans(art.elapsed)
			district_view.track_camera(-position)
		var motion := current.get_node_or_null("Environment/CanalMotion") as Node2D
		if motion != null and not motion.has_meta("connected"):
			motion.draw.connect(_draw_canal.bind(motion,art))
			motion.set_meta("connected",true)
		if motion != null:
			motion.queue_redraw()
		var tick := int(art.elapsed*5)
		for child in current.get_node("Environment").get_children():
			if child is TextureRect and child.name.begins_with("Water"):
				var water := child as TextureRect
				var crop := water.texture as AtlasTexture
				if crop == null:
					continue
				if not water.has_meta("animated"):
					crop = crop.duplicate() as AtlasTexture
					water.texture = crop
					water.set_meta("animated",true)
				var phase := int(water.position.y/96) if water.position.y>=544 else int(water.position.x/128)
				var frame_width := mini(128,roundi(water.size.x))
				crop.region = Rect2(128*((tick+phase)%4)+(128-frame_width),64,frame_width,96)

func collision_rects() -> Array[Rect2]:
	return region_rects("Collisions")

func region_rects(group: String) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if not is_instance_valid(current) or not current.has_node(group):
		return boxes
	for body in current.get_node(group).get_children():
		var shape := body.get_node_or_null("Shape") as CollisionShape2D
		if shape == null or shape.disabled or not shape.shape is RectangleShape2D:
			continue
		var size: Vector2 = (shape.shape as RectangleShape2D).size * shape.global_scale.abs()
		var center := current.to_local(shape.global_position)
		boxes.append(Rect2(center-size*0.5,size))
	return boxes

func sync_locals(layout: Dictionary) -> void:
	if not has_chunk("native_market_locals"):
		return
	# Keep the existing authored content, but refresh coordinates from scene actors.
	var locals := bind_dialogue(layout.get("locals",[]))
	layout.locals = locals
	if current_key=="day_suzhou_market":
		var tables := []
		for child in current.get_node("Environment").get_children():
			if child.name.begins_with("DiningTable") and child is Control:
				tables.append([child.position.x,child.position.y])
		layout.tables = tables

func _draw_canal(canvas: Node2D, art) -> void:
	var t: float = art.elapsed
	var map: Dictionary = art.day.walks.rooms["day_pingjiang"]
	for i in 12:
		KoiSwim.paint(canvas,Vector2(int(map.bridges[i%3])+roundi(124+48*sin(t*.55+i*3)),roundi(345+34*sin(t*.85+i))),t,i,cos(t*.55+i*3)>=0.0)
	for i in 6:
		KoiSwim.paint(canvas,Vector2(656+i*28,550+int(fposmod(t*20+i*137,735))),t,i+12,i%2==0)

# Native fixture geometry is also the source for the existing movement solver.
func baggage_rect(index: int) -> Rect2:
	var center := Vector2(160+320*(index%2),105+180*int(index/2))
	var fallback := Rect2(center-Vector2(126,42),Vector2(252,84))
	if not is_instance_valid(current):
		return fallback
	var layout_path := "Environment/BaggageLayout"
	if current_key=="pudong_terminal":
		layout_path = "Environment/pudong_baggage_passage/Environment/BaggageHall/Environment/BaggageLayout"
	var layout := current.get_node_or_null(layout_path) as Node2D
	if layout == null:
		return fallback
	var carousel := layout.get_node_or_null("Carousel"+str(index+1)) as TextureRect
	if carousel == null:
		return Rect2()
	return Rect2(layout.to_local(carousel.global_position),carousel.size*carousel.scale.abs())

func _sync_hotel(art) -> void:
	var window := current.get_node_or_null("Environment/WindowView") as TextureRect
	if window != null and window.texture is AtlasTexture:
		var window_atlas := window.texture as AtlasTexture
		if not window.has_meta("night_atlas"):
			window_atlas = window_atlas.duplicate() as AtlasTexture
			# Normalise the original reference crop only if it is the default recipe.
			if window_atlas.atlas.resource_path=="res://assets/art/backgrounds/hotel_guest.png" and window_atlas.region==Rect2(108,15,149,126):
				var factor := window_atlas.atlas.get_size()/Vector2(640,360)
				window_atlas.region = Rect2(Vector2(108,15)*factor,Vector2(149,126)*factor)
			window.set_meta("night_atlas",window_atlas)
			window.texture = window_atlas
		var night := window.get_meta("night_atlas") as AtlasTexture
		var morning: Texture2D = preload("res://assets/art/backgrounds/hotel_morning.png")
		if art.day.stage=="wake":
			if (window.texture as AtlasTexture).atlas != morning:
				var day_atlas := night.duplicate() as AtlasTexture
				day_atlas.atlas = morning
				var factor := morning.get_size()/night.atlas.get_size()
				day_atlas.region = Rect2(night.region.position*factor,night.region.size*factor)
				window.texture = day_atlas
		elif window.texture != night:
			window.texture = night
	var minibar := current.get_node_or_null("Environment/Minibar") as TextureRect
	if minibar != null and minibar.texture is AtlasTexture:
		var minibar_atlas := minibar.texture as AtlasTexture
		var region := Rect2(48 if art.minibar_open else 0,0,48,56)
		if minibar_atlas.region != region:
			minibar_atlas = minibar_atlas.duplicate() as AtlasTexture
			minibar_atlas.region = region
			minibar.texture = minibar_atlas

# Dialogue identity and feet position come from authored nodes, not the JSON layout.
func dialogue_node(id: String) -> Node2D:
	if not is_instance_valid(current) or id.is_empty():
		return null
	var actor := _find_dialogue_node(current,id)
	if actor != null:
		return actor
	var bubble = bubble_ids.get(id)
	return bubble.get_parent() as Node2D if is_instance_valid(bubble) else null

func _find_dialogue_node(node: Node, id: String) -> Node2D:
	if node is Node2D and node.get_meta("dialogue_id","")==id:
		return node
	for child in node.get_children():
		var found := _find_dialogue_node(child,id)
		if found != null:
			return found
	return null

func dialogue_position(node: Node2D) -> Vector2:
	return current.to_local(node.global_position)+Vector2(float(current.get_meta("world_origin_x",0)),0)

func bind_dialogue(items: Array, skins: Array = []) -> Array:
	var bound: Array = []
	for item in items:
		var actor := dialogue_node(item.get("dialogue_id",""))
		if actor == null:
			continue
		var copy: Dictionary = item.duplicate(true)
		var at := dialogue_position(actor)
		var zone := int({"Lounge":1,"Forms":2,"S02-water":2,"S03":3,"S04":3,"S05":4,"S06":4,"S06-exit":4,"customs":5,"S07":6,"S08":6}.get(copy.get("section",""),0))
		copy.x = at.x-zone*640
		copy.y = at.y
		copy.native_actor = actor.get_meta("native_dialogue_sprite",false)
		var talk = bubble_ids.get(item.get("dialogue_id",""))
		if is_instance_valid(talk):copy.reach_radius = talk.interaction_radius
		var index := int(actor.get_meta("skin_index",-1))
		var sprite := actor.get_node_or_null("Sprite") as Sprite2D
		if sprite != null and index>=0 and index<skins.size():
			sprite.texture = skins[index]
			sprite.region_rect = Rect2(0,0,64,96)
			var width := 40.0 if copy.get("section","")=="S09-night-street" else 38.0
			sprite.scale = Vector2.ONE*(width/64.0)
		bound.append(copy)
	return bound

func crowd_nodes(room: String) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not is_instance_valid(current):
		return result
	var group := current.get_node_or_null("NPCs")
	if group == null:
		return result
	for node in group.get_children():
		if node is Node2D and node.has_meta("crowd_room"):
			node.visible = node.get_meta("crowd_room")==room
			if node.visible:
				result.append(node)
	return result

func crowd_route(actor: Node2D) -> PackedVector2Array:
	var result := PackedVector2Array()
	var origin := float(current.get_meta("world_origin_x",0))
	for point in actor.get_meta("route",PackedVector2Array()):
		result.append(point+Vector2(origin,0))
	return result

func set_actor_sheet(actor: Node2D, sheet: Texture2D, width: float, face: int = 0, frame: int = 0) -> void:
	var sprite := actor.get_node_or_null("Sprite") as Sprite2D
	if sprite == null or sheet == null:
		return
	sprite.texture = sheet
	sprite.scale = Vector2.ONE*(width/64.0)
	sprite.position.y = -width*.75
	sprite.region_rect = Rect2(face*64,frame*96,64,96)

func sync_story_actors(art) -> void:
	if not is_instance_valid(current):
		return
	var group := current.get_node_or_null("NPCs")
	if group == null:
		return
	for actor in group.get_children():
		if not actor is Node2D:
			continue
		if actor.has_meta("story_local"):
			var index: int = actor.get_meta("skin_index")
			if index<art.traffic.skins.size():
				var width: float = 40.0*art.street_scale(art.day.local_at.y) if art.room=="day_street" else 40.0
				var origin := float(current.get_meta("world_origin_x",0))
				actor.global_position = current.to_global(art.day.local_at-Vector2(origin,0))
				set_actor_sheet(actor,art.traffic.skins[index],width,1,int((art.elapsed-art.day.started)*10)%4 if art.day.approaching else 0)
		elif actor.has_meta("immigration_guest"):
			var index: int = actor.get_meta("immigration_guest")
			if index<art.traffic.immigration_guests.size():
				set_actor_sheet(actor,art.traffic.immigration_guests[index],34,2)
		elif actor.has_meta("animated_attendant"):
			actor.visible = art.room=="S02"
			var origin := float(current.get_meta("world_origin_x",0))
			actor.global_position = current.to_global(art.attendant_feet-Vector2(origin,0))
		elif actor.has_meta("boss_actor"):
			actor.visible = not art.boss.is_empty() and String(actor.get_meta("dialogue_id"))=="boss."+String(art.boss.get("source",""))

func has_dialogue_bubble(id: String) -> bool:
	return bubble_ids.has(id)

func has_object_bubble(room: String) -> bool:
	for bubble in interaction_bubbles:
		if not String(bubble.vocabulary_word).is_empty() and bubble.applies_to(room):
			return true
	return false

func nearby_object_bubble(room: String, feet: Vector2) -> InteractionBubble:
	var nearest: InteractionBubble = null
	var distance := INF
	for bubble in interaction_bubbles:
		if String(bubble.vocabulary_word).is_empty() or not bubble.applies_to(room):
			continue
		var anchor := dialogue_position(bubble)+Vector2(bubble.interaction_offset)
		var gap := Reach.point(feet,anchor,bubble.interaction_radius)
		if gap<distance:
			nearest = bubble
			distance = gap
	return nearest

func sync_interaction_bubbles(art) -> void:
	var nearby: Dictionary = {}
	for i in art.encounters.size():
		var item: Dictionary = art.encounters[i]
		var id: String = item.get("dialogue_id","")
		nearby[id] = [item.get("type","white"),i==art.active_encounter]
	if art.room=="day_rail":
		for item in art.hongqiao.visitors:
			nearby[item.dialogue_id] = ["blue",art.feet.distance_to(Vector2(item.x,item.y))<52]
	if art.room in art.day.walks.rooms:
		for item in art.day.walks.layout.get("locals",[]):
			nearby[item.dialogue_id] = ["blue",art.feet.distance_to(Vector2(item.x,item.y))<43]
	for bubble in interaction_bubbles:
		var id: String = bubble.dialogue_id
		if is_instance_valid(required_actor) and bubble.get_parent()==required_actor:
			if not bubble.has_meta("resident_prior_kind"):bubble.set_meta("resident_prior_kind",bubble.kind)
			bubble.set_prompt(art.show_prompts and art.feet.distance_to(dialogue_position(required_actor))<460,true,"orange")
			continue
		# A promoted optional bubble reverts to its authored appearance once this turn ends.
		if bubble.has_meta("resident_prior_kind"):
			bubble.kind = bubble.get_meta("resident_prior_kind")
			bubble.remove_meta("resident_prior_kind")
		# Draft markers remain visible to designers; in play only advertise
		# registered dialogue or real story anchors, never an inert orange prompt.
		if current.get_meta("greybox",false) and bubble.has_meta("draft_encounter_ids") and not id.contains(".fact.") and not Dialogue.is_resident_lesson(id) and bubble.story_stage.is_empty():
			bubble.set_prompt(false)
			continue
		if not String(bubble.vocabulary_word).is_empty():
			# Keep the editable vocabulary hit anchor; show its verb in the HUD only.
			bubble.set_prompt(false)
		elif not bubble.story_stage.is_empty():
			bubble.set_prompt(art.show_prompts and art.story_npc and art.day.stage==bubble.story_stage and art.boss.is_empty() and absf(art.feet.x-dialogue_position(bubble).x)<470,true,"orange")
		elif not bubble.story_room.is_empty():
			bubble.set_prompt(art.show_prompts and art.story_npc and art.marker>0 and bubble.story_room==art.room and art.boss.is_empty() and absf(art.feet.x-dialogue_position(bubble).x)<470,true,"orange")
		elif id.contains(".fact.") or Dialogue.is_resident_lesson(id):
			var anchor := dialogue_position(bubble)+Vector2(bubble.interaction_offset)
			var distance: float = art.feet.distance_to(anchor)
			var kind := bubble.kind if Dialogue.is_resident_lesson(id) else "white"
			bubble.set_prompt(art.show_prompts and bubble.applies_to(art.room) and distance < 150,distance < float(bubble.interaction_radius),"blue" if bubble.get_meta("optional_recall",false) else kind)
		elif id.begins_with("boss."):
			bubble.set_prompt(art.show_prompts and not art.boss.is_empty() and id=="boss."+String(art.boss.get("source","")),true,"orange")
		elif nearby.has(id):
			var entry: Array = nearby[id]
			var at := dialogue_position(bubble)
			var in_range := absf(at.x-art.feet.x)<380
			if art.room=="S05":
				in_range = at.distance_to(art.feet)<160
			bubble.set_prompt(art.show_prompts and in_range,entry[1],entry[0])
		else:
			bubble.set_prompt(false)

func story_bubble(room: String, stage := "") -> InteractionBubble:
	for bubble in interaction_bubbles:
		if not stage.is_empty() and bubble.story_stage==stage and bubble.applies_to(room):
			return bubble
	for bubble in interaction_bubbles:
		if bubble.story_stage.is_empty() and bubble.story_room==room and bubble.applies_to(room):
			return bubble
	return null

func authored_world_size() -> Vector2:
	if not is_instance_valid(current) or not current.has_meta("world_width"):
		return Vector2.ZERO
	return Vector2(float(current.get_meta("world_width")),float(current.get_meta("world_height",360)))

func authored_collisions() -> Array[Rect2]:
	var boxes := region_rects("Collisions")
	if not is_instance_valid(current):
		return boxes
	boxes.append_array(region_rects("Environment/Expansion/Collisions"))
	for path in current.get_meta("collision_parts",PackedStringArray()):
		boxes.append_array(region_rects(path))
	return boxes

func nearby_fact(feet: Vector2) -> InteractionBubble:
	var selected: InteractionBubble
	var best := INF
	for bubble in interaction_bubbles:
		if not bubble.dialogue_id.contains(".fact.") and not Dialogue.is_resident_lesson(bubble.dialogue_id):
			continue
		var distance := Reach.point(feet,dialogue_position(bubble)+bubble.interaction_offset,bubble.interaction_radius)
		if distance < best:
			selected = bubble
			best = distance
	return selected

## Click routes are derived from native authored rectangles, not duplicated maps.
## Opt-in for larger Shanghai locations with winding walking routes.
func uses_native_click_navigation() -> bool:
	return is_instance_valid(current) and (current.get_meta("native_click_navigation",false) or current.get_meta("greybox",false))

func authored_walk_top() -> float:
	return 35.0 if is_instance_valid(current) and (current.get_meta("greybox",false) or current.get_meta("native_region",false)) else 213.0

# A click on a foot box normally ends just behind a resident's head. Actors
# can opt in to an authored place to stand instead. It still goes through
# the same path solver, so this cannot move the player through a blocker.
func _talking_position(target: Vector2) -> Vector2:
	var residents := current.get_node_or_null("NPCs")
	if residents:
		for actor in residents.get_children():
			if actor is Node2D and actor.has_meta("talk_offset"):
				if Rect2(actor.position-Vector2(16,50),Vector2(32,55)).has_point(target):
					return actor.position+Vector2(actor.get_meta("talk_offset"))
	return target

func authored_walk_path(feet: Vector2, target: Vector2, people: Array[Rect2] = []) -> PackedVector2Array:
	if not uses_native_click_navigation():
		return PackedVector2Array()
	var size := authored_world_size()
	var top := authored_walk_top()
	var walk_bounds := Rect2(Vector2(22,top),size-Vector2(44,top+35))
	return walk_grid_path(feet,_talking_position(target),walk_bounds,authored_collisions(),people,size)

# All positions, including foot boxes, are in room-local coordinates.
func walk_grid_path(feet: Vector2, target: Vector2, walk_bounds: Rect2, obstacles: Array[Rect2], people: Array[Rect2], size: Vector2) -> PackedVector2Array:
	const STEP := 8
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0,0,ceili(size.x/STEP),ceili(size.y/STEP))
	grid.cell_size = Vector2(STEP,STEP)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var point := Vector2(x,y)*STEP
			var blocked := not walk_bounds.has_point(point)
			if not blocked:
				for box in obstacles:
					# Same clearance as the movement solver, plus one pixel.
					if box.grow(6).has_point(point):
						blocked = true
						break
			if not blocked:
				for body in people:
					if body.grow(1.0).has_point(point):
						blocked = true
						break
			if blocked:
				grid.set_point_solid(Vector2i(x,y))
	var start := _nearest_native_walk_cell(grid,feet,STEP)
	var end := _nearest_native_walk_cell(grid,target,STEP)
	if start.x<0 or end.x<0:
		return PackedVector2Array()
	var path := grid.get_point_path(start,end)
	# A very narrow doorway is still traversable when a wanderer is
	# passing its entrance. Static occupancies must not invalidate a
	# story route for tap navigation.
	return walk_grid_path(feet,target,walk_bounds,obstacles,[],size) if path.is_empty() and not people.is_empty() else path

func _nearest_native_walk_cell(grid: AStarGrid2D, point: Vector2, step: int) -> Vector2i:
	var best := Vector2i(-1,-1)
	var distance := INF
	# Choose the nearest clear grid cell; clicking a blocked obstacle can use
	# the closest accessible edge rather than tunnelling into the fixture.
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			var cell := Vector2i(x,y)
			var gap := point.distance_squared_to(Vector2(cell)*step)
			if gap<distance and not grid.is_point_solid(cell):
				distance = gap
				best = cell
	return best
