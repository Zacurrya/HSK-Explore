extends Control
## The same buttons accept touch, keyboard and controller.
func _unhandled_input(event: InputEvent) -> void:
	var button: Button
	if event.is_action_pressed("ui_cancel"):
		button = $Back if $Back.visible else $Alternate
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		button = get_viewport().gui_get_focus_owner() as Button
	if button and is_ancestor_of(button) and button.is_visible_in_tree() and not button.disabled:
		get_viewport().set_input_as_handled()
		button.pressed.emit()
