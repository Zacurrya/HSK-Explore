extends SceneTree
## Exercise the same saved district and camera as a Journey visit.
const Host := preload("res://scripts/journey/location_host.gd")
const Navigation := preload("res://scripts/chapter_03_suzhou/district_navigation.gd")
const DistrictView := preload("res://scripts/chapter_03_suzhou/pingjiang_camera.gd")
const CENTRE := Vector2(320, 180)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	host.select("day_pingjiang")
	await process_frame
	var scene := host.current
	var view := scene.get_node("Environment/DistrictView") as DistrictView
	var viewport := view.get_node("World") as SubViewport
	assert(scene.find_children("*","SubViewport",true,false).size() == 1)
	assert(scene.find_children("*","Camera3D",true,false).size() == 1)
	for node: TextureRect in scene.find_children("*","TextureRect",true,false):
		assert(not (node.texture is ViewportTexture))
	assert(view.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	assert(viewport.size == Vector2i(640,360) and viewport.transparent_bg and viewport.gui_disable_input)
	assert(viewport.render_target_update_mode in [SubViewport.UPDATE_ALWAYS,SubViewport.UPDATE_WHEN_VISIBLE])
	assert(viewport.get_camera_3d() == view.camera and view.camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
	assert(view.camera.keep_aspect == Camera3D.KEEP_HEIGHT and view.camera.size == 15)
	assert(view.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST and view.material is ShaderMaterial)
	assert(view.district.get_child_count() == 17)
	# The painted bank trees stay on the 2D layer, not in the model pass.
	var trees := scene.find_children("Willow*","TextureRect",true,false)
	assert(trees.size() == 10)
	for tree: TextureRect in trees:
		assert(tree.texture is AtlasTexture and tree.get_parent() == scene.get_node("Environment"))
		assert(roundi(tree.get_rect().end.y) in [176,190,182,624,648,912,936,1200,1224],str(tree.get_rect()))
	var nav := Navigation.new()
	nav.enter("day_pingjiang",Vector2(768,224),{"follow":Vector2.ZERO},host)
	var houses := 0
	var bridges := 0
	var centres := {}
	for prop: Node3D in view.district.get_children():
		assert(prop.scene_file_path.begins_with("res://assets/art/props/pingjiang_3d/"))
		assert(prop.scene_file_path.ends_with(".glb"))
		var centre := view.map_point(prop.global_position).round()
		assert(not centres.has(centre))
		centres[centre] = true
		view.track_camera(centre - CENTRE)
		assert(prop.visible and view.camera.unproject_position(prop.global_position).distance_to(CENTRE)<0.01)
		var bounds := _project(prop,view.camera)
		assert(Rect2(Vector2.ZERO,Vector2(viewport.size)).encloses(bounds))
		var box := Rect2(bounds.position-CENTRE+centre,bounds.size)
		print(prop.name, " map ", centre, " geometry ", box)
		if prop.name.begins_with("Bridge"):
			assert(centre.x in nav.layout.bridges and centre.y==336)
			assert(box.encloses(Rect2(centre.x-36,240,72,200)))
			assert(box.size.x<=132 and box.size.y<=270)
			_cross(nav,Vector2(centre.x,232),Vector2(centre.x,448))
			bridges += 1
		elif prop.name.begins_with("Crossing"):
			assert(centre.y in nav.layout.crossings and centre.x==736)
			assert(box.encloses(Rect2(598,centre.y-35,276,70)))
			assert(box.size.x<=294 and box.size.y<=172)
			_cross(nav,Vector2(584,centre.y),Vector2(888,centre.y))
			bridges += 1
		else:
			assert(absf(prop.transform.basis.x.z)<0.0001 and absf(prop.transform.basis.z.x)<0.0001)
			var y := centre.y-129
			assert(int(centre.x) in [96,416,1056,1440] and y in nav.layout.blocks)
			assert(not nav.walkable(centre))
			assert(Rect2(centre.x-106,y-10,212,181).encloses(box))
			assert(box.size.x>=166 and box.size.y>=137)
			var plaque := prop.get_node(prop.get_meta("plaque")) as Label
			assert(plaque.visible and plaque.get_rect().has_point(view.position+view.camera.unproject_position(prop.to_global(view.PLAQUE))))
			assert(is_equal_approx(plaque.self_modulate.a,1.0))
			houses += 1
	assert(bridges == 5 and houses == 12)
	# The second row of signs would collide with the bottom HUD on the arch.
	view.track_camera(Vector2(736,768)-Vector2(320,208))
	var lower := view.district.get_node("House_3") as Node3D
	var lettering := lower.get_node(lower.get_meta("plaque")) as Label
	assert(lettering.visible and is_zero_approx(lettering.self_modulate.a))
	# Sweep both axes, including the last clamped screen. The original 8°
	# lens passed a centre-only check but bent the banks toward the corners.
	var house := view.district.get_node("House") as Node3D
	var home := house.transform
	var max_visible := 0
	var max_error := 0.0
	var edge := Vector2(nav.layout.size[0],nav.layout.size[1]) - view.size
	for x in range(0,int(edge.x)+32,32):
		for y in range(0,int(edge.y)+32,32):
			var origin := Vector2(x,y).min(edge)
			view.track_camera(origin)
			assert(view.position == origin)
			var visible := 0
			for prop: Node3D in view.district.get_children():
				if prop.visible:
					visible += 1
					max_error = maxf(max_error,_registration_error(view.camera,prop.global_position,origin))
			max_visible = maxi(max_visible,visible)
	assert(max_visible > 0 and max_visible < 17)
	assert(max_error < 0.005,str("Worst district pan error in native pixels: ",max_error))
	print("Peak coarse visibility ",max_visible," / 17. Maximum pan error: ",max_error," native px.")
	house.position.x += 1.0
	view.track_camera(Vector2(96,500))
	await process_frame
	assert(is_equal_approx(house.position.x, home.origin.x+1))
	host.select("day_suzhou_market")
	host.select("day_pingjiang")
	await process_frame
	var returned := host.current.get_node("Environment/DistrictView") as DistrictView
	assert(returned.district.get_node("House").transform == home)
	assert(returned.camera.is_current() and returned.district.get_child_count()==17)
	print("Pingjiang passed: one live district, five bidirectional crossings and tap routes, twelve houses, culling and re-entry")
	quit()

func _project(prop: Node3D, camera: Camera3D) -> Rect2:
	var box := Rect2(CENTRE,Vector2.ZERO)
	var pieces := prop.find_children("*","MeshInstance3D",true,false)
	assert(pieces.size()>=4)
	for item: MeshInstance3D in pieces:
		var paint := item.get_active_material(0) as StandardMaterial3D
		assert(paint.albedo_texture != null and paint.albedo_texture.get_size() == Vector2(32,32))
		assert(paint.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED)
		for v: Vector3 in item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			box = box.expand(camera.unproject_position(item.to_global(v)))
	return box

func _registration_error(camera: Camera3D, point: Vector3, origin: Vector2) -> float:
	# Check both the foot and a raised 2 m chord, independently of map_point().
	var pitch := deg_to_rad(48.0)
	var foot := Vector2(point.x,point.z*sin(pitch))*24.0 - origin
	var error := camera.unproject_position(point).distance_to(foot)
	for dx: float in [-1.0,1.0]:
		var top := camera.unproject_position(point+Vector3(dx,2.0,0.0))
		error = maxf(error,top.distance_to(foot+Vector2(dx,-2*cos(pitch))*24.0))
	return error

func _cross(nav, start: Vector2, end: Vector2) -> void:
	assert(nav.walkable(start) and nav.walkable(end))
	assert(nav.move(start,end-start) == end)
	assert(nav.move(end,start-end) == start)
	var next: Vector2 = nav.route(start,end,[])
	assert(next != Vector2.ZERO and nav.path[-1] == end)
	next = nav.route(end,start,[])
	assert(next != Vector2.ZERO and nav.path[-1] == start)
