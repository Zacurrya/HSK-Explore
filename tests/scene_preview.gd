extends SceneTree
## Run against a disposable user:// directory; seeds a mid-journey save.
const Catalog := preload("res://scripts/journey/scene_preview_catalog.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const PICKER := "res://scenes/ui/scene_preview_picker.tscn"
const MENU := "res://scenes/ui/main_menu.tscn"

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2)
		return
	var seed := ConfigFile.new()
	seed.set_value("book","avatar",3)
	seed.set_value("book","name","Mei")
	seed.set_value("book","look",[3,2,1,2,4,1,1])
	seed.set_value("book","checkpoint","S04")
	seed.set_value("book","chapter",4)
	seed.set_value("book","jiangnan","west_lake_walk")
	seed.set_value("book","words",{"水":{"level":2,"due":25,"hits":3,"places":[]}})
	seed.set_value("book","attempts",9)
	assert(seed.save(Book.SAVE)==OK)
	var immutable := FileAccess.get_file_as_bytes(Book.SAVE)
	change_scene_to_file(MENU)
	await scene_changed
	assert(current_scene.continue_button.visible)
	current_scene.get_node("Menu/Buttons/Actions/ScenePreviewButton").pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path == PICKER)
	assert(current_scene.get_node("%Identity").text == "As Mei")
	assert(current_scene.chapter.item_count == Catalog.GROUPS.size()+Catalog.DRAFTS.size())
	# The picker supports native keyboard focus and uses the same launch
	# button for mouse, touch, and controller acceptance.
	current_scene.chapter.select(1)
	current_scene.chapter.item_selected.emit(1)
	var picker = current_scene
	# A phone drag over a long chapter list actually scrolls it.
	var contact := InputEventScreenTouch.new()
	contact.index = 0
	contact.pressed = true
	picker._touch_area(contact)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.relative = Vector2(0,-96)
	picker._touch_area(drag)
	assert(picker.area.get_v_scroll_bar().value>0.0)
	contact.pressed = false
	picker._touch_area(contact)
	picker.area.select(6)
	picker.area.item_selected.emit(6)
	assert(picker.summary.text.begins_with("Bund promenade"))
	picker.play.grab_focus()
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	enter = enter.duplicate()
	enter.pressed = false
	root.push_input(enter)
	await scene_changed
	assert(current_scene.art.room == "day_bund" and current_scene.art.feet == Vector2(33,250))
	var live = current_scene
	var start: Vector2 = live.art.feet
	Input.action_press("ui_right")
	for i in 20:
		live.player_motion.tick(1.0/60.0)
	Input.action_release("ui_right")
	assert(live.art.feet.x > start.x and live.art.traveller != null)
	assert(live.book.avatar == 3 and live.book.player_name == "Mei")
	# Write actual sandbox progress and demonstrate that bytes cannot escape.
	assert(live.book.records.has("水"))
	live.book.learn("临时")
	live.book.complete_encounter("test.scene_preview")
	assert(live.book.encounter_completed("test.scene_preview"))
	live.book.file.set_value("book","checkpoint","S07")
	live.book.save()
	assert(FileAccess.get_file_as_bytes(Book.SAVE) == immutable)
	live.get_node("ScenePreviewStrip/Dock/SceneList").pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path == PICKER)
	assert(current_scene.area.get_selected_items()[0] == 6)
	await process_frame
	await process_frame
	var returned_list: ItemList = current_scene.area
	var returned_scroll := returned_list.get_v_scroll_bar()
	assert(returned_list.get_item_rect(6).end.y <= returned_scroll.value+returned_scroll.page+1.0)

	var journey := load("res://scenes/shared/journey.tscn") as PackedScene
	await _check_entrances_and_return(journey, immutable)
	if "--lifecycle-only" in OS.get_cmdline_user_args():
		print("Preview lifecycle: PASS")
		quit()
		return
	# Exhaustive chapter smoke tests below expect to begin in the picker.
	current_scene.get_node("Menu/Buttons/Actions/ScenePreviewButton").pressed.emit()
	await scene_changed
	var count := 0
	for group in Catalog.GROUPS:
		for entry in group[1]:
			var trip = journey.instantiate()
			trip.preview_entry = entry.duplicate()
			root.add_child(trip)
			if entry[2]=="pearl_gate_approach":
				# This entrance preview explicitly replays Gate 1, then opens outdoors.
				assert(is_instance_valid(trip.chapter.station_arrival_view))
				trip.chapter.station_arrival_view.skip_shot()
				for _frame in 180:
					if trip.walking and not trip.fade.busy: break
					await process_frame
				assert(trip.art.room=="day_pearl_forecourt" and trip.art.feet==Vector2(384,329))
			assert(trip.book.memory_only and trip.walking, str(entry))
			assert(trip.art.locations.current != null and trip.art.traveller != null, str(entry))
			var feet: Vector2 = trip.art.feet
			var camera := Vector2(float(trip.art.scroll()),float(trip.art.vertical_scroll()))
			assert(Rect2(12,45,616,315).has_point(feet-camera), str([entry,feet,camera]))
			var blockers: Array[Rect2] = trip.art.locations.authored_collisions()
			for box in blockers:
				assert(not box.grow(2).has_point(feet), str([entry, feet, box]))
			if entry[2]=="road_jingdezhen":
				var rain := trip.art.locations.current.get_node("Environment/RainField") as Node2D
				assert(trip.art.riding_moped and rain != null and rain.visible and rain.z_index>5)
				assert(trip.walking and not trip.book.file.get_value("book","jingdezhen_weather_opening_seen",false))
				assert(trip.rain_audio.playing and trip.rain_audio.stream.resource_name=="JingdezhenOutdoorRain")
				var before_raining: float = rain.elapsed
				await create_timer(.1).timeout
				assert(rain.elapsed>before_raining)
				var park:Vector2=trip.art.locations.current.get_node("Objectives/ParkMoped").position
				trip.art.feet=park
				trip.chapter.interact()
				assert(not trip.art.riding_moped and trip.art.locations.current.get_node("Environment/ParkedPlayerMoped").visible)
				trip.art.feet=trip.art.locations.current.get_node("Objectives/RainShelter").position
				trip.chapter.interact()
				for frame in 120:
					await process_frame
					if trip.chapter.stage=="road_jingdezhen_shelter" and not trip.fade.busy:break
				assert(trip.art.room=="jingdezhen_rain_interior" and not trip.art.riding_moped)
				assert(not trip.art.locations.current.has_node("Environment/RainField"))
				assert(trip.book.memory_only and FileAccess.get_file_as_bytes(Book.SAVE)==immutable)
			if entry[2]=="suzhou_station":
				# Native concourse -> waiting room exit, no train cinematic.
				trip.art.feet = Vector2(64,520)
				assert(trip.chapter.near_exit()=="suzhou_waiting_room")
				trip.chapter.interact()
				for i in 90:
					await process_frame
					if trip.art.room=="day_suzhou_waiting_room":
						break
				assert(trip.art.room=="day_suzhou_waiting_room")
				assert(trip.book.memory_only)
			count += 1
			print("Preview entry: ", entry[0], " at ", feet)
			trip.queue_free()
			await process_frame
	assert(count>=35)
	for group_idx in Catalog.DRAFTS.size():
		for i in Catalog.DRAFTS[group_idx][1].size():
			var row: Array = Catalog.DRAFTS[group_idx][1][i]
			if row[1]=="chapter":continue
			var previews = current_scene
			var group_index := Catalog.GROUPS.size()+group_idx
			previews.chapter.select(group_index)
			previews.chapter.item_selected.emit(group_index)
			previews.area.select(i)
			previews.area.item_selected.emit(i)
			assert("Story save stays untouched" in previews.summary.text)
			previews.play.pressed.emit()
			await scene_changed
			var route = current_scene
			assert(route.scene_file_path==row[2] and route.book.memory_only)
			assert(route.book.avatar==3 and route.book.player_name=="Mei")
			route.book.learn("临时")
			route.book.save()
			assert(FileAccess.get_file_as_bytes(Book.SAVE)==immutable)
			var close := route.get_node("HUD/Close" if row[1]=="campaign_preview" else "Overlay/Leave") as Button
			close.pressed.emit()
			await scene_changed
			assert(current_scene.scene_file_path==PICKER)
			assert(current_scene.chapter.selected==group_index and current_scene.area.get_selected_items()[0]==i)
	print("Scene preview: PASS (", count, " ordinary entrances plus draft picks)")
	quit()

func _check_entrances_and_return(journey: PackedScene, immutable: PackedByteArray) -> void:
	for args in [
		[["Jet bridge", "arrival", "S02"], "S02"],
		[["Arrivals", "airport", "welcome"], "welcome"],
		[["Shop", "shop", "convenience_store"], "convenience_store"],
	]:
		var trip = journey.instantiate()
		trip.preview_entry = args[0]
		change_scene_to_node(trip)
		await scene_changed
		assert(trip.book.memory_only and trip.walking)
		assert(trip.get_node("ScenePreviewStrip").visible)
		assert(trip.ui.is_visible_in_tree() and trip.art.locations.current != null)
		match args[0][1]:
			"arrival": assert(trip.current.source == args[1])
			"airport": assert(trip.chapter.active and trip.chapter.stage == args[1])
			"shop": assert(trip.art.room == args[1])
		assert(FileAccess.get_file_as_bytes(Book.SAVE) == immutable)
		var escape := InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.pressed = true
		root.push_input(escape)
		await scene_changed
		assert(current_scene.scene_file_path == PICKER)
		assert(not current_scene.get_node("%Identity").text.is_empty())
		assert(FileAccess.get_file_as_bytes(Book.SAVE) == immutable)

	# An unavailable target must leave the host and report via the picker,
	# without falling through to new-game startup or persisting a stop.
	var unavailable = journey.instantiate()
	unavailable.preview_entry = ["Missing destination", "chapter", "not_a_route_id"]
	change_scene_to_node(unavailable)
	for frame in 12:
		await process_frame
		if current_scene != null and current_scene.scene_file_path == PICKER and "unavailable" in current_scene.summary.text:
			break
	assert(current_scene.scene_file_path == PICKER and "unavailable" in current_scene.summary.text)
	current_scene.get_node("%Back").pressed.emit()
	await scene_changed
	assert(current_scene.scene_file_path == MENU and current_scene.continue_button.visible)
	assert(not current_scene.book.memory_only and not current_scene.book.encounter_completed("test.scene_preview"))
	assert(not current_scene.book.records.has("临时"))
	assert(FileAccess.get_file_as_bytes(Book.SAVE) == immutable)
