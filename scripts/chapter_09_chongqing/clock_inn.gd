extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Draft narrative state lives exactly as long as the preview, never in the campaign.
const LOBBY := "cq_inn_lobby"
const ROOM := "cq_clock_room"
const LANE := "cq_bayi_lane"
enum Stay { VISITOR, CHECKED_IN, MORNING, CHECKED_OUT, CARRYING, SHARED, EVENING }
var stage := Stay.VISITOR
var text: Dictionary = DialogueData.document("chapter_09_chongqing/clock_inn")

func arrive(game) -> void:
	if game.art.room=="cq_jiefangbei" and stage>=Stay.CHECKED_OUT:
		stage=Stay.EVENING
	if game.art.room in [ROOM,LOBBY]:
		game.locations.current.set_morning(stage>=Stay.MORNING and stage!=Stay.EVENING)
		if game.art.room==LOBBY and stage>=Stay.CHECKED_OUT:
			game.markers.erase("inn_lift")
		elif game.art.room==ROOM and stage>=Stay.MORNING:
			game.markers.erase("sleep")

func goal(game, fallback:String) -> String:
	match game.art.room:
		ROOM:
			if stage==Stay.MORNING:return text.awake
		LOBBY:
			match stage:
				Stay.CHECKED_IN:return text.room_ready
				Stay.MORNING:return text.checkout
				Stay.CHECKED_OUT,Stay.CARRYING:return text.breakfast_hint
				Stay.SHARED,Stay.EVENING:return text.farewell
		LANE:
			if stage==Stay.CARRYING:return text.handoff
			if stage==Stay.SHARED:return text.done
	if game.art.room=="cq_jiefangbei" and stage>=Stay.CHECKED_OUT:return text.walk_on
	if game.saw_view and stage<Stay.MORNING:
		match game.art.room:
			"cq_hongyadong_river":return text.river
			"cq_hongyadong_upper":return text.hotel
			"cq_jiefangbei":return text.after
	return fallback

func verbs(game, out:Dictionary) -> void:
	if game.art.room==LOBBY:
		if stage==Stay.CHECKED_OUT or stage==Stay.CARRYING:out.inn_front=text.breakfast_exit
		if stage==Stay.MORNING:out.inn_desk=text.return_key
		if stage>=Stay.CHECKED_OUT:out.erase("inn_lift")

func _say(game, id:String, done:=Callable()) -> void:
	game._note(text[id][0],text[id][1],done if done.is_valid() else game._hud)

func _choose(game, line:String, label:String, done:Callable) -> void:
	game._clear()
	game._frame(text[line][0],text[line][1])
	game.chat_primary = game._button(text[label],Rect2(333,283,192,36),done,true)
	game._button(text.not_yet,Rect2(120,283,155,36),game._hud)

func _advance(game, next: Stay) -> void:
	stage=next
	arrive(game)
	game._hud()

func _collect(game) -> void:
	stage=Stay.CARRYING
	_say(game,"basket")

func interact(game, key:String) -> bool:
	match key:
		"inn_desk":
			match stage:
				Stay.VISITOR:_choose(game,"check_in","take_key",_advance.bind(game,Stay.CHECKED_IN))
				Stay.CHECKED_IN:_say(game,"hint")
				Stay.MORNING:_choose(game,"check_out","return_key",_advance.bind(game,Stay.CHECKED_OUT))
				Stay.SHARED,Stay.EVENING:_say(game,"later")
				_:_say(game,"out")
		"inn_lift":
			if stage==Stay.VISITOR:_say(game,"door_shut")
			elif stage>=Stay.CHECKED_OUT:_say(game,"locked")
			else:return false
		"inn_front":
			if stage==Stay.MORNING:_say(game,"reminder")
			elif stage in [Stay.CHECKED_OUT,Stay.CARRYING]:
				game._clear()
				game._frame("",text.route)
				game.chat_primary=game._button(text.breakfast_exit,Rect2(333,283,192,36),game.enter.bind(LANE,"from_lobby"),true)
				game._button(text.skip,Rect2(104,283,200,36),game.travel.bind(text.later_today,game.enter.bind("cq_jiefangbei","from_inn")))
			elif stage==Stay.SHARED:
				game.travel(text.later_today,game.enter.bind("cq_jiefangbei","from_inn"))
			else:return false
		"window":_say(game,"dawn" if stage==Stay.MORNING else "night")
		"sleep":
			if stage==Stay.CHECKED_IN:
				_choose(game,"sleep","rest",game.travel.bind(text.sunrise,_advance.bind(game,Stay.MORNING)))
			else:return false
		"breakfast":
			if stage==Stay.SHARED:_say(game,"baker_goodbye")
			elif stage==Stay.CARRYING:_say(game,"basket")
			elif game.food.completed(game,"cook_listen_order"):
				_say(game,"note",game.food._check_phrase.bind(game,text.prompt,"two",text.amounts,1,_collect.bind(game)))
			else:_collect(game)
		"share_buns":
			if stage==Stay.CARRYING:
				stage=Stay.SHARED
				_say(game,"delivered")
			elif stage==Stay.SHARED:_say(game,"extra")
			else:_say(game,"hungry")
		_:return false
	return true
