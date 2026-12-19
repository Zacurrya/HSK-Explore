extends "res://scripts/ui/scene_sentence_turn.gd"
## One optionally rehearsed sentence, without recording a second lesson. The shared builder owns layout and input.
var exit_label := "Back to the walk"

func _ready() -> void:
	_mount()
	show_sentence(_check)

func _clear() -> void:
	super._clear()
	_offer_skip.call_deferred()

func _offer_skip() -> void:
	if is_queued_for_deletion() or not ui.has_node("Slot0") or ui.has_node("SkipRecall"):return
	var back := cards._back(Vector2(104,302),finish_turns)
	back.name = "SkipRecall"
	back.accessibility_name = "Skip practice"
	back.tooltip_text = back.accessibility_name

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
