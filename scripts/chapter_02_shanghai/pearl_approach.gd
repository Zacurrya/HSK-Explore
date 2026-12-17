extends "res://scripts/shared/hsr_station_arrival.gd"
## Reuse the chapter cutscene lifecycle, but ease a ground-level perspective
## lens instead of zooming an orthographic railway camera.
var ground_fov := 66.0

func _ready() -> void:
	super()
	ground_fov = camera.fov

func _process(delta: float) -> void:
	super(delta)
	if not closing:
		var tilt := smoothstep(0.16,0.94,clock/duration)
		camera.fov = lerpf(ground_fov,end_camera.fov,tilt)
