@tool
extends SceneTree
## Explicit, offline editor command: godot --headless --script tools/generate_huangshan_terrain.gd
## Creates only missing terrain parts. No existing scene, collider or marker is overwritten.
const SET := preload("res://assets/tilesets/huangshan_native.tres")
const PINE := preload("res://assets/art/props/huangshan/ridge_pine.png")
const DAWN := preload("res://assets/art/backgrounds/huangshan_dawn.png")
const PARTS := "res://scenes/chapter_05_huangshan/parts/"
const INDEX := "res://assets/art/tilesets/huangshan_native_index.json"
const RECIPE := "res://tools/recipes/huangshan_tiles.json"
const WALK := ".:+=o_"
const SURFACE := {".":"flag", ":":"dust", "+":"wood", "=":"slab", "o":"slab", "_":"porcelain",
	"m":"moss", "~":"mist", "h":"granite"}
const FIXTURE := {"g":"lightbox", "p":"packs", "a":"medical", "w":"window", "c":"clinic",
	"f":"flowers", "k":"food", "b":"bench"}
const CARDINAL := [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]
const DIAGONAL := [Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]
const TOUCH := [9,3,12,6]
var index: Dictionary
var rows: Array

func _initialize() -> void:
	index = JSON.parse_string(FileAccess.get_file_as_string(INDEX)).tiles
	var layouts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PARTS))
	for key in layouts:
		if layouts[key].has("decor"):
			continue # Active mountain locations use tools/build_huangshan_ascent.py.
		var path := PARTS+String(key)+"_terrain.tscn"
		if FileAccess.file_exists(path):
			continue
		var terrain := _assemble(key,layouts[key])
		var packed := PackedScene.new()
		var result := packed.pack(terrain)
		if result == OK:
			result = ResourceSaver.save(packed,path)
		terrain.free()
		if result != OK:
			push_error("Could not save "+path)
			quit(1)
			return
		print("Built ",path)
	quit()

func _layer(parent: Node2D, title: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = title
	layer.tile_set = SET
	layer.collision_enabled = false
	parent.add_child(layer)
	layer.owner = parent
	return layer

func _sprite(parent: Node2D, title: String, texture: Texture2D, point: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = title
	sprite.texture = texture
	sprite.centered = false
	sprite.position = point
	parent.add_child(sprite,true)
	sprite.owner = parent
	return sprite

func _get_char(p: Vector2i) -> String:
	if p.y < 0 or p.y >= rows.size() or p.x < 0 or p.x >= rows[p.y].length():
		return "#"
	return rows[p.y][p.x]

func _tile(layer: TileMapLayer, p: Vector2i, tile: String) -> void:
	var coords: Array = index[tile]
	layer.set_cell(p,0,Vector2i(int(coords[0]),int(coords[1])))

func _side(p: Vector2i, key: String) -> String:
	if _get_char(p+Vector2i.LEFT) != key:
		return "l"
	if _get_char(p+Vector2i.RIGHT) != key:
		return "r"
	return "mid"

func _edge(p: Vector2i, symbol: String, trim: TileMapLayer, inner: TileMapLayer) -> void:
	var family := "earth" if symbol == ":" else "rim"
	var joined := ":" if symbol == ":" else WALK
	var mask := 0
	for i in 4:
		if not joined.contains(_get_char(p+CARDINAL[i])):
			mask |= 1 << i
	if mask:
		_tile(trim,p,family+"_"+str(mask))
	for i in 4:
		if (mask & TOUCH[i]) == 0 and not joined.contains(_get_char(p+DIAGONAL[i])):
			_tile(inner,p,family+"_inner_"+str(i))
			break

func _assemble(key: String, layout: Dictionary) -> Node2D:
	rows = layout.rows
	var part := Node2D.new()
	part.name = key.to_pascal_case()+"Terrain"
	part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ground := _layer(part,"Ground")
	if key == "summit":
		_sprite(part,"EasternHorizon",DAWN,Vector2.ZERO)
	var edges := _layer(part,"TrailEdges")
	var inside := _layer(part,"TrailCorners")
	var steps := _layer(part,"Stairs")
	var facade := _layer(part,"Structures")
	var caps := _layer(part,"Eaves")
	var props := _layer(part,"Fixtures")
	var rails := _layer(part,"Rails")
	var wayfinding := _layer(part,"Wayfinding")
	for y in rows.size():
		for x in rows[y].length():
			var p := Vector2i(x,y)
			var letter := _get_char(p)
			var variation := posmod(hash(p),2)
			var material: String = SURFACE.get(letter,"flag")
			if letter in ["c","g","a"]:
				material = "porcelain"
			elif letter in ["p","k","w"]:
				material = "wood"
			elif letter in ["f","r"]:
				material = "moss"
			_tile(ground,p,material+"_"+str(variation))
			if letter == "=":
				var section := "run"
				if _get_char(p+Vector2i.UP) != "=":
					section = "top"
				elif _get_char(p+Vector2i.DOWN) != "=":
					section = "foot"
				_tile(steps,p,"step_"+section+"_"+_side(p,letter))
			elif WALK.contains(letter):
				_edge(p,letter,edges,inside)
			elif letter == "r":
				_tile(caps,p,"roof_"+_side(p,letter))
			elif letter in ["m","h"] and posmod(hash(p),11) < 3:
				_tile(props,p,"rock" if letter == "h" else "shrubs")
			elif FIXTURE.has(letter):
				var tile: String = FIXTURE[letter]
				if letter in ["c","g"] and _get_char(p+Vector2i.LEFT) != letter and _get_char(p+Vector2i.RIGHT) != letter:
					tile = "partition"
				if letter == "c" and y > 1 and _get_char(p+Vector2i.UP) == "c":
					tile = "partition"
				if letter in ["p","k","a"] and variation:
					tile = {"p":"shelf","k":"counter","a":"cabinet"}[letter]
				if letter == "w" and _side(p,letter) != "mid":
					tile = "post_"+_side(p,letter)
				_tile(facade if letter in ["g","w","c"] else props,p,tile)
	for rail in layout.rails:
		for i in int(rail[2]):
			var side := "l" if i==0 else ("r" if i==int(rail[2])-1 else "mid")
			_tile(rails,Vector2i(int(rail[0])+i,int(rail[1])),"rail_"+side)
	for i in layout.trees.size():
		var coords: Array = layout.trees[i]
		var pine := _sprite(part,"RidgePine",PINE,Vector2(32*coords[0]-32,32*coords[1]-64))
		pine.flip_h = i%2 == 1
	for detail in layout.details:
		_tile(wayfinding,Vector2i(int(detail[0]),int(detail[1])),detail[2])
	return part
