extends SceneTree
## PUDONG_TEST=1 XDG_DATA_HOME=$(mktemp -d) godot --headless -s tests/seven_eleven.gd
## SHOP_CAPTURE=/unused/directory on a real display also saves native screenshots.
const STORE := "convenience_store"
const STOPS := ["S12-night-bread","S12-night-water","S12-night-cashier","S12-night-shop-exit"]
var game
var steps := 0
var typed := []
var seen := []
var saw_total := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):
		quit(2)
		return
	root.size = Vector2i(640,360)
	root.content_scale_size = root.size
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	game = current_scene
	game._choose(0)
	for word in ["我","和","水","五","块","你好","谢谢"]:
		game.book.learn(word)
	game.art.room = "S09-night-street"
	game.art.feet = Vector2(1680,240)
	game._night_walk("S12-night-street","SHANGHAI","Walk to 7-Eleven",1680,240)
	assert(game._near())
	game._interact()
	await _settle()
	assert(game.art.room==STORE and game.art.feet==Vector2(320,308))
	var host = game.art.locations
	var stage = host.current.get_node("Environment/ShopStage")
	_layout(host,stage)
	await _snap("arrival")
	for source in STOPS:
		assert(game.walking and game.current.source==source,str(game.current))
		var destination: Vector2 = host.point("Objectives/"+source,Vector2.ZERO)
		assert(destination==Vector2(game.current.x,game.current.y))
		_walk_to(destination)
		if source=="S12-night-water":
			stage.follow(game.art.feet)
			assert(stage.open)
			await create_timer(.35).timeout
			assert(stage.door.rotation.y<-.8)
		if source==STOPS.back():
			assert(game.art.marker_y-58>game.art.feet.y+8)
		await _snap(source)
		assert(game._near() and not game.action.disabled)
		seen.append(source)
		game._interact()
		await _cards()
	await _settle()
	assert(game.art.room=="S09-night-street" and game.current.source=="S12-night-price-guest")
	assert(steps>200 and seen==STOPS)
	for word in ["水","面包","多少","十"]:
		assert(word in typed, str(typed))
	assert(saw_total and "我要面包和水" in typed and "水多少钱" in typed)
	assert(not is_instance_valid(stage))
	print("7-Eleven passed: ",steps," movement ticks, ",seen,", typed ",typed,", ten yuan total, back outside.")
	game._clear()
	game.queue_free()
	await create_timer(.4).timeout
	quit()

func _settle() -> void:
	await process_frame
	while game.fade.busy:
		await process_frame
	await process_frame

func _layout(host, stage) -> void:
	assert(host.uses_native_click_navigation() and host.collision_rects().size()==4)
	var floor_layer: TileMapLayer = host.current.get_node("Environment/ShopTiles/Floor")
	var wall: TileMapLayer = host.current.get_node("Environment/ShopTiles/BackWall")
	assert(floor_layer.get_used_cells().size()==140 and wall.get_used_cells().size()==100)
	var atlas := floor_layer.tile_set.get_source(1) as TileSetAtlasSource
	assert(atlas.get_tiles_count()==24 and atlas.texture_region_size==Vector2i(32,32))
	assert(atlas.margins==Vector2i.ZERO and atlas.separation==Vector2i.ZERO)
	assert(atlas.texture.get_size()==Vector2(192,128))
	assert(atlas.texture.get_image().detect_alpha()==Image.ALPHA_NONE)
	for layer in [wall,floor_layer]:
		for cell in layer.get_used_cells():
			assert(layer.get_cell_source_id(cell)==1 and atlas.has_tile(layer.get_cell_atlas_coords(cell)))
	assert(stage.find_children("*","TextureRect",true,false).is_empty())
	assert(stage.find_children("*","SubViewport",true,false).size()==1)
	assert(stage.camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
	assert(stage.interior.size==Vector2i(640,360) and stage.interior.own_world_3d)
	assert(stage.interior.render_target_update_mode in [SubViewport.UPDATE_ALWAYS,SubViewport.UPDATE_WHEN_VISIBLE])
	var fixtures = stage.interior.get_node("Fixtures")
	assert(fixtures.get_child_count()==8)
	for fixture in fixtures.get_children():
		assert(fixture.scene_file_path.ends_with(".glb"))
		var meshes: Array = fixture.find_children("*","MeshInstance3D",true,false)
		assert(not meshes.is_empty())
		for model in meshes:
			var extent: Vector3 = model.get_aabb().size
			assert(extent.x>0 and extent.y>0 and extent.z>0)
	var west: Transform3D = stage.camera.transform
	stage.follow(Vector2(22,225))
	assert(not stage.camera.transform.is_equal_approx(west))
	var edited = fixtures.get_node("Bakery")
	edited.position.x += .25
	var baker_x: float = edited.position.x
	for feet_x in [22,320,618]:
		stage.follow(Vector2(feet_x,224))
		for key in ["SnackAisle","BentoAisle"]:
			var at: Vector2 = stage.camera.unproject_position(fixtures.get_node(key).global_position)
			var body: Node2D = host.current.get_node("Collisions/"+key)
			assert(at.distance_to(body.position+Vector2(0,10))<5,str([key,at,body.position]))
			for y in [275,284,292]:
				assert(game.art.shop._blocked(Vector2(body.position.x,y)))
	assert(is_equal_approx(baker_x,edited.position.x))
	edited.position.x -= .25
	var marker = host.current.get_node("Objectives/"+STOPS[0])
	var initial: Vector2 = marker.position
	marker.position.x += 6
	game._night_walk(STOPS[0],"7-ELEVEN",game.current.objective,0,0)
	assert(game.current.x==initial.x+6 and game.art.marker==initial.x+6)
	marker.position = initial
	game._night_walk(STOPS[0],"7-ELEVEN",game.current.objective,0,0)

func _walk_to(destination: Vector2) -> void:
	var host = game.art.locations
	var points: PackedVector2Array = host.authored_walk_path(game.art.feet,destination)
	assert(not points.is_empty())
	game.art.day.walks.path = points
	for step in 500:
		if game.art.day.walks.path.is_empty():
			break
		var prior: Vector2 = game.art.feet
		game.player_motion.tick(1.0/60.0)
		steps += 1
		assert(prior.distance_to(game.art.feet)<3)
		assert(Rect2(22,213,597,101).has_point(game.art.feet))
		for rect in host.collision_rects():
			assert(not rect.grow(5).has_point(game.art.feet))
	assert(game.art.feet.distance_to(destination)<12,str([game.art.feet,destination]))
	print("Walked ",game.current.source," @ ",game.art.feet)

func _cards() -> void:
	for turn in 300:
		await process_frame
		if game.fade.busy:
			continue
		if game.walking:
			return
		var buttons := {}
		var lines := []
		for label in game.ui.find_children("*","Label",true,false):
			if label.is_visible_in_tree():
				lines.append(label.text)
				saw_total = saw_total or "Ten yuan altogether" in label.text
		for b in game.ui.find_children("*","Button",true,false):
			if b.is_visible_in_tree() and not b.disabled and b.name not in ["Phone","Previous text","Pronunciation","Back"]:
				assert(not b.text.contains("Pay by") and b.text not in ["Cash","Alipay","WeChat Pay"])
				buttons[b.text] = b
		var field := root.gui_get_focus_owner() as LineEdit
		if field:
			var reply: String = game.answer
			if "TRANSLATE INTO MANDARIN · TYPE THE WHOLE LINE" in lines or "I want bread and water." in lines:
				reply = "我要面包和水" if not "How much is the water?" in lines else "水多少钱"
			typed.append(reply)
			field.text_submitted.emit(reply)
		elif game.ui.has_node("Slot0"):
			for word in game.exercise.tiles:
				game._append_tile(word)
			game._submit_sentence()
		elif buttons.has("Continue"):
			buttons["Continue"].pressed.emit()
		elif buttons.has(game.lessons.target):
			buttons[game.lessons.target].pressed.emit()
		elif not buttons.is_empty():
			buttons.values()[0].pressed.emit()
		else:
			await create_timer(.06).timeout
	assert(false,"Store UI failed to return control")

func _snap(key: String) -> void:
	var dst := OS.get_environment("SHOP_CAPTURE")
	if dst.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(dst.path_join(key+".png"))==OK)
