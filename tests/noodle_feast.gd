extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _press(g, caption: String) -> void:
	for button in g.ui.find_children("*","Button",true,false):
		if button.text==caption:
			button.pressed.emit()
			return
	assert(false,caption)

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	var game=load("res://scenes/shared/journey.tscn").instantiate()
	root.add_child(game)
	game._choose(1)
	game.stop=game.book.route.stops.size()
	game.chapter.active=true
	game.chapter.game=game
	game.chapter.enter("suzhou_market")
	assert(game.ui.z_index>game.art.locations.current.get_node("Environment/DiningTable_4").z_index)
	var followup: Array = game.chapter.data.followup
	var promised := false
	var shot_beat: Array = []
	var cook_beat: Array = []
	for beat in followup:
		if beat[0]=="say" and beat[2].begins_with("One bowl for you, two for me."):
			promised=true
		if beat[0]=="noodle_feast":
			assert(promised)
			shot_beat=beat
		if beat[0]=="noodle_cook":
			cook_beat=beat
	assert(shot_beat.size()==1 and cook_beat[3]=="热")
	var count := [0]
	var done := func():
		count[0]+=1
		game._clear()
	game.chapter.run([shot_beat],0,done)
	var meal: Control = game.ui.get_node("NoodleFeast")
	assert(meal.get_node("PlayerBowl").visible and not meal.get_node("EmptyOne").visible)
	meal.pose_at(.62)
	assert(meal.get_node("Noodles").visible and meal.get_node("TaoBowl").visible)
	meal.pose_at(1.20)
	assert(meal.get_node("EmptyOne").visible and not meal.get_node("EmptyTwo").visible)
	meal.pose_at(2.8)
	assert(meal.get_node("EmptyOne").visible and meal.get_node("EmptyTwo").visible and not meal.get_node("TaoBowl").visible)
	_press(game,"Continue")
	assert(count[0]==1 and not game.chapter.suzhou.visited("suzhou_market"))
	# The main recipe can be completed without accepting the cook's optional beat.
	game.chapter.run([cook_beat],0,done)
	_press(game,"Continue")
	assert(count[0]==2)
	# A learner who knows hot can retrieve it; an unknown word is introduced instead.
	game.book.learn("热")
	var initial: int = game.book.records["热"].hits
	game.chapter.run([cook_beat],0,done)
	_press(game,"Practise with Auntie")
	var field := root.gui_get_focus_owner()
	assert(field is LineEdit and game.answer=="热")
	field.text_submitted.emit("re")
	assert(count[0]==3 and game.book.records["热"].hits==initial+1)
	game.book.records.erase("热")
	game.chapter.run([cook_beat],0,done)
	_press(game,"Practise with Auntie")
	assert(game.book.records.has("热") and game.book.records["热"].hits==0 and count[0]==3)
	_press(game,"Continue")
	assert(game.book.records.has("热") and count[0]==4)
	assert(not game.chapter.suzhou.visited("suzhou_market"))
	game.chapter.enter("together",true)
	assert(game.ui.z_index==0)
	game.queue_free()
	await create_timer(1.4).timeout
	print("Tao’s two-bowl cutaway and optional cook recall/introduction passed without changing order progress")
	quit()
