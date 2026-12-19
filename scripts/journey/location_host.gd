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
