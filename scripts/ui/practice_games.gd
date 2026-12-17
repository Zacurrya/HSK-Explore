extends PanelContainer
## Two optional recognition games. The deck is a snapshot, never a WordBook writer.
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const Speech := preload("res://scripts/ui/pronunciation_library.gd")
enum Phase { MENU, PAIRS, MISMATCH, PAIRED, LISTEN, ORDER, RESULT }

@onready var stops := %Stops.get_children()
@onready var meanings := %Meanings.get_children()
var phase := Phase.MENU
var close: Callable
var vocabulary := {}
var route: Array = []
var tickets: Array = []
var matched: Array = []
var turns := 0
var left := -1
var right := -1
var picks: Array = []
var clips: Array = []
var next_clip := -1
var reading := false

func _ready() -> void:
	%Pairs.pressed.connect(_start.bind(false))
	%Echo.pressed.connect(_start.bind(true))
	%Back.pressed.connect(_back)
	%Action.pressed.connect(_advance)
	%Replay.pressed.connect(_replay)
	%Read.pressed.connect(_toggle_reading)
	%Voice.finished.connect(_play_next)
	for i in stops.size():
		stops[i].pressed.connect(_stop_pressed.bind(i))
		meanings[i].pressed.connect(_meaning_pressed.bind(i))

func open(book, return_to_book: Callable) -> void:
	close = return_to_book
	for word in book.records:
		# Never infer a known compound from its parts. Only present complete readings.
		if book.words.has(word) and Ruby.SYLLABLES.has(word):
			vocabulary[word] = book.words[word]
	_menu()

func _menu() -> void:
	%Voice.stop()
	next_clip = -1
	phase = Phase.MENU
	%Heading.text = "Practice games"
	%Score.text = "No timer"
	%Back.text = "Practice"
	%Menu.show()
	%Board.hide()
	%Replay.hide()
	%Read.hide()
	%Action.hide()
	var locked := _deal().size() < 2
	%Pairs.disabled = locked
	%Echo.disabled = locked
	%Prompt.text = "Learn two words with different meanings to unlock these games." if locked else "Play with words from your book. Scores stay in this round."
	(%Back if locked else %Pairs).grab_focus()

func _back() -> void:
	if phase == Phase.MENU:
		close.call()
	else:
		_menu()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		var button := get_viewport().gui_get_focus_owner() as Button
		if button and is_ancestor_of(button) and not button.disabled:
			get_viewport().set_input_as_handled()
			button.pressed.emit()

func _deal() -> Array:
	var pool := vocabulary.keys()
	pool.shuffle()
	var seen := {}
	var dealt := []
	for word in pool:
		var meaning: String = vocabulary[word][1].strip_edges().to_lower()
		if meaning.is_empty() or seen.has(meaning):
			continue
		seen[meaning] = true
		dealt.append(word)
		if dealt.size() == stops.size():
			break
	return dealt

func _start(echo: bool) -> void:
	route = _deal()
	if route.size() < 2:
		_menu()
		return
	tickets = route.duplicate()
	tickets.shuffle()
	%Menu.hide()
	%Board.show()
	%Meanings.show()
	%Back.text = "Games"
	%Heading.text = "Station Echo" if echo else "Ticket Pairs"
	%Action.visible = echo
	for i in stops.size():
		stops[i].visible = i < route.size()
		meanings[i].visible = i < route.size()
	if echo:
		_start_echo()
	else:
		matched.clear()
		turns = 0
		_reset_pair()

func _ticket(button: Button, caption: String, enabled: bool, word := "") -> void:
	for child in button.get_children():
		button.remove_child(child)
		child.queue_free()
	button.disabled = not enabled
	button.text = caption
	button.accessibility_name = caption
	if not word.is_empty():
		button.accessibility_name = vocabulary[word][0] + " " + word
		var ruby := Ruby.new(word,vocabulary[word][0],18,11)
		button.add_child(ruby)
		ruby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for column in ruby.get_children():
			column.alignment = BoxContainer.ALIGNMENT_CENTER

func _stop_pressed(i: int) -> void:
	if phase == Phase.PAIRS and left < 0 and route[i] not in matched:
		left = i
		_pairs()
	elif phase in [Phase.LISTEN,Phase.ORDER]:
		if reading:
			_echo_clues(i)
			_focus_first(meanings)
		else:
			next_clip = -1
			_play(i)

func _meaning_pressed(i: int) -> void:
	if phase == Phase.PAIRS and right < 0 and tickets[i] not in matched:
		right = i
		_pairs()
	elif phase == Phase.ORDER and tickets[i] not in picks:
		picks.append(tickets[i])
		_order()

func _reset_pair() -> void:
	phase = Phase.PAIRS
	left = -1
	right = -1
	%Action.hide()
	%Prompt.text = "Turn over a ticket on each side. Find all the matching pairs."
	_pairs()

func _pairs() -> void:
	if left >= 0 and right >= 0:
		turns += 1
		if route[left] != tickets[right]:
			phase = Phase.MISMATCH
			%Prompt.text = "Not a pair. Mandarin ticket %d means “%s”." % [left+1,vocabulary[route[left]][1]]
			%Action.text = "Turn back"
		else:
			Sound.play("right")
			matched.append(route[left])
			left = -1
			right = -1
			%Prompt.text = "A match! Find another pair."
			if matched.size() == route.size():
				phase = Phase.PAIRED
				# Line up the translations for a final, self-paced read-through.
				tickets = route.duplicate()
				%Prompt.text = "All pairs found! Here they are side by side."
				%Action.text = "Play again"
	var counter := "1 turn" if turns == 1 else "%d turns" % turns
	%Score.text = "%d/%d pairs   ·   %s" % [matched.size(),route.size(),counter]
	for i in route.size():
		var show_word: bool = i == left or route[i] in matched
		var show_meaning: bool = i == right or tickets[i] in matched
		_ticket(stops[i],"" if show_word else "Mandarin  %d" % (i+1),left < 0 and not show_word,route[i] if show_word else "")
		_ticket(meanings[i],vocabulary[tickets[i]][1] if show_meaning else "English  %d" % (i+1),right < 0 and not show_meaning)
	%Action.visible = phase != Phase.PAIRS
	if %Action.visible:
		%Action.grab_focus()
	else:
		_focus_first(meanings if left >= 0 else stops)

func _focus_first(buttons: Array) -> void:
	for button in buttons:
		if button.visible and not button.disabled:
			button.grab_focus()
			return
	%Action.grab_focus()

func _start_echo() -> void:
	phase = Phase.LISTEN
	picks.clear()
	clips.clear()
	var sounds := {}
	# Homophones and missing recordings must not turn audio into a guessing game.
	reading = AudioServer.is_bus_mute(0)
	for word in route:
		var sound := "".join(Ruby.SYLLABLES[word]).to_lower()
		var clip := Speech.clip(word)
		if sounds.has(sound) or not clip:
			reading = true
		sounds[sound] = true
		clips.append(clip)
	%Read.visible = not reading
	%Action.text = "Show meanings"
	%Score.text = "%d stops" % route.size()
	%Meanings.hide()
	_echo_clues()
	%Action.grab_focus()
	if not reading:
		_replay()

func _toggle_reading() -> void:
	reading = not reading
	_echo_clues()
	if not reading:
		_replay()

func _echo_clues(reveal := -1) -> void:
	if reading:
		%Voice.stop()
	%Replay.visible = not reading
	%Read.text = "Use audio" if reading else "Read clues"
	if phase == Phase.LISTEN:
		%Prompt.text = "Remember the words from top to bottom. Then reveal the meanings." if reading else "Listen for the words in order. Tap a stop to hear it again."
	else:
		%Prompt.text = "Choose the meanings in order. Tap any stop for a clue."
	for i in route.size():
		var shown := reading and (phase == Phase.LISTEN or reveal == i)
		_ticket(stops[i],"" if shown else "Stop %d  ·  %s" % [i+1,"Read" if reading else "Listen"],not shown,route[i] if shown else "")

func _replay() -> void:
	next_clip = 0
	_play_next()

func _play_next() -> void:
	if phase in [Phase.LISTEN,Phase.ORDER] and not reading and next_clip >= 0 and next_clip < route.size():
		_play(next_clip)
		next_clip += 1

func _play(i: int) -> void:
	%Voice.stream = clips[i]
	%Voice.play()

func _order() -> void:
	if phase == Phase.LISTEN:
		%Voice.stop()
	phase = Phase.ORDER
	%Meanings.show()
	_echo_clues()
	for i in tickets.size():
		var place := picks.find(tickets[i])
		var prefix := "%d  ·  " % (place+1) if place >= 0 else ""
		_ticket(meanings[i],prefix + vocabulary[tickets[i]][1],place < 0)
	%Score.text = "%d/%d stops" % [picks.size(),route.size()]
	%Action.visible = not picks.is_empty()
	%Action.text = "Check order" if picks.size() == route.size() else "Start over"
	_focus_first(meanings)

func _result() -> void:
	phase = Phase.RESULT
	%Voice.stop()
	%Read.hide()
	%Replay.hide()
	var misses := PackedStringArray()
	for i in route.size():
		if picks[i] != route[i]:
			misses.append(str(i+1))
		_ticket(stops[i],"",false,route[i])
		_ticket(meanings[i],"%d  ·  %s" % [i+1,vocabulary[route[i]][1]],false)
	if misses.is_empty():
		Sound.play("right")
		%Prompt.text = "You got the whole route right!"
	else:
		%Prompt.text = "Correct order below. Check stops " + ", ".join(misses) + "."
	%Score.text = "%d/%d correct" % [route.size()-misses.size(),route.size()]
	%Action.text = "Play again"
	%Action.grab_focus()

func _advance() -> void:
	match phase:
		Phase.MISMATCH:
			_reset_pair()
		Phase.PAIRED,Phase.RESULT:
			_start(phase == Phase.RESULT)
		Phase.LISTEN:
			_order()
		Phase.ORDER:
			if picks.size() == route.size():
				_result()
			else:
				picks.clear()
				_order()
