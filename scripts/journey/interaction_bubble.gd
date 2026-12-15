@tool
extends Node2D
## Saved visual and interaction anchor; drag this scene onto an NPC or prop.
@export_enum("white","blue","orange") var kind: String = "white":
	set(value):
		kind = value
		_refresh()
@export var dialogue_id: String = ""
@export var story_room: String = ""
@export var story_stage: String = ""
@export var vocabulary_word: String = ""
@export var interaction_offset := Vector2.ZERO
@export var room_keys: PackedStringArray = PackedStringArray()
@export var interaction_radius := 42.0
const COLORS := {"white":Color("#fff8e3"),"blue":Color("#83cfff"),"orange":Color("#ffb15f")}

func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		hide()

func _refresh() -> void:
	var fill := get_node_or_null("Fill") as Polygon2D
	if fill != null:
		fill.color = COLORS.get(kind,Color.WHITE)

func set_prompt(enabled: bool, active := true, color_kind := "") -> void:
	visible = enabled
	if not color_kind.is_empty():
		kind = color_kind
	modulate = Color.WHITE if active else Color(0.91,0.91,0.91,1)

func applies_to(room: String) -> bool:
	return room_keys.is_empty() or room in room_keys
