extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## A chapter ending can only call back to an actual resident sentence the player
## has both learned and previously practised. Never invent a sentence or award
## a discovery just because a city was visited.
const Residents := preload("res://scripts/journey/road_residents.gd")
const DIRECTORY := "chapter_trials/"

static func turns(book, trial: String) -> Array:
	var key := DIRECTORY+trial
	if not DialogueData.has_document(key):return []
	var authored: Array = DialogueData.document(key)
	var result: Array = []
	for entry: Dictionary in authored:
		var lesson := Residents.sentence_source(entry.room,entry.lesson)
		if lesson.is_empty() or lesson.answer.size()<2:continue
		if not book.records.has_all(lesson.answer) or not book.sentence_practised(lesson.answer):continue
		var alts: Array = []
		for alt:Array in lesson.get("alternatives",[]):
			if book.records.has_all(alt):alts.append(alt)
		result.append({"id":entry.lesson,"speaker":entry.speaker,"cue":entry.cue,
			"meaning":lesson.prompt,"tiles":lesson.answer,"alternatives":alts})
	return result

static func sequence(turns_to_play: Array) -> Array:
	var beats: Array=[]
	for turn: Dictionary in turns_to_play:
		beats.append(["say",turn.speaker,turn.cue])
		beats.append(["order",turn.meaning,turn.tiles,turn.tiles.back(),turn.alternatives])
	return beats
