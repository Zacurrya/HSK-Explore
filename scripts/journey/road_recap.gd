extends Control
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## A moving, ungraded end title. Its parent owns the real stop, save and fade.
signal finished

const Rider := preload("res://scripts/characters/player_moped.gd")
const NOTES := "road_recaps"
const REVEAL := 1.5
const SETTLE := 2.0
const HOLD := 6.5
@onready var action: Button = $Action
@onready var rider: Sprite2D = $Rider
@onready var origin: Vector2 = rider.position
@onready var view_x: float = $View.position.x
@onready var bank_x: float = $Bank.position.x
var elapsed := 0.0
var leaving := false

func _ready() -> void:
	var game = get_parent()
	if not "chapter" in game:
		# F6 art inspection outside Journey: do not invent an avatar or score.
		$Summary.hide()
		action.hide()
		set_process_input(false)
		set_process(false)
		return
	var notes: Dictionary = DialogueData.document(NOTES)
	var route = game.chapter
	var note: Dictionary = notes[route.stage]
	var chapter := int(route.data.chapter)
	$Summary/Chapter.text = "CHAPTER %d COMPLETE" % chapter
	$Summary/City.text = note.place
	$Summary/Memory.text = note.memory
	if note.has("legacy_memory") and not game.book.file.get_value("visited_suzhou","message_read",false):
		$Summary/Memory.text = note.legacy_memory
	if note.has("memory_empty") and game.book.file.get_value("wuhan_finale","questions",0)==0:
		$Summary/Memory.text = note.memory_empty
	var count := _words_recalled(game.book.records,route.stops,chapter,note.get("earlier_stops",[]))
	$Summary/Recall.visible = count>0
	$Summary/Recall.text = "%d %s recalled here" % [count,"word" if count==1 else "words"]
	rider.texture = ImageTexture.create_from_image(Rider.compose(game.art.traveller))
	rider.vframes = 6
	action.pressed.connect(_accept)
	action.grab_focus()
	_process(0.0)

# WordBook records distinct successful word/location pairs, not chapter attempts.
# Count a word once even if it was recalled at several stops. Early Suzhou stops
# predate the numeric chapter field. A blank book just gets the narrative recap.
static func _words_recalled(records: Dictionary, stops: Dictionary, chapter: int, earlier: Array) -> int:
	var count := 0
	for record: Dictionary in records.values():
		for place: String in record.get("places",[]):
			if not place.begins_with("J-"): continue
			var id := place.trim_prefix("J-")
			if id in earlier or stops.get(id,{}).get("chapter",0)==chapter:
				count += 1
				break
	return count

func _process(delta: float) -> void:
	# A fast skip can beat the last checkpoint's normal 1.4s confirmation
	# fade. It must never obscure a line of the memory.
	if elapsed < REVEAL and elapsed + delta >= REVEAL and is_instance_valid(get_parent().feedback):
		get_parent().feedback.hide()
	elapsed = minf(HOLD, elapsed+delta)
	# Authored widths allow the horizon and trees to travel once; only the
	# near verge and roadside tile. All motions land on whole canvas pixels.
	$View.position.x = view_x-roundf(16.0*elapsed)
	$Bank.position.x = bank_x-roundf(60.0*elapsed)
	$Road.region_rect.position.x = roundf(150.0*elapsed)
	$Hedge.region_rect.position.x = roundf(218.0*elapsed)
	rider.position.x = roundf(lerpf(origin.x,$End.position.x,ease(elapsed/HOLD,-1.8)))
	rider.frame_coords = Vector2i(3,int(elapsed*Rider.FPS)%4)
	$Summary.modulate.a = smoothstep(REVEAL,SETTLE,elapsed)
	if elapsed >= SETTLE and action.text!="Continue":
		action.text = "Continue"
	if elapsed>=HOLD:
		set_process(false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		skip_shot()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E):
		get_viewport().set_input_as_handled()
		_accept()

func skip_shot() -> void:
	# Never let an early input dismiss a summary the player has not read.
	if leaving: return
	_process(HOLD)

func _accept() -> void:
	if leaving: return
	if elapsed<SETTLE:
		skip_shot()
		return
	leaving = true
	action.disabled = true
	finished.emit()
