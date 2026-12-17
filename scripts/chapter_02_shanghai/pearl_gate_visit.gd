extends RefCounted
## Gate 1 is a real outdoor stop, distinct from the guide and lobby.
const STREET := "pearl_plaza_return"
const GATE := "pearl_gate_approach"
const TICKET := "tower_ticket"
const LIFT := "tower_lift"
const FILM := preload("res://scenes/chapter_02_shanghai/cinematics/pearl_first_approach.tscn")
const FLAG_GROUP := "oriental_pearl"
const TICKET_FLAG := "ticket_lesson_complete"

static func is_lobby(id: String) -> bool:
	return id==TICKET or id==LIFT

static func entrance_stop(book) -> String:
	return LIFT if book.file.get_value(FLAG_GROUP,TICKET_FLAG,false) else TICKET

# The deck reuses its authored story viewpoint for a second, ungraded look.
# Returning to the glass must never re-enter the stop or replay the phone text.
const VIEW := "tower_view"
const RETURN_TO_LIFT := "tower_exit"
const WINDOW_FILM := preload("res://scenes/chapter_02_shanghai/cinematics/pearl_observation.tscn")

static func at_window(game) -> bool:
	if game.art.room!="day_pearl_deck" or game.chapter.stage not in [VIEW, RETURN_TO_LIFT]:
		return false
	var window := game.art.locations.current.get_node_or_null("Objectives/"+VIEW) as Marker2D
	return window!=null and game.art.feet.distance_to(window.position)<float(game.chapter.stops[VIEW].get("interaction_radius",42))
