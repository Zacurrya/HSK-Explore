extends SceneTree
## Validate the 3D props through the same native location host used by Journey.
## Run with --headless, or provide SNAP=/tmp/pingjiang- on a rendered display.
const Host := preload("res://scripts/journey/location_host.gd")
const Navigation := preload("res://scripts/chapter_03_suzhou/district_navigation.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	host.select("day_pingjiang")
	await process_frame
	var scene := host.current
	var worlds := []
	var views := scene.get_node("ModelViews").get_children()
	assert(views.size() == 7)
	for viewport: SubViewport in views:
		assert(viewport.transparent_bg and viewport.gui_disable_input)
		assert(viewport.find_world_3d() not in worlds)
		worlds.append(viewport.find_world_3d())
		var camera := viewport.get_camera_3d()
		assert(camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
		var frame := Rect2(Vector2.ZERO,viewport.size).grow(0.01)
		var meshes := viewport.find_children("*","MeshInstance3D",true,false)
		assert(not meshes.is_empty())
		for item: MeshInstance3D in meshes:
			var material := item.get_active_material(0) as StandardMaterial3D
			assert(material.vertex_color_use_as_albedo and material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
			for v in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				assert(frame.has_point(camera.unproject_position(item.to_global(v))),str(viewport.name))

	var nav := Navigation.new()
	nav.enter("day_pingjiang",Vector2(768,224),{"follow":Vector2.ZERO},host)
	var houses := 0
	var bridges := 0
	for prop in scene.get_node("Environment").get_children():
		if not (prop is TextureRect and prop.texture is ViewportTexture):
			continue
		var view := scene.get_node(prop.texture.viewport_path) as SubViewport
		assert(view in views and Vector2(view.size) == prop.size and prop.texture.get_size() == prop.size)
		assert(prop.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		var centre: Vector2 = prop.position + prop.size/2
		if prop.name.begins_with("Bridge"):
			assert(centre.x in nav.layout.bridges)
			_cross(nav,Vector2(centre.x,232),Vector2(centre.x,448))
			bridges += 1
		elif prop.name.begins_with("Crossing"):
			assert(centre.y in nav.layout.crossings)
			_cross(nav,Vector2(584,centre.y),Vector2(888,centre.y))
			bridges += 1
		else:
			assert(not nav.walkable(centre))
			houses += 1
	assert(bridges == 5 and houses == 12)
	var house := scene.get_node("Environment/House") as TextureRect
	var home := house.position
	house.position.y += 2
	await process_frame
	assert(house.position == home+Vector2(0,2))
	if OS.has_environment("SNAP"):
		await RenderingServer.frame_post_draw
		for viewport: SubViewport in views:
			var image := viewport.get_texture().get_image()
			assert(image.get_used_rect().has_area())
			image.save_png(OS.get_environment("SNAP")+viewport.name+".png")
	host.select("day_suzhou_market")
	host.select("day_pingjiang")
	await process_frame
	assert(host.current.get_node("Environment/House").position == home)
	assert(host.current.get_node("Environment/Bridge_2").texture.get_size() == Vector2(128,256))
	print("Pingjiang passed: 5 crossings, 12 houses, 7 shared projections and room re-entry")
	quit()

func _cross(nav, start: Vector2, end: Vector2) -> void:
	assert(nav.walkable(start) and nav.walkable(end))
	assert(nav.move(start,end-start) == end)
	assert(nav.move(end,start-end) == start)
	var next: Vector2 = nav.route(start,end,[])
	assert(next != Vector2.ZERO and nav.path[-1] == end)
