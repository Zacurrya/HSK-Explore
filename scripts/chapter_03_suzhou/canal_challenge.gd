extends Node2D
## A bend has a solid bank on one side and a navigable branch on the other.
const KoiSwim := preload("res://scripts/chapter_03_suzhou/koi_swim.gd")
const LEG := 174.0
const RIVER_CENTRE := 197.0
const NUMBERS := ["一","两","三","四","五","六","七","八","九"]
var chapter
var game
var quiz
var data: Dictionary
var clock := 0.0
var side := -1
var travel := 0.0
var travelled := 0.0
var _crossings := PackedFloat32Array()
var subject := ""
var fish := 0
@onready var oar := $BoatOar as AudioStreamPlayer

func start(owner_chapter) -> void:
	chapter = owner_chapter
	game = chapter.game
	quiz = chapter.quiz
	data = chapter.data
	hulls.dress(game.art.traveller,game.art.day.TAO,game.art.PEOPLE)
	_crossings = hulls.bridge_columns()
	_bend(0)

func _bend(i: int) -> void:
	if i==4:
		side = 0
		subject = "船"
		chapter.run("people",chapter.run.bind("look",_observe.bind(0)))
		return
	side = [-1,1][i] if i<2 else [-1,1].pick_random()
	if i<2:
		var lesson: Array = data.left if i==0 else data.right
		game.chapter.run(lesson,0,_steer.bind(i))
	elif i==2:
		chapter.run("choice",_steer.bind(i))
	else:
		_steer(i)

func _steer(i: int) -> void:
	var word := "左" if side<0 else "右"
	var clue := []
	if i>=2:
		var sentence: Dictionary = game.book.understood(data.choice.back()[2])
		clue = [sentence.line,sentence.reading]
	quiz.ask([word],word,"Type the Mandarin direction: left or right, following the boatman’s marker.",clue,_row.bind(_bend.bind(i+1)),true)
	if i>=2:
		_voice(clue[0])

func _voice(text: String) -> void:
	chapter.Lessons.speech(game,text,Rect2(490,244,30,26))

func _observe(i: int) -> void:
	var objects := ["船","桥","鱼"]
	if i==objects.size():
		chapter.run("count",_count.bind(0))
		return
	subject = objects[i]
	fish = 1 if subject=="鱼" else 0
	game._queue_vocab([subject],0,_identify.bind(i))

func _identify(i: int) -> void:
	var line: Dictionary = game.book.understood(data.look.back()[2])
	quiz.ask([subject],subject,"Type only the Mandarin noun for what you can see from the boat.",[line.line,line.reading],_row.bind(_observe.bind(i+1)))
	_voice(line.line)

func _count(i: int) -> void:
	if i==3:
		chapter.land()
		return
	var pool := NUMBERS.filter(func(w): return game.book.records.has(w) and game.book.words.has(w))
	if pool.is_empty() or not game.book.records.has("条") or not game.book.records.has("鱼"):
		# Restore the actual counter lesson rather than inventing a number.
		chapter.run("count",_count.bind(i))
		return
	if pool.size()>1:
		pool.erase(NUMBERS[fish-1])
	var word: String = pool.pick_random()
	fish = NUMBERS.find(word)+1
	var line: Dictionary = game.book.understood(data.count.back()[2])
	quiz.ask([word,"条","鱼"],word,"Type the number + measure word + fish in Mandarin.",[line.line,line.reading],_row.bind(_count.bind(i+1)))
	_voice(line.line)

func _row(next: Callable) -> void:
	game._clear()
	oar.play()
	var tween := create_tween()
	tween.tween_property(self,"travel",1.0,1.65).set_trans(Tween.TRANS_SINE)
	await tween.finished
	travelled += LEG
	travel = 0
	next.call()

@onready var hulls := $CanalHullStage as SubViewport

func _scroll() -> float:
	return travelled + LEG * travel

func _clearance() -> float:
	var room := 1.0
	for crossing in _crossings:
		room = minf(room,clampf((absf(crossing - (_scroll()+312.0)) - 102.0) / 75.0,0.0,1.0))
	return room

func _center() -> Vector2:
	var turn := sin(travel*PI) * side * _clearance()
	return Vector2(312.0 + 45.0*turn, RIVER_CENTRE-15.0+19.0*turn+1.5*sin(clock*3)).round()

func _angle() -> float:
	return side*.20*sin(travel*PI*2)*_clearance()

func _far() -> Vector2:
	return Vector2(476-185*travel,127+5.0*sin(clock))

func _process(delta: float) -> void:
	clock += delta
	if not game:
		return
	var scroll := _scroll()
	$Environment/Reach.position.x = -roundf(scroll)
	# One continuous daylight bank. Wrapping a short strip used to jump
	# the distant roofs backwards twice during the actual ride.
	var bank := $Environment/Skyline as Sprite2D
	bank.position.x = -roundf(minf(scroll*.17,bank.texture.get_width()-640.0))
	$BoatmanSignal.visible = side != 0 and travel <= .001
	$BoatmanSignal.scale.x = -1.0 if side<0 else 1.0
	hulls.set_heading(1 if side<0 else 3)
	hulls.track(_center(),_angle(),_far(),side==0 and subject=="船",clock,scroll)
	queue_redraw()

func _draw() -> void:
	if not game:
		return
	if travel > .01:
		var bow := _center()
		for ripple in 5:
			var x := bow.x - 68.0 - ripple*14.0
			var spread := 4.0 + 2.0*ripple
			var drift := roundf(2*sin(clock*4+ripple*.7))
			var foam := Color(.56,.87,.79,.46-ripple*.07)
			for edge: int in [-1,1]:
				var y := bow.y + 23.0 + spread*edge + drift
				draw_line(Vector2(x,y),Vector2(x+9,y-2*edge),foam,1.0)
	if side==0 and subject=="鱼":
		for i in fish:
			var at := Vector2(405+(i%5)*34,146+floori(i/5.0)*32)
			at += Vector2(6*sin(clock+i),3*cos(clock*2+i))
			KoiSwim.paint(self,at,clock,i,cos(clock+i)>=0.0)
	# Rail, seats, riders, oar and bridge now resolve in the same 3D depth pass.
	draw_texture(hulls.get_texture(),Vector2.ZERO)
