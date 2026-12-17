extends Control
## A word finder on the existing bank, never a second way to grade a sentence.
signal picked(word: String)
signal undo
signal check
signal keyboard_toggled(visible: bool)

const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")
@onready var field: LineEdit = $Word
@onready var hint: Label = $Hint
var book
var bank: Array[Button]
var pinyin: bool
var can_check := false
var neutral: StyleBox
var highlight := PixelUI.frame(Color("#225254"),Color("#9ce6d8"),4,2)

func open(records, available: Array[Button], allow_pinyin: bool, touch: bool, resume: bool, complete := false) -> void:
	can_check = complete
	book = records
	bank = available
	pinyin = allow_pinyin
	if bank.is_empty():
		# Keep the key handler alive: Space must never activate focused Check.
		field.hide()
		hint.position.x = 0
		hint.size.x = size.x
		hint.text = "Tap a block to undo" if touch else "Backspace to undo"
		return
	neutral = bank[0].get_theme_stylebox("normal")
	field.placeholder_text = "Type a word" if pinyin else "Type Hanzi"
	field.accessibility_description = ("Pinyin or Hanzi" if pinyin else "Hanzi") + ". Space places the highlighted block."
	field.add_theme_stylebox_override("normal",PixelUI.frame(Color("#10213b"),Color("#627699"),4))
	field.add_theme_stylebox_override("focus",PixelUI.frame(Color.TRANSPARENT,Color("#9ce6d8"),4))
	field.text_changed.connect(_preview)
	if touch:
		field.context_menu_enabled = false
		if pinyin:
			field.gui_input.connect(_tap_field)
			field.text_submitted.connect(_hide_keyboard)
			if resume:
				_open_keyboard()
			else:
				field.placeholder_text = "Tap to type"
	else:
		field.tooltip_text = field.accessibility_description

func _tap_field(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT)) and event.pressed:
		_open_keyboard()

func _open_keyboard() -> void:
	if $KeyboardBed.visible:
		return
	field.placeholder_text = "Type a word"
	if not $KeyboardBed.has_node("TouchKeyboard"):
		$KeyboardBed.add_theme_stylebox_override("panel",PixelUI.card())
		var keyboard := Flashcard.make_touch_keyboard(field,_pick,undo.emit,"Hide")
		$KeyboardBed.add_child(keyboard)
		keyboard.position = Vector2(4,4)
		keyboard.size.x = 624
	$KeyboardBed.show()
	# A tap that raises the card must not reposition the caret at its old x.
	if not field.text.is_empty():
		field.set_deferred("caret_column",field.text.length())
	keyboard_toggled.emit(true)

func _hide_keyboard(_value: String) -> void:
	field.placeholder_text = "Tap to type"
	$KeyboardBed.hide()
	keyboard_toggled.emit(false)

func _matches() -> Array[String]:
	var words: Array = bank.map(func(button): return button.text)
	return SentenceInput.tile_matches(book,field.text,words,pinyin)

func _preview(_value: String) -> void:
	var matches := _matches()
	var empty := field.text.is_empty()
	hint.text = "Space to add"
	if not empty and matches.size()!=1:
		hint.text = "No match" if matches.is_empty() else "Tap a match"
	hint.add_theme_color_override("font_color",Color("#ffce98") if not empty and matches.is_empty() else Color("#9ce6d8"))
	for button in bank:
		var candidate := button.text in matches
		button.modulate.a = 1.0 if empty or candidate else 0.52
		button.add_theme_stylebox_override("normal",highlight if candidate else neutral)

func _pick() -> void:
	if not is_visible_in_tree() or field.has_ime_text():
		return
	var matches := _matches()
	if matches.size()==1:
		picked.emit(matches[0])

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed:
		return
	# Leave composition, candidate navigation and selection to the OS's IME.
	if field.has_ime_text() or event.alt_pressed or event.is_command_or_control_pressed():
		return
	if event.keycode==KEY_SPACE:
		get_viewport().set_input_as_handled()
		if not event.echo:
			_pick()
		return
	if event.keycode==KEY_BACKSPACE and field.text.is_empty():
		get_viewport().set_input_as_handled()
		if not event.echo:
			undo.emit()
		return
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		if can_check and field.text.is_empty() and not event.echo and not get_viewport().gui_get_focus_owner() is Button:
			get_viewport().set_input_as_handled()
			check.emit()
		elif field.has_focus():
			get_viewport().set_input_as_handled()
		return
	if bank.is_empty():
		return
	# The first printable key reaches the LineEdit via the normal GUI pass,
	# without stealing focus from the bank during gamepad/cursor navigation.
	if event.unicode>=32 or event.keycode==KEY_NONE or event.keycode==KEY_BACKSPACE:
		if not field.has_focus():
			field.grab_focus()
		if not field.is_editing():
			field.edit()
	elif field.has_focus() and field.text.is_empty() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		bank.front().grab_focus()
		get_viewport().set_input_as_handled()
