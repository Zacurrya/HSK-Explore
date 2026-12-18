extends RefCounted
## Selection uses the actual belt sprites. Only the current belt pauses while
## its hit regions are in focus. No colour is saved until a case is picked.
const Suitcase := preload("res://scripts/characters/suitcase_style.gd")
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
const Objective := preload("res://scenes/ui/objective_card.tscn")
var game

func _init(host) -> void:
	game = host

func is_open() -> bool:
	return game.art.claim_phase>=0.0

func open() -> void:
	if is_open() or game.current.get("source","")!="S05" or game.interactions._baggage_reach()==INF:
		return
	if game.book.airport_case_claimed():
		game._collected_suitcase()
		return
	game._clear()
	game.art.claim_phase = game.art.elapsed
	var objective := Objective.instantiate()
	game.ui.add_child(objective)
	objective.place.text = game.current.room
	objective.text = game.airport_encounters.content.suitcase_pick.prompt
	game._back(Vector2(18,310),cancel)
	var items: Array[Button] = []
	for colour in Suitcase.NAMES.size():
		var at: Rect2 = game.art.claim_case_rect(colour)
		at.position.y -= game.art.vertical_scroll()
		var button: Button = game._button("",at.grow(3),choose.bind(colour))
		button.name = "Case%d" % colour
		button.accessibility_name = Suitcase.NAMES[colour]+" suitcase"
		for state in ["normal","hover","pressed","focus"]:
			var active: bool = state!="normal"
			var ink := Color("#ffd879") if active else Color("#d8ecdf8c")
			button.add_theme_stylebox_override(state,PixelUI.frame(Color.TRANSPARENT,ink,4,2 if active else 1))
		items.append(button)
	items.sort_custom(func(a:Button,b:Button):return a.position.x<b.position.x)
	for i in items.size():
		var previous := items[posmod(i-1,items.size())]
		var next := items[posmod(i+1,items.size())]
		items[i].focus_neighbor_left = items[i].get_path_to(previous)
		items[i].focus_previous = items[i].focus_neighbor_left
		items[i].focus_neighbor_right = items[i].get_path_to(next)
		items[i].focus_next = items[i].focus_neighbor_right
		items[i].focus_neighbor_top = items[i].focus_neighbor_left
		items[i].focus_neighbor_bottom = items[i].focus_neighbor_right
	# Start on the nearest case, not the legacy yellow or a fixed answer.
	var local_feet: Vector2 = game.art.feet - Vector2(game.art.scroll(),game.art.vertical_scroll())
	var nearest: Button = items[0]
	for button in items:
		if button.get_rect().get_center().distance_squared_to(local_feet)<nearest.get_rect().get_center().distance_squared_to(local_feet):
			nearest = button
	nearest.grab_focus()

func cancel() -> void:
	if is_open():
		game._hud()

func choose(colour: int) -> void:
	if not is_open() or game.current.source!="S05" or not game.book.claim_airport_case(colour):
		return
	game.art.suitcase_colour = game.book.suitcase_colour
	game._collected_suitcase()

func handle_input(event: InputEvent) -> bool:
	if not is_open():
		return false
	if event.is_action_pressed("ui_cancel"):
		cancel()
		return true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E:
		var focused := game.get_viewport().gui_get_focus_owner() as Button
		if focused!=null and String(focused.name).begins_with("Case"):
			focused.pressed.emit()
		return true
	return false
