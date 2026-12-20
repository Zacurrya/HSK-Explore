extends Node3D
## Standalone look-development pilot. The shop's production encounter has its own location.
const Wardrobe := preload("res://scripts/characters/workwear.gd")
const Cards := preload("res://scripts/ui/learning_card_host.gd")
const LessonCards := preload("res://scripts/ui/lesson_cards.gd")
const WordBook := preload("res://scripts/journey/word_book.gd")
const Dialogue := preload("res://scripts/journey/dialogue_catalog.gd")

@onready var traveller := $Traveller
@onready var door := $Fixtures/Fridge/Door
@onready var camera: Camera3D = $Camera
@onready var ink := $Camera/Ink
@onready var action: Button = $HUD/Action
@onready var displays: Array[Marker3D] = [%BreadPoint, %WaterPoint, %CheckoutPoint]
var cards: CanvasLayer
var nearby: Marker3D

func _ready() -> void:
	%Cashier.texture = Wardrobe.sheet("seven_eleven", [2, 1, 0, 0, 0, 1, 0])
	action.pressed.connect(_inspect)

func _physics_process(delta: float) -> void:
	nearby = null
	var distance := 1.28
	if not is_instance_valid(cards):
		for display: Marker3D in displays:
			var gap: float = traveller.global_position.distance_to(display.global_position)
			if gap < distance:
				distance = gap
				nearby = display
	action.visible = nearby != null
	if nearby != null:
		action.text = "[E] " + str(nearby.get_meta("action"))
	var open: bool = traveller.global_position.distance_to(%WaterPoint.global_position) < 1.9
	door.rotation.y = move_toward(door.rotation.y, -0.86 if open else 0.0, delta * 3.4)

func _unhandled_input(event: InputEvent) -> void:
	if is_instance_valid(cards):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				_inspect()
			KEY_I:
				ink.visible = not ink.visible
	elif (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var start := camera.project_ray_origin(event.position)
		var ray := camera.project_ray_normal(event.position)
		var target = Plane(Vector3.UP, 0.0).intersects_ray(start, ray)
		if target != null:
			traveller.destination = target

func _inspect() -> void:
	if nearby == null or is_instance_valid(cards):
		return
	var word := str(nearby.get_meta("word", ""))
	traveller.steering = false
	traveller.destination = Vector3.INF
	action.hide()
	cards = Cards.new()
	cards.book = WordBook.new()
	cards.book.memory_only = true
	add_child(cards)
	cards._mount()
	if not word.is_empty():
		var entry: Array = cards.book.words[word]
		cards.cards.present_vocab(word, entry[0], entry[1], "Continue", _resume)
	else:
		var shop: Dictionary = Dialogue.document("chapter_02_shanghai/hotel_dialogue")
		var line: Array = shop.night_shop_order_model[0]
		var sentence: Dictionary = {"line": "".join(line[2]), "reading": cards._reading_for(line[2])}
		LessonCards.present_dialogue(cards, line[1], line[2], sentence, line[3], line[4], _resume)

func _resume() -> void:
	cards.queue_free()
	cards = null
	traveller.steering = true
