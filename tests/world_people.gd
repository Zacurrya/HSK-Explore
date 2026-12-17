extends SceneTree
## godot --headless -s tests/world_people.gd
const People := preload("res://scripts/characters/world_people.gd")
const Workwear := preload("res://scripts/characters/workwear.gd")
const Residents := preload("res://assets/art/characters/crowds/residents.png")
const Fallback := preload("res://assets/art/characters/crowds/pudong_people.png")
const Passenger := preload("res://scripts/characters/walking_passenger.gd")
const CELL := Vector2i(64,96)

func _initialize() -> void:
	call_deferred("_test")

func fingerprint(im: Image) -> String:
	im.convert(Image.FORMAT_RGBA8)
	var pixels := im.get_data()
	for i in range(0,pixels.size(),4):
		if pixels[i+3]==0:
			pixels[i]=0
			pixels[i+1]=0
			pixels[i+2]=0
	return pixels.hex_encode().md5_text()

func _test() -> void:
	assert(Residents.get_size()==Vector2(256,3072))
	assert(Fallback.get_size()==Vector2(512,768))
	var crowd := Residents.get_image()
	var identities := {}
	for index in People.CAST.size():
		var look: Array = People.CAST[index]
		var texture := Workwear.sheet(Workwear.ROLES[index-4],look) if index in range(4,20) else People.sheet(look)
		var picture := texture.get_image()
		assert(picture.get_size()==Vector2i(256,384))
		var first := Rect2i(0,0,256,96)
		var digest := fingerprint(picture.get_region(first))
		assert(not identities.has(digest),str(index))
		identities[digest] = true
		assert(fingerprint(crowd.get_region(Rect2i(0,index*96,256,96)))==digest,str(index))
		var blink: Image = People.idle(texture,3.4).get_image()
		assert(blink.get_size()==Vector2i(256,96))
		assert(fingerprint(blink)!=digest,str(index))
		for direction in 4:
			var poses := {}
			for step in 4:
				var cell := picture.get_region(Rect2i(Vector2i(direction,step)*CELL,CELL))
				var bounds := cell.get_used_rect()
				assert(bounds.position.x>=3 and bounds.end.x<=61)
				assert(bounds.end.y>=93 and bounds.end.y<=96)
				assert(bounds.size.y>=54 and bounds.size.y<=92,str([index,direction,step,bounds]))
				var opaque := true
				for y in range(bounds.position.y,bounds.end.y):
					for x in range(bounds.position.x,bounds.end.x):
						var alpha := cell.get_pixel(x,y).a
						opaque = opaque and (alpha==0.0 or alpha==1.0)
				assert(opaque)
				poses[fingerprint(cell)] = true
			assert(poses.size()>=3,str([index,direction]))
	assert(identities.size()==32 and People.CROWD_IDS.size()==17 and People.QUEUE_IDS.size()==24)
	var child: Vector2i = People.sheet(People.CAST[23]).get_image().get_region(Rect2i(Vector2i.ZERO,CELL)).get_used_rect().size
	var elder: Vector2i = People.sheet(People.CAST[29]).get_image().get_region(Rect2i(Vector2i.ZERO,CELL)).get_used_rect().size
	var adult: Vector2i = People.sheet(People.CAST[20]).get_image().get_region(Rect2i(Vector2i.ZERO,CELL)).get_used_rect().size
	assert(child.y<elder.y and elder.y<adult.y)
	for style in 9:
		var im := People.sheet([2,0,style,0,0,1,1]).get_image()
		var variation := People.sheet([2,0,style,3,0,1,1]).get_image()
		# Hair tint affects the head but cannot leak into clothes, hands or legs.
		assert(fingerprint(im.get_region(Rect2i(0,0,64,47)))!=fingerprint(variation.get_region(Rect2i(0,0,64,47))))
		assert(fingerprint(im.get_region(Rect2i(0,57,64,39)))==fingerprint(variation.get_region(Rect2i(0,57,64,39))))
	for i in [0,3,7,12,16]:
		var person := Passenger.new(People.crowd(i),68,PackedVector2Array([Vector2(28,255),Vector2(365,255),Vector2(365,290)]))
		var moved := false
		for step in 275:
			person.advance(1.0/60.0,Vector2(145,255),[])
			assert(not Passenger.overlaps(person.feet,Vector2(145,255)))
			moved = moved or person.feet.y>260
		assert(moved and person.distance>280 and person.feet.x>240)
	var legacy := Fallback.get_image()
	for col in 4:
		var expected := crowd.get_region(Rect2i(col*64 if col==3 else 0,96*[17,16,14,3][col],64,96))
		expected.resize(128,192,Image.INTERPOLATE_NEAREST)
		assert(fingerprint(legacy.get_region(Rect2i(col*128,576,128,192)))==fingerprint(expected))
	print("World cast: 32 unique NPCs, 512 aligned poses, 9 hair families, 3 ages, legacy atlas slots and crowd passing verified.")
	quit()
