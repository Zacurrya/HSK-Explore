extends Node2D
## Only animate lighting over the authored yard. Keep the walker, workshop
## and parked vehicle still while night gives way to the first morning ride.
func daybreak() -> void:
	var light := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	light.tween_property($Environment/Horizon/Dusk,"modulate:a",0.0,1.3)
	light.tween_property($Environment/Town,"modulate",Color(1.18,1.11,1.02),1.3)
	light.tween_property($Environment/Town/WorkshopLight,"modulate:a",0.0,1.3)
	light.tween_property($Environment/Town/Lantern,"modulate:a",0.0,1.3)
