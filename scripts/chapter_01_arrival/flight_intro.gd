extends Node2D
## Flight with a fading chapter heading. Skip or finish transitions through a fade.

const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 10.5
const ARRIVAL_SCENE := "res://scenes/chapter_01_arrival/arrival_window.tscn"

@onready var sky: TextureRect = $Sky
@onready var plane: TextureRect = $Plane
@onready var city: TextureRect = $City
@onready var city_authored_rect := Rect2(city.position,city.size)
@onready var sky_authored_rect := Rect2(sky.position,sky.size)
@onready var plane_authored_rect := Rect2(plane.position,plane.size)
@onready var jet: Node3D = $FlightView/Jet
@onready var gear: Node3D = $FlightView/Jet/Undercarriage
@onready var runway: ColorRect = $Runway
@onready var airport: Node3D = $RunwayView/Airport
@onready var approach_start := airport.position
@onready var jet_attitude := jet.rotation
@onready var runway_rect := Rect2(runway.position, runway.size)
var flight_time := 0.0
var skyline_offset := 0.34
@onready var heading: Control = $HUD/Heading
var transitioning := false
@onready var fade_rect: ColorRect = $HUD/Fade
@onready var music: AudioStreamPlayer = $Music
@onready var engine: AudioStreamPlayer = $Engine


func _ready() -> void:
	music.play()
	engine.stream = _engine_loop()
	engine.play()
	var route: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/chapter_01_arrival/pudong.json"))
	$HUD/Heading/Chapter.text = ("Chapter 1  ·  "+route.chapter_title).to_upper()
	$HUD/Skip.pressed.connect(_finish_flight)
	fade_rect.modulate.a = 1.0
	create_tween().tween_property(fade_rect, "modulate:a", 0.0, 1.45)
	_update_framing(0.0)


func _process(delta: float) -> void:
	if transitioning:
		return
	flight_time += delta
	music.volume_db = lerpf(-42,-23,smoothstep(0,2.5,flight_time))
	engine.volume_db = lerpf(-38,-19,smoothstep(0,2.0,flight_time))
	var progress := clampf(flight_time/INTRO_DURATION,0,1)
	heading.modulate.a = smoothstep(0.8,2.0,flight_time)*(1.0-smoothstep(6.2,8.2,flight_time))
	# Move about a tenth of a frame. Keep the towers to the aircraft’s right.
	skyline_offset = lerpf(0.34,0.62,smoothstep(0,1,progress))
	_update_framing(progress)
	if flight_time >= INTRO_DURATION:
		_finish_flight()


func _finish_flight() -> void:
	if transitioning:
		return
	transitioning = true
	var tween := create_tween()
	tween.tween_property(fade_rect, "modulate:a", 1.0, 0.65)
	tween.parallel().tween_property(music,"volume_db",-60.0,0.65)
	tween.parallel().tween_property(engine,"volume_db",-60.0,0.65)
	tween.tween_callback(func():
		get_tree().change_scene_to_file(ARRIVAL_SCENE)
	)


func _update_framing(progress: float) -> void:
	# Scale and pan relative to the editor-authored rectangles, never reset the layout.
	var frame := get_viewport_rect().size
	var factor := frame.y/VIEW_SIZE.y
	var center_delta := Vector2((frame.x-VIEW_SIZE.x*factor)*0.5,0)
	city.size = city_authored_rect.size*factor
	city.position = city_authored_rect.position*factor+center_delta
	city.position.x += (frame.x-city.size.x)*(skyline_offset-0.34)
	plane.size = plane_authored_rect.size*factor
	# Match the authored landing mark without moving the skyline or the HUD.
	var descent := smoothstep(7.15, 9.68, flight_time)
	var landing: Vector2 = $Touchdown.position - plane_authored_rect.size * 0.5
	plane.position = plane_authored_rect.position.lerp(landing, descent)*factor+center_delta
	jet.rotation.y = lerpf(jet_attitude.y, 0.0, smoothstep(2.0, 8.5, flight_time))
	jet.rotation.x = jet_attitude.x - 0.11 * sin(PI * smoothstep(0.0, 7.0, flight_time))
	jet.rotation.z = jet_attitude.z + 0.06 * descent * (1.0 - smoothstep(9.66, 10.12, flight_time))
	var deployed := smoothstep(6.3, 7.22, flight_time)
	gear.visible = deployed > 0.0
	gear.scale.y = lerpf(0.22, 1.0, deployed)
	runway.size = runway_rect.size*factor
	runway.position = runway_rect.position*factor+center_delta
	runway.modulate.a = smoothstep(7.3, 7.90, flight_time)
	runway.visible = runway.modulate.a > 0.0
	var roll := clampf((flight_time - 7.3) / (INTRO_DURATION - 7.3), 0.0, 1.0)
	airport.position = approach_start.lerp($RunwayView/Rollout.position, roll)
	sky.size = sky_authored_rect.size*factor
	sky.position = sky_authored_rect.position*factor+center_delta
	sky.position.x += minf(0.0,frame.x-sky.size.x)*progress


# Seamless, low-pass filtered turbine and airflow ambience, without cabin chimes.
func _engine_loop() -> AudioStreamWAV:
	var rate := 22050
	var frames := rate * 4
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 741
	var noise := PackedFloat32Array()
	noise.resize(frames)
	for i in frames:
		noise[i] = rng.randf_range(-1.0,1.0)
	var low := 0.0
	var mid := 0.0
	for i in range(-rate,frames):
		var n := noise[posmod(i,frames)]
		low = lerpf(low,n,0.018)
		mid = lerpf(mid,n,0.12)
		if i >= 0:
			var t := float(i)/rate
			var sample := low*1.8 + mid*0.28 + sin(TAU*55.0*t)*0.07 + sin(TAU*110.0*t)*0.025
			data.encode_s16(i*2,int(clampf(sample,-1.0,1.0)*26000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream
