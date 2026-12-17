@tool
extends Node2D
const Cues := preload("res://scripts/journey/interaction_cues.gd")
## Saved visual and interaction anchor; drag this scene onto an NPC or prop.
@export_enum("white","blue","orange") var kind: String = "white":
	set(value):
		kind = value
		_refresh()
@export var dialogue_id: String = ""
@export var story_room: String = ""
@export var story_stage: String = ""
@export var vocabulary_word: String = "":
	set(value):
		vocabulary_word = value
		_refresh()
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
		for part in ["Fill","Outline","Dot1","Dot2","Dot3"]:
			get_node(part).visible = vocabulary_word.is_empty()
		queue_redraw()

func _draw() -> void:
	if not vocabulary_word.is_empty():
		Cues.paint(self,Vector2.ZERO,Cues.GLINT)

func set_prompt(enabled: bool, active := true, color_kind := "") -> void:
	visible = enabled
	if not color_kind.is_empty():
		kind = color_kind
	modulate = Color.WHITE if active else Color(0.91,0.91,0.91,1)

func applies_to(room: String) -> bool:
	return room_keys.is_empty() or room in room_keys
