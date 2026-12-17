extends RefCounted
## Separate geographic approaches. Neither incidentally replays on restore.
const PEAK := preload("res://scenes/chapter_05_huangshan/cinematics/huangshan_ridge.tscn")
const MARKET := preload("res://scenes/chapter_06_jingdezhen/cinematics/jingdezhen_courtyard.tscn")

static func film_for(from: String, destination: String) -> PackedScene:
	if from=="huangshan_clinic" and destination=="huangshan_summit":
		return PEAK
	if from=="road_jingdezhen" and destination=="ceramics_district":
		return MARKET
	return null
