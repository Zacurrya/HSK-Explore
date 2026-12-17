extends "res://scripts/chapter_09_chongqing/chapter_preview.gd"
## Same optional walk for the through chapter and the independent scene picker.
## Do not replace the book, the required-route checkpoint or the player's traveller.
@export var quay_only := false
const DISTRICT := "cq_chaotianmen"
const NOTES := "res://assets/data/chapter_09_chongqing/chaotianmen.json"
const SAVE_SECTION := "chaotianmen_scarf"
const Recall := preload("res://scripts/chapter_09_chongqing/chaotianmen_recall.gd")
var visit: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NOTES))
var lines := {}
var quay_x: float
var arriving := false
var layered: Array[Node2D] = []

func _ready() -> void:
	scopes[DISTRICT] = visit.district
	for record in visit.encounters:
		lines[record.dialogue_id] = record
	arriving = quay_only
	super()

func start_rail(first_room := "cq_liziba_viewpoint", entry := "StreetEntry", returning := false) -> void:
	if not quay_only:
		super(first_room,entry,returning)
		return
	enter(DISTRICT,"from_line_one")
	# A quick return to the picker must not leave an Ogg loop on a retired node.
	create_tween().tween_interval(.35).finished.connect(_start_bed)

func enter(room: String, spawn: String) -> void:
	layered.clear()
	super(room,spawn)
	if room!=DISTRICT:return
	if quay_only:
		markers.erase("to_promenade")
		locations.current.get_node("Environment/BackAlongRiver").hide()
	locations.current.get_node("Environment/FinishedSample").visible = _returned()
	if not quay_only:
		# This branch continues at dusk; keep the independent daytime art preview.
		locations.current.get_node("Environment").modulate = Color(.80,.78,.89)
	for prop in locations.current.get_node("Environment").get_children():
		if prop.has_meta("depth_y"):layered.append(prop)
	quay_x = locations.point("EncounterAnchors/quay", Vector2.ZERO).x
	var boat: Sprite2D = locations.current.get_node("Environment/Barge")
	var east: Marker2D = locations.current.get_node("Environment/Downstream")
	var west: Marker2D = locations.current.get_node("Environment/Upstream")
	var pass_by := boat.create_tween().set_loops()
	pass_by.tween_property(boat,"position",east.position,46.0)
	pass_by.tween_property(boat,"position",west.position,0)

func _ambience(key: String) -> void:
	if arriving:
		bed_key = key
	else:
		super(key)

func _bed_volume(db: float) -> void:
	if not arriving:super(db)

func _start_bed() -> void:
	arriving = false
	var initial := bed_key
	bed_key = ""
	_ambience(initial)
	if mode=="dialogue":_bed_volume(-29.0)

func _process(dt: float) -> void:
	super(dt)
	if art.room==DISTRICT and mode=="street":
		if art.feet.x>quay_x+24:_ambience("waterfront")
		if art.feet.x<quay_x-24:_ambience("market")

func frame() -> void:
	super()
	if art.room=="cq_liangjiang_walk":
		# The tower top must clear the lesson HUD when viewing the bridge from the upper path.
		var focus := lerpf(275.0,220.0,smoothstep(280.0,385.0,art.feet.y))
		$Street.position.y = -roundf(clampf(art.feet.y-focus,0,locations.authored_world_size().y-360))
	if art.room!=DISTRICT:return
	for prop in layered:
		prop.z_index = 3 if art.feet.y<prop.get_meta("depth_y") else 0
	# On the upper terrace frame the shop names and arch below the header.
	# Blend back to the regular follow height as the traveller descends.
	var aim := lerpf(269.0,218.0,smoothstep(270.0,440.0,art.feet.y))
	$Street.position.y = -roundf(clampf(art.feet.y-aim,0,locations.authored_world_size().y-360))

func _line(key: String) -> Dictionary:
	var id: String = talkers[key].get_node("InteractionBubble").dialogue_id
	return lines[id]

func _asking() -> bool:
	return book.file.get_value(SAVE_SECTION,"accepted",false)

func _carrying() -> bool:
	return book.encounter_completed(_line("sketch").dialogue_id)

func _returned() -> bool:
	return book.encounter_completed(_line("sample").dialogue_id)

func verbs() -> Dictionary:
	var actions := super()
	if quay_only:actions.erase("to_promenade")
	return actions

func goal_key() -> String:
	if art.room!=DISTRICT:return super()
	if _returned():return ""
	return "sketch" if _asking() and not _carrying() else "sample"

func _hud() -> void:
	super()
	if art.room!=DISTRICT:return
	if _returned():
		$HUD/Header/Goal.text = visit.goals.done
	elif _carrying():
		$HUD/Header/Goal.text = visit.goals.back
	elif _asking():
		$HUD/Header/Goal.text = visit.goals.out

func use(key: String) -> void:
	if art.room!=DISTRICT or not talkers.has(key):
		super(key)
		return
	var line := _line(key)
	match key:
		"sample":
			if _returned():
				_note(line.speaker,line.after,_hud)
			elif _carrying():
				_note(line.speaker,line.thanks,_deliver)
			elif _asking():
				_note(line.speaker,line.reminder,_hud)
			else:
				_clear()
				_frame(line.speaker,line.beats[0][2])
				chat_primary = _button(line.accept,Rect2(330,276,171,38),_accept,true)
				_button(line.later,Rect2(127,276,164,38),_hud)
		"sketch":
			if _carrying() and not _returned():
				_note(line.speaker,line.given,_hud)
			elif _asking() and not _carrying():
				_note(line.speaker,line.offer,_pick_label)
			elif _recall_available(line.recall):
				_clear()
				_frame(line.speaker,line.recall.invite)
				chat_primary = _button("Try in Mandarin",Rect2(337,276,164,38),_recall.bind(line.recall),true)
				_button("Keep walking",Rect2(127,276,164,38),_hud)
			else:
				_note(line.speaker,line.beats[0][2],_hud)
		_:
			_note(line.speaker,line.beats[0][2],_hud)

func _recall_available(data:Dictionary) -> bool:
	return campaign and _returned() and book.file.has_section_key("road_grammar_first_v1",data.skill) and data.tiles.all(func(word):return book.records.has(word) and book.words.has(word))

func _recall(data:Dictionary) -> void:
	_clear()
	mode = "resident"
	$Overlay/Leave.hide()
	var panel := Recall.new()
	panel.name = "QuayRecall"
	panel.book = book
	panel.exercise = data
	panel.finished = func():
		$Overlay/Leave.show()
		_hud()
	add_child(panel)

func _accept() -> void:
	book.file.set_value(SAVE_SECTION,"accepted",true)
	book.save()
	_hud()

func _pick_label() -> void:
	var line := _line("sketch")
	for word in line.choices:
		if not book.records.has(word):
			_show_label(line.label)
			return
	# Ungraded and optional: no progress or mastery is inferred.
	_clear()
	_frame(line.speaker,line.question)
	for i in line.choices.size():
		var word: String = line.choices[i]
		var follow: String = line.matched if word==line.word else line.correction
		# Tall word controls keep their blue fill on focus: both need light ink.
		var button := cards._word_button(word,Rect2(168+166*i,246,138,66),_show_label.bind(follow),false,"",book.words[word][0])
		if i==0:
			chat_primary = button
			button.grab_focus()

func _show_label(sentence: String) -> void:
	var line := _line("sketch")
	_note(line.speaker,sentence,func():
		_clear()
		var entry:Array=book.words[line.word]
		# Optional sketch label, not a scored introduction. The presentation
		# itself does not mutate either the preview book or story save.
		chat_primary=cards.present_vocab(line.word,entry[0],entry[1],"Continue",_carry)
	)

func _carry() -> void:
	book.complete_encounter(_line("sketch").dialogue_id)
	_hud()

func _deliver() -> void:
	book.complete_encounter(_line("sample").dialogue_id)
	locations.current.get_node("Environment/FinishedSample").show()
	_hud()
