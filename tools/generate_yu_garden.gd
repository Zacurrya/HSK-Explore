@tool
extends EditorScript
## Explicit editor-only rebuild of the Yu Garden expansion. Saved scene is authoritative.
## Run this on demand after editing tools/recipes/yu_garden.json; never runs in gameplay.
## The recipe includes all 70 x 26 cells, including the original koi courtyard.
const RECIPE := "res://tools/recipes/yu_garden.json"
const OUTPUT := "res://scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn"
const TILES := preload("res://assets/tilesets/yu_garden.tres")
const PEOPLE := preload("res://assets/art/characters/crowds/residents.png")
const BUBBLE := preload("res://scenes/shared/interaction_bubble.tscn")

func attach(root: Node, parent: Node, node: Node, id: String) -> void:
	node.name = id
	parent.add_child(node)
	node.owner = root

func _run() -> void:
	# Prevent overwriting a designer's existing scene. Rename its backup before regeneration.
	if FileAccess.file_exists(OUTPUT):
		push_warning("Yu Garden already exists; back up and remove the scene explicitly before regeneration.")
		return
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	var root := Node2D.new()
	root.name = "yu_garden_expansion"
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for id in ["Environment","NPCs","Collisions","Objectives","SpawnPoints","Exits"]:
		attach(root,root,Node2D.new(),id)
	var environment := root.get_node("Environment")
	for id in recipe.layers:
		var layer := TileMapLayer.new()
		layer.tile_set = TILES
		for cell in recipe.layers[id]:
			var source_id := int(cell[4]) if cell.size() > 4 else 0
			layer.set_cell(Vector2i(int(cell[0]),int(cell[1])),source_id,Vector2i(int(cell[2]),int(cell[3])))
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
	plate.bg_color = Color(0.14, 0.16, 0.18)
	plate.set_border_width_all(1)
	plate.border_color = Color(0.86, 0.65, 0.34)
	plate.shadow_color = Color(0.1, 0.06, 0.07, 0.7)
	plate.shadow_size = 1
	plate.shadow_offset = Vector2(1,1)
	var sign_index := 0
	for item in recipe.signs:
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
		sign.add_theme_font_size_override("font_size",12)
		sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		attach(root,environment,sign,"Sign"+str(sign_index))
		sign_index += 1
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
