extends SceneTree
## Starts from the same playable preview scene as the user's picker; no saves.
const Preview := preload("res://scenes/chapter_09_chongqing/liziba_preview.tscn")
var route
var outward := ""

func _initialize() -> void:
	call_deferred("_run")

func _wait_room(id: String) -> void:
	for i in 220:
		await process_frame
		if route.room_id==id and not route.changing:
			return
	assert(false,str([route.room_id,id,route.changing]))

func _tap_exit(key: String, expect: String) -> void:
	var marker: Marker2D = route.space.get_node("Exits/"+key)
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = marker.position
	root.push_input(touch)
	for i in 490:
		route._physics_process(1.0/60.0)
		if route.changing or route.ride_time>=0.0 or outward!="":
			break
	if expect=="ride":
		assert(route.ride_time>=0)
	elif expect.begins_with("cq_jiaochangkou"):
		assert(outward==expect)
	else:
		await _wait_room(expect)

func inspect_native() -> void:
	var stage: Node3D = route.train.get_parent()
	var train: Node3D = route.train
	var beam: MeshInstance3D = stage.get_node("GuideBeam0")
	var top := beam.position.y+(beam.mesh as BoxMesh).size.y*.5
	assert(is_equal_approx(top,train.position.y))
	assert(is_equal_approx((beam.mesh as BoxMesh).size.z,.85))
	assert(is_equal_approx(train.get_meta("rail_to_floor_m"),1.13))
	assert(train.get_child_count()==4)
	var car: Node3D = train.get_child(0)
	var high := -100.0
	var low := 100.0
	var checked := 0
	for node in car.find_children("*","MeshInstance3D",true,false):
		var instance := node as MeshInstance3D
		var faces := instance.mesh.get_faces()
		for i in range(0,faces.size(),3):
			var cross_min := 10.0
			var cross_max := -10.0
			var depth := 10.0
			for j in 3:
				var point := train.to_local(instance.to_global(faces[i+j]))
				cross_min=minf(cross_min,point.z)
				cross_max=maxf(cross_max,point.z)
				depth=minf(depth,point.y)
				high=maxf(high,point.y)
				low=minf(low,point.y)
			if depth<-.015:
				assert(cross_min>=.426 or cross_max<=-.426, str([depth,cross_min,cross_max]))
			checked += 1
	assert(checked>200 and high<=3.85 and low>=-1.30)
	var lintel := stage.get_node("PortalLintel") as MeshInstance3D
	var podium := stage.get_node("TowerPodium") as MeshInstance3D
	assert(lintel.position.y-(lintel.mesh as BoxMesh).size.y*.5 > top+high)
	assert(podium.position.y+(podium.mesh as BoxMesh).size.y*.5 < top+low)
	# Confirm both cheeks physically stay outside the whole car swept volume.
	for node_name in ["LeftPortalCheek","RightPortalCheek"]:
		var wall := stage.get_node(node_name) as MeshInstance3D
		assert(wall.position.z-(wall.mesh as BoxMesh).size.z*.5>1.55)
	var prev := train.position.x
	route._physics_process(.6)
	assert(train.position.x>prev and is_equal_approx(train.position.y,top))

func _run() -> void:
	root.size=Vector2i(640,360)
	root.content_scale_size=Vector2i(640,360)
	Engine.time_scale = 3.0
	for key in ["Stairs","Lift"]:
		outward = ""
		route=Preview.instantiate()
		route.force_touch=true
		root.add_child(route)
		route.set_physics_process(false)
		route.route_exited.connect(func(id: String): outward=id)
		assert(route.room_id=="cq_liziba_viewpoint" and route.feet==Vector2(79,240))
		assert(route.get_node("Traveller/Player").texture!=null)
		inspect_native()
		var start: Vector2 = route.feet
		Input.action_press("ui_right")
		for i in 21: route._physics_process(1.0/60.0)
		Input.action_release("ui_right")
		assert(route.feet.x>start.x)
		await _tap_exit(key,"cq_liziba_"+key.to_lower())
		await _tap_exit("Landing" if key=="Stairs" else "Doors","cq_liziba_concourse")
		var landing := "FromStairs" if key=="Stairs" else "FromLift"
		assert(route.feet==route.space.get_node("SpawnPoints/"+landing).position)
		await _tap_exit("Platform","cq_liziba_platform")
		for i in 80: route._physics_process(1.0/60.0)
		assert(route.train.get_parent().get_node("OpenTrainVestibule").visible)
		var door: Node3D = route.train.get_node("DrivingCab")
		assert(absf(door.to_global(Vector3(4.12,1.13,0)).x-7.82)<.03)
		await _tap_exit("Train","ride")
		assert(not route.get_node("Traveller").visible and route.interact_button.text.begins_with("Skip"))
		if key=="Stairs":
			for i in 350:
				route._physics_process(1.0/60.0)
				if route.changing:
					break
		else:
			route.interact_button.pressed.emit()
		await _wait_room("cq_liziba_arrival")
		assert(route.feet==route.space.get_node("SpawnPoints/from_liziba").position)
		await _tap_exit("UpperStreet","cq_jiaochangkou_upper")
		assert(outward=="cq_jiaochangkou_upper")
		route.queue_free()
		await process_frame
	print("Liziba preview: original avatar, keyboard and touch, both vertical connectors, native Line 2 straddle clearance/door, normal and skipped ride, Jiaochangkou handoff passed.")
	quit()
