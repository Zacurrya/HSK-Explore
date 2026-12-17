extends SceneTree
## Exercise the actual prompt, hint buttons, retry protection and resume logic.
const Duel := preload("res://scripts/ui/chapter_duel.gd")
const Book := preload("res://scripts/journey/word_book.gd")
var returns := 0

func _initialize() -> void:
	run.call_deferred()

func done() -> void:
	returns += 1

func click(panel,caption:String) -> void:
	for b in panel.ui.find_children("*","Button",true,false):
		if b.text==caption:
			b.pressed.emit()
			return
	assert(false,"Missing "+caption)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	var book := Book.new()
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Duel.DATA))
	for chapter in [3,4,5,6,8,9]:
		var key := str(chapter)
		if chapter==3:assert(not Duel.offer(root,book,chapter,done))
		for row in config[key][1]:
			if book.words.has(row[0]):book.learn(row[0])
		var prior := book.attempts
		assert(Duel.offer(root,book,chapter,done))
		var panel = root.get_node("ChapterDuel")
		var field = panel.ui.find_children("*","LineEdit",true,false)[0]
		field.text_submitted.emit("wrong")
		field.text_submitted.emit("wrong")
		assert(book.attempts==prior+1)
		click(panel,"Continue")
		panel.queue_free()
		await process_frame
		book = Book.new()
		assert(Duel.offer(root,book,chapter,done))
		panel = root.get_node("ChapterDuel")
		assert(panel.index==1 and panel.score==0)
		click(panel,"Need a hint?")
		click(panel,panel.answer+"   "+book.words[panel.answer][0])
		assert(panel.index==2 and panel.score==0 and book.attempts==prior+1)
		panel.ui.find_children("*","LineEdit",true,false)[0].text_submitted.emit(panel.answer)
		click(panel,"Continue")
		assert(book.file.get_value(Duel.GROUP,key,-1)==1 and book.attempts==prior+2)
		assert(not Duel.offer(root,book,chapter,done))
		await process_frame
	assert(returns==6)
	await create_timer(1.6).timeout
	print("Passed all six mini-bosses, first attempts, hints, interruption and score saves")
	quit()
