extends RefCounted
## Maps stable room keys to saved location scenes. Pure lookup data: no nodes, no state.
## Register new chapter locations here; LocationHost.scene_path delegates to resolve_scene_path.
const SCENE_ROOT := "res://scenes/"

const ZHANGJIAJIE_SCENES := ["wulingyuan_south_gate", "golden_whip_stream", "shuirao_simen", "bailong_station", "yuanjiajie_ridge", "tianmen_ladder"]
const ROAD_STOP_SCENES := ["suzhou_moped_shop", "road_hangzhou", "road_huangshan", "road_jingdezhen", "road_wuhan"]
## Continuous terminal sections are subassemblies, not transition destinations.
const TERMINAL_PARTS := ["pudong_gate", "pudong_corridor", "pudong_rest_area", "pudong_information", "pudong_baggage_passage", "pudong_customs", "pudong_rail_link", "link_walk_section_0", "link_walk_section_1", "link_walk_section_2"]

const CHAPTER_BY_SCENE := {
	"arrival_donghe": "chapter_04_hangzhou",
	"arrival_tangkou": "chapter_05_huangshan",
	"arrival_kiln_lane": "chapter_06_jingdezhen",
	"road_hunan": "chapter_08_zhangjiajie",
	"arrival_forest_gate": "chapter_08_zhangjiajie",
	"arrival_liziba": "chapter_09_chongqing",
	"hangzhou_station": "chapter_04_hangzhou",
	"hangzhou_guesthouse_lane": "chapter_04_hangzhou",
	"hangzhou_guesthouse": "chapter_04_hangzhou",
	"west_lake_walk": "chapter_04_hangzhou",
	"longjing_tea_village": "chapter_04_hangzhou",
	"longjing_tea_shop": "chapter_04_hangzhou",
	"huangshan_rail_arrival": "chapter_05_huangshan",
	"road_river_descent": "chapter_05_huangshan",
	"huangshan_lodge": "chapter_05_huangshan",
	"huangshan_trailhead": "chapter_05_huangshan",
	"huangshan_shelter": "chapter_05_huangshan",
	"huangshan_clinic": "chapter_05_huangshan",
	"huangshan_summit": "chapter_05_huangshan",
	"jingdezhen_station": "chapter_06_jingdezhen",
	"jingdezhen_rain_interior": "chapter_06_jingdezhen",
	"potters_room": "chapter_06_jingdezhen",
	"ceramics_district": "chapter_06_jingdezhen",
	"porcelain_workshop": "chapter_06_jingdezhen",
	"porcelain_showroom": "chapter_06_jingdezhen",
	"jingdezhen_lunch_shop": "chapter_06_jingdezhen",
	"kiln_courtyard": "chapter_06_jingdezhen",
	"wuhan_station": "chapter_07_wuhan",
	"yellow_crane_approach": "chapter_07_wuhan",
	"yellow_crane_floor_01": "chapter_07_wuhan",
	"yellow_crane_floor_02": "chapter_07_wuhan",
	"yellow_crane_floor_03": "chapter_07_wuhan",
	"yellow_crane_floor_04": "chapter_07_wuhan",
	"yellow_crane_floor_05": "chapter_07_wuhan",
	"dream_plaza_ground_floor": "chapter_07_wuhan",
	"dream_plaza_upper_gallery": "chapter_07_wuhan",
	"dream_plaza_food_entertainment": "chapter_07_wuhan",
	"optics_valley_pedestrian_street": "chapter_07_wuhan",
	"optics_valley_skybridge": "chapter_07_wuhan"
}

## Stable curriculum/room keys are independent of descriptive scene filenames.
const FILENAME_BY_KEY := {
	"S09-metro": "longyang_road_platform",
	"S09-line2-approach": "longyang_maglev_transfer",
	"S09-nanjing-platform": "east_nanjing_line2_arrival",
	"S09-line2-platform": "longyang_line2_boarding",
	"S09-exit": "east_nanjing_road_exit",
	"day_exit_exit": "line_10_exit",
	"day_hall_normal": "line_10_concourse",
	"day_platform_normal": "line_10_platform",
	"day_station_rank": "suzhou_south_square",
	"day_express_vestibule": "express_vestibule",
	"day_express_dining": "express_dining"
}

## Legacy room names that now share one native scene.
const KEY_ALIASES := {
	"S03": "immigration",
	"S05": "baggage_claim",
	"S09-night-street": "night_street",
	"S09-hotel": "hotel_exterior",
	"S09-curb": "nanjing_road_exit",
	"S02": "pudong_terminal",
	"S02-water": "pudong_terminal",
	"S04": "pudong_terminal",
	"S07": "pudong_terminal",
	"S08": "pudong_terminal",
	"customs": "pudong_terminal",
	"corridor": "pudong_terminal"
}

const SUZHOU_KEYS := ["day_pingjiang", "day_station_rank", "day_express", "day_express_vestibule", "day_express_dining", "day_canal"]
const ARRIVAL_KEYS := ["immigration", "baggage_claim", "day_welcome", "day_documents", "day_claim", "day_balcony", "nanjing_road_exit"]


## Turns a room (plus story stage) into the key of the scene that hosts it.
static func canonical_key(room: String, stage: String = "") -> String:
	var key: String = KEY_ALIASES.get(room, room)
	if room in ["day_hall", "day_platform", "day_exit"]:
		key += "_exit" if room == "day_exit" else "_normal"
	elif room == "day_train":
		key += "_west" if stage == "west_train" else "_normal"
	return key


static func resolve_scene_path(key: String) -> String:
	if key in ZHANGJIAJIE_SCENES:
		return SCENE_ROOT + "chapter_08_zhangjiajie/" + key + ".tscn"
	if key in ROAD_STOP_SCENES:
		return SCENE_ROOT + "shared/road_stops/" + key + ".tscn"
	if CHAPTER_BY_SCENE.has(key):
		return SCENE_ROOT + String(CHAPTER_BY_SCENE[key]) + "/" + key + ".tscn"
	var chapter := "chapter_02_shanghai"
	if key.begins_with("day_suzhou") or key in SUZHOU_KEYS:
		chapter = "chapter_03_suzhou"
	elif key.begins_with("S09") or key.begins_with("pudong") or key.begins_with("link") or key.begins_with("maglev") or key in ARRIVAL_KEYS:
		chapter = "chapter_01_arrival"
	var folder := chapter + "/"
	if key in TERMINAL_PARTS:
		folder += "parts/"
	var basename: String = FILENAME_BY_KEY.get(key, key)
	return SCENE_ROOT + folder + basename + ".tscn"
