extends SceneTree
## Data-only regression; no scene imports or save writes.
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")

func _initialize() -> void:
	var catalog := Catalog.new()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Catalog.MANIFEST))
	var active := 0
	var drafts := 0
	var residents := 0
	var seen := {}
	for path: String in manifest.chapters:
		var chapter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		assert(chapter.version == 2)
		for record: Dictionary in chapter.records:
			assert(not seen.has(record.id), record.id)
			seen[record.id] = true
			match record.kind:
				"encounter":
					if record.status == "active":
						active += 1
						assert(catalog.get_entry(record.id) == record.data, record.id)
					else:
						drafts += 1
						assert(catalog.get_entry(record.id).is_empty(), record.id)
				"resident":
					residents += 1
				"table":
					assert(Catalog.document(record.id.trim_prefix("table/")) != null, record.id)
				"line":
					assert(Catalog.text_line(record.id) == record.data, record.id)
	assert(active >= 232 and catalog.entries.size() == active)
	assert(drafts >= 106 and Catalog.draft_entries().size() == drafts)
	assert(residents >= 116)
	assert(Catalog.is_resident_lesson("hangzhou.story.station_clerk.01"))
	var neighbours: Dictionary = Catalog.document("neighbours")
	var id: String = neighbours.neighbourhood[0].dialogue_id
	var original := catalog.get_entry(id)
	assert(neighbours.neighbourhood[0] == original)
	neighbours.neighbourhood[0].speaker = "Changed caller copy"
	assert(Catalog.document("neighbours").neighbourhood[0] == original)
	var contact_data: Dictionary = Catalog.document("road_residents/encounters")
	var count := 0
	for room in contact_data:
		count += contact_data[room].size()
	assert(count == residents)
	assert(Catalog.document("chapter_01_arrival/airport_dialogue").has("passport_politeness_text_1"))
	var curriculum: Dictionary = Catalog.document("curriculum_act1")
	assert(curriculum.hsk1_words.size() == 300 and not curriculum.scenes[0].lines.is_empty())
	assert(Catalog.document("hsk1_chapters_04_07_plan").status == "planning_only")
	assert(Catalog.document("hanzi_lessons").hanzi_lessons.has("enclosure"))
	assert(Catalog.document("classic_hsk1/reading_examples").has("w:中国"))
	assert(Catalog.document("classic_hsk1/early_walk").size() >= 46)
	assert(Catalog.document("classic_hsk1/radical_teaching").has("1"))
	assert(Catalog.document("word_parts").has("水瓶"))
	print("Dialogue catalogue: ",active," active encounters, ",drafts," drafts, ",residents," residents; all records resolve")
	quit()
