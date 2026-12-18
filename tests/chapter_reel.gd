extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chapter_reel.gd

const SAVE := "user://pudong_words.cfg"
const MENU_PATH := "res://scenes/ui/main_menu.tscn"
const EXPECTED := ["pudong","shanghai","suzhou","hangzhou","huangshan","jingdezhen","wuhan"]
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed += 1

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(SAVE):
		push_error("Run with PUDONG_TEST=1 and a clean XDG_DATA_HOME.")
		quit(1)
		return
	change_scene_to_file(MENU_PATH)
	await scene_changed
	var screen = current_scene
	await process_frame
	check(screen.active_shot==1 and screen.fresh_button.visible and not screen.continue_button.visible,"Fresh save opens at Pudong")
	check(root.gui_get_focus_owner()==screen.fresh_button,"New Game receives initial focus")
	check(not screen.has_node("Menu/ChapterReel") and not screen.has_method("_step_shot"),"No background cycling controls or handler")
	check(not FileAccess.file_exists(SAVE),"Opening the menu creates no progress save")
	for id in range(1,10):
		var save := ConfigFile.new()
		save.set_value("book","checkpoint","S02")
		save.set_value("book","chapter",id)
		save.set_value("book","words",{"中国":{"level":0,"due":0,"hits":0,"places":[],"review_after":0}})
		if id==2: save.set_value("book","settled_in",true)
		if id==3:
			save.set_value("book","first_night_complete",true)
			save.set_value("book","jiangnan","suzhou_station")
		if id>=8:
			save.set_value("wuhan_finale","complete",true)
			save.set_value("onward_journey","active",id)
			save.set_value("onward_journey","mountain_photo_trip",id==9)
		check(save.save(SAVE)==OK,"Write isolated save")
		var before := FileAccess.get_file_as_string(SAVE)
		change_scene_to_file(MENU_PATH)
		await scene_changed
		screen = current_scene
		await process_frame
		var texture: Texture2D = screen.get_node("Panorama").texture
		var expected_path: String = EXPECTED[id-1]+"_menu.png" if id<=7 else ("yuanjiajie_painted_overlook.png" if id==8 else "hongyadong_dusk.png")
		check(screen.active_shot==id and texture.resource_path.ends_with(expected_path),"Menu matches saved chapter %d" % id)
		check(screen.continue_button.visible and screen.new_game_button.visible,"Saved menu offers Continue and New Game")
		check(FileAccess.get_file_as_string(SAVE)==before,"Menu does not write progress")
		var button: Button = screen.sound_button
		check(button.text.is_empty() and button.icon!=null and button.anchor_right==1 and button.anchor_bottom==1,"Sound is an anchored icon-only button")
		check(screen.continue_button.get_node_or_null(screen.continue_button.focus_neighbor_right)==button,"Keyboard/pad can reach sound")
		screen.new_game_button.grab_focus()
		screen.new_game_button.pressed.emit()
		check(screen.overlay.visible and not button.visible and root.gui_get_focus_owner()==screen.cancel,"Confirmation hides sound and takes focus")
		screen.cancel.pressed.emit()
		check(not screen.overlay.visible and button.visible and root.gui_get_focus_owner()==screen.new_game_button,"Cancel restores control and focus")
		check(screen.active_shot==id and FileAccess.get_file_as_string(SAVE)==before,"Cancel does not change the chapter or progress")
	print("Saved chapter menus, no reel, sound layout, focus, modal; failures: ",failed)
	unload_current_scene()
	await process_frame
	quit(mini(failed,1))
