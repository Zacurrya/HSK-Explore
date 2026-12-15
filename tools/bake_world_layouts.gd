extends SceneTree
## Headless, deterministic layout baker. Run through generate_world_layouts.gd.
const Art := preload("res://scripts/journey/world_renderer.gd")

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	var path: String = Art.LAYOUT_DIR
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	if error != OK:
		push_error("Could not create layout directory: "+error_string(error))
		quit(1)
		return
	var art := Art.new()
	var jobs := art.layout_jobs()
	var failures := 0
	for key in jobs:
		var painter: Callable = jobs[key]
		error = art.bake_chunk(key,painter,path)
		if error != OK:
			failures += 1
			push_error("Failed to bake "+key+": "+error_string(error))
	art.free()
	var legacy := preload("res://scripts/journey/china_map_art.gd").new()
	error = legacy.bake_chunk("legacy_china_buildings",legacy._draw_details,path)
	if error != OK:
		failures += 1
	legacy.free()
	print("World layout bake finished: ",jobs.size()+1," jobs; ",failures," failed.")
	quit(0 if failures == 0 else 1)
