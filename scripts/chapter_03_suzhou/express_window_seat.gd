extends Node2D
## A real sideways window view, available from the quiet end of the buffet.
const Panorama := preload("res://scripts/chapter_03_suzhou/express_window.gd")
var seconds := 0.0
func _process(delta: float) -> void:
	seconds = fmod(seconds+delta,Panorama.TRAVEL_SECONDS)
	for n in Panorama.PANE_COUNT:
		var pane := get_node("ExpressWindow"+str(n)) as TextureRect
		var atlas := pane.texture as AtlasTexture
		atlas.region = Panorama.region(seconds,n)
