extends VBoxContainer
## Named pair IDs are independent of the order or presentation of the two columns.
signal selected(id: String)
signal attempted(word_id: String, meaning_id: String)

const Chip := preload("res://scenes/ui/matching_chip.tscn")
const Ruby := preload("res://scripts/ui/pinyin_line.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const LINK := Color("#77b8ad")
const INK := Color("#ffd189")
const IDLE := "Drag or select a word, then its meaning."
const ACTIVE := "Choose its meaning."

var words: Dictionary = {}
var meanings: Dictionary = {}
var matched: Array = []
var chosen := ""
var tap_target: Button
var start := Vector2.ZERO
var cursor := Vector2.ZERO
var dragging := false
var touch_index := -1
var complete := false

func _ready() -> void:
	resized.connect(queue_redraw)
	visibility_changed.connect(_cancel_pointer)

func configure(left_rows: Array, right_rows: Array) -> void:
	for item: Dictionary in left_rows:
		var chip := _chip(%Words, item.id)
		var ruby := Ruby.new(item.word, item.reading, 17, 10)
		ruby.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.get_node("Inset").add_child(ruby)
		chip.accessibility_name = "%s, %s" % [item.word, item.reading]
		chip.pressed.connect(_activate.bind(chip))
		words[item.id] = chip
	for item: Dictionary in right_rows:
		var chip := _chip(%Meanings, item.id)
		var caption: Label = chip.get_node("Inset/Meaning")
		caption.text = item.meaning
		caption.show()
		chip.accessibility_name = item.meaning
		chip.pressed.connect(_activate.bind(chip))
		meanings[item.id] = chip
	refresh("", [], IDLE)
	focus_first.call_deferred()

func _chip(column: VBoxContainer, id: String) -> Button:
	var node := Chip.instantiate() as Button
	node.set_meta("pair_id", id)
	column.add_child(node)
	node.resized.connect(queue_redraw)
	return node

func refresh(word_id: String, solved: Array, hint := "", done := false) -> void:
	chosen = word_id
	matched = solved.duplicate()
	complete = done
	%Status.text = hint if not hint.is_empty() else (IDLE if chosen.is_empty() else ACTIVE)
	for id: String in words:
		_paint(words[id], matched.has(id), chosen == id)
	for id: String in meanings:
		_paint(meanings[id], matched.has(id), false)
	queue_redraw()

func _paint(button: Button, linked: bool, active: bool) -> void:
	var rim := LINK if linked else INK if active else Color("#647e97")
	var fill := Color("#183532") if linked else Color("#383528") if active else Color("#1d2939")
	var face: StyleBox = PixelUI.frame(fill,rim,3)
	button.add_theme_stylebox_override("normal",face)
	button.add_theme_stylebox_override("disabled",face)
	button.add_theme_stylebox_override("hover",PixelUI.frame(fill.lightened(.12),rim,3))
	button.add_theme_stylebox_override("pressed",PixelUI.frame(fill.lightened(.20),rim,3))
	button.add_theme_stylebox_override("focus",PixelUI.frame(Color.TRANSPARENT,INK,3))
	button.disabled = linked or complete
	button.accessibility_description = "Matched" if linked else "Selected" if active else ""

func focus_first() -> void:
	if not is_visible_in_tree():return
	for chip: Button in words.values():
		if not chip.disabled:
			chip.grab_focus()
			return

func focus_meaning() -> void:
	for chip: Button in meanings.values():
		if not chip.disabled:
			chip.grab_focus()
			return

func _activate(chip: Button) -> void:
	if chip.disabled or complete:return
	var id: String = chip.get_meta("pair_id")
	if chip.get_parent() == %Words:
		selected.emit(id)
		focus_meaning()
	elif not chosen.is_empty():
		attempted.emit(chosen,id)

func _at(point: Vector2) -> Button:
	for column in [words, meanings]:
		for chip: Button in column.values():
			if not chip.disabled and Rect2(Vector2.ZERO,chip.size).has_point(chip.get_global_transform_with_canvas().affine_inverse() * point):
				return chip
	return null

func _cancel_pointer() -> void:
	tap_target = null
	dragging = false
	touch_index = -1
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or complete:return
	# We handle native finger coordinates directly. Do not process their emulated mouse twin.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1:
			if _pointer_down(event.position):touch_index = event.index
		elif event.index == touch_index:
			_pointer_up(event.position, event.canceled)
	elif event is InputEventScreenDrag and event.index == touch_index:
		_pointer_move(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and touch_index == -1:
		if event.pressed:_pointer_down(event.position)
		else:_pointer_up(event.position)
	elif event is InputEventMouseMotion and touch_index == -1:
		_pointer_move(event.position)

func _pointer_down(point: Vector2) -> bool:
	var chip := _at(point)
	if chip == null:return false
	tap_target = chip
	start = point
	cursor = point
	get_viewport().set_input_as_handled()
	return true

func _pointer_move(point: Vector2) -> void:
	if not is_instance_valid(tap_target):return
	cursor = point
	if tap_target.get_parent() == %Words and start.distance_to(point) >= 7.0:
		dragging = true
	queue_redraw()
	get_viewport().set_input_as_handled()

func _pointer_up(point: Vector2, canceled := false) -> void:
	if not is_instance_valid(tap_target):return
	var source := tap_target
	var target := _at(point)
	var was_drag := dragging or start.distance_to(point) >= 7.0
	_cancel_pointer()
	get_viewport().set_input_as_handled()
	if canceled:return
	if was_drag and source.get_parent() == %Words and is_instance_valid(target) and target.get_parent() == %Meanings:
		var id: String = source.get_meta("pair_id")
		selected.emit(id)
		attempted.emit(id,target.get_meta("pair_id"))
	elif source == target and not was_drag:
		_activate(source)

func _pin(chip: Button, right: bool) -> Vector2:
	var edge := Vector2(chip.size.x if right else 0.0,chip.size.y * 0.5)
	return get_global_transform_with_canvas().affine_inverse() * (chip.get_global_transform_with_canvas() * edge)

func _link(a: Vector2, b: Vector2, tint: Color, live := false) -> void:
	var wing := maxf(0.0,(b.x-a.x)*.42)
	var samples := PackedVector2Array()
	for i in range(13):
		samples.append(a.bezier_interpolate(a+Vector2(wing,0),b-Vector2(wing,0),b,float(i)/12.0))
	draw_polyline(samples,Color("#121c26"),4.0)
	draw_polyline(samples,tint,2.0)
	draw_circle(a,3.0,tint)
	if not live:draw_circle(b,3.0,tint)

func _draw() -> void:
	for id: String in matched:
		if words.has(id) and meanings.has(id):_link(_pin(words[id],true),_pin(meanings[id],false), LINK)
	if dragging and is_instance_valid(tap_target):
		var local := get_global_transform_with_canvas().affine_inverse() * cursor
		_link(_pin(tap_target,true),local,INK,true)
	elif words.has(chosen):
		draw_circle(_pin(words[chosen],true),3.0,INK)
