@tool
extends RefCounted
## Each outfit is independent of the character identity. Keep these IDs stable.
const Traveller := preload("res://scripts/characters/traveller.gd")
const GARMENTS := preload("res://assets/art/characters/uniforms/workwear.png")
const HATS := preload("res://assets/art/characters/headwear/work_hats.png")
const ROLES := ["seven_eleven","lawson","familymart","barista","server","chef","janitor","construction","florist","courier","gardener","housekeeping","hotel_porter","station_staff","bakery","tea_shop"]
enum Hat { AUTO, NONE, HARD_HAT, CHEF, SERVICE }
const DEFAULT_HATS := {"construction":Hat.HARD_HAT,"chef":Hat.CHEF,"station_staff":Hat.SERVICE,"hotel_porter":Hat.SERVICE,"bakery":Hat.CHEF}

static func sheet(role: String, look: Array, headwear: int = Hat.AUTO) -> Texture2D:
	var index := ROLES.find(role)
	if index<0:
		push_error("Unknown uniform "+role)
		return null
	var garment := GARMENTS.get_image().get_region(Rect2i(0,index*384,256,384))
	var result := Traveller.sheet(3,look,ImageTexture.create_from_image(garment))
	var hat: int = DEFAULT_HATS.get(role,Hat.NONE) if headwear==Hat.AUTO else headwear
	if hat==Hat.NONE:
		return result
	var hats := HATS.get_image()
	var source := Rect2i(0,(hat-Hat.HARD_HAT)*96,256,96)
	var open := result.get_image()
	var blink: Image = result.get_meta("blink").get_image()
	for row in 4:
		open.blend_rect(hats,source,Vector2i(0,row*96))
	blink.blend_rect(hats,source,Vector2i.ZERO)
	var dressed := ImageTexture.create_from_image(open)
	dressed.set_meta("blink",ImageTexture.create_from_image(blink))
	return dressed
