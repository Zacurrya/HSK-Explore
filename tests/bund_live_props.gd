extends SceneTree
## Verify the live streetscape is independent of the established walking layout.
const CITY := preload("res://scenes/chapter_02_shanghai/parts/bund_city.tscn")
const SPEC := "res://tools/recipes/bund_live_props.json"
var errors := 0

func _initialize() -> void:
	call_deferred("_check_scene")

func _check(condition: bool, why: String) -> void:
	if not condition:
		errors += 1
		push_error(why)

func _check_scene() -> void:
	var city := CITY.instantiate() as Node2D
	root.add_child(city)
	var overlay := city.get_node("Environment/LiveStreetProps") as Node2D
	var viewports := city.find_children("*","SubViewport",true,false)
	_check(viewports.size()==1,"All 16 live Bund props have one shared 3D framebuffer")
	var frame := overlay.get_node("StreetModelRender") as SubViewportContainer
	var v := viewports[0] as SubViewport
	_check(v.transparent_bg and v.own_world_3d and v.gui_disable_input,"A rendering-only transparent 3D layer")
	_check(frame.mouse_filter==Control.MOUSE_FILTER_IGNORE and frame.texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,
		"Don't intercept clicks or smooth pixel-art surfaces")
	_check(frame.stretch_shrink==1 and v.size==Vector2i(1920,680),"Budget one native-pixel framebuffer")
	var camera := v.get_camera_3d()
	_check(camera!=null and camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"One orthographic view")
	var model_group := v.get_node("VehiclesAndStreetscape")
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	_check(model_group.get_child_count()==16 and spec.items.size()==16,"Eight vehicles and eight lamps")
	var count := {"city_bus":0,"saloon":0,"taxi":0,"globe_lamp":0}
	for placement in spec.items:
		var prop := model_group.get_node(String(placement.name)) as Node3D
		var model := String(placement.model)
		count[model] += 1
		_check(prop.scene_file_path.ends_with("/"+model+".tscn"),"Each placement references its independent editable model")
		_check(prop.find_children("*","MeshInstance3D",true,false).size()>=20,"The model retains its own geometry")
		_check(not city.has_node("Environment/"+String(placement.name)),"No original sprite beneath the 3D prop")
		var anchor: Vector2 = prop.get_meta("authored_foot_2d")
		var projected := camera.unproject_position(prop.global_position)*float(frame.stretch_shrink)+overlay.position
		_check(projected.distance_to(anchor)<0.1,"Projection is registered to the authored 2D foot: "+String(placement.name))
		if placement.has("footprint"):
			var collision := city.get_node("Collisions/"+String(placement.footprint)) as StaticBody2D
			_check(projected.distance_to(collision.position)<0.1,"Lamp bases align with unchanged blockers")
		else:
			_check(projected.y>=512 and projected.y<=770,"Traffic stays within the established motor road")
			_check(not (projected.x>=384 and projected.x<=512) and not (projected.x>=1312 and projected.x<=1440),"No vehicle at a zebra crossing")
	_check(count=={"city_bus":2,"saloon":2,"taxi":4,"globe_lamp":8},"All requested variants preserved")
	for prefix in [["AvenueTree",7],["PlaneTree",4]]:
		for i in range(prefix[1]):
			var tree := city.get_node_or_null("Environment/"+prefix[0]+str(i)) as TextureRect
			_check(tree != null and tree.texture.resource_path.ends_with("/plane_tree.png"),"Original painted 2D trees are restored")
	if errors==0:
		print("Bund live props, single viewport, feet and blocker registration passed")
	quit(0 if errors==0 else 1)
