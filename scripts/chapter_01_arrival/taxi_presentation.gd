extends Node2D
## Actual meshes shared by both taxi exterior shots and the cabin driver.
const TRIP_LENGTH := 3.65
@onready var exterior: TextureRect = $TaxiExterior
@onready var cabin: TextureRect = $TaxiDriver
@onready var car_view: SubViewport = $ExteriorView
@onready var driver_view: SubViewport = $DriverView
@onready var shell: Node3D = $ExteriorView/Vehicle
@onready var sun: DirectionalLight3D = $ExteriorView/Key
var trip := false
var trip_start := 0.0
var pick := Vector2.ZERO
var drop := Vector2.ZERO
var day_depart := -1.0

func start_trip(now: float, from: Vector2, destination: Vector2) -> void:
	pick = from
	drop = destination
	trip_start = now
	day_depart = -1.0
	trip = true

func end_trip(now: float) -> void:
	trip = false
	day_depart = now

func travelled(now: float) -> Vector2:
	return pick.lerp(drop,smoothstep(1.02,3.15,now-trip_start))

func camera_x(now: float, walker_x: float) -> float:
	var lead := smoothstep(1.04,1.48,now-trip_start)
	return lerpf(walker_x,travelled(now).x,lead)

func touring(now: float) -> bool:
	return trip and now>=trip_start+0.92

func sync(art) -> void:
	var busy_cab: bool = art.taxi_ride and art.residential
	if busy_cab!=cabin.visible:
		cabin.visible = busy_cab
		driver_view.render_target_update_mode = SubViewport.UPDATE_ONCE if busy_cab else SubViewport.UPDATE_DISABLED
	var live_car := false
	var daytime := false
	var steer := 0.0
	var pos := exterior.position
	if not art.taxi_ride and art.room=="S09-curb":
		var p := smoothstep(1.65,4.1,art.cab_time)
		pos = Vector2(lerpf(-170,367,p),244)
		steer = lerpf(-0.14,0.0,p)
		live_car = pos.x>-exterior.size.x
	elif art.room=="S09-hotel" and art.hotel_cab_start>=0.0:
		var time: float = art.elapsed-art.hotel_cab_start
		pos = Vector2(365.0+pow(maxf(0.0,time-3.0),1.5)*95.0,290)
		steer = smoothstep(3.0,4.8,time)*.22
		live_car = pos.x<640
	elif art.room=="day_lujiazui" and (trip or day_depart>=0.0):
		daytime = true
		var point := travelled(art.elapsed) if trip else drop
		if trip:
			point.x -= (1.0-smoothstep(0.0,.92,art.elapsed-trip_start))*330.0
		else:
			point.x += pow(maxf(0.0,art.elapsed-day_depart-.28),1.2)*315.0
		var lane: Vector2 = art.location_point("Objectives/TaxiLaneGround",Vector2(0,350))
		pos = Vector2(point.x-art.scroll()-exterior.size.x/2.0,lane.y-exterior.size.y+4)
		live_car = pos.x<640 and pos.x>-exterior.size.x
	if live_car:
		if not exterior.visible or not is_equal_approx(shell.rotation.y,steer) or not is_equal_approx(sun.light_energy,1.16 if daytime else .80):
			shell.rotation.y = steer
			sun.light_energy = 1.16 if daytime else .80
			car_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		exterior.position = pos
	elif exterior.visible:
		car_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	exterior.visible = live_car
