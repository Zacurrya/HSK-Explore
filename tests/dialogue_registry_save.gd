extends SceneTree
## Exercise the actual WordBook against a seeded legacy save in a disposable
## user data directory. No player save is overwritten.
const Book := preload("res://scripts/journey/word_book.gd")
const Catalog := preload("res://scripts/journey/dialogue_catalog.gd")

func _initialize() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	var old := ConfigFile.new()
	old.set_value("book","attempts",7)
	old.set_value("book","checkpoint","S05")
	old.set_value("book","name","Legacy traveller")
	old.set_value("book","words",{"水":{"level":2,"due":123,"hits":1,"places":["S02"],"review_after":8}})
	old.set_value("dialogue_completed","shanghai.street.0",true)
	old.set_value("street","Florist",true)
	assert(old.save(Book.SAVE) == OK)
	var book := Book.new()
	assert(book.player_name == "Legacy traveller" and book.attempts == 7)
	assert(book.records["水"].hits == 1 and book.encounter_completed("shanghai.street.0"))
	assert(book.file.get_value("book","checkpoint") == "S05")
	assert(book.coverage().total == 300)
	var catalog := Catalog.new()
	assert(Catalog.completed(book,catalog.get_entry("shanghai.street.0")))
	assert(Catalog.completed(book,catalog.get_entry("shanghai.street.1")))
	var item := catalog.get_entry("arrival.encounter.0")
	assert(not Catalog.completed(book,item))
	Catalog.complete(book,item)
	var reloaded := Book.new()
	assert(reloaded.encounter_completed(item.dialogue_id))
	assert(reloaded.encounter_completed("shanghai.street.0"))
	assert(reloaded.records == book.records and reloaded.attempts == 7)
	assert(reloaded.file.get_value("book","checkpoint") == "S05")
	print("Legacy encounter flags, vocabulary, checkpoint and new completions survived reload")
	quit()
