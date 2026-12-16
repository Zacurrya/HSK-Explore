@tool
extends EditorScript
## Explicit dining level build.
func _run() -> void:
	var output := []
	var result := OS.execute(OS.get_executable_path(),["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tools/bake_dining.gd"],output,true)
	print(output)
	if result!=0:
		push_error("Dining build failed")
	get_editor_interface().get_resource_filesystem().scan()
