extends RefCounted
## Each stop owns its arrival, walking objective and interaction sequence.
var stops: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/jiangnan.json"))
var game
var stage := ""
var data: Dictionary
var active := false

func _init() -> void:
	stops.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/crossings.json")))

func airport(host, id: String) -> void:
	game = host
	active = true
	game._clear()
	game.fade.cross(enter.bind(id))

func start(host) -> void:
	game = host
	active = true
	game.in_lobby = false
	game.phone_delay = -1
	game.art.picked = false
	game.art.cleared = false
	game.art.mounted_bike = -1
	var saved: String = game.book.file.get_value("book","jiangnan","bed")
	enter(saved if stops.has(saved) else "bed",true)

func enter(id: String, restoring := false) -> void:
	var previous_stop := stage
	stage = id
	data = stops[id]
	var a = game.art
	a.room = data.area
	a.day.stage = stage
	a.day.exits = data.get("exits",[])
	a.mounted_bike = 0 if a.room=="day_cycle" else -1
	a.day.npc = data.get("npc",[])
	a.day.walking = false
	a.day.direction = 1
	if data.has("stopper"):
		a.day.local_at = Vector2(data.stopper+148,244)
	a.day.started = a.elapsed
	a.day.pose = ""
	a.day.expression = 0
	if id!="together" or restoring:
		a.day.follow = Vector2(477,220)
	game.current = {"source":"J-"+id,"room":data.room,"objective":data.objective,"x":data.target[0],"y":data.target[1]}
	var spawn: Array = data.get("arrivals",{}).get(previous_stop,data.get("spawn",[]))
	if not spawn.is_empty():
		a.feet = Vector2(spawn[0],spawn[1])
	if a.room.begins_with("day_suzhou_") and a.room!="day_suzhou_station":
		a.day.follow = a.feet + Vector2(-42,3)
	elif restoring and id!="bed":
		var p: Array = stops[previous(id)].target
		a.feet = Vector2(p[0],p[1])
	if game.stop==game.book.route.stops.size() and id!="bed":
		if is_instance_valid(game.rain_audio):
			game.rain_audio.stop()
		var music := "maglev" if a.room=="day_train" else "arrival"
		if a.room=="day_cycle":
			music = "riverside"
		elif a.room in ["day_express","day_suzhou_station","day_canal","day_suzhou_pond","day_suzhou_garden","day_suzhou_market"]:
			music = "canal"
		if not game.music.playing or not game.music.stream.resource_path.ends_with("canal_letters.ogg" if music=="canal" else music+"_loop.wav"):
			game._music(music)
	if id in ["wake","lift"]:
		a.hotel.guest = null
	if id=="wake":
		a.face = 0
	if game.stop==game.book.route.stops.size():
		a.picked = id not in ["bed","wake","train","west_train","express"]
		game.book.file.set_value("book","jiangnan",stage)
	game.book.save()
	run(data.get("intro",[]),0,hud)

func previous(id: String) -> String:
	for key in stops:
		if stops[key].next==id:
			return key
	return "bed"

func hud() -> void:
	game._hud()
	var a = game.art
	a.encounters = []
	a.marker_y = game.current.y
	a.story_npc = stage in ["bridge","together","lobby"] or data.has("npc")
	if stage=="together":
		game.current.x = a.day.follow.x
		game.current.y = a.day.follow.y
		a.marker = a.day.follow.x
		a.marker_y = a.day.follow.y
	game._update_interaction()

func tick(delta: float) -> void:
	var a = game.art
	if data.has("stopper") and a.feet.x>=data.stopper:
		interact()
	elif stage=="together" or (a.room.begins_with("day_suzhou_") and a.room!="day_suzhou_station"):
		var destination: Vector2 = a.feet
		var before: Vector2 = a.day.follow
		a.day.follow = before.move_toward(destination,minf(delta*145,maxf(0,before.distance_to(destination)-43)))
		a.day.walking = before!=a.day.follow
		if a.day.walking:
			a.day.direction = 3 if destination.x>before.x else 1
		if stage=="together":
			game.current.x = a.day.follow.x
			game.current.y = a.day.follow.y
			a.marker = game.current.x
			a.marker_y = game.current.y

func near_exit() -> String:
	for gate in data.get("exits",[]):
		if game.art.feet.distance_to(Vector2(gate.x,gate.y))<32:
			return gate.to
	return ""

func interact() -> void:
	var exit := near_exit()
	if exit!="":
		game._before_exit(_transition.bind(exit))
		return
	game._clear()
	var a = game.art
	if data.has("stopper"):
		a.face = 3
		a.day.approaching = true
		var tween: Tween = game.create_tween()
		tween.tween_property(a.day,"local_at",Vector2(a.feet.x+48,a.feet.y-10),0.65)
		await tween.finished
		a.day.approaching = false
	elif stage in ["gate","platform","rail","west"]:
		Sound.play("gate")
	if data.get("exits",[]).size()>0 and stage!="together":
		if game.book.file.get_value("visited_suzhou",stage,false):
			game._note(data.host,data.repeat,hud)
		else:
			run(data.get("beats",[]),0,func():
				game.book.file.set_value("visited_suzhou",stage,true)
				game.book.save()
				hud()
			)
		return
	run(data.get("beats",[]),0,advance)

func advance() -> void:
	var id: String = data.next
	if not stops.has(id) or stops[id].area!=data.area:
		game._before_exit(_transition.bind(id))
	else:
		_transition(id)

func _transition(id: String) -> void:
	game._clear()
	if id in ["immigration","information"]:
		active = false
		game.art.day.stage = ""
		game.art.day.npc = []
		game.stop += 1
		game.fade.cross(game._enter)
		return
	if stops[id].area==data.area and id!="wake":
		enter(id)
	else:
		game.fade.cross(enter.bind(id),0.75 if id=="wake" else 0.28)

func run(beats: Array, index: int, done: Callable) -> void:
	if index==beats.size():
		done.call()
		return
	var beat: Array = beats[index]
	var next := run.bind(beats,index+1,done)
	var a = game.art
	match beat[0]:
		"sleep":
			game._clear()
			game.fade.cross(func(): a.day.pose = "asleep",0.45)
			await game.get_tree().create_timer(1.55).timeout
			next.call()
		"dream":
			game._clear()
			await game.fade.cross(func():
				a.room = "day_dream"
				a.day.pose = "walk"
				a.day.started = a.elapsed
				if is_instance_valid(game.rain_audio):
					game.rain_audio.stop()
				game.music.stream = preload("res://assets/audio/music/canal_letters.ogg")
				game.music.volume_db = -10
				game.music.play()
			,0.65)
			next.call()
		"face":
			a.day.pose = "face"
			a.day.expression = int(beat[1])
			game._note("LIN TAO",beat[2],next)
		"ride":
			a.day.pose = "bike" if beat[1]==0 else "moped"
			a.day.started = a.elapsed
			game._note("LIN TAO",beat[2],next)
		"chapter":
			game._note("CHAPTER 3",beat[1],next)
		"thought": game._note("",beat[1],next,"Continue",game.THOUGHT,beat[2] if beat.size()>2 else [])
		"say": game._note(beat[1],beat[2],next)
		"message": game._tao_message(beat[1],next)
		"words": game._queue_vocab(beat.slice(1),0,next)
		"blank": game._fill_blank(beat[1],beat.slice(2),next)
		"recall": game._recall(beat[1],beat[2],next)
		"order": game._bag_response_order(beat[1],beat[2],beat[3],next)
		"line":
			game._clear()
			game._panel(Rect2(105,171,430,166))
			game._label(beat[1],Rect2(119,177,402,18),12,game.MINT)
			var sentence: Dictionary = game.book.understood(beat[2])
			game._ruby(sentence.line,Rect2(125,198,380,48),21,12,sentence.reading)
			game._listen(sentence.line,Rect2(481,206,30,26),true)
			game._label(beat[3],Rect2(115,248,410,18),11,game.MINT)
			game._label(beat[4],Rect2(115,269,410,26),13)
			game._button("Continue",Rect2(427,302,92,25),next,true)
