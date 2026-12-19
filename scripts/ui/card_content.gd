extends PanelContainer
## Shared chrome for the existing card types. Content and callback ownership
## stay with the caller; this scene owns reflow, history slot and action row.
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
@onready var content: VBoxContainer = %Content
@onready var footer: HBoxContainer = %Footer
var bottom := 337.0
var max_body := 256.0

func _ready() -> void:
	var style := PixelUI.card()
	style.set_content_margin_all(8)
	add_theme_stylebox_override("panel",style)
	content.minimum_size_changed.connect(_fit,CONNECT_DEFERRED)
	resized.connect(_align)

func configure(width: float, lower_edge:=337.0) -> void:
	custom_minimum_size.x = width
	bottom = lower_edge
	max_body = bottom - 78.0
	_fit()
	_fit.call_deferred()

func _fit() -> void:
	if not is_inside_tree() or is_queued_for_deletion():return
	var body_height:=minf(content.get_combined_minimum_size().y,max_body)
	if not is_equal_approx(body_height,%Scroll.custom_minimum_size.y):
		%Scroll.custom_minimum_size.y=body_height
	var target:=get_combined_minimum_size()
	if not size.is_equal_approx(target):size=target
	_align()

func _align() -> void:
	position = Vector2(floorf((640.0-size.x)*0.5),bottom-size.y)

func label(value:String,px:int,tint:=Color.WHITE) -> Label:
	var node := Label.new()
	node.text = value
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.add_theme_font_size_override("font_size",px)
	node.add_theme_color_override("font_color",tint)
	content.add_child(node)
	return node

func add_action(caption:String, then:Callable, primary:=false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(82 if primary else 56,24)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size",11)
	if primary: PixelUI.primary(button)
	footer.get_node("Actions" if primary else "Leading").add_child(button)
	button.get_parent().show()
	button.pressed.connect(then)
	return button

func show_back(action:Callable, description:="Back") -> Button:
	var button:Button = footer.get_node("Back")
	button.name = description
	button.accessibility_description = description
	button.tooltip_text = description
	button.show()
	button.pressed.connect(action)
	return button


## The same input row serves single words and whole lines. Its action may be
## an optional hint or a submit command; the caller, not this UI, grades.
func answer_entry(ui:Control,touch:bool,caption:String,description:String,limit:int) -> LineEdit:
	var entry:=preload("res://scenes/ui/recall_entry.tscn").instantiate()
	footer.get_node("Space").hide()
	var actions:HBoxContainer=footer.get_node("Actions")
	actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	actions.add_child(entry)
	var field:LineEdit=entry.get_node("Answer")
	field.max_length=limit
	var command:Button=entry.get_node("Hint")
	command.text=caption
	command.accessibility_name=description
	command.tooltip_text=description
	if caption=="Check":PixelUI.primary(command)
	if touch:
		var keys:=preload("res://scripts/ui/vocab_flashcard.gd")
		keys.configure_touch_field(field)
		var keyboard:=keys.make_touch_keyboard(field)
		ui.add_child(keyboard)
		keyboard.position=Vector2(4,219)
		keyboard.size.x=632
	else:field.grab_focus()
	return field
