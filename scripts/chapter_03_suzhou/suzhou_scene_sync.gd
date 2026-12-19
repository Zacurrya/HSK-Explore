extends RefCounted
## Per-frame animation for Chapter 3 locations: the express-train window strip, and the Pingjiang
## district's canal koi, sampans and water tiles.
const ExpressWindow := preload("res://scripts/chapter_03_suzhou/express_window.gd")
const KoiSwim := preload("res://scripts/chapter_03_suzhou/koi_swim.gd")
const WATER_FRAMES := 4
const WATER_TICKS_PER_SECOND := 5


func scroll_express_windows(scene: Node2D, seconds_in_trip: float) -> void:
	var pane_index := 0
	for child in scene.get_node("Environment").get_children():
		if child.name.begins_with("ExpressWindow") and child is TextureRect:
			var pane := child as TextureRect
			var strip := pane.texture as AtlasTexture
			if strip == null:
				continue
			if not pane.has_meta("animated"):
				strip = strip.duplicate() as AtlasTexture
				pane.texture = strip
				pane.set_meta("animated", true)
			strip.region = ExpressWindow.region(seconds_in_trip, pane_index)
			pane_index += 1


func animate_pingjiang(scene: Node2D, art, camera_offset: Vector2) -> void:
	var district_view := scene.get_node_or_null("Environment/DistrictView")
	if district_view != null:
		district_view.track_sampans(art.elapsed)
		district_view.track_camera(camera_offset)
	var canal := scene.get_node_or_null("Environment/CanalMotion") as Node2D
	if canal != null:
		if not canal.has_meta("connected"):
			canal.draw.connect(_paint_canal_koi.bind(canal, art))
			canal.set_meta("connected", true)
		canal.queue_redraw()
	_step_water_tiles(scene, int(art.elapsed * WATER_TICKS_PER_SECOND))


func _step_water_tiles(scene: Node2D, tick: int) -> void:
	for child in scene.get_node("Environment").get_children():
		if child is TextureRect and child.name.begins_with("Water"):
			var water := child as TextureRect
			var crop := water.texture as AtlasTexture
			if crop == null:
				continue
			if not water.has_meta("animated"):
				crop = crop.duplicate() as AtlasTexture
				water.texture = crop
				water.set_meta("animated", true)
			var phase := int(water.position.y / 96) if water.position.y >= 544 else int(water.position.x / 128)
			var frame_width := mini(128, roundi(water.size.x))
			crop.region = Rect2(128 * ((tick + phase) % WATER_FRAMES) + (128 - frame_width), 64, frame_width, 96)


func _paint_canal_koi(canvas: Node2D, art) -> void:
	var t: float = art.elapsed
	var map: Dictionary = art.day.walks.rooms["day_pingjiang"]
	for i in 12:
		KoiSwim.paint(canvas, Vector2(int(map.bridges[i % 3]) + roundi(124 + 48 * sin(t * .55 + i * 3)), roundi(345 + 34 * sin(t * .85 + i))), t, i, cos(t * .55 + i * 3) >= 0.0)
	for i in 6:
		KoiSwim.paint(canvas, Vector2(656 + i * 28, 550 + int(fposmod(t * 20 + i * 137, 735))), t, i + 12, i % 2 == 0)
