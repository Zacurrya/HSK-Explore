extends Node2D
## A single live orthographic world. The pivot keeps both rows of toe
## kicks inside the collision margin as the camera follows the traveller.
@onready var camera: Camera3D = $Interior/World/Camera
@onready var centre: Transform3D = camera.transform
@onready var interior: SubViewport = $Interior/World
@onready var door: Node3D = $Interior/World/Fixtures/DrinksFridge/Door
@onready var closed: float = door.rotation.y
@onready var water: Node2D = $Discoveries/Water
var open := false

func follow(feet: Vector2) -> void:
	var fraction := clampf((feet.x-interior.size.x*0.5)/(interior.size.x*0.5),-1,1)
	var pivot := Vector3(0,0,4.0)
	var orbit := Basis(Vector3.UP,0.028*fraction)
	camera.transform = Transform3D(orbit,pivot-orbit*pivot)*centre
	open = feet.distance_to(water.position+water.interaction_offset)<water.interaction_radius

func _process(delta: float) -> void:
	door.rotation.y = move_toward(door.rotation.y,closed-deg_to_rad(56 if open else 0),delta*3.5)

func occlude(canvas: Node2D, feet: Vector2, obstacles: Array[Rect2]) -> void:
	# Journey paints the traveller after the native location. Only composite the
	# overlap from this same 3D frame if the traveller is behind a low gondola.
	for box in obstacles:
		if feet.y>=box.end.y or feet.x<box.position.x-24 or feet.x>box.end.x+24:
			continue
		var band := Rect2(feet.x-24,box.position.y-46,48,46)
		canvas.draw_texture_rect_region(interior.get_texture(),band,band)
