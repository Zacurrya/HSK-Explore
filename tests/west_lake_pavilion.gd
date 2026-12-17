extends SceneTree
## Validates editable live 3D art without assuming a GPU or changing quest state.
const LAKE := preload("res://scenes/chapter_04_hangzhou/west_lake_walk.tscn")
var errors := 0

func _initialize() -> void:
	call_deferred("_test")

func _check(valid: bool, failure: String) -> void:
	if not valid:
		push_error(failure)
		errors += 1

func _test() -> void:
	var place := LAKE.instantiate()
	root.add_child(place)
	var layer := place.get_node("Environment/Landmarks3D") as Node2D
	var box: Rect2 = layer.get_meta("platform_bounds")
	_check(box==Rect2(1024,288,160,96),"Survey-inspired model is given an offshore plinth, not a one-tile moat")
	var viewports := place.find_children("*","SubViewport",true,false)
	_check(viewports.size()==1,"Keep a single shared 3D view for this scene")
	var v := viewports[0] as SubViewport
	var camera := v.get_camera_3d()
	_check(v.transparent_bg and v.own_world_3d and v.gui_disable_input, "Transparent isolated scenery viewport")
	_check(camera!=null and camera.projection==Camera3D.PROJECTION_ORTHOGONAL,"One orthographic camera")
	var model := v.get_node("WestLakePavilion") as Node3D
	_check(model.find_children("*","MeshInstance3D",true,false).size()>45,"The pavilion is native editable geometry, not a sprite")
	_check(model.get_node("LowerRoof").get_child_count()>3 and model.get_node("UpperRoof").get_child_count()>3,"Double eaves retained")
	_check(model.find_children("LacquerColumn*","MeshInstance3D",true,false).size()==6,"Six native supporting columns")
	_check((model.get_node("TimberFrame/JixianName") as Label3D).text=="集贤亭","Jixian pavilion nameboard")
	_check(layer.get_node("PavilionRender").texture_filter==CanvasItem.TEXTURE_FILTER_NEAREST,"Preserve nearest-filtered output")
	var layers := place.get_node("Environment/Terrain/RailAndStructures") as TileMapLayer
	for x in range(25,28):
		for y in range(17,19):
			_check(layers.get_cell_source_id(Vector2i(x,y))==-1,"The 3D pavilion replaces, not overlays, its old hut tiles")
	if camera!=null:
		var left := camera.unproject_position(model.to_global(Vector3(-1.22,1.1,1.1)))
		var right := camera.unproject_position(model.to_global(Vector3(1.22,1.1,1.1)))
		_check(absf(left.y-right.y)<0.1,"Front posts and eave share a level screen line")
		_check(right.x-left.x>94 and right.x-left.x<112,"Front opening must admit full-size visitors: "+str(right.x-left.x))
		var landing := place.get_node("Environment/JixianLanding") as Marker2D
		var toe := model.get_node("StonePlatform/JettyToe") as Marker3D
		var picture_origin: Vector2 = layer.position+layer.get_node("PavilionRender").position
		_check(Rect2(Vector2.ZERO,Vector2(v.size)).has_point(camera.unproject_position(toe.global_position)),"Toe cannot be clipped by the model viewport")
		var projected := camera.unproject_position(toe.global_position)+picture_origin
		_check(absf(projected.x-landing.position.x)<1.0 and absf(projected.y-landing.position.y)<7.0,
			"Stone jetty seats against the center of the solid walkway: "+str(projected))
		for x: float in [-1.75, 1.75]:
			for z: float in [-1.54, 1.54]:
				var foot := camera.unproject_position(Vector3(x,0,z))+picture_origin
				_check(box.grow(3).has_point(foot),"Projected pavilion foot fits its original blocker: "+str(foot))
	_check(place.get_node("Exits/Next").get_meta("destination")=="longjing_tea_village","Keep existing chapter progression")
	_check(place.get_node("NPCs/boat_visitor").get_meta("dialogue_id")=="hangzhou.story.boat_visitor.22","Keep existing story binding")
	if errors==0:
		print("West Lake: single live 3D pavilion viewport, editable geometry, enlarged foot-registered platform, front-facing posts and unchanged progression passed")
	quit(0 if errors==0 else 1)
