extends Node2D
## The walk back to the player's moped becomes available after the last rider.
const KEY := "pass_conversations"
var conversations: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_05_huangshan/pass_riders.json"))
var next_rider: Dictionary

func guide(route) -> void:
	var game = route.game
	next_rider = {}
	for rider in conversations:
		if not game.book.file.get_value(KEY,rider.actor,false):
			next_rider = rider
			var actor := $Pavilion/NPCs.get_node(rider.actor) as Node2D
			var bubble = actor.get_node("InteractionBubble")
			var target: Vector2 = game.art.locations.dialogue_position(bubble)+bubble.interaction_offset
			game.art.locations.required_actor = actor
			game.current.x = target.x
			game.current.y = target.y
			game.current.objective = rider.objective
			return
	$Rain.clear_sky()
	var return_point: Vector2 = game.art.locations.point(route.data.get("marker","Objectives/Next"),Vector2.ZERO)
	game.current.x = return_point.x
	game.current.y = return_point.y
	game.current.objective = route.data.objective

func talk(route) -> void:
	var game = route.game
	game._clear()
	game.art.face = 2
	var beats: Array = next_rider.beats.duplicate()
	# Review words already taught on this save, favoring the least recalled.
	var pool: Dictionary = next_rider.get("review",{})
	var candidates := pool.keys().filter(func(word): return game.book.records.has(word))
	candidates.sort_custom(func(a,b): return game.book.records[a].hits < game.book.records[b].hits)
	for word in candidates.slice(0,2):
		beats.append(["recall",word,pool[word]])
	beats.append_array(next_rider.get("finish",[]))
	route.run(beats,0,func():
		game.book.file.set_value(KEY,next_rider.actor,true)
		game.book.save()
		route.hud()
	)
