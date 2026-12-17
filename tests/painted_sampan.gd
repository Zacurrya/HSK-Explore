extends SceneTree

const Host := preload("res://scripts/journey/location_host.gd")
const Stock := preload("res://assets/art/vehicles/canal/pingjiang_sampan.glb")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	host.select("day_pingjiang")
	var district := host.current.get_node("Environment/DistrictView") as SubViewportContainer
	var world := district.get_node("World") as SubViewport
	var camera := world.get_camera_3d()
	var fleet := world.get_node("SampanFleet") as Node3D
	assert(fleet.get_child_count()==2)
	assert(host.current.find_children("*","SubViewport",true,false).size()==1)
	var first := fleet.get_child(0) as Node3D
	var second := fleet.get_child(1) as Node3D
	_verify_mesh(first)
	_verify_mesh(second)
	district.track_sampans(2.4)
	district.track_camera(Vector2(292,0))
	var a := district.map_point(first.global_position) as Vector2
	var b := district.map_point(second.global_position) as Vector2
	assert(Rect2(0,284,1536,106).has_point(a))
	assert(b.y>a.y+40 and b.y<414)
	assert(first.visible)
	var bridge_centres := [288.0,768.0,1248.0]
	for frame in 240:
		district.track_sampans(frame*.25)
		for boat: Node3D in fleet.get_children():
			var map_x: float = district.map_point(boat.global_position).x
			for bridge: float in bridge_centres:
				assert(absf(map_x-bridge)>64+84*boat.scale.x)
	district.track_sampans(2.4)
	var anchor3d := first.global_position
	var at := camera.unproject_position(first.to_global(Vector3(0,.7,.7)))
	district.track_camera(Vector2(461,0))
	assert(first.global_position.is_equal_approx(anchor3d))
	assert(camera.unproject_position(first.to_global(Vector3(0,.7,.7))).distance_to(at)>140.0)
	district.track_sampans(4.4)
	assert(first.position.x>anchor3d.x and is_equal_approx(first.position.z,anchor3d.z))
	assert(fleet.find_children("*","CollisionShape3D",true,false).is_empty())
	host.free()

	var scene := load("res://scenes/chapter_03_suzhou/canal_ride.tscn").instantiate() as Node2D
	root.add_child(scene)
	var stage := scene.get_node("CanalHullStage") as SubViewport
	assert(stage.size == Vector2i(640,360) and stage.gui_disable_input and stage.transparent_bg)
	assert(scene.find_children("*","SubViewport",true,false).size()==1)
	var steer := stage.get_node("Fleet/PlayerSampan") as Node3D
	var passing := stage.get_node("Fleet/PassingSampan") as Node3D
	_verify_mesh(steer)
	_verify_mesh(passing)
	for side in [-1,1,0]:
		scene.set("side",side)
		for time: float in [0.0,.32,.85]:
			scene.set("travel",time)
			var center: Vector2 = scene.call("_center")
			stage.track(center,scene.call("_angle"),Vector2(439-266*time,97),side==0,time)
			var point := stage.get_camera_3d().unproject_position(steer.global_position)
			assert(point.is_equal_approx(center+Vector2(0,15)))
			assert(passing.visible==(side==0))
	scene.free()
	print("Sampan: five detailed painted mesh parts, shared district camera, fixed shores, native bend and passing frames")
	quit()

func _verify_mesh(node: Node3D) -> void:
	assert(node.scene_file_path == Stock.resource_path)
	var pieces := node.find_children("*","MeshInstance3D",true,false)
	assert(pieces.size()==5)
	for item: MeshInstance3D in pieces:
		var paint := item.get_active_material(0) as StandardMaterial3D
		assert(paint.albedo_texture!=null and paint.albedo_texture.get_size()==Vector2(256,128))
		assert(paint.shading_mode==BaseMaterial3D.SHADING_MODE_UNSHADED)
		assert(paint.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS or paint.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST)
		var uv: PackedVector2Array = item.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		assert(uv.size()>=6 and uv[0]!=uv[1])
