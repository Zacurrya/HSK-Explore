extends "res://scripts/characters/depth_traveller.gd"
## Keep the selected traveller's actual face and outfit while seated.
const Traveller := preload("res://scripts/characters/traveller.gd")
const Lap := preload("res://assets/art/props/express_coach/bay/lap.png")
const Arms := preload("res://assets/art/props/express_coach/bay/facing_arms.png")

func _draw() -> void:
	if not is_instance_valid(world):
		return
	if world.express_seat==Vector2.ZERO or not is_instance_valid(world.traveller):
		super._draw()
		return
	var origin: Vector2 = world.express_seat-world.feet.round()
	var skin: Texture2D = Traveller.idle(world.traveller,world.elapsed)
	draw_texture(Lap,origin+Vector2(9,28))
	paint_texture_rect_region(skin,Rect2(origin+Vector2(1,-11),Vector2(41,42)),Rect2(0,0,64,65))
	draw_texture(Arms,origin)
