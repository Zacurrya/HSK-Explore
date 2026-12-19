extends "res://scripts/ui/learning_card_host.gd"
## One optionally rehearsed sentence, without recording a second lesson. The shared builder owns layout and input.
var exercises := preload("res://scripts/ui/learning_exercises.gd").new(self)
var exercise: Dictionary
var exercise_choices: Array
var exercise_selection: Array
var checkpoint := {"building":false}
var current := {"source":"optional_field_recall"}
var exit_label := "Back to the walk"
var learning_prompt_id := 0 # Local UI identity only; never call book.begin_prompt.
var tile_widths := {}
var tile_focus: Button
var finished: Callable

func _ready() -> void:
	_mount()
	exercise_choices = exercise.tiles.duplicate()
	exercise_choices.shuffle()
	if exercise_choices==exercise.tiles and exercise_choices.size()>1:
		exercise_choices.push_back(exercise_choices.pop_front())
	exercise_selection.resize(exercise_choices.size())
	exercise_selection.fill("")
	exercises.submit_selection = _check
	exercises._sentence_order()

func _clear() -> void:
	tile_focus = null
	super._clear()
	_offer_skip.call_deferred()

func _offer_skip() -> void:
	if is_queued_for_deletion() or not ui.has_node("Slot0") or ui.has_node("SkipRecall"):return
	var back := cards._back(Vector2(104,302),_finish)
	back.name = "SkipRecall"
	back.accessibility_name = "Skip practice"
	back.tooltip_text = back.accessibility_name

func _check(selection:Array) -> void:
	var tiles: Array = exercise.tiles
	var line := "".join(tiles)
	var reading := _reading_for(tiles)
	if selection == tiles:
		review.confirm_sentence(line,reading,_finish)
		_leave_receipt()
	else:
		exercises.present_correction(line,reading,exit_label,_finish)

func _finish() -> void:
	if is_queued_for_deletion():return
	queue_free()
	finished.call()

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()
	else:
		super(event)
