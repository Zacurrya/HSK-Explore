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
