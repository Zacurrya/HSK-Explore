@tool
extends EditorScript
## Run explicitly from the editor to produce native, editable world layout scenes.
## Existing output is never overwritten, so manual edits survive subsequent runs.
func _run() -> void:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(),[
		"--headless","--path",ProjectSettings.globalize_path("res://"),
		"--script","res://tools/bake_world_layouts.gd"
	],output,true)
	for line in output:
		print(line)
	get_editor_interface().get_resource_filesystem().scan()
	if code != 0:
		push_error("World layout baker exited with code "+str(code))
