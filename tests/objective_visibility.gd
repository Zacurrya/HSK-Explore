extends SceneTree
## Actual campaign hosts. The magenta world sample is only a deliberate
## rendering-order assertion; ordinary screenshots never include it.
const Book := preload("res://scripts/journey/word_book.gd")
const ResidentFixture := preload("res://tests/helpers/road_resident_driver.gd")
var baseline := OS.get_environment("OBJECTIVE_BASELINE")=="1"
var mobile := OS.get_environment("OBJECTIVE_TOUCH")=="1"
var shots := OS.get_environment("OBJECTIVE_SHOTS")

func _initialize() -> void:
	_run.call_deferred()

func render() -> void:
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw

func shot(name:String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless":return
	await render()
	assert(root.get_texture().get_image().save_png(shots.path_join(name+".png"))==OK)

func ancestor_layer(item:CanvasItem) -> CanvasLayer:
	var element:Node=item.get_parent()
	while element:
		if element is CanvasLayer:return element
		element=element.get_parent()
	return null

func check(card:Control, world:CanvasItem, fade:CanvasLayer) -> void:
	assert(card.visible and card.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	var layer:=ancestor_layer(card)
	if baseline:
		assert(layer==null)
	else:
		assert(not card.has_node("GoalHeading"))
		assert(layer!=null and layer.layer>0 and layer.layer<fade.layer)
	if DisplayServer.get_name()=="headless":return
	# Put the upper-left corner of a very tall scenery overlay over the card
	# at the same screen point. With the original canvas, it wins.
	var patch:=ColorRect.new()
	patch.mouse_filter=Control.MOUSE_FILTER_IGNORE
	patch.color=Color.MAGENTA
	patch.z_index=500
	var where:=card.get_global_transform_with_canvas()*Vector2(6,14)
	patch.position=world.get_global_transform_with_canvas().affine_inverse()*where-Vector2(4,4)
	patch.size=Vector2(8,8)
	world.add_child(patch)
	await render()
	var pixel_pos:=Vector2i((root.get_final_transform()*where).round())
	var pixel:=root.get_texture().get_image().get_pixelv(pixel_pos)
	assert((pixel.r>.9 and pixel.b>.9)==baseline,
		"HUD did not win against tall world art, baseline=%s rgb=%s at %s" % [baseline,pixel,pixel_pos])
	patch.queue_free()
	await process_frame

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists(Book.SAVE):
		quit(2);return
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.size=Vector2i(844,390) if mobile else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	var g=current_scene
	g.set_process(false)
	g._choose(0,true)
	g.stop=g.book.route.stops.find_custom(func(s):return s.source=="S02-water")
	g._enter()
	g.art.feet=Vector2(g.current.x-135,g.current.y)
	g.art.locations.sync_camera(g.art)
	g._update_interaction()
	await check(g.ui.get_node("Objective"),g.art,g.fade)
	await shot("01-pudong")

	g.stop=g.book.route.stops.size()
	g.chapter.game=g;g.chapter.active=true
	ResidentFixture.completed_local_turns_fixture(g.book,"yellow_crane_floor_02")
	g.chapter.enter("yellow_crane_floor_02",true)
	g.art.locations.sync_camera(g.art)
	g._update_interaction()
	var room = g.ui.get_node("Objective")
	if not baseline:
		assert(g.current.objective=="" and room.text=="" and not room.goal.visible and room.size.y==22)
		assert(g.art.locations.current.has_node("Exits/Next"))
	await check(room,g.art,g.fade)
	await shot("02-tower-gallery")
	g._note("GUIDE","A separate conversation takes the place of the walking card.",g._hud)
	assert(not g.ui.has_node("Objective"))
	change_scene_to_file("res://scenes/dev/zhangjiajie_trail.tscn")
	await scene_changed
	var trail=current_scene
	trail.set_process(false)
	trail.visit("yuanjiajie_ridge",false)
	trail.traveller.position=trail.places.point("Objectives/Vista",Vector2.ZERO)-Vector2(84,0)
	trail.frame_world();trail.find_active()
	var ridge_target = trail.get_node("HUD/Header" if baseline else "ObjectiveHUD/Header")
	await check(ridge_target,trail.get_node("World"),trail.room_fade)
	await shot("03-yuanjiajie")
	trail.set_mode("photo")
	assert(not ridge_target.visible and trail.get_node("HUD/Painting").visible)

	change_scene_to_file("res://scenes/dev/chongqing_route.tscn")
	await scene_changed
	var cq=current_scene
	cq.set_process(false)
	cq.rail.open_room("cq_liziba_concourse")
	assert(cq.rail.has_node("UI/Margin/Header/GoalHeading")==baseline)
	await shot("04-liziba")
	cq._leave_rail("cq_jiaochangkou_upper")
	cq.enter("cq_yuzhong_roads","from_clock")
	assert(cq.has_node("HUD/Compass")==baseline)
	assert(ancestor_layer(cq.get_node("HUD/Header")).layer>0)
	assert(not cq.markers.is_empty() and cq.nav.clear(cq.art.feet))
	await shot("05-chongqing")
	unload_current_scene()
	await create_timer(.5).timeout
	print("Objective visibility: Pudong and Wuhan HUD above world, ridge hides for cinematic, Liziba and roads pointer-free=",not baseline,"; simulated phone size=",mobile)
	quit()
