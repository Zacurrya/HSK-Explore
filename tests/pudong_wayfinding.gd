extends SceneTree
## Run with `godot --headless --script tests/pudong_wayfinding.gd`.

func _initialize() -> void:
	var scene := load("res://scenes/chapter_01_arrival/parts/t2_arrivals_2f.tscn").instantiate() as Node2D
	var lift_sign := scene.get_node("Sign3") as Label
	if lift_sign.text != "LIFT / STEP-FREE":
		printerr("The lift should be easy to distinguish from stairs and escalators.")
		quit(1)
		return
	var font := lift_sign.get_theme_font("font")
	var width := font.get_string_size(lift_sign.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lift_sign.get_theme_font_size("font_size")).x
	if width > lift_sign.size.x:
		printerr("The step-free sign exceeds its fascia width: ", width)
		quit(1)
		return
	for index in range(1, 7):
		if not scene.has_node("Sign%d" % index):
			printerr("Missing existing transfer route sign ", index)
			quit(1)
			return
	scene.free()
	print("Pudong step-free lift wayfinding fits and all three transfer routes remain signed.")
	quit()
