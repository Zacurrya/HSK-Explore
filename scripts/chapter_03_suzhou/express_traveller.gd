extends "res://scripts/characters/depth_traveller.gd"
## A 2D seated pose uses the chosen avatar's same hair, face, outfit and shoes.
## Seat back/cushion are below this CanvasItem; the seat's armrest is above it.
const Traveller := preload("res://scripts/characters/traveller.gd")
var fabric := Color("#59606b")
var shoes := Color("#394250")
var appearance: Texture2D

func _draw() -> void:
	if not is_instance_valid(world):
		return
	var seat: Vector2 = world.express_seat
	if seat==Vector2.ZERO or not is_instance_valid(world.traveller):
		super._draw()
		return
	var skin: Texture2D = Traveller.idle(world.traveller,world.elapsed)
	var o: Vector2 = seat-world.feet.round()
	if appearance != world.traveller:
		appearance = world.traveller
		var source: Image = appearance.get_image()
		var fold := source.get_pixel(224,79)
		var boot := source.get_pixel(228,87)
		if fold.a>.9:
			fabric = fold
		if boot.a>.9:
			shoes = boot
	var line_color := Color("#273341")
	# Two folded legs, bent at the knee. Foot soles land inside this row's pitch.
	draw_colored_polygon(PackedVector2Array([o+Vector2(16,28),o+Vector2(32,29),o+Vector2(40,34),o+Vector2(41,45),o+Vector2(46,46),o+Vector2(46,50),o+Vector2(35,50),o+Vector2(32,40),o+Vector2(21,39),o+Vector2(17,34)]),line_color)
	draw_colored_polygon(PackedVector2Array([o+Vector2(19,30),o+Vector2(30,30),o+Vector2(38,35),o+Vector2(39,45),o+Vector2(36,45),o+Vector2(32,38),o+Vector2(21,37)]),fabric)
	draw_colored_polygon(PackedVector2Array([o+Vector2(21,34),o+Vector2(34,35),o+Vector2(37,40),o+Vector2(37,49),o+Vector2(42,49),o+Vector2(43,52),o+Vector2(31,52),o+Vector2(29,43),o+Vector2(21,41)]),line_color)
	draw_colored_polygon(PackedVector2Array([o+Vector2(22,35),o+Vector2(33,37),o+Vector2(35,42),o+Vector2(35,48),o+Vector2(32,48),o+Vector2(30,42),o+Vector2(22,39)]),fabric.lightened(.09))
	draw_rect(Rect2(o+Vector2(37,46),Vector2(8,3)),shoes)
	draw_rect(Rect2(o+Vector2(32,49),Vector2(9,2)),shoes)
	paint_texture_rect_region(skin,Rect2(o+Vector2(1,-13),Vector2(40,42)),Rect2(192,0,64,67))
