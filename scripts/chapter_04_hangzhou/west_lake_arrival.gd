extends CanvasLayer
## The east-bank painting pans on integer pixels in its own 640×360 frame.
## The chapter route owns the seen flag and the real player/camera.
signal finished
@export var duration := 4.8
@onready var path: Node2D = $View/Shot/Start
@onready var end: Marker2D = $View/Shot/End
@onready var plate: Sprite2D = $View/Shot/Painting
@onready var skip: Button = $Skip
@onready var shade: ColorRect = $Shade
var clock := 0.0
var closing := false

func _ready() -> void:
	skip.pressed.connect(skip_shot)
	skip.grab_focus()
	_process(0.0)

func _process(delta: float) -> void:
	if closing: return
	clock += delta
	plate.position = path.position.lerp(end.position,smoothstep(0.04,0.91,clock/duration)).round()
	shade.modulate.a = 1.0-smoothstep(0.0,0.42,clock)
	if clock >= duration: skip_shot()

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (key and key.pressed and not key.echo and (key.keycode==KEY_E or key.physical_keycode==KEY_E)):
		get_viewport().set_input_as_handled()
		skip_shot()
	elif key or event is InputEventJoypadButton: get_viewport().set_input_as_handled()

func skip_shot() -> void:
	if closing: return
	closing = true
	skip.disabled = true
	skip.release_focus()
	await create_tween().tween_property(shade,"modulate:a",1.0,0.17).finished
	finished.emit()
