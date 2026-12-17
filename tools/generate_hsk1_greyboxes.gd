@tool
extends EditorScript
## Explicit restore-only generator: no runtime layout creation or external art.
const BUBBLE := preload("res://scenes/shared/interaction_bubble.tscn")
const RECIPE := "res://tools/recipes/hsk1_greybox_locations.json"
func _run() -> void:
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	for recipe in recipes:
		var path: String = "res://" + recipe.path
		if FileAccess.file_exists(path):
			continue
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		var root := Node2D.new()
		root.name = recipe.id
		root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		root.set_meta("world_width", recipe.w)
		root.set_meta("world_height", recipe.h)
		root.set_meta("greybox", true)
		for item in recipe.nodes:
			var parent: Node = root if item.parent == "." else root.get_node(item.parent)
			var child: Node
			match item.kind:
				"group":
					child = Node2D.new()
				"rect":
					var rect := ColorRect.new()
					rect.position = Vector2(item.x,item.y)
					rect.size = Vector2(item.w,item.h)
					rect.color = Color("#"+item.color)
					rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
					child = rect
				"label":
					var label := Label.new()
					label.position = Vector2(item.x,item.y)
					label.text = item.text
					label.add_theme_font_size_override("font_size",12)
					label.add_theme_color_override("font_color",Color("#"+item.color))
					label.mouse_filter = Control.MOUSE_FILTER_IGNORE
					child = label
				"marker":
					var marker := Marker2D.new()
					marker.position = Vector2(item.x,item.y)
					for key in ["destination","dialogue_id"]:
						if item.has(key):
							marker.set_meta(key,item[key])
					child = marker
				"region":
					var body := StaticBody2D.new()
					body.position = Vector2(item.x+item.w/2,item.y+item.h/2)
					body.collision_layer = 0 if item.parent == "Walkable" else 1
					body.collision_mask = 0
					_attach(parent,body,item.name,root)
					var shape := CollisionShape2D.new()
					var bounds := RectangleShape2D.new()
					bounds.size = Vector2(item.w,item.h)
					shape.shape = bounds
					_attach(body,shape,"Shape",root)
					continue
				"npc":
					var actor := Node2D.new()
					actor.position = Vector2(item.x,item.y)
					actor.set_meta("dialogue_id",item.get("ambient_id",item.ids[0] if not item.ids.is_empty() else ""))
					actor.set_meta("dialogue_ids",PackedStringArray(item.ids))
					actor.set_meta("locations",PackedStringArray(item.zones))
					_attach(parent,actor,item.name,root)
					_polygon(actor,"Body",PackedVector2Array([Vector2(-13,-30),Vector2(13,-30),Vector2(13,0),Vector2(-13,0)]),Color("#"+item.color),root)
					_polygon(actor,"Head",PackedVector2Array([Vector2(-9,-46),Vector2(9,-46),Vector2(9,-30),Vector2(-9,-30)]),Color("#e9ccaa"),root)
					var label := Label.new()
					label.position = Vector2(-45,-62)
					label.text = item.speaker
					label.add_theme_font_size_override("font_size",11)
					label.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_attach(actor,label,"Name",root)
					var bubble = BUBBLE.instantiate()
					bubble.position = Vector2(0,-84)
					bubble.interaction_offset = Vector2(0,84)
					bubble.room_keys = PackedStringArray([recipe.id])
					bubble.kind = item.get("bubble_kind","white" if item.ids.is_empty() else "orange")
					bubble.dialogue_id = item.get("playable_id",item.get("ambient_id",item.ids[0] if not item.ids.is_empty() else ""))
					bubble.set_meta("draft_encounter_ids",PackedStringArray(item.ids))
					_attach(actor,bubble,"InteractionBubble",root)
					continue
			if child != null:
				_attach(parent,child,item.name,root)
		var scene := PackedScene.new()
		var error := scene.pack(root)
		if error == OK:
			error = ResourceSaver.save(scene,path)
		root.free()
		if error != OK:
			push_error("Could not save "+path)
	get_editor_interface().get_resource_filesystem().scan()

func _attach(parent: Node, child: Node, label: String, root: Node) -> void:
	child.name = label
	parent.add_child(child)
	child.owner = root

func _polygon(parent: Node, label: String, points: PackedVector2Array, tint: Color, root: Node) -> void:
	var polygon := Polygon2D.new()
	polygon.polygon = points
	polygon.color = tint
	_attach(parent,polygon,label,root)
