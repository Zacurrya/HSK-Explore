extends Node2D
## Small floating balloon; its parent NPC controls visibility through npc_dialogue.gd.

@export var bubble_size := Vector2(178, 42)


func _ready() -> void:
	if has_node("Panel"):
		return
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.position = Vector2(-bubble_size.x * 0.5, -bubble_size.y)
	panel.custom_minimum_size = bubble_size
	add_child(panel)
	var margin := MarginContainer.new()
	margin.name = "Margin"
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	panel.add_child(margin)
	var label := Label.new()
	label.name = "Label"
	label.text = ""
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color("#282b35"))
	margin.add_child(label)
