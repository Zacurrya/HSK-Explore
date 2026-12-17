extends Sprite2D
## Voluntary, room-local sound toy. Changes neither the lesson deck nor the save.
## The painted vases, feet positions, strike highlights and audio are all authored children.
signal note_struck(slot:int)
const LABELS := ["Ring left vase", "Ring tall vase", "Ring right vase", "Replay your tune"]
const LAST_NOTES := 4
var phrase: Array[int] = []
var playback: Tween
var glints: Dictionary = {}

func near(feet: Vector2) -> int:
	# Feet and station positions are in room coordinates (the camera translates the room).
	var p := feet - position
	var closest := -1
	var best := INF
	for station in $Reach.get_children():
		var slot := station.get_index()
		if slot == 3 and phrase.is_empty(): continue
		var offset: Vector2 = p - station.position
		var distance := offset.length_squared()
		if absf(offset.x) <= 16 and absf(offset.y) <= 18 and distance < best:
			closest = slot
			best = distance
	return closest

func action_text(slot:int) -> String:
	return LABELS[slot] if slot >= 0 and slot < LABELS.size() else ""

func use(slot:int) -> void:
	if slot < 0 or slot >= LABELS.size():return
	if playback and playback.is_valid():playback.kill()
	if slot == 3:
		if phrase.is_empty():return
		playback=create_tween()
		for note in phrase:
			playback.tween_callback(_strike.bind(note))
			playback.tween_interval(.48)
		return
	phrase.append(slot)
	if phrase.size() > LAST_NOTES:phrase.pop_front()
	_strike(slot)

func _strike(slot:int) -> void:
	var light := $Rims.get_child(slot) as Line2D
	var sound := $Tones.get_child(slot) as AudioStreamPlayer
	sound.play()
	# Always point to the newest strike even if the player is muted and plays fast.
	for previous in glints.keys():
		if glints[previous].is_valid():glints[previous].kill()
		$Rims.get_child(previous).modulate.a = 0.0
	glints.clear()
	light.modulate.a = 1.0
	light.scale=Vector2.ONE
	var fade:=create_tween().set_parallel(true)
	glints[slot]=fade
	fade.tween_property(light,"modulate:a",0.0,.42).set_delay(.10)
	fade.tween_property(light,"scale",Vector2(1.35,1.6),.48)
	note_struck.emit(slot)
