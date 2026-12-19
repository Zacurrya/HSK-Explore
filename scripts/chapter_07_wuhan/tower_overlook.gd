extends CanvasLayer
## A standing view from the tower, not a new campaign location.
signal finished

const ROOM := "yellow_crane_floor_05"
const MARKER := "Environment/RiverView"
const ACTION := "Look over the Yangtze"
const HOLD_SECONDS := 7.8

var closing := false

static func in_reach(game) -> bool:
	if not game.chapter.active or game.chapter.stage != ROOM:
		return false
	var scene := game.art.locations.current as Node2D
	if not is_instance_valid(scene):
		return false
	var railing := scene.get_node_or_null(MARKER) as Marker2D
	return railing != null and game.art.feet.distance_to(railing.position) < float(railing.get_meta("interaction_radius", 30.0))

func _ready() -> void:
	$HUD/Return.pressed.connect(close)
	$HUD/Return.grab_focus()
	$Hold.timeout.connect(close)
	create_tween().tween_property($HUD/Shade, "modulate:a", 0.0, 0.68)
	var drift := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property($HUD/Panorama, "position", Vector2(-17, -9), HOLD_SECONDS)
	$Hold.start(HOLD_SECONDS)

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("ui_accept", false) or event.is_action_pressed("ui_cancel", false):
			close()

func close() -> void:
	if closing:
		return
	closing = true
	$Hold.stop()
	$HUD/Return.disabled = true
	await create_tween().tween_property($HUD/Shade, "modulate:a", 1.0, 0.34).finished
	finished.emit()
