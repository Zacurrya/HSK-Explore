extends Node2D

const Moped := preload("res://scripts/characters/player_moped.gd")
const Walkers := preload("res://assets/art/characters/crowds/local_walkers.png")
var elapsed := 0.0
var end: float
var turnout: Marker2D
var lane_y: float

func _ready() -> void:
	turnout = get_parent().get_node_or_null("Turnout")
	lane_y = $Taxi.position.y
	end = float(get_parent().get_meta("world_width")) + 120.0
	# Keep the short canal stretch clear of a second cab.
	$VillageCab.visible = $VillageCab.position.x < end
	var faces := Walkers.get_image()
	for rider in [$Courier, $Commuter]:
		var sheet := faces.get_region(Rect2i(0, int(rider.get_meta("person")) * 384, 256, 384))
		rider.texture = ImageTexture.create_from_image(Moped.compose(ImageTexture.create_from_image(sheet)))

func _process(delta: float) -> void:
	elapsed += delta
	for vehicle in get_children():
		vehicle.position.x = wrapf(vehicle.position.x + vehicle.get_meta("speed") * delta, -120.0, end)
		# Oncoming drivers follow the road around the lodge forecourt.
		if turnout and vehicle.get_meta("speed") < 0:
			var bend := smoothstep(turnout.position.x - 240.0, turnout.position.x, vehicle.position.x)
			vehicle.position.y = lerpf(lane_y, turnout.position.y, bend)
		if vehicle.region_enabled:
			vehicle.region_rect.position.y = int(elapsed * Moped.FPS) % 4 * Moped.SIZE.y
