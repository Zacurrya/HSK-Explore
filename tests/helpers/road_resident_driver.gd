extends RefCounted
## Exercise the real lesson UI where tests are walking the full campaign. Other
## tests isolate a legacy checkpoint with a small, deliberately fixed word bank.
const Residents := preload("res://scripts/journey/road_residents.gd")
const Lesson := preload("res://scripts/ui/road_resident_lesson.gd")

static func completed_local_turns_fixture(book, room:String) -> void:
	Residents.load_data()
	for item in Residents._rooms.get(room,[]):
		book.file.set_value(Residents.RECORDS,item.id,true)
		completed_written_fixture(book,item.id)
	# This explicitly SEEDED written fixture is for unrelated map tests, not curriculum evidence.
	# It must not introduce spoken words or change a boss score.

static func completed_written_fixture(book,id:String) -> void:
	for task in Residents.Written.tasks_for(id):
		var k:String=task[1]
		book.file.set_value(book.WRITTEN_MODELS,k,true)
		if task[0]=="review":
			book.file.set_value(book.WRITTEN_PASSED,k,true)

static func answer_written(panel) -> bool:
	var wanted:String=panel.written.answer if panel.page=="written_review" else ("Try again" if panel.page=="written_feedback" else "Continue")
	for button in panel.body.find_children("*","Button",true,false):
		if button.is_visible_in_tree() and not button.disabled and button.text==wanted:
			button.pressed.emit();return true
	return false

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
				"written_study","written_review","written_feedback":
					if not answer_written(panel):return false
				"opening","study","model","reply_context","feedback","sentence_feedback","handoff":
					var pressed:=false
					for button in panel.body.find_children("*","Button",true,false):
						if button.text=="Continue":
							button.pressed.emit()
							pressed=true
							break
					if not pressed:return false
				"listening":
					var voice=panel.ui.get_node_or_null("ListeningVoice")
					var wanted:String="Continue"
					if voice:
						wanted=preload("res://scripts/ui/listening_card.gd").find_question(voice.get_meta("question_id")).answer
					var pressed:=false
					for button in panel.body.find_children("*","Button",true,false):
						if button.text==wanted:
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

static func do_activity(game) -> void:
	if game.ui.has_node("PineStudy"):
		preload("res://tests/helpers/pine_study_driver.gd").complete(game)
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

static func answer_early_if_open(game) -> bool:
	for child in game.get_children():
		if child.get_script()==preload("res://scripts/ui/early_written_lesson.gd") and not child.is_queued_for_deletion():
			return answer_written(child)
	return false
