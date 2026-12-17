@tool
extends EditorScript
## Explicitly regenerate missing native scenes from editor-only recipes.
## Never replace a manually edited scene. The runtime never reads these recipes.
const RECIPES := "res://tools/recipes/editor_location_recipes.json"
const Host := preload("res://scripts/journey/location_host.gd")

func _run() -> void:
	var recipes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPES))
	recipes.merge(JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/editor_transit_location_recipes.json")))
	# Composite scenes are declared after their constituent sections by the recipe generator.
	for key in recipes:
		var path: String = Host.scene_path(key)
		if FileAccess.file_exists(path):
			continue
		if recipes[key].has("authored_by"):
			push_warning("Restore %s with %s" % [path, recipes[key].authored_by])
			continue
		# Defer composites until all referenced location scenes have been baked.
		if key in ["pudong_terminal","link_walk"]:
			continue
		_generate(key,recipes[key])
	for key in ["pudong_terminal","link_walk"]:
		if not FileAccess.file_exists(Host.scene_path(key)):
			_generate(key,recipes[key])
	get_editor_interface().get_resource_filesystem().scan()

func _generate(key: String, recipe: Dictionary) -> void:
	var path := Host.scene_path(key)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var root := Node2D.new()
	root.name = key.to_pascal_case()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.set_meta("native_chunks",PackedStringArray(recipe.chunks))
	root.set_meta("world_origin_x",recipe.origin)
	root.set_meta("scroll_x",recipe.scroll)
	if recipe.has("world_size"):
		root.set_meta("world_width", recipe.world_size[0])
		root.set_meta("world_height", recipe.world_size[1])
		root.set_meta("native_click_navigation",recipe.get("click_navigation",false))
	if recipe.has("collision_parts"):
		root.set_meta("collision_parts",PackedStringArray(recipe.collision_parts))
	var nodes := {}
	for name in ["Environment","NPCs","Collisions","SpawnPoints","Objectives","Exits","Walkable"]:
		var group := Node2D.new()
		attach(root,group,name,root)
		nodes[name] = group
	for item in recipe.nodes:
		var parent: Node = nodes[item.parent]
		var child: Node = null
		var point := Vector2(item.x,item.y)
		match item.kind:
			"group","marker":
				child = Marker2D.new() if item.kind=="marker" else Node2D.new()
				(child as Node2D).position = point
			"instance":
				child = (load(item.p) as PackedScene).instantiate()
				(child as Node2D).position = point
			"tilemap":
				var tiles := TileMapLayer.new()
				tiles.tile_set = load(item.p) as TileSet
				tiles.position = point
				for cell in item.cells:
					tiles.set_cell(Vector2i(cell[0],cell[1]),int(cell[2]),Vector2i(cell[3],cell[4]),int(cell[5]))
				child = tiles
			"texture":
				var view := TextureRect.new()
				var texture := load(item.p) as Texture2D
				if item.region != null:
					var crop := AtlasTexture.new()
					crop.atlas = texture
					crop.region = Rect2(item.region[0],item.region[1],item.region[2],item.region[3])
					texture = crop
				if item.has("uniform"):
					view.set_script(preload("res://scripts/characters/worker_preview.gd"))
					view.set("uniform",item.uniform)
					if item.uniform=="chef":
						view.set("skin",3)
						view.set("eye_colour",0)
						view.set("hairstyle",4)
						view.set("eyes",0)
						view.set("brows",2)
				else:
					view.texture = texture
				if item.has("shader"):
					var material := ShaderMaterial.new()
					material.shader = load(item.shader) as Shader
					for parameter in item.get("shader_params",{}):
						material.set_shader_parameter(parameter,item.shader_params[parameter])
					view.material = material
				view.mouse_filter = Control.MOUSE_FILTER_IGNORE
				view.position = point
				if item.w != null:
					view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					view.size = Vector2(item.w,item.h)
				child = view
			"rect":
				var box := ColorRect.new()
				box.position = point
				box.size = Vector2(item.w,item.h)
				box.color = Color("#"+str(item.c))
				box.mouse_filter = Control.MOUSE_FILTER_IGNORE
				child = box
			"collision":
				var body := StaticBody2D.new()
				body.position = point
				body.collision_layer = 0
				body.collision_mask = 0
				attach(parent,body,item.name,root)
				var shape := CollisionShape2D.new()
				var bounds := RectangleShape2D.new()
				bounds.size = Vector2(item.w,item.h)
				shape.shape = bounds
				attach(body,shape,"Shape",root)
				nodes[item.name] = body
				continue
			"label","sign":
				var label := Label.new()
				label.text = item.t
				label.add_theme_font_override("font",preload("res://assets/art/ui/fonts/noto_sc.otf"))
				label.add_theme_font_size_override("font_size",item.size)
				label.add_theme_color_override("font_color",Color("#"+str(item.get("c","ffd37e"))))
				label.mouse_filter = Control.MOUSE_FILTER_IGNORE
				if item.kind=="sign":
					var group := Node2D.new()
					group.position = point
					attach(parent,group,item.name,root)
					var width := label.get_theme_font("font").get_string_size(item.t,HORIZONTAL_ALIGNMENT_LEFT,-1,item.size).x+18
					var box := ColorRect.new()
					box.color = Color("#18243d")
					box.size = Vector2(width,19)
					box.mouse_filter = Control.MOUSE_FILTER_IGNORE
					attach(group,box,"Background",root)
					var edge := ColorRect.new()
					edge.color = Color("#74859b")
					edge.size = Vector2(width,1)
					edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
					attach(group,edge,"Highlight",root)
					label.position = Vector2(9,1)
					attach(group,label,"Text",root)
					nodes[item.name] = group
					continue
				label.position = point-Vector2(0,item.size)
				if item.width != null:
					label.size.x = item.width
					label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				child = label
		if child != null:
			attach(parent,child,item.name,root)
			nodes[item.name] = child
	var packed := PackedScene.new()
	var error := packed.pack(root)
	if error == OK:
		error = ResourceSaver.save(packed,path)
	root.free()
	if error != OK:
		push_error("Could not generate "+path+": "+error_string(error))
	else:
		print("Generated ",path)

func attach(parent: Node, child: Node, name: String, root: Node) -> void:
	child.name = name
	parent.add_child(child)
	child.owner = root
