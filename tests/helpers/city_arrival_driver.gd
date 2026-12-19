extends RefCounted
## The player moves via the production controller and action. Fixtures select only the preceding chapter.
static func move_to(game,goal:Vector2,touch:bool) -> bool:
	for iteration in 15:
		if game.art.feet.distance_to(goal)<10:return true
		var start:Vector2=game.art.feet
		var target:Vector2=start+(goal-start).limit_length(200.0)
		var path:PackedVector2Array=game.art.locations.authored_walk_path(start,target)
		if path.is_empty():return false
		if touch:
			var press:=InputEventScreenTouch.new();press.index=1;press.pressed=true
			press.position=game.get_global_transform_with_canvas()*(target-Vector2(game.art.scroll(),game.art.vertical_scroll()))
			game._unhandled_input(press)
			for frame in 450:
				game.player_motion.tick(.016)
				if game.art.day.walks.path.is_empty() and game.destination==Vector2.ZERO:break
		else:
			for point in path:
				for frame in 24:
					var delta:Vector2=point-game.art.feet
					if delta.length()<3.6:break
					var acts:Array=[]
					if absf(delta.x)>2.3:acts.append("ui_right" if delta.x>0 else "ui_left")
					if absf(delta.y)>2.3:acts.append("ui_down" if delta.y>0 else "ui_up")
					for act in acts:Input.action_press(act)
					game.player_motion.tick(.012)
					for act in acts:Input.action_release(act)
		if game.fade.busy or is_instance_valid(game.chapter.station_arrival_view):return true
		if game.art.feet.distance_to(start)<1.0:return false
	return game.art.feet.distance_to(goal)<12

static func press(game,touch:bool) -> bool:
	game._update_interaction()
	if not game.action.visible:return false
	if touch:game.action.pressed.emit()
	else:
		var event:=InputEventKey.new();event.keycode=KEY_E;event.pressed=true
		game._unhandled_input(event)
	return true

static func park(game,touch:bool=false) -> bool:
	var p:Vector2=game.art.location_point("Objectives/ParkMoped",Vector2.INF)
	# The marker can sit on the rack; approach from the drivable side if needed.
	for offset in [Vector2.ZERO, Vector2(0,25), Vector2(0,-25), Vector2(-25,0), Vector2(25,0)]:
		if move_to(game,p+offset,touch) and press(game,touch) and not game.art.riding_moped:
			return true
	return false

static func walk_in(game,touch:bool=false) -> bool:
	var p:Vector2=game.art.location_point("Objectives/WalkIntoTown",Vector2.INF)
	return move_to(game,p,touch) and (game.fade.busy or is_instance_valid(game.chapter.station_arrival_view) or press(game,touch))
