extends Control
## Compact avatar builder. Reads a 4-direction, 4-frame 32x48 sprite atlas.

const NEXT_SCENE := "res://scenes/airport/information_desk.tscn"
const SHEET_PATH := "res://assets/art/characters/traveller_character_sheet.png"
const SKIN := [Color("#e6b58c"), Color("#c98d68"), Color("#f0c9a7"), Color("#9f684f")]
const HAIR := [Color("#493b3b"), Color("#242b35"), Color("#9a7048"), Color("#c2a06c")]
const TOPS := [Color("#7192a8"), Color("#bf665c"), Color("#77a181"), Color("#877c9c"), Color("#e0b86c")]
const BOTTOMS := [Color("#435d78"), Color("#35445a"), Color("#9b694d")]
var picks := {"skin":0,"hair":0,"top":0,"bottom":0}
var preview: TextureRect
var source_sheet: Texture2D

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(SHEET_PATH):
		source_sheet = load(SHEET_PATH) as Texture2D
	_build()
	_refresh_preview()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#29384d")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	root.add_theme_constant_override("margin_left", 32)
	root.add_theme_constant_override("margin_right", 32)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_bottom", 18)
	add_child(root)
	var title := Label.new()
	title.text = "MAKE YOUR TRAVELLER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#f2d9a0"))
	root.add_child(title)
	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 24)
	root.add_child(content)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(220, 240)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color("#40556c"), Color("#d9a65e")))
	content.add_child(panel)
	var centre := CenterContainer.new()
	panel.add_child(centre)
	preview = TextureRect.new()
	preview.custom_minimum_size = Vector2(128, 192)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	centre.add_child(preview)
	var options := VBoxContainer.new()
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_theme_constant_override("separation", 8)
	content.add_child(options)
	_add_picker(options, "SKIN", "skin", ["Warm","Tan","Light","Deep"])
	_add_picker(options, "HAIR", "hair", ["Brown","Black","Light brown","Blonde"])
	_add_picker(options, "TOP", "top", ["Blue","Red","Green","Lilac","Gold"])
	_add_picker(options, "TROUSERS", "bottom", ["Navy","Charcoal","Brown"])
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(footer)
	var note := Label.new()
	note.text = "You can change your look later."
	note.add_theme_font_size_override("font_size", 11)
	note.add_theme_color_override("font_color", Color("#c9d4de"))
	footer.add_child(note)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var start := Button.new()
	start.text = "LET'S GO  →"
	start.custom_minimum_size = Vector2(142, 36)
	start.add_theme_stylebox_override("normal", _style(Color("#f2d9a0"), Color("#9b694d")))
	start.add_theme_color_override("font_color", Color("#202b40"))
	start.pressed.connect(_continue)
	footer.add_child(start)

func _add_picker(parent: VBoxContainer, heading: String, key: String, choices: Array) -> void:
	var label := Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color("#d9a65e"))
	parent.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)
	for i in range(choices.size()):
		var b := Button.new()
		b.text = str(choices[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 31
		b.add_theme_font_size_override("font_size", 10)
		b.add_theme_stylebox_override("normal", _style(Color("#425d76"), Color("#617d94")))
		b.add_theme_color_override("font_color", Color("#f4ebd8"))
		b.pressed.connect(func(): picks[key] = i; _refresh_preview())
		row.add_child(b)

func _refresh_preview() -> void:
	if source_sheet == null:
		var fallback := Image.create(32, 48, false, Image.FORMAT_RGBA8)
		fallback.fill(Color(0,0,0,0))
		for x in range(10,22): fallback.set_pixel(x, 4, Color("#493b3b"))
		for y in range(6,17):
			for x in range(9,23): fallback.set_pixel(x,y,Color("#e6b58c"))
		for y in range(17,34):
			for x in range(7,25): fallback.set_pixel(x,y,TOPS[picks.top])
		for y in range(34,46):
			for x in range(8,13): fallback.set_pixel(x,y,BOTTOMS[picks.bottom])
			for x in range(19,24): fallback.set_pixel(x,y,BOTTOMS[picks.bottom])
		var fallback_texture := ImageTexture.create_from_image(fallback)
		preview.texture = fallback_texture
		preview.modulate = Color.WHITE
		return
	var image := source_sheet.get_image()
	if image == null or image.get_width() < 128 or image.get_height() < 192:
		push_warning("Traveller sheet must be 128x192 (4 frames x 4 directions, 32x48 each). Using fallback.")
		source_sheet = null
		_refresh_preview()
		return
	var frame := image.get_region(Rect2i(0, 0, 32, 48))
	# Palette swaps target broad colour families from the source sprite, preserving outlines.
	for y in range(frame.get_height()):
		for x in range(frame.get_width()):
			var c := frame.get_pixel(x,y)
			if c.a < 0.1: continue
			if c.r > 0.62 and c.g > 0.30 and c.b < 0.62:
				frame.set_pixel(x,y,SKIN[picks.skin])
			elif c.r < 0.30 and c.g < 0.30 and c.b < 0.38:
				frame.set_pixel(x,y,HAIR[picks.hair])
			elif c.b > c.r * 1.05 and c.b > c.g * 0.95 and c.r < 0.65:
				frame.set_pixel(x,y,TOPS[picks.top])
			elif c.b > c.r * 1.05 and c.b > c.g * 0.95 and c.r < 0.45:
				frame.set_pixel(x,y,BOTTOMS[picks.bottom])
	frame.resize(64,96,Image.INTERPOLATE_NEAREST)
	preview.texture = ImageTexture.create_from_image(frame)
	preview.modulate = Color.WHITE

func _continue() -> void:
	var save := ConfigFile.new()
	for key in picks: save.set_value("avatar", key, picks[key])
	save.save("user://avatar.cfg")
	get_tree().change_scene_to_file(NEXT_SCENE)

func _style(fill: Color, outline: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = outline
	s.set_border_width_all(2)
	s.set_corner_radius_all(0)
	return s
