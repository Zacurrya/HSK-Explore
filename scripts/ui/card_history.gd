extends RefCounted
## Only remember visible text. Re-reading a card never runs a game callback.
const ICON := preload("res://assets/art/ui/back_arrow.png")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
var pages: Array[Array] = []
var active := false
var reader: PanelContainer
var current: Control
var focus: Control
var index := 0
var saved_caret := 0
var selection := Vector2i(-1,-1)

const Back := preload("res://scenes/ui/card_back.tscn")
const Content := preload("res://scenes/ui/card_content.tscn")

static func arrow(handler:Callable, description:="Back", _learning_card:=false) -> Button:
	var button:Button = Back.instantiate()
	_bind(button,handler,description)
	return button

static func _bind(button:Button,handler:Callable,description:String) -> void:
	button.name=description
	button.accessibility_name="Back"
	button.accessibility_description=description
	button.tooltip_text=description
	button.pressed.connect(handler)
	button.show()

static func style_existing(button:Button,description:="Back") -> void:
	button.theme=preload("res://assets/art/ui/card_back_theme.tres")
	button.text=""
	button.icon=ICON
	button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	button.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	button.accessibility_name=description
	button.tooltip_text=description
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND

func attach(ui:Control,panel:Control,footer:HBoxContainer=null) -> void:
	active=true
	if pages.is_empty():return
	if footer!=null:
		_bind(footer.get_node("Back"),_open.bind(ui),"Previous text")
		return
	# Legacy fixed-body panels have no reserved internal footer. Dock to the
	# lower left of their edge, not to a chapter-specific coordinate. Parenting
	# to the panel keeps it attached when the on-screen keyboard raises it.
	var back:=arrow(_open.bind(ui),"Previous text",true)
	panel.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	var right_edge:=maxf(2,46-panel.position.x)
	back.offset_left=right_edge-44
	back.offset_right=right_edge
	back.offset_top=-34
	back.offset_bottom=0

func remember(ui: Control) -> void:
	if not active:
		return
	active = false
	var lines := []
	_collect(ui,lines)
	if lines.is_empty() or (not pages.is_empty() and pages.back()==lines):
		return
	pages.append(lines)
	if pages.size()>32:
		pages.pop_front()

func _collect(node: Node, lines: Array) -> void:
	if node is Button or node is LineEdit or (node is Control and not node.visible):
		return
	if node is Ruby:
		var hanzi := ""
		var sounds := PackedStringArray()
		for column in node.get_children():
			sounds.append(column.get_child(0).text)
			hanzi += column.get_child(1).text
		var reading := " ".join(sounds).strip_edges()
		if not reading.is_empty():
			lines.append([reading,Color.WHITE,11])
		lines.append([hanzi,Color("#ffd189"),18])
	elif node is RichTextLabel:
		lines.append([node.get_parsed_text(),node.get_theme_color("default_color"),12])
	elif node is Label and not node.text.is_empty():
		lines.append([node.text,node.get_theme_color("font_color"),12])
	else:
		for child in node.get_children():
			_collect(child,lines)

func _open(ui: Control) -> void:
	current = ui
	focus = ui.get_viewport().gui_get_focus_owner()
	if focus is Button and focus.name=="Previous text":
		for field in ui.find_children("*","LineEdit",true,false):
			if field.is_visible_in_tree():
				focus=field
				break
	if focus is LineEdit:
		saved_caret=focus.caret_column
		selection=Vector2i(focus.get_selection_from_column(),focus.get_selection_to_column()) if focus.has_selection() else Vector2i(-1,-1)
	current.hide()
	index = pages.size()
	_turn(-1)

func _turn(step: int) -> void:
	if is_instance_valid(reader):
		reader.hide()
		reader.queue_free()
	index += step
	if index == pages.size():
		current.show()
		if is_instance_valid(focus):
			focus.grab_focus()
			if focus is LineEdit:
				focus.caret_column=saved_caret
				if selection.x>=0:focus.select(selection.x,selection.y)
		return
	var page:=Content.instantiate()
	reader=page
	current.get_parent().add_child(reader)
	page.configure(454)
	for line in pages[index]:
		page.label(line[0],line[2],line[1])
	var previous:Button=page.show_back(_turn.bind(-1),"Earlier")
	previous.disabled=index==0
	page.add_action("Return" if index==pages.size()-1 else "Next",_turn.bind(1),true).grab_focus()
