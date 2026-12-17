extends "res://scripts/ui/learning_card_host.gd"
## One score per chapter. Only already introduced words can enter the draw.
const DATA := "res://assets/data/chapter_duels.json"
const GROUP := "chapter_duels"
const PROGRESS := "chapter_duel_progress"
var rounds: Array = []
var opponent: String
var key: String
var score := 0
var index := 0
var prompt: int
var finished: Callable
var hinted := false

static func offer(host:Node, ledger, chapter:int, done:Callable) -> bool:
	var id := str(chapter)
	if ledger.file.has_section_key(GROUP,id):return false
	var spec: Array = JSON.parse_string(FileAccess.get_file_as_string(DATA))[id]
	var known: Array = spec[1].filter(func(row):return ledger.records.has(row[0]) and ledger.words.has(row[0]))
	if known.size()<3:return false
	var panel = load("res://scripts/ui/chapter_duel.gd").new()
	panel.name = "ChapterDuel"
	panel.book = ledger
	panel.opponent = spec[0]
	panel.key = id
	panel.rounds = known.slice(0,3)
	var prior: Dictionary = ledger.file.get_value(PROGRESS,id,{})
	if not prior.is_empty():
		panel.index = prior.index
		panel.score = prior.score
	panel.finished = done
	host.add_child(panel)
	return true

func _ready() -> void:
	_mount()
	_ask()

func _ask() -> void:
	_clear()
	if index==rounds.size():
		var result := "You win!" if score>=2 else "Good practice"
		cards._note(opponent,"%s    ·    %d / 3 unassisted"%[result,score],_finish)
		return
	hinted = false
	answer = rounds[index][0]
	prompt = book.begin_prompt()
	review.present_prompt(rounds[index][1],[],_submit.bind(index),_choices)
	_meter()

func _meter() -> void:
	_panel(Rect2(103,12,434,38),false)
	_label("MINI BOSS   ·   %s   ·   Round %d/3   ·   %d/2 to win"%[opponent,index+1,score],Rect2(108,20,424,22),13,GOLD)

func _choices() -> void:
	hinted = true
	_clear()
	var options := rounds.map(func(row):return row[0])
	options.shuffle()
	review.present_choices(rounds[index][1],[],options,_submit.bind(index))
	_meter()

func _submit(value:String, turn:int) -> void:
	if turn!=index or value.strip_edges().is_empty():return
	var word := answer
	var correct: bool = book.matches(word,value)
	index+=1
	if correct and not hinted:score+=1
	book.file.set_value(PROGRESS,key,{"index":index,"score":score})
	if correct and hinted:
		book.save()
	else:
		book.grade(word,correct,"chapter_duel_"+key,false,prompt)
	if correct:
		_ask()
		review._success(word)
	else:
		_clear()
		review.present_reminder(word,"Continue",_ask)

func _finish() -> void:
	if is_queued_for_deletion():return
	book.file.erase_section_key(PROGRESS,key)
	book.file.set_value(GROUP,key,score)
	book.save()
	hide()
	queue_free()
	finished.call()
