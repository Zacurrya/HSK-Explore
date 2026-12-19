extends Node2D
## Loads the authored location as an actual child scene and owns the session-facing state about it.
## Static transforms belong to the scene. Each responsibility lives in its own component:
##   location_registry.gd  room key -> scene path
##   location_geometry.gd  markers, collision rectangles, world size, foot boxes
##   location_routes.gd    click-to-walk route solving
##   location_actors.gd    residents, crowds, story actors, dialogue binding
##   location_prompts.gd   interaction bubbles and their per-frame prompts
##   location_camera.gd    camera follow plus per-frame scenery sync
## The public methods below are compatibility wrappers that delegate to those components.
const Registry := preload("res://scripts/journey/location_registry.gd")
const GeometryQueries := preload("res://scripts/journey/location_geometry.gd")
const RouteSolver := preload("res://scripts/journey/location_routes.gd")
const ActorBinding := preload("res://scripts/journey/location_actors.gd")
const PromptIndex := preload("res://scripts/journey/location_prompts.gd")
const CameraFollow := preload("res://scripts/journey/location_camera.gd")
const InteractionBubble := preload("res://scripts/journey/interaction_bubble.gd")

var required_actor: Node2D
var current: Node2D
var depth_traveller: Node2D
var current_key := ""
var chunks := PackedStringArray()
var interaction_bubbles: Array[InteractionBubble] = []
var bubble_ids: Dictionary = {}
var pedestrian_sprites: Array[Sprite2D] = []

var _geometry
var _routes
var _actors
var _prompts
var _camera


func _init() -> void:
	_geometry = GeometryQueries.new(self)
	_routes = RouteSolver.new(self, _geometry)
	_actors = ActorBinding.new(self, _geometry)
	_prompts = PromptIndex.new(self, _geometry)
	_camera = CameraFollow.new(self, _geometry, _actors, _prompts)


static func scene_path(key: String) -> String:
	return Registry.resolve_scene_path(key)


## Swaps the mounted scene for the one that hosts `room`, rebuilding the per-scene indexes.
func select(room: String, stage: String = "") -> void:
	var key := Registry.canonical_key(room, stage)
	if current_key == key:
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
	depth_traveller = current.find_child("DepthTraveller", true, false) as Node2D
	chunks = current.get_meta("native_chunks", PackedStringArray())
	_prompts.index_scene(current, interaction_bubbles, bubble_ids)
	_actors.collect_pedestrian_sprites(current, pedestrian_sprites)


func has_chunk(key: String) -> bool:
	return is_instance_valid(current) and key in chunks


func hotel_street_stage() -> Node2D:
	return current.get_node_or_null("Environment/StreetDistrict") if has_chunk("native_hotel_street") else null


func sync_camera(art) -> void:
	_camera.follow_session(art)


# --- Geometry -------------------------------------------------------------------------------
func point(path: String, fallback: Vector2) -> Vector2:
	return _geometry.marker_position(path, fallback)


func collision_rects() -> Array[Rect2]:
	return _geometry.blocker_rects()


func region_rects(group: String) -> Array[Rect2]:
	return _geometry.rects_in_group(group)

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
	var center := Vector2(160+320*(index%2),105+180*float(index)/2)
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
	return _geometry.all_blocker_rects()


func authored_world_size() -> Vector2:
	return _geometry.declared_world_size()


func authored_walk_top() -> float:
	return _geometry.walk_ceiling()


func baggage_rect(index: int) -> Rect2:
	return _geometry.carousel_rect(index)


func standing_footing(at: Vector2) -> Array[Rect2]:
	return _geometry.pedestrian_footing_boxes(at)


func dialogue_position(node: Node2D) -> Vector2:
	return _geometry.world_position_of(node)


# --- Click navigation -----------------------------------------------------------------------
func uses_native_click_navigation() -> bool:
	return _routes.supports_native_clicks()


func authored_walk_path(feet: Vector2, target: Vector2, people: Array[Rect2] = []) -> PackedVector2Array:
	return _routes.plan_route(feet, target, people)


func walk_grid_path(feet: Vector2, target: Vector2, walk_bounds: Rect2, obstacles: Array[Rect2], people: Array[Rect2], size: Vector2) -> PackedVector2Array:
	return _routes.solve_grid_route(feet, target, walk_bounds, obstacles, people, size)


# --- Actors ---------------------------------------------------------------------------------
func dialogue_node(id: String) -> Node2D:
	return _actors.find_by_dialogue_id(id)


func bind_dialogue(items: Array, skins: Array = []) -> Array:
	return _actors.bind_authored_dialogue(items, skins)


func sync_locals(layout: Dictionary) -> void:
	_actors.refresh_market_locals(layout)


func crowd_nodes(room: String) -> Array[Node2D]:
	return _actors.crowd_members(room)


func crowd_route(actor: Node2D) -> PackedVector2Array:
	return _actors.crowd_world_route(actor)


func set_actor_sheet(actor: Node2D, sheet: Texture2D, width: float, face: int = 0, frame: int = 0) -> void:
	_actors.apply_sheet(actor, sheet, width, face, frame)


# --- Interaction prompts --------------------------------------------------------------------
func has_dialogue_bubble(id: String) -> bool:
	return _prompts.is_dialogue_registered(id)


func has_object_bubble(room: String) -> bool:
	return _prompts.room_has_object_prompt(room)


func nearby_object_bubble(room: String, feet: Vector2) -> InteractionBubble:
	return _prompts.closest_object_prompt(room, feet)


func nearby_fact(feet: Vector2) -> InteractionBubble:
	return _prompts.closest_fact_prompt(feet)


func story_bubble(room: String, stage := "") -> InteractionBubble:
	return _prompts.find_story_prompt(room, stage)


func sync_interaction_bubbles(art) -> void:
	_prompts.refresh_prompts(art)
