extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Choose a story lead from the real unfinished queue rather than assuming every
## player sees the same neighbour next. Read-only, including on migrated saves.
const LANDINGS := "road_residents/departures"
static var _landings:Dictionary={}

static func clue(book, item:Dictionary) -> String:
	if item.is_empty() or String(item.id).begins_with("resident.postcard."):return ""
	# Dynamic lookup avoids a preload cycle via Residents -> lesson feedback.
	var residents = load("res://scripts/journey/road_residents.gd")
	var pending:Dictionary=residents.next_for_room(book,item.room,item.id)
	if not pending.is_empty():return String(pending.get("lead",""))
	return departure(item.room)

static func departure(room:String) -> String:
	if _landings.is_empty():_landings=DialogueData.document(LANDINGS)
	return String(_landings.get(room,""))
