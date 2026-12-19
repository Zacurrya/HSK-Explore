extends RefCounted
## Per-frame camera follow for the mounted location: mounts the scene for the session's room,
## scrolls the host, and runs the shared and chapter-specific scene sync for that frame.
const ArrivalSync := preload("res://scripts/chapter_01_arrival/arrival_scene_sync.gd")
const ShanghaiSync := preload("res://scripts/chapter_02_shanghai/shanghai_scene_sync.gd")
const SuzhouSync := preload("res://scripts/chapter_03_suzhou/suzhou_scene_sync.gd")
const RAIL_PLATFORM_KEYS := ["day_rail_platform", "day_suzhou_station"]

var _camera_host
var _camera_geometry
var _camera_actors
var _camera_prompts
var _arrival_sync := ArrivalSync.new()
var _shanghai_sync := ShanghaiSync.new()
var _suzhou_sync := SuzhouSync.new()


func _init(host, geometry, actors, prompts) -> void:
	_camera_host = host
	_camera_geometry = geometry
	_camera_actors = actors
	_camera_prompts = prompts


func follow_session(art) -> void:
	_camera_host.select(art.room, art.day.stage)
	_camera_host.visible = is_instance_valid(_camera_host.current) and not ((art.descending and art.room != "day_balcony") or art.desk or art.taxi_ride or (art.ride >= 0 and not art.maglev_rolling_on_platform()))
	if not _camera_host.visible:
		return
	var scene: Node2D = _camera_host.current
	_camera_actors.refresh_story_actors(art)
	var lane_traffic := scene.get_node_or_null("Environment/CycleLaneTraffic")
	if lane_traffic != null:
		lane_traffic.priority_position = art.feet - Vector2(_camera_geometry.world_origin_x(), 0)
	_camera_prompts.refresh_prompts(art)
	_scroll_to(art)
	_sync_scenery(scene, art)


func _scroll_to(art) -> void:
	var scene: Node2D = _camera_host.current
	var origin: float = _camera_geometry.world_origin_x()
	var scrolls_horizontally: bool = scene.get_meta("scroll_x", true)
	_camera_host.position = Vector2(origin - art.scroll() if scrolls_horizontally else 0.0, -art.vertical_scroll())
	if is_instance_valid(_camera_host.depth_traveller):
		_camera_host.depth_traveller.track(art, origin)
	var hotel_street = _camera_host.hotel_street_stage()
	if hotel_street != null:
		hotel_street.track(-_camera_host.position, art.feet)


## Moving scenery that depends on the camera or on session time, dispatched by the scene's chunks.
func _sync_scenery(scene: Node2D, art) -> void:
	if _camera_host.has_chunk("maglev_platform") or _camera_host.current_key in RAIL_PLATFORM_KEYS:
		var rolling_stock := scene.get_node_or_null("Environment/RollingStock")
		if rolling_stock != null:
			rolling_stock.track_map(-_camera_host.position)
			if _camera_host.has_chunk("maglev_platform"):
				_arrival_sync.pose_maglev_train(rolling_stock, art)
	if _camera_host.has_chunk("native_terminal_strip"):
		_arrival_sync.fly_apron_jet(scene, art.elapsed)
	if _camera_host.has_chunk("native_metro") and art.room == "day_train":
		_shanghai_sync.scroll_metro_pillars(scene, art.elapsed - art.day.started)
	if _camera_host.has_chunk("native_express"):
		_suzhou_sync.scroll_express_windows(scene, art.elapsed - (art.express_started if art.express_started >= 0.0 else art.day.started))
	if _camera_host.has_chunk("native_shop_clerk"):
		_shanghai_sync.feed_shop_blockers(art, _camera_geometry.blocker_rects())
	if _camera_host.has_chunk("native_hongqiao") and art.room == "day_rail":
		_shanghai_sync.feed_hongqiao_blockers(art, _camera_geometry.blocker_rects())
	if _camera_host.has_chunk("native_hotel_state"):
		_shanghai_sync.refresh_hotel_fixtures(scene, art)
	if _camera_host.has_chunk("native_pingjiang_full"):
		_suzhou_sync.animate_pingjiang(scene, art, -_camera_host.position)
