extends Node2D
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Flight with a fading chapter heading. Skip or finish transitions through a fade.

const VIEW_SIZE := Vector2(640, 360)
const INTRO_DURATION := 10.5
const ARRIVAL_SCENE := "res://scenes/chapter_01_arrival/arrival_window.tscn"

@onready var backdrop: ColorRect = $Backdrop
@onready var sky: TextureRect = $Sky
@onready var contact_shadow: ColorRect = $ContactShadow
@onready var plane_view: SubViewport = $FlightView
@onready var airport_view: SubViewport = $RunwayView
@onready var plane_camera: Camera3D = $FlightView/Camera
@onready var airport_camera: Camera3D = $RunwayView/Camera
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
var flight_time := 0.0
var skyline_offset := 0.34
@onready var heading: Control = $HUD/Heading
var transitioning := false
var previous_aspect: Window.ContentScaleAspect
var changed_aspect := false
@onready var fade_rect: ColorRect = $HUD/Fade
@onready var music: AudioStreamPlayer = $Music
@onready var engine: AudioStreamPlayer = $Engine


func _ready() -> void:
	# Scope expanded aspect to this cinematic, so the plane doesn't stretch on
	# wide displays and the next scene keeps the user's usual game viewport.
	previous_aspect = get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	changed_aspect = true
	music.play()
	engine.stream = _engine_loop()
	engine.play()
	var route: Dictionary = DialogueData.document("chapter_01_arrival/pudong")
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


func _exit_tree() -> void:
	if changed_aspect and is_instance_valid(get_window()):
		get_window().content_scale_aspect = previous_aspect


func _update_framing(progress: float) -> void:
	# Preserve the size, touchdown mark, and skyline pan from the 640×360
	# framing. Extra-wide displays see more of the stage, not wider geometry.
	var frame := get_viewport_rect().size
	var factor := frame.y/VIEW_SIZE.y
	var center_delta := Vector2((frame.x-VIEW_SIZE.x*factor)*0.5,0)
	backdrop.size = frame
	var city_fit := maxf(factor,frame.x/city_authored_rect.size.x)
	city.size = city_authored_rect.size*city_fit
	city.position = city_authored_rect.position*factor+Vector2(
		minf(center_delta.x, (frame.x-city.size.x)*0.5),0)
	if frame.x > VIEW_SIZE.x*factor:
		city.position.x = minf(0.0,city.position.x)
	else:
		city.position.x = city_authored_rect.position.x*factor+center_delta.x
	city.position.y += (city_authored_rect.size.y*factor-city.size.y)
	city.position.x += (frame.x-city.size.x)*(skyline_offset-0.34)
	plane.size = plane_authored_rect.size*factor
	var descent := smoothstep(7.15, 9.68, flight_time)
	var landing: Vector2 = $Touchdown.position - plane_authored_rect.size * 0.5
	plane.position = plane_authored_rect.position.lerp(landing, descent)*factor+center_delta
	jet.rotation.y = lerpf(jet_attitude.y, 0.0, smoothstep(2.0, 8.5, flight_time))
	jet.rotation.x = jet_attitude.x - 0.11 * sin(PI * smoothstep(0.0, 7.0, flight_time))
	jet.rotation.z = jet_attitude.z + 0.06 * descent * (1.0 - smoothstep(9.66, 10.12, flight_time))
	var deployed := smoothstep(6.3, 7.22, flight_time)
	gear.visible = deployed > 0.0
	gear.scale.y = lerpf(0.22, 1.0, deployed)

	runway.size = frame
	var height := 720 if OS.has_feature("mobile") else 900
	var airport_pixels := Vector2i(roundi(height*frame.x/maxf(1.0,frame.y)),height)
	if airport_view.size != airport_pixels:
		airport_view.size = airport_pixels
	var dissolve := smoothstep(7.3, 7.90, flight_time)
	runway.modulate.a = dissolve
	runway.visible = dissolve > 0.0
	airport_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if runway.visible else SubViewport.UPDATE_DISABLED
	city.modulate.a = 1.0-dissolve
	var roll := clampf((flight_time - 7.3) / (INTRO_DURATION - 7.3), 0.0, 1.0)
	airport.position = approach_start.lerp($RunwayView/Rollout.position, roll)

	var air_gap := maxf(0.0,runway_surface_y()-wheel_y())
	var near_ground := smoothstep(0.0,0.98,descent)
	contact_shadow.visible = runway.visible and near_ground > 0.0
	contact_shadow.modulate.a = near_ground*dissolve
	contact_shadow.size = Vector2(124.0*factor+air_gap*0.55,16.0*factor+air_gap*.28)
	contact_shadow.position = Vector2(plane.get_rect().get_center().x,runway_surface_y())-contact_shadow.size*.5

	var sky_fit := maxf(factor,frame.x/sky_authored_rect.size.x)
	sky.size = sky_authored_rect.size*sky_fit
	sky.position = Vector2((frame.x-sky.size.x)*0.5,sky_authored_rect.position.y*factor)
	sky.position.x += minf(0.0,frame.x-sky.size.x)*progress*.16


func wheel_y() -> float:
	return plane.position.y+plane_camera.unproject_position(Vector3(0,-5,0)).y*plane.size.y/float(plane_view.size.y)


func runway_surface_y() -> float:
	return runway.position.y+airport_camera.unproject_position(Vector3.ZERO).y*runway.size.y/float(airport_view.size.y)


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
