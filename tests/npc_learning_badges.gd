extends SceneTree
## Run with an isolated XDG_DATA_HOME. BADGE_TOUCH=1 exercises touch at a phone-sized window.
const Offer := preload("res://scripts/journey/learning_offer.gd")
const Road := preload("res://scripts/journey/road_residents.gd")
const Book := preload("res://scripts/journey/word_book.gd")
const Drive := preload("res://tests/helpers/city_arrival_driver.gd")
var touch := OS.get_environment("BADGE_TOUCH")=="1"
var before := OS.get_environment("BADGE_BASELINE")=="1"
var shots := OS.get_environment("BADGE_SHOTS")
var errors := PackedStringArray()

func _initialize() -> void: run.call_deferred()
func check(ok: bool, why: String) -> void:
	if not ok:
		errors.append(why)
		push_error(why)

func photo(name_: String) -> void:
	if shots.is_empty() or DisplayServer.get_name()=="headless": return
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	check(picture.get_size()==(Vector2i(844,390) if touch else Vector2i(640,360)),"Actual screenshot dimensions")
	var name := ("control-" if before else "")+("phone-" if touch else "desktop-")+name_
	check(picture.save_png(shots.path_join(name+".png"))==OK,"screenshot: "+name)

func perform(button: Button) -> void:
	if not touch:
		var key := InputEventKey.new()
		key.keycode=KEY_E;key.pressed=true
		root.push_input(key,true);await process_frame
	else:
		var pos := root.get_final_transform()*button.get_global_rect().get_center()
		Input.emulate_mouse_from_touch=true
		for down in [true,false]:
			var event:=InputEventScreenTouch.new();event.index=0;event.position=pos;event.pressed=down
			Input.parse_input_event(event);Input.flush_buffered_events();await process_frame
		Input.emulate_mouse_from_touch=false

func run() -> void:
	root.mode=Window.MODE_WINDOWED
	root.content_scale_size=Vector2i(640,360)
	root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
	root.size=Vector2i(844,390) if touch else Vector2i(640,360)
	change_scene_to_file("res://scenes/shared/journey.tscn");await scene_changed
	var g=current_scene;g.set_process(false);g._choose(0)
	g.book.memory_only=true;g.chapter.game=g;g.chapter.active=true
	g.book.records.clear()
	g.chapter.enter("welcome",true)
	if not g.walking:
		g.get_viewport().gui_get_focus_owner().pressed.emit() # Acknowledge the arrival cue before driving this fixture.
	var actor=g.art.locations.dialogue_node("shanghai.story.welcome")
	var bubble=actor.get_node("InteractionBubble") if actor.has_node("InteractionBubble") else g.art.locations.story_bubble(g.art.room,g.chapter.stage)
	var at:Vector2=Vector2(g.current.x,g.current.y)
	check(Drive.move_to(g,at,touch),"Walk to Arrivals Guide")
	g.art.locations.sync_camera(g.art);g._update_interaction()
	check(bubble.is_visible_in_tree(),"Guide bubble visible")
	if not before:
		check(bubble.get_node("Artwork/LearningCount").text=="4","Four unique word cards, including a compound with repeated parts")
		check(g.book.attempts==0 and g.book.records.is_empty(),"Approaching guide is read-only")
	await photo("arrivals-four")
	if not before:
		g.book.learn("水");g.chapter.hud();g.art.locations.sync_camera(g.art)
		check(bubble.get_node("Artwork/LearningCount").text=="3","Already-introduced water removed")
		g.book.learn("三");g.chapter.hud()
		check(bubble.get_node("Artwork/LearningCount").text=="3","Spoken three cannot unlock 三")
		g.book.written_study("w:三");g.chapter.hud();g.art.locations.sync_camera(g.art)
		check(bubble.get_node("Artwork/LearningCount").text=="三","Written three switches only this numeral")
		await photo("arrivals-known-three")
		await perform(g.action)
		check(not g.walking,"Action starts same NPC without click interception")
	g._clear()
	for word in ["你","去"]: g.book.learn(word)
	g.chapter.enter("hangzhou_guesthouse_lane",true)
	var r:Dictionary=g.chapter.resident
	bubble=g.art.locations.required_actor.get_node("InteractionBubble")
	at=Vector2(g.current.x,g.current.y)
	check(Drive.move_to(g,at,touch),"Approach the guest")
	g.art.locations.sync_camera(g.art);g._update_interaction()
	if not before:
		check(bubble.get_node("Artwork/LearningCount").text=="4","Three vocabulary items plus one eligible grammar rule")
		g.book.file.set_value("road_skill_met_v1",r.skill,true)
		g.chapter.hud();g.art.locations.sync_camera(g.art)
		check(bubble.get_node("Artwork/LearningCount").text=="三","Previously encountered grammar isn't new")
		var facts: Array=g.art.locations.interaction_bubbles.filter(func(b): return b.dialogue_id.contains(".fact.") and b.get_parent()!=g.art.locations.required_actor)
		check(not facts.is_empty() and facts.all(func(b): return not b.get_node("Artwork/LearningCount").visible),"Ordinary fact bubbles keep their dots")
	await photo("hangzhou-guest")
	if not before:
		await perform(g.action)
		check(g.chapter.resident_open and not g.walking,"Guest opens using same input")
		var progress=Book.new();progress.memory_only=true;progress.records.clear()
		var offer=Offer.new(progress)
		offer.beats([["if_known","水",[["words","茶"]]],["recall","水","test"],["say","Guide","ordinary"],["words","苹果","苹果"]])
		check(offer.label()=="1","No recall, repetitions, plain speech or skipped branches")
		progress.written_study("w:二")
		check(Offer.numeral(progress,12)=="12","Unknown 十 blocks 十二")
		progress.written_study("w:十")
		check(Offer.numeral(progress,12)=="十二","Every required written glyph known")
		bubble.set_learning_count("二十二")
		check(bubble.get_node("Artwork/Ink/WideFill").visible and bubble.get_node("Artwork/LearningCount").size.x >= 33,"Multi-glyph counts fit within the authored bubble")
		var pending=Offer.new(progress)
		progress.schedule_road_skill("test-model")
		pending.rule("test-model")
		check(pending.rules.size()==1,"Scheduling without showing a model must not suppress a new rule")
		var attempts_before:int=progress.attempts
		progress.view_grammar_rule("test-model")
		pending=Offer.new(progress);pending.rule("test-model")
		check(pending.rules.is_empty() and progress.attempts==attempts_before,"Viewing a rule suppresses only its badge, not a grade")
		progress.memory_only=false;progress.save()
		check(Offer.numeral(Book.new(),12)=="十二","Learned numeral survives reload")
		var late:Dictionary=Road.next_for_room(progress,"cq_jiaochangkou_upper")
		check(Road.learning_label(progress,late)=="3","Missing grammar prerequisites not promised")
		var earlier: Dictionary=Road._rooms.golden_whip_stream.filter(func(i): return i.id.ends_with(".Photographer.4"))[0]
		for token in earlier.model: progress.learn(token)
		for token in earlier.targets: progress.learn(token)
		check(Road.learning_label(progress,earlier)=="二","One note explicitly teaching two different known-eligible rules counts twice")
		progress.view_grammar_rule("plural-men")
		check(Road.learning_label(progress,earlier)=="1","A previously modelled rule subtracts just once")
		progress.file.set_value(Road.RECORDS,late.id,true)
		check(Road.learning_label(progress,late)=="","Exhausted or written-only has no spoken badge")
	print("NPC_BADGES touch=",touch," before=",before," failures=",errors)
	unload_current_scene();await create_timer(.2).timeout;quit(0 if errors.is_empty() else 1)
