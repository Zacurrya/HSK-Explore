@tool
extends EditorScript
## Recreate deleted Hangzhou terrain subassemblies only. Never overwrite edits.
const Generator := preload("res://tools/generate_hangzhou_cells.gd")

func _run() -> void:
	Generator.new().generate()
	get_editor_interface().get_resource_filesystem().scan()
