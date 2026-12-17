extends SceneTree
## Offline only. Rebuild with: godot --headless --script tools/bake_local_cast.gd
## One 64×96 cell per direction. Idle rows and full four-stride rows live
## separately so even a small phone needn't load a campaign-wide walk sheet.
const Actor := preload("res://scripts/characters/traveller.gd")
const Wardrobe := preload("res://scripts/characters/workwear.gd")
const ROOT := "res://assets/art/characters/"
const SIZE := Vector2i(256,384)
const INK := Color("#231f34")

# The same body, hair, brows, eyes, clothing and accessories as the traveller.
# Slots are persistent: append rather than reorder. Names describe costuming,
# not identity; each resident is authored on the NPC node in their own scene.
# [uniform, skin, eye palette, haircut, hair palette, top, eyes, brows, specs, bag]
const STILL := [
	["rail",1,0,1,0,0,1,1,0,0], # 0 station agent
	["courier",2,0,12,0,0,2,0,0,0],
	["garage",3,0,13,0,0,0,2,0,0],
	["indigo",1,0,14,0,0,1,0,0,0], # Wen
	["clay",2,0,11,1,0,0,1,0,0],
	["indigo",0,0,10,0,0,2,0,2,0],
	["clinic",1,0,14,0,0,0,1,0,0],
	["chilli",2,0,14,0,0,1,1,0,0], # Auntie Zhou
	["server",1,0,9,0,0,2,1,0,0],
	["bakery",2,0,5,0,0,0,1,0,0],
	["tea_shop",0,0,10,0,0,1,1,0,0], # 10 tea counter
	["tea_shop",2,0,9,4,0,2,0,1,0],
	["gardener",3,0,4,0,0,0,0,0,0],
	["gardener",2,0,10,1,0,1,1,0,0],
	["reception",1,0,1,0,0,0,1,0,0],
	["housekeeping",2,0,14,1,0,1,0,0,0],
	["barista",1,0,11,0,0,2,1,0,0],
	["florist",1,4,10,1,0,0,0,0,0],
	["chef",3,0,5,0,0,2,2,0,0],
	["chilli",1,0,12,0,0,0,0,0,0],
	["",2,0,14,4,7,1,1,1,0], # 20 host grandmother
	["",2,0,12,4,5,2,2,2,0],
	["",1,0,10,0,6,0,1,0,0],
	["",1,0,11,0,2,1,0,0,0],
	["",3,0,12,0,0,2,2,0,0],
	["",2,0,9,1,4,0,0,1,0],
	["",0,0,1,0,7,1,1,0,0],
	["",2,0,0,0,5,2,1,0,1],
	["",1,0,9,0,6,0,1,2,2],
	["",2,4,2,1,1,1,0,0,0],
	["",1,0,13,0,8,2,2,0,2], # 30 outdoor shell
	["",0,0,14,0,4,0,1,0,1],
	["",3,0,10,0,3,1,1,0,0],
	["",2,0,5,0,7,2,0,2,0],
	["",4,0,13,0,2,0,0,0,0],
	["",1,0,3,0,1,1,1,0,0],
	["",1,4,11,1,5,2,0,0,0],
	["",2,0,9,0,3,0,1,0,1],
	["",1,0,1,1,8,1,1,0,0],
	["",0,0,12,0,1,2,2,1,0],
	["",2,0,4,0,4,1,2,0,0], # 40 studio assistant
	["",1,0,10,1,5,2,1,2,0]
]
const WALKING := [
	["",1,0,10,0,2,0,1,0,1],
	["",2,4,9,1,6,2,0,1,0],
	["",1,0,12,0,8,0,2,0,2],
	["",2,0,1,0,1,1,1,0,0],
	["",3,0,13,0,4,0,0,0,0],
	["",1,0,11,0,3,2,0,2,0],
	["",0,0,14,1,7,1,1,0,1],
	["",2,0,5,0,5,2,1,0,0]
]

# Tailor new workwear over the original silhouettes. Source role supplies the
# sleeves, seams, moving arm masks and handedness; the player atlas is untouched.
const TRADES := {
	"indigo":["barista","e5e5d9","293f68","6eacd1"],
	"clay":["barista","64849b","a86542","ffe0a9"],
	"chilli":["server","f9db9e","ab3436","f5af37"],
	"garage":["courier","365b6d","213142","ff9545"],
	"clinic":["station_staff","e3f1ef","4f97a6","bbdeda"],
	"reception":["station_staff","823945","422039","ffcb78"]
}
const BASE := {
	"barista":["f7ead2","66413a","d6a56f"],
	"server":["fff7e2","302738","a33138"],
	"courier":["ffbe28","273454","fff2bb"],
	"station_staff":["314873","233552","edbe60"]
}

func _uniform(role:String) -> Image:
	var row := Wardrobe.ROLES.find(role)
	assert(row>=0,role)
	return Wardrobe.GARMENTS.get_image().get_region(Rect2i(0,row*384,256,384))

func _tailor(id:String) -> Image:
	var recipe:Array = TRADES[id]
	var cloth := _uniform(recipe[0])
	var dyes := {}
	for i in 3:
		for shade in [0.0,0.22,0.24,0.4072]:
			var src := Color(BASE[recipe[0]][i]).darkened(shade)
			# Image.set_pixel stores truncated RGBA8 channels, unlike Color.to_rgba32().
			var key := Color.from_rgba8(int(src.r*255),int(src.g*255),int(src.b*255))
			dyes[key.to_rgba32()] = Color(recipe[i+1]).darkened(shade)
	for y in cloth.get_height():
		for x in cloth.get_width():
			var color := cloth.get_pixel(x,y)
			if color.a==0.0:continue
			if dyes.has(color.to_rgba32()):
				cloth.set_pixel(x,y,dyes[color.to_rgba32()])
	for step in 4:
		var base := 96*step
		match id:
			"indigo","clay","chilli":
				# Crossback bib, outlined patch pocket and contrasting topstitch.
				cloth.fill_rect(Rect2i(26,base+69,13,7),INK)
				cloth.fill_rect(Rect2i(27,base+70,11,5),Color(recipe[2]).lightened(.17))
				cloth.fill_rect(Rect2i(27,base+70,11,1),Color(recipe[3]))
				if id=="chilli":
					# A pepper and its stem for the family hotpot and food stalls.
					cloth.fill_rect(Rect2i(32,base+59,4,2),Color("#82c482"))
					cloth.fill_rect(Rect2i(29,base+61,5,3),Color("#ffae39"))
					cloth.fill_rect(Rect2i(27,base+63,4,2),Color("#ffe09a"))
				else:
					# Brushes in the bib, a cobalt or ochre slip stain on the hem.
					cloth.fill_rect(Rect2i(33,base+64,2,6),Color("#dd9e56"))
					cloth.fill_rect(Rect2i(33,base+62,2,3),INK)
					cloth.fill_rect(Rect2i(36,base+65,2,5),Color("#f9daad"))
					cloth.fill_rect(Rect2i(23,base+74,3,2),Color(recipe[3]))
					cloth.fill_rect(Rect2i(24,base+72,1,2),Color(recipe[3]))
			"garage":
				cloth.fill_rect(Rect2i(23,base+60,18,2),Color("#ff9940"))
				cloth.fill_rect(Rect2i(29,base+55,3,20),INK)
				cloth.fill_rect(Rect2i(34,base+63,6,4),Color("#b7dade"))
				cloth.fill_rect(Rect2i(35,base+64,4,2),INK)
				cloth.fill_rect(Rect2i(151,base+60,18,3),Color("#ff9940"))
			"clinic","reception":
				cloth.fill_rect(Rect2i(34,base+60,7,6),INK)
				cloth.fill_rect(Rect2i(35,base+61,5,4),Color("#fdf9ec"))
				cloth.fill_rect(Rect2i(35,base+61,5,1),Color(recipe[2]))
	return cloth

func _bake(rows:Array, clothes:Dictionary, walking:bool) -> Image:
	var height := 384 if walking else 96
	var atlas := Image.create(256,height*rows.size(),false,Image.FORMAT_RGBA8)
	assert(atlas.get_height()<=4096)
	for index in rows.size():
		var entry:Array=rows[index]
		var outfit:String=entry[0]
		var look:Array=entry.slice(1)
		var sheet:Texture2D
		if outfit.is_empty():
			sheet=Actor.player_sheet(3,look)
		elif outfit in ["rail","chef","bakery"]:
			sheet=Wardrobe.sheet("station_staff" if outfit=="rail" else outfit,look)
		else:
			if not clothes.has(outfit):
				clothes[outfit] = ImageTexture.create_from_image(_uniform(outfit))
			sheet=Actor.sheet(3,look,clothes[outfit],Actor.TROUSERS,Actor.SHOES,true)
		atlas.blit_rect(sheet.get_image(),Rect2i(0,0,256,height),Vector2i(0,index*height))
	return atlas

func _initialize() -> void:
	var clothes:Dictionary={}
	var layers := Image.create(256,384*TRADES.size(),false,Image.FORMAT_RGBA8)
	for id in TRADES:
		var layer := _tailor(id)
		layers.blit_rect(layer,Rect2i(Vector2i.ZERO,SIZE),Vector2i(0,clothes.size()*384))
		clothes[id]=ImageTexture.create_from_image(layer)
	var err := layers.save_png(ROOT+"uniforms/local_trades.png")
	if err==OK:err=_bake(STILL,clothes,false).save_png(ROOT+"crowds/local_residents.png")
	if err==OK:err=_bake(WALKING,clothes,true).save_png(ROOT+"crowds/local_walkers.png")
	quit(err)
