extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## One optional invitation; the existing forest bay and Liziba arrival own the vehicles.
const SECTION := "zjj_mei_bike_trip"
const BAY := "zjj_mei_bikes"
const LIZIBA := "arrival_liziba"
static var copy: Dictionary = DialogueData.document("chapter_08_zhangjiajie/mei_ride")

static func phase(book) -> String:
	return String(book.file.get_value(SECTION,"phase","")) if not book.memory_only else ""

static func set_phase(book, next: String) -> void:
	if book.memory_only:return
	book.file.set_value(SECTION,"phase",next)
	book.save()

static func entry_stage(book, chapter: int, destination: String) -> String:
	return BAY if chapter==9 and phase(book) in ["pickup","riding","film"] else destination

static func actor(route) -> Node2D:
	var room = route.game.art.locations.current
	return room.get_node_or_null("Environment/MeiRoadCompanion") if is_instance_valid(room) else null

static func bind(route) -> void:
	var companion := actor(route)
	if not companion:return
	var state := phase(route.game.book)
	if route.stage==BAY or (route.stage==LIZIBA and state=="liziba"):
		companion.begin(route.game.art,route.stage==LIZIBA)
	else:
		companion.hide()
