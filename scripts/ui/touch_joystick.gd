extends Control
## One finger owns the stick until release; other touches remain available.
var direction := Vector2.ZERO
var finger := -1
const RADIUS := 27.0
@onready var knob: Panel = $Knob

func _ready() -> void:
	visibility_changed.connect(reset)
	get_window().focus_exited.connect(reset)

func reset() -> void:
	finger = -1
	direction = Vector2.ZERO
	if is_instance_valid(knob):
		knob.position = (size-knob.size)*0.5

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and finger == -1:
		finger = event.index
		_update_stick(event.position)
		accept_event()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or finger == -1:
		return
	if event is InputEventScreenDrag and event.index == finger:
		_update_stick(get_global_transform_with_canvas().affine_inverse()*event.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.index == finger and not event.pressed:
		reset()
		get_viewport().set_input_as_handled()

func _update_stick(point: Vector2) -> void:
	var offset := (point-size*0.5).limit_length(RADIUS)
	knob.position = (size-knob.size)*0.5+offset
	direction = offset/RADIUS if offset.length()>RADIUS*0.15 else Vector2.ZERO
