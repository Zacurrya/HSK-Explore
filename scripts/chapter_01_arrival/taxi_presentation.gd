extends Node2D
## Reuse the original painted taxi on three roads and the transparent cabin inside.
const TRIP_LENGTH := 3.65
const WHEEL_CONTACT := 72.0
@onready var exterior: TextureRect = $TaxiExterior
@onready var cabin: TextureRect = $TaxiCabin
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
	cabin.visible = art.taxi_ride and art.residential
	var live_car := false
	var pos := exterior.position
	if not art.taxi_ride and art.room=="S09-curb":
		var p := smoothstep(1.65,4.1,art.cab_time)
		pos = Vector2(lerpf(-170,367,p),244)
		live_car = pos.x>-exterior.size.x
	elif art.room=="S09-hotel" and art.hotel_cab_start>=0.0:
		var time: float = art.elapsed-art.hotel_cab_start
		pos = Vector2(365.0+pow(maxf(0.0,time-3.0),1.5)*95.0,290)
		live_car = pos.x<640
	elif art.room=="day_lujiazui" and (trip or day_depart>=0.0):
		var point := travelled(art.elapsed) if trip else drop
		if trip:
			point.x -= (1.0-smoothstep(0.0,.92,art.elapsed-trip_start))*330.0
		else:
			point.x += pow(maxf(0.0,art.elapsed-day_depart-.28),1.2)*315.0
		var lane: Vector2 = art.location_point("Objectives/TaxiLaneGround",Vector2(0,350))
		pos = Vector2(point.x-art.scroll()-exterior.size.x/2.0,lane.y-WHEEL_CONTACT)
		live_car = pos.x<640 and pos.x>-exterior.size.x
	if live_car:
		exterior.position = pos
	exterior.visible = live_car
