@tool
extends EditorScript
## Explicit in-place authored refinement. Only listed cells and named new blockers
## are touched; existing story actors, objectives and other designer edits persist.
const RECIPE := "res://tools/recipes/yu_garden.json"
const Generator := preload("res://tools/generate_yu_garden.gd")
const SCENE := "res://scenes/chapter_02_shanghai/parts/yu_garden_expansion.tscn"

func _run() -> void:
	if refine() == OK:
		get_editor_interface().get_resource_filesystem().scan()

func refine() -> Error:
	var recipe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECIPE))
	var scene = load(SCENE) as PackedScene
	if scene == null:
		return ERR_FILE_NOT_FOUND
	var garden := scene.instantiate()
	for layer_name in recipe.refinement_cells:
		var layer := garden.get_node("Environment/"+layer_name) as TileMapLayer
		for c in recipe.refinement_cells[layer_name]:
			layer.set_cell(Vector2i(int(c[0]),int(c[1])),int(c[4]),Vector2i(int(c[2]),int(c[3])))
	var collisions := garden.get_node("Collisions")
	for item in recipe.refinement_colliders:
		if collisions.has_node(item[0]):
			continue # Keep manual edits if this explicit refinement is run again.
		var body := StaticBody2D.new()
		body.name = item[0]
		body.position = Vector2(item[1],item[2])
		body.collision_layer = 0
		body.collision_mask = 0
		collisions.add_child(body)
		body.owner = garden
		var shape := CollisionShape2D.new()
		shape.name = "Shape"
		var bounds := RectangleShape2D.new()
		bounds.size = Vector2(item[3],item[4])
		shape.shape = bounds
		body.add_child(shape)
		shape.owner = garden
	# Correct stale skin indices so every existing authored actor is visible.
	for item in recipe.actors:
		var sprite := garden.get_node_or_null("NPCs/"+String(item[0])+"/Sprite") as Sprite2D
		if sprite != null:
			sprite.region_rect = Generator.actor_sprite_region(int(item[5]))
	var packed := PackedScene.new()
	var error := packed.pack(garden)
	if error == OK:
		error = ResourceSaver.save(packed,SCENE)
	garden.free()
	return error
