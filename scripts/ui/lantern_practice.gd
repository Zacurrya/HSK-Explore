extends RefCounted
## Optional English meaning retrieval. No story grades; missed lanterns get a correction.
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const LANES := [199.0, 320.0, 441.0]
const START_Y := 113.0
const END_Y := 214.0
const TOUCH_START_Y := 82.0
const TOUCH_END_Y := 128.0
const SPEEDS := [10.0, 13.0, 17.0, 20.0]
const ALIASES := {
	"你好": ["hello", "hi"], "谢谢": ["thank you", "thanks"],
	"再见": ["goodbye", "bye"], "不客气": ["you're welcome", "you are welcome"],
	"我": ["i", "me"], "他": ["he", "him"], "她": ["she", "her"],
	"它": ["it"], "他们": ["they", "them"], "她们": ["they", "them"],
	"哪儿": ["where"], "哪里": ["where"], "这儿": ["here"], "那儿": ["there"],
	"想": ["want", "would like", "think", "miss"], "看": ["look", "watch", "read", "see"],
	"看见": ["see", "catch sight of"], "听见": ["hear"], "块": ["yuan", "piece", "chunk"],
	"茶": ["tea"], "杯子": ["cup", "glass"], "面条": ["noodles", "noodle"],
	"面条儿": ["noodles", "noodle"], "出租车": ["taxi", "cab"],
	"手机": ["mobile phone", "cell phone", "cellphone", "phone"],
	"电脑": ["computer"], "爸爸": ["dad", "father"], "妈妈": ["mum", "mom", "mother"],
	"早饭": ["breakfast"], "午饭": ["lunch"], "晚饭": ["dinner", "supper"],
	"漂亮": ["pretty", "beautiful"], "好看": ["good looking", "nice looking", "pretty", "beautiful"]
}
var game
var back: Callable
var deck: Array = []
var active: Array = []
var missed: Array = []
var count := 0
var hits := 0
var elapsed := 0.0
var timed := false
var listening := false
var running := false
var touch := false
var field: LineEdit
var status: Label
var timer: Timer
var last_tick := 0
var spawn_wait := 0.0
var feedback_left := 0.0
var speed_index := 0
var definitions: Dictionary = {}

func open(host, return_to: Callable = Callable()) -> void:
	_stop()
	game = host
	back = return_to if return_to.is_valid() else game._book
	game._clear()
	game._panel(Rect2(113,54,414,252),false)
	game._label("LANTERN FESTIVAL",Rect2(124,68,392,26),16,game.GOLD)
	game._label("Read the Hanzi on falling lanterns and type their English meaning before they reach the bottom.",Rect2(140,99,360,60),13)
	game._label("Up to 10 learned words · Answer any visible lantern",Rect2(125,163,390,22),12,game.MINT)
	game._button("Falling lanterns",Rect2(148,192,165,32),start.bind(true),true)
	game._button("No timer",Rect2(327,192,165,32),start.bind(false))
	game._button("Listen and translate",Rect2(219,237,202,30),start.bind(false,true))
	game._back(Vector2(129,265),back)

func start(speed: bool, audio := false, retry: Array = []) -> void:
	_stop()
	timed = speed and not audio
	listening = audio
	_load_definitions()
	deck = (game.book.records.keys() if retry.is_empty() else retry.duplicate()).filter(func(w): return game.book.words.has(w))
	# Audio-only recall must never select a word with no playable clip.
	if listening:
		deck = deck.filter(func(w): return preload("res://scripts/ui/pronunciation_library.gd").clip(w) != null)
	deck.shuffle()
	deck = deck.slice(0,10)
	count = deck.size()
	missed = []
	active = []
	hits = 0
	elapsed = 0.0
	speed_index = 0
	spawn_wait = 1.75
	feedback_left = 0.0
	game._clear()
	if deck.is_empty():
		_finish()
		return
	touch = Flashcard.touch_keyboard_enabled()
	game._panel(Rect2(4,4,632,206) if touch else Rect2(119,24,402,312),false)
	game._label("LANTERN FESTIVAL",Rect2(70,9,183,24) if touch else Rect2(136,34,200,24),14,game.GOLD)
	status = Label.new()
	status.position = Vector2(445,11) if touch else Vector2(335,36)
	status.size = Vector2(158,24)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_theme_font_size_override("font_size",12)
	game.ui.add_child(status)
	game._label("Type any visible meaning" if timed else "Type the English meaning",Rect2(120,31,400,18) if touch else Rect2(136,60,368,20),12)
	if timed:
		var line := ColorRect.new()
		line.position = Vector2(146,168) if touch else Vector2(146,252)
		line.size = Vector2(348,2)
		line.color = Color("#db9d55")
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		game.ui.add_child(line)
	field = LineEdit.new()
	field.placeholder_text = "Type English"
	field.position = Vector2(112,172) if touch else Vector2(166,267)
	field.size = Vector2(320,32) if touch else Vector2(230,33)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	field.text_submitted.connect(_submit)
	if touch:
		# Never raise the OS keyboard on top of a live round. The same keys
		# as the recall cards stay below the lanterns, including timed play.
		Flashcard.configure_touch_field(field)
		game._panel(Rect2(4,212,632,144),false)
		var keyboard := Flashcard.make_touch_keyboard(field)
		game.ui.add_child(keyboard)
		keyboard.position = Vector2(8,216)
		keyboard.size.x = 624
		game._button("Skip",Rect2(441,172,87,32),_reveal)
		game._back(Vector2(16,11),_leave)
	else:
		game._button("Submit",Rect2(404,267,80,33),_send)
		game._button("Skip",Rect2(274,306,92,24),_reveal)
		game._back(Vector2(134,306),_leave)
		field.grab_focus()
	running = true
	_spawn()
	timer = Timer.new()
	timer.wait_time = 0.05
	timer.timeout.connect(_tick)
	field.add_child(timer)
	last_tick = Time.get_ticks_msec()
	timer.start()
	_refresh()

func _load_definitions() -> void:
	if not definitions.is_empty():
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/curriculum_act1.json"))
	if data is Dictionary:
		for entry in data.get("hsk1_words",[]):
			definitions[entry.word] = entry.get("definitions",[])

static func normalize_english(value: String) -> String:
	var result := value.to_lower().strip_edges().replace("’","'").replace("-"," ")
	var regex := RegEx.new()
	regex.compile("[^a-z0-9' ]")
	result = regex.sub(result,"",true)
	regex.compile(" +")
	result = regex.sub(result," ",true).strip_edges()
	for prefix in ["to ","a ","an ","the "]:
		if result.begins_with(prefix):
			result = result.substr(prefix.length())
			break
	return result

static func english_matches(value: String, meanings: Array) -> bool:
	var typed := normalize_english(value)
	if typed.is_empty():
		return false
	var parentheses := RegEx.new()
	parentheses.compile("\\([^)]*\\)")
	for meaning in meanings:
		for alternative in String(meaning).replace(";","/").split("/"):
			var clean := parentheses.sub(alternative,"",true)
			if typed == normalize_english(alternative) or typed == normalize_english(clean):
				return true
	return false

func _matches(word: String, value: String) -> bool:
	var meanings: Array = [game.book.words[word][1]]
	meanings.append_array(definitions.get(word,[]))
	meanings.append_array(ALIASES.get(word,[]))
	return english_matches(value,meanings)

func _spawn() -> void:
	if deck.is_empty() or active.size() >= (3 if timed else 1):
		return
	var lane := -1
	for i in range(LANES.size()):
		if not active.any(func(item): return item.lane == i):
			lane = i
			break
	if lane < 0:
		return
	var word: String = deck.pop_back()
	var node := Control.new()
	var start_y := TOUCH_START_Y if touch else START_Y
	node.position = Vector2(LANES[lane] if timed else 320.0, start_y if timed else (110.0 if touch else 156.0))
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(node)
	node.draw.connect(_paint.bind(node))
	if listening:
		game._listen(word,Rect2(303,node.position.y-13,34,26),true)
	else:
		var hanzi := Label.new()
		hanzi.text = word
		hanzi.position = Vector2(-51,-22)
		hanzi.size = Vector2(102,44)
		hanzi.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hanzi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hanzi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hanzi.add_theme_font_override("font",FONT)
		hanzi.add_theme_color_override("font_color",Color("#fff4cb"))
		hanzi.add_theme_font_size_override("font_size",mini(28,int(94.0/maxi(1,word.length()))))
		node.add_child(hanzi)
	active.append({"word":word,"node":node,"lane":lane,"speed":SPEEDS[speed_index % SPEEDS.size()]})
	speed_index += 1

func _paint(node: Control) -> void:
	for y in range(-25,26,2):
		var w := 48-int(pow(absf(y)/25,3)*13)
		node.draw_rect(Rect2(-w,y,w*2,2),Color("#b23840") if y%10 else Color("#912939"))
	for y in [-30,25]:
		node.draw_rect(Rect2(-28,y,56,5),game.GOLD)
	for x in [-4,0,4]:
		node.draw_rect(Rect2(x,30,2,8),game.GOLD)

func _tick() -> void:
	if not running or not is_instance_valid(field) or field.is_queued_for_deletion() or not field.is_inside_tree():
		_stop()
		return
	var now := Time.get_ticks_msec()
	var delta := minf(float(now-last_tick)/1000.0,0.25)
	last_tick = now
	elapsed += delta
	feedback_left = maxf(0.0,feedback_left-delta)
	if timed:
		for i in range(active.size()-1,-1,-1):
			var item: Dictionary = active[i]
			var node: Control = item.node
			# Keep the original time to answer in the shorter touch playfield.
			var scale_y := (TOUCH_END_Y-TOUCH_START_Y)/(END_Y-START_Y) if touch else 1.0
			node.position.y += float(item.speed)*delta*scale_y
			if node.position.y >= (TOUCH_END_Y if touch else END_Y):
				_remove(i,false)
		spawn_wait -= delta
		if spawn_wait <= 0.0 and not deck.is_empty() and active.size()<3:
			_spawn()
			spawn_wait = 1.75
	if active.is_empty() and deck.is_empty():
		_finish()
		return
	_refresh()

func _refresh() -> void:
	if is_instance_valid(status) and feedback_left <= 0.0:
		status.text = "%d lit  ·  %d missed" % [hits,missed.size()]

func _send() -> void:
	if running and is_instance_valid(field):
		_submit(field.text)

func _submit(value: String) -> void:
	if not running or active.is_empty() or value.strip_edges().is_empty():
		return
	var selected := -1
	var lowest := -INF
	for i in range(active.size()):
		var item: Dictionary = active[i]
		if _matches(item.word,value) and float(item.node.position.y)>lowest:
			selected = i
			lowest = float(item.node.position.y)
	if selected >= 0:
		feedback_left = 0.0
		_remove(selected,true)
		field.clear()
		if not timed:
			_advance_untimed()
		elif active.is_empty() and deck.is_empty():
			_finish()
			return
		else:
			_refresh()
	else:
		# A typed answer is ambiguous when several lanterns are visible.
		# Do not consume an unrelated lantern; let the player correct it.
		feedback_left = 1.4
		status.text = "No match — try again"
		if not timed:
			_remove(0,false)
			_advance_untimed()
			return
	if not touch and running and is_instance_valid(field):
		field.grab_focus()

func _reveal() -> void:
	if not running or active.is_empty():
		return
	var lowest := 0
	for i in range(1,active.size()):
		if active[i].node.position.y > active[lowest].node.position.y:
			lowest = i
	_remove(lowest,false)
	field.clear()
	if not timed:
		_advance_untimed()
	elif active.is_empty() and deck.is_empty():
		_finish()
	else:
		_refresh()

func _remove(index: int, correct: bool) -> void:
	var item: Dictionary = active.pop_at(index)
	if is_instance_valid(item.node):
		item.node.queue_free()
	if correct:
		hits += 1
		Sound.play("right")
	else:
		missed.append(item.word)

func _advance_untimed() -> void:
	# Rebuild the card to remove old audio buttons and focus the next prompt.
	if deck.is_empty():
		_finish()
		return
	if listening:
		# The old audio control belongs to the current UI; replace only it via
		# a fresh card after preserving round state.
		var pending := deck.duplicate()
		var previous_misses := missed.duplicate()
		var previous_hits := hits
		var original_count := count
		var previous_elapsed := elapsed
		start(false,true,pending)
		count = original_count
		missed = previous_misses
		hits = previous_hits
		elapsed = previous_elapsed
	else:
		_spawn()
		field.clear()
		if not touch:
			field.grab_focus()
	_refresh()

func _stop() -> void:
	running = false
	if is_instance_valid(timer):
		timer.stop()

func _leave() -> void:
	_stop()
	back.call()

func _finish() -> void:
	_stop()
	game._clear()
	game._panel(Rect2(119,24,402,312),false)
	game._back(Vector2(134,297),back)
	game._label("LANTERNS LIT",Rect2(135,50,370,24),14,game.MINT)
	game._label("%d / %d" % [hits,count],Rect2(135,80,370,46),28,game.GOLD)
	if count == 0:
		game._label("Learn some words before playing.",Rect2(145,145,350,32),14)
	elif timed:
		game._label("%.1f s total" % elapsed,Rect2(145,135,350,24),14)
		if count == 10 and hits == count:
			var best := float(game.book.file.get_value("practice","lantern_english_best",INF))
			if elapsed < best:
				best = elapsed
				game.book.file.set_value("practice","lantern_english_best",best)
				game.book.save()
			game._label("Best perfect English round · %.1f s" % best,Rect2(135,161,370,22),12,game.MINT)
	if not missed.is_empty():
		game._button("Review missed lanterns",Rect2(185,195,270,32),_correction.bind(0),true)
	game._button("Play again",Rect2(234,248,172,32),open.bind(game,back),missed.is_empty())

func _correction(index: int) -> void:
	if index >= missed.size():
		game._clear()
		game._panel(Rect2(145,82,350,197),false)
		game._label("READY TO TRY AGAIN?",Rect2(154,98,332,30),14,game.MINT)
		game._button("Retry misses without timer",Rect2(179,155,282,34),start.bind(false,false,missed.duplicate()),true)
		game._button("Finish",Rect2(264,205,112,28),_finish)
		return
	var word: String = missed[index]
	game._clear()
	game._panel(Rect2(145,82,350,197),false)
	game._label("REMINDER  %d / %d" % [index+1,missed.size()],Rect2(154,96,332,22),12,game.MINT)
	game._ruby(word,Rect2(165,124,310,54),22,14,game.book.words[word][0])
	game._label(game.book.words[word][1],Rect2(155,185,330,26),14)
	game._button("Continue",Rect2(266,229,108,28),_correction.bind(index+1),true)
	game._back(Vector2(162,230),_finish)
