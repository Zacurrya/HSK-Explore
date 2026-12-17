extends RefCounted
## One optional short east-bank ride, only after the existing dock lesson.
## Both outcomes resume the same tower approach; neither bypasses its lesson.
const FROM := "lujiazui_arrival"
const TO := "lujiazui_tower"
const PICKUP := "Objectives/TaxiPickup"
const DESTINATION := "SpawnPoints/TaxiDropOff"
var offered := false
var finishing := false

func can_offer(route) -> bool:
	var a = route.game.art
	return not offered and route.stage==FROM and route.data.next==TO and a.room=="day_lujiazui" \
		and is_instance_valid(a.taxi_stage) and a.location_point(PICKUP,Vector2.INF)!=Vector2.INF \
		and a.location_point(DESTINATION,Vector2.INF)!=Vector2.INF

func offer(route) -> void:
	if not can_offer(route):
		return
	offered = true
	var game = route.game
	game._clear()
	game._panel(Rect2(94,219,452,118))
	game._label("ORIENTAL PEARL TOWER",Rect2(108,227,420,20),13,game.MINT)
	game._label("Follow the river on foot, or take a short taxi ride.",Rect2(108,253,422,22),12)
	game._button("Walk",Rect2(108,290,198,30),route.enter.bind(TO),true)
	game._button("Take taxi",Rect2(334,290,198,30),_ride.bind(route))

func _ride(route) -> void:
	if route.stage!=FROM or not offered or finishing:
		return
	var game = route.game
	var a = game.art
	var taxi = a.taxi_stage
	if taxi.trip or a.room!="day_lujiazui":
		return
	var arrival: Vector2 = a.location_point(DESTINATION,Vector2.INF)
	var curb: Vector2 = a.location_point(PICKUP,Vector2.INF)
	if arrival==Vector2.INF or curb==Vector2.INF:
		route.enter(TO)
		return
	game._clear()
	taxi.start_trip(a.elapsed,curb,arrival)
	game._location_caption("Dongchang Road → Lujiazui Plaza")
	game._button("Skip ride",Rect2(13,14,89,26),_finish.bind(route))
	await game.get_tree().create_timer(taxi.TRIP_LENGTH).timeout
	if is_instance_valid(game) and taxi.trip:
		_finish(route)

func _finish(route) -> void:
	var game = route.game
	var a = game.art
	var taxi = a.taxi_stage
	if finishing or not taxi.trip or route.stage!=FROM:
		return
	finishing = true
	while game.fade.busy:
		await game.get_tree().process_frame
	game._clear()
	await game.fade.cross(func():
		var arrival: Vector2 = a.location_point(DESTINATION,a.feet)
		taxi.end_trip(a.elapsed)
		a.feet = arrival
		a.face = 2
		route.enter(TO)
	)
	finishing = false
