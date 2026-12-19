extends RefCounted
## Per-frame animation for Chapter 1 locations: the apron jet seen from the terminal strip and the
## maglev train and door on the platform. Authored sizes and heights stay fixed; only motion changes.
const JET_TRAVEL := 802
const JET_START_X := 158
const JET_SOURCE_WIDTH := 304.0
const JET_SOURCE_HEIGHT := 126.0
const SCREEN_WIDTH := 640


func fly_apron_jet(scene: Node2D, elapsed: float) -> void:
	var jet := scene.get_node_or_null("Environment/pudong_corridor/Environment/ApronJet") as TextureRect
	if jet == null:
		return
	var x := roundf(fposmod(elapsed * 34, JET_TRAVEL)) - JET_START_X
	if not jet.has_meta("base_size"):
		jet.set_meta("base_size", jet.size)
		jet.texture = jet.texture.duplicate()
	var base_size: Vector2 = jet.get_meta("base_size")
	var clipped_left := maxf(0, -x)
	var visible_width := minf(base_size.x - clipped_left, SCREEN_WIDTH - x - clipped_left)
	jet.visible = visible_width > 0
	if visible_width > 0:
		var crop := jet.texture as AtlasTexture
		jet.position.x = x + clipped_left
		jet.size.x = visible_width
		if crop != null:
			crop.region = Rect2(clipped_left * JET_SOURCE_WIDTH / base_size.x, 0, visible_width * JET_SOURCE_WIDTH / base_size.x, JET_SOURCE_HEIGHT)


## Slides the maglev along the platform and opens the departure door as the ride begins.
func pose_maglev_train(rolling_stock: Node, art) -> void:
	var train := rolling_stock.get_node("Render/Maglev") as Node3D
	train.position.x = art.maglev_platform_shift() / 24.0
	# The Train Door is a mesh in section 2, not a platform overlay.
	var door := train.get_node("Section2/DepartureDoor") as MeshInstance3D
	door.visible = art.ride >= 0.0
	var open_fraction := 1.0 - smoothstep(0.0, 0.18, art.ride)
	door.position.x = -2.25 * open_fraction if door.visible else 0.0
	door.position.z = -.24 * open_fraction if door.visible else 0.0
