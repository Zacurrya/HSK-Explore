@tool
extends "res://tools/generate_shanghai_expansion.gd"
## Restore missing road scenes only. The Panmen yard is authored in build_suzhou_afterglow.py.
const ROAD_RECIPE := "res://tools/recipes/moped_road_stops.json"

func _run() -> void:
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROAD_RECIPE))
	for stop in recipe.values():
		if not FileAccess.file_exists(stop.path):
			_generate(stop)
	get_editor_interface().get_resource_filesystem().scan()
