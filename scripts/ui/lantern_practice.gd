extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Optional English meaning retrieval. No story grades; missed lanterns get a correction.
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const FONT := preload("res://assets/art/ui/fonts/noto_sc.otf")
const FallingScene := preload("res://scenes/ui/falling_lanterns.tscn")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const MAX_LIVES := 3
const POINTS := 10
const REVEAL_TIME := 1.65
const BEST_KEY := "lantern_survival_best"
const LANES := [199.0, 320.0, 441.0]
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
var playfield: Control
var arena: Control
var hearts: HBoxContainer
var score_label: Label
var pool: Array = []
var reveals: Array = []
var lives := MAX_LIVES
var score := 0
var best_score := 0
var last_word := ""

func open(host, return_to: Callable = Callable()) -> void:
	_stop()
	game = host
	back = return_to if return_to.is_valid() else game._book
	game._clear()
	game._panel(Rect2(113,54,414,252),false)
	game._label("LANTERN FESTIVAL",Rect2(124,68,392,26),16,game.GOLD)
	game._label("Read the Hanzi on falling lanterns and type their English meaning before they reach the bottom.",Rect2(140,99,360,60),13)
	game._label("Endless falling mode · 3 lives · Learned words only",Rect2(125,163,390,22),12,game.MINT)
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
	pool = deck.duplicate()
	if not timed:
		deck = deck.slice(0,10)
	count = deck.size()
	missed = []
	active = []
	hits = 0
	lives = MAX_LIVES
	score = 0
	reveals = []
	last_word = ""
	best_score = int(game.book.file.get_value("practice",BEST_KEY,0))
	elapsed = 0.0
	speed_index = 0
	spawn_wait = 1.75
	feedback_left = 0.0
	game._clear()
	if deck.is_empty():
		_finish()
		return
	touch = Flashcard.touch_keyboard_enabled()
	if timed:
		_start_falling()
		return
	game._panel(Rect2(4,4,632,206) if touch else Rect2(119,24,402,312),false)
	game._label("LANTERN FESTIVAL",Rect2(70,9,183,24) if touch else Rect2(136,34,200,24),14,game.GOLD)
	status = Label.new()
	status.position = Vector2(445,11) if touch else Vector2(335,36)
	status.size = Vector2(158,24)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_theme_font_size_override("font_size",12)
	game.ui.add_child(status)
	game._label("Type the English meaning",Rect2(120,31,400,18) if touch else Rect2(136,60,368,20),12)
	field = LineEdit.new()
	field.placeholder_text = "Type English"
	field.position = Vector2(112,172) if touch else Vector2(166,267)
	field.size = Vector2(320,32) if touch else Vector2(230,33)
	field.add_theme_font_size_override("font_size",14)
	game.ui.add_child(field)
	field.text_submitted.connect(_submit)
	if touch:
		# Never raise the OS keyboard on top of a live round. The same keys
		# as the recall cards stay below the prompt.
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

func _start_falling() -> void:
	playfield = FallingScene.instantiate()
	game.ui.add_child(playfield)
	playfield.add_theme_stylebox_override("panel",PixelUI.card())
	arena = playfield.get_node("%Arena")
	hearts = playfield.get_node("%Hearts")
	score_label = playfield.get_node("%Score")
	status = playfield.get_node("%Feedback")
	field = playfield.get_node("%Answer")
	field.text_submitted.connect(_submit)
	playfield.get_node("%Exit").pressed.connect(_leave)
	var submit_button: Button = playfield.get_node("%Submit")
	submit_button.pressed.connect(_send)
	PixelUI.primary(submit_button)
	if touch:
		Flashcard.configure_touch_field(field)
		var slot: VBoxContainer = playfield.get_node("%KeyboardSlot")
		slot.show()
		var keyboard := Flashcard.make_touch_keyboard(field)
		# Keep the keyboard usable while leaving room for the playfield on
		# short landscape phones. It still uses the shared keyboard actions.
		for row in keyboard.get_children():
			for key in row.get_children():
				key.custom_minimum_size.y = 27
		slot.add_child(keyboard)
	else:
		field.grab_focus()
	_fit_playfield()
	running = true
	# Container layout settles before the first timer tick spawns a lantern.
	spawn_wait = 0.0
	timer = Timer.new()
	timer.wait_time = 0.05
	timer.timeout.connect(_tick)
	field.add_child(timer)
	last_tick = Time.get_ticks_msec()
	timer.start()
	_refresh()

func _fit_playfield() -> void:
	if not is_instance_valid(playfield) or not playfield.is_inside_tree():
		return
	# The host centers its legacy 640x360 interface. Map the actual viewport
	# back to its local space; native containers handle all child layout.
	var viewport_rect := playfield.get_viewport_rect()
	var inverse: Transform2D = game.ui.get_global_transform_with_canvas().affine_inverse()
	var bounds: Rect2 = inverse * viewport_rect
	if playfield.position != bounds.position:
		playfield.position = bounds.position
	if playfield.size != bounds.size:
		playfield.size = bounds.size

func _lane_x(lane: int) -> float:
	return arena.size.x * (float(lane) + 0.5) / 3.0

func _ground_y() -> float:
	return maxf(25.0, arena.size.y - 28.0)

func _falling_word() -> String:
	if deck.is_empty():
		deck = pool.duplicate()
		deck.shuffle()
	var candidates := deck.filter(func(w): return not active.any(func(item): return item.word == w) and not reveals.any(func(item): return item.word == w))
	if candidates.is_empty():
		return ""
	# Avoid immediate repetition when another learned word is available.
	if candidates.size() > 1:
		candidates.erase(last_word)
	var word: String = candidates.back()
	deck.erase(word)
	last_word = word
	return word

func _spawn_falling() -> void:
	if lives <= 0 or active.size() >= 3 or arena.size.y < 70:
		return
	var lane := -1
	for i in range(3):
		if not active.any(func(item): return item.lane == i):
			lane = i
			break
	if lane < 0:
		return
	var word := _falling_word()
	if word.is_empty():
		return
	var node := Control.new()
	node.position = Vector2(_lane_x(lane),25)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(node)
	node.draw.connect(_paint_small.bind(node))
	var hanzi := Label.new()
	hanzi.text = word
	hanzi.position = Vector2(-34,-8)
	hanzi.size = Vector2(68,28)
	hanzi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hanzi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hanzi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hanzi.add_theme_font_override("font",FONT)
	hanzi.add_theme_color_override("font_color",Color("#fff4cb"))
	hanzi.add_theme_font_size_override("font_size",mini(20,int(64.0/maxi(1,word.length()))))
	node.add_child(hanzi)
	var pinyin := Label.new()
	pinyin.text = String(game.book.words[word][0])
	pinyin.position = Vector2(-35,-19)
	pinyin.size = Vector2(70,13)
	pinyin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pinyin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pinyin.add_theme_font_override("font",FONT)
	var pinyin_size := 9
	while pinyin_size > 6 and FONT.get_string_size(pinyin.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pinyin_size).x > 70:
		pinyin_size -= 1
	pinyin.add_theme_font_size_override("font_size",pinyin_size)
	pinyin.add_theme_color_override("font_color",Color("#ffe0a6"))
	node.add_child(pinyin)
	active.append({"word":word,"node":node,"label":hanzi,"pinyin":pinyin,"lane":lane,"speed":SPEEDS[speed_index % SPEEDS.size()]})
	speed_index += 1

func _paint_small(node: Control) -> void:
	for y in range(-19,20,2):
		var w := 34-int(pow(absf(y)/19,3)*9)
		node.draw_rect(Rect2(-w,y,w*2,2),Color("#b23840") if y%10 else Color("#912939"))
	for y in [-23,20]:
		node.draw_rect(Rect2(-20,y,40,3),game.GOLD)
	for x in [-3,0,3]:
		node.draw_rect(Rect2(x,23,1,4),game.GOLD)

func _tick_falling(delta: float) -> void:
	_fit_playfield()
	for i in range(reveals.size()-1,-1,-1):
		var item: Dictionary = reveals[i]
		item.left = maxf(0,float(item.left)-delta)
		item.node.position = Vector2(_lane_x(item.lane),_ground_y())
		item.node.modulate.a = minf(1,float(item.left)/0.45)
		if item.left <= 0:
			item.node.queue_free()
			reveals.remove_at(i)
	if lives <= 0:
		if reveals.is_empty():
			_finish()
		return
	for i in range(active.size()-1,-1,-1):
		var item: Dictionary = active[i]
		item.node.position.x = _lane_x(item.lane)
		# A shorter phone playfield must still allow more response time
		# than the previous 101px desktop / scaled touch track.
		var speed_scale := clampf((_ground_y()-25.0)/145.0,0.1,1.0)
		item.node.position.y += float(item.speed)*delta*speed_scale
		if item.node.position.y >= _ground_y():
			item.node.position.y = _ground_y()
			_remove(i,false)
			if lives <= 0:
				break
	spawn_wait -= delta
	if lives > 0 and spawn_wait <= 0 and active.size() < 3:
		_spawn_falling()
		spawn_wait = 1.75
	_refresh()

func _miss_falling(item: Dictionary) -> void:
	lives = maxi(0,lives-1)
	if not missed.has(item.word):
		missed.append(item.word)
	var node: Control = item.node
	node.position.y = _ground_y()
	item.pinyin.hide()
	var label: Label = item.label
	label.text = String(game.book.words[item.word][1])
	label.position = Vector2(-32,-19)
	label.size = Vector2(64,39)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",10 if label.text.length() < 25 else 8)
	# Very long definitions may need more width than the Hanzi lantern body.
	if label.text.length() > 24:
		label.position.x = -58
		label.size.x = 116
		label.add_theme_stylebox_override("normal",PixelUI.card())
		label.add_theme_font_size_override("font_size",10)
		label.size.y = maxf(39,label.get_minimum_size().y)
		label.position.y = 20-label.size.y
	item.left = REVEAL_TIME
	reveals.append(item)
	_refresh()
	if lives == 0:
		field.editable = false
		playfield.get_node("%Submit").disabled = true
		for other in active:
			other.node.queue_free()
		active.clear()

func _save_best() -> void:
	if timed and score > best_score:
		best_score = score
		game.book.file.set_value("practice",BEST_KEY,best_score)
		game.book.save()

func _load_definitions() -> void:
	if not definitions.is_empty():
		return
	var data = DialogueData.document("curriculum_act1")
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
	if timed:
		_spawn_falling()
		return
	if deck.is_empty() or not active.is_empty():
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
	node.position = Vector2(320.0,110.0 if touch else 156.0)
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
		_tick_falling(delta)
		return
	if active.is_empty() and deck.is_empty():
		_finish()
		return
	_refresh()

func _refresh() -> void:
	if timed and is_instance_valid(score_label) and score_label.is_inside_tree() and is_instance_valid(hearts):
		score_label.text = "Score: %d" % score
		for i in range(hearts.get_child_count()):
			hearts.get_child(i).modulate = Color.WHITE if i < lives else Color("#45363b")
		hearts.tooltip_text = "%d of %d lives" % [lives,MAX_LIVES]
		if lives == 0:
			status.text = "Game over"
		elif feedback_left <= 0.0:
			status.text = "Type any visible meaning before it reaches the line."
		return
	if is_instance_valid(status) and feedback_left <= 0.0:
		status.text = "%d lit  ·  %d missed" % [hits,missed.size()]

func _send() -> void:
	if running and is_instance_valid(field):
		_submit(field.text)

func _submit(value: String) -> void:
	if not running or (timed and lives <= 0) or active.is_empty() or value.strip_edges().is_empty():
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
	else:
		_refresh()

func _remove(index: int, correct: bool) -> void:
	var item: Dictionary = active.pop_at(index)
	if timed and not correct:
		_miss_falling(item)
		return
	if is_instance_valid(item.node):
		item.node.queue_free()
	if correct:
		hits += 1
		if timed:
			score += POINTS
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
	_save_best()
	_stop()
	back.call()

func _finish() -> void:
	_stop()
	_save_best()
	game._clear()
	if timed and count > 0:
		game._panel(Rect2(119,24,402,312),false)
		game._label("GAME OVER",Rect2(135,48,370,26),16,game.GOLD)
		game._label("Final score",Rect2(135,87,370,24),14,game.MINT)
		game._label(str(score),Rect2(135,112,370,50),32,game.GOLD)
		game._label("Personal best: %d" % best_score,Rect2(135,170,370,28),14)
		if not missed.is_empty():
			game._button("Review missed lanterns",Rect2(185,207,270,32),_correction.bind(0))
		game._button("Retry",Rect2(160,267,150,36),start.bind(true),true)
		game._button("Exit",Rect2(330,267,150,36),back)
		return
	game._panel(Rect2(119,24,402,312),false)
	game._back(Vector2(134,297),back)
	game._label("LANTERNS LIT",Rect2(135,50,370,24),14,game.MINT)
	game._label("%d / %d" % [hits,count],Rect2(135,80,370,46),28,game.GOLD)
	if count == 0:
		game._label("Learn some words before playing.",Rect2(145,145,350,32),14)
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

