extends "res://scripts/ui/learning_card_host.gd"
## A choice after Mei's farewell, not another lesson or a second progress flag.
var copy: Dictionary
var decision: Callable

func _ready() -> void:
	_mount()
	cards._frame(copy.speaker,copy.offer)
	cards._button(copy.later,Rect2(120,287,156,31),_choose.bind(false))
	cards._button(copy.accept,Rect2(360,287,156,31),_choose.bind(true),true)

func _choose(accepted: bool) -> void:
	if is_queued_for_deletion():return
	queue_free()
	decision.call(accepted)

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_choose(false)
	else:
		super(event)
