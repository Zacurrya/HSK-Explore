extends Control
## An alternate editor for the same live sentence-builder prompt.
signal submitted(value: String)
signal blocks_requested(draft: String)
signal correction_requested

const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Flashcard := preload("res://scripts/ui/vocab_flashcard.gd")
const HANZI := preload("res://assets/art/ui/fonts/noto_sc.otf")

@onready var field: LineEdit = $Card/Answer
@onready var check: Button = $Card/Check
@onready var hint: Button = $Card/Correction
@onready var mode: Button = $Card/Blocks
@onready var status: Label = $Card/Status

func _ready() -> void:
	$Card.add_theme_stylebox_override("panel",PixelUI.card())
	$KeyboardBed.add_theme_stylebox_override("panel",PixelUI.card())
	PixelUI.primary(check)
	field.add_theme_font_override("font",HANZI)
	field.text_submitted.connect(submitted.emit)
	check.pressed.connect(func(): submitted.emit(field.text))
	mode.pressed.connect(func(): blocks_requested.emit(field.text))
	hint.pressed.connect(correction_requested.emit)

func open(prompt: String, draft: String, pinyin: bool, touch: bool) -> void:
	$Card/Prompt.text = prompt
	field.placeholder_text = "Type pinyin or Hanzi" if pinyin else "Type the sentence in Hanzi"
	field.accessibility_name = "Type the complete Mandarin sentence"
	field.accessibility_description = "Pinyin or Hanzi. Enter to check." if pinyin else "Hanzi only. Enter to check."
	field.text = draft
	field.caret_column = field.text.length()
	if touch and pinyin:
		# This game's keyboard types plain pinyin. It does not ask the phone
		# operating system for a second keyboard or steal focus when tapped.
		Flashcard.configure_touch_field(field)
		position.y = 72
		$KeyboardBed.show()
		var keyboard := Flashcard.make_touch_keyboard(field)
		$KeyboardBed.add_child(keyboard)
		keyboard.position = Vector2(4,4)
		keyboard.size.x = 622
	else:
		# Desktop IME remains native. No custom keypress handler intercepts
		# composition; the LineEdit emits only an ordinary text submission.
		field.grab_focus()
		field.edit()

func show_retry() -> void:
	status.text = "Not quite. Check the whole sentence."
	hint.show()
	if field.focus_mode!=Control.FOCUS_NONE:
		field.grab_focus()
		field.edit()

func show_empty() -> void:
	status.text = "Type the complete sentence first."
	if field.focus_mode!=Control.FOCUS_NONE:
		field.grab_focus()
		field.edit()
