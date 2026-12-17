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
			# Deferred drills must not lengthen the required NPC exchange.
			if encounter.has("deferred_review"):
				var immediate_recalls := 0
				var immediate_productions := 0
				for beat in encounter.sequence:
					if beat.type in ["recall","phrase_recall"]:
						immediate_recalls += 1
					if beat.type == "context_production_draft":
						immediate_productions += 1
					assert(beat.type != "delayed_recall")
				assert(immediate_recalls <= 1 and immediate_productions <= 1)
			for beat in encounter.sequence + encounter.get("deferred_review",[]):
				if beat.type == "context_production_draft":
					assert(not beat.prompt.is_empty())
					assert(not beat.accepted_tokens.is_empty())
					assert(beat.requires_known_tokens)
	var covered := {}
	var catalog := preload("res://scripts/journey/dialogue_catalog.gd").new()
	var ambient := {}
	var rooms := {}
	for recipe in recipes:
		rooms[recipe.id] = true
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
			if item.has("playable_id"):
				assert(bubble.dialogue_id == item.playable_id)
				assert(not catalog.get_entry(item.playable_id).is_empty())
			if item.has("ambient_id"):
				assert(bubble.kind == "white" and bubble.dialogue_id == item.ambient_id)
				assert(actor.get_meta("dialogue_id") == item.ambient_id)
				assert(not catalog.get_entry(item.ambient_id).is_empty())
				assert(not ambient.has(item.ambient_id))
				ambient[item.ambient_id] = true
			for id in item.ids:
				assert(entries.has(id))
				covered[id] = true
		root.free()
	assert(covered.size() == entries.size())
	# When a citizen becomes a real lesson, retire their white entry in both
	# the recipe and the source catalogue. A matching count cannot catch swaps.
	var expected := {}
	for source in manifest.sources:
		if not "facts" in source.get("collections",[]):
			continue
		var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(source.path))
		for fact in book.facts:
			if fact.get("type","white")=="white" and rooms.has(fact.get("room","")):
				expected[fact.dialogue_id] = true
	assert(not expected.is_empty() and ambient==expected,"Mismatched ambient NPC identities")
	assert(not ambient.has("wuhan.fact.dream_plaza_food_entertainment.ambient_02"))
	assert(catalog.get_entry("wuhan.lesson.city.08").room=="dream_plaza_food_entertainment")
	print("Greybox encounter IDs, exercises, ambient dialogue and native speech bubbles passed")
	quit()
