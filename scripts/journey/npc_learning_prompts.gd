extends RefCounted
## Build a fresh preview when walking control returns, never per movement frame.
const Offer := preload("res://scripts/journey/learning_offer.gd")
const Dialogue := preload("res://scripts/journey/dialogue_catalog.gd")

static func refresh(game) -> void:
	var host = game.art.locations
	if not is_instance_valid(host): return
	for bubble in host.interaction_bubbles:
		var offer := Offer.new(game.book)
		if is_instance_valid(host.required_actor) and bubble.get_parent() == host.required_actor and game.chapter.active:
			bubble.set_learning_count(game.chapter.Residents.learning_label(game.book,game.chapter.resident))
			continue
		elif not bubble.story_stage.is_empty() or not bubble.story_room.is_empty():
			if bubble.applies_to(game.art.room):
				if game.chapter.active and (bubble.story_stage == game.chapter.stage or (bubble.story_stage.is_empty() and bubble.story_room == game.art.room)):
					_chapter(game.chapter,offer)
				elif not game.chapter.active and bubble.story_room == game.art.room:
					_airport(game,offer)
		elif bubble.dialogue_id == game.chapter.fruit.SELLER and game.chapter.fruit.supports(game):
			if not game.chapter.fruit.done(game,"started"):
				for term in game.chapter.fruit.FRUIT_TARGETS: offer.word(term)
		elif not bubble.dialogue_id.is_empty():
			var item: Dictionary = game.dialogue_catalog.entries.get(bubble.dialogue_id,{})
			if not item.is_empty() and not Dialogue.completed(game.book,item):
				if item.has("beats"): offer.beats(item.beats)
				elif item.has("targets"):
					for w in item.targets: offer.word(w)
				elif item.get("type","") == "blue" and not item.has("review"): offer.word(item.get("word",""),false)
		bubble.set_learning_count(offer.label())

static func _chapter(route, offer) -> void:
	var data: Dictionary = route.data
	if data.get("final_hsk1",false) or data.has("challenge") or route.stage in ["suzhou_station","south_end",route.suzhou.WUMEN,route.suzhou.AFTERGLOW]:
		return
	if data.get("moped_offer",false) and offer.book.file.get_value("book","electric_moped",false): return
	if route.stage == "together" and not route.tao_intro_pending(): return
	if route.stage == route.RAIN_SHELTER and route._heard_shelter(): return
	if not data.get("exits",[]).is_empty() and route.stage not in ["together","ferry_cross"] and not route.PEARL_GATE.is_lobby(route.stage):
		if route.suzhou.visited(route.stage):
			if not route.suzhou.visited("tea"): offer.beats(data.get("tea",[]))
			return
		if route.suzhou.visited(route.stage+"_first_exchange") and data.has("followup"):
			offer.beats(data.followup)
			return
	offer.beats(data.get("beats",[]))

static func _airport(game, offer) -> void:
	var source: String = game.current.get("source","")
	var airport: Dictionary = game.airport_encounters.content
	match source:
		"S03":
			offer.beats(airport.queue_question_lesson)
			offer.beats(airport.queue_reply_lesson)
			offer.beats(game.current.queue_check)
			for w in game.book.route.mini_lessons.people.vocab: offer.word(w)
			for w in ["你好","您","您好"]: offer.word(w)
			offer.beats(airport.name_question_lesson)
			for w in airport.passport_origin_answer_tokens_2: offer.word(w)
		"S04":
			for row in game.current.cards:
				if row[1] == "particle":
					offer.word(row[2],false)
					offer.rule("attributive-de")
				elif not String(row[1]).is_empty(): offer.word(row[1],false)
			offer.word("在",false)
			if not game.book.records.has("谢谢你"):
				for w in ["谢谢","谢谢你","谢谢您"]: offer.word(w)
		"S06":
			for row in game.current.cards: offer.word(row[1],false)
			offer.beats(game.book.route.count_lesson)
		"S07":
			if game.current.get("at_guide",false): offer.beats(game.book.route.discount_lesson)
		"S09-hotel":
			if not game.book.file.get_value("book","checked_in",false):
				offer.beats(game.hotel_journey.content.hotel_welcome_review)
				if not (game.book.sentence_practised(game.hotel_journey.REQUEST_PRACTICE) and game.book.records.has_all(game.hotel_journey.REQUEST_PRACTICE)):
					offer.beats(game.hotel_journey.content.drink_request_model)

		"S12-night-lobby":
			if not game.book.file.get_value("book","first_night_complete",false):
				offer.beats(game.hotel_journey.content.night_hunger_model)
				for w in game.hotel_journey.content.night_shop_direction_tokens_1: offer.word(w)
		"S12-night-cashier":
			var lesson: Dictionary = game.hotel_journey.content
			for w in lesson.night_walk_interact_tokens_12: offer.word(w)
			offer.beats(lesson.night_shop_order_model)
			for w in lesson.night_shop_price_tokens_1: offer.word(w)
			offer.beats(lesson.night_shop_price_model)
			offer.beats(lesson.night_basket_total)
