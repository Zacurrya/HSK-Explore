extends RefCounted
## Geographic approaches never replay incidentally on restore.
const PEAK := preload("res://scenes/chapter_05_huangshan/cinematics/huangshan_ridge.tscn")
const MARKET := preload("res://scenes/chapter_06_jingdezhen/cinematics/jingdezhen_courtyard.tscn")

const PEARL := preload("res://scenes/chapter_02_shanghai/cinematics/pearl_first_approach.tscn")

static func film_for(from: String, destination: String) -> PackedScene:
	if from=="huangshan_clinic" and destination=="huangshan_summit":
		return PEAK
	if from=="road_jingdezhen" and destination=="ceramics_district":
		return MARKET
	if from=="lujiazui_tower" and destination=="tower_ticket":
		return PEARL
	return null
