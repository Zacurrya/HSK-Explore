extends SceneTree
## Authoring and projection contract for the live Yellow Crane landmark.
const Host := preload("res://scripts/journey/location_host.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	host.select("yellow_crane_approach")
	var landmark := host.current.get_node("Environment/LiveYellowCraneTower")
	var surface := landmark.get_node("LiveTowerView") as SubViewportContainer
	var viewport := surface.get_node("ModelViewport") as SubViewport
	assert(surface.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(viewport.transparent_bg and viewport.own_world_3d)
	assert(viewport.size == Vector2i(344,304))
	assert(viewport.get_node("ElevationCamera") is Camera3D)
	var tower := viewport.get_node("YellowCraneTower") as Node3D
	for i in range(1,6):
		var level := tower.get_node("Storey%02d" % i)
		var roof := level.get_node("UpturnedGoldenEaves/GlazedFacetsAndRidges") as MeshInstance3D
		assert(roof.mesh is ArrayMesh and roof.mesh.get_surface_count()==4)
		assert(level.get_node("Elevation0/WindowFrame0") is MeshInstance3D)
	assert(tower.get_node("GraniteTerraces/FrontStair0") is MeshInstance3D)
	assert(tower.get_node("FinialPoint") is MeshInstance3D)
	assert(host.current.get_node("Collisions/YellowCraneExteriorFootprint/Shape") is CollisionShape2D)
	for blocker in host.authored_collisions():
		assert(not blocker.grow(6).has_point(host.point("Exits/Next",Vector2.ZERO)),
			"The live model must never block the next story floor.")
	print("Editable Yellow Crane meshes, shared viewport, and walkable entrance verified")
	host.free()
	quit()
