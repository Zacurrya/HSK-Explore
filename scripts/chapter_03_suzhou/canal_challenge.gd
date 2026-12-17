extends Node2D
## A bend has a solid bank on one side and a navigable branch on the other.
const ATLAS := preload("res://assets/art/props/suzhou_old_town.png")
const KoiSwim := preload("res://scripts/chapter_03_suzhou/koi_swim.gd")
const ARCH := preload("res://assets/art/props/canal_arch.png")
const NUMBERS := ["一","两","三","四","五","六","七","八","九"]
var chapter
var game
var quiz
var data: Dictionary
var clock := 0.0
var side := -1
var travel := 0.0
var subject := ""
var fish := 0
@onready var oar := $BoatOar as AudioStreamPlayer

func start(owner_chapter) -> void:
	chapter = owner_chapter
	game = chapter.game
	quiz = chapter.quiz
	data = chapter.data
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
	quiz.ask([word],word,"Type the Mandarin direction: left or right, following the open water.",clue,_row.bind(_bend.bind(i+1)),true)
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
	quiz.ask([subject],subject,"Type only the Mandarin noun for the object passing on the far bank.",[line.line,line.reading],_row.bind(_observe.bind(i+1)))
	_voice(line.line)

func _count(i: int) -> void:
	if i==3:
		chapter.land()
		return
	var pool := NUMBERS.filter(func(w): return game.book.records.has(w))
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
	travel = 0
	next.call()

@onready var hulls := $CanalHullStage as SubViewport

func _center() -> Vector2:
	var turn := minf(1,travel*3)
	var center := Vector2(320+side*440*travel*travel,164-72*turn) if side else Vector2(217+travel*545,161)
	center.y += roundf(sin(clock*3)*2)
	return center.round()

func _angle() -> float:
	return side*.19*sin(travel*PI*2)

func _far() -> Vector2:
	return Vector2(439-266*travel,97)

func _process(delta: float) -> void:
	clock += delta
	if game:
		hulls.track(_center(),_angle(),_far(),side==0 and subject=="船",clock)
	queue_redraw()

func _draw() -> void:
	if not game:
		return
	$Environment/Water.position.x = int(clock*9)%128
	$Environment/Skyline.position.x = -roundf(99*travel)
	for j in 22:
		var ripple := get_node("Environment/Ripple"+str(j)) as Sprite2D
		ripple.position.x = -roundf(99*travel)+roundf(4*sin(clock*2+j*.7))-5
	$Environment/Left.visible = side>=0
	$Environment/Right.visible = side<=0
	if side==0:
		var far := _far()
		match subject:
			"船":
				for i in 3:
					draw_texture_rect_region(game.art.PEOPLE,Rect2(far+Vector2(i*28-42,-26),Vector2(24,36)),Rect2(0,i*192,128,192))
			"桥":
				draw_texture(ARCH,far-Vector2(80,45))
			"鱼":
				for i in fish:
					var at := Vector2(288+(i%5)*44,88+floori(i/5.0)*36)
					at += Vector2(6*sin(clock+i),4*cos(clock*2+i))
					KoiSwim.paint(self,at,clock,i,cos(clock+i)>=0.0)
	var center := _center()
	draw_set_transform(center,_angle())
	var face := 1 if side<0 else 3
	var heading := -1 if face==1 else 1
	draw_texture_rect_region(game.art.traveller,Rect2(-15,-47,34,51),Rect2(face*64,0,64,96))
	draw_texture_rect_region(game.art.day.TAO,Rect2(38*heading-18,-49,36,54),Rect2(face*128,0,128,192))
	draw_texture_rect_region(game.art.PEOPLE,Rect2(-38*heading-18,-50,36,54),Rect2(face*128,384,128,192))
	draw_set_transform(Vector2.ZERO)
	draw_texture(hulls.get_texture(),Vector2.ZERO)
	draw_set_transform(center+Vector2(-46*heading,7),heading*(-.6+sin(clock*4)*.28))
	draw_texture_rect_region(ATLAS,Rect2(-3,-16,6,57),Rect2(0,160,6,57))
