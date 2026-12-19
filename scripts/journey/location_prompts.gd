extends RefCounted
## Interaction bubbles in the mounted location: indexing them on load, finding the nearest one,
## and deciding each frame which prompt is shown and in what colour.
const Reach := preload("res://scripts/shared/interaction/interaction_reach.gd")
const Dialogue := preload("res://scripts/journey/dialogue_catalog.gd")
const InteractionBubble := preload("res://scripts/journey/interaction_bubble.gd")

var _prompt_host
var _prompt_geometry


func _init(host, geometry) -> void:
	_prompt_host = host
	_prompt_geometry = geometry


## Fills the host's bubble list and dialogue-id index from the freshly mounted scene.
func index_scene(root: Node2D, bubbles: Array[InteractionBubble], by_dialogue_id: Dictionary) -> void:
	for node in root.find_children("*", "Node2D", true, false):
		if node is InteractionBubble and not node.get_meta("manual_prompt", false):
			var bubble := node as InteractionBubble
			bubbles.append(bubble)
			if not bubble.dialogue_id.is_empty():
				by_dialogue_id[bubble.dialogue_id] = bubble


func is_dialogue_registered(id: String) -> bool:
	return _prompt_host.bubble_ids.has(id)


func room_has_object_prompt(room: String) -> bool:
	for bubble in _prompt_host.interaction_bubbles:
		if not String(bubble.vocabulary_word).is_empty() and bubble.applies_to(room):
			return true
	return false


func closest_object_prompt(room: String, feet: Vector2) -> InteractionBubble:
	var nearest: InteractionBubble = null
	var distance := INF
	for bubble in _prompt_host.interaction_bubbles:
		if String(bubble.vocabulary_word).is_empty() or not bubble.applies_to(room):
			continue
		var anchor: Vector2 = _prompt_geometry.world_position_of(bubble) + Vector2(bubble.interaction_offset)
		var gap := Reach.point(feet, anchor, bubble.interaction_radius)
		if gap < distance:
			nearest = bubble
			distance = gap
	return nearest


func closest_fact_prompt(feet: Vector2) -> InteractionBubble:
	var selected: InteractionBubble
	var best := INF
	for bubble in _prompt_host.interaction_bubbles:
		if not bubble.dialogue_id.contains(".fact.") and not Dialogue.is_resident_lesson(bubble.dialogue_id):
			continue
		var distance := Reach.point(feet, _prompt_geometry.world_position_of(bubble) + bubble.interaction_offset, bubble.interaction_radius)
		if distance < best:
			selected = bubble
			best = distance
	return selected


func find_story_prompt(room: String, stage := "") -> InteractionBubble:
	for bubble in _prompt_host.interaction_bubbles:
		if not stage.is_empty() and bubble.story_stage == stage and bubble.applies_to(room):
			return bubble
	for bubble in _prompt_host.interaction_bubbles:
		if bubble.story_stage.is_empty() and bubble.story_room == room and bubble.applies_to(room):
			return bubble
	return null


## Per-frame prompt visibility. Orange is story progression, blue optional, white tips and facts.
func refresh_prompts(art) -> void:
	var encounter_state := _encounter_state(art)
	for bubble in _prompt_host.interaction_bubbles:
		var id: String = bubble.dialogue_id
		if is_instance_valid(_prompt_host.required_actor) and bubble.get_parent() == _prompt_host.required_actor:
			if not bubble.has_meta("resident_prior_kind"):
				bubble.set_meta("resident_prior_kind", bubble.kind)
			bubble.set_prompt(art.show_prompts and art.feet.distance_to(_prompt_geometry.world_position_of(_prompt_host.required_actor)) < 460, true, "orange")
			continue
		# A promoted optional bubble reverts to its authored appearance once this turn ends.
		if bubble.has_meta("resident_prior_kind"):
			bubble.kind = bubble.get_meta("resident_prior_kind")
			bubble.remove_meta("resident_prior_kind")
		# Draft markers remain visible to designers; in play only advertise
		# registered dialogue or real story anchors, never an inert orange prompt.
		if _prompt_host.current.get_meta("greybox", false) and bubble.has_meta("draft_encounter_ids") and not id.contains(".fact.") and not Dialogue.is_resident_lesson(id) and bubble.story_stage.is_empty():
			bubble.set_prompt(false)
			continue
		if not String(bubble.vocabulary_word).is_empty():
			# Keep the editable vocabulary hit anchor; show its verb in the HUD only.
			bubble.set_prompt(false)
		elif not bubble.story_stage.is_empty():
			bubble.set_prompt(art.show_prompts and art.story_npc and art.day.stage == bubble.story_stage and art.boss.is_empty() and absf(art.feet.x - _prompt_geometry.world_position_of(bubble).x) < 470, true, "orange")
		elif not bubble.story_room.is_empty():
			bubble.set_prompt(art.show_prompts and art.story_npc and art.marker > 0 and bubble.story_room == art.room and art.boss.is_empty() and absf(art.feet.x - _prompt_geometry.world_position_of(bubble).x) < 470, true, "orange")
		elif id.contains(".fact.") or Dialogue.is_resident_lesson(id):
			var anchor: Vector2 = _prompt_geometry.world_position_of(bubble) + Vector2(bubble.interaction_offset)
			var distance: float = art.feet.distance_to(anchor)
			var kind: String = bubble.kind if Dialogue.is_resident_lesson(id) else "white"
			bubble.set_prompt(art.show_prompts and bubble.applies_to(art.room) and distance < 150, distance < float(bubble.interaction_radius), "blue" if bubble.get_meta("optional_recall", false) else kind)
		elif id.begins_with("boss."):
			bubble.set_prompt(art.show_prompts and not art.boss.is_empty() and id == "boss." + String(art.boss.get("source", "")), true, "orange")
		elif encounter_state.has(id):
			var entry: Array = encounter_state[id]
			var at: Vector2 = _prompt_geometry.world_position_of(bubble)
			var in_range := absf(at.x - art.feet.x) < 380
			if art.room == "S05":
				in_range = at.distance_to(art.feet) < 160
			bubble.set_prompt(art.show_prompts and in_range, entry[1], entry[0])
		else:
			bubble.set_prompt(false)


## dialogue_id -> [bubble colour, is the active encounter] for encounters the session knows about.
func _encounter_state(art) -> Dictionary:
	var state: Dictionary = {}
	for i in art.encounters.size():
		var item: Dictionary = art.encounters[i]
		var id: String = item.get("dialogue_id", "")
		state[id] = [item.get("type", "white"), i == art.active_encounter]
	if art.room == "day_rail":
		for item in art.hongqiao.visitors:
			state[item.dialogue_id] = ["blue", art.feet.distance_to(Vector2(item.x, item.y)) < 52]
	if art.room in art.day.walks.rooms:
		for item in art.day.walks.layout.get("locals", []):
			state[item.dialogue_id] = ["blue", art.feet.distance_to(Vector2(item.x, item.y)) < 43]
	return state
