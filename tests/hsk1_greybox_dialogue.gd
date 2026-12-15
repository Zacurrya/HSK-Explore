extends SceneTree
## Validate saved greybox NPC speech bubbles and encounter coverage without touching saves.
func _initialize() -> void:
	var recipes: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tools/recipes/hsk1_greybox_locations.json"))
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/dialogue_catalog.json"))
	var entries := {}
	for source in manifest.draft_sources:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source))
		for encounter in data.encounters:
			assert(not entries.has(encounter.dialogue_id))
			entries[encounter.dialogue_id] = encounter
			for beat in encounter.sequence:
				if beat.type == "context_production_draft":
					assert(not beat.prompt.is_empty())
					assert(not beat.accepted_tokens.is_empty())
					assert(beat.requires_known_tokens)
	var covered := {}
	for recipe in recipes:
		var root := (load("res://"+String(recipe.path)) as PackedScene).instantiate()
		for item in recipe.nodes:
			if item.kind != "npc":
				continue
			var actor := root.get_node("NPCs/"+String(item.name))
			var bubble = actor.get_node("InteractionBubble")
			assert(bubble.kind == item.bubble_kind)
			assert(bubble.applies_to(recipe.id))
			assert(bubble.get_meta("draft_encounter_ids") == PackedStringArray(item.ids))
			assert(bubble.position + bubble.interaction_offset == Vector2.ZERO)
			for id in item.ids:
				assert(entries.has(id))
				covered[id] = true
		root.free()
	assert(covered.size() == entries.size())
	print("Greybox encounter IDs, exercises and native speech bubbles passed")
	quit()
