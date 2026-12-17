extends SceneTree

func _initialize() -> void:
	# Let the Sound autoload register before compiling the in-game controller.
	call_deferred("_run")

func _run() -> void:
	var Lantern := load("res://scripts/ui/lantern_practice.gd")
	assert(Lantern.english_matches("  CUP! ",["cup / glass"]))
	assert(Lantern.english_matches("glass",["cup / glass"]))
	assert(Lantern.english_matches("to buy",["buy"]))
	assert(Lantern.english_matches("buy",["to buy (something)"]))
	assert(Lantern.english_matches("thanks",["thank you; thanks"]))
	assert(not Lantern.english_matches("bei zi",["cup / glass"]))
	assert(not Lantern.english_matches("杯子",["cup / glass"]))
	assert(not Lantern.english_matches("car",["card"]))
	assert(not Lantern.english_matches("",["cup"]))
	print("Lantern English answer matching checks passed.")
	quit()
