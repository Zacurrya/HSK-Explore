extends SceneTree
## Inspect exactly the authored game scene and emulate the preview's parent move.
const ROOMS := ["cq_jiaochangkou_upper","cq_shibati_lower","cq_jiefangbei","cq_hongyadong_upper","cq_hongyadong_river"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for key in ROOMS:
		var scene := load("res://scenes/chapter_09_chongqing/"+key+".tscn") as PackedScene
		var map := scene.instantiate() as Node2D
		var stage := Node2D.new()
		root.add_child(stage)
		stage.add_child(map)
		var view := map.get_node("Environment/SkylineAssets") as Node2D
		assert(view.scene_file_path.ends_with("_skyline.tscn"))
		assert(not map.has_node("Environment/PaintedDistantCity"))
		var front_name: String = {"cq_jiaochangkou_upper":"StationAndStairheadPaving","cq_shibati_lower":"WellWornPaving","cq_jiefangbei":"CrossOfGraniteStreets"}.get(key,"EditableStreetDepth")
		assert(map.has_node("Environment/"+front_name))
		var names := {}
		for band in ["Far","Mid","Near"]:
			var layer := view.get_node(band) as Node2D
			assert(layer.get_child_count()>=8)
			for child in layer.get_children():
				assert(child is Sprite2D and child.texture != null)
				assert(child.texture.resource_path.begins_with("res://assets/art/props/chongqing_skyline/"))
				assert(not child.centered and child.region_enabled == false and child.get_child_count()==0)
				assert(child.position==child.position.round() and child.scale==Vector2.ONE)
				names[child.texture.resource_path] = true
		assert(names.size()>=5)
		var far := view.get_node("Far") as Node2D
		var near_layer := view.get_node("Near") as Node2D
		var front := map.get_node("Environment/"+front_name) as Node2D
		var far_home := far.global_position
		var near_home := near_layer.global_position
		var front_home := front.global_position
		stage.position = Vector2(-240,-100)
		await process_frame
		await process_frame
		assert(far.global_position-far_home==Vector2(-110,-83),str(far.global_position))
		assert(near_layer.global_position-near_home==Vector2(-206,-97),str(near_layer.global_position))
		assert(front.global_position-front_home==Vector2(-240,-100),str(front.global_position))
		assert(view.get_node("Mid").global_position==Vector2(-163,-91))
		stage.position = Vector2.ZERO
		await process_frame
		await process_frame
		assert(far.global_position==far_home and near_layer.global_position==near_home)
		stage.queue_free()
		await process_frame
	print("Chongqing: editable independent sprites in 5 rooms, three pixel-snapped depth bands, foreground transform unchanged")
	quit()
