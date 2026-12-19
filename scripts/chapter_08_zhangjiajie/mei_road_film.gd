extends CanvasLayer
## A skippable side-on travel passage; both bikes use their playable avatars.
signal finished
const Rider := preload("res://scripts/characters/player_moped.gd")
const Partner := preload("res://scripts/chapter_08_zhangjiajie/mei_bike_art.gd")
const Ride := preload("res://scripts/chapter_08_zhangjiajie/mei_ride.gd")
const LENGTH := 7.8
var elapsed := 0.0
var closing := false

func _ready() -> void:
	var player:Sprite2D=$Plane/Traveller
	player.texture=ImageTexture.create_from_image(Rider.compose(get_parent().art.traveller))
	player.centered=false
	player.offset=-Rider.CONTACT
	player.hframes=4
	player.vframes=6
	Partner.configure($Plane/Mei,true)
	$HUD/Place.text=Ride.copy.film_caption
	$HUD/Caption.text=Ride.copy.film_subtitle
	$HUD/Skip.pressed.connect(skip_shot)
	get_viewport().size_changed.connect(_cover)
	_cover()
	_pose()

func _cover() -> void:
	var extent:=get_viewport().get_visible_rect().size
	$Plane.position=(extent*.5).round()
	$Plane.scale=Vector2.ONE*maxf(extent.x/640.0,extent.y/360.0)

func _process(dt: float) -> void:
	if closing:return
	elapsed=minf(elapsed+dt,LENGTH)
	_pose()
	if elapsed>=LENGTH:_finish(false)

func _pose() -> void:
	var way := clampf((elapsed-.3)/(LENGTH-.8),0,1)
	var curve:Curve2D=$Plane/TravellersLane.curve
	var progress:=way*curve.get_baked_length()
	$Plane/Traveller.position=curve.sample_baked(progress).round()
	$Plane/Mei.position=curve.sample_baked(maxf(0,progress-84)).round()+Vector2(-22,-24)
	var phase:=int(elapsed*Rider.FPS)%4
	$Plane/Traveller.frame_coords=Vector2i(3,phase)
	$Plane/Mei.frame_coords=Vector2i(3,phase)
	$HUD/Veil.modulate.a=1.0-smoothstep(0,0.8,elapsed)

func _input(event: InputEvent) -> void:
	if closing:return
	var key := event as InputEventKey
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (key and key.pressed and not key.echo and key.keycode==KEY_E):
		get_viewport().set_input_as_handled()
		skip_shot()

func skip_shot() -> void:
	_finish(true)

func _finish(skipped: bool) -> void:
	if closing:return
	closing=true
	$HUD/Skip.disabled=true
	await create_tween().tween_property($HUD/Veil,"modulate:a",1.0,.2 if skipped else .42).finished
	finished.emit()
