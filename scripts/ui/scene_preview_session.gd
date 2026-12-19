extends CanvasLayer
## Active only for picker-launched sessions. The host performs ordinary game
## entry synchronously; this scene owns preview-only entrance and return rules.
signal arrival_requested(stop_index: int)
signal chapter_requested(stop_index: int, route_id: String)
signal shop_requested(stop_index: int)

const Catalog := preload("res://scripts/journey/scene_preview_catalog.gd")
const World := preload("res://scripts/journey/world_renderer.gd")
const ChapterRoute := preload("res://scripts/journey/chapter_route.gd")
const PICKER := "res://scenes/ui/scene_preview_picker.tscn"

func _ready() -> void:
	hide()
	$Dock/SceneList.pressed.connect(_return_to_picker)

func launch(entry: Array, arrival_stops: Array, world: World, chapter: ChapterRoute) -> void:
	if entry.size() < 3:
		_unavailable()
		return
	var mode: String = entry[1]
	var id: String = entry[2]
	match mode:
		"arrival":
			var index := _arrival_index(arrival_stops, id)
			if index < 0:
				_unavailable()
				return
			world.feet.x = World.zone(id) * 640 + 52
			arrival_requested.emit(index)
		"chapter", "airport":
			if not chapter.stops.has(id):
				_unavailable()
				return
			var index := arrival_stops.size() if mode == "chapter" else _arrival_index(arrival_stops, "S02-water")
			if index < 0:
				_unavailable()
				return
			chapter_requested.emit(index, id)
		"shop":
			shop_requested.emit(arrival_stops.size())
		_:
			_unavailable()
			return
	world.locations.sync_camera(world)
	if not is_instance_valid(world.locations.current):
		_unavailable()
		return
	world.queue_redraw()
	show()
	if mode == "chapter" and id == ChapterRoute.PEARL_GATE.GATE:
		chapter.preview_pearl_gate()

func cancel(active_shot: Node) -> void:
	if is_instance_valid(active_shot):
		active_shot.skip_shot()
	else:
		_return_to_picker()

static func _arrival_index(stops: Array, id: String) -> int:
	return stops.find_custom(func(stop): return stop.source == id)

func _unavailable() -> void:
	Catalog.notice = "This entrance is unavailable in this build."
	_return_to_picker.call_deferred()

func _return_to_picker() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file(PICKER)
