extends CanvasLayer
## A short westward look through the rail, not a new scene or lesson stop.
signal finished
@export_range(2.0,12.0) var duration := 6.8
@onready var view: Node = $View/Glass
@onready var city: TextureRect = view.get_node("Puxi")
@onready var west: Node2D = view.get_node("Left")
@onready var east: Node2D = view.get_node("Right")
@onready var rail: Node2D = view.get_node("Rail")
@onready var sheen: Node2D = view.get_node("Reflection")
@onready var shade: ColorRect = $Shade
@onready var skip: Button = $Skip
var clock := 0.0
var closing := false
var initial: Dictionary

func _ready() -> void:
	for piece in [city,west,east,rail,sheen]:
		initial[piece] = piece.position
	skip.pressed.connect(skip_shot)
	skip.grab_focus()
	_process(0)

func _process(delta: float) -> void:
	if closing:
		return
	clock += delta
	var t := clampf(clock/duration,0.0,1.0)
	# Lean into the glass: the rail drops away long before the distant Bund
	# moves. Quantise in the native subviewport so fine lines don't shimmer.
	var lean := smoothstep(0.03,0.88,t)
	city.position = Vector2(initial[city]).lerp(view.get_node("ViewEnd").position,lean).round()
	for piece in [west,east,rail,sheen]:
		piece.position = Vector2(initial[piece]).lerp(view.get_node(String(piece.name)+"End").position,lean).round()
	city.material.set_shader_parameter("time_s",clock)
	shade.modulate.a = 1.0-smoothstep(0.0,0.38,clock)
	if t>=1.0:
		skip_shot()

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") or (
			key and key.pressed and not key.echo and (key.keycode==KEY_E or key.physical_keycode==KEY_E)):
		get_viewport().set_input_as_handled()
		skip_shot()
	elif key or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func skip_shot() -> void:
	if closing:
		return
	closing = true
	skip.disabled = true
	skip.release_focus()
	var fade := create_tween()
	fade.tween_property(shade,"modulate:a",1.0,0.20)
	await fade.finished
	finished.emit()
