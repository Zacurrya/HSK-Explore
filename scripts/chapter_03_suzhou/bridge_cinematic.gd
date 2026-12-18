extends Node2D
## Painted close reveal, then the familiar canal pickup and farewell.
## The four legacy wide-shot layers share the viewport origin; Journey UI is above.
const ROOT := "res://assets/art/cinematics/suzhou/bridge/"
const SALUTE := "res://assets/art/cinematics/suzhou/lin_tao_salute_640.png"
const ALT := preload("res://assets/art/cinematics/suzhou/alternate_salute.png")
const FAREWELL := preload("res://assets/art/cinematics/suzhou/lin_tao_farewell.png")
const HELI := preload("res://assets/art/cinematics/suzhou/canal_helicopter.png")
const WILLOW := preload("res://assets/art/props/willow.png")
const TaoBrows := preload("res://scripts/characters/lin_tao_eyebrows.gd")
const Day := preload("res://scripts/journey/regional_world_renderer.gd")
var game
var chapter
var layers: Array[Node2D] = []
var pack: Array[Texture2D] = []
var clock := 0.0
var river_time := 0.0
var dusk := 0.0
var expression := -1
const ROBE := preload("res://assets/art/cinematics/suzhou/tao_robe.png")
const GRIP := preload("res://assets/art/cinematics/suzhou/tao_grip.png")
var wind := 0.0
var lift := 0.0
var rope := 0.0
var shot := 0:
	set(value):
		shot = value
		if is_node_ready():
			portrait.visible = shot==4
var close_push := 0.0
var helicopter_visible := false
var helicopter_approach := 0.0
var zoom := 0.0
var departure := 0.0
var revealed := false
@onready var portrait = $Portrait
@onready var rotor: AudioStreamPlayer = $Rotor
var salute: Texture2D = ALT

func start(host) -> void:
	chapter = host
	game = host.game
	portrait.hide()
	for file in ["suzhou_canal_background.png","suzhou_river_sheet.png","suzhou_bridge_foreground.png"]:
		if ResourceLoader.exists(ROOT+file):
			pack.append(load(ROOT+file))
	if ResourceLoader.exists(SALUTE):
		salute = load(SALUTE)
	for i in 4:
		var layer := Node2D.new()
		layer.z_index = i
		add_child(layer)
		layers.append(layer)
		layer.draw.connect(_paint.bind(layer,i))
	create_tween().tween_property(self,"dusk",1.0,16.0)

func _process(delta: float) -> void:
	clock += delta
	river_time += delta*(5+wind*3)
	if portrait.visible:
		portrait.sync(clock,close_push,wind,revealed)
	for layer in layers:
		layer.queue_redraw()

func _paint(a: Node2D, index: int) -> void:
	if shot==4:
		return
	if shot in [1,2]:
		if index==0:
			var size := Vector2(640,360)*(1.015+zoom)
			var at := ((Vector2(640,360)-size)/2+Vector2(sin(clock*27),cos(clock*34))).round()
			a.draw_texture_rect(salute if shot==1 else FAREWELL,Rect2(at,size),false)
		return
	var tint := Color.WHITE.lerp(Color("#ffceae"),dusk*.68)
	var frame := int(river_time)%4
	var supplied := pack.size()==3
	match index:
		0:
			if supplied:
				a.draw_texture(pack[0],Vector2.ZERO,tint)
			else:
				a.draw_texture_rect_region(Day.PLATES,Rect2(0,0,640,212),Rect2(0,3,1254,412),tint)
		1:
			if supplied:
				a.draw_texture_rect_region(pack[1],Rect2(0,0,640,360),Rect2(frame*640,0,640,360),tint)
			else:
				for y in range(169,213,2):
					var offset := roundi((2+wind*2)*sin(y+frame*PI/2))
					a.draw_texture_rect_region(Day.PLATES,Rect2(0,y,640,2),Rect2(6+offset,3+y*1.94,1240,4),tint)
			for x in [0,27,596,621]:
				a.draw_set_transform(Vector2(x,-27),wind*.18*sin(clock*8+x))
				a.draw_texture(WILLOW,Vector2.ZERO,tint)
		2:
			a.draw_texture_rect_region(game.art.traveller,Rect2(230,109,64,96),Rect2(192,0,64,96))
			if shot==0:
				var col := 1 if expression<0 else expression%4
				var row := 0 if expression<0 else 4+int(expression/4)
				var y := 109-lift
				var actor_frame := Rect2(346,y,64,96)
				a.draw_texture_rect_region(Day.TAO,actor_frame,Rect2(col*128,row*192,128,192))
				for stroke in TaoBrows.aligned(actor_frame,1 if expression<0 else 0):
					a.draw_rect(stroke,TaoBrows.INK)
				if expression==7:
					var flutter := int(clock*10)%4 if wind>.1 else 0
					a.draw_texture_rect_region(ROBE,Rect2(360,y+49,72,54),Rect2(flutter*72,0,72,54))
				if helicopter_visible:
					var pos := Vector2(397,-60+helicopter_approach*86)
					_helicopter(a,pos,1)
					var ladder_length := maxf(0.0,rope*100-lift)
					for side in [-7,7]:
						a.draw_line(pos+Vector2(side,17),pos+Vector2(side,17+ladder_length),Color("#412531"),2)
					for rung in range(8,int(ladder_length),10):
						a.draw_line(pos+Vector2(-7,17+rung),pos+Vector2(7,17+rung),Color("#412531"),2)
					if rope>=.99:
						a.draw_texture(GRIP,Vector2(376,y+29))
			elif departure<1:
				_helicopter(a,Vector2(375+230*departure,72-72*departure),.65*(1-departure))
		3:
			if supplied:
				a.draw_texture(pack[2],Vector2.ZERO,tint)
			else:
				a.draw_texture_rect_region(Day.WATERFRONT,Rect2(0,174,640,192),Rect2(0,384,640,192),tint)

func _helicopter(a: Node2D, at: Vector2, scale_factor: float) -> void:
	var size := HELI.get_size()*scale_factor
	a.draw_texture_rect(HELI,Rect2(at-size/2,size),false)
	var span := Vector2(68*cos(clock*30),2)*scale_factor
	var axis := at-Vector2(14,22)*scale_factor
	a.draw_line(axis-span,axis+span,Color("#281e36"),2)

func reveal() -> void:
	shot = 4
	expression = 0
	create_tween().tween_property(self,"close_push",1.0,5.0)
	await get_tree().create_timer(.8).timeout
	_line(0)

func _start_rotor() -> void:
	# Play the audible offscreen beat before changing the silhouette.
	var loop := rotor.stream.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length()*loop.mix_rate)
	rotor.stream = loop
	rotor.play()
	var build := create_tween().set_parallel()
	build.tween_property(rotor,"volume_db",-7.0,2.8)
	build.tween_property(game.music,"volume_db",-41.0,1.25)

func _line(index: int) -> void:
	if index>=chapter.data.finale.size():
		_escape()
		return
	if index==1:
		game._clear()
		_start_rotor()
		await get_tree().create_timer(.62).timeout
		revealed = true
		create_tween().tween_property(self,"wind",1.0,1.9).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(.58).timeout
	if index<3:
		expression = [0,3,7][index]
	var beat: Array = chapter.data.finale[index]
	game.chapter.run([beat],0,_line.bind(index+1))
	if rotor.playing:
		game.music.volume_db = -41.0
	if index==2:
		chapter.Lessons.speech(game,"哈哈哈哈！哈哈哈哈哈哈！",Rect2(399,261,34,28))

func _escape() -> void:
	game._clear()
	await game.fade.cross(func(): shot = 0,.3)
	helicopter_visible = true
	var approach := create_tween()
	approach.tween_property(game.music,"volume_db",-44,2.0)
	approach.parallel().tween_property(self,"helicopter_approach",1.0,1.4)
	approach.tween_property(self,"rope",1.0,1.0)
	approach.tween_property(self,"lift",67.0,.75)
	await approach.finished
	shot = 1
	chapter.Lessons.speech(game,"哈哈哈哈！哈哈哈哈哈哈！",Rect2())
	await create_tween().tween_property(self,"zoom",.045,3.4).finished
	shot = 2
	game._clear()
	create_tween().tween_property(self,"zoom",0.0,3.5)
	await get_tree().create_timer(.9).timeout
	var line: Array = chapter.data.farewell
	game._panel(Rect2(108,220,424,133))
	game._ruby(line[0],Rect2(119,224,402,46),22,12,line[1])
	game._label(line[2],Rect2(118,270,404,18),11,game.MINT)
	game._label(line[3],Rect2(118,286,404,25),14)
	chapter.Lessons.speech(game,line[0],Rect2(480,238,30,26))
	game._button("Continue",Rect2(416,317,102,26),_depart,true)

func _depart() -> void:
	game._clear()
	await game.fade.cross(func(): shot = 3,.38)
	var leave := create_tween().set_parallel()
	leave.tween_property(self,"departure",1.0,3.2)
	leave.tween_property(rotor,"volume_db",-58,3.2)
	leave.tween_property(self,"wind",0.0,2.5)
	leave.tween_property(game.music,"volume_db",game.walking_music_db,3.0)
	await leave.finished
	rotor.stop()
	await get_tree().create_timer(.9).timeout
	chapter.finish()


func _exit_tree() -> void:
	if is_instance_valid(rotor) and rotor.playing:
		rotor.stop()
		if is_instance_valid(game) and is_instance_valid(game.music) and not game.is_queued_for_deletion():
			game.music.volume_db = game.walking_music_db
