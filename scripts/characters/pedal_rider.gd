extends RefCounted
## Same character and ground point on and off the shared bike. A paced pedal
## atlas is composed once per chosen appearance, not on each rendered frame.
const Suitcase := preload("res://scripts/characters/suitcase_style.gd")
const BIKE := preload("res://assets/art/vehicles/pedal_bike.png")
const POSES := preload("res://assets/art/characters/body/pedal_pose.png")
const TAO := preload("res://assets/art/characters/story/lin_tao.png")
const SIZE := Vector2i(72,76)
const CONTACT := Vector2(36,71)
const IDLE := 4
const BLINK := 5
const FPS := 8.0
const GRIPS := [Vector2i(25,47), Vector2i(22,42), Vector2i(25,42), Vector2i(49,42)]
const SEATED_Y := 7 # Integer offset; rigid head, torso, hair and bag frames.

static func phase(moving: bool, cadence: float, blink := false) -> int:
	return int(cadence*FPS)%4 if moving else (BLINK if blink else IDLE)

static func paint(canvas: CanvasItem, traveller: Texture2D, ground: Vector2, face: int, moving: bool, cadence: float, blink := false, luggage := false, colour := Suitcase.YELLOW) -> void:
	var label := "seated_pedal_with_case_%d" % colour if luggage else "seated_pedal"
	if not traveller.has_meta(label):
		traveller.set_meta(label, ImageTexture.create_from_image(compose(traveller,luggage,colour)))
	var sprite: Texture2D = traveller.get_meta(label)
	canvas.draw_texture_rect_region(sprite,Rect2(ground-CONTACT,SIZE),Rect2(Vector2i(face,phase(moving,cadence,blink))*SIZE,SIZE))

static func paint_parked(canvas: CanvasItem, ground: Vector2, face: int) -> void:
	canvas.draw_texture_rect_region(BIKE,Rect2(ground-CONTACT,SIZE),Rect2(Vector2i(face,7)*SIZE,SIZE))

static func _strip(source: Texture2D, width: int, height: int) -> Image:
	var source_pixels := source.get_image().get_region(Rect2i(0,0,width*4,height))
	source_pixels.resize(160,60,Image.INTERPOLATE_NEAREST)
	return source_pixels

static func _colour(image: Image, point: Vector2i, fallback: Color) -> Color:
	var sample := image.get_pixelv(point)
	return sample if sample.a>=.8 and sample.v>.15 else fallback

static func _uniform(art: Image, source: Texture2D, tao: bool) -> void:
	const INK_SLEEVE := 0x356299ff
	const LOW_SLEEVE := 0x213759ff
	const HIGH_SLEEVE := 0x4e81b0ff
	const SKIN := 0xebbd87ff
	const LOW_SKIN := 0xa97658ff
	var skin: Color = source.get_meta("pedal_skin",Color("#fac59b"))
	var sleeves: Array = source.get_meta("pedal_sleeves",[Color("#288d85"),Color("#2c8f88"),Color("#288d85"),Color("#2e948c")] if tao else [Color("#ad664f"),Color("#ad664f"),Color("#ad664f"),Color("#ad664f")])
	for face in 4:
		var sleeve: Color = sleeves[face]
		var palette := {INK_SLEEVE:sleeve,LOW_SLEEVE:sleeve.darkened(.33),HIGH_SLEEVE:sleeve.lightened(.20),SKIN:skin,LOW_SKIN:skin.darkened(.28)}
		for y in range(10*SIZE.y,12*SIZE.y):
			for x in range(face*SIZE.x,(face+1)*SIZE.x):
				var value := art.get_pixel(x,y).to_rgba32()
				if palette.has(value):
					art.set_pixel(x,y,palette[value])

static func sleeves(clothes: Image) -> Array[Color]:
	var sample := clothes.get_region(Rect2i(0,0,256,96))
	sample.resize(160,60,Image.INTERPOLATE_NEAREST)
	var values: Array[Color] = []
	for face in 4:
		var point := Vector2i(face*40+[11,19,28,19][face],37)
		values.append(_colour(sample,point,Color("#485974")))
	return values

static func _blit(target: Image, layer: Image, dest: Vector2i, face: int, row: int) -> void:
	target.blend_rect(layer,Rect2i(Vector2i(face,row)*SIZE,SIZE),dest)

static func _body(target: Image, upper: Image, pack: Image, dest: Vector2i, face: int, rolling: bool) -> void:
	var contact_x: int = [36,47,36,24][face]
	var sign_x := -1 if face==1 else (1 if face==3 else 0)
	for line in range(44):
		# Rigid face/hair; gradually straighten the waist around the saddle.
		var tilt := sign_x*roundi(float(clampi(42-line,0,12))*.55)
		var reach := (1 if rolling else 0) if face==2 else 0
		target.blend_rect(upper,Rect2i(face*40,line,40,1),dest+Vector2i(contact_x-20+tilt,line+SEATED_Y-reach))
	if pack:
		# Restore the bottom of long straps and day packs from their
		# actual art alone, without reintroducing the vertical standing legs.
		for line in range(44,50):
			target.blend_rect(pack,Rect2i(face*40,line,40,1),dest+Vector2i(contact_x-20,line+SEATED_Y))

static func compose(source: Texture2D, luggage := false, colour := Suitcase.YELLOW) -> Image:
	var tao := source==TAO
	var width := 128 if tao else 64
	var height := 192 if tao else 96
	var normal := _strip(source,width,height)
	var closed := _strip(source.get_meta("blink"),width,height) if source.has_meta("blink") else normal
	var pack: Image
	if source.has_meta("pedal_pack"):
		pack=source.get_meta("pedal_pack")
	var poses := POSES.get_image().duplicate() as Image
	_uniform(poses,source,tao)
	var bike := BIKE.get_image()
	var case_atlas := Suitcase.ART.get_image() if luggage else null
	var atlas := Image.create_empty(SIZE.x*4,SIZE.y*6,false,Image.FORMAT_RGBA8)
	for step in 6:
		var wheel := mini(step,IDLE)
		for face in 4:
			var dest := Vector2i(face,step)*SIZE
			_blit(atlas,bike,dest,face,wheel)
			if luggage and face!=2:
				atlas.blend_rect(case_atlas,Suitcase.bike_region(colour,face),dest) # not a free hand
			if face==2:
				_blit(atlas,bike,dest,face,5) # bars naturally farther away in rear view
			_blit(atlas,poses,dest,face,wheel)
			_body(atlas,closed if step==BLINK else normal,pack,dest,face,step<IDLE)
			if luggage and face==2:
				atlas.blend_rect(case_atlas,Suitcase.bike_region(colour,face),dest) # nearer than the seat
			_blit(atlas,poses,dest,face,wheel+5)
			_blit(atlas,poses,dest,face,10)
			if face!=2:
				_blit(atlas,bike,dest,face,5)
			_blit(atlas,poses,dest,face,11) # fingers close over the grip edges
	return atlas
