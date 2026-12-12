extends Node
## Owns an NPC's short proximity lines and the type of content they represent.

signal dialogue_requested(npc: Node, dialogue: Dictionary)

enum DialogueKind { FUN_FACT, STORY, OPTIONAL_LEARNING }

@export var interaction_radius: float = 84.0
@export var npc_title: String = "Local"
@export_multiline var bubble_text: String = "你好！"
@export var kind: DialogueKind = DialogueKind.FUN_FACT
@export var curriculum_scene_id: String = ""
@export var can_interact: bool = true

var _player: Node2D
var _bubble: Node2D
var _was_nearby := false


func configure(player: Node2D, bubble: Node2D) -> void:
	_player = player
	_bubble = bubble
	_refresh_bubble(false)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_bubble):
		return
	var owner_2d := get_parent() as Node2D
	if owner_2d == null:
		return
	var nearby := owner_2d.global_position.distance_to(_player.global_position) <= interaction_radius
	_refresh_bubble(nearby)
	if nearby and not _was_nearby:
		_was_nearby = true
	elif not nearby:
		_was_nearby = false


func request_interaction() -> void:
	if not can_interact:
		return
	dialogue_requested.emit(get_parent(), {
		"title": npc_title,
		"text": bubble_text,
		"kind": kind,
		"curriculum_scene_id": curriculum_scene_id
	})


func is_player_nearby() -> bool:
	var owner_2d := get_parent() as Node2D
	return is_instance_valid(_player) and owner_2d != null and owner_2d.global_position.distance_to(_player.global_position) <= interaction_radius


func _refresh_bubble(visible_now: bool) -> void:
	if _bubble == null:
		return
	# Optional-learning NPCs launch a focused vocabulary card; keep the NPC clear
	# of a second speech bubble while that teaching interaction is available.
	_bubble.visible = visible_now and kind != DialogueKind.OPTIONAL_LEARNING
	if not visible_now:
		return
	var label := _bubble.get_node_or_null("Panel/Margin/Label") as Label
	var panel := _bubble.get_node_or_null("Panel") as PanelContainer
	if label != null:
		label.text = bubble_text
	if panel != null:
		var fill := Color("#fffdf5")
		var outline := Color("#d8d5ca")
		match kind:
			DialogueKind.STORY:
				fill = Color("#fff0d8")
				outline = Color("#e59a45")
			DialogueKind.OPTIONAL_LEARNING:
				fill = Color("#eaf4ff")
				outline = Color("#65a8e8")
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = outline
		style.set_border_width_all(2)
		style.set_corner_radius_all(5)
		panel.add_theme_stylebox_override("panel", style)
