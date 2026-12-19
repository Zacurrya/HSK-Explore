extends RefCounted
## Compose only when a traveller first mounts. The same original Traveller
## sheet supplies the head, actual profile, jacket, bag, sleeve and skin.
const VEHICLE := preload("res://assets/art/vehicles/electric_moped.png")
const RIDER := preload("res://assets/art/characters/body/moped_rider.png")
const SIZE := Vector2i(64,72)
const CONTACT := Vector2(32,69)
const PARKED := 4
const BLINK := 5
const FPS := 12.0

static func paint(canvas: CanvasItem, traveller: Texture2D, ground: Vector2, face: int, moving: bool, step_time: float, blink: bool) -> void:
	if not traveller.has_meta("seated_moped"):
		traveller.set_meta("seated_moped",ImageTexture.create_from_image(compose(traveller)))
	var phase := int(step_time*FPS)%4 if moving else (BLINK if blink else PARKED)
	canvas.draw_texture_rect_region(traveller.get_meta("seated_moped"),Rect2(ground-CONTACT,SIZE),Rect2(Vector2i(face,phase)*SIZE,SIZE))

static func _strip(texture: Texture2D) -> Image:
	var strip := texture.get_image().get_region(Rect2i(0,0,256,96))
	strip.resize(160,60,Image.INTERPOLATE_NEAREST)
	return strip

static func vehicle_sheet(shell_colours: Dictionary = {}) -> Image:
	var vehicle := VEHICLE.get_image()
	if shell_colours.is_empty():return vehicle
	vehicle=vehicle.duplicate()
	for y in vehicle.get_height():
		for x in vehicle.get_width():
			var key := vehicle.get_pixel(x,y).to_rgba32()
			if shell_colours.has(key):vehicle.set_pixel(x,y,shell_colours[key])
	return vehicle

static func compose(traveller: Texture2D, shell_colours: Dictionary = {}) -> Image:
	var strip := _strip(traveller)
	var closed := _strip(traveller.get_meta("blink")) if traveller.has_meta("blink") else strip
	var gear := RIDER.get_image().duplicate() as Image
	var sleeve := strip.get_pixel(12,39)
	var skin := strip.get_pixel(20,29)
	var dye := {
		0x405393ff:sleeve, 0x637bbfff:sleeve.lightened(.22), 0x2d3464ff:sleeve.darkened(.4),
		0xf6ba8dff:skin, 0xb9715cff:skin.darkened(.3)
	}
	for y in range(34,gear.get_height()):
		for x in gear.get_width():
			var key := gear.get_pixel(x,y).to_rgba32()
			if dye.has(key):
				gear.set_pixel(x,y,dye[key])
	var vehicle := vehicle_sheet(shell_colours)
	var atlas := Image.create_empty(SIZE.x*4,SIZE.y*6,false,Image.FORMAT_RGBA8)
	for phase in 6:
		for face in 4:
			var dest := Vector2i(face,phase)*SIZE
			var wheels := phase if phase<PARKED else 0
			atlas.blit_rect(vehicle,Rect2i(Vector2i(face,wheels)*SIZE,SIZE),dest)
			var avatar := closed if phase==BLINK else strip
			var anchor := dest + Vector2i([12,18,12,6][face],0)
			# Tuck tall hair into the helmet. Trim standing arms below the
			# shoulder: keep the near pack on the correct side in both profiles.
			atlas.blend_rect(avatar,Rect2i(face*40,16,40,18),anchor+Vector2i(0,16))
			var x: int = [12,9,12,0][face]
			var width: int = [16,31,16,31][face]
			atlas.blend_rect(avatar,Rect2i(face*40+x,34,width,12),anchor+Vector2i(x,34))
			var overlay := Vector2i(face,1 if phase>=PARKED else 0)*SIZE
			atlas.blend_rect(gear,Rect2i(overlay,SIZE),dest)
	return atlas
