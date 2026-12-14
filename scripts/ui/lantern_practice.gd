extends RefCounted
## Timed retrieval is independent of story grades. A miss always gets a correction.
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
var game
var deck: Array
var missed: Array
var count: int
var hits: int
var started: int
var elapsed: float
var slowest: float
var hardest := ""
var timed: bool
var listening: bool
var word: String
var clock: Label
var field: LineEdit

func open(host) -> void:
	game = host
	game._clear()
	game._panel(Rect2(113,54,414,252),false)
	game._label("LANTERN FESTIVAL",Rect2(124,68,392,26),16,game.GOLD)
	game._label("Riddles hang from lanterns at the Lantern Festival. Here, read the Hanzi and type their pinyin.",Rect2(145,99,350,54),13)
	game._label("Up to 10 words  ·  Tone marks optional",Rect2(125,154,390,22),12,game.MINT)
	game._button("Speed round",Rect2(148,192,165,32),start.bind(true),true)
	game._button("No timer",Rect2(327,192,165,32),start.bind(false))
	game._button("Listen and type",Rect2(219,237,202,30),start.bind(false,true))
	game._back(Vector2(129,265),game._book)

func start(speed: bool, audio := false, retry: Array = []) -> void:
	timed = speed
	listening = audio
	deck = game.book.records.keys() if retry.is_empty() else retry.duplicate()
	deck.shuffle()
	deck = deck.slice(0,10)
	count = deck.size()
	missed = []
	hits = 0
	elapsed = 0
	slowest = 0
	hardest = ""
	_next()

func _next() -> void:
	game._clear()
	game._panel(Rect2(119,24,402,312),false)
	game._back(Vector2(134,297),game._book)
	if deck.is_empty():
		game._label("LANTERNS LIT",Rect2(135,62,370,24),14,game.MINT)
		game._label("%d / %d" % [hits,count],Rect2(135,92,370,46),28,game.GOLD)
		if timed and count>0:
			game._label("%.1f s per answer  ·  %.1f s total" % [elapsed/count,elapsed],Rect2(135,147,370,26),14)
		if timed and count==10 and hits==count:
			var best := float(game.book.file.get_value("practice","lantern_best",INF))
			if elapsed<best:
				best = elapsed
				game.book.file.set_value("practice","lantern_best",best)
				game.book.save()
			game._label("Best perfect round  ·  %.1f s" % best,Rect2(135,178,370,22),12,game.MINT)
		if not missed.is_empty():
			game._button("Retry misses without timer",Rect2(188,190,264,32),start.bind(false,listening,missed),true)
		elif timed and not hardest.is_empty():
			game._button("Review slowest word",Rect2(214,208,212,28),_slow_review)
		game._button("Play again",Rect2(234,248,172,32),open.bind(game),missed.is_empty())
		return
	word = deck.pop_back()
	game._label("LANTERN  %d / %d" % [count-deck.size(),count],Rect2(140,35,180,22),12,game.MINT)
	clock = Label.new()
	clock.position = Vector2(367,35)
	clock.size = Vector2(122,22)
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock.add_theme_font_size_override("font_size",12)
	game.ui.add_child(clock)
	var lantern := Control.new()
	lantern.position = Vector2(320,121)
	lantern.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(lantern)
	lantern.draw.connect(_paint.bind(lantern))
	if listening:
		game._listen(word,Rect2(303,108,34,26),true)
	else:
		var hanzi := Label.new()
		hanzi.text = word
		hanzi.position = Vector2(-85,-28)
		hanzi.size = Vector2(170,56)
		hanzi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hanzi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hanzi.add_theme_font_override("font",FONT)
		hanzi.add_theme_color_override("font_color",Color("#fff4cb"))
		hanzi.add_theme_font_size_override("font_size",mini(36,148/word.length()))
		lantern.add_child(hanzi)
	field = LineEdit.new()
	field.placeholder_text = "Type pinyin"
	field.position = Vector2(177,207)
	field.size = Vector2(211,33)
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	field.text_submitted.connect(_submit)
	game._button("Submit",Rect2(394,207,79,33),_send)
	game._button("Reveal",Rect2(273,258,94,26),_submit.bind(""))
	field.grab_focus()
	started = Time.get_ticks_msec()
	var timer := Timer.new()
	timer.wait_time = 0.1
	timer.timeout.connect(_tick)
	field.add_child(timer)
	timer.start()
	_tick()

func _paint(node: Control) -> void:
	for y in range(-42,43,2):
		var w := 91-int(pow(absf(y)/42,3)*23)
		node.draw_rect(Rect2(-w,y,w*2,2),Color("#b23840") if y%14 else Color("#912939"))
	for y in [-49,43]:
		node.draw_rect(Rect2(-52,y,104,6),game.GOLD)
	for x in [-4,0,4]:
		node.draw_rect(Rect2(x,49,2,18),game.GOLD)

func _tick() -> void:
	clock.text = "%.1f s" % ((Time.get_ticks_msec()-started)/1000.0) if timed else "%d lit" % hits

func _send() -> void:
	if not field.text.strip_edges().is_empty():
		_submit(field.text)

func _submit(value: String) -> void:
	if not field.is_inside_tree():
		return
	var duration := (Time.get_ticks_msec()-started)/1000.0
	elapsed += duration
	if duration>slowest:
		slowest = duration
		hardest = word
	var correct: bool = value.strip_edges()!=word and game.book.matches(word,value)
	if correct:
		hits += 1
		Sound.play("right")
		_next()
		return
	missed.append(word)
	game._clear()
	game._panel(Rect2(145,82,350,197),false)
	game._label("TRY THIS ONE AGAIN LATER",Rect2(154,96,332,22),12,game.MINT)
	game._ruby(word,Rect2(165,124,310,54),22,14,game.book.words[word][0])
	game._label(game.book.words[word][1],Rect2(155,185,330,26),14)
	game._button("Continue",Rect2(266,229,108,28),_next,true)
	game._back(Vector2(162,230),game._book)

func _slow_review() -> void:
	game._show_vocab_card(hardest,"Try again",start.bind(false,false,[hardest]))
