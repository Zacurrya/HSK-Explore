extends RefCounted
## Geographic approaches never replay incidentally on restore.
const PEAK := preload("res://scenes/chapter_05_huangshan/cinematics/huangshan_ridge.tscn")
const WEST_LAKE := preload("res://scenes/chapter_04_hangzhou/cinematics/west_lake_approach.tscn")
const MARKET := preload("res://scenes/chapter_06_jingdezhen/cinematics/jingdezhen_courtyard.tscn")

const PEARL := preload("res://scenes/chapter_02_shanghai/cinematics/pearl_first_approach.tscn")

static func film_for(from: String, destination: String) -> PackedScene:
	if from=="hangzhou_guesthouse" and destination=="west_lake_walk":
		return WEST_LAKE
	if from=="huangshan_clinic" and destination=="huangshan_summit":
		return PEAK
	if from in ["road_jingdezhen","arrival_kiln_lane"] and destination=="ceramics_district":
		return MARKET
	if from=="pearl_plaza_return" and destination=="pearl_gate_approach":
		return PEARL
	return null

static func seen_key(destination: String) -> String:
	# Keep the original watched flag in existing Shanghai saves.
	return "tower_ticket" if destination=="pearl_gate_approach" else destination
