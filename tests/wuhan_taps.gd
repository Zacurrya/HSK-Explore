extends "res://tests/wuhan_journey.gd"
## Exercise the same chapter with in-view clicks, not injected waypoint queues.
## Run on a disposable save with WUHAN_CONTROL=touch (mouse emulation)
## or WUHAN_CONTROL=click. Use a real rendering backend for parsed screen taps.
var taps:=0

func _walk(goal: Vector2,radius := 24.0) -> void:
	var art=game.art
	var motion=game.player_motion
	var path:PackedVector2Array=art.locations.authored_walk_path(art.feet,goal,motion.standing_footing())
	assert(not path.is_empty())
	assert(mode in ["click","touch"])
	if mode=="touch": Input.emulate_mouse_from_touch=true
	var i:=0
	# Pick distant in-frame destinations, then let the real input handler
	# plan its path, including possible snaps to an exit or conversation.
	while i<path.size():
		if art.feet.distance_to(goal)<radius*.6: break
		art.locations.sync_camera(art)
		var camera:=Vector2(art.scroll(),art.vertical_scroll())
		var bounds:=Rect2(9,9,622,342)
		var target:Vector2=path[i]
		var next:=i+1
		while next<path.size() and bounds.has_point(path[next]-camera):
			target=path[next]
			next+=1
		var onscreen:=target-camera
		assert(Rect2(0,0,640,360).has_point(onscreen),str([game.chapter.stage,art.feet,target,onscreen,goal]))
		var pos:Vector2=game.get_global_transform_with_canvas()*onscreen
		if mode=="touch":
			var tap:=InputEventScreenTouch.new()
			tap.index=0
			tap.position=root.get_final_transform()*pos
			tap.pressed=true
			Input.parse_input_event(tap)
			Input.flush_buffered_events()
			tap=tap.duplicate()
			tap.pressed=false
			Input.parse_input_event(tap)
			Input.flush_buffered_events()
		else:
			var click:=InputEventMouseButton.new()
			click.position=pos
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			game._unhandled_input(click)
		assert(not art.day.walks.path.is_empty(),str([game.chapter.stage,taps,art.feet,goal,onscreen]))
		for k in 900:
			if art.day.walks.path.is_empty(): break
			motion.tick(1.0/60.0)
		taps+=1
		i=next
	assert(art.feet.distance_to(goal)<radius,str([game.chapter.stage,"stuck",art.feet,goal]))
	steps+=1
	print(taps, " ",mode," inputs; arrived ",game.chapter.stage," ",art.feet)
