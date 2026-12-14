extends RefCounted
## Each lesson has at most three targets. Give feedback once, even after a miss.
var game
var lesson: Dictionary
var done: Callable
var target := ""
var revisiting := false

func menu(host) -> void:
	game = host
	game._clear()
	game._panel(Rect2(115,55,410,250),false)
	game._label("GRAMMAR",Rect2(130,68,185,22),13,game.GOLD)
	game._label("WORD PARTS",Rect2(325,68,185,22),13,game.GOLD)
	var i := 0
	for id in game.book.route.mini_lessons:
		var item: Dictionary = game.book.route.mini_lessons[id]
		var ready: bool = item.get("requires",[]).all(func(w): return game.book.records.has(w))
		var button: Button = game._button(item.title,Rect2(130+195*int(i/4),102+36*(i%4),185,30),start.bind(game,id,menu.bind(game),true))
		button.disabled = not ready
		i += 1
	game._label("More lessons unlock as you travel.",Rect2(196,257,270,24),12,game.MINT)
	game._back(Vector2(154,260),game._book,true)

func start(host, id: String, next: Callable, review := false) -> void:
	game = host
	done = next
	revisiting = review
	lesson = game.book.route.mini_lessons[id]
	game._queue_vocab(lesson.vocab,0,_example.bind(0))

func _example(i: int) -> void:
	if i==lesson.examples.size():
		_check(0)
		return
	game._clear()
	var entry: Array = lesson.examples[i]
	var pair := entry[0] is Array
	game._panel(Rect2(105,152,430,185),not revisiting)
	game._label(lesson.title.to_upper(),Rect2(118,161,404,18),12,game.MINT)
	if pair:
		for j in 2:
			var x := 173+j*146
			game._ruby(entry[0][j],Rect2(x,184,108,44),21,12)
			game._listen(entry[0][j],Rect2(x+91,198,34,26))
			game._label(entry[1][j],Rect2(x,230,108,19),12,game.MINT)
	else:
		game._ruby(entry[0],Rect2(145,184,350,44),21,12,entry[1])
		game._listen(entry[0].trim_suffix("。").trim_suffix("？"),Rect2(473,196,34,26),true)
		game._label(entry[2],Rect2(116,230,408,20),11,game.MINT)
	game._label(entry.back(),Rect2(121,251,398,45),13)
	game._button("Continue",Rect2(427,302,92,25),_example.bind(i+1),true)
	if revisiting:
		game._back(Vector2(119,302),done)

func _check(i: int) -> void:
	if i==lesson.checks.size():
		target = ""
		done.call()
		return
	game._clear()
	var task: Array = lesson.checks[i]
	target = task[1]
	game._panel(Rect2(118,199,404,138),not revisiting)
	game._label(task[0],Rect2(132,207,376,43),13)
	var choices := [task[1],task[2]]
	choices.shuffle()
	for j in 2:
		var word: String = choices[j]
		var reading: String = game.book.words[word][0] if game.book.words.has(word) else task[3]
		game._word_button(word,Rect2(183+j*147,258,127,44),_answer.bind(i,word),false,"",reading)
	if revisiting:
		game._back(Vector2(130,304),done)

func _answer(i: int, selected: String) -> void:
	var correct := selected==target
	game.words_since_recall.clear()
	game.book.grade(target,correct,game.current.source,not revisiting)
	game._clear()
	game._panel(Rect2(152,192,336,145),false)
	game._label("CORRECT" if correct else "REMEMBER",Rect2(163,200,314,20),12,game.MINT if correct else game.GOLD)
	game._ruby(target,Rect2(196,222,248,44),21,12)
	game._listen(target,Rect2(383,232,34,26),true)
	game._label(game.book.words[target][1],Rect2(170,271,300,20),13)
	game._button("Continue",Rect2(382,301,92,25),_check.bind(i+1),true)
	target = ""
