extends RefCounted
## A slow, forgiving follow ride. Static geometry and guide path come from Godot.
const STAGE := "suzhou_noodle_alley"
const ROOM := "day_suzhou_noodle_alley"
const DATA := "res://assets/data/chapter_03_suzhou/noodle_alley.json"
const Pronunciation := preload("res://scripts/ui/pronunciation_library.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var course := Curve2D.new()
var corners: Array[float] = []
var lead := 0.0
var end := 0.0
var shown := -2

func choose(route) -> void:
	var g = route.game
	if not g.book.file.get_value("visited_suzhou","noodle_alley_ride",false):
		g._note(content.speaker,content.invitation,route._transition.bind(STAGE),"Ride with Tao")
		return
	g._clear()
	g._frame(content.speaker,content.revisit)
	g._button("Ride the alley",Rect2(150,293,148,32),route._transition.bind(STAGE))
	g._button("Go to the shop",Rect2(327,293,162,32),route._transition.bind("suzhou_market"),true)

func enter(g) -> void:
	course.clear_points()
	corners.clear()
	end=0.0
	lead=0.0
	shown=-2
	var n = g.art.locations.current.get_node("RidePath")
	var last := Vector2.ZERO
	for key in ["LeadStart","LeftTurn","RightTurn","FinalTurn","BikeRack"]:
		var point: Vector2 = g.art.location_point("RidePath/"+key,Vector2.ZERO)
		if course.point_count>0:
			end+=last.distance_to(point)
			if key!="BikeRack":
				corners.append(end)
		course.add_point(point)
		last=point
	assert(n.get_child_count()>=5)
	_update_rider(g,0.0)

func hud(g) -> void:
	shown=-2
	g.art.story_npc=false
	g.art.marker=0
	g.art.mounted_bike=0
	g.art.picked=false
	_update_rider(g,0.0)

func ready(g) -> bool:
	return course.point_count>1 and g.art.feet.distance_to(Vector2(g.current.x,g.current.y))<39.0

func finish(route) -> void:
	var g = route.game
	g.art.mounted_bike=-1
	g.book.file.set_value("visited_suzhou","noodle_alley_ride",true)
	g.book.save()
	g._note(content.speaker,content.arrival,route._transition.bind("suzhou_market"),"Go inside")

func tick(g, delta: float) -> void:
	_update_rider(g,delta)

func _update_rider(g, delta: float) -> void:
	if course.point_count<2:
		return
	var a = g.art
	var progress := course.get_closest_offset(a.feet)
	var before := lead
	# Tao does not disappear around the bend or race a player using the stick.
	# Reversing or stopping cannot lose the ride.
	lead=move_toward(lead,clampf(progress+75.0,0.0,end),delta*220.0)
	a.day.follow=course.sample_baked(lead)
	var d := course.sample_baked(minf(lead+12.0,end)) - course.sample_baked(maxf(lead-4.0,0.0))
	a.day.direction=3 if d.x>0.1 else (1 if d.x< -0.1 else (2 if d.y<0 else 0))
	a.day.walking=absf(lead-before)>0.01
	var at_end := ready(g)
	a.mounted_bike=-1 if at_end else 0
	var objective := g.ui.get_node_or_null("Objective") as Label
	if objective!=null:
		objective.text=content.ready if at_end else content.following
	if not is_instance_valid(objective):
		return
	var cue := -1
	if not at_end:
		for i in corners.size():
			if progress>=corners[i]-138.0 and progress<corners[i]+16.0:
				cue=i
				break
	if cue!=shown:
		shown=cue
		_cue(g,cue)

func _cue(g, i: int) -> void:
	var old: Control = g.ui.get_node_or_null("BicycleCue")
	if old!=null:
		g.ui.remove_child(old)
		old.queue_free()
	if i<0:
		return
	var line: Dictionary=content.cues[i]
	var panel := Panel.new()
	panel.name="BicycleCue"
	panel.position=Vector2(11,10)
	panel.size=Vector2(258,65)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color=Color("#222831f2")
	box.border_color=Color("#b49059")
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel",box)
	g.ui.add_child(panel)
	_text(panel,line.pinyin,Vector2(14,6),13,Color("#f3d2a3"))
	_text(panel,line.hanzi,Vector2(13,22),23,Color("#fff5d8"))
	_text(panel,line.arrow,Vector2(48,19),23,Color("#f9be74"))
	_text(panel,content.speaker,Vector2(85,8),10,Color("#c9b38c"))
	var gloss := _text(panel,line.english,Vector2(85,26),11,Color("#fff5df"))
	gloss.size=Vector2(160,34)
	gloss.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var clip := Pronunciation.clip(line.hanzi)
	if clip!=null:
		var voice := AudioStreamPlayer.new()
		voice.stream=clip
		panel.add_child(voice)
		var speak := Flashcard.audio_button(voice)
		speak.position=Vector2(218,6)
		speak.size=Vector2(32,23)
		speak.tooltip_text="Hear "+str(line.pinyin)
		panel.add_child(speak)

func _text(parent: Control, value: String, at: Vector2, height: int, tint: Color) -> Label:
	var label := Label.new()
	label.text=value
	label.position=at
	label.add_theme_font_size_override("font_size",height)
	label.add_theme_color_override("font_color",tint)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label
