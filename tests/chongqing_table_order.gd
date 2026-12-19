extends "res://tests/chongqing_preview.gd"
## Independent restaurant fixture, including migrated saves, no assumed HSK credit.
const Route := preload("res://scenes/dev/chongqing_route.tscn")
const SaveSection := "chongqing_food_draft"
const Room := "cq_hotpot_shop"
const Side := "serve_other_table"
var phone := OS.get_environment("PHONE_VIEW")=="1"

func serving(one:bool,two:bool) -> void:
	var e:Node = game.locations.current.get_node("Environment")
	assert(e.get_node("TableOne/PortionA").visible==one)
	assert(e.get_node("TableOne/PortionB").visible==one)
	assert(e.get_node("TableTwo/PortionA").visible==two)

func hit(button: Button) -> void:
	assert(is_instance_valid(button) and button.visible and not button.disabled)
	if not phone:
		button.pressed.emit()
		return
	var tap := InputEventScreenTouch.new()
	tap.position = root.get_final_transform()*button.get_global_transform_with_canvas()*(button.size/2.0)
	tap.pressed = true
	Input.parse_input_event(tap)
	await process_frame
	tap = tap.duplicate()
	tap.pressed = false
	Input.parse_input_event(tap)
	await process_frame

func focus_table(key:String) -> void:
	if phone:
		use(key)
	else:
		walk(game.anchor(key))
		assert(game.active==key)
		var event:=InputEventKey.new();event.keycode=KEY_E;event.pressed=true
		root.push_input(event,true)
	assert(game.mode=="dialogue")

func run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(SAVE):quit(2);return
	snapshots=OS.get_environment("OUT")
	if phone:
		root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		root.size=Vector2i(844,390)
		Input.emulate_mouse_from_touch=true
	var seed:=ConfigFile.new()
	seed.set_value("onward_journey","ch9",{"room":Room,"spawn":"from_food_lane"})
	seed.set_value(SaveSection,"cook_listen_order",true)
	var residents:Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/road_residents/encounters.json"))
	for area in [Room,"cq_food_lane"]:
		for row in residents[area]:
			seed.set_value("road_residents_v1",row.id,true)
			# Seed previously completed study for this isolated hotpot fixture.
			for task in preload("res://scripts/journey/classic_written_route.gd").tasks_for(row.id):
				seed.set_value("classic_written_models_v1",task[1],true)
				if task[0]=="review":seed.set_value("classic_written_passed_v1",task[1],true)
	assert(seed.save(SAVE)==OK)
	var chapter:=Route.instantiate()
	chapter.campaign=true
	chapter.force_touch=phone
	change_scene_to_node(chapter)
	await scene_changed
	game=current_scene
	game.set_process(false)
	assert(game.art.room==Room)
	walk(game.locations.current.get_node("EncounterAnchors/table_two").position)
	await snap("01-right-table")
	if OS.get_environment("TABLE_BASELINE")=="1":
		assert(game.active.is_empty() and not game.action.visible)
		print("Baseline reproduces: no action at the right-hand table even after both orders were taught.")
		quit()
		return
	serving(false,false)
	assert(game.active==Side and game.action.visible and game.goal_key().is_empty() and not game.has_node("HUD/Compass"))
	var records:Dictionary=game.book.records.duplicate(true)
	focus_table(Side)
	await hit(button("Two portions"))
	assert(not game.food.completed(game,"table_two"))
	serving(false,false)
	await hit(button("One portion"))
	assert(game.food.completed(game,"table_two") and not game.food.completed(game,"serve_two_tables"))
	assert(not game.verbs().has("hotpot_seat") and game.goal_key()=="serve_two_tables")
	serving(false,true)
	await snap("02-right-served")
	# A partial right-first order is preserved on the existing exit and save.
	var before:=ConfigFile.new()
	assert(before.load(SAVE)==OK and before.get_value(SaveSection,"table_two",false))
	use("to_food_lane")
	assert(game.art.room=="cq_food_lane")
	use("to_hotpot_shop")
	assert(game.art.room==Room)
	serving(false,true)
	assert(not game.verbs().has(Side))
	focus_table("serve_two_tables")
	await hit(button("Two portions"))
	assert(game.food.completed(game,"table_one") and game.food.completed(game,"serve_two_tables"))
	assert(game.verbs().has("hotpot_seat"))
	serving(true,true)
	walk(Vector2(422,305))
	await snap("03-both-served")
	assert(game.book.records==records and game.book.attempts==0 and not game.food.completed(game,"share_hotpot"))
	# Old complete saves never had a separate right-table key.
	game.book.file.erase_section_key(SaveSection,"table_two")
	game.enter(Room,"from_food_lane")
	serving(true,true)
	assert(game.verbs().has("hotpot_seat") and not game.verbs().has(Side))
	print("Either-order meal: right first by native input, wrong answer does not serve, re-entry retains one dish, left adds two and opens the seat, old complete save intact. HSK ledger unchanged.")
	game.queue_free()
	await create_timer(.25).timeout
	quit()
