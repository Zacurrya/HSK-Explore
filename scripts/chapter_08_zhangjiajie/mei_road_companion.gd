extends Node2D
## Follow the rider in the adjacent part of the lane, never leading or steering their bike.
signal parked
const Appearance := preload("res://scripts/chapter_08_zhangjiajie/mei_appearance.gd")
const Bike := preload("res://scripts/chapter_08_zhangjiajie/mei_bike_art.gd")
const Rider := preload("res://scripts/characters/player_moped.gd")
@export var bay := Vector2(0,0)
@export var pavement := Vector2(0,0)
@export var lane_y := 330.0
@export var lane_limits := Vector2(-62,970)
var driver: Node2D
var arrival := false
var mounted := false
var elapsed := 0.0
var previous_driver := Vector2.ZERO
var direction := 1.0

func begin(art: Node2D, arriving: bool) -> void:
	driver=art
	arrival=arriving
	Appearance.use_walk_frames($Mei)
	$Mei.frame_coords=Vector2i(1,0)
	Bike.configure($Parked,false)
	Bike.configure($Rider,true)
	$Parked.position=bay
	$Mei.position=pavement
	previous_driver=driver.feet
	direction=1.0
	$Rider.position=Vector2(clampf(previous_driver.x-78.0,lane_limits.x,lane_limits.y),lane_y) if arriving and driver.riding_moped else bay
	mounted=driver.riding_moped
	_show_mount(mounted)
	show()

func _process(dt: float) -> void:
	if not is_instance_valid(driver):return
	if driver.riding_moped:
		if not mounted:
			mounted=true
			_show_mount(true)
		# Match the player's movement without putting the two sprites on top
		# of each other. The passable strip has a native authored lane height.
		var dx:float=driver.feet.x-previous_driver.x
		if absf(dx)>.15:direction=signf(dx)
		var x: float=clampf(driver.feet.x-direction*78.0,lane_limits.x,lane_limits.y)
		var target := Vector2(x,lane_y)
		var old:Vector2=$Rider.position
		$Rider.position=$Rider.position.move_toward(target,320.0*dt)
		var own_dx:float=$Rider.position.x-old.x
		if old.distance_squared_to($Rider.position)>.02:
			elapsed+=dt
			$Rider.frame_coords=Vector2i(3 if own_dx>=0 else 1,int(elapsed*Rider.FPS)%4)
		else:
			$Rider.frame_coords.y=Rider.PARKED
	elif mounted and arrival:
		# Ease into a different bay. The existing player parking control
		# still owns their own dismount and city entrance.
		$Rider.position=$Rider.position.move_toward(bay,138.0*dt)
		elapsed+=dt
		$Rider.frame_coords=Vector2i(3,int(elapsed*Rider.FPS)%4)
		if $Rider.position.distance_to(bay)<1.0:
			mounted=false
			_show_mount(false)
			parked.emit()
	previous_driver=driver.feet

func _show_mount(on_bike: bool) -> void:
	$Rider.visible=on_bike
	$Parked.visible=not on_bike
	$Mei.visible=not on_bike
