extends "res://scripts/ui/scene_sentence_turn.gd"
## A short spoken exchange at a real campaign endpoint, not an optional notebook
## quiz. A reload repeats the current question at most, never a completed turn.
const Frames := preload("res://scripts/journey/chapter_trial_frames.gd")
const LEDGER := "chapter_trial_turns"
var turns: Array = []
var stage_id: String
var awaiting_answer := false

func start(host: Node, learner, trial: String, done: Callable) -> void:
	book=learner
	stage_id=trial
	finished=done
	for turn:Dictionary in Frames.turns(book,trial):
		if not book.file.get_value(LEDGER,stage_id+":"+String(turn.id),false):turns.append(turn)
	if turns.is_empty():
		queue_free()
		done.call()
		return
	name="ChapterTrial"
	host.add_child(self)

func _ready() -> void:
	_mount()
	_next()

func _next() -> void:
	awaiting_answer=false
	if turns.is_empty():
		finish_turns()
		return
	exercise=turns.pop_front()
	cards._note(exercise.speaker,exercise.cue,_ask)

func _ask() -> void:
	awaiting_answer=true
	show_sentence(_check)

func _check(selection:Array) -> void:
	if not awaiting_answer:return
	awaiting_answer=false
	var right:bool=selection==exercise.tiles or selection in exercise.alternatives
	if not right:
		exercises.present_correction("".join(exercise.tiles),_reading_for(exercise.tiles),"Try again",_ask)
		return
	book.file.set_value(LEDGER,stage_id+":"+String(exercise.id),true)
	book.save()
	review.confirm_sentence("".join(selection),_reading_for(selection),_next)
	_leave_receipt()
