extends Control
## The same completion signal serves normal playback and a deliberate skip.
signal finished
var closed := false

func _ready() -> void:
	$Skip.pressed.connect(skip_shot)
	$Skip.grab_focus()
	$AnimationPlayer.animation_finished.connect(func(_film): skip_shot())
	$AnimationPlayer.play("journey")

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		get_viewport().set_input_as_handled()
		skip_shot()

func skip_shot() -> void:
	if closed:return
	closed = true
	$AnimationPlayer.pause()
	$Skip.disabled = true
	$Skip.release_focus()
	finished.emit()
