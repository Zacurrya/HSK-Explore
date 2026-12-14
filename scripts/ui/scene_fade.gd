extends CanvasLayer
## Runs the change under a fully opaque frame, then releases input.
var veil: ColorRect
var busy := false

func _ready() -> void:
	layer = 80
	veil = get_node_or_null("Veil") as ColorRect
	if veil == null:
		veil = ColorRect.new()
		veil.name = "Veil"
		add_child(veil)
		veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		veil.color = Color.BLACK
	veil.hide()

func _input(_event: InputEvent) -> void:
	if busy:
		get_viewport().set_input_as_handled()

func cross(change: Callable, seconds := 0.18) -> void:
	if busy:
		return
	busy = true
	veil.modulate.a = 0
	veil.show()
	var tween := create_tween()
	tween.tween_property(veil,"modulate:a",1.0,seconds)
	tween.tween_callback(change)
	tween.tween_property(veil,"modulate:a",0.0,seconds)
	await tween.finished
	veil.hide()
	busy = false
