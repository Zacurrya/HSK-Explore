extends Control
## Southward view from the westbound ride. Together the two layers travel
## to the left (east), with a rigid window frame and no traveller overlay.
signal finished
const DURATION := 4.4
var played := false

func _ready() -> void:
	var motion := create_tween().set_parallel()
	motion.tween_property($Exterior,"position",$CameraEnd/Exterior.position,DURATION)
	motion.tween_property($Guideway,"position",$CameraEnd/Guideway.position,DURATION)
	motion.finished.connect(close)

func close() -> void:
	if played:
		return
	played = true
	finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
