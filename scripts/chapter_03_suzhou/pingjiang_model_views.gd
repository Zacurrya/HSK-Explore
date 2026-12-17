extends Node
## Leave the editor's live previews enabled. In game these models are still:
## draw them once per visit, then reuse their pixels in every matching prop.
func _ready() -> void:
	_refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		_refresh()

func _refresh() -> void:
	for child in get_children():
		if child is SubViewport:
			child.render_target_update_mode = SubViewport.UPDATE_ONCE
