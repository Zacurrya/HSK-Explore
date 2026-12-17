extends SubViewportContainer
## One transparent screen-size render for the editable rolling stock.
## The existing 2D map owns all walking, signage, input and station logic.

@onready var camera: Camera3D = $Render/Camera

func track_map(origin: Vector2) -> void:
	position = origin
	var centre := origin + size * 0.5
	var pixels_per_metre := size.y / camera.size
	camera.position = Vector3(centre.x / pixels_per_metre,
			-centre.y / (pixels_per_metre * camera.basis.z.z), 0.0) + camera.basis.z * 64.0
