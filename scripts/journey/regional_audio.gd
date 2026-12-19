extends RefCounted
## Regional score and acoustic beds are only for the playable world.
## All players retain the Master mute and the existing lesson-volume duck.
const MUSIC := "res://assets/audio/music/exploration/"
const BEDS := "res://assets/audio/ambience/exploration/"
const BY_CHAPTER := {3:"suzhou",4:"hangzhou",5:"huangshan",6:"jingdezhen",7:"wuhan"}
const BY_ROOM := {
	"arrival_forest_gate":"huangshan","arrival_liziba":"wuhan",
	"day_suzhou_noodle_alley":"suzhou","day_suzhou_yuan_bridge":"suzhou",
	"day_street":"shanghai","day_hall":"shanghai","day_platform":"shanghai",
	"day_exit":"shanghai","day_cycle":"shanghai","day_bund":"shanghai","day_garden":"shanghai",
	"day_yuyuan_bazaar":"shanghai","day_lujiazui":"shanghai","day_pearl_forecourt":"shanghai","day_pearl_lobby":"shanghai",
	"day_pearl_deck":"shanghai","day_ferry_cabin":"shanghai","day_huangpu_ferry":"shanghai",
	"day_transfer":"shanghai","day_rail":"shanghai","day_rail_platform":"shanghai",
	"day_suzhou_station":"suzhou","day_station_rank":"suzhou","day_canal":"suzhou",
	"day_suzhou_panmen_lane":"suzhou","day_suzhou_panmen":"suzhou","day_suzhou_wumen":"suzhou","day_pingjiang":"suzhou","day_suzhou_market":"suzhou","day_suzhou_garden":"suzhou",
	"day_suzhou_pond":"suzhou","day_suzhou_waiting_room":"suzhou","day_suzhou_information":"suzhou",
}
const ACOUSTICS := {
	"arrival_donghe":"canal","arrival_tangkou":"mountain","arrival_kiln_lane":"market","arrival_forest_gate":"mountain","arrival_liziba":"city",
	"day_street":"city","day_bund":"waterfront","day_cycle":"waterfront",
	"day_garden":"lake","day_yuyuan_bazaar":"market","day_lujiazui":"city","day_pearl_forecourt":"city",
	"day_ferry_cabin":"waterfront","day_huangpu_ferry":"waterfront",
	"day_station_rank":"city","day_canal":"canal","day_suzhou_panmen_lane":"canal","day_suzhou_panmen":"canal","day_suzhou_wumen":"canal","day_pingjiang":"canal",
	"day_suzhou_yuan_bridge":"canal","day_suzhou_market":"market","day_suzhou_garden":"lake","day_suzhou_pond":"lake",
	"road_hunan":"mountain","road_hangzhou":"lake","road_huangshan":"mountain","road_river_descent":"mountain","road_jingdezhen":"mountain","road_wuhan":"city",
	"hangzhou_guesthouse_lane":"lake","west_lake_walk":"lake","longjing_tea_village":"lake",
	"huangshan_trailhead":"mountain","huangshan_summit":"mountain",
	"ceramics_district":"market","porcelain_workshop":"kiln",
	"porcelain_showroom":"kiln","kiln_courtyard":"kiln","jingdezhen_lunch_shop":"market",
	"yellow_crane_approach":"city","yellow_crane_floor_05":"mountain",
	"optics_valley_pedestrian_street":"city","optics_valley_skybridge":"city",
	"dream_plaza_ground_floor":"market","dream_plaza_upper_gallery":"market",
	"dream_plaza_food_entertainment":"market","dream_plaza_snow_leisure":"market",
}
const WALK_GAIN := -11.0
const BED_GAIN := -16.0
const CROSS := 0.60
var zone := ""
var bed_key := ""
var bed: AudioStreamPlayer
var fade_elapsed := CROSS
var bed_gain := BED_GAIN
var outgoing: AudioStreamPlayer

func enter(game, room: String, chapter: int = 0) -> bool:
	var next: String = BY_CHAPTER.get(chapter,BY_ROOM.get(room,""))
	if next.is_empty():
		leave(game)
		return false
	if zone!=next or game.music.stream==null or not game.music.stream.resource_path.ends_with("/"+next+".ogg"):
		if is_instance_valid(outgoing):
			outgoing.queue_free()
		if game.music.playing and game.music.stream!=null:
			outgoing = AudioStreamPlayer.new()
			outgoing.name = "PreviousScore"
			outgoing.stream = game.music.stream
			outgoing.bus = game.music.bus
			outgoing.volume_db = game.music.volume_db
			game.add_child(outgoing)
			outgoing.play(game.music.get_playback_position())
			_retire(outgoing)
		zone = next
		game.walking_music_db = WALK_GAIN
		game.music.stream = load(MUSIC+zone+".ogg")
		game.music.volume_db = -46.0
		game.music.play()
		fade_elapsed = 0
	var next_bed: String = ACOUSTICS.get(room,"")
	if next_bed!=bed_key:
		if is_instance_valid(bed):
			_retire(bed)
		bed = null
		bed_key = next_bed
		if not bed_key.is_empty():
			bed = AudioStreamPlayer.new()
			bed.name = "ExplorationAmbience"
			bed.stream = load(BEDS+bed_key+".ogg")
			bed.volume_db = -50
			game.add_child(bed)
			bed.play()
	bed_gain = BED_GAIN
	if room in ["day_ferry_cabin","porcelain_showroom","jingdezhen_lunch_shop"] or room.begins_with("dream_plaza"):
		bed_gain -= 5.0
	return true

func tick(game, delta: float) -> void:
	if is_instance_valid(bed):
		bed.volume_db = move_toward(bed.volume_db,bed_gain if game.walking else bed_gain-9.0,delta*47.0)
	if zone.is_empty() or fade_elapsed>=CROSS:
		return
	fade_elapsed = minf(CROSS,fade_elapsed+delta)
	var target: float = game.walking_music_db if game.walking else game.walking_music_db-9.0
	var amount := sin(fade_elapsed/CROSS*PI*0.5)
	game.music.volume_db = target+linear_to_db(maxf(0.025,amount))

func leave(_game) -> void:
	if is_instance_valid(bed):
		_retire(bed)
	bed = null
	bed_key = ""
	zone = ""
	fade_elapsed = CROSS

func _retire(player: AudioStreamPlayer) -> void:
	var fade := player.create_tween()
	fade.tween_property(player,"volume_db",-54.0,CROSS)
	fade.tween_callback(player.queue_free)
