extends Control
const PixelUI := preload("res://scripts/ui/pixel_ui.gd")
## The same booklet is used for enrolment and inspection. Local size 488×210.
const Traveller := preload("res://scripts/characters/traveller.gd")
const COVER := preload("res://assets/art/ui/passport_cover.png")
const PAGES := preload("res://assets/art/ui/passport_open.png")
const INK := Color("#263553")
const TEAL := Color("#346669")
var photo := TextureRect.new()
var holder: Label
var cover := TextureRect.new()
var pages := TextureRect.new()
var hand := TextureRect.new()

func _ready() -> void:
	size = PAGES.get_size()
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	pages.texture = PAGES
	add_child(pages)
	var heading := _print(pages,"PASSPORT    /    护照",Rect2(12,8,223,23),14,INK)
	heading.name = "BookTitle"
	_print(pages,"SHANGHAI    ·    ENTRY",Rect2(132,53,100,21),9,TEAL)
	_print(pages,"PVG",Rect2(132,76,100,27),18,INK)
	_print(pages,"TRAVELLER",Rect2(131,110,100,22),11,TEAL)
	photo.position = Vector2(27,52)
	photo.size = Vector2(96,96)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pages.add_child(photo)
	holder = _print(pages,"",Rect2(13,153,222,28),16,INK)
	holder.clip_text = true
	cover.texture = COVER
	cover.position = Vector2(244,0)
	add_child(cover)
	_print(cover,"PASSPORT",Rect2(0,20,244,38),21,Color("#ffda8d"))
	hand.texture = preload("res://assets/art/props/officer_hand.png")
	hand.position = Vector2(409,-53)
	add_child(hand)
	hand.hide()

func _print(parent: Control, value: String, rect: Rect2, points: int, colour: Color) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",colour)
	parent.add_child(label)
	return label

func identity(sheet: Texture2D, value: String, facing := 0, full_body := false) -> void:
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if full_body else TextureRect.STRETCH_SCALE
	photo.texture = Traveller.headshot(sheet,facing,full_body)
	holder.text = value
	holder.add_theme_font_size_override("font_size",12 if value.length()>12 else 16)

func opened() -> void:
	cover.hide()
	pages.show()

func closed() -> void:
	pages.hide()
	cover.show()
	cover.scale.x = 1

func unfold(officer := false) -> void:
	closed()
	if officer:
		_print(pages,"IMMIGRATION    /    边检",Rect2(250,8,230,23),13,INK)
		_print(pages,"PUDONG",Rect2(253,65,223,32),21,TEAL)
		_print(pages,"上海浦东国际机场",Rect2(253,99,223,25),15,TEAL)
		hand.show()
	var flip := create_tween()
	flip.tween_interval(.24)
	if officer:
		flip.tween_property(hand,"position:x",298,.26)
	flip.tween_property(cover,"scale:x",.01,.20)
	if officer:
		flip.parallel().tween_property(hand,"position:x",219,.2)
	flip.tween_callback(opened)
	pages.pivot_offset = Vector2(244,105)
	pages.scale.x = .5
	flip.tween_property(pages,"scale:x",1.0,.21)
	if officer:
		flip.parallel().tween_property(hand,"position:x",38,.21)
		flip.tween_property(hand,"position:y",-108,.25)
	await flip.finished
	hand.hide()

static func paper_style(focused: bool, dark := false) -> StyleBoxTexture:
	var fill := Color("#713249") if dark else Color("#fff5dc")
	var edge := Color("#cb852f") if focused else (Color("#542436") if dark else Color("#8da699"))
	return PixelUI.frame(fill,edge,4,2 if focused else 1)

static func style_button(button: Button, dark := false) -> void:
	for state in ["normal","hover","focus","pressed"]:
		button.add_theme_stylebox_override(state,paper_style(state!="normal",dark))
		button.add_theme_color_override("font_"+("" if state=="normal" else state+"_")+"color",Color("#fff5dc") if dark else INK)
	button.add_theme_font_size_override("font_size",12)

func suzhou() -> void:
	pages.get_node("BookTitle").text = "TRAVEL STAMP BOOK"
	_print(pages,"NATIONWIDE JOURNEY",Rect2(253,9,224,22),14,INK)
	_print(pages,"Shanghai   →   Suzhou",Rect2(253,50,224,22),14,TEAL)
	_print(pages,"JIANGSU   •   CANALS AT DUSK",Rect2(253,76,224,20),11,INK)
	_print(pages,"COMPLETE",Rect2(253,96,224,24),16,Color("#ac3932"))
	_print(pages,"Not a travel document",Rect2(253,139,224,19),12,INK)
	_print(pages,"Forbidden City  ·  Beijing",Rect2(253,163,224,19),12,TEAL)
