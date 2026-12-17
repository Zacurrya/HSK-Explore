extends RefCounted
## One physical moped, parked only in the road room. Both implementations of
## movement use saved scene surfaces (never drawing a runtime lane).
const ROAD := "cq_yuzhong_roads"
const BIKE := preload("res://scripts/characters/player_moped.gd")
const NAV := preload("res://scripts/chapter_09_chongqing/street_walk.gd")
const MOTOR_PACE := 293.0
const GARAGE_RADIUS := 35.0
const FACING_DEFAULT := 3

var lanes := NAV.new()
var mounted := false
var bay := "shibati"
var parked_face := FACING_DEFAULT
var rider_texture: Texture2D
var parked_visual: Sprite2D
var rider_visual: Sprite2D
var riding_time := 0.0

func is_road(game) -> bool:
	return game.art.room==ROAD

func setup(game) -> void:
	# No duplicate bike at another entrance or inside a shop.
	mounted = false
	if not is_road(game):return
	lanes.setup(game.locations,"Rideable",MOTOR_PACE)
	parked_visual = Sprite2D.new()
	parked_visual.name = "ParkedMoped"
	parked_visual.texture = BIKE.VEHICLE
	parked_visual.hframes = 4
	parked_visual.vframes = 4
	parked_visual.offset.y = -BIKE.SIZE.y*.5+3
	parked_visual.z_index = 1
	game.locations.current.add_child(parked_visual)
	frame_parked(game)
	if not is_instance_valid(rider_visual):
		rider_visual = Sprite2D.new()
		rider_visual.name = "SeatedTraveller"
		rider_visual.hframes = 4
		rider_visual.vframes = 6
		rider_visual.offset.y = -BIKE.SIZE.y*.5+3
		rider_visual.hide()
		game.traveller.add_child(rider_visual)

func point(game, id:String, group:String) -> Vector2:
	return game.locations.point(group+"/"+id,Vector2.INF)

func parked_access(game) -> Vector2:
	return point(game,bay,"ParkingAccess")

func nearest_bay(game) -> String:
	var near := ""
	var distance := GARAGE_RADIUS
	for marker in game.locations.current.get_node("Parking").get_children():
		var d:float=marker.position.distance_to(game.art.feet)
		if d<distance and not lanes.route(game.art.feet,marker.position).is_empty():
			near = marker.name
			distance = d
	return near

func frame_parked(game) -> void:
	if is_instance_valid(parked_visual):
		parked_visual.position = point(game,bay,"Parking")
		parked_visual.frame_coords = Vector2i(parked_face,0)
		parked_visual.visible = not mounted

func frame(game, dt:float) -> void:
	game.player.visible = not mounted
	if not is_instance_valid(rider_visual):return
	rider_visual.visible = mounted
	if mounted:
		riding_time += dt
		var moving:bool = game.frame_distance>.02
		var phase := int(riding_time*BIKE.FPS)%4 if moving else BIKE.PARKED
		rider_visual.frame_coords = Vector2i(game.facing,phase)

func mount(game) -> void:
	if mounted or not is_road(game):return
	if game.art.feet.distance_to(parked_access(game))>29.0:return
	if rider_texture==null:
		rider_texture = ImageTexture.create_from_image(BIKE.compose(game.traveller_sheet))
		rider_visual.texture = rider_texture
	mounted = true
	game.pending = ""
	game.nav.path.clear()
	lanes.path.clear()
	game.art.feet = point(game,bay,"Parking")
	game.facing = parked_face
	game.frame_distance = 0.0
	riding_time = 0.0
	frame_parked(game)
	game._hud()

func dismount(game) -> void:
	if not mounted or not is_road(game):return
	var spot := nearest_bay(game)
	if spot.is_empty():return
	mounted = false
	bay = spot
	parked_face = game.facing
	lanes.path.clear()
	game.nav.path.clear()
	game.pending = ""
	game.art.feet = parked_access(game)
	game.frame_distance = 0.0
	frame_parked(game)
	game._hud()
