extends SubViewport
## Real hulls, bench-mounted travellers and bridge arches share one depth pass.
@onready var camera: Camera3D = $Camera
@onready var lesson: Node3D = $Fleet/PlayerSampan
@onready var passing: Node3D = $Fleet/PassingSampan
@onready var bridges: Node3D = $Bridges
@onready var seat_player: Sprite3D = $Fleet/PlayerSampan/Passenger
@onready var seat_tao: Sprite3D = $Fleet/PlayerSampan/Tao
@onready var seat_guide: Sprite3D = $Fleet/PlayerSampan/Guide
@onready var passing_mid: Sprite3D = $Fleet/PassingSampan/Middle
@onready var passing_one: Sprite3D = $Fleet/PassingSampan/Passenger
@onready var passing_two: Sprite3D = $Fleet/PassingSampan/Guide
@onready var oar: Node3D = $Fleet/PlayerSampan/Oar
@onready var _rider_heights := Vector3(seat_player.position.y,seat_tao.position.y,seat_guide.position.y)

func dress(traveller: Texture2D, tao: Texture2D, people: Texture2D) -> void:
	seat_player.texture = traveller
	seat_tao.texture = tao
	seat_guide.texture = people
	passing_mid.texture = people
	passing_one.texture = people
	passing_two.texture = people

func set_heading(face: int) -> void:
	# Crop the standing sprite at the knees and place it on the actual bench
	# instead of drawing feet above the gunwale. Existing wardrobe pixels stay.
	seat_player.region_rect.position.x = face * 64
	seat_tao.region_rect.position.x = face * 128
	seat_guide.region_rect.position.x = face * 128

func bridge_columns() -> PackedFloat32Array:
	var positions := PackedFloat32Array()
	for bridge: Node3D in bridges.get_children():
		positions.append(bridge.get_meta("chainage"))
	return positions

func track(main_point: Vector2, angle: float, far_point: Vector2, show_passing: bool, time: float, scroll := 0.0) -> void:
	lesson.position = _water(main_point+Vector2(0,15))
	lesson.rotation = Vector3(.025*sin(time*2.4), -.09+1.2*angle, -angle)
	passing.position = _water(far_point+Vector2(0,25))
	passing.rotation.y = .08+.06*sin(time*1.1)
	passing.visible = show_passing
	oar.rotation.z = -.53+sin(time*4)*.22
	var duck := 0.0
	for bridge: Node3D in bridges.get_children():
		var x: float = bridge.get_meta("chainage") - scroll
		var center: float = bridge.get_meta("river_y")
		bridge.visible = x > -180.0 and x < 820.0
		if bridge.visible:
			bridge.position = _water(Vector2(x, center))
		duck = maxf(duck,1.0-smoothstep(65.0,144.0,absf(x-main_point.x)))
	# Riders lean down as the boat enters the shadow, then resume the same
	# bench height as the bow clears it; the native rim and bridge occlude them.
	seat_player.position.y = _rider_heights.x - duck*.26
	seat_tao.position.y = _rider_heights.y - duck*.23
	seat_guide.position.y = _rider_heights.z - duck*.18

func _water(value: Vector2) -> Vector3:
	# Intersect the camera ray with the shared physical water plane. Both the
	# hand-painted water tiles and the foot of a bridge use this projection.
	var ray := camera.project_ray_origin(value)
	var direction := camera.project_ray_normal(value)
	return ray - direction * (ray.y / direction.y)
