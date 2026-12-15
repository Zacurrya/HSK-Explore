@tool
extends TextureRect
## Attach to a saved actor's TextureRect. Keeps size and position designer-owned.
const Wardrobe := preload("res://scripts/characters/workwear.gd")
@export_enum("seven_eleven","lawson","familymart","barista","server","chef","janitor","construction","florist","courier","gardener","housekeeping","hotel_porter","station_staff","bakery","tea_shop") var uniform: String = "seven_eleven":
	set(value):
		uniform = value
		_refresh()
@export var hat: Wardrobe.Hat = Wardrobe.Hat.AUTO:
	set(value):
		hat = value
		_refresh()
@export_range(0,4) var skin := 2:
	set(value):
		skin = clampi(value,0,4)
		_refresh()
@export_range(0,4) var eye_colour := 1:
	set(value):
		eye_colour = clampi(value,0,4)
		_refresh()
@export_enum("Tousled","Bob","Curls","Twin buns","Topknot","Short fringe","Afro","Locs","Curl fade") var hairstyle := 0:
	set(value):
		hairstyle = clampi(value,0,8)
		_refresh()
@export_range(0,5) var hair_colour := 0:
	set(value):
		hair_colour = clampi(value,0,5)
		_refresh()
@export_enum("Round","Soft","Almond") var eyes := 1:
	set(value):
		eyes = clampi(value,0,2)
		_refresh()
@export_enum("Straight","Arched","Bold","None") var brows := 0:
	set(value):
		brows = clampi(value,0,3)
		_refresh()
@export_enum("Down","Left","Up","Right") var facing := 0:
	set(value):
		facing = clampi(value,0,3)
		_refresh()

func _validate_property(property: Dictionary) -> void:
	if property.name=="texture":
		property.usage = PROPERTY_USAGE_NONE

func _ready() -> void:
	_refresh()

func _refresh() -> void:
	if not is_inside_tree() or not Wardrobe.ROLES.has(uniform):
		return
	var view := AtlasTexture.new()
	view.atlas = Wardrobe.sheet(uniform,[skin,eye_colour,hairstyle,hair_colour,0,eyes,brows],hat)
	view.region = Rect2(facing*64,0,64,96)
	texture = view
