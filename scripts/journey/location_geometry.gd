extends RefCounted
## Read-only geometry queries over the mounted location scene: authored markers, collision
## rectangles, world size and pedestrian foot boxes. Coordinates are room-local unless noted.
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
const DEFAULT_WALK_TOP := 213.0
const GREYBOX_WALK_TOP := 35.0

var _scene_host


func _init(host) -> void:
	_scene_host = host


## Horizontal offset of the mounted scene inside the long strip. Needs a valid scene.
func world_origin_x() -> float:
	return float(_scene_host.current.get_meta("world_origin_x", 0))


## Converts a node inside the mounted scene to room-local world coordinates.
func world_position_of(node: Node2D) -> Vector2:
	return _scene_host.current.to_local(node.global_position) + Vector2(world_origin_x(), 0)


func marker_position(path: String, fallback: Vector2) -> Vector2:
	var scene: Node2D = _scene_host.current
	if not is_instance_valid(scene):
		return fallback
	var marker := scene.get_node_or_null(path) as Marker2D
	if marker == null:
		marker = scene.get_node_or_null("Environment/Expansion/" + path) as Marker2D
	# Older recipes uniquified names across groups, even though Godot only requires
	# sibling names to be unique. Honour those authored objective markers too.
	if marker == null and path.begins_with("Objectives/"):
		var key := path.trim_prefix("Objectives/")
		if scene.has_node("SpawnPoints/" + key):
			marker = scene.get_node_or_null(path + "_2") as Marker2D
	if marker == null:
		return fallback
	return world_position_of(marker)


func rects_in_group(group: String) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	var scene: Node2D = _scene_host.current
	if not is_instance_valid(scene) or not scene.has_node(group):
		return boxes
	for body in scene.get_node(group).get_children():
		var shape := body.get_node_or_null("Shape") as CollisionShape2D
		if shape == null or shape.disabled or not shape.shape is RectangleShape2D:
			continue
		var size: Vector2 = (shape.shape as RectangleShape2D).size * shape.global_scale.abs()
		var center := scene.to_local(shape.global_position)
		boxes.append(Rect2(center - size * 0.5, size))
	return boxes


func blocker_rects() -> Array[Rect2]:
	return rects_in_group("Collisions")


## Base collisions plus expansion and any extra parts the scene declares.
func all_blocker_rects() -> Array[Rect2]:
	var boxes := blocker_rects()
	var scene: Node2D = _scene_host.current
	if not is_instance_valid(scene):
		return boxes
	boxes.append_array(rects_in_group("Environment/Expansion/Collisions"))
	for path in scene.get_meta("collision_parts", PackedStringArray()):
		boxes.append_array(rects_in_group(path))
	return boxes


## Zero when the scene does not opt into an expanded native world.
func declared_world_size() -> Vector2:
	var scene: Node2D = _scene_host.current
	if not is_instance_valid(scene) or not scene.has_meta("world_width"):
		return Vector2.ZERO
	return Vector2(float(scene.get_meta("world_width")), float(scene.get_meta("world_height", 360)))


## Highest y that a walker may reach in the mounted scene.
func walk_ceiling() -> float:
	var scene: Node2D = _scene_host.current
	if is_instance_valid(scene) and (scene.get_meta("greybox", false) or scene.get_meta("native_region", false)):
		return GREYBOX_WALK_TOP
	return DEFAULT_WALK_TOP


## Native fixture geometry is also the source for the existing movement solver.
@warning_ignore("integer_division")
func carousel_rect(index: int) -> Rect2:
	var center := Vector2(160 + 320 * (index % 2), 105 + 180 * int(index / 2))
	var fallback := Rect2(center - Vector2(126, 42), Vector2(252, 84))
	var scene: Node2D = _scene_host.current
	if not is_instance_valid(scene):
		return fallback
	var layout_path := "Environment/BaggageLayout"
	if _scene_host.current_key == "pudong_terminal":
		layout_path = "Environment/pudong_baggage_passage/Environment/BaggageHall/Environment/BaggageLayout"
	var layout := scene.get_node_or_null(layout_path) as Node2D
	if layout == null:
		return fallback
	var carousel := layout.get_node_or_null("Carousel" + str(index + 1)) as TextureRect
	if carousel == null:
		return Rect2()
	return Rect2(layout.to_local(carousel.global_position), carousel.size * carousel.scale.abs())


## Foot boxes of visible, solid residents near `at`.
func pedestrian_footing_boxes(at: Vector2) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	var scene: Node2D = _scene_host.current
	if not _scene_host.visible or not is_instance_valid(scene):
		return boxes
	var world_offset := Vector2(world_origin_x(), 0)
	for sprite: Sprite2D in _scene_host.pedestrian_sprites:
		if not sprite.is_visible_in_tree() or sprite.texture == null or sprite.modulate.a < .1:
			continue
		var frame := sprite.get_rect()
		var ground := scene.to_local(sprite.to_global(Vector2(frame.get_center().x, frame.end.y))) + world_offset
		# Long scene strips need only nearby footing. The anchor comes from
		# the feet on-screen, including deliberately offset authored sprites.
		if ground.distance_squared_to(at) > 768.0 * 768.0:
			continue
		var width := frame.size.x * sprite.global_scale.abs().x
		boxes.append(Footing.box(ground, Vector2(clampf(width * .37 + 3, 13, 23), 8)))
	return boxes
