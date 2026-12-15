extends SceneTree
## Smoke test for the feature extraction; never modify an existing player save.
const Book := preload("res://scripts/journey/word_book.gd")
const SentenceInput := preload("res://scripts/ui/sentence_input.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var book := Book.new()
	assert(book.route.has("captain") and book.route.has("stops"))
	assert(book.route.tone_choices.size()==4)
	assert(book.route.tone_questions.size()==8)
	assert(SentenceInput.matches(book,"wo yao mian bao he shui","我要面包和水。","wǒ yào miàn bāo hé shuǐ _"))
	assert(SentenceInput.matches(book,"我要面包和水","我要面包和水。","wǒ yào miàn bāo hé shuǐ _"))
	assert(not SentenceInput.matches(book,"wo yao shui","我要面包和水。","wǒ yào miàn bāo hé shuǐ _"))
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var game = current_scene
	assert(game.hotel_journey.game==game)
	assert(game.airport_encounters.game==game)
	assert(game.transit_journey.game==game)
	assert(game.player_motion.game==game)
	assert(game.learning_exercises.game==game)
	assert(game.hotel_journey.content.size()>0 and game.airport_encounters.content.size()>0)
	assert(game.taxi_dialogue.content.origin_reply[1]=="我是美国人。")
	game.exercise = {"words":["水","茶"]}
	game.exercise_choices = ["茶","水"]
	game.exercise_selection = []
	game._translation_match()
	assert(game.ui.get_child_count()>0)
	game.queue_free()
	print("Runtime architecture smoke test passed")
	quit()
