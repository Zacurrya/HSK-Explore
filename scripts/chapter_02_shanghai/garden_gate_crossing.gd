extends RefCounted
## A single passing visitor brushes shoulders at the authored gate. No new crowd collision.
static func play(game,after:Callable) -> void:
	var place:Node2D=game.art.locations.current
	if not is_instance_valid(place):after.call();return
	var person:=place.get_node_or_null("NPCs/GateVisitor") as Node2D
	if person==null:after.call();return
	var sprite:=person.get_node("Sprite") as Sprite2D
	var frame:=sprite.region_rect
	var origin:=person.position
	var feet:Vector2=game.art.feet
	# Contact depends on where this player actually approached, not a fixed screen coordinate.
	var side:=1.0 if origin.x>=feet.x else -1.0
	var contact:=feet+Vector2(19*side,1)
	var clear:=feet+Vector2(31*side,4)
	game._clear()
	var stage:String=game.chapter.stage
	var save=game.book.file
	if save.get_value("shanghai_story","met_gate_visitor",false):
		after.call()
		return
	game.art.face=3 if side>0 else 1
	var tween:=person.create_tween()
	sprite.region_rect=Rect2(Vector2(64 if side>0 else 192,frame.position.y),frame.size)
	var rest_y:=sprite.position.y
	var gait:=func(n:float):
		sprite.position.y=rest_y-absf(sin(n*PI))
	tween.tween_method(gait,0.,4.,.53)
	tween.parallel().tween_property(person,"position",contact,.53)
	tween.tween_property(sprite,"rotation",-side*.07,.09)
	tween.parallel().tween_property(game.art,"feet",feet-Vector2(3*side,0),.09)
	tween.tween_property(sprite,"rotation",0.,.18)
	tween.parallel().tween_property(person,"position",clear,.19)
	tween.tween_interval(.24)
	await tween.finished
	if not is_instance_valid(place) or game.chapter.stage!=stage:return
	sprite.position.y=rest_y
	game.art.feet=feet
	save.set_value("shanghai_story","met_gate_visitor",true)
	game.book.save()
	after.call()
