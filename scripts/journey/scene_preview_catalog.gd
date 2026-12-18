extends RefCounted
## Explicitly supported, authored scene entrances in released chapters only.
## Entries are display label, controller mode and stable route ID.
const GROUPS := [
	["1 · Pudong", [
		["Pudong T2 jet bridge","arrival","S02"],
		["Arrivals concourse","airport","welcome"],
		["Passport hall","airport","documents"],
		["Baggage reclaim","airport","claim"],
		["Longyang Road ticket hall","arrival","S09-metro"],
	]],
	["2 · Shanghai", [
		["Hotel reception","chapter","lobby"],
		["7-Eleven","shop","convenience_store"],
		["East Nanjing Road","chapter","street"],
		["Yuyuan Bazaar","chapter","bazaar_find"],
		["Yu Garden","chapter","pond"],
		["Huangpu cycleway","chapter","cycle"],
		["Bund promenade","chapter","bund"],
		["Dongjin passenger cabin","chapter","ferry_cabin"],
		["Lujiazui plaza","chapter","lujiazui_arrival"],
		["Oriental Pearl entrance","chapter","pearl_gate_approach"],
		["Oriental Pearl observation deck","chapter","tower_view"],
		["Hongqiao main hall","chapter","gate_pair"],
		["Hongqiao Platform 8","chapter","rail_platform"],
	]],
	["3 · Suzhou", [
		["Hongqiao–Suzhou carriage","chapter","express"],
		["Express vestibule","chapter","express_vestibule"],
		["Express dining car","chapter","express_dining"],
		["Suzhou railway station","chapter","suzhou_station"],
		["Station waiting hall","chapter","suzhou_waiting_room"],
		["Pingjiang Road south entrance","chapter","south_end"],
		["Canal bridge","chapter","bridge"],
		["Shuangta Market noodle shop","chapter","suzhou_market"],
		["Noodle alley","chapter","suzhou_noodle_alley"],
		["Humble Administrator’s Garden","chapter","suzhou_garden"],
		["Lotus pond","chapter","suzhou_pond"],
		["Panmen · Dusk landing","chapter","panmen_quay"],
		["Wumen Bridge · Sunset","chapter","wumen_bridge"],
		["Panmen · Lantern quay","chapter","panmen_help"],
		["Suzhou repair yard","chapter","suzhou_moped_shop"],
	]],
	["4 · Hangzhou", [
		["Donghe canal landing","chapter","arrival_donghe"],
		["Guesthouse lane","chapter","hangzhou_guesthouse_lane"],
		["Guesthouse courtyard","chapter","hangzhou_guesthouse"],
		["West Lake walkway","chapter","west_lake_walk"],
		["Longjing tea village","chapter","longjing_tea_village"],
		["Tea shop","chapter","longjing_tea_shop"],
	]],
	["5 · Huangshan", [
		["Tangkou lodge approach","chapter","arrival_tangkou"],
		["Foothills lodge","chapter","huangshan_lodge"],
		["Mountain trailhead","chapter","huangshan_trailhead"],
		["Mountain shelter","chapter","huangshan_shelter"],
		["Trail clinic","chapter","huangshan_clinic"],
		["Huangshan viewpoint","chapter","huangshan_summit"],
	]],
	["6 · Jingdezhen", [
		["Rain road and shelter","chapter","road_jingdezhen"],
		["Kiln workers’ entrance","chapter","arrival_kiln_lane"],
		["Ceramics district","chapter","ceramics_district"],
		["Porcelain workshop","chapter","porcelain_workshop"],
		["Porcelain showroom","chapter","porcelain_showroom"],
		["Rice dumpling shop","chapter","jingdezhen_lunch_shop"],
		["Kiln courtyard","chapter","kiln_courtyard"],
		["Potter’s guest room","chapter","potters_room"],
	]],
	["7 · Wuhan", [
		["River road into Wuhan","chapter","road_wuhan"],
		["Optics Valley pedestrian street","chapter","optics_valley_pedestrian_street"],
		["Optics Valley skybridge","chapter","optics_valley_skybridge"],
		["Dream Plaza entrance hall","chapter","dream_plaza_ground_floor"],
		["Dream Plaza upper gallery","chapter","dream_plaza_upper_gallery"],
		["Dream Plaza food hall","chapter","dream_plaza_food_entertainment"],
		["Yellow Crane Tower approach","chapter","yellow_crane_approach"],
		["Tower · Crane mural","chapter","yellow_crane_floor_01"],
		["Tower · History gallery","chapter","yellow_crane_floor_02"],
		["Tower · Poetry gallery","chapter","yellow_crane_floor_03"],
		["Tower · Brush gallery","chapter","yellow_crane_floor_04"],
		["Yellow Crane Tower viewpoint","chapter","yellow_crane_floor_05"],
	]],
]
const DRAFTS := [
	["8 · Zhangjiajie", [
		["Zhangjiajie · Mei’s photograph","campaign_preview","res://scenes/dev/zhangjiajie_trail.tscn"],
		["Hunan countryside road","chapter","road_hunan"],
		["Forest Park south arrival","chapter","arrival_forest_gate"],
	]],
	["9 · Chongqing (preview)", [
		["Chongqing · From Liziba to Hongyadong","draft","res://scenes/dev/chongqing_route.tscn"],
		["Chongqing · Chaotianmen river walk","draft","res://scenes/dev/chaotianmen_walk.tscn"],
		["Liziba hillside arrival","chapter","arrival_liziba"],
	]],
]
static var last_chapter := 0
static var last_area := 0
static var notice := ""
