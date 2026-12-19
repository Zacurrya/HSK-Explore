extends "res://scripts/ui/scene_sentence_turn.gd"
## One optionally rehearsed sentence, without recording a second lesson. The shared builder owns layout and input.
var exit_label := "Back to the walk"

func _ready() -> void:
	_mount()
	exercises.leave_builder = finish_turns
	show_sentence(_check)

func _check(selection:Array) -> void:
	var tiles: Array = exercise.tiles
	var line := "".join(tiles)
	var reading := _reading_for(tiles)
	if selection == tiles:
		review.confirm_sentence(line,reading,finish_turns)
		_leave_receipt()
	else:
		exercises.present_correction(line,reading,exit_label,finish_turns)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		finish_turns()
	else:
		super(event)
