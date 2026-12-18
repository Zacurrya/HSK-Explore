extends RefCounted
## Turns the Huangshan sketch into two small, visible actions on the Jingdezhen stay.
const SECTION := "jingdezhen_story"

func enter(chapter, stage: String) -> void:
	var scene: Node = chapter.game.art.locations.current
	if not is_instance_valid(scene):
		return
	if stage in ["potters_room","potters_morning","kiln_courtyard"]:
		var page = scene.get_node_or_null("Environment/SketchAtWen" if stage=="kiln_courtyard" else "Environment/SketchUnderCup")
		if page:page.show_ink(chapter.game.book.file.get_value(SECTION,"mountain_pencil_v1",[]))
	if stage in ["potters_room", "potters_morning"]:
		var save = chapter.game.book.file
		var placed := bool(save.get_value(SECTION, "sketch_placed", false))
		var carried := bool(save.get_value(SECTION, "sketch_carried", false))
		var handed := bool(save.get_value(SECTION, "sketch_handed", false))
		_set_visible(scene, "Environment/SketchUnderCup", placed and not carried and not handed)
		if stage == "potters_room" and (placed or handed):
			_set_target(chapter, "Objectives/potters_room", "Go to bed or leave")
		elif stage == "potters_morning" and (carried or handed):
			_set_target(chapter, "Objectives/potters_morning", "Check out" if handed else "Check out with the sketch")
	elif stage == "kiln_courtyard":
		_set_visible(scene, "Environment/SketchAtWen", bool(chapter.game.book.file.get_value(SECTION, "sketch_handed", false)))

func interact(chapter) -> bool:
	var game = chapter.game
	var locations = game.art.locations
	var scene: Node = locations.current
	if not is_instance_valid(scene):
		return false
	match chapter.stage:
		"potters_room":
			if bool(game.book.file.get_value(SECTION, "sketch_placed", false)):
				return false
			if not _at_marker(game, "Objectives/potters_sketch"):
				return false
			game.book.file.set_value(SECTION, "sketch_placed", true)
			_set_visible(scene, "Environment/SketchUnderCup", true)
			_focus(chapter, "Objectives/potters_room", "Go to bed or leave")
			return true
		"potters_morning":
			if bool(game.book.file.get_value(SECTION, "sketch_carried", false)) or bool(game.book.file.get_value(SECTION, "sketch_handed", false)):
				return false
			if not _at_marker(game, "Objectives/potters_sketch"):
				return false
			game.book.file.set_value(SECTION, "sketch_carried", true)
			_set_visible(scene, "Environment/SketchUnderCup", false)
			_focus(chapter, "Objectives/potters_morning", "Check out with the sketch")
			return true
		"kiln_courtyard":
			if bool(game.book.file.get_value(SECTION, "sketch_handed", false)):
				return false
			var wen := scene.get_node_or_null("NPCs/porcelain_master") as Node2D
			if wen == null or game.art.feet.distance_to(locations.dialogue_position(wen)) > 72.0:
				return false
			game.book.file.set_value(SECTION, "sketch_carried", false)
			game.book.file.set_value(SECTION, "sketch_handed", true)
			_set_visible(scene, "Environment/SketchAtWen", true)
			game.book.save()
	return false

func _at_marker(game, path: String) -> bool:
	var marker := game.art.locations.current.get_node_or_null(path) as Marker2D
	return marker != null and game.art.feet.distance_to(game.art.locations.dialogue_position(marker)) < 54.0

func _set_target(chapter, path: String, objective: String) -> void:
	var game = chapter.game
	var marker := game.art.locations.current.get_node_or_null(path) as Marker2D
	if marker == null:
		return
	var point: Vector2 = game.art.locations.dialogue_position(marker)
	game.current.x = point.x
	game.current.y = point.y
	game.current.objective = objective

func _focus(chapter, path: String, objective: String) -> void:
	_set_target(chapter, path, objective)
	var game = chapter.game
	chapter.base_objective = {"x":game.current.x,"y":game.current.y,"objective":game.current.objective}
	game.book.save()
	game._hud()
	game._update_interaction()

func _set_visible(scene: Node, path: String, visible: bool) -> void:
	var sketch := scene.get_node_or_null(path) as CanvasItem
	if sketch != null:
		sketch.visible = visible
