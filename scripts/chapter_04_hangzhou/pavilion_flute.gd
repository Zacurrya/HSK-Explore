extends Marker2D
## A sound in the world, not background music. No actor, dialogue or quest credit.
@export_range(100.0, 1000.0) var hearing_distance := 725.0
@export_range(10.0, 80.0) var empty_landing_distance := 33.0
const SAVE_KEY := "empty_jixian_landing"
const REST_SECONDS := 5.5

@onready var flute: AudioStreamPlayer = $Sound
var game
var checked_save := false
var heard := false
var rest := 0.0
var finished_here := false

func _ready() -> void:
	# A standalone editor preview has neither a traveller nor a save.
	game = get_tree().current_scene
	flute.finished.connect(_rest)

func _process(delta: float) -> void:
	if not is_instance_valid(game) or not ("art" in game) or not ("book" in game):
		return
	if not is_instance_valid(game.art) or game.art.room != "west_lake_walk" or game.book == null:
		return
	if not checked_save:
		checked_save = true
		if game.book.file.get_value("world_discoveries", SAVE_KEY, false):
			set_process(false)
			return
	var distance: float = position.distance_to(game.art.feet)
	if not finished_here and heard and distance <= empty_landing_distance and game.walking:
		finished_here = true
		game.book.file.set_value("world_discoveries", SAVE_KEY, true)
		game.book.save()
	var audible: bool = not finished_here and game.walking and distance < hearing_distance
	var target_db := lerpf(-13.0,-26.0,smoothstep(80.0,hearing_distance,distance)) if audible else -67.0
	flute.volume_db = move_toward(flute.volume_db,target_db,(82.0 if finished_here else 40.0)*delta)
	if not audible:
		if flute.volume_db < -60.0:
			flute.stop()
			if finished_here:
				set_process(false)
		return
	rest = maxf(0.0,rest-delta)
	if not flute.playing and rest <= 0:
		heard = true
		flute.play()

func _rest() -> void:
	rest = REST_SECONDS
