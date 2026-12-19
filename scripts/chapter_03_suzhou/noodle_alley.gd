extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
const ObjectiveCard := preload("res://scripts/ui/objective_card.gd")
## A slow, forgiving follow ride. Static geometry and guide path come from Godot.
const STAGE := "suzhou_noodle_alley"
const ROOM := "day_suzhou_noodle_alley"
const DATA := "chapter_03_suzhou/noodle_alley"
const Caption := preload("res://scenes/chapter_03_suzhou/parts/cycle_caption.tscn")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const LINES := {
	"left": preload("res://assets/audio/voice/suzhou/ride/left.ogg"),
	"right": preload("res://assets/audio/voice/suzhou/ride/right.ogg"),
	"again": preload("res://assets/audio/voice/suzhou/ride/again.ogg"),
	"fish": preload("res://assets/audio/voice/suzhou/ride/fish.ogg"),
	"cat": preload("res://assets/audio/voice/suzhou/ride/cat.ogg"),
	"regular": preload("res://assets/audio/voice/suzhou/ride/regular.ogg"),
}
const WARNING := 250.0 # 1.62 s at the fastest sustained pedal speed.
const RELEASE := 30.0
const REARM := 70.0
var last_progress := 0.0
var previous_feet := Vector2.ZERO
var aside_points: Array[float] = []
var heard := {}
var aside := -1
var remaining := 0.0
var caption: Panel
var content: Dictionary = DialogueData.document(DATA)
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
	var street = g.art.locations.current
	last_progress = 0
	previous_feet = g.art.feet
	aside = -1
	aside_points.clear()
	heard.clear()
	street.start_ride(g)
	g.art.face = 3
	var last := Vector2.ZERO
	for key in ["LeadStart","LeftTurn","RightTurn","FinalTurn","BikeRack"]:
		var point: Vector2 = g.art.location_point("RidePath/"+key,Vector2.ZERO)
		if course.point_count>0:
			end+=last.distance_to(point)
			if key!="BikeRack":
				corners.append(end)
		course.add_point(point)
		last=point
	for line in content.asides:
		var point: Vector2 = g.art.location_point("Conversation/"+line.marker,Vector2.ZERO)
		aside_points.append(course.get_closest_offset(point))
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
	# The approach begins behind LeadStart. Project it onto the extension of
	# that first leg rather than making Tao pedal away from an idle player.
	var lead_progress := progress
	if progress==0.0:
		var start := course.get_point_position(0)
		lead_progress = (a.feet-start).dot(start.direction_to(course.get_point_position(1)))
	# Tao does not disappear around the bend or race a player using the stick.
	# Reversing or stopping cannot lose the ride.
	lead=move_toward(lead,clampf(lead_progress+67.0,0.0,end),delta*220.0)
	a.day.follow=course.sample_baked(lead)
	var d := course.sample_baked(minf(lead+12.0,end)) - course.sample_baked(maxf(lead-4.0,0.0))
	if lead<before:
		d = -d
	if lead!=before or delta==0:
		a.day.direction=(3 if d.x>0 else 1) if absf(d.x)>absf(d.y) else (2 if d.y<0 else 0)
	a.day.walking=absf(lead-before)>0.01
	a.day.pedal_time += absf(lead-before)/154.0 if a.day.walking else -a.day.pedal_time
	var at_end := ready(g)
	a.mounted_bike=-1 if at_end else 0
	var objective := g.ui.get_node_or_null("Objective") as ObjectiveCard
	if objective!=null:
		objective.text=content.ready if at_end else content.following
	if not is_instance_valid(objective):
		return
	var street = a.locations.current
	street.get_node("Environment/FamilyCourt/ParkedCycle").visible=at_end
	var speed := previous_feet.distance_to(a.feet)/maxf(delta,.001)
	previous_feet = a.feet
	if AudioServer.is_bus_mute(0) and street.voice.playing:
		street.voice.stop()
	var cue := -1
	var advancing := progress>last_progress
	var reversing := progress<last_progress
	for i in corners.size():
		if progress<corners[i]-WARNING-REARM:
			heard.erase(content.cues[i].id)
		if progress>=corners[i]-WARNING and progress<corners[i]+RELEASE:
			if advancing or shown==i:
				cue=i
	if reversing and street.voice.playing:
		street.voice.stop()
	# A visible arrow survives a pause. Reverse traversal never starts a call,
	# and bouncing on a threshold cannot cause a stream of repeated clips.
	if cue!=shown:
		_clear_caption(street)
		shown=cue
		if cue>=0:
			_show(g,content.cues[cue])
	if cue>=0:
		var line: Dictionary = content.cues[cue]
		if advancing and not heard.has(line.id):
			street.call_out(LINES[line.id])
			heard[line.id]=true
	elif aside>=0:
		remaining-=delta
		if remaining<=0 or reversing or at_end:
			_clear_caption(street)
	elif advancing and not at_end:
		for i in aside_points.size():
			var line: Dictionary = content.asides[i]
			# Do not queue chatter. A jump, U-turn, or approaching instruction
			# always wins. An incidental story beat plays once in a ride.
			if heard.has(line.id) or last_progress>=aside_points[i] or progress<aside_points[i] or progress-aside_points[i]>60:
				continue
			var room := true
			for corner in corners:
				if corner>progress and corner-progress<WARNING+LINES[line.id].get_length()*154+50:
					room=false
			if not room:
				continue
			aside=i
			remaining=2.45
			heard[line.id]=true
			_show(g,line)
			street.call_out(LINES[line.id])
			break
	last_progress=progress
	street.ambience(g,progress,corners,0.0 if at_end else speed,delta)

func _clear_caption(street) -> void:
	aside=-1
	street.voice.stop()
	if is_instance_valid(caption):
		if caption.get_parent()!=null:
			caption.get_parent().remove_child(caption)
		caption.queue_free()
	caption=null

func _show(g, line: Dictionary) -> void:
	caption=Caption.instantiate()
	g.ui.add_child(caption)
	caption.get_node("Arrow").text=line.get("arrow","")
	var complete := true
	var reading: HBoxContainer = caption.get_node("Reading")
	if line.has("arrow"):
		reading.size.x=105
	var glosses := String(line.literal).split(" · ")
	for index in line.words.size():
		var word: String = line.words[index]
		var units: String = g.book.understood([word]).reading
		var known := not units.contains("?")
		complete = complete and known
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation",0)
		reading.add_child(column)
		column.add_child(Ruby.new(word,units,16,10))
		var gloss := Label.new()
		gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gloss.text = glosses[index] if known else ""
		gloss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gloss.add_theme_font_size_override("font_size",9)
		gloss.add_theme_color_override("font_color",Color("#b7d1d1"))
		column.add_child(gloss)
	# An unlearned word never reveals its translation. The arrow and a
	# landmark still make the turn playable without a vocabulary detour.
	caption.get_node("Speaker").text=content.speaker if complete else content.hint_title
	caption.get_node("Meaning").text=line.english if complete else line.hint
