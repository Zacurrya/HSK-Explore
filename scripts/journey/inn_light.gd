extends Node2D
## The same authored room and footprints survive the change of light.
func set_morning(awake: bool) -> void:
	$Environment/Night.visible = not awake
	$Environment/Morning.visible = awake
	$Environment/Sunlight.visible = awake
	$Environment.modulate = Color.WHITE if awake else Color("#eddad2")
