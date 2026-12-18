extends Control
const Journey := preload("res://scenes/shared/journey.tscn")
const Book := preload("res://scripts/journey/word_book.gd")
const Catalog := preload("res://scripts/journey/scene_preview_catalog.gd")
const Traveller := preload("res://scripts/characters/traveller.gd")
const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
@onready var chapter: OptionButton = %Chapter
@onready var area: ItemList = %Area
@onready var play: Button = %Play
@onready var summary: Label = %Summary
var opening := false
var rows: Array
var groups := Catalog.GROUPS + Catalog.DRAFTS
var area_finger := -1
var finger_travel := 0.0

func _ready() -> void:
	var book := Book.new()
	%Avatar.texture = Traveller.headshot(Traveller.player_sheet(book.avatar,book.look))
	%Identity.text = "As "+book.player_name if not book.player_name.is_empty() else "Default traveller"
	for group in groups:
		chapter.add_item(group[0])
	chapter.item_selected.connect(_choose_chapter)
	area.item_selected.connect(_choose_area)
	area.gui_input.connect(_touch_area)
	area.item_activated.connect(func(_index): _start())
	play.pressed.connect(_start)
	%Back.pressed.connect(_back)
	chapter.select(Catalog.last_chapter)
	_choose_chapter(Catalog.last_chapter)
	if not Catalog.notice.is_empty():
		summary.text = Catalog.notice
		Catalog.notice = ""
	chapter.grab_focus()

func _choose_chapter(index: int) -> void:
	var saved_area := Catalog.last_area if index==Catalog.last_chapter else 0
	Catalog.last_chapter = index
	area.clear()
	rows = groups[index][1]
	for entry in rows:
		area.add_item(entry[0])
	area.select(clampi(saved_area,0,area.item_count-1))
	_choose_area(area.get_selected_items()[0])

func _choose_area(index: int) -> void:
	Catalog.last_area = index
	summary.text = rows[index][0] + ("\nStory chapter preview. Story save stays untouched." if rows[index][1]=="campaign_preview" else ("\nPlayable draft. Story save stays untouched." if rows[index][1]=="draft" else "\nStart at the usual entrance."))
	_reveal_area(index)

func _reveal_area(index: int) -> void:
	# ItemList calculates row bounds after laying out a changed chapter.
	await get_tree().process_frame
	if not is_inside_tree() or Catalog.last_area!=index or index>=area.item_count or area_finger>=0:
		return
	var scroll := area.get_v_scroll_bar()
	var cell := area.get_item_rect(index)
	if cell.position.y<scroll.value:
		scroll.value = cell.position.y
	elif cell.end.y>scroll.value+scroll.page:
		scroll.value = cell.end.y-scroll.page

func _touch_area(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and area_finger<0:
			area_finger = event.index
			finger_travel = 0.0
		elif not event.pressed and area_finger==event.index:
			area_finger = -1
			if finger_travel<7.0:
				var item := area.get_item_at_position(event.position,true)
				if item>=0:
					area.select(item)
					_choose_area(item)
	elif event is InputEventScreenDrag and event.index==area_finger:
		finger_travel += event.relative.length()
		area.get_v_scroll_bar().value -= event.relative.y
		area.accept_event()

func _start() -> void:
	if opening or area.get_selected_items().is_empty():
		return
	opening = true
	var entry: Array = rows[area.get_selected_items()[0]]
	var trip: Node
	if entry[1] in ["draft","campaign_preview"]:
		var scene := load(entry[2]) as PackedScene
		if scene==null:
			opening = false
			summary.text = "This scene isn’t available in this build."
			return
		trip = scene.instantiate()
		trip.from_picker = true
	else:
		trip = Journey.instantiate()
		trip.preview_entry = entry.duplicate()
	var error := get_tree().change_scene_to_node(trip)
	if error!=OK:
		trip.free()
		opening = false
		summary.text = "This scene did not open."

func _back() -> void:
	if not opening:
		get_tree().change_scene_to_file(MAIN_MENU)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
