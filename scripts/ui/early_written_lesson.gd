extends "res://scripts/ui/learning_card_host.gd"
## A required reading beat in an existing conversation before travelling onward.
## The same keys are accepted by the later road residents on migrated saves.
const Written := preload("res://scripts/journey/classic_written_route.gd")
const Turn := preload("res://scripts/ui/classic_written_turn.gd")
var page: String
var written := Turn.new()
var _contact: Dictionary
var _next: Callable

static func start(game, id: String, next: Callable) -> void:
	Written.load_data()
	if Written.contact_done(game.book,id):
		next.call()
		return
	var view = new()
	view.book = game.book
	view._contact = Written.story[id]
	view._next = next
	game._clear()
	game.add_child(view)

func _ready() -> void:
	_mount()
	written.begin(self,_contact,_finish,false)

func _finish() -> void:
	queue_free()
	_next.call()
