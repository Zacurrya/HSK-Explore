@tool
extends RefCounted
## The world's cast is separate from the selected player identity. Existing
## appearance indices are stable; optional tail: build (0..2), age (0..2).
const BODY := preload("res://assets/art/characters/body/people_body.png")
const HAIR := preload("res://assets/art/characters/hair/people_hair.png")
const TOPS := preload("res://assets/art/characters/tops/people_tops.png")
const BOUNDS := Rect2i(0,0,256,384)
const IDLE := Rect2i(0,0,256,96)
const HAIR_INK := ["302434","4c3339","673237","816844","595763","47405e"]
const IRIS := ["54404c","48747a","596b58","5d6f91","855b45"]
const FAMILY := [[0,0,5,1,2,1,0,1,0],[1,0,1,1,1,2,1,0,1],[2,2,2,0,3,0,0,1,0],[0,0,3,1,1,0,1,0,1]]
# 32 fixed identities for region_rect references. Slots 4..19 are workers.
const CAST := [
	[2,0,5,0,0,1,0,1,0],[1,0,1,1,1,2,1,0,0],[3,2,7,0,3,0,0,1,0],[0,3,3,1,1,0,1,0,1],
	[2,1,0,0,0,1,0,1,0],[3,0,4,0,0,2,1,0,0],[0,2,1,1,0,1,0,1,0],[1,0,7,0,0,2,1,0,0],
	[3,0,5,0,0,1,1,1,0],[2,0,8,0,0,2,0,2,0],[1,0,4,4,0,2,0,1,2],[3,1,0,1,0,1,2,2,0],
	[0,2,1,1,0,2,1,0,0],[4,0,8,0,0,0,2,0,0],[2,0,5,4,0,2,1,2,2],[1,0,4,1,0,1,1,1,0],
	[3,0,5,0,0,2,2,2,0],[2,0,5,0,0,2,0,1,0],[0,2,2,1,0,1,1,1,0],[2,0,4,4,0,2,1,0,2],
	[3,4,4,1,0,2,0,0,0],[1,0,5,4,2,2,2,2,2],[4,1,6,0,3,0,2,1,0],[2,0,3,0,1,0,1,0,1],
	[2,0,1,0,4,2,1,0,0],[0,3,0,2,3,1,1,1,0],[1,2,7,1,2,0,0,0,0],[3,0,5,4,4,2,2,1,2],
	[2,4,2,0,0,2,1,1,1],[0,0,4,4,0,1,0,0,2],[4,0,8,0,2,2,0,2,0],[1,1,0,1,1,2,1,1,0]
]
const CROWD_IDS := [0,1,2,25,24,27,29,23,20,21,22,26,28,30,31,13,3]
const QUEUE_IDS := [0,8,1,2,29,25,5,22,20,26,27,24,11,15,19,21,3,7,30,23,28,17,31,14]
static var built: Dictionary = {}

static func value(look: Array, slot: int, default: int, max_value: int) -> int:
	return clampi(int(look[slot]) if look.size()>slot else default,0,max_value)

static func crowd(index: int) -> Texture2D:
	return sheet(CAST[CROWD_IDS[index]])

static func skin(look: Array, top: Texture2D = null) -> Texture2D:
	return sheet(look,top.get_image() if top else null)

static func sheet(look: Array, clothes: Image = null, hat: Image = null, cache_key := "") -> Texture2D:
	var key := str(look)+":"+cache_key
	var use_cache := not cache_key.is_empty() or clothes==null
	if use_cache and built.has(key):
		return built[key]
	var tone := value(look,0,1,4)
	var iris := Color(IRIS[value(look,1,0,4)])
	var style := value(look,2,0,8)
	var hair_colour := value(look,3,0,5)
	var brow := Color(HAIR_INK[hair_colour])
	var outfit := value(look,4,0,4)
	var eyes := value(look,5,mini(style,2),2)
	var arches := value(look,6,mini(style,2),3)
	var build := value(look,7,1,2)
	var age := value(look,8,0,2)
	var open := BODY.get_image().get_region(Rect2i(0,384*tone,256,384))
	var coat := clothes if clothes else TOPS.get_image().get_region(Rect2i(0,384*outfit,256,384))
	var hair := HAIR.get_image().get_region(Rect2i(256*hair_colour,384*style,256,384))
	open.blend_rect(coat,BOUNDS,Vector2i.ZERO)
	var blink := open.get_region(IDLE)
	for direction in 4:
		_features(blink,direction,0,iris,brow,eyes,arches,true,age)
		for phase in 4:
			_features(open,direction,phase,iris,brow,eyes,arches,false,age)
	open.blend_rect(hair,BOUNDS,Vector2i.ZERO)
	blink.blend_rect(hair,IDLE,Vector2i.ZERO)
	if hat:
		for phase in 4:
			open.blend_rect(hat,Rect2i(0,(phase%2)*96,256,96),Vector2i(0,phase*96))
		blink.blend_rect(hat,IDLE,Vector2i.ZERO)
	if build!=1 or age!=0:
		open = _shape(open,build,age)
		blink = _shape(blink,build,age)
	var texture := ImageTexture.create_from_image(open)
	texture.set_meta("blink",ImageTexture.create_from_image(blink))
	if use_cache:
		built[key] = texture
	return texture

static func idle(texture: Texture2D, seconds: float) -> Texture2D:
	var now := fposmod(seconds,9.4)
	if texture.has_meta("blink") and (absf(now-3.4)<0.065 or absf(now-7.8)<0.07):
		return texture.get_meta("blink")
	return texture

static func _features(img: Image, direction: int, phase: int, iris: Color, brow: Color, shape: int, arch: int, closed: bool, age: int) -> void:
	if direction==2:
		return
	var x := direction*64
	var y := phase*96 + phase%2
	var sites: Array = [22,37] if direction==0 else ([22] if direction==1 else [37])
	for centre in sites:
		var i: int = x+int(centre)
		if arch!=3:
			var width := 6 if arch==2 else 5
			img.fill_rect(Rect2i(i-1,y+32,width,1),brow)
			if arch==1:
				img.fill_rect(Rect2i(i,y+31,2,1),brow)
			if arch==2:
				img.fill_rect(Rect2i(i-1,y+31,5,1),brow)
		var dark := Color("#39232e")
		if closed:
			img.fill_rect(Rect2i(i-1,y+36,5,1),dark)
			img.set_pixel(i+3,y+35,dark)
		else:
			img.fill_rect(Rect2i(i-1,y+35,5,1),dark)
			img.fill_rect(Rect2i(i-1,y+36,5,2 if shape==0 else 1),Color("#f9dcc4"))
			img.fill_rect(Rect2i(i+1,y+36,2,2 if shape!=2 else 1),iris)
			img.set_pixel(i+2,y+36,Color("#252131"))
		if age==2:
			var shade := img.get_pixel(i,y+39).darkened(0.20)
			img.fill_rect(Rect2i(i,y+39,4,1),shade)
			img.set_pixel(i-1,y+40,shade)

static func _shape(source: Image, build: int, age: int) -> Image:
	# Resize each phase independently around the same frame-bottom pin. Native
	# actor rectangles, sprite regions, interaction points and foot boxes stay put.
	var result := Image.create(source.get_width(),source.get_height(),false,Image.FORMAT_RGBA8)
	var width: int = [57,64,70][build]
	var height: int = [96,74,90][age]
	for y in range(0,source.get_height(),96):
		for x in range(0,256,64):
			var cell := source.get_region(Rect2i(x,y,64,96))
			cell.resize(width,height,Image.INTERPOLATE_NEAREST)
			var crop := maxi(0,(width-64)/2)
			result.blit_rect(cell,Rect2i(crop,0,mini(width,64),height),Vector2i(x+maxi(0,(64-width)/2),y+96-height))
	return result
