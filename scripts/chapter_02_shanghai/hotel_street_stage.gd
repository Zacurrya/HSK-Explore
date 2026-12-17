@tool
extends Node2D
## The same live orthographic block frames the taxi arrival and walk to 7-Eleven.
## Actor motion, bicycles, interaction and wet-weather effects stay in 2D.
const PX := 32.0
const GROUND_Y := 190.0
const CAMERA_DISTANCE := 28.0
const VIEW_WIDTH := 640.0

@onready var frame: SubViewportContainer = $Frame
@onready var front: SubViewport = $Front
@onready var camera: Camera3D = $Frame/Back/Camera
@onready var foreground_camera: Camera3D = $Front/OcclusionCamera
@onready var buildings: Node3D = $Frame/Back/World/Architecture
@onready var trees: Node3D = $Frame/Back/World/Trees
@onready var foreground_trees: Node3D = $Front/World/Trees
@onready var footprints: Node2D = $Footprints
var footprint_rects: Array[Rect2] = []
var foreground_visible := false

func _ready() -> void:
	# Construct the collision view from saved shapes once, not from a second tree list.
	for body in footprints.get_children():
		var shape := body.get_node("Shape") as CollisionShape2D
		var extent := (shape.shape as RectangleShape2D).size
		footprint_rects.append(Rect2(body.position+shape.position-extent/2,extent))
	track(Vector2.ZERO, Vector2(320,300))

func track(origin: Vector2, feet: Vector2) -> void:
	frame.position = origin
	var ground := Vector3((origin.x+VIEW_WIDTH/2)/PX, 0,
		(origin.y+180.0-GROUND_Y)/(camera.basis.z.y*PX))
	camera.position = ground + camera.basis.z * CAMERA_DISTANCE
	foreground_camera.position = camera.position
	var min_x := origin.x - 238.0
	var max_x := origin.x + VIEW_WIDTH + 238.0
	for building in buildings.get_children():
		building.visible = building.position.x*PX > min_x and building.position.x*PX < max_x
	foreground_visible = false
	for i in trees.get_child_count():
		var tree := trees.get_child(i) as Node3D
		var occluder := foreground_trees.get_child(i) as Node3D
		var foot: Vector2 = tree.get_meta("foot")
		var on_screen := foot.x>min_x and foot.x<max_x
		var in_front := not Engine.is_editor_hint() and feet.y<foot.y
		tree.visible = on_screen and not in_front
		occluder.visible = on_screen and in_front
		foreground_visible = foreground_visible or occluder.visible
	front.render_target_update_mode = SubViewport.UPDATE_ALWAYS if foreground_visible else SubViewport.UPDATE_DISABLED

func foreground_texture() -> Texture2D:
	return front.get_texture() if foreground_visible else null

func collide(from: Vector2, to: Vector2) -> Vector2:
	var result := from
	for axis in range(2):
		var next := result
		next[axis] = to[axis]
		var blocked := false
		for bounds in footprint_rects:
			if bounds.has_point(next):
				blocked = true
				break
		if not blocked:
			result = next
	return result
