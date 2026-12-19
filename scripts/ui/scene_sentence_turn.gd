extends "res://scripts/ui/learning_card_host.gd"
## Adapter for playing a practised sentence outside Journey. The standard
## builder owns all keyboard, touch, typing and tile layout.
var exercises := preload("res://scripts/ui/learning_exercises.gd").new(self)
var exercise: Dictionary
var exercise_choices: Array
var exercise_selection: Array
var checkpoint := {"building":false}
var current := {"source":"local_conversation"}
var learning_prompt_id := 0
var tile_widths := {}
var tile_focus: Button
var finished: Callable

func show_sentence(checked: Callable) -> void:
	var accepted: Array = [exercise.tiles]
	accepted.append_array(exercise.get("alternatives",[]))
	exercise_choices = exercise.tiles.duplicate()
	exercises.allowed_counts.clear()
	for alt:Array in accepted:
		if alt.size() not in exercises.allowed_counts:exercises.allowed_counts.append(alt.size())
		for w:String in alt:
			while exercise_choices.count(w)<alt.count(w):exercise_choices.append(w)
	exercise_choices.shuffle()
	if exercise_choices==exercise.tiles:exercise_choices.reverse()
	exercise_selection.resize(exercises.allowed_counts.max())
	exercise_selection.fill("")
	learning_prompt_id+=1 # UI identity only, not a new grade on the word book.
	exercises.submit_selection = checked
	exercises._sentence_order()

func _clear() -> void:
	tile_focus = null
	super._clear()

func finish_turns() -> void:
	if is_queued_for_deletion():return
	queue_free()
	finished.call()
