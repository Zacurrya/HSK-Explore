@tool
extends EditorScript
## Rebuild upgrade layers only for still-unconverted Wuhan scenes.
func _run() -> void:
	var output := []
	var result := OS.execute(OS.get_executable_path(), ["--headless","--path",ProjectSettings.globalize_path("res://"),
		"--script","res://tools/bake_wuhan_maps.gd"], output, true)
	print(output)
	if result != 0:
		push_error("Wuhan map bake failed.")
	get_editor_interface().get_resource_filesystem().scan()
