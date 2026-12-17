@tool
extends RefCounted
## Builds native TileMapLayers in separate parts; never overwrite an existing part.
const RECIPE := "res://tools/recipes/hangzhou_tiles.json"
const ATLAS_INDEX := "res://assets/art/tilesets/hangzhou_native_index.json"
const TILES := preload("res://assets/tilesets/hangzhou_native.tres")
const CARDINAL := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIAGONAL := [Vector2i(-1,-1), Vector2i(1,-1), Vector2i(-1,1), Vector2i(1,1)]
const DIAGONAL_TOUCH := [9,3,12,6]

func generate() -> int:
	var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ATLAS_INDEX)).tiles
	for recipe in recipes.locations:
		if recipe.get("native_shoreline",false):
			continue # The Hubin One Park shoreline is owned by build_jixian_shore.py.
		if FileAccess.file_exists(recipe.part):
			continue
		var error := _part(recipe,index)
		if error!=OK:
			push_error("Cannot save terrain part: "+String(recipe.part))
			return error
	return OK

func _cells(rect: Rect2, dst: Dictionary, value: Variant) -> void:
	for y in range(floori(rect.position.y/32),ceili(rect.end.y/32)):
		for x in range(floori(rect.position.x/32),ceili(rect.end.x/32)):
			dst[Vector2i(x,y)] = value

func _rect(values: Array) -> Rect2i:
	return Rect2i(int(values[0]),int(values[1]),int(values[2]),int(values[3]))

func _layer(root: Node2D, label: String) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.name = label
	layer.tile_set = TILES
	layer.collision_enabled = false # authored Walkable and Collisions remain authoritative
	root.add_child(layer)
	layer.owner = root
	return layer

func _paint(layer: TileMapLayer, p: Vector2i, key: String, index: Dictionary, transform := 0) -> void:
	assert(index.has(key), "Unknown atlas key: "+key)
	var at: Array = index[key]
	layer.set_cell(p,0,Vector2i(int(at[0]),int(at[1])),transform)

func _varied(key: String, cell: Vector2i) -> String:
	return key+"_"+str(posmod(hash(cell),2))

func _mask(map: Dictionary, cell: Vector2i, key: String, missing: String) -> int:
	var result := 0
	for i in range(CARDINAL.size()):
		if String(map.get(cell+CARDINAL[i],missing))!=key:
			result |= 1 << i
	return result

func _part(recipe: Dictionary, index: Dictionary) -> int:
	# Read migrated drafts from text so regeneration also works when the linked part is absent.
	var scene_text := FileAccess.get_file_as_string(recipe.location)
	var meta := RegEx.create_from_string("metadata/world_(?:width|height) = (\\d+)")
	var dimensions := meta.search_all(scene_text)
	if dimensions.size()!=2:
		return ERR_PARSE_ERROR
	var map_size := Vector2i(int(dimensions[0].get_string(1))/32,int(dimensions[1].get_string(1))/32)
	var floors := {}
	var fixtures := {}
	var box := RegEx.create_from_string("offset_(left|right|top|bottom) = ([0-9.]+)")
	var name_re := RegEx.create_from_string("^name=\"((?:Floor|Fixture)\\d+)\" type=\"ColorRect\" parent=\"Environment\"")
	for block in scene_text.split("[node "):
		var match_name := name_re.search(block)
		if match_name==null:
			continue
		var dims := {}
		for field in box.search_all(block):
			dims[field.get_string(1)] = float(field.get_string(2))
		var rect := Rect2(dims.get("left",0.0),dims.get("top",0.0),dims.right-dims.get("left",0.0),dims.bottom-dims.get("top",0.0))
		if match_name.get_string(1).begins_with("Floor"):
			_cells(rect,floors,true)
		else:
			_cells(rect,fixtures,Rect2i(Vector2i(rect.position/32),Vector2i(rect.size/32)))
	if floors.is_empty():
		return ERR_PARSE_ERROR
	var crossing := _rect(recipe.get("crossing",[0,0,0,0]))
	var style := String(recipe.style)
	var live_model_fixtures: Array[Vector2i] = []
	for coordinates in recipe.get("live_model_fixture_origins",[]):
		live_model_fixtures.append(Vector2i(int(coordinates[0]),int(coordinates[1])))
	var root := Node2D.new()
	root.name = String(recipe.part).get_file().get_basename().to_pascal_case()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.set_meta("reference",String(recipe.source))
	var ground := _layer(root,"Ground")
	var borders := _layer(root,"GroundEdges")
	var coves := _layer(root,"ShoreCorners")
	var paths := _layer(root,"Crossings")
	var features := _layer(root,"RailAndStructures")
	var plantings := _layer(root,"Plantings")
	if style=="lake":
		_willows(root,recipe.get("willows",[]))
	var family := {}
	for y in range(map_size.y):
		for x in range(map_size.x):
			var p := Vector2i(x,y)
			family[p] = _terrain(p,map_size,style,floors.has(p),fixtures.has(p))
	var bay: Dictionary = recipe.get("jixian_bay",{})
	for bounds in bay.get("water",[]):
		_cells(Rect2(_rect(bounds).position*32,_rect(bounds).size*32),family,"lake")
	for pc in family.keys():
		var p: Vector2i = pc
		var kind: String = family[p]
		_paint(ground,p,_varied(kind,p),index)
		var mask := _mask(family,p,kind,kind)
		if kind in ["lake","deep_lake"]:
			mask = 0
			var wets := [ "lake", "deep_lake" ]
			for i in range(4):
				if not String(family.get(p+CARDINAL[i],kind)) in wets:
					mask |= 1 << i
			if mask:
				_paint(borders,p,"shore_nesw_"+str(mask),index)
			for i in range(4):
				if mask & DIAGONAL_TOUCH[i]==0 and not String(family.get(p+DIAGONAL[i],kind)) in wets:
					_paint(coves,p,"shore_inner_"+str(i),index)
					break
		elif kind=="granite" and mask:
			_paint(borders,p,"cliff_nesw_"+str(mask),index)
		elif kind=="dry_path" and mask:
			_paint(borders,p,"path_nesw_"+str(mask),index)
		if crossing.has_point(p):
			_crossing(style,crossing,p,paths,features,index)
		elif fixtures.has(p):
			var origin: Vector2i = (fixtures[p] as Rect2i).position
			if not live_model_fixtures.has(origin):
				_structure(style,fixtures[p],p,features,index)
		elif not floors.has(p):
			_plants(style,kind,p,map_size,plantings,index)
		elif style=="tea" and p.y in [8,9] and p.x in range(15,19):
			_paint(paths,p,["step_left","step_mid","step_mid","step_right"][p.x-15],index)
	if not bay.is_empty():
		var stone := _layer(root,"JixianShoreMasonry")
		stone.set_meta("reference",String(bay.reference))
		for entry in bay.masonry:
			var transform := TileSetAtlasSource.TRANSFORM_FLIP_V if entry.size()>3 and entry[3]=="flip_v" else 0
			_paint(stone,Vector2i(entry[0],entry[1]),entry[2],index,transform)
		var lotus := _layer(root,"JixianLotusBeds")
		for entry in bay.lotus:
			_paint(lotus,Vector2i(entry[0],entry[1]),entry[2],index)
	var scene := PackedScene.new()
	var error := scene.pack(root)
	if error==OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(String(recipe.part).get_base_dir()))
		error = ResourceSaver.save(scene,recipe.part)
	root.free()
	return error

func _terrain(p: Vector2i, m: Vector2i, style: String, floor_cell: bool, fixture: bool) -> String:
	match style:
		"lake":
			if fixture:
				return "slabs"
			if floor_cell:
				if p.x>=14 and p.x<=17 and p.y in range(8,15):
					return "slabs"
				if p.x<=3 or p.x>=m.x-4 or p.y in [3,19]:
					return "meadow"
				return "slabs" if p.y<8 or p.y>=15 else "dry_path"
			if p.y<=2:
				return "meadow" if (p.x<=1 and p.y>=1) or (p.x>=m.x-3 and p.y>=2) else "lake"
			if p.y>=m.y-3 or p.x<2 or p.x>=m.x-2:
				return "meadow"
			return "deep_lake"
		"tea":
			if fixture:
				return "pavers"
			if not floor_cell:
				return "field" if p.y in [1,2,8,9,10,11,14,21,22] and p.x>=2 and p.x<m.x-2 else "bamboo"
			if p.y in [3,4,19,20] or (p.x>=24 and p.y>=11) or (p.x in range(13,20) and p.y in range(10,13)):
				return "pavers"
			if p.x in [2,29] or (p.x>=10 and p.x<=22 and p.y in [12,13]):
				return "meadow"
			return "dry_path"
	return "meadow"

func _crossing(style: String, rect: Rect2i, p: Vector2i, paths: TileMapLayer, details: TileMapLayer, index: Dictionary) -> void:
	if style=="lake":
		_paint(paths,p,_varied("slabs",p),index)
		var cap := "rail_start" if p.x==rect.position.x else ("rail_end" if p.x==rect.end.x-1 else "rail_run")
		# Rails only along outside edges; their transparent centres don't obscure the walkway.
		if p.y==rect.position.y:
			_paint(details,p+Vector2i.UP,cap,index)
		if p.y==rect.end.y-1:
			_paint(details,p+Vector2i.DOWN,cap,index)

func _willows(root: Node2D, points: Array) -> void:
	var texture := load("res://assets/art/props/hangzhou/lakeside_willow.png") as Texture2D
	if not is_instance_valid(texture):
		return
	var prop_root := Node2D.new()
	prop_root.name = "Willows"
	root.add_child(prop_root)
	prop_root.owner = root
	for entry in points:
		var tree := Sprite2D.new()
		tree.name = "Willow"
		tree.texture = texture
		tree.centered = false
		tree.offset = Vector2(-32,-62)
		tree.position = Vector2(entry[0],entry[1])
		tree.flip_h = bool(entry[2])
		prop_root.add_child(tree,true)
		tree.owner = root

func _structure(style: String, rect: Rect2i, p: Vector2i, layer: TileMapLayer, index: Dictionary) -> void:
	var x := p.x-rect.position.x
	var y := p.y-rect.position.y
	var family := "wall_lattice"
	if y<rect.size.y-1:
		family = "roof_left" if x==0 else ("roof_right" if x==rect.size.x-1 else "roof_middle")
	elif style=="tea" and rect.position.y>10:
		family = "drying_table" if x!=1 else "table"
	elif x==0 and rect.size.x>2:
		family = "wall_left"
	elif x==rect.size.x-1 and rect.size.x>2:
		family = "wall_right"
	_paint(layer,p,family,index)

func _plants(style: String, kind: String, p: Vector2i, m: Vector2i, layer: TileMapLayer, index: Dictionary) -> void:
	var n := posmod(hash(p),32)
	match style:
		"lake":
			if kind=="deep_lake" and n<2 and p.x in [7,11,18,22,26]:
				_paint(layer,p,"reeds_gold" if n else "reeds",index)
			elif kind=="meadow" and n<8:
				_paint(layer,p,"pine_lean" if n%2 else "pine_low",index)
		"tea":
			if kind=="field" and (p.y in [1,2,8,10,14,21,22] or p.x in [9,20,22]):
				var cap := "tea_start" if p.x%9==2 else ("tea_end" if p.x%9==8 else "tea_middle")
				_paint(layer,p,cap,index)
			elif kind=="bamboo" and n<9:
				_paint(layer,p,"reed_cluster",index)
