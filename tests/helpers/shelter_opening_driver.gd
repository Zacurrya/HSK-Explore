extends RefCounted
## Finish the short atmospheric thought in tests which traverse the actual story.
static func complete(game) -> bool:
	var limit := Time.get_ticks_msec()+3000
	while not game.walking and Time.get_ticks_msec()<limit:
		for button in game.ui.find_children("*","Button",true,false):
			if button.is_visible_in_tree() and not button.disabled and button.text=="Continue":
				button.pressed.emit()
				break
		if not game.walking:
			await game.get_tree().process_frame
	return game.walking
