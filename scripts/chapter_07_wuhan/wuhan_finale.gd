extends RefCounted
## Final HSK 1 review: only prior introductions count, and a miss never blocks the story.
const SOURCE := "res://assets/data/chapter_07_wuhan/finale.json"
const SAVE := "wuhan_finale"
const STAGE := "yellow_crane_floor_05"
const SPEAKER := "WHITE GOLD TEACHER"
var rounds: Array = []
var rules: Dictionary
var game
var then: Callable
var correct := 0

func _init() -> void:
	rules = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))

func start(host, done: Callable) -> void:
	game = host
	then = done
	if game.book.file.get_value(SAVE,"complete",false):
		game._note(SPEAKER,rules.already_complete,then)
		return
	rounds.clear()
	correct = 0
	for pool: Array in rules.rounds:
		var eligible := pool.filter(func(p): return game.book.records.has(p[0]) and game.book.words.has(p[0]))
		if eligible.is_empty():
			continue
		var weak: String = game.book.contextual_review(eligible.map(func(p): return p[0]))
		var chosen := eligible.find_custom(func(p): return p[0]==weak)
		rounds.append(eligible[maxi(0,chosen)])
	if rounds.is_empty():
		# An empty preview or interrupted save is not a 0/0 victory.
		game._note(SPEAKER,rules.empty,then)
		return
	game._note(SPEAKER,rules.welcome,_round.bind(0))

func _round(index: int) -> void:
	if index==rounds.size():
		game.book.file.set_value(SAVE,"complete",true)
		game.book.file.set_value(SAVE,"correct",correct)
		game.book.file.set_value(SAVE,"questions",rounds.size())
		game.book.file.set_value("moped_checkpoints",STAGE,true)
		game.book.save()
		var report := "%d/%d recalled independently. " % [correct,rounds.size()] if not rounds.is_empty() else ""
		game._note(SPEAKER,report+rules.complete,then)
		return
	var word: String = rounds[index][0]
	var previous_hits: int = game.book.records[word].hits
	game._recall(word,"Tower challenge %d/%d · %s" % [index+1,rounds.size(),rounds[index][1]],func():
		if int(game.book.records[word].hits)>previous_hits:
			correct += 1
		_round(index+1)
	)
