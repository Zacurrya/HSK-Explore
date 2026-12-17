extends "res://scripts/journey/layout_canvas.gd"
## A native Y-sort anchor for locations with tall, walk-past scenery. This is
## the same traveller, shadow and luggage paint as in the shared world canvas.
var world: Node2D

func track(source: Node2D, world_origin_x: float) -> void:
	world = source
	position = world.feet.round()-Vector2(world_origin_x,0)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(world):
		return
	world.paint_traveller_shadow(self,Vector2.ZERO)
	world.paint_traveller(self,Vector2.ZERO)
