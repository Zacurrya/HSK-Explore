@tool
extends EditorScript
## Explicit editor-only recreation of missing Shanghai locations/subassemblies.
## Existing committed scenes are never overwritten. Recipe positions remain editable.
const RECIPE := "res://tools/recipes/shanghai_expansion.json"
const TILES := preload("res://assets/tilesets/shanghai_waterfront_cells.tres")
const BUBBLE := preload("res://scenes/shared/interaction_bubble.tscn")
const PEOPLE := preload("res://assets/art/characters/crowds/pudong_people.png")
const RESIDENTS := preload("res://assets/art/characters/crowds/residents.png")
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
			"packed":
				var packed_part := load(item.path) as PackedScene
				var child := packed_part.instantiate() as Node2D
				child.position = at
				attach(environment,child,item.name,root)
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
			"packed_scene":
				var assembly := (load(item.path) as PackedScene).instantiate() as Node2D
				assembly.position = at
				attach(environment,assembly,item.name,root)
			"tilemap":
				var layer := TileMapLayer.new()
				layer.position = at
				layer.tile_set = load(item.tileset_path) as TileSet if item.has("tileset_path") else TILES
				for x in int(item.cols):
					for y in int(item.rows):
						if item.has("cells"):
							# Native atlas source zero, row-major; -1 leaves a transparent cell.
							var code := int(item.cells[y][x])
							var source := layer.tile_set.get_source(0) as TileSetAtlasSource
							var columns := source.get_atlas_grid_size().x
							if code >= 0:
								layer.set_cell(Vector2i(x,y),0,Vector2i(code%columns,code/columns))
						elif item.has("atlas"):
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
				var resident := bool(item.get("resident",false))
				sprite.texture = RESIDENTS if resident else PEOPLE
				sprite.region_enabled = true
				var frame := Vector2(64,96) if resident else Vector2(128,192)
				sprite.region_rect = Rect2(frame*Vector2(int(item.get("column",0)),int(item.row)),frame)
				var sprite_height := float(item.get("sprite_height",60))
				sprite.position = Vector2(0,-sprite_height/2)
				sprite.scale = Vector2.ONE*(sprite_height/frame.y)
				attach(actor,sprite,"Sprite",root)
				if item.get("ambient",false):
					continue
				var bubble = BUBBLE.instantiate()
				bubble.position = Vector2(0,-sprite_height-2)
				if item.has("stage"):
					bubble.kind = "orange"
					bubble.story_stage = item.stage
				else:
					bubble.dialogue_id = dialogue_id
				var offset: Array = item.get("bubble_offset",[0,sprite_height+12])
				bubble.interaction_offset = Vector2(offset[0],offset[1])
				attach(actor,bubble,"InteractionBubble",root)
	var packed := PackedScene.new()
	var error := packed.pack(root)
	if error==OK:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(String(recipe.path).get_base_dir()))
		error = ResourceSaver.save(packed,recipe.path)
	root.free()
	if error!=OK:
		push_error("Shanghai scene generation failed: "+String(recipe.path))
