@tool
extends Node2D
## Painted Huangpu street shared by the taxi drop-off and first-night walk.
const VIEW_WIDTH := 640.0
const TRAFFIC_BOUNDS := 1920.0 + 2.0 * 128.0

@onready var front: SubViewport = $Front
@onready var road: Node2D = $Road
var vehicle_x: Array[float] = []
var vehicle_speed: Array[float] = []
@onready var behind_actor: Node2D = $PaintedTrees
@onready var ahead_of_actor: Node2D = $Front/PaintedTrees
@onready var footprints: Node2D = $Footprints
var footprint_rects: Array[Rect2] = []
var foreground_visible := false
var painted_trees: Array[Sprite2D] = []

func _ready() -> void:
	for vehicle in road.get_children():
		vehicle_x.append(vehicle.position.x)
		vehicle_speed.append(float(vehicle.get_meta("speed")))
	set_process(not Engine.is_editor_hint())
	for tree in behind_actor.get_children():
		painted_trees.append(tree as Sprite2D)
	# Construct the collision view from saved shapes once, not from a second tree list.
	for body in footprints.get_children():
		var shape := body.get_node("Shape") as CollisionShape2D
		var extent := (shape.shape as RectangleShape2D).size
		footprint_rects.append(Rect2(body.position+shape.position-extent/2,extent))
	track(Vector2.ZERO, Vector2(320,300))

func _process(delta: float) -> void:
	# Keep authored positions fractional internally; snap sprites to the shared
	# pixel grid. Cars wrap only after their entire headlight beam has cleared.
	for i in vehicle_x.size():
		vehicle_x[i] = fposmod(vehicle_x[i]+vehicle_speed[i]*delta+128.0,TRAFFIC_BOUNDS)-128.0
		road.get_child(i).position.x = roundf(vehicle_x[i])

func track(origin: Vector2, feet: Vector2) -> void:
	ahead_of_actor.position = -origin
	var min_x := origin.x - 64.0
	var max_x := origin.x + VIEW_WIDTH + 64.0
	foreground_visible = false
	for tree in painted_trees:
		var foot := tree.position
		var on_screen := foot.x>min_x and foot.x<max_x
		var in_front := not Engine.is_editor_hint() and feet.y<foot.y
		var layer := ahead_of_actor if in_front else behind_actor
		if tree.get_parent()!=layer:
			# Only one copy of each saved sprite exists. The foreground canvas
			# is composited after the player but before the original rain pass.
			tree.reparent(layer,false)
		tree.visible = on_screen
		foreground_visible = foreground_visible or (in_front and on_screen)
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
