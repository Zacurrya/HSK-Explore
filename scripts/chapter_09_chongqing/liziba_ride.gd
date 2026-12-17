extends Node2D
## Author-painted, fixed passenger-window composition, no simulated vehicle in film.
const PANORAMA := preload("res://assets/art/backgrounds/chongqing/liziba_ride.png")
var fraction := 0.0
var reversed := false

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("#252b36"))
	draw_style_box(_frame(),Rect2(29,25,582,283))
	var view := (1.0-fraction) if reversed else fraction
	draw_texture_rect_region(PANORAMA,Rect2(43,39,554,255),Rect2(roundf(view*620),0,554,256))
	draw_rect(Rect2(43,39,554,255),Color("#83919920"))
	var post := fposmod(351-view*560,750)-80
	draw_rect(Rect2(post,39,12,255),Color("#3c475e30"))
	for i in range(5):
		draw_rect(Rect2(38,279+i*5,564,5),Color("#48515a").darkened(.07*i))
	draw_rect(Rect2(40,294,560,3),Color("#9aa39a"))

func _frame() -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#151f2b")
	frame.border_color = Color("#697c82")
	frame.set_border_width_all(4)
	frame.set_corner_radius_all(13)
	return frame
