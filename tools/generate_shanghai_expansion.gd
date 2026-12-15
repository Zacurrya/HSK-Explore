@tool
extends EditorScript
## Explicit editor-only recreation of missing Shanghai locations/subassemblies.
## Existing committed scenes are never overwritten. Recipe positions remain editable.
const RECIPE := "res://tools/recipes/shanghai_expansion.json"
const TILES := preload("res://assets/tilesets/shanghai_waterfront_cells.tres")
const BUBBLE := preload("res://scenes/shared/interaction_bubble.tscn")
const PEOPLE := preload("res://assets/art/characters/crowds/pudong_people.png")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")

func _run() -> void:
	var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	for recipe in recipes.values():
		if String(recipe.path).ends_with("/yu_garden_expansion.tscn"):
			continue # Dedicated generate_yu_garden.gd owns this scene.
		if FileAccess.file_exists(recipe.path):
			continue
		_generate(recipe)
	get_editor_interface().get_resource_filesystem().scan()

func attach(parent: Node, child: Node, name: String, root: Node) -> void:
	child.name = name
	parent.add_child(child)
	child.owner = root

func _generate(recipe: Dictionary) -> void:
	var root := Node2D.new()
	root.name = String(recipe.path).get_file().get_basename()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.set_meta("world_width",recipe.width)
	root.set_meta("world_height",recipe.height)
	root.set_meta("scroll_x",true)
	root.set_meta("world_origin_x",0)
	if recipe.get("click_navigation",false):
		root.set_meta("native_click_navigation",true)
	root.set_meta("native_chunks",PackedStringArray(["airport_floor","shanghai_native"]))
	for name in ["Environment","NPCs","Collisions","Objectives","SpawnPoints","Exits"]:
		attach(root,Node2D.new(),name,root)
	for item in recipe.nodes:
		var at := Vector2(item.x,item.y)
		var environment := root.get_node("Environment")
		match item.kind:
			"rect","texture":
				var view: Control
				if item.kind=="rect":
					var box := ColorRect.new()
					box.color = Color(item.color)
					view = box
				else:
					var texture := TextureRect.new()
					var asset := load(item.path) as Texture2D
					if item.has("region"):
						var crop := AtlasTexture.new()
						crop.atlas = asset
						crop.region = Rect2(item.region[0],item.region[1],item.region[2],item.region[3])
						asset = crop
					texture.texture = asset
					texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					view = texture
				view.position = at
				view.size = Vector2(item.w,item.h)
				view.mouse_filter = Control.MOUSE_FILTER_IGNORE
				attach(environment,view,item.name,root)
			"tilemap":
				var layer := TileMapLayer.new()
				layer.position = at
				layer.tile_set = load(item.tileset_path) as TileSet if item.has("tileset_path") else TILES
				for x in int(item.cols):
					for y in int(item.rows):
						if item.has("atlas"):
							var atlas: Array = item.atlas
							var variants := int(item.get("variants",1))
							layer.set_cell(Vector2i(x,y),0,Vector2i(int(atlas[0])+(x*3+y*7)%variants,int(atlas[1])))
						else:
							layer.set_cell(Vector2i(x,y),0,Vector2i(x%20,(7 if item.style else 1)+y%5))
				attach(environment,layer,item.name,root)
			"label":
				var label := Label.new()
				label.position = at
				label.text = item.text
				label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				label.add_theme_font_override("font",FONT)
				label.add_theme_font_size_override("font_size",12)
				label.add_theme_color_override("font_color",Color("#fff0c7"))
				label.add_theme_color_override("font_outline_color",Color("#1f2e38"))
				label.add_theme_constant_override("outline_size",3)
				attach(environment,label,item.name,root)
			"marker":
				var marker := Marker2D.new()
				marker.position = at
				attach(root.get_node(item.group),marker,item.name,root)
			"collision":
				var body := StaticBody2D.new()
				body.position = at
				body.collision_layer = 0
				body.collision_mask = 0
				attach(root.get_node("Collisions"),body,item.name,root)
				var shape := CollisionShape2D.new()
				var bounds := RectangleShape2D.new()
				bounds.size = Vector2(item.w,item.h)
				shape.shape = bounds
				attach(body,shape,"Shape",root)
			"actor":
				var actor := Node2D.new()
				actor.position = at
				var dialogue_id: String = item.get("dialogue_id","shanghai.story."+String(item.get("stage","")))
				if not dialogue_id.is_empty():
					actor.set_meta("dialogue_id",dialogue_id)
				attach(root.get_node("NPCs"),actor,item.name,root)
				var sprite := Sprite2D.new()
				sprite.texture = PEOPLE
				sprite.region_enabled = true
				sprite.region_rect = Rect2(int(item.get("column",0))*128,int(item.row)*192,128,192)
				sprite.position = Vector2(0,-30)
				sprite.scale = Vector2.ONE*0.3125
				attach(actor,sprite,"Sprite",root)
				if item.get("ambient",false):
					continue
				var bubble = BUBBLE.instantiate()
				bubble.position = Vector2(0,-62)
				bubble.kind = "white" if item.has("dialogue_id") else "orange"
				if item.has("dialogue_id"):
					bubble.dialogue_id = dialogue_id
				else:
					bubble.story_stage = item.stage
				bubble.interaction_offset = Vector2(0,72)
				attach(actor,bubble,"InteractionBubble",root)
	var packed := PackedScene.new()
	var error := packed.pack(root)
	if error==OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(String(recipe.path).get_base_dir()))
		error = ResourceSaver.save(packed,recipe.path)
	root.free()
	if error!=OK:
		push_error("Shanghai scene generation failed: "+String(recipe.path))
