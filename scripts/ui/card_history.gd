extends RefCounted
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
## Only remember visible text. Re-reading a card never runs a game callback.
const ICON := preload("res://assets/art/ui/back_arrow.png")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
var pages: Array[Array] = []
var active := false
var reader: PanelContainer
var current: Control
var focus: Control
var index := 0

static func arrow(handler: Callable, description := "Back", learning_card := false) -> Button:
	var button := Button.new()
	button.icon = ICON
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.name = description
	button.tooltip_text = description
	var tooltip_theme := Theme.new()
	tooltip_theme.set_font_size("font_size","TooltipLabel",10)
	button.theme = tooltip_theme
	button.accessibility_name = description
	button.custom_minimum_size = Vector2(32,24)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal","pressed","focus","hover"]:
		var edge := (PixelUI.CARD_EDGE if learning_card else Color("#627699")) if state=="normal" else Color("#ffdc96")
		var style := PixelUI.frame(PixelUI.CARD_FILL if learning_card else Color("#253d60"),edge,4)
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(handler)
	return button

func attach(ui: Control, panel: Control, footer: HBoxContainer = null) -> void:
	active = true
	if pages.is_empty():
		return
	var back := arrow(_open.bind(ui),"Previous text",true)
	if footer != null:
		footer.add_child(back)
		return
	ui.add_child(back)
	var align := func():
		back.position = Vector2(maxf(1,panel.position.x-37),panel.position.y+panel.size.y-27)
	panel.item_rect_changed.connect(align)
	align.call()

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
		return
	reader = PanelContainer.new()
	current.get_parent().add_child(reader)
	var style := PixelUI.card()
	style.set_content_margin_all(12)
	reader.add_theme_stylebox_override("panel",style)
	var stack := VBoxContainer.new()
	reader.add_child(stack)
	for line in pages[index]:
		var label := Label.new()
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 430
		label.size.x = 430
		label.add_theme_color_override("font_color",line[1])
		label.add_theme_font_size_override("font_size",line[2])
		stack.add_child(label)
	var row := HBoxContainer.new()
	stack.add_child(row)
	var previous := arrow(_turn.bind(-1),"Earlier",true)
	row.add_child(previous)
	previous.disabled = index==0
	previous.modulate.a = .35 if previous.disabled else 1.0
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var next := Button.new()
	next.text = "Return" if index==pages.size()-1 else "Next"
	next.custom_minimum_size = Vector2(72,24)
	PixelUI.primary(next)
	next.pressed.connect(_turn.bind(1))
	row.add_child(next)
	next.grab_focus()
	reader.grow_vertical = Control.GROW_DIRECTION_BEGIN
	reader.reset_size()
	reader.position = Vector2(93,336-reader.size.y)
