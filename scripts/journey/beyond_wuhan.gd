extends RefCounted
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Explicit campaign entry. Direct scene launches and the scene picker are always previews.
const Residents := preload("res://scripts/journey/road_residents.gd")
const Bubble := preload("res://scenes/shared/interaction_bubble.tscn")
const SECTION := "onward_journey"
const FILES := {8:"res://scenes/dev/zhangjiajie_trail.tscn",9:"res://scenes/dev/chongqing_route.tscn"}
const TEXT := "campaign_beyond_wuhan"
const JOIN := "yellow_crane_floor_05"
static var copy: Dictionary = DialogueData.document(TEXT)

var item := {}
var actor: Node2D
var bubble: Node2D
var prior_kind := ""
var temporary := false

static func departing(book) -> bool:
	return not book.memory_only and book.file.get_value("wuhan_finale","complete",false) and book.file.get_value(SECTION,"departing_8",false)

static func number(book) -> int:
	# Reserved old chapter integers are not proof that a campaign transition happened.
	if not book.file.get_value("wuhan_finale","complete",false):return 0
	var n := int(book.file.get_value(SECTION,"active",0))
	if n==9 and not book.file.get_value(SECTION,"mountain_photo_trip",false):return 8
	return n if FILES.has(n) else 0

static func pending_arrival(book) -> int:
	if book.memory_only or not book.file.get_value("wuhan_finale","complete",false):return 0
	var n:=int(book.file.get_value(SECTION,"arriving",0))
	return n if n==8 or (n==9 and book.file.get_value(SECTION,"mountain_photo_trip",false)) else 0

static func begin_arrival(tree:SceneTree,book,chapter:int) -> void:
	if book.memory_only or not book.file.get_value("wuhan_finale","complete",false):return
	if chapter not in [8,9] or (chapter==9 and not book.file.get_value(SECTION,"mountain_photo_trip",false)):return
	if chapter==8 and departing(book):
		if book.file.has_section_key(SECTION,"departing_8"):book.file.erase_section_key(SECTION,"departing_8")
		if book.file.has_section_key(SECTION,"departure_mounted"):book.file.erase_section_key(SECTION,"departure_mounted")
		if book.file.has_section_key("city_arrival","parked_at"):book.file.erase_section_key("city_arrival","parked_at")
	# Revisit a legitimately reached destination as before, including older saves.
	if pending_arrival(book)==0 and (not read_state(book,chapter).is_empty() or book.file.get_value(SECTION,"entered_"+str(chapter),false)):
		go(tree,book,chapter)
		return
	book.file.set_value(SECTION,"arriving",chapter)
	book.save()
	var trip=load("res://scenes/shared/journey.tscn").instantiate()
	trip.book=book
	trip.arrival_chapter=chapter
	tree.change_scene_to_node(trip)

static func go(tree:SceneTree,book,chapter:int) -> void:
	if book.memory_only or not book.file.get_value("wuhan_finale","complete",false):return
	if chapter==7:
		if book.file.has_section_key(SECTION,"departing_8"):book.file.erase_section_key(SECTION,"departing_8")
		if book.file.has_section_key(SECTION,"departure_mounted"):book.file.erase_section_key(SECTION,"departure_mounted")
		var trip = load("res://scenes/shared/journey.tscn").instantiate()
		book.file.set_value(SECTION,"active",0)
		book.file.set_value("book","jiangnan",JOIN)
		book.file.set_value("book","chapter",7)
		book.save()
		trip.book=book
		trip.resume = true
		tree.change_scene_to_node(trip)
		return
	if not FILES.has(chapter):return
	if chapter==9 and not book.file.get_value(SECTION,"mountain_photo_trip",false):return
	if book.file.has_section_key(SECTION,"arriving"):
		book.file.erase_section_key(SECTION,"arriving")
	book.file.set_value(SECTION,"entered_"+str(chapter),true)
	var scene = load(FILES[chapter]).instantiate()
	scene.campaign = true
	scene.book = book
	book.file.set_value(SECTION,"active",chapter)
	book.file.set_value("book","chapter",chapter)
	book.save()
	tree.change_scene_to_node(scene)

static func revisit(tree:SceneTree,book,room:String,chapter:int) -> void:
	if book.memory_only or number(book)!=9 or chapter not in [4,5,6,7]:return
	var trip=load("res://scenes/shared/journey.tscn").instantiate()
	book.file.set_value(SECTION,"active",0)
	book.file.set_value("book","jiangnan",room)
	book.file.set_value("book","chapter",chapter)
	book.save()
	trip.book=book
	trip.resume=true
	tree.change_scene_to_node(trip)

static func read_state(book,chapter:int) -> Dictionary:
	return book.file.get_value(SECTION,"ch"+str(chapter),{}).duplicate(true)

static func remember(book,chapter:int,state: Dictionary) -> void:
	if book.memory_only:return
	if state!=read_state(book,chapter):
		book.file.set_value(SECTION,"ch"+str(chapter),state)
		book.save()

func bind(book,room:String,root:Node2D) -> void:
	if is_instance_valid(bubble):
		if temporary:
			bubble.get_parent().remove_child(bubble)
			bubble.queue_free()
		else:
			bubble.kind = prior_kind
			bubble.set_learning_count("")
			bubble.set_prompt(false)
	bubble=null
	actor=null
	temporary=false
	item=Residents.next_for_room(book,room)
	if item.is_empty():return
	actor=root.get_node_or_null(NodePath(item.actor))
	if not is_instance_valid(actor):
		push_error("Required resident has no actor: %s / %s" % [room,item.actor])
		return
	bubble=actor.get_node_or_null("InteractionBubble")
	if bubble==null:
		bubble=Bubble.instantiate()
		bubble.position=Vector2(0,-58)
		actor.add_child(bubble)
		temporary=true
	bubble.set_learning_count(Residents.learning_label(book,item))
	prior_kind=bubble.kind
	bubble.kind="orange"

func prompt(feet:Vector2) -> void:
	if is_instance_valid(actor) and is_instance_valid(bubble):
		bubble.set_prompt(feet.distance_to(actor.position)<156.0,true,"orange")

func start(host,book,done:Callable) -> void:
	if not item.is_empty():Residents.start(host,book,item,done)
