extends "res://tests/tianmen_stair_life.gd"
## Native summit encounter: correct chapter context, actual buttons on both
## layouts, and a reload between the two turns without redoing a 999-step climb.
const Book := preload("res://scripts/journey/word_book.gd")
const Road := preload("res://scripts/journey/beyond_wuhan.gd")
const Frames := preload("res://scripts/journey/chapter_trial_frames.gd")
const Driver := preload("res://tests/helpers/road_resident_driver.gd")
const FIRST := "tianmen_farewell:resident.yuanjiajie_ridge.Mei.1"
const SECOND := "tianmen_farewell:resident.tianmen_ladder.Grandpa.2"

func seed_summit_profile() -> void:
	var b := Book.new()
	b.file.set_value("wuhan_finale","complete",true)
	b.file.set_value("book","electric_moped",true)
	b.file.set_value(Road.SECTION,"active",8)
	b.complete_encounter("zjj.mei.photo")
	for room in ["wulingyuan_south_gate","golden_whip_stream","shuirao_simen","bailong_station","yuanjiajie_ridge","tianmen_ladder"]:
		Driver.completed_local_turns_fixture(b,room)
	var location:Node2D = preload("res://scenes/chapter_08_zhangjiajie/tianmen_ladder.tscn").instantiate()
	var summit:Vector2=location.get_node("Objectives/Call").position
	var layout:int=location.FEET_LAYOUT
	location.free()
	Road.remember(b,8,{"room":"tianmen_ladder","origin":"yuanjiajie_ridge","spawn":"Arrival","feet":summit,"feet_layout":layout})
	var sources:Array=JSON.parse_string(FileAccess.get_file_as_string(Frames.DIRECTORY+"tianmen_farewell.json"))
	for source in sources:
		var lesson:=Road.Residents.sentence_source(source.room,source.lesson)
		for word in lesson.answer:b.learn(word)
		b.record_sentence_practice(lesson.answer)

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	root.content_scale_size=root.size
	if phone:Input.emulate_mouse_from_touch=true
	seed_summit_profile()
	await new_chapter()
	assert(game.places.current.climbed(game.traveller.position)==999 and not game.book.encounter_completed(game.CALL))
	await use("Objectives/Call","talk")
	assert(not game.has_node("ChapterTrial"),"Do not interrupt Dad’s call")
	while game.mode=="talk":
		await choose(game.get_node("HUD/Note/Continue"))
	await use("Objectives/Call","resident")
	var panel=game.get_node("ChapterTrial")
	var ledger: String=panel.LEDGER
	await process_frame # A new modal needs layout even when screenshots are disabled.
	await shot("farewell-context")
	await choose(button(panel,"Continue"))
	await shot("farewell-first")
	var wrong:Array=panel.exercise.tiles.duplicate()
	wrong.reverse()
	for word in wrong:await choose(button(panel,word))
	await choose(button(panel,"Check"))
	assert(not game.book.file.get_value(ledger,FIRST,false))
	await choose(button(panel,"Try again"))
	for word in ["你","喜欢","哪个"]:await choose(button(panel,word))
	await choose(button(panel,"Check"))
	assert(game.book.file.get_value(ledger,FIRST,false))
	var feet:Vector2=game.traveller.position
	await new_chapter()
	assert(game.traveller.position==feet and game.book.encounter_completed(game.CALL))
	await use("Objectives/Call","resident")
	panel=game.get_node("ChapterTrial")
	assert(panel.exercise.id==SECOND.trim_prefix("tianmen_farewell:"))
	var history:Dictionary=game.book.records.duplicate(true)
	await process_frame # Let the resumed modal lay out before dispatching its tap.
	await choose(button(panel,"Continue"))
	await shot("farewell-second")
	for word in ["我","明年","还","来"]:await choose(button(panel,word))
	await choose(button(panel,"Check"))
	for i in 120:
		if is_instance_valid(current_scene) and current_scene!=game:break
		await process_frame
	var b:=Book.new()
	assert(is_instance_valid(current_scene) and current_scene.scene_file_path=="res://scenes/shared/journey.tscn")
	assert(Road.pending_arrival(b)==9 and b.file.get_value(ledger,SECOND,false) and b.records==history)
	print("PASS native Tianmen farewell: Dad first, two prior-practice turns, wrong answer, resume at the railing, existing ride, no added grade")
	unload_current_scene()
	await process_frame
	quit()
