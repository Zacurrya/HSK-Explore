extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## A voluntary market order and a separate grower's outing. The shop is never a shortcut through the story.
const CITY := "day_pingjiang"
const FARM := "day_suzhou_dongshan"
const STOP := "suzhou_dongshan"
const SELLER := "suzhou.day_pingjiang.5"
const GROWER := "suzhou.dongshan.grower"
const PREFIX := "suzhou.fruit."
const TRAVEL := preload("res://scenes/chapter_03_suzhou/parts/dongshan_bus.tscn")
const EMPTY := preload("res://assets/art/props/suzhou/fruit/empty.png")
const PACKED := preload("res://assets/art/props/suzhou/fruit/packed.png")
const HARVESTED := preload("res://assets/art/props/suzhou/fruit/harvested.png")
var lines: Dictionary = DialogueData.document("chapter_03_suzhou/fruit_run")

func done(game, key: String) -> bool:
	return game.book.encounter_completed(PREFIX + key)

func mark(game, key: String) -> void:
	game.book.complete_encounter(PREFIX + key)

func supports(game) -> bool:
	return game.chapter.active and game.art.room in [CITY,FARM] and is_instance_valid(game.art.locations.current)

func refresh(game) -> void:
	if not supports(game): return
	var farm: bool = game.art.room == FARM
	var fixtures = game.art.locations.current.get_node("FruitRun")
	var completed := done(game,"delivered" if farm else "packed")
	var carried := done(game,"picked_loquats" if farm else "picked_apple") and not completed
	if farm: fixtures.get_node("LowCluster").visible = not done(game,"picked_loquats")
	var bowl := fixtures.get_node("KitchenBasket") as Sprite2D
	bowl.texture = (HARVESTED if farm else PACKED) if completed else EMPTY
	var carry := fixtures.get_node("Carry") as Sprite2D
	carry.visible = carried
	if carried:
		carry.position = fixtures.to_local(game.art.locations.current.to_global(game.art.feet)) + Vector2(13,-18)

func talk(game, who: String) -> void:
	game._clear()
	if who == SELLER:
		if done(game,"packed"):
			if game.chapter.stage=="together":
				game._frame(lines.seller,lines.field_trip)
				game._button("Visit Dongshan",Rect2(98,284,150,32),travel.bind(game,true),true)
				game._button("Review fruit",Rect2(254,284,140,32),_basket_labels.bind(game))
				game._button("Keep walking",Rect2(400,284,142,32),game.chapter.hud)
			else:
				game._note(lines.seller,lines.city_done,game.chapter.hud)
		elif done(game,"started"):
			game._note(lines.seller,lines.after_pick if done(game,"picked_apple") else lines.order,game.chapter.hud)
		else:
			game._frame(lines.seller,lines.offer)
			game._button("Pack a basket",Rect2(154,284,155,32),_teach.bind(game),true)
			game._button("Keep walking",Rect2(330,284,155,32),game.chapter.hud)
	else:
		if not done(game,"delivered"):
			game._note(lines.grower,lines.farm_deliver if done(game,"picked_loquats") else lines.farm_intro,game.chapter.hud)
		else:
			review(game)

const FRUIT_TARGETS := ["水果","苹果"]

func _teach(game) -> void:
	game._queue_vocab(FRUIT_TARGETS,0,func():
		mark(game,"started")
		game._note(lines.seller,lines.order,game.chapter.hud))

func _basket_labels(game) -> void:
	game.learning_exercises.offer_match(FRUIT_TARGETS,lines.label_practice,game.chapter.hud,review.bind(game),"Practise speaking")

func review(game) -> void:
	# A naked word recall uses the established question and its own first-attempt bookkeeping.
	var at := "recall_farm" if game.art.room==FARM else "recall_city"
	if done(game,at) and game.book.contextual_review(["水果"]).is_empty():
		game._show_vocab_card("水果","Continue",game.chapter.hud)
		return
	var prior: bool=game.review_active
	game.review_active=true
	var finish:=func():
		game.review_active=prior
		mark(game,at)
		game.chapter.hud()
	game._queue_vocab(["水果"],0,func():game._recall("水果",lines.recall,finish))

func near(game) -> String:
	if not supports(game):return ""
	var farm: bool = game.art.room == FARM
	if not farm and (not done(game,"started") or done(game,"packed")):return ""
	var active: Array
	if farm:
		active = ["ReturnBus"]
		if not done(game,"delivered"):active.append("Kitchen" if done(game,"picked_loquats") else "Tree")
	else:
		active = ["Kitchen"] if done(game,"picked_apple") else ["Apples","Loquats"]
	var best := ""
	var distance := 27.0
	var map = game.art.locations.current
	for key in active:
		var point: Marker2D = map.get_node("FruitRun/" + String(key))
		var delta: float = game.art.feet.distance_to(map.to_local(point.global_position))
		if delta<distance:
			best=key
			distance=delta
	return best

func use(game, key: String) -> void:
	var farm: bool=game.art.room==FARM
	match key:
		"ReturnBus":travel(game,false)
		"Loquats":game._note(lines.seller,lines.wrong,game.chapter.hud)
		"Apples","Tree":
			mark(game,"picked_loquats" if farm else "picked_apple")
			refresh(game)
			if farm:
				game._note(lines.grower,lines.farm_deliver,game.chapter.hud)
			else:
				game.chapter.run(lines.stock_check,0,game._note.bind(lines.seller,lines.after_pick,game.chapter.hud))
		"Kitchen":
			mark(game,"delivered" if farm else "packed")
			refresh(game)
			if farm: game._note(lines.grower,lines.farm_done,review.bind(game))
			else: game._note(lines.seller,lines.city_done,game.chapter.hud)

func travel(game, outbound: bool) -> void:
	game._clear()
	var strip := TRAVEL.instantiate()
	game.ui.add_child(strip)
	strip.start(outbound)
	game._button("Arrive at the orchard" if outbound else "Return to the stall",Rect2(200,282,240,35),game.chapter._transition.bind(STOP if outbound else "together"),true)
