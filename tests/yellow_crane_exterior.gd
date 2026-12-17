extends SceneTree
## Authoring and projection contract for the live Yellow Crane landmark.
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	host.select("yellow_crane_approach")
	var landmark := host.current.get_node("Environment/LiveYellowCraneTower") as Node2D
	var surface := landmark.get_node("LiveTowerView") as SubViewportContainer
	var viewport := surface.get_node("ModelViewport") as SubViewport
	assert(surface.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	var outline := surface.material as ShaderMaterial
	assert(outline != null and outline.shader.resource_path.ends_with("tower_ink_contour.gdshader"))
	assert(viewport.transparent_bg and viewport.own_world_3d)
	assert(viewport.size == Vector2i(568,310))
	assert(viewport.get_node("ElevationCamera") is Camera3D)
	var tower := viewport.get_node("YellowCraneTower") as Node3D
	for i in range(1,6):
		var level := tower.get_node("Storey%02d" % i)
		var roof := level.get_node("UpturnedGoldenEaves/GlazedFacetsAndRidges") as MeshInstance3D
		assert(roof.mesh is ArrayMesh and roof.mesh.get_surface_count()==4)
		assert(level.get_node("UpturnedGoldenEaves/EaveInkEdge0") is MeshInstance3D)
		assert(level.get_node("Elevation0/WindowFrame0") is MeshInstance3D)
		assert(level.get_node("OctagonalEnclosedCore") is MeshInstance3D)
		for side in range(4):
			assert(level.get_node("UpturnedGoldenEaves/CardinalGable%d/IntersectingGableTiles" % side) is MeshInstance3D)
	assert(tower.get_node("GraniteTerraces/FrontStair0") is MeshInstance3D)
	assert(tower.get_node("FinialPoint") is MeshInstance3D)
	var camera := viewport.get_node("ElevationCamera") as Camera3D
	assert(tower.transform.basis.orthonormalized().is_equal_approx(Basis.IDENTITY) and absf(camera.rotation_degrees.y)<0.001)
	assert(absf(camera.rotation_degrees.z)<0.001 and absf(camera.rotation_degrees.x)<8.0)
	var lhs := camera.unproject_position(Vector3(-10,11.0,12.0))
	var rhs := camera.unproject_position(Vector3(10,11.0,12.0))
	assert(absf(lhs.y-rhs.y)<0.25,"Facing eaves must read as a level line")
	var entrance := tower.get_node("Storey01/Elevation0/WestFrontEntrance")
	assert(entrance.get_node("OpenRedDoor-1_0/TimberLeaf") is MeshInstance3D)
	assert(entrance.get_node("OpenRedDoor1_0/TimberLeaf") is MeshInstance3D)
	assert(not tower.has_node("Storey01/Elevation0/CinnabarPier2"), "A central pier must not block the entrance")
	var doorway_top: Vector2 = camera.unproject_position(entrance.to_global(Vector3(0,5.25,2.0)))
	var doorway_bottom: Vector2 = camera.unproject_position(entrance.to_global(Vector3(0,0.1,2.0)))
	assert(doorway_bottom.y-doorway_top.y>48,"A standing traveller must fit under the entrance")
	var front := entrance.get_node("StairFootCentre") as Marker3D
	var threshold := entrance.get_node("ThresholdCentre") as Marker3D
	var projected := camera.unproject_position(front.global_position)+landmark.position
	var aim := host.point("Exits/Next",Vector2.ZERO)
	assert(projected.y-aim.y>45,"Do not enter the tower from the bottom of its front flight")
	assert((camera.unproject_position(threshold.global_position)+landmark.position).distance_to(aim)<3,"Place the interaction on the actual door sill")
	assert(absf((camera.unproject_position(threshold.global_position)+landmark.position).x-aim.x)<1.0)
	var prior := viewport.get_node("RidgeEntranceGate") as Node3D
	assert((camera.unproject_position(prior.global_position)+landmark.position).distance_to(aim)>100)
	assert(viewport.get_node("ShengxiangStupa/FinialCanopy") is MeshInstance3D)
	assert(host.current.get_node("Exits/Next").get_meta("destination")=="yellow_crane_floor_01")
	var route := host.authored_walk_path(host.point("SpawnPoints/Arrival",Vector2.ZERO),aim)
	assert(not route.is_empty() and route[-1].distance_to(aim)<12.0)
	assert(host.current.get_node("Environment/YangtzeAndWoodedRidge") is Sprite2D)
	assert(host.current.get_node("Collisions/YellowCraneExteriorFootprint/Shape") is CollisionShape2D)
	for blocker in host.authored_collisions():
		assert(not blocker.grow(6).has_point(host.point("Exits/Next",Vector2.ZERO)),
			"The live model must never block the next story floor.")
	print("Editable upright Yellow Crane meshes, scenic ridge gate, and accessible axial front entry verified")
	host.free()
	quit()
