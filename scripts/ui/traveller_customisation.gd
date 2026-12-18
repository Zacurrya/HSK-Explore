extends RefCounted
## traveller customisation; session owns persistent state and scene lifecycle.
var game
const Traveller := preload("res://scripts/characters/traveller.gd")
const SuitcaseRow := preload("res://scenes/ui/suitcase_picker_row.tscn")
const Suitcase := preload("res://scripts/characters/suitcase_style.gd")
const WardrobePicker := preload("res://scenes/ui/traveller_wardrobe_picker.tscn")
const Passport := preload("res://scripts/ui/passport.gd")
const COLORS := [
	["Porcelain","Peach","Honey","Amber","Espresso"],
	["Brown","Teal","Green","Blue","Hazel"],
	[],
	["Black","Chestnut","Copper","Blond","Silver","Violet"]
]
const OPTIONS := [Traveller.SKINS, Traveller.EYES, Traveller.STYLES, Traveller.HAIR, Traveller.SHIRTS, Traveller.SHAPES, Traveller.ARCHES, Traveller.GLASSES, Traveller.BAGS]
const INK := Color("#17223a")
const WARDROBE_SLOTS := [4,7,8]
var wardrobe_view := false
var facing := 0
var picker: Control
var suitcase_row: Control

func _init(host) -> void:
	game = host

func _footwell(dim := false) -> void:
	var shot = game._picture(preload("res://assets/art/cinematics/arrival/cabin_footwell.png"),Vector2.ZERO)
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.size = Vector2(640,360)
	if dim:
		shot.modulate = Color("#807c88")

func _bag() -> void:
	game._clear()
	_footwell()
	var curtain = ColorRect.new()
	curtain.color = Color.BLACK
	curtain.size = Vector2(640,360)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.z_index = 20
	game.ui.add_child(curtain)
	game.create_tween().tween_property(curtain,"modulate:a",0.0,0.45)
	game._panel(Rect2(96,249,448,86))
	game._label(game.book.route.arrival_steps.bag,Rect2(108,255,424,28),13,game.THOUGHT)
	game._button("Open bag",Rect2(249,291,142,32),_take_passport,true)

func _take_passport() -> void:
	game._clear()
	_footwell(true)
	Sound.play("page")
	game.passport = Passport.new()
	game.ui.add_child(game.passport)
	game.passport.position = Vector2(-46,54)
	game.passport.closed()
	Passport.style_button(game._button("Open passport",Rect2(247,278,146,28),_open_passport,true),true)

func _open_passport() -> void:
	game.ui.get_child(-1).hide()
	Sound.play("page")
	game.create_tween().tween_property(game.passport,"position:x",76,.35)
	await game.passport.unfold()
	_select()

func _booklet() -> void:
	game._clear()
	_footwell(true)
	game.passport = Passport.new()
	game.ui.add_child(game.passport)
	game.passport.position = Vector2(76,49)
	game.passport.opened()

func _select() -> void:
	_booklet()
	game.passport.identity(Traveller.player_sheet(game.book.avatar,game.draft),game.draft_name)
	game._label("Choose your traveller",Rect2(326,55,225,25),14,INK)
	for i in 4:
		var b = game._button(["Indigo","Coral","Sunflower","Custom"][i],Rect2(338+(i%2)*102,89+int(i/2)*76,96,72),_edit.bind(i),i==game.book.avatar)
		Passport.style_button(b)
		b.icon = Traveller.headshot(Traveller.player_sheet(i,game.draft))
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		if i==3:
			var shader = Shader.new()
			shader.code = "shader_type canvas_item; void fragment(){float gray=dot(COLOR.rgb,vec3(.3,.6,.1));COLOR.rgb=vec3(gray);}"
			var mat = ShaderMaterial.new()
			mat.shader = shader
			b.material = mat
			var badge = Label.new()
			badge.text = "?"
			badge.position = Vector2(42,12)
			badge.add_theme_font_size_override("font_size",20)
			badge.add_theme_constant_override("outline_size",4)
			badge.add_theme_color_override("font_outline_color",INK)
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(badge)

func _edit(index: int, wardrobe := false) -> void:
	_booklet()
	suitcase_row = null
	wardrobe_view = wardrobe and index==3
	if not wardrobe_view:
		facing = 0
	while game.draft.size() < OPTIONS.size():
		game.draft.append(0)
	game.selected = index
	game._label(("Travel wardrobe" if wardrobe_view else "Custom traveller") if index==3 else "Traveller details",Rect2(326,54,225,26),14,INK)
	game.name_input = LineEdit.new()
	game.name_input.position = Vector2(116,213)
	game.name_input.add_theme_font_size_override("font_size",12)
	game.name_input.add_theme_stylebox_override("normal",Passport.paper_style(false))
	game.name_input.add_theme_stylebox_override("focus",Passport.paper_style(true))
	game.name_input.add_theme_color_override("font_color",INK)
	game.name_input.add_theme_color_override("font_placeholder_color",Color("#53696a"))
	game.name_input.add_theme_color_override("caret_color",INK)
	game.name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	game.name_input.max_length = 16
	game.name_input.placeholder_text = "Your name"
	game.name_input.text = game.draft_name
	game.name_input.text_changed.connect(func(value): game.draft_name = value)
	game.name_input.text_submitted.connect(func(_value): _confirm())
	game.ui.add_child(game.name_input)
	game.name_input.size = Vector2(164,23)
	if wardrobe_view:
		_wardrobe_picker()
	elif index==3:
		for i in 7:
			var y = 84+i*22
			game._label(["Skin","Eyes","Hair style","Hair colour","Shirt style","Eye shape","Brows"][i],Rect2(325,y,71,29),11,INK)
			Passport.style_button(game._button("‹",Rect2(399,y+4,26,20),_cycle.bind(i,-1)))
			Passport.style_button(game._button("›",Rect2(518,y+4,26,20),_cycle.bind(i,1)))
			var value = Label.new()
			value.name = "Option"+str(i)
			value.position = Vector2(428,y)
			value.size = Vector2(87,29)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			value.add_theme_font_size_override("font_size",12)
			value.add_theme_color_override("font_color",INK)
			game.ui.add_child(value)
	else:
		game._label("Enter your name under the photo.",Rect2(335,97,218,45),14,INK)
		var row := SuitcaseRow.instantiate() as Control
		game.ui.add_child(row)
		row.position = Vector2(326,155)
		_connect_suitcase_row(row)
	Passport.style_button(game._back(Vector2(84,273),_select),true)
	if index==3:
		var tab = game._button("Face & hair" if wardrobe_view else "Wardrobe",Rect2(325,273,98,26),_edit.bind(index,not wardrobe_view))
		Passport.style_button(tab,true)
	Passport.style_button(game._button("Start journey",Rect2(427,273,126,26),_confirm),true)
	_refresh_preview()
	game.name_input.grab_focus()
	game.name_input.select_all()

func _cycle(slot: int, amount: int) -> void:
	game.draft[slot] = posmod(game.draft[slot]+amount,OPTIONS[slot].size())
	_refresh_preview()

func _wardrobe_picker() -> void:
	picker = WardrobePicker.instantiate()
	game.ui.add_child(picker)
	for i in WARDROBE_SLOTS.size():
		var row := picker.get_node("Rows/Option"+str(i))
		Passport.style_button(row.get_node("Previous"))
		Passport.style_button(row.get_node("Next"))
		row.get_node("Previous").pressed.connect(_cycle.bind(WARDROBE_SLOTS[i],-1))
		row.get_node("Next").pressed.connect(_cycle.bind(WARDROBE_SLOTS[i],1))
	_connect_suitcase_row(picker.get_node("Rows/Suitcase"))
	for side in [["Front",0],["Side",3],["Back",2]]:
		var button := picker.get_node("Rows/Direction/"+side[0]) as Button
		Passport.style_button(button)
		button.pressed.connect(_turn.bind(side[1]))

func _connect_suitcase_row(row: Control) -> void:
	suitcase_row = row
	for pair in [["Previous",-1],["Next",1]]:
		var button := row.get_node(pair[0]) as Button
		Passport.style_button(button)
		button.pressed.connect(_cycle_suitcase.bind(pair[1]))

func _cycle_suitcase(amount: int) -> void:
	game.draft_suitcase = posmod(game.draft_suitcase+amount,Suitcase.NAMES.size())
	_refresh_suitcase()

func _refresh_suitcase() -> void:
	if not is_instance_valid(suitcase_row):
		return
	var colour: int = game.draft_suitcase
	suitcase_row.get_node("Selection/Icon").texture = Suitcase.icon(colour)
	suitcase_row.get_node("Selection/Choice").text = Suitcase.NAMES[colour]

func _turn(heading: int) -> void:
	facing = heading
	_refresh_preview()

func _refresh_preview() -> void:
	_refresh_suitcase()
	game.passport.identity(Traveller.player_sheet(game.selected,game.draft),"",facing,wardrobe_view)
	if game.selected!=3:
		return
	if wardrobe_view:
		for i in WARDROBE_SLOTS.size():
			var slot: int = WARDROBE_SLOTS[i]
			picker.get_node("Rows/Option"+str(i)+"/Choice").text = OPTIONS[slot][game.draft[slot]]
	else:
		for i in 7:
			var label = game.ui.get_node("Option"+str(i)) as Label
			label.text = OPTIONS[i][game.draft[i]] if i in [2,4,5,6] else COLORS[i][game.draft[i]]

func _confirm() -> void:
	game.draft_name = game.name_input.text.strip_edges()
	if game.draft_name.is_empty():
		game.name_input.clear()
		game.name_input.placeholder_text = "Please enter your name"
		game.name_input.grab_focus()
		return
	game.book.player_name = game.draft_name
	game.book.look = game.draft.duplicate()
	game.book.suitcase_colour = game.draft_suitcase
	game._clear()
	game.fade.cross(_choose.bind(game.selected,true))

func _choose(index: int, introduction := false) -> void:
	if game.book.file.has_section("road_recaps"):
		game.book.file.erase_section("road_recaps")
	if game.book.file.has_section("visited_suzhou"):
		game.book.file.erase_section("visited_suzhou")
	if game.book.file.has_section("bosses"):
		game.book.file.erase_section("bosses")
	game.book.avatar = index
	game._apply_saved_traveller()
	game.book.file.set_value("book","checked_in",false)
	game.book.file.set_value("book","settled_in",false)
	game.book.file.set_value("book","first_night_complete",false)
	game.book.file.set_value("book","jiangnan","bed")
	Sound.play("page")
	game._enter()
	if introduction and game.current.source=="S02":
		game._bubble_guide()

