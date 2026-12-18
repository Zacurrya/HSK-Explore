extends SceneTree
## Isolated controller + native scene regression. No player save is touched.

class FakeBook:
	var records := {"水": {}, "茶": {}, "你好": {}, "missing": {}}
	var words := {"水": ["shuǐ","water"], "茶": ["chá","tea"], "你好": ["nǐ hǎo","hello"], "未学": ["wèi xué","unlearned"]}
	var file := ConfigFile.new()
	var saves := 0
	func save() -> void:
		saves += 1

class Host extends Control:
	const GOLD := Color("#ffcf76")
	const MINT := Color("#9ce6d8")
	var ui := Control.new()
	var book := FakeBook.new()
	var exited := false
	func _ready() -> void:
		add_child(ui)
		ui.size = Vector2(640,360)
		position = (get_viewport_rect().size - ui.size) / 2.0
	func _clear() -> void:
		for child in ui.get_children():
			ui.remove_child(child)
			child.queue_free()
	func _book() -> void:
		exited = true
		_clear()
	func _panel(_rect, _readable = false) -> void: pass
	func _label(_value,_rect,_px=14,_tint=Color.WHITE) -> void: pass
	func _back(_at,_handler) -> void: pass
	func _button(_value,_rect,_action,_focus=false) -> void: pass

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var Lantern = load("res://scripts/ui/lantern_practice.gd")
	for dimensions in [Vector2i(640,360),Vector2i(844,390),Vector2i(640,296)]:
		var viewport := SubViewport.new()
		viewport.size = dimensions
		root.add_child(viewport)
		var host := Host.new()
		viewport.add_child(host)
		var game = Lantern.new()
		game.game = host
		game.back = host._book
		game.start(true)
		# Exercise the same touch layout even on a non-touch test machine.
		if dimensions.x == 844 or dimensions.y == 296:
			game._stop()
			host._clear()
			game.touch = true
			game._start_falling()
		game.timer.stop()
		await process_frame
		await process_frame
		game._fit_playfield()
		await process_frame
		assert(game.playfield.size.is_equal_approx(Vector2(dimensions)), "Full viewport sizing")
		assert(game.playfield.get_global_rect().position.is_equal_approx(Vector2.ZERO))
		assert(game.hearts.get_child_count() == 3 and game.lives == 3)
		assert(game.field.get_global_rect().end.y <= game.playfield.get_global_rect().end.y)
		assert(game.arena.size.y >= 70)
		if game.touch:
			var keyboard: Control = game.playfield.get_node("%KeyboardSlot")
			assert(keyboard.get_global_rect().end.y <= game.playfield.get_global_rect().end.y + 1)
			assert(keyboard.get_global_rect().position.y >= game.field.get_global_rect().end.y)
		# More than ten correct answers, with only three learned words.
		for i in range(15):
			game._spawn_falling()
			assert(game.active.size() == 1)
			var word: String = game.active[0].word
			assert(host.book.records.has(word) and host.book.words.has(word))
			game._submit(host.book.words[word][1])
			assert(game.active.is_empty())
			assert(game.running and game.score == (i+1)*10 and game.lives == 3)
		# Wrong input should not deduct life; only a bottom collision does.
		game._spawn_falling()
		game._submit("not a matching answer")
		assert(game.lives == 3 and game.active.size() == 1)
		for i in range(3):
			if game.active.is_empty():
				game._spawn_falling()
			var item: Dictionary = game.active[0]
			var expected: String = host.book.words[item.word][1]
			item.node.position.y = game._ground_y()
			game._tick_falling(0.05)
			assert(game.lives == 2-i)
			assert(game.reveals.size() == 1)
			assert(game.reveals[0].label.text == expected)
			assert(game.hearts.get_child(2-i).modulate != Color.WHITE)
			# Miss stays visible before the game-over transition.
			assert(game.running)
			game.spawn_wait = 10
			game._tick_falling(2.0)
		assert(not game.running and game.score == 150)
		assert(host.book.file.get_value("practice",game.BEST_KEY,0) == 150)
		game.start(true)
		assert(game.running and game.score == 0 and game.lives == 3 and game.best_score == 150)
		game._leave()
		assert(host.exited and not game.running)
		viewport.queue_free()
		await process_frame
		print("Lantern survival checks passed: ",dimensions)
	quit()
