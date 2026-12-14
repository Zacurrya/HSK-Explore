@tool
extends EditorScript
## Explicit one-time migration of the affected locations, preserving manual edits.
func _run() -> void:
	var output := []
	var result := OS.execute(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tools/bake_transit.gd"],output,true)
	print(output)
	if result!=0:
		push_error("Transit scene migration failed")
	get_editor_interface().get_resource_filesystem().scan()
