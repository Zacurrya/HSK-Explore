extends RefCounted
## Small raster nine-patches keep the corners on the same grid at any card size.
static var textures := {}
const CARD_FILL := Color("#08090be8")
const CARD_EDGE := Color("#81848e")

static func frame(fill: Color, edge: Color, cut := 5, border := 1) -> StyleBoxTexture:
	var key := [fill,edge,cut,border]
	var side := cut + border + 1
	if not textures.has(key):
		var n := side * 2 + 1
		var image := Image.create(n,n,false,Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var dx := mini(x,n-1-x)
				var dy := mini(y,n-1-y)
				if dx+dy < cut:
					continue
				var rim := mini(dx,dy)<border or dx+dy<cut+border
				image.set_pixel(x,y,edge if rim else fill)
		textures[key] = ImageTexture.create_from_image(image)
	var box := StyleBoxTexture.new()
	box.texture = textures[key]
	box.set_texture_margin_all(side)
	box.set_content_margin_all(border)
	return box

static func card() -> StyleBoxTexture:
	return frame(CARD_FILL,CARD_EDGE,7)

static func primary(button: Button) -> void:
	button.add_theme_font_size_override("font_size",11)
	for state in ["normal","hover","focus","pressed","disabled"]:
		var fill := Color("#ffd189") if state=="normal" else Color("#ffe1ab")
		button.add_theme_stylebox_override(state,frame(fill,Color("#b88046"),4))
		button.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("#14223d"))

## Horizontal answer groups share native keyboard/D-pad focus. The built-in
## ui_accept presses only the focused button (Enter/Space); arrows never grade.
static func focus_choice_row(buttons: Array[Button]) -> void:
	var ready: Array[Button] = buttons.filter(func(button):return button.is_visible_in_tree() and not button.disabled)
	if ready.is_empty():return
	for i in ready.size():
		var button := ready[i]
		button.focus_neighbor_left = button.get_path_to(ready[posmod(i-1,ready.size())])
		button.focus_neighbor_right = button.get_path_to(ready[posmod(i+1,ready.size())])
	ready[0].grab_focus()

static func replay_hint(button: Button) -> void:
	button.accessibility_name = "Replay pronunciation"
	var tip := Label.new()
	tip.text = "Replay"
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip.add_theme_font_size_override("font_size",10)
	var box := frame(Color("#10192cef"),Color("#627699"),3)
	box.set_content_margin_all(4)
	tip.add_theme_stylebox_override("normal",box)
	tip.z_index = 20
	tip.hide()
	button.add_child(tip)
	button.mouse_entered.connect(func():
		tip.reset_size()
		tip.position = Vector2(button.size.x+4,floorf((button.size.y-tip.size.y)/2))
		tip.show()
	)
	button.mouse_exited.connect(tip.hide)
	button.pressed.connect(tip.hide)
