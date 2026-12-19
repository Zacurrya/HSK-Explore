@tool
extends Node2D
## Places only the speech artwork; neither the actor nor its interaction point moves.
## A differently posed speaker can author a direct Marker2D named SpeechOrigin.

const ABOVE_RIGHT := Vector2(7, -16)
const LEGACY_ORIGIN := Vector2(11, 15)
const NARROW_HALF_WIDTH := 12.0
const WIDE_HALF_WIDTH := 21.0

@export var head_fraction := Vector2(0.82, 0.22)
@export var above_right := ABOVE_RIGHT
## Fall back to the authored bubble height if this older actor has no inspectable sprite.
@export var legacy_origin := LEGACY_ORIGIN

var _actor: Node2D
var _marker: Marker2D
var _sprite: Sprite2D
var _portrait: TextureRect
var _speaker := false

@onready var _root_anchor := get_parent() as Node2D
@onready var _ink := $Ink as Node2D
@onready var _wide := $Ink/WideFill as Polygon2D

func _ready() -> void:
	_actor = _root_anchor.get_parent() as Node2D
	if _actor:
		_bind_speaker()
		sync()
	set_process(_speaker and is_visible_in_tree())

func _bind_speaker() -> void:
	_marker = _actor.get_node_or_null("SpeechOrigin") as Marker2D
	var family := _actor.get_parent()
	_speaker = _marker != null or (family != null and family.name == &"NPCs") or _actor.has_meta("dialogue_id")
	for node in _actor.get_children():
		if not String(node.name).ends_with("Sprite"):
			continue
		if node is Sprite2D:
			_sprite = node
		elif node is TextureRect:
			_portrait = node
		if _sprite or _portrait:
			# Older counter staff use a TextureRect directly under Environment.
			_speaker = _speaker or (family != null and family.name == &"Environment")
			break

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		set_process(_speaker and is_visible_in_tree())
		if is_processing():
			sync()

func _process(_delta: float) -> void:
	sync()

## Convert a point within the actual drawn frame into interaction-root coordinates.
## Handles cropped regions, scaled frames, seated poses and non-centred sprites.
func _frame_point(fraction: Vector2, fallback: Vector2) -> Vector2:
	if is_instance_valid(_sprite) and _sprite.texture:
		var rect := _sprite.get_rect()
		return _root_anchor.to_local(_sprite.to_global(rect.position + rect.size * fraction))
	if is_instance_valid(_portrait) and _portrait.texture:
		return _root_anchor.to_local(_portrait.get_global_transform() * (_portrait.size * fraction))
	return fallback

func sync() -> void:
	if not _speaker:
		return # Props and the HUD legend keep their own placement.
	var origin := _root_anchor.to_local(_marker.global_position) if is_instance_valid(_marker) else _frame_point(head_fraction, legacy_origin)
	var centre_x := _frame_point(Vector2(0.5, 0.5), _root_anchor.to_local(_actor.global_position)).x
	var point := origin + above_right
	var flip := false
	if not Engine.is_editor_hint():
		var to_screen := _root_anchor.get_global_transform_with_canvas()
		var screen := get_viewport_rect()
		var half := WIDE_HALF_WIDTH if _wide.visible else NARROW_HALF_WIDTH
		# Fold an on-screen person's bubble inward, never pin an offscreen cue to the HUD.
		flip = screen.has_point(to_screen * Vector2(centre_x, origin.y)) and (to_screen * (point + Vector2(half, 0))).x >= screen.end.x
	if flip:
		point.x = 2.0 * centre_x - point.x
	if position != point.round():
		position = point.round()
	# Use the full transform: Godot may decompose a negative X scale into a rotation.
	# The label is a sibling of the ink so it stays readable on both sides.
	var facing := Transform2D.FLIP_X if flip else Transform2D.IDENTITY
	if _ink.transform != facing:
		_ink.transform = facing
