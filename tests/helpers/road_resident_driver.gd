extends RefCounted
## Exercise the real lesson UI where tests are walking the full campaign. Other
## tests isolate a legacy checkpoint with a small, deliberately fixed word bank.
const Residents := preload("res://scripts/journey/road_residents.gd")
const Lesson := preload("res://scripts/ui/road_resident_lesson.gd")

static func completed_local_turns_fixture(book, room:String) -> void:
	Residents.load_data()
	for item in Residents._rooms.get(room,[]):
		book.file.set_value(Residents.RECORDS,item.id,true)
	# Do not introduce any words, credit a quiz or change a boss score.

static func walk_and_talk(game) -> bool:
	if game.chapter.resident.is_empty():return true
	var arrival:Vector2=game.art.feet
	var visits:=0
	while not game.chapter.resident.is_empty():
		if visits>8:return false
		visits+=1
		game.art.feet=Vector2(game.current.x,game.current.y)
		game.art.locations.sync_camera(game.art)
		game._interact()
		do_activity(game)
		var panel
		for child in game.get_children():
			if child is Lesson and not child.is_queued_for_deletion():panel=child;break
		if panel==null:return false
		for step in 80:
			if panel.closed:break
			match panel.page:
				"opening","study","model","feedback","sentence_feedback","handoff":
					var pressed:=false
					for button in panel.body.find_children("*","Button",true,false):
						if button.text=="Continue":
							button.pressed.emit()
							pressed=true
							break
					if not pressed:return false
				"recall":panel._check_word(panel.quiz_word,panel.cursor>=panel.focal.size())
				"build":
					for token in panel.frame.answer:panel.exercises._append_tile(token)
					panel.exercises._submit_sentence()
				_:return false
		if not panel.closed:return false
	game.art.feet=arrival
	return true

static func duel(game, chapter:int) -> void:
	var panel = game.get_node("ChapterDuel")
	assert(panel.key==str(chapter))
	for i in 3:
		var field = panel.ui.find_children("*","LineEdit",true,false)[0]
		field.text_submitted.emit(panel.answer)
	assert(panel.score==3)
	for button in panel.ui.find_children("*","Button",true,false):
		if button.text=="Continue":
			button.pressed.emit()
			return
	assert(false,"Missing score dismissal")

static func do_activity(game) -> void:
	var activity = game.ui.get_node_or_null("Activities")
	if activity:
		match activity.kind:
			"Album":
				for face in 3:
					activity.album[activity.prints.find(face)].pressed.emit()
					activity.album[activity.prints.rfind(face)].pressed.emit()
			"Photo":
				activity._process(1.4)
				activity.action.pressed.emit()
			"Market":
				for price in [4,8]:
					activity.packets[activity.copy.prices.find(price)].pressed.emit()
			"Pour":
				activity.action.pressed.emit()
				activity._process(1.65)
				activity.action.pressed.emit()
