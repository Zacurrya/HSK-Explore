@tool
extends EditorScript
## Explicit editor-only rebuild of the Yu Garden expansion. Saved scene is authoritative.
## Run this on demand after editing tools/recipes/yu_garden.json; never runs in gameplay.
## The recipe includes all 70 x 26 cells, including the original koi courtyard.
const RECIPE := "res://tools/recipes/yu_garden.json"
const OUTPUT := "res://scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn"
const PLAQUE_FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const TILES := preload("res://assets/tilesets/yu_garden.tres")
const PEOPLE := preload("res://assets/art/characters/crowds/residents.png")
const BUBBLE := preload("res://scenes/shared/interaction_bubble.tscn")
const DEPTH_TRAVELLER := preload("res://scripts/characters/depth_traveller.gd")

func attach(root: Node, parent: Node, node: Node, id: String) -> void:
	node.name = id
	parent.add_child(node)
	node.owner = root

func _paint_cell(layer: TileMapLayer, cell: Array) -> void:
	var source_id := int(cell[4]) if cell.size() > 4 else 0
	layer.set_cell(Vector2i(int(cell[0]),int(cell[1])),source_id,Vector2i(int(cell[2]),int(cell[3])))

func _run() -> void:
	# Prevent overwriting a designer's existing scene. Rename its backup before regeneration.
	if FileAccess.file_exists(OUTPUT):
		push_warning("Yu Garden already exists; back up and remove the scene explicitly before regeneration.")
		return
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	var root := Node2D.new()
	root.name = "yu_garden_expansion"
	root.y_sort_enabled = true
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["Environment","NPCs","Collisions","Objectives","SpawnPoints","Exits"]:
		attach(root,root,Node2D.new(),id)
	var environment := root.get_node("Environment") as Node2D
	environment.z_index = -1
	var people := root.get_node("NPCs") as Node2D
	people.y_sort_enabled = true
	var depth := Node2D.new()
	depth.y_sort_enabled = true
	attach(root,root,depth,"Depth")
	attach(root,depth,DEPTH_TRAVELLER.new(),"DepthTraveller")
	var moved := {}
	var depth_signs := {}
	for object in recipe.depth_objects:
		var anchor := Node2D.new()
		anchor.position = Vector2(object.at[0],object.at[1])
		attach(root,depth,anchor,object.name)
		for index in object.get("signs",[]):
			depth_signs[int(index)] = anchor
		for id in object.layers:
			var layer := TileMapLayer.new()
			layer.tile_set = TILES
			layer.position = -anchor.position
			if not moved.has(id):
				moved[id] = []
			for cell in recipe.layers[id]:
				var xy := [cell[0],cell[1]]
				if xy in object.layers[id]:
					_paint_cell(layer,cell)
					moved[id].append(xy)
			attach(root,anchor,layer,id)
		for spec in object.get("sprites",[]):
			var ornament := Sprite2D.new()
			ornament.texture = load(spec.texture) as Texture2D
			ornament.centered = false
			ornament.position = Vector2(spec.at[0],spec.at[1])
			ornament.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			attach(root,anchor,ornament,spec.name)
	for id in recipe.layers:
		var layer := TileMapLayer.new()
		layer.tile_set = TILES
		for cell in recipe.layers[id]:
			if [cell[0],cell[1]] not in moved.get(id,[]):
				_paint_cell(layer,cell)
		attach(root,environment,layer,id)
	for item in recipe.props:
		var sprite := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = load(item[1]) as Texture2D
		var region: Array = item[2]
		atlas.region = Rect2(region[0],region[1],region[2],region[3])
		sprite.texture = atlas
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.position = Vector2(item[3],item[4])
		sprite.size = Vector2(item[5],item[6])
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		attach(root,environment,sprite,item[0])
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.18, 0.105, 0.083)
	plate.set_border_width_all(1)
	plate.border_color = Color(0.68, 0.47, 0.26)
	plate.shadow_color = Color(0.1, 0.06, 0.07, 0.7)
	plate.shadow_size = 1
	plate.shadow_offset = Vector2(1,1)
	# Empty slots keep durable Sign indices when a decorative plaque is removed.
	for sign_index in range(recipe.signs.size()):
		var item = recipe.signs[sign_index]
		if item==null:
			continue
		var sign := Label.new()
		sign.text = item[0]
		sign.position = Vector2(item[1] - floorf(float(item[3]) * 0.5),item[2])
		sign.size = Vector2(item[3],19)
		sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sign.add_theme_stylebox_override("normal",plate)
		sign.add_theme_color_override("font_color",Color(1,0.94,0.78))
		sign.add_theme_color_override("font_outline_color",Color(0.13,0.18,0.17))
		sign.add_theme_constant_override("outline_size",3)
		sign.add_theme_font_override("font",PLAQUE_FONT)
		sign.add_theme_font_size_override("font_size",13)
		sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var parent: Node2D = depth_signs.get(sign_index,environment)
		if parent!=environment:
			sign.position -= parent.position
		attach(root,parent,sign,"Sign"+str(sign_index))
	for item in recipe.actors:
		var actor := Node2D.new()
		actor.position = Vector2(item[3],item[4])
		actor.set_meta("dialogue_id",item[1])
		attach(root,root.get_node("NPCs"),actor,item[0])
		var sprite := Sprite2D.new()
		sprite.texture = PEOPLE
		sprite.region_enabled = true
		var cell: Array = item[5]
		sprite.region_rect = Rect2(cell[0],cell[1],cell[2],cell[3])
		sprite.position = Vector2(0,-30)
		sprite.scale = Vector2.ONE*0.625
		attach(root,actor,sprite,"Sprite")
		var bubble = BUBBLE.instantiate()
		bubble.z_index = 30
		bubble.position = Vector2(0,-62)
		bubble.interaction_offset = Vector2(item[6],72)
		bubble.room_keys = PackedStringArray(["day_garden"])
		if String(item[2]).is_empty():
			bubble.kind = "white"
			bubble.dialogue_id = item[1]
		else:
			bubble.kind = "orange"
			bubble.story_stage = item[2]
		attach(root,actor,bubble,"InteractionBubble")
	for item in recipe.colliders:
		var body := StaticBody2D.new()
		body.position = Vector2(item[1],item[2])
		body.collision_layer = 0
		body.collision_mask = 0
		attach(root,root.get_node("Collisions"),body,item[0])
		var shape := CollisionShape2D.new()
		var bounds := RectangleShape2D.new()
		bounds.size = Vector2(item[3],item[4])
		shape.shape = bounds
		attach(root,body,shape,"Shape")
	var exit := Marker2D.new()
	exit.position = Vector2(recipe.exit[0],recipe.exit[1])
	attach(root,root.get_node("Objectives"),exit,"leave_garden")
	var packed := PackedScene.new()
	var result := packed.pack(root)
	if result == OK:
		result = ResourceSaver.save(packed,OUTPUT)
	root.free()
	if result != OK:
		push_error("Yu Garden regeneration failed: "+str(result))
	else:
		get_editor_interface().get_resource_filesystem().scan()
