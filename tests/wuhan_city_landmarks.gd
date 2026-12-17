extends SceneTree
const Host := preload("res://scripts/journey/location_host.gd")
const RECIPE := "res://tools/recipes/wuhan_city_landmarks.json"
var errors := 0
func _initialize() -> void:
	call_deferred("_test")
func _check(condition: bool, failure: String) -> void:
	if not condition:
		errors += 1
		push_error(failure)
func _test() -> void:
	var host := Host.new()
	root.add_child(host)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	for room in data.scenes:
		host.select(String(room.location))
		var place := host.current
		var part := place.get_node("Environment/NativeDestinationLandmarks") as Node2D
		var vp := part.get_node("StreetRender/SharedWuhanWorld") as SubViewport
		var cam := vp.get_camera_3d()
		_check(vp.transparent_bg and vp.gui_disable_input and cam!=null and cam.projection==Camera3D.PROJECTION_ORTHOGONAL,String(room.location)+": shared camera contract")
		_check(place.find_children("*","SubViewport",true,false).size()==1,String(room.location)+": exactly one shared viewport")
		for art in room.items:
			var piece := vp.get_node("EditableLandmarks/"+String(art.name)) as Node3D
			var projected := cam.unproject_position(piece.global_position)+part.position
			_check(piece.find_children("*","MeshInstance3D",true,false).size()>=8,String(art.name)+": editable native parts, not screenshots")
			_check(projected.distance_to(piece.get_meta("original_foot"))<0.15,String(art.name)+": aligned native projection")
			if art.has("footprint"):
				var ground := place.get_node("Collisions/"+String(art.footprint)) as StaticBody2D
				_check(ground.position.distance_to(projected)<0.15,String(art.name)+": existing collision footprint preserved")
	for node in host.current.get_node("Exits").get_children():
		_check(node is Marker2D,"Gallery exit stays native")
	if errors==0:
		print("One shared editable 3D view per Wuhan destination; original footprint anchors passed")
	quit(0 if errors==0 else 1)
