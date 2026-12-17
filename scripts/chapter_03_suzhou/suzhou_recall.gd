extends RefCounted
## One attempt per prompt. A guided completion leaves the target due for review.
var game
var target: String
var expected: Array
var prompt: String
var context: Array
var done: Callable
var graded := false
var prompt_id := 0
var steering := false

func ask(tokens: Array, word: String, task: String, clue: Array, next: Callable, turn := false) -> void:
	expected = tokens
	target = word
	prompt = task
	context = clue
	done = next
	graded = false
	prompt_id = game.book.begin_prompt()
	steering = turn
	_show()

func _show() -> void:
	game._clear()
	game.answer = target
	game._panel(Rect2(92,171,456,166))
	var scope := "TYPE THE FULL MANDARIN PHRASE" if expected.size()>1 else ("FILL ONLY THE BLANK" if not context.is_empty() and "＿" in String(context[0]) else "TYPE ONE MANDARIN WORD OR EXPRESSION")
	game._label(scope,Rect2(105,177,430,19),11,game.MINT)
	game._label(prompt,Rect2(105,197,430,41),13)
	if not context.is_empty():
		game._ruby(context[0],Rect2(104,239,432,45),19,12,context[1])
	game._answer_field(_submit,_hint)

func _hint() -> void:
	graded = true
	_feedback(false)

func _submit(value: String) -> void:
	value = value.strip_edges().to_lower().replace(" ","").trim_suffix("。")
	if value.is_empty():
		return
	if steering:
		for prefix in ["往","向","wang","xiang","wǎng","xiàng"]:
			if value.begins_with(prefix):
				value = value.trim_prefix(prefix)
				break
	var ok := value=="".join(expected)
	if expected.size()==1:
		ok = game.book.matches(target,value)
	else:
		var reading := ""
		for token in expected:
			reading += game.book.words[token][0]
		ok = ok or game.book.normalize(value)==game.book.normalize(reading)
	_feedback(ok)

func _feedback(ok: bool) -> void:
	if not graded:
		game.book.grade(target,ok,game.current.source,false,prompt_id)
		graded = true
	game.words_since_recall.clear()
	game._clear()
	if ok:
		Sound.play("right")
		done.call()
		return
	var phrase: Dictionary = game.book.understood(expected)
	game._panel(Rect2(110,177,420,160))
	game._label("Try saying it with me.",Rect2(120,185,400,22),14,game.MINT)
	game._ruby(phrase.line,Rect2(126,209,388,49),23,13,phrase.reading)
	game._label(phrase.meaning,Rect2(122,260,396,31),13)
	game._listen(phrase.line,Rect2(462,221,30,27),true)
	game._button("Try again",Rect2(146,298,130,27),_show,true)
	game._button("With help",Rect2(364,298,130,27),done)

# Pick the weakest learned target within each part of the conversation.
func select(groups: Array) -> Array:
	var rounds := []
	for group in groups:
		var best := []
		var priority := -INF
		for item in group:
			var tokens := Array(item[0].split(" "))
			if item[1] not in tokens or not tokens.all(func(w): return game.book.records.has(w) and game.book.words.has(w) and game.Ruby.SYLLABLES.has(w)):
				continue
			var record: Dictionary = game.book.records[item[1]]
			var score := (100 if record.get("lapsed",false) else 0) + (10 if record.due<=Time.get_unix_time_from_system() else 0) - int(record.level) + randf()
			if score>priority:
				priority = score
				best = [tokens,item[1],item[2]]
		if not best.is_empty():
			rounds.append(best)
	return rounds

func bridge(rounds: Array, index: int, finish: Callable) -> void:
	if index==rounds.size():
		finish.call()
		return
	var item: Array = rounds[index]
	var next := bridge.bind(rounds,index+1,finish)
	if item[1] in ["他","她"]:
		preload("res://scripts/ui/lesson_cards.gd").written(game,["written",item[1],"她" if item[1]=="他" else "他",item[2]],next)
		return
	var blank: Array = item[0].duplicate()
	blank[blank.find(item[1])] = "＿".repeat(item[1].length())
	var clue: Dictionary = game.book.understood(blank)
	ask([item[1]],item[1],item[2],[clue.line,clue.reading.replace("?","_")],next)
