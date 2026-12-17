extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless --script tests/chapter_reel.gd

const SAVE := "user://pudong_words.cfg"
const MENU_PATH := "res://scenes/ui/main_menu.tscn"
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed += 1

func _run() -> void:
	if OS.get_environment("PUDONG_TEST") != "1" or FileAccess.file_exists(SAVE):
		push_error("Run the chapter reel regression with PUDONG_TEST=1 and a clean XDG_DATA_HOME.")
		quit(1)
		return
	change_scene_to_file(MENU_PATH)
	await scene_changed
	var screen = current_scene
	await process_frame
	check(screen.active_shot==1 and screen.fresh_button.visible and not screen.continue_button.visible,"New save opens at Pudong without Continue")
	check(root.gui_get_focus_owner()==screen.fresh_button,"New Game receives initial focus")
	var textures: Array[String] = []
	for id in range(1,8):
		var texture: Texture2D = screen.get_node("Panorama").texture
		var shot: Label = screen.get_node("Menu/ChapterReel/Shot")
		check(screen.active_shot==id and not textures.has(texture.resource_path),"Every carousel step activates a different texture")
		check(texture.get_size()==Vector2(640,360) and shot.get_minimum_size().x<=shot.size.x,"Plate and title fit the authored menu grid")
		textures.append(texture.resource_path)
		screen.reel_next.pressed.emit()
	check(screen.active_shot==1,"Next wraps from Wuhan to Pudong")
	screen.reel_previous.pressed.emit()
	check(screen.active_shot==7 and not FileAccess.file_exists(SAVE),"Previous wraps without creating a save")

	var save := ConfigFile.new()
	save.set_value("book","checkpoint","S02")
	save.set_value("book","chapter",4)
	save.set_value("book","words",{"中国":{"level":0,"due":0,"hits":0,"places":[],"review_after":0}})
	check(save.save(SAVE)==OK,"Write an isolated Hangzhou save fixture")
	var before := FileAccess.get_file_as_string(SAVE)
	change_scene_to_file(MENU_PATH)
	await scene_changed
	screen = current_scene
	await process_frame
	check(screen.active_shot==4 and screen.continue_button.visible and screen.new_game_button.visible and not screen.fresh_button.visible,"Saved Hangzhou game opens its own plate and both start controls")
	check(root.gui_get_focus_owner()==screen.continue_button,"Continue keeps initial focus")
	var actual_focus = screen.continue_button.get_node_or_null(screen.continue_button.focus_neighbor_right)
	check(actual_focus==screen.reel_previous and screen.reel_previous.get_node_or_null(screen.reel_previous.focus_neighbor_left)==screen.continue_button,"Keyboard/pad can enter and leave the reel")
	check(screen.reel_next.get_node_or_null(screen.reel_next.focus_neighbor_right)==screen.continue_button,"Right-arrow route back to menu exists")
	var selected: Array[int] = []
	screen.chapter_shot_selected.connect(func(id: int) -> void: selected.append(id))
	screen.reel_next.pressed.emit()
	check(selected==[5] and screen.book.file.get_value("book","chapter",0)==4 and FileAccess.get_file_as_string(SAVE)==before,"Viewing Huangshan emits its own chapter but cannot alter the Hangzhou save")
	var interactive_controls := ["PracticeButton","SoundButton","VoiceButton","ExitButton"]
	for id in interactive_controls:
		var button := screen.get_node("Menu/Buttons/Actions/"+id) as Button
		check(button != null and button.is_visible_in_tree() and not button.disabled,"Saved menu retains "+id)
	screen.new_game_button.grab_focus()
	screen.new_game_button.pressed.emit()
	check(screen.overlay.visible and not screen.reel.visible and root.gui_get_focus_owner()==screen.cancel,"New-game confirmation temporarily owns focus and hides the gallery")
	screen.reel_next.pressed.emit()
	check(screen.active_shot==5,"Background selection cannot move while confirmation is open")
	screen.cancel.pressed.emit()
	check(not screen.overlay.visible and screen.reel.visible and root.gui_get_focus_owner()==screen.new_game_button,"Cancel restores previous focus and selection")
	check(FileAccess.get_file_as_string(SAVE)==before,"Cancelling New Game leaves the save untouched")
	print("Chapter reel: 7 distinct plates, focus, modal, legacy actions and save preservation; failures: ",failed)
	unload_current_scene()
	for i in range(3):
		await process_frame
	quit(mini(failed,1))
