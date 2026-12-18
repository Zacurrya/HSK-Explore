extends SceneTree
## Seed only earlier speakers in one room; an activity success must never grant a lesson.
const Residents := preload("res://scripts/journey/road_residents.gd")
const Lesson := preload("res://scripts/ui/road_resident_lesson.gd")
const STOPS := [["hangzhou_guesthouse",2,"Album"],["west_lake_walk",3,"Photo"],["longjing_tea_village",1,"Market"],["longjing_tea_shop",3,"Pour"]]
var g
var folder := OS.get_environment("ACTIVITY_SHOTS")
var baseline := OS.get_environment("ACTIVITY_BASELINE")=="1"
var phone := OS.get_environment("PHONE_VIEW")=="1"
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL if phone else Window.CONTENT_SCALE_STRETCH_INTEGER
	root.size=Vector2i(844,390) if phone else Vector2i(640,360)
	Residents.load_data()
	for stop in STOPS:
		change_scene_to_file("res://scenes/shared/journey.tscn")
		await scene_changed
		g=current_scene
		g.book.memory_only=true
		g._choose(0)
		g.stop=g.book.route.stops.size()
		g.chapter.game=g;g.chapter.active=true
		for i in range(stop[1]):
			# Isolate this minigame only: earlier spoken AND written turns are seeded, not earned.
			var earlier:String=Residents._rooms[stop[0]][i].id
			g.book.file.set_value(Residents.RECORDS,earlier,true)
			preload("res://tests/helpers/road_resident_driver.gd").completed_written_fixture(g.book,earlier)
		g.chapter.enter(stop[0],true)
		await process_frame
		var item:Dictionary=g.chapter.resident
		assert(item.id==Residents._rooms[stop[0]][stop[1]].id)
		var written_before=Residents.Written.coverage(g.book)
		var target=Vector2(g.current.x,g.current.y)
		var path:PackedVector2Array=g.art.locations.authored_walk_path(g.art.feet,target)
		assert(not path.is_empty() and path[-1].distance_to(target)<40.0)
		if not baseline:
			var host=g.art.locations.required_actor
			assert(is_instance_valid(host))
			var at:Vector2=g.art.locations.dialogue_position(host)
			if at.distance_to(target)>=46:
				g.art.feet=at
				g._interact()
				assert(not g.ui.has_node("Activities") and not g.walking)
				assert(not g.book.file.get_value(Residents.RECORDS,item.id,false))
				var dismissed:=false
				for button in g.ui.find_children("*","Button",true,false):
					if button.text=="Continue":button.pressed.emit();dismissed=true;break
				assert(dismissed,"The person must point to the activity before the player travels")
		g.art.feet=target
		g.art.locations.sync_camera(g.art)
		g._interact()
		await process_frame
		if not baseline:
			var a=g.ui.get_node("Activities")
			assert(a.kind==stop[2])
			a.set_process(false)
			match a.kind:
				"Photo":a._process(1.36)
				"Album":a.album[0].pressed.emit()
				"Pour":a.action.pressed.emit();a._process(1.42)
			await capture(stop[2])
			match a.kind:
				"Photo":
					var found:=false
					for n in 340:
						if a._framed():found=true;break
						a._process(.05)
					assert(found,"Boat cannot enter the viewfinder")
					a.action.pressed.emit()
				"Album":
					a.album[a.prints.rfind(a.prints[0])].pressed.emit()
					for face in 3:
						if face==a.prints[0]:continue
						a.album[a.prints.find(face)].pressed.emit();a.album[a.prints.rfind(face)].pressed.emit()
				"Market":
					assert(a.market_tag.get_child_count()==3)
					for p in [4,6,8]:
						assert(a.packets[a.copy.prices.find(p)].text=={4:"四元",6:"六元",8:"八元"}[p])
					for price in [4,6]:a.packets[a.copy.prices.find(price)].pressed.emit()
					assert(g.ui.has_node("Activities"))
					for price in [4,8]:
						var pick:Button=a.packets[a.copy.prices.find(price)]
						if phone:await tap(pick)
						else:pick.pressed.emit()
				"Pour":
					a.action.pressed.emit()
					if g.ui.has_node("Activities"):a._process(.22);a.action.pressed.emit()
		else:await capture(stop[2])
		var panel=null
		for child in g.get_children():
			if child is Lesson and not child.is_queued_for_deletion():panel=child;break
		assert(panel!=null and panel.item.id==item.id)
		assert(Residents.Written.coverage(g.book)==written_before,"Completing an activity cannot grant reading marks")
		assert(not g.book.file.get_value(Residents.RECORDS,item.id,false),"A minigame cannot skip graded learning")
		print("PASS ",stop[0]," ",item.id," original lesson entered without credit")
	unload_current_scene()
	await process_frame;await process_frame
	quit()
func capture(key:String) -> void:
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(folder+"/"+("before" if baseline else "after")+"-"+key+"-"+("phone" if phone else "desktop")+".png")==OK)


func tap(button:Button) -> void:
	var point:Vector2=root.get_final_transform()*button.get_global_transform_with_canvas()*Vector2(button.size*0.5)
	Input.emulate_mouse_from_touch=true
	for down in [true,false]:
		var event:=InputEventScreenTouch.new()
		event.index=0;event.pressed=down;event.position=point
		Input.parse_input_event(event);Input.flush_buffered_events()
		await process_frame
	Input.emulate_mouse_from_touch=false
