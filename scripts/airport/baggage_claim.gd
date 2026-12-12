extends Node2D
## Baggage hall after the information desk; reinforces location words with both translations.
const PLAYER_SCRIPT=preload("res://scripts/player_controller.gd")
const FLOOR_TILESET=preload("res://assets/tilesets/airport_arrival_tileset.tres")
const SHEET=preload("res://assets/tilesets/airport_arrival_tilesheet.png")
const ARRIVAL_MUSIC="res://assets/audio/music/music_arrival_loop.wav"
const WORLD=Vector2(640,360)
var player: CharacterBody2D
var bags:Array[Sprite2D]=[]
var status:Label
var lesson:PanelContainer
var elapsed:=0.0
var complete:=false
var asked:=false

func _ready() -> void:
	_create_floor(); queue_redraw(); _create_props(); _create_player(); _create_hud(); _create_recall(); _create_bags(); _play_music()

func _process(delta:float) -> void:
	elapsed+=delta
	for i in range(bags.size()):
		var phase=elapsed*0.35+float(i)*TAU/float(bags.size())
		bags[i].position=Vector2(150.0+fposmod(phase*55.0,340.0),150.0 if sin(phase)>0 else 218.0)
		bags[i].z_index=2 if sin(phase)>0 else 0
	if complete or lesson.visible:return
	status.text="Find your orange suitcase on the carousel. Walk with WASD / arrows; press E near a bag." if asked else "The attendant pointed you here. Press E to review ‘there’ before collecting your bag."

func _draw() -> void:
	draw_rect(Rect2(0,0,WORLD.x,70),Color("#35445a")); draw_rect(Rect2(0,66,WORLD.x,6),Color("#d9a65e"))
	for x in range(12,640,80):
		draw_rect(Rect2(x,10,64,45),Color("#7192a8")); draw_rect(Rect2(x+4,14,56,37),Color("#b4c9c1"))
	for x in range(20,620,48): draw_rect(Rect2(x,294,24,3),Color("#d9a65e"))

func _create_floor() -> void:
	var map:=TileMapLayer.new(); map.tile_set=FLOOR_TILESET; map.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; map.z_index=-5; add_child(map)
	for y in range(12):
		for x in range(20): map.set_cell(Vector2i(x,y),0,Vector2i(0,0))

func _sprite(region:Rect2,pos:Vector2,scale_value:float,z:int=0)->Sprite2D:
	var s:=Sprite2D.new(); s.texture=SHEET; s.region_enabled=true; s.region_rect=region; s.position=pos; s.scale=Vector2.ONE*scale_value; s.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST; s.z_index=z; add_child(s); return s

func _create_props() -> void:
	_sprite(Rect2(160,64,32,32),Vector2(320,182),2.0,1)
	_sprite(Rect2(192,64,32,32),Vector2(70,280),1.2,1)
	_sprite(Rect2(224,64,32,32),Vector2(576,280),1.0,1)
	var label:=Label.new(); label.text="行李提取  ·  BAGGAGE CLAIM"; label.position=Vector2(230,82); label.add_theme_font_size_override("font_size",12); label.add_theme_color_override("font_color",Color("#fff2d3")); add_child(label)

func _create_player() -> void:
	player=CharacterBody2D.new(); player.set_script(PLAYER_SCRIPT); player.position=Vector2(320,310)
	var c:=CollisionShape2D.new(); var sh:=CircleShape2D.new(); sh.radius=7; c.shape=sh; player.add_child(c); add_child(player)

func _create_hud() -> void:
	var layer:=CanvasLayer.new(); add_child(layer)
	var header:=Label.new(); header.text="OBJECTIVE  ·  COLLECT YOUR SUITCASE"; header.position=Vector2(14,10); header.add_theme_font_size_override("font_size",12); header.add_theme_color_override("font_color",Color("#fff2d3")); layer.add_child(header)
	status:=Label.new(); status.anchor_left=0.5; status.anchor_right=0.5; status.anchor_top=1; status.anchor_bottom=1; status.offset_left=-300; status.offset_right=300; status.offset_top=-30; status.offset_bottom=-8; status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; status.add_theme_font_size_override("font_size",11); status.add_theme_color_override("font_color",Color("#fff2d3")); layer.add_child(status)

func _create_recall() -> void:
	var layer:=CanvasLayer.new(); layer.layer=3; add_child(layer)
	lesson=PanelContainer.new(); lesson.anchor_left=.24; lesson.anchor_right=.76; lesson.anchor_top=.24; lesson.anchor_bottom=.76; lesson.add_theme_stylebox_override("panel",_panel_style()); layer.add_child(lesson)
	var body:=VBoxContainer.new(); body.add_theme_constant_override("separation",6); lesson.add_child(body)
	var q:=Label.new(); q.text="Quick check\n\nThe attendant pointed towards the door and said 那儿 (nàr). What does 那儿 mean?"; q.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; q.add_theme_font_size_override("font_size",14); q.add_theme_color_override("font_color",Color("#fff2d3")); body.add_child(q)
	var literal:=Label.new(); literal.text="Literal: that place"; literal.add_theme_font_size_override("font_size",11); literal.add_theme_color_override("font_color",Color("#c9d4de")); body.add_child(literal)
	var inferred:=Label.new(); inferred.text="Natural: there"; inferred.add_theme_font_size_override("font_size",12); inferred.add_theme_color_override("font_color",Color("#f0ce83")); body.add_child(inferred)
	for choice in [{"text":"There","correct":true},{"text":"Here","correct":false},{"text":"Thank you","correct":false}]:
		var b:=Button.new(); b.text=choice.text; b.pressed.connect(func():
			if choice.correct:
				asked=true; lesson.hide()
			else: q.text="Not quite. 那儿 (nàr) literally means ‘that place’; in natural English, ‘there’. Try again."
		); body.add_child(b)

func _create_bags() -> void:
	var regions=[Rect2(192,64,32,32),Rect2(0,96,32,32),Rect2(32,96,32,32),Rect2(64,96,32,32)]
	for i in range(4): bags.append(_sprite(regions[i],Vector2(170+i*80,150),1.0,3))

func _unhandled_key_input(event:InputEvent)->void:
	if lesson.visible or complete or not asked or not event is InputEventKey:return
	var k:=event as InputEventKey
	if not k.pressed or k.echo or k.keycode not in [KEY_E,KEY_SPACE,KEY_ENTER]:return
	for i in range(bags.size()):
		if player.global_position.distance_to(bags[i].global_position)<44:
			if i==2:
				complete=true; status.text="You found your suitcase! 行李找到了。"; _show_complete()
			else: status.text="Not yours — check the orange suitcase."
			return

func _show_complete() -> void:
	var overlay:=CanvasLayer.new(); overlay.layer=4; add_child(overlay)
	var panel:=PanelContainer.new(); panel.anchor_left=.2; panel.anchor_right=.8; panel.anchor_top=.38; panel.anchor_bottom=.65; panel.add_theme_stylebox_override("panel",_panel_style()); overlay.add_child(panel)
	var body:=VBoxContainer.new(); panel.add_child(body)
	var title:=Label.new(); title.text="BAG COLLECTED  ·  行李找到了"; title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size",18); body.add_child(title)
	var next:=Button.new(); next.text="CONTINUE"; next.pressed.connect(func():get_tree().change_scene_to_file("res://scenes/transit/count_bags.tscn")); body.add_child(next)

func _play_music()->void:
	if not ResourceLoader.exists(ARRIVAL_MUSIC): return
	var m:=AudioStreamPlayer.new(); m.stream=load(ARRIVAL_MUSIC); m.volume_db=-12; m.finished.connect(func():m.play()); add_child(m); m.play()
func _panel_style()->StyleBoxFlat:
	var s:=StyleBoxFlat.new(); s.bg_color=Color(.10,.16,.23,.97); s.border_color=Color("#e0b86c"); s.set_border_width_all(2); return s
