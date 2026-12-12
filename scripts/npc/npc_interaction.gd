extends Node
## Routes input to the nearest eligible NPC. Dialogue display remains NPC-owned.

signal interaction_hint_changed(text: String)
signal active_npc_changed(npc: Node)
signal dialogue_opened(dialogue: Dictionary)

@export var player_path: NodePath
@export var interaction_key: Key = KEY_E

var _player: Node2D
var _nearby_npcs: Array[Node] = []
var _active_npc: Node


func _ready() -> void:
	_player = get_node_or_null(player_path) as Node2D


func register_npc(npc_dialogue: Node) -> void:
	if not _nearby_npcs.has(npc_dialogue):
		_nearby_npcs.append(npc_dialogue)
	if not npc_dialogue.dialogue_requested.is_connected(_on_dialogue_requested):
		npc_dialogue.dialogue_requested.connect(_on_dialogue_requested)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		return
	_active_npc = null
	var closest_distance := INF
	for candidate in _nearby_npcs:
		if not is_instance_valid(candidate) or not candidate.is_player_nearby():
			continue
		var npc_node := candidate.get_parent() as Node2D
		if npc_node == null:
			continue
		var distance: float = npc_node.global_position.distance_to(_player.global_position)
		if distance < closest_distance:
			closest_distance = distance
			_active_npc = candidate
	interaction_hint_changed.emit("E  /  TALK" if _active_npc != null else "")
	active_npc_changed.emit(_active_npc)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == interaction_key:
		interact()
		get_viewport().set_input_as_handled()


func interact() -> void:
	if is_instance_valid(_active_npc):
		_active_npc.request_interaction()


func _on_dialogue_requested(_npc: Node, dialogue: Dictionary) -> void:
	dialogue_opened.emit(dialogue)
