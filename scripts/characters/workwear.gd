@tool
extends RefCounted
## Each outfit is independent of the character identity. Keep these IDs stable.
const People := preload("res://scripts/characters/world_people.gd")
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
	var hat: int = DEFAULT_HATS.get(role,Hat.NONE) if headwear==Hat.AUTO else headwear
	var layers: Image = null
	if hat in [Hat.HARD_HAT,Hat.CHEF,Hat.SERVICE]:
		var source := Rect2i(0,(hat-Hat.HARD_HAT)*96,256,96)
		var idle := HATS.get_image().get_region(source)
		layers = Image.create(256,192,false,Image.FORMAT_RGBA8)
		layers.blit_rect(idle,Rect2i(0,0,256,96),Vector2i.ZERO)
		layers.blit_rect(idle,Rect2i(0,0,256,95),Vector2i(0,97))
	return People.sheet(look,garment,layers,"%s/%d" % [role,hat])
