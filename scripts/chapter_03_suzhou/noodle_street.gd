extends Node2D
## The street owns its players: changing rooms immediately discards the local mix.
@onready var voice: AudioStreamPlayer = $Soundscape/Tao

var traveller: WeakRef

func _process(delta: float) -> void:
	# The journey pauses chapter ticks while its phone or a modal is open.
	if not traveller:
		return
	var game = traveller.get_ref()
	if not game or game.walking:
		return
	voice.stop()
	_mix($Soundscape/Tyres,-60,delta*3.0)
	for line in $Environment/Strings.get_children():
		line.z_index = -1

func start_ride(game) -> void:
	traveller = weakref(game)
	for layer in [$Soundscape/Water,$Soundscape/Windows,$Soundscape/Kitchen,$Soundscape/Tyres]:
		layer.play()

func call_out(clip: AudioStream) -> void:
	voice.stop()
	if clip != null and not AudioServer.is_bus_mute(0):
		voice.stream = clip
		voice.play()

func ambience(game, progress: float, distances: Array[float], speed: float, delta: float) -> void:
	var water := 1.0 - smoothstep(distances[0]+320,distances[0]+560,progress)
	var kitchen := smoothstep(distances[2]-100,distances[2]+408,progress)
	var rolling := clampf(speed/154.0,0.0,1.0)
	var duck := 9.0 if voice.playing else 0.0
	game.music.volume_db = move_toward(game.music.volume_db,game.walking_music_db-duck,delta*86)
	_mix($Soundscape/Water,lerpf(-46,-13,water)-duck,delta)
	_mix($Soundscape/Windows,-19-duck,delta)
	_mix($Soundscape/Kitchen,lerpf(-48,-12,kitchen)-duck,delta)
	_mix($Soundscape/Tyres,lerpf(-55,-17,sqrt(rolling))-duck,delta)
	$Soundscape/Tyres.pitch_scale = 0.75+0.25*rolling
	for line in $Environment/Strings.get_children():
		var centre: Vector2 = line.position+Vector2(80,22)
		var distance: float = minf(centre.distance_to(game.art.feet-Vector2(0,38)),centre.distance_to(game.art.day.follow-Vector2(0,38)))
		# Keep both riders readable under laundry while maintaining the foreground layer.
		line.modulate.a = lerpf(.35,1.0,smoothstep(26,76,distance))
		# Foreground sprites must not cover the phone, dialogue or corner captions.
		if not game.walking or centre.y-game.art.vertical_scroll()<95 or centre.y-game.art.vertical_scroll()>319:
			line.z_index = -1
		else:
			line.z_index = 0

func _mix(layer: AudioStreamPlayer, target: float, delta: float) -> void:
	layer.volume_db = move_toward(layer.volume_db,target,delta*91.0)
