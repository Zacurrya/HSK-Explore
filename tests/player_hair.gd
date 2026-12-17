extends SceneTree

const Traveller := preload("res://scripts/characters/traveller.gd")

func _initialize() -> void:
	call_deferred("_test")

func _holes(cel: Image) -> int:
	var seen := {}
	var low := 0
	for y in 47:
		for x in 64:
			var start := Vector2i(x,y)
			if seen.has(start) or cel.get_pixelv(start).a >= 0.38:
				continue
			var queue := [start]
			var edge := false
			seen[start] = true
			var at := 0
			while at < queue.size():
				var point: Vector2i = queue[at]
				at += 1
				edge = edge or point.x in [0,63] or point.y in [0,46]
				for delta in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next: Vector2i = point + delta
					if next.x >= 0 and next.x < 64 and next.y >= 0 and next.y < 47 and not seen.has(next) and cel.get_pixelv(next).a < 0.38:
						seen[next] = true
						queue.append(next)
			if not edge:
				low += queue.size()
	return low

func _test() -> void:
	for preset in 3:
		assert(Traveller.player_sheet(preset,[]).get_image().get_data() == Traveller.sheet(preset,[]).get_image().get_data())
	assert(Traveller.STYLES.size() == 15 and Traveller.LEGACY_STYLES == 9)
	var wardrobe := [0,1,6,0,0,0,2]
	var before := Traveller.sheet(3,wardrobe)
	var repaired := Traveller.player_sheet(3,wardrobe)
	assert(_holes(before.get_image().get_region(Rect2i(0,0,64,96))) > 0)
	assert(_holes(repaired.get_image().get_region(Rect2i(0,0,64,96))) == 0)
	var styles := {}
	for style in Traveller.STYLES.size():
		wardrobe[2] = style
		var sheet := Traveller.player_sheet(3,wardrobe)
		var image := sheet.get_image()
		styles[hash(image.get_data())] = true
		assert(image.get_size()==Vector2i(256,384))
		var blink := Traveller.idle(sheet,3.4)
		assert(blink.get_size()==Vector2(256,96))
		for phase in 4:
			for face in 4:
				var cel := image.get_region(Rect2i(face*64,phase*96,64,96))
				assert(cel.get_used_rect().size.x < 64)
				if style in [5,6,7,8,9,10,11,12,13,14]:
					assert(_holes(cel)==0,str([style,face,phase]))
	assert(styles.size()==Traveller.STYLES.size())
	# All existing colour choices remain distinct; recolouring hair does not
	# re-tint body, brows, or other pixels outside the selected hair mask.
	for style in [6,10]:
		wardrobe[2] = style
		var atlas := Traveller.PLAYER_HAIR_REPAIRS if style==6 else Traveller.PLAYER_HAIR_NEW
		var row: int = (style-3 if style==6 else style-9)*384
		var mask := atlas.get_image().get_region(Rect2i(0,row,256,384))
		var hues := {}
		wardrobe[3] = 0
		var black := Traveller.player_sheet(3,wardrobe).get_image()
		for hue in Traveller.HAIR.size():
			wardrobe[3] = hue
			var tinted := Traveller.player_sheet(3,wardrobe).get_image()
			hues[hash(tinted.get_data())] = true
			for y in 384:
				for x in 256:
					if mask.get_pixel(x,y).a == 0:
						assert(black.get_pixel(x,y) == tinted.get_pixel(x,y),str([x,y,hue]))
		assert(hues.size() == Traveller.HAIR.size())
		var skins := {}
		for skin in Traveller.SKINS.size():
			wardrobe[0] = skin
			skins[hash(Traveller.player_sheet(3,wardrobe).get_image().get_data())] = true
		assert(skins.size() == Traveller.SKINS.size())
	print("Original presets untouched; 15 hair styles, all headings/phases, 5 skins and 6 isolated hair hues passed")
	quit()
