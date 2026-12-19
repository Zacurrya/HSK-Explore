extends RefCounted
## Per-frame hookups for Chapter 2 locations: metro pillars rushing past the windows, clerk and
## Hongqiao walking blockers fed from the scene, and the hotel window and minibar fixtures.
const MORNING_WINDOW := preload("res://assets/art/backgrounds/hotel_morning.png")
const NIGHT_WINDOW_PATH := "res://assets/art/backgrounds/hotel_guest.png"
const NIGHT_WINDOW_CROP := Rect2(108, 15, 149, 126)
const MINIBAR_FRAME := Vector2(48, 56)


func scroll_metro_pillars(scene: Node2D, seconds_in_ride: float) -> void:
	var pillars := scene.get_node_or_null("Environment/MovingPillars") as Node2D
	if pillars != null:
		pillars.position.x = -int(fposmod(seconds_in_ride * 130, 160))


func feed_shop_blockers(art, blockers: Array[Rect2]) -> void:
	art.shop.set_obstacles(blockers)


func feed_hongqiao_blockers(art, blockers: Array[Rect2]) -> void:
	art.hongqiao.blocks.assign(blockers)


## Night or morning view through the guest-room window, and the minibar door frame.
func refresh_hotel_fixtures(scene: Node2D, art) -> void:
	_show_window_view(scene.get_node_or_null("Environment/WindowView") as TextureRect, art.day.stage == "wake")
	_show_minibar_frame(scene.get_node_or_null("Environment/Minibar") as TextureRect, art.minibar_open)


func _show_window_view(window: TextureRect, is_morning: bool) -> void:
	if window == null or not window.texture is AtlasTexture:
		return
	var window_atlas := window.texture as AtlasTexture
	if not window.has_meta("night_atlas"):
		window_atlas = window_atlas.duplicate() as AtlasTexture
		# Normalise the original reference crop only if it is the default recipe.
		if window_atlas.atlas.resource_path == NIGHT_WINDOW_PATH and window_atlas.region == NIGHT_WINDOW_CROP:
			var factor := window_atlas.atlas.get_size() / Vector2(640, 360)
			window_atlas.region = Rect2(NIGHT_WINDOW_CROP.position * factor, NIGHT_WINDOW_CROP.size * factor)
		window.set_meta("night_atlas", window_atlas)
		window.texture = window_atlas
	var night := window.get_meta("night_atlas") as AtlasTexture
	if is_morning:
		if (window.texture as AtlasTexture).atlas != MORNING_WINDOW:
			var day_atlas := night.duplicate() as AtlasTexture
			day_atlas.atlas = MORNING_WINDOW
			var factor := MORNING_WINDOW.get_size() / night.atlas.get_size()
			day_atlas.region = Rect2(night.region.position * factor, night.region.size * factor)
			window.texture = day_atlas
	elif window.texture != night:
		window.texture = night


func _show_minibar_frame(minibar: TextureRect, is_open: bool) -> void:
	if minibar == null or not minibar.texture is AtlasTexture:
		return
	var minibar_atlas := minibar.texture as AtlasTexture
	var region := Rect2(MINIBAR_FRAME.x if is_open else 0.0, 0, MINIBAR_FRAME.x, MINIBAR_FRAME.y)
	if minibar_atlas.region != region:
		minibar_atlas = minibar_atlas.duplicate() as AtlasTexture
		minibar_atlas.region = region
		minibar.texture = minibar_atlas
