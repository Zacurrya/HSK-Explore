extends Node2D
## A shared orthographic stage for the saved historic meshes. The existing 2D
## camera moves the whole stage as before; this view gives nearby streets
## a little parallax and shows the return walls without moving collision.
@onready var world: SubViewport = $Interior/World
@onready var view: Camera3D = $Interior/World/Camera
@onready var home: Transform3D = view.transform
var last_x := INF
var street_view := true

func _process(_delta: float) -> void:
	if not street_view:
		return
	var at := get_global_transform_with_canvas().origin
	var viewport_width := get_viewport_rect().size.x
	var viewport_height := get_viewport_rect().size.y
	if at.y >= viewport_height or at.y+world.size.y<=0:
		world.render_target_update_mode = SubViewport.UPDATE_DISABLED
		last_x = INF
		return
	var gaze := clampf(viewport_width*0.5-at.x,0.0,float(world.size.x))
	var snap_x := snappedf(gaze,8.0)
	if snap_x==last_x:
		return
	last_x = snap_x
	aim((snap_x-float(world.size.x)*0.5)/float(world.size.x))
	world.render_target_update_mode = SubViewport.UPDATE_ONCE

func aim(sweep: float) -> void:
	var pivot := Vector3(40.0,home.origin.y,0)
	var basis := Basis(Vector3.RIGHT,-0.04)*Basis(Vector3.UP,0.22*sweep)
	view.transform = Transform3D(basis,pivot-basis*pivot)*home
