extends SceneTree
## Verified native instances, editable depth and unchanged 2D street footprints.
const CITY := preload("res://scenes/chapter_02_shanghai/parts/bund_city.tscn")
const BUILDINGS := ["HankouCouncil","MetropoleHotel","FuzhouMansion","FuzhouBookArcade"]
const CENTRES := [200.0,720.0,1112.0,1664.0]
const WIDTHS := [352.0,352.0,352.0,384.0]

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var city := CITY.instantiate()
	root.add_child(city)
	var stage = city.get_node("Environment/HistoricFacades")
	stage.street_view = false
	assert(stage.position==Vector2(0,803))
	var out: SubViewport = stage.world
	assert(out.own_world_3d and out.transparent_bg and out.size==Vector2i(1920,352))
	assert(stage.find_children("*","SubViewport",true,false).size()==1)
	assert(stage.find_children("*","TextureRect",true,false).is_empty())
	var camera: Camera3D = stage.view
	assert(camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
	var architecture := out.get_node("Architecture") as Node3D
	assert(architecture.scene_file_path.ends_with("/bund_architecture.tscn"))
	assert(architecture.get_child_count()==4)
	for index in BUILDINGS.size():
		var name: String = BUILDINGS[index]
		var size: float = WIDTHS[index]
		var actor: Node3D = architecture.get_node(name)
		assert(actor.scene_file_path.ends_with(".glb") and not city.has_node("Environment/"+name))
		var meshes := actor.find_children("*","MeshInstance3D",true,false)
		assert(meshes.size()==7)
		var extrema := AABB()
		var first := true
		for mesh in meshes:
			var model: MeshInstance3D = mesh
			var span := model.get_aabb()
			assert(span.size.y>0 and model.mesh.get_surface_count()>0)
			extrema = span if first else extrema.merge(span)
			first = false
		assert(extrema.size.z>2.4 and extrema.size.y>9.5)
		assert(absf(extrema.size.x*24.0-size)<5.0)
		var foot := actor.global_position+Vector3(size/48.0,0,0)
		var expected := Vector2(CENTRES[index],1107)
		assert((camera.unproject_position(foot)+stage.position).distance_to(expected)<1.0)
		stage.aim(-0.45)
		var left := camera.unproject_position(foot)
		stage.aim(0.45)
		var right := camera.unproject_position(foot)
		assert(left.distance_to(right)<5.0)
		assert((right+stage.position).distance_to(expected)<7.0)
		camera.transform = stage.home
		var body := city.get_node("Collisions/"+name) as StaticBody2D
		var shape := body.get_node("Shape") as CollisionShape2D
		assert(body.position==Vector2(CENTRES[index],984))
		assert((shape.shape as RectangleShape2D).size==Vector2(size-4.0,245.0))
		var original: Vector3 = actor.position
		actor.position.x += 0.5
		assert(is_equal_approx(actor.position.x,original.x+0.5))
		actor.position = original
	assert(city.has_node("NPCs/FuzhouBookseller/InteractionBubble"))
	for key in ["HankouCrossing","FuzhouCrossing","BookshopCourt"]:
		assert(city.has_node("Objectives/"+key))
	city.free()
	print("Bund 3D architecture: four editable meshes, all seven geometry groups each, stable footprints and existing route anchors.")
	quit()
