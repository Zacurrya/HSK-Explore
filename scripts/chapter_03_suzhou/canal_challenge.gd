extends Node2D
## A bend has a solid bank on one side and a navigable branch on the other.
const ATLAS := preload("res://assets/art/props/suzhou_old_town.png")
const BOAT := preload("res://assets/art/props/sampan.png")
const FISH := preload("res://assets/art/props/koi.png")
const ARCH := preload("res://assets/art/props/canal_arch.png")
const WILLOW := preload("res://assets/art/props/willow.png")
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
var oar := AudioStreamPlayer.new()

func start(owner_chapter) -> void:
	chapter = owner_chapter
	game = chapter.game
	quiz = chapter.quiz
	data = chapter.data
	add_child(oar)
	oar.stream = preload("res://assets/audio/sfx/suzhou_oar.wav")
	oar.volume_db = -8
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

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _bank(x: int, y: int, width: int) -> void:
	for dx in range(0,width,32):
		draw_texture_rect_region(ATLAS,Rect2(x+dx,y,32,64),Rect2(dx%128,0,32,64))
		draw_texture_rect_region(ATLAS,Rect2(x+dx,y+58,32,10),Rect2(0,160,32,10))

func _draw() -> void:
	if not game:
		return
	for x in range(-128,640,128):
		for y in range(0,360,96):
			draw_texture_rect_region(ATLAS,Rect2(x+int(clock*9)%128,y,128,96),Rect2(0,64,128,96))
	var pan := int(100*travel)
	draw_texture_rect_region(game.art.day.PLATES,Rect2(0,0,640,58),Rect2(60+pan,192,1010,112))
	draw_texture_rect_region(game.art.day.WATERFRONT,Rect2(0,40,640,17),Rect2(0,389,640,17))
	if side!=0:
		_bank(0 if side>0 else 416,54,224)
		for y in range(127,360,64):
			_bank(0,y,224)
			_bank(416,y,224)
		for x in [0,416]:
			draw_texture_rect_region(game.art.day.WATERFRONT,Rect2(x,116,224,31),Rect2(0,384,224,31))
			draw_texture_rect_region(ATLAS,Rect2(x+140,132,64,64),Rect2(320,160,64,64))
			draw_texture_rect_region(ATLAS,Rect2(x+8,144,128,128),Rect2(448,0,160,160))
	else:
		var far := Vector2(468-350*travel,97)
		match subject:
			"船":
				for i in 3:
					draw_texture_rect_region(game.art.PEOPLE,Rect2(far+Vector2(i*28-42,-26),Vector2(24,36)),Rect2(0,i*192,128,192))
				draw_texture_rect(BOAT,Rect2(far+Vector2(-62,2),Vector2(124,30)),false)
			"桥":
				draw_texture(ARCH,far-Vector2(80,45))
			"鱼":
				for i in fish:
					var at := Vector2(380+(i%5)*42,77+floori(i/5.0)*36)
					at += Vector2(6*sin(clock+i),4*cos(clock*2+i))
					draw_texture(FISH,at.round())
	for x in [0,26,59,555,581,612]:
		draw_texture(WILLOW,Vector2(x,-23+int(8*sin(x))))
	var turn := minf(1,travel*3)
	var center := Vector2(320+side*440*travel*travel,159-70*turn) if side else Vector2(193+travel*545,150)
	center.y += roundf(sin(clock*3)*2)
	var angle := side*.19*sin(travel*PI*2)
	draw_set_transform(center.round(),angle)
	var face := 2 if side and travel<.25 else (1 if side<0 else 3)
	var heading := -1 if face==1 else 1
	draw_texture_rect_region(game.art.traveller,Rect2(-15,-47,34,51),Rect2(face*64,0,64,96))
	draw_texture_rect_region(game.art.day.TAO,Rect2(38*heading-18,-49,36,54),Rect2(face*128,0,128,192))
	draw_texture_rect_region(game.art.PEOPLE,Rect2(-38*heading-18,-50,36,54),Rect2(128,384,128,192))
	draw_texture(BOAT,Vector2(-83,-9))
	draw_set_transform(center+Vector2(-46*heading,7),heading*(-.6+sin(clock*4)*.28))
	draw_texture_rect_region(ATLAS,Rect2(-3,-16,6,57),Rect2(0,160,6,57))
