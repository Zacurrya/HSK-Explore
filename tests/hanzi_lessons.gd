extends SceneTree
## Run with PUDONG_TEST=1 and isolated user data, like the journey tests.
const Book := preload("res://scripts/journey/word_book.gd")
const Icons := preload("res://scripts/ui/vocab_icons.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var book := Book.new()
	var lessons: Dictionary = book.route.hanzi_lessons
	assert(lessons.size()>=20)
	for id in lessons:
		var lesson: Dictionary = lessons[id]
		assert(lesson.examples.size()>=2 and lesson.examples.size()<=3)
		assert(lesson.examples.any(func(sample): return sample.char==lesson.answer))
		assert(book.route.icon_regions.has(lesson.icon))
		for w in lesson.requires:
			assert(book.words.has(w),w)
	for word in book.words.keys()+book.core_words.keys():
		assert(book.route.vocab_icons.has(word),word)
		assert(Icons.picture(word).get_size()==Vector2(32,32))
	var introduced := {}
	var reviews := {}
	for path in ["crossings","chapter_routes","chapter_03_suzhou/suzhou","moped_journey"]:
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/%s.json" % path))
		for stage in data:
			var route = data[stage]
			var beats: Array = route if route is Array else (route.get("intro",[])+route.get("beats",[]))
			# At the arrivals mezzanine, study moved off the old door prompt
			# and onto a real landing; crossing its marker plays the same beats.
			if route is Dictionary and route.has("landing_lesson"):
				beats=beats+route.landing_lesson.beats
			var shape_count := 0
			for beat in beats:
				if not beat is Array or beat.is_empty():
					continue
				if beat[0] in ["hanzi","hanzi_review","hanzi_offer","hanzi_offer_review","hanzi_required","hanzi_required_review"]:
					assert(lessons.has(beat[1]))
					shape_count += 1
					if beat[0] in ["hanzi","hanzi_offer","hanzi_required"]:
						introduced[beat[1]]=stage
					else:
						reviews[beat[1]]=stage
			assert(shape_count<=1,stage)
	for id in reviews:
		assert(introduced.has(id) and introduced[id]!=reviews[id],id)
	assert(introduced.size()==lessons.size())
	assert(reviews.size()==lessons.size())
	book.learn("中国")
	var prior: Dictionary = book.records.duplicate(true)
	var prompt := book.begin_prompt()
	book.mark_hanzi_studied("enclosure")
	book.grade_hanzi("enclosure",true,"inspection",prompt)
	book.grade_hanzi("enclosure",true,"inspection",prompt)
	assert(book.hanzi_progress("enclosure").hits==1)
	assert(book.records==prior)
	var restored := Book.new()
	assert(restored.hanzi_progress("enclosure").studied)
	assert(restored.hanzi_progress("enclosure").hits==1)
	assert(restored.hanzi_progress("enclosure").places==["inspection"])
	print("Hanzi lessons and vocabulary icon coverage passed")
	quit()
