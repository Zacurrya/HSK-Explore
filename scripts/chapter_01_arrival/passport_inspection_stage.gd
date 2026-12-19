extends RefCounted
## Pudong passport hall presentation: native markers, crowd/feet tweens and
## the temporary document overlay. No book, lesson, input or route ownership.
const World := preload("res://scripts/journey/world_renderer.gd")
const Passport := preload("res://scripts/ui/passport.gd")

static func join_queue(world: World, current: Dictionary) -> void:
	world.traffic.queue_progress = 0
	var line_end := world.location_point("NPCs/QueueEnd",Vector2(2096,325))
	current.x = line_end.x
	current.y = line_end.y
	world.feet = world.location_point("SpawnPoints/Initial",Vector2(2096,566))
	world.face = 2
	current.objective = "Join the foreigners’ queue on the left"

static func move_to_waiting(world: World) -> void:
	var line := world.create_tween()
	line.tween_property(world.traffic,"queue_progress",1.0,1.2)
	line.parallel().tween_property(world,"feet:y",world.location_point("NPCs/Waiting",Vector2(2096,275)).y,0.6)
	await line.finished

static func move_to_counter(world: World) -> void:
	var line := world.create_tween()
	line.tween_property(world.traffic,"queue_progress",2.0,1.2)
	line.tween_property(world,"feet:y",world.location_point("NPCs/Counter",Vector2(2096,221)).y,.3)
	await line.finished

static func place_document(world: World, ui: Control, traveller_name: String) -> Passport:
	world.desk = true
	var passport := Passport.new()
	ui.add_child(passport)
	passport.position = Vector2(-46,49)
	passport.closed()
	passport.identity(world.traveller,traveller_name)
	ui.create_tween().tween_property(passport,"position:y",35,.24)
	return passport

static func unfold_document(ui: Control, passport: Passport) -> void:
	for node in ui.get_children():
		if node!=passport:
			ui.remove_child(node)
			node.queue_free()
	ui.create_tween().tween_property(passport,"position:x",76,.3)
	Sound.play("page")
	await passport.unfold(true)

static func clear_desk(world: World) -> void:
	world.desk = false

static func return_from_mezzanine(world: World) -> void:
	world.room = "S03"
	world.day.stage = ""
	world.day.exits = []
	world.day.npc = []
	world.feet = world.location_point("SpawnPoints/FromMezzanine",Vector2(2184,201))
	world.face = 0

static func mark_cleared(world: World, current: Dictionary) -> void:
	world.cleared = true
	var point := world.location_point("Exits/ToMezzanine",Vector2(2184,168))
	current.x = point.x
	current.y = point.y
	current.objective = "Head up into the arrivals hall"
