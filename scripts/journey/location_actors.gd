extends RefCounted
## Resident, crowd and story actors inside the mounted location scene: dialogue lookup, binding
## authored actors to dialogue data, crowd routes and sprite sheets.
const ZONE_BY_SECTION := {"Lounge": 1, "Forms": 2, "S02-water": 2, "S03": 3, "S04": 3, "S05": 4, "S06": 4, "S06-exit": 4, "customs": 5, "S07": 6, "S08": 6}

var _actor_host
var _actor_geometry


func _init(host, geometry) -> void:
	_actor_host = host
	_actor_geometry = geometry


## Fills `into` with the sprites of real, solid actors, not dialogue-only markers, doors or ambient props.
func collect_pedestrian_sprites(root: Node2D, into: Array[Sprite2D]) -> void:
	for group in root.find_children("NPCs", "Node2D", true, false):
		for actor in group.get_children():
			if actor.has_meta("crowd_room") or not actor.get_meta("pedestrian_solid", true):
				continue
			var sprite := actor.get_node_or_null("Sprite") as Sprite2D
			if sprite != null:
				into.append(sprite)


# Dialogue identity and feet position come from authored nodes, not the JSON layout.
func find_by_dialogue_id(id: String) -> Node2D:
	if not is_instance_valid(_actor_host.current) or id.is_empty():
		return null
	var actor := _search_dialogue_id(_actor_host.current, id)
	if actor != null:
		return actor
	var bubble = _actor_host.bubble_ids.get(id)
	return bubble.get_parent() as Node2D if is_instance_valid(bubble) else null


func _search_dialogue_id(node: Node, id: String) -> Node2D:
	if node is Node2D and node.get_meta("dialogue_id", "") == id:
		return node
	for child in node.get_children():
		var found := _search_dialogue_id(child, id)
		if found != null:
			return found
	return null


func bind_authored_dialogue(items: Array, skins: Array = []) -> Array:
	var bound: Array = []
	for item in items:
		var actor := find_by_dialogue_id(item.get("dialogue_id", ""))
		if actor == null:
			continue
		var copy: Dictionary = item.duplicate(true)
		var at: Vector2 = _actor_geometry.world_position_of(actor)
		var zone := int(ZONE_BY_SECTION.get(copy.get("section", ""), 0))
		copy.x = at.x - zone * 640
		copy.y = at.y
		copy.native_actor = actor.get_meta("native_dialogue_sprite", false)
		var talk = _actor_host.bubble_ids.get(item.get("dialogue_id", ""))
		if is_instance_valid(talk):
			copy.reach_radius = talk.interaction_radius
		var index := int(actor.get_meta("skin_index", -1))
		var sprite := actor.get_node_or_null("Sprite") as Sprite2D
		if sprite != null and index >= 0 and index < skins.size():
			sprite.texture = skins[index]
			sprite.region_rect = Rect2(0, 0, 64, 96)
			var width := 40.0 if copy.get("section", "") == "S09-night-street" else 38.0
			sprite.scale = Vector2.ONE * (width / 64.0)
		bound.append(copy)
	return bound


## Keeps the authored market residents but refreshes their coordinates from scene actors.
func refresh_market_locals(layout: Dictionary) -> void:
	if not _actor_host.has_chunk("native_market_locals"):
		return
	layout.locals = bind_authored_dialogue(layout.get("locals", []))
	if _actor_host.current_key == "day_suzhou_market":
		var tables := []
		for child in _actor_host.current.get_node("Environment").get_children():
			if child.name.begins_with("DiningTable") and child is Control:
				tables.append([child.position.x, child.position.y])
		layout.tables = tables


func crowd_members(room: String) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not is_instance_valid(_actor_host.current):
		return result
	var group: Node = _actor_host.current.get_node_or_null("NPCs")
	if group == null:
		return result
	for node in group.get_children():
		if node is Node2D and node.has_meta("crowd_room"):
			node.visible = node.get_meta("crowd_room") == room
			if node.visible:
				result.append(node)
	return result


func crowd_world_route(actor: Node2D) -> PackedVector2Array:
	var result := PackedVector2Array()
	var origin: float = _actor_geometry.world_origin_x()
	for waypoint in actor.get_meta("route", PackedVector2Array()):
		result.append(waypoint + Vector2(origin, 0))
	return result


func apply_sheet(actor: Node2D, sheet: Texture2D, width: float, face: int = 0, frame: int = 0) -> void:
	var sprite := actor.get_node_or_null("Sprite") as Sprite2D
	if sprite == null or sheet == null:
		return
	sprite.texture = sheet
	sprite.scale = Vector2.ONE * (width / 64.0)
	sprite.position.y = -width * .75
	sprite.region_rect = Rect2(face * 64, frame * 96, 64, 96)


## Per-frame pose of actors the session drives (story locals, immigration guests, attendant, boss).
func refresh_story_actors(art) -> void:
	if not is_instance_valid(_actor_host.current):
		return
	var group: Node = _actor_host.current.get_node_or_null("NPCs")
	if group == null:
		return
	for actor in group.get_children():
		if not actor is Node2D:
			continue
		if actor.has_meta("story_local"):
			var index: int = actor.get_meta("skin_index")
			if index < art.traffic.skins.size():
				var width: float = 40.0 * art.street_scale(art.day.local_at.y) if art.room == "day_street" else 40.0
				var origin: float = _actor_geometry.world_origin_x()
				actor.global_position = _actor_host.current.to_global(art.day.local_at - Vector2(origin, 0))
				apply_sheet(actor, art.traffic.skins[index], width, 1, int((art.elapsed - art.day.started) * 10) % 4 if art.day.approaching else 0)
		elif actor.has_meta("immigration_guest"):
			var guest_index: int = actor.get_meta("immigration_guest")
			if guest_index < art.traffic.immigration_guests.size():
				apply_sheet(actor, art.traffic.immigration_guests[guest_index], 34, 2)
		elif actor.has_meta("animated_attendant"):
			actor.visible = art.room == "S02"
			var attendant_origin: float = _actor_geometry.world_origin_x()
			actor.global_position = _actor_host.current.to_global(art.attendant_feet - Vector2(attendant_origin, 0))
		elif actor.has_meta("boss_actor"):
			actor.visible = not art.boss.is_empty() and String(actor.get_meta("dialogue_id")) == "boss." + String(art.boss.get("source", ""))
