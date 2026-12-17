extends Node2D
## Mei waits at each stop, and saves only tour progress, never the story route.
const SAVE_KEY := "west_lake_guide"
const SPEAKER := "MEI  ·  LOCAL RESIDENT"
const Footing := preload("res://scripts/characters/pedestrian_footing.gd")
const PACE := 84.0
enum Phase { OFFER, WALK_LAKE, LAKE, WALK_PAVILION, PAVILION, DONE }

var phase := -1
var next_point := 0
var distance := 0.0
@onready var route: Node2D = $Route
@onready var sprite: Sprite2D = $Sprite
@onready var prompt: Node2D = $TourPrompt
var stops := PackedVector2Array()

func _ready() -> void:
	# Save the editor waypoints relative to the location, before Mei moves.
	for marker in route.get_children():
		stops.append(get_parent().to_local(marker.global_position))

func refresh(game) -> void:
	if phase < 0:
		phase = clampi(int(game.book.file.get_value("optional_tours",SAVE_KEY,Phase.OFFER)),Phase.OFFER,Phase.DONE)
		match phase:
			Phase.OFFER, Phase.WALK_LAKE: position = stops[0]
			Phase.LAKE, Phase.WALK_PAVILION: position = stops[1]
			_: position = stops[-1]
		next_point = 1 if phase==Phase.WALK_LAKE else 2
	var visible_prompt: bool = game.walking and not game.fade.busy and _can_talk() and position.distance_to(game.art.feet)<95.0
	prompt.set_prompt(visible_prompt,true,"white")

func _can_talk() -> bool:
	return phase in [Phase.OFFER, Phase.LAKE, Phase.PAVILION]

func in_reach(game) -> bool:
	return _can_talk() and position.distance_to(game.art.feet)<45.0

func tick(game, delta: float) -> void:
	refresh(game)
	if phase not in [Phase.WALK_LAKE,Phase.WALK_PAVILION] or position.distance_to(game.art.feet)>125.0:
		sprite.position.y = -26.0
		return
	var target: Vector2 = stops[next_point]
	var step := position.move_toward(target,PACE*delta)
	var player: Array[Rect2] = [Footing.box(game.art.feet)]
	if not Footing.allows(position,step,player):
		sprite.position.y = -26.0
		return
	var movement := step-position
	if movement.length_squared()>.01:
		var face := (3 if movement.x>0 else 1) if absf(movement.x)>absf(movement.y) else (0 if movement.y>0 else 2)
		sprite.region_rect.position.x = face*64
		distance += movement.length()
		sprite.position.y = -26.0-roundf(absf(sin(distance*.19))*2.0)
	position = step
	if position.distance_to(target)<.1:
		if next_point==1 or next_point==stops.size()-1:
			sprite.position.y = -26.0
			sprite.region_rect.position.x = 0.0
			_save(game,Phase.LAKE if next_point==1 else Phase.PAVILION)
		else:
			next_point += 1

func interact(game) -> void:
	prompt.hide()
	match phase:
		Phase.OFFER:
			_card(game,"I walk here most mornings. Want me to show you the lakeshore and Jixian Pavilion?",[], "", "Show me",_start.bind(game,Phase.WALK_LAKE),true)
		Phase.LAKE:
			_card(game,"Willows have lined this shore for centuries. I like how they frame the hills.",["你","看","。"],"Look.","Lead the way",_start.bind(game,Phase.WALK_PAVILION))
		Phase.PAVILION:
			_card(game,"That’s Jixian Pavilion. I always spot the curve of its roof first from the lakeside path.",["在","那儿","。"],"It’s over there.","Thanks, Mei",_finish.bind(game))

func _card(game, text: String, words: Array, meaning: String, label: String, done: Callable, choice := false) -> void:
	game._clear()
	var sentence: Dictionary = game.book.understood(words)
	var known: bool = not words.is_empty() and "?" not in sentence.reading
	game._panel(Rect2(116,194 if known else 218,408,140 if known else 116))
	game._label(SPEAKER,Rect2(128,200 if known else 225,330,17),12,game.MINT)
	if known:
		game._ruby(sentence.line,Rect2(128,216,190,42),20,12,sentence.reading)
		game._label(meaning,Rect2(329,229,176,24),13)
		game._label(text,Rect2(128,261,371,39),13)
	else:
		game._label(text,Rect2(128,247,371,48),13)
	game._button(label,Rect2(391,302,118,24),done,true)
	if choice:
		game._button("Maybe later",Rect2(130,302,103,24),game.chapter.hud)

func _start(game, walking_phase: int) -> void:
	next_point = 1 if walking_phase==Phase.WALK_LAKE else 2
	_save(game,walking_phase)
	game.chapter.hud()

func _finish(game) -> void:
	_save(game,Phase.DONE)
	game.chapter.hud()

func _save(game, value: int) -> void:
	phase = value
	game.book.file.set_value("optional_tours",SAVE_KEY,phase)
	game.book.save()
