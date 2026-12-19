extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## A scored story challenge. Ordinary recall and the word book remain independent.
const PASS_STARS := 3
const STAR := [
	"    #    ",
	"    #    ",
	"   ###   ",
	"#########",
	" ####### ",
	"  #####  ",
	"  #####  ",
	" ### ### ",
	" #     # "
]
var bosses: Dictionary = DialogueData.document("checkpoints")
var objects: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/object_words.json"))
var game
var boss: Dictionary
var rounds: Array
var score := 0
var index := 0
var building := false
var object_word := ""

func prepare(host) -> void:
	game = host
	boss = bosses.get(game.current.source,{}).duplicate(true)
	if game.book.file.get_value("bosses",game.current.source,false):
		boss = {}
	if not boss.is_empty():
		var actor = game.art.locations.dialogue_node("boss."+game.current.source)
		if actor != null:
			var at: Vector2 = game.art.locations.dialogue_position(actor)
			boss.at = [at.x,at.y]
			boss.source = game.current.source
			boss.native_actor = true
			if actor.get_meta("authored_checkpoint_sprite",false):
				game.current.x=at.x
				game.current.y=at.y
			else:
				game.art.locations.set_actor_sheet(actor,preload("res://scripts/characters/traveller.gd").sheet(3,boss.look),42)
	game.art.boss = boss

func nearby_object() -> void:
	var a = game.art
	object_word = ""
	a.discovery = Vector2.ZERO
	if is_instance_valid(a.locations) and a.locations.has_object_bubble(a.room):
		var bubble = a.locations.nearby_object_bubble(a.room,a.feet)
		if bubble != null:
			object_word = bubble.vocabulary_word
			a.discovery = a.locations.dialogue_position(bubble)
		return
	var closest := 42.0
	for spot in objects.get(a.room,[]):
		var distance: float = a.feet.distance_to(Vector2(spot[1],spot[3]))
		if distance<closest:
			closest = distance
			object_word = spot[0]
			a.discovery = Vector2(spot[1],spot[2])

func frame_card() -> void:
	# Keep the speaker visible below the lobby card or beside the boarding cards.
	match game.art.room:
		"hotel_lobby": game.ui.position.y = -130
		"day_rail", "S08": game.ui.position.x = -44
	var meter := Panel.new()
	meter.name = "BossStars"
	meter.add_theme_stylebox_override("panel",game.PixelUI.card())
	meter.position = Vector2(501,9)-game.ui.position
	meter.size = Vector2(130,30)
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.accessibility_name = "%d stars earned. %d sentences left." % [score,rounds.size()-index]
	game.ui.add_child(meter)
	meter.draw.connect(_draw_stars.bind(meter))

func _draw_stars(meter: Panel) -> void:
	for i in rounds.size():
		var color := Color("#ffcf62") if i<score else Color("#718095")
		for y in STAR.size():
			for x in STAR[y].length():
				if STAR[y][x]=="#":
					meter.draw_rect(Rect2(8+i*24+x*2,6+y*2,2,2),color)
		# Keep earned stars grouped. Mark spent attempts from the right.
		if i>=rounds.size()-(index-score):
			meter.draw_rect(Rect2(8+i*24,14,18,2),Color("#ff9380"))

func begin() -> void:
	# Ordinary routes already rehearsed all five sentences. Repair an old
	# save one model at a time rather than front-loading a whole word list.
	var beats: Array = []
	var queued := []
	for i in boss.rounds.size():
		var question: Array = boss.rounds[i]
		var tokens: Array = question[1]
		var missing: Array = tokens.filter(func(w): return not game.book.records.has(w) and w not in queued)
		if missing.is_empty() and game.book.sentence_practised(tokens):
			continue
		var cue: Array = boss.rehearsal[i]
		if not missing.is_empty():
			queued.append_array(missing)
			beats.append(["words"]+missing)
		beats.append(["say",boss.name.to_upper(),cue[1]])
		beats.append(["line",boss.name.to_upper(),tokens,question[2],question[0]])
		beats.append(["order",question[0],tokens,cue[0],question[3] if question.size()>3 else []])
	if beats.is_empty():
		_start_round()
		return
	game.chapter.game = game
	game.chapter.run(beats,0,_start_round)

func _start_round() -> void:
	rounds = boss.rounds.duplicate()
	rounds.shuffle()
	score = 0
	index = 0
	game._clear()
	frame_card()
	game._panel(Rect2(86,204,468,132),false)
	game._label("BOSS   •   "+boss.name,Rect2(100,212,440,20),14,game.GOLD)
	game._label(boss.intro,Rect2(100,236,440,23),13)
	game._label("Build five sentences. Earn at least three stars to pass.",Rect2(100,263,440,20),12,game.MINT)
	game._button("Continue",Rect2(412,296,124,28),ask,true)
	game._button("Later",Rect2(104,296,84,28),game._return_to_place)

func ask() -> void:
	var question: Array = rounds[index]
	building = true
	game._bag_response_order(question[0],question[1],"",Callable(),question[3] if question.size()>3 else [])

func submit() -> void:
	submit_order(game.exercise_selection)

func submit_order(selection: Array) -> void:
	if not building or index>=rounds.size():
		return
	var question: Array = rounds[index]
	var tiles: Array = question[1]
	var correct: bool = selection==tiles or (question.size()>3 and selection in question[3])
	building = false
	index += 1
	var next_round := result if index==rounds.size() else ask
	if correct:
		score += 1
		var accepted: Dictionary = game.book.understood(selection)
		game.vocabulary_review.confirm_sentence(accepted.line,accepted.reading,next_round)
		return
	game._clear()
	frame_card()
	game._panel(Rect2(94,168,452,169),false)
	game._label("Check the word order",Rect2(76,177,488,20),13,game.THOUGHT)
	var solution: Dictionary = game.book.understood(tiles)
	game._ruby(solution.line,Rect2(76,201,488,43),20,12,solution.reading)
	game._label(question[2],Rect2(76,248,488,18),11,game.MINT)
	game._label(question[0],Rect2(76,269,488,21),14)
	game._button("Continue",Rect2(403,299,125,28),next_round,true)

func result() -> void:
	var passed := score>=PASS_STARS
	game._clear()
	frame_card()
	game._panel(Rect2(120,211,400,125),false)
	game._label("%s    •    %d %s" % [boss.name,score,"star" if score==1 else "stars"],Rect2(132,221,376,25),15,game.GOLD)
	game._label("Checkpoint cleared!" if passed else "You need three stars to pass. Try another round.",Rect2(132,250,376,24),13)
	if passed:
		game.book.file.set_value("bosses",game.current.source,true)
		game.book.save()
		game._button("Continue",Rect2(382,293,120,29),game._return_to_place,true)
	else:
		game._button("Retry",Rect2(382,293,120,29),begin,true)
		game._button("Later",Rect2(138,293,84,29),game._return_to_place)
