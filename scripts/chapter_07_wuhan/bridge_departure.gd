extends CanvasLayer
## A short, skippable top-down departure over the Wuhan Yangtze River Bridge.
## It only stages the transition; ChapterRoute keeps ownership of campaign state.
signal finished

const DURATION := 7.2
const FROM := Vector2(136.0, 116.0) # Southeast landing, Snake Hill / Wuchang.
const TO := Vector2(-94.0, -130.0) # Northwest landing, Tortoise Hill / Hanyang.

var elapsed := 0.0
var closing := false

@onready var plane: Node2D = $Plane
@onready var moped: Sprite2D = $Plane/Moped
@onready var route_glow: Line2D = $Plane/WestwardLine
@onready var intro_shade: ColorRect = $HUD/IntroShade
@onready var warmth: ColorRect = $HUD/Warmth
@onready var fade: ColorRect = $HUD/Fade
@onready var heading: Control = $HUD/Heading
@onready var banks: Label = $HUD/Heading/Banks
@onready var caption: Label = $HUD/Caption
@onready var end_card: Control = $HUD/EndCard
@onready var skip: Button = $HUD/Skip

func _ready() -> void:
	skip.pressed.connect(skip_shot)
	skip.grab_focus()
	_pose()

func _process(delta: float) -> void:
	if closing:
		return
	elapsed = minf(elapsed + delta, DURATION)
	_pose()
	if elapsed >= DURATION:
		finish_shot(false)

func _pose() -> void:
	var intro := smoothstep(0.0, 0.9, elapsed)
	var travel := clampf((elapsed - 1.0) / 4.4, 0.0, 1.0)
	var ride := smoothstep(0.0, 1.0, travel)
	var drift := Vector2(lerpf(-2.0, 12.0, ride), lerpf(7.0, -7.0, ride)).round()
	plane.position = Vector2(320.0, 180.0) + drift
	var zoom := lerpf(1.075, 1.0, smoothstep(0.0, 1.0, minf(elapsed / 3.0, 1.0)))
	zoom = lerpf(zoom, 1.025, smoothstep(0.55, 1.0, ride))
	# Keep the painting over the entire viewport, even at the pan extremes.
	var overscan := 1.0 + maxf((absf(drift.x) + 1.0) / 320.0, (absf(drift.y) + 1.0) / 180.0)
	plane.scale = Vector2.ONE * maxf(zoom, overscan)
	moped.position = FROM.lerp(TO, ride).round() + Vector2(0.0, sin(elapsed * 14.0) * 0.65)
	moped.rotation = -PI / 4.0
	moped.modulate.a = smoothstep(0.24, 0.7, elapsed)
	intro_shade.modulate.a = 1.0 - intro
	heading.modulate.a = smoothstep(0.32, 0.92, elapsed)
	caption.modulate.a = heading.modulate.a
	warmth.modulate.a = 0.12 * smoothstep(4.6, 6.2, elapsed)
	var depart := smoothstep(0.74, 0.96, ride)
	end_card.modulate.a = depart
	end_card.scale = Vector2.ONE * lerpf(0.96, 1.0, depart)
	if elapsed < 2.3:
		caption.text = "SNAKE HILL · WUCHANG"
	elif elapsed < 4.9:
		caption.text = "ACROSS THE YANGTZE"
	else:
		caption.text = "TORTOISE HILL · HANYANG"
	var route_alpha := smoothstep(0.84, 0.99, ride)
	route_glow.modulate.a = route_alpha

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or \
		(key and key.pressed and not key.echo and (key.keycode == KEY_E or key.physical_keycode == KEY_E)):
		get_viewport().set_input_as_handled()
		skip_shot()
	elif key or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func skip_shot() -> void:
	finish_shot(true)

func finish_shot(skipped: bool) -> void:
	if closing:
		return
	closing = true
	skip.disabled = true
	skip.release_focus()
	if not skipped:
		var amber := create_tween()
		amber.tween_property(warmth, "modulate:a", 0.38, 0.22)
		await amber.finished
	await create_tween().tween_property(fade, "modulate:a", 1.0, 0.2 if skipped else 0.38).finished
	finished.emit()
