extends SceneTree
## Verify both ferry shots share the authored downriver panorama.

func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/chapter_02_shanghai/river_crossing.tscn")
	var scene: Node = packed.instantiate()
	var skyline := scene.get_node("Environment/Skyline") as Sprite2D
	var balcony := scene.get_node("Balcony/RiverView") as Sprite2D
	var expected := "res://assets/art/cinematics/shanghai/huangpu_downriver_day.png"
	if skyline.texture.resource_path != expected or balcony.texture.resource_path != expected:
		printerr("Exterior and balcony shots must use the same downriver Huangpu background.")
		quit(1)
		return
	if skyline.texture.get_size() != Vector2(752, 376):
		printerr("The downriver panorama must retain the established 752×376 cinematic plate size.")
		quit(1)
		return
	scene.free()
	print("Ferry exterior and balcony shots share the 752×376 downriver panorama.")
	quit()
