@tool
extends Node2D
## Fixed gameplay anchor. Only the Artwork child follows the speaker's head.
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

var _learning_count := ""

func set_learning_count(value: String) -> void:
	if _learning_count != value:
		_learning_count = value
		_refresh()

func _ready() -> void:
	_refresh()
	if not Engine.is_editor_hint():
		hide()

func _refresh() -> void:
	var fill := get_node_or_null("Artwork/Ink/Fill") as Polygon2D
	if fill != null:
		fill.color = COLORS.get(kind,Color.WHITE)
		var label := get_node_or_null("Artwork/LearningCount") as Label
		var numbered := not _learning_count.is_empty() and vocabulary_word.is_empty()
		var wide := numbered and _learning_count.length() >= 2 and not _learning_count.is_valid_int()
		var wide_fill := get_node_or_null("Artwork/Ink/WideFill") as Polygon2D
		if wide_fill:
			wide_fill.color = fill.color
			wide_fill.visible = wide
			get_node("Artwork/Ink/WideOutline").visible = wide
		if label:
			label.text = _learning_count
			label.visible = numbered
		for part in ["Dot1","Dot2","Dot3"]:
			get_node("Artwork/Ink/"+part).visible = vocabulary_word.is_empty() and not numbered
		for part in ["Fill","Outline"]:
			get_node("Artwork/Ink/"+part).visible = vocabulary_word.is_empty() and not wide
		queue_redraw()

func set_prompt(enabled: bool, active := true, color_kind := "") -> void:
	visible = enabled
	if not color_kind.is_empty() and color_kind != kind:
		kind = color_kind
	modulate = Color.WHITE if active else Color(0.91,0.91,0.91,1)

func applies_to(room: String) -> bool:
	return room_keys.is_empty() or room in room_keys
