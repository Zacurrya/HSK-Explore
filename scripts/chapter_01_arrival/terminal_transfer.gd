extends RefCounted
## One story beat, three physical routes. The native exit closest to the
## traveller owns the chevron, E/A prompt and destination landing.
var connector := ""

func follow(game) -> void:
	var a = game.art
	var exits: Node = a.locations.current.get_node("Exits")
	var distance := INF
	for node in exits.get_children():
		if node is not Marker2D:
			continue
		var point: Vector2 = a.locations.dialogue_position(node)
		var gap := point.distance_squared_to(a.feet)
		if gap < distance:
			distance = gap
			connector = node.name
			game.current.x = point.x
			game.current.y = point.y
			a.marker = point.x
			a.marker_y = point.y

func descend(game) -> void:
	var a = game.art
	a.face = 2
	var entrance := Vector2(game.current.x,game.current.y)
	var tween: Tween = game.create_tween()
	tween.tween_property(a,"feet",entrance,0.12)
	if connector=="Lift":
		Sound.play("gate")
		tween.tween_property(a,"feet",entrance + Vector2.UP*34,0.22)
		tween.tween_interval(0.29)
	else:
		# Cross the threshold on foot. Escalator treads are animated tiles.
		a.moving = connector=="Stairs"
		tween.tween_property(a,"feet",entrance + Vector2.UP*84,0.64 if a.moving else 0.8)
	await tween.finished
	a.moving = false

func arrive(art) -> void:
	if not connector.is_empty():
		art.feet = art.location_point("SpawnPoints/From"+connector,art.feet)
		art.face = 0
		connector = ""
