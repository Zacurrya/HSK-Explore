extends RefCounted
## Same-bank journeys show in both directions. No "seen" flag, extra stop or save mutation.
const PAIRS := [
	["road_wuhan","optics_valley_pedestrian_street",preload("res://scenes/chapter_07_wuhan/cinematics/district_transfer.tscn")],
	["optics_valley_skybridge","dream_plaza_ground_floor",preload("res://scenes/chapter_07_wuhan/cinematics/baotong_line_two.tscn")],
	["dream_plaza_food_entertainment","yellow_crane_approach",preload("res://scenes/chapter_07_wuhan/cinematics/wuluo_taxi.tscn")]
]

static func between(from: String,to: String) -> PackedScene:
	for leg in PAIRS:
		if (leg[0]==from and leg[1]==to) or (leg[0]==to and leg[1]==from):
			return leg[2]
	return null
