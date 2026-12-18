extends CanvasLayer
## A short, skippable painted departure over the Wuhan Yangtze River Bridge.
## It only stages the transition; ChapterRoute keeps ownership of campaign state.
signal finished

const DURATION := 7.2
const Rider := preload("res://scripts/characters/player_moped.gd")

var elapsed := 0.0
var closing := false
var custom_rider := false

@onready var plane: Node2D = $Plane
@onready var moped: Sprite2D = $Plane/Moped
@onready var deck_path: Path2D = $Plane/DeckPath
@onready var intro_shade: ColorRect = $HUD/IntroShade
@onready var fade: ColorRect = $HUD/Fade
@onready var heading: Control = $HUD/Heading
@onready var caption: Label = $HUD/Caption
@onready var end_card: Control = $HUD/EndCard
@onready var skip: Button = $HUD/Skip

func _ready() -> void:
	# The same atlas as the open-world moped keeps the player's custom outfit.
	var host := get_parent()
	if host.get("art") != null and is_instance_valid(host.art.traveller):
		moped.texture = ImageTexture.create_from_image(Rider.compose(host.art.traveller))
		moped.centered = false
		moped.offset = -Rider.CONTACT
		moped.hframes = 4
		moped.vframes = 6
		custom_rider = true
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
	var intro := smoothstep(0.0, 0.75, elapsed)
	var ride := clampf((elapsed - 0.65) / 4.95, 0.0, 1.0)
	# The widening near deck and the view compress distance cinematically.
	# Project the rider down the painted lane, easing as distance increases.
	var distance := 1.0 - pow(1.0 - ride, 1.35)
	plane.position = Vector2(320, 180) + Vector2(lerpf(-8.0, 8.0, ride), lerpf(3.0, -3.0, ride)).round()
	moped.position = deck_path.curve.sample_baked(deck_path.curve.get_baked_length() * distance).round()
	var size := roundf(lerpf(32.0, 10.0, distance)) / 72.0
	moped.scale = Vector2.ONE * size
	moped.modulate.a = smoothstep(0.42, 0.92, elapsed) * (1.0 - smoothstep(0.94, 1.0, ride))
	if custom_rider:
		moped.frame_coords = Vector2i(1, int(elapsed * Rider.FPS) % 4)
	intro_shade.modulate.a = 1.0 - intro
	heading.modulate.a = smoothstep(0.26, 0.82, elapsed) * (1.0 - smoothstep(1.95, 2.68, elapsed))
	caption.modulate.a = intro * (1.0 - smoothstep(5.55, 6.1, elapsed))
	end_card.modulate.a = smoothstep(5.58, 6.24, elapsed)
	if elapsed < 1.9:
		caption.text = "SNAKE HILL · WUCHANG"
	elif elapsed < 4.4:
		caption.text = ""
	else:
		caption.text = "TORTOISE HILL · HANYANG"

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
		await get_tree().create_timer(0.16).timeout
	await create_tween().tween_property(fade, "modulate:a", 1.0, 0.2 if skipped else 0.38).finished
	finished.emit()
