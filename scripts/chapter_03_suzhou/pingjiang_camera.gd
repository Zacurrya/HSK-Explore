extends SubViewportContainer
## One live orthographic pass. Move parallel to the tile plane, with the same
## integer scroll as the 2D locations. Never aim at a passing building.
const PIXELS_PER_METRE := 24.0
const PLAQUE := Vector3(0, 105, 68) / PIXELS_PER_METRE
const CULL_MARGIN := 192.0

@onready var camera: Camera3D = $World/Camera
@onready var _camera_home := camera.position
@onready var district: Node3D = $World/District
@onready var sampans: Node3D = $World/SampanFleet

var _sampan_moorings: Array[float] = []

func track_sampans(clock: float) -> void:
	for i in sampans.get_child_count():
		var boat := sampans.get_child(i) as Node3D
		var sweep: float = boat.get_meta("excursion_px",78.0)
		# Keep the raised, empty hulls between the low bridge decks, where
		# clearance is believable. A boat never clips through the masonry.
		boat.position.x = _sampan_moorings[i] + sweep*sin(clock*.14+i*1.9)/PIXELS_PER_METRE
		boat.position.y = .04*sin(clock*2.4+i)
		boat.rotation.y = .08+.10*sin(clock*.7+i)
		boat.rotation.x = .045*sin(clock*2.1+i)

func _ready() -> void:
	# Never forward pointer events to the 3D layer; taps route on the 2D map.
	set_mouse_filter(Control.MOUSE_FILTER_IGNORE)
	for boat: Node3D in sampans.get_children():
		_sampan_moorings.append(boat.position.x)
	track_camera(position)

func map_point(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z * camera.basis.z.y) * PIXELS_PER_METRE

func track_camera(origin: Vector2) -> void:
	# Cancel the location host's scroll for this one native-resolution frame.
	position = origin
	# The authored camera sees map (0, 0) at its top left. At a fixed pitch
	# each world Z metre covers only sin(pitch) of a horizontal metre.
	var offset := Vector3(origin.x, 0, origin.y / camera.basis.z.y) / PIXELS_PER_METRE
	camera.position = _camera_home + offset
	# Coarse district culling, then Godot frustum-culls individual mesh parts.
	var bounds := Rect2(origin, size).grow(CULL_MARGIN)
	for boat: Node3D in sampans.get_children():
		boat.visible = bounds.has_point(map_point(boat.global_position))
	for prop: Node3D in district.get_children():
		prop.visible = bounds.has_point(map_point(prop.global_position))
		if prop.has_meta("plaque"):
			# The text stays a 2D label on the live 3D signboard.
			var label := prop.get_node(prop.get_meta("plaque")) as Label
			label.visible = prop.visible
			if prop.visible:
				var point := camera.unproject_position(prop.to_global(PLAQUE))
				label.position = (origin + point - label.size / 2).round()
				# Fade only the lettering as it passes beneath the objective HUD.
				label.self_modulate.a = smoothstep(24.0,38.0,size.y-point.y)
