extends Node2D
## First playable airport arrival area: polite recall, then the attendant points out the bags.
const PLAYER_SCRIPT = preload("res://scripts/player_controller.gd")
const DESK_TILES = preload("res://assets/tilesets/airport_arrival_tileset.tres")
const ATLAS = preload("res://assets/tilesets/airport_arrival_tilesheet.svg")
const BAGGAGE_SCENE := "res://scenes/airport/baggage_claim.tscn"
var player: CharacterBody2D
var lesson: PanelContainer
var prompt: Label
var options: VBoxContainer
var status: Label
var step := 0
var locked := false
var avatar_data := {}

func _ready() -> void:
	var save := ConfigFile.new()
	if save.load("user://avatar.cfg") == OK:
		avatar_data = {
			"skin": int(save.get_value("avatar", "skin", 0)),
			"hair": int(save.get_value("avatar", "hair", 0)),
			"top": int(save.get_value("avatar", "top", 0)),
			"bottom": int(save.get_value("avatar", "bottom", 0))
		}
	_create_world()
	_create_player()
	_create_hud()
	_create_lesson()
	_update_prompt()

func _process(_delta: float) -> void:
	if locked or lesson.visible: return
	if player.global_position.distance_to(Vector2(320, 150)) < 66.0:
		status.text = "Press E to speak with the information desk."
	else:
		status.text = "The information desk is ahead. Walk over to ask for directions."

func _unhandled_key_input(event: InputEvent) -> void:
	if locked or lesson.visible or not event is InputEventKey: return
	var key := event as InputEventKey
	if key.pressed and not key.echo and key.keycode in [KEY_E, KEY_SPACE, KEY_ENTER] and player.global_position.distance_to(Vector2(320,150)) < 66.0:
		lesson.show()
		player.set_physics_process(false)
		_update_prompt()

func _create_world() -> void:
	var floor_layer := TileMapLayer.new()
	floor_layer.tile_set = DESK_TILES
	floor_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for y in range(12):
		for x in range(20):
			var variations := [Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(0,1)]
			floor_layer.set_cell(Vector2i(x,y),0,variations[(x + y * 3) % variations.size()])
	add_child(floor_layer)
	queue_redraw()
	_add_prop(Rect2(440,112,96,64),Vector2(320,150),1.0)
	_add_prop(Rect2(680,112,32,64),Vector2(320,87),1.0)
	_add_prop(Rect2(760,240,80,48),Vector2(560,150),1.0)
	_add_prop(Rect2(375,60,48,48),Vector2(72,150),1.0)
	_add_prop(Rect2(500,180,64,48),Vector2(474,90),1.0)

func _draw() -> void:
	draw_rect(Rect2(0,0,640,68),Color("#35445a"))
	draw_rect(Rect2(0,64,640,6),Color("#d9a65e"))
	for x in range(12,640,80):
		draw_rect(Rect2(x,12,64,44),Color("#7192a8"))
		draw_rect(Rect2(x+4,16,56,36),Color("#b4c9c1"))
	draw_rect(Rect2(500,68,108,4),Color("#d9a65e"))

func _add_prop(region: Rect2, point: Vector2, scale_value: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = ATLAS
	sp.region_enabled = true
	sp.region_rect = region
	sp.position = point
	sp.scale = Vector2.ONE * scale_value
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sp)

func _create_player() -> void:
	player = CharacterBody2D.new()
	player.set_script(PLAYER_SCRIPT)
	player.position = Vector2(320,285)
	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new(); shape.radius = 7
	collision.shape = shape; player.add_child(collision); add_child(player)

func _create_hud() -> void:
	var layer := CanvasLayer.new(); add_child(layer)
	var header := Label.new()
	header.text = "OBJECTIVE  ·  ASK WHERE TO COLLECT YOUR BAG"
	header.position = Vector2(14,10)
	header.add_theme_font_size_override("font_size",11)
	header.add_theme_color_override("font_color",Color("#fff2d3")); layer.add_child(header)
	status = Label.new(); status.anchor_left=0.5; status.anchor_right=0.5; status.anchor_top=1.0; status.anchor_bottom=1.0
	status.offset_left=-300; status.offset_right=300; status.offset_top=-30; status.offset_bottom=-8
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size",12); status.add_theme_color_override("font_color",Color("#fff2d3")); layer.add_child(status)

func _create_lesson() -> void:
	var layer := CanvasLayer.new(); layer.layer=3; add_child(layer)
	var shade := ColorRect.new(); shade.color=Color(0,0,0,0.35); shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); layer.add_child(shade)
	lesson=PanelContainer.new(); lesson.anchor_left=0.13; lesson.anchor_right=0.87; lesson.anchor_top=0.16; lesson.anchor_bottom=0.84
	lesson.add_theme_stylebox_override("panel",_panel_style()); layer.add_child(lesson)
	var margin := MarginContainer.new()
	for side in ["left","right","top","bottom"]: margin.add_theme_constant_override("margin_"+side,12)
	lesson.add_child(margin)
	var body := VBoxContainer.new(); body.add_theme_constant_override("separation",6); margin.add_child(body)
	var speaker := Label.new(); speaker.text="INFORMATION DESK"; speaker.add_theme_font_size_override("font_size",10); speaker.add_theme_color_override("font_color",Color("#e0b86c")); body.add_child(speaker)
	prompt=Label.new(); prompt.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; prompt.add_theme_font_size_override("font_size",14); prompt.add_theme_color_override("font_color",Color("#fff2d3")); body.add_child(prompt)
	options=VBoxContainer.new(); options.add_theme_constant_override("separation",5); body.add_child(options)
	lesson.hide()

func _update_prompt() -> void:
	for n in options.get_children(): n.queue_free()
	if step==0:
		prompt.text="The attendant looks up with a friendly smile.\n\n‘您好！’\n\nHow would you greet her politely?"
		_add_translation("Literal: you (polite) + good","Natural: Hello! (polite)")
		_add_answer("Nín hǎo  ·  您好",func(): _correct("您好", "Good! 您好 is the polite form of hello."))
		_add_answer("Xièxie  ·  谢谢",func(): _wrong("That's ‘thank you’. Try the polite greeting."))
		_add_answer("Zàijiàn  ·  再见",func(): _wrong("That means goodbye. Try the polite greeting."))
	elif step==1:
		prompt.text="She checks the direction on the airport map and smiles.\n\n‘谢谢！’\n\nWhat would you say to thank her?"
		_add_translation("Literal: thank + thank","Natural: Thank you!")
		_add_answer("Xièxie  ·  谢谢",func(): _correct("谢谢", "Exactly — 谢谢 means thank you."))
		_add_answer("Nín hǎo  ·  您好",func(): _wrong("That's the polite hello. What do you say to thank someone?"))
		_add_answer("Bù kèqi  ·  不客气",func(): _wrong("That means ‘you're welcome’. Choose the phrase for thanking her."))
	else:
		prompt.text="She points towards the door on your right.\n\n‘在那儿。’"
		_add_translation("Literal: be at + there","Natural: It's over there.")
		var line := Label.new(); line.text="Zài nàr  ·  在那儿"; line.add_theme_font_size_override("font_size",18); line.add_theme_color_override("font_color",Color("#f0ce83")); options.add_child(line)
		_add_answer("Got it — head to the door →",func(): _finish_lesson())

func _add_translation(literal: String, natural: String) -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel",_translation_style())
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",2)
	card.add_child(stack)
	var literal_label := Label.new()
	literal_label.text = literal
	literal_label.add_theme_font_size_override("font_size",11)
	literal_label.add_theme_color_override("font_color",Color("#c9d4de"))
	stack.add_child(literal_label)
	var natural_label := Label.new()
	natural_label.text = natural
	natural_label.add_theme_font_size_override("font_size",12)
	natural_label.add_theme_color_override("font_color",Color("#f0ce83"))
	stack.add_child(natural_label)
	options.add_child(card)

func _add_answer(text_value: String, callback: Callable) -> void:
	var b := Button.new(); b.text=text_value; b.custom_minimum_size.y=34; b.add_theme_font_size_override("font_size",12)
	b.add_theme_stylebox_override("normal",_button_style()); b.add_theme_color_override("font_color",Color("#202b40")); b.pressed.connect(callback); options.add_child(b)

func _correct(word: String, feedback: String) -> void:
	step += 1 if step < 2 else 0
	prompt.text=feedback+"\n\n"+word
	for n in options.get_children(): n.queue_free()
	var b := Button.new(); b.text="CONTINUE"; b.custom_minimum_size.y=34; b.pressed.connect(_update_prompt); options.add_child(b)

func _wrong(message: String) -> void:
	prompt.text=message

func _finish_lesson() -> void:
	lesson.hide(); locked=false; player.set_physics_process(true)
	status.text="那儿  (nàr) — there. The baggage-claim door is on the right."

func _physics_process(_delta: float) -> void:
	if step < 2 or lesson.visible: return
	if player.global_position.distance_to(Vector2(560,150)) < 48.0:
		get_tree().change_scene_to_file(BAGGAGE_SCENE)

func _panel_style() -> StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=Color(0.10,0.16,0.23,0.97); s.border_color=Color("#e0b86c"); s.set_border_width_all(2); return s
func _button_style() -> StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=Color("#f0ce83"); s.border_color=Color("#9e6d4b"); s.set_border_width_all(2); return s
func _translation_style() -> StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=Color(0.17,0.23,0.31,0.96); s.border_color=Color("#617d94"); s.set_border_width_all(1); return s
