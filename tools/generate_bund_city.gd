@tool
extends "res://tools/generate_shanghai_expansion.gd"
## Explicit regeneration of the landward Bund subassembly, never the live promenade.
const CITY_RECIPE := "res://tools/recipes/bund_city.json"

func _run() -> void:
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CITY_RECIPE))
	if FileAccess.file_exists(recipe.path):
		push_warning("Keeping authored Bund city scene. Move it aside before rebuilding.")
		return
	_generate(recipe)
	get_editor_interface().get_resource_filesystem().scan()
