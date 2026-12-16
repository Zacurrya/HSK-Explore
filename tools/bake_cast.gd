extends SceneTree
## Offline NPC atlas. Preserve legacy facing/occupation slots for older scene recipes.
const Uniform := preload("res://scripts/characters/workwear.gd")
const Actor := preload("res://scripts/characters/traveller.gd")
func _initialize() -> void:
	var atlas := Image.create(256,32*96,false,Image.FORMAT_RGBA8)
	for i in 32:
		var look := [[1,2,1,3,0][i%5],i%5,[5,1,2,4,0,8,3,7,6][i%9],[0,1,0,2,4][i%5],1+i%4,i%3,(i/3)%3]
		var picture: Texture2D
		if i>=4 and i<20:
			picture = Uniform.sheet(Uniform.ROLES[i-4],look)
		else:
			picture = Actor.sheet(3,look)
		atlas.blit_rect(picture.get_image(),Rect2i(0,0,256,96),Vector2i(0,i*96))
	var legacy := atlas.get_region(Rect2i(0,0,256,384))
	for i in 3:
		legacy.blit_rect(atlas,Rect2i(0,[17,16,14][i]*96,64,96),Vector2i(i*64,288))
	legacy.resize(512,768,Image.INTERPOLATE_NEAREST)
	legacy.save_png("res://assets/art/characters/crowds/pudong_people.png")
	atlas.save_png("res://assets/art/characters/crowds/residents.png")
	quit()
