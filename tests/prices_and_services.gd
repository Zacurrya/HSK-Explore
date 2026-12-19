extends SceneTree
## Seed the three phone vocabulary items; use real controls for bookings and an isolated save for reload.
const Amount := preload("res://scripts/ui/yuan_amount.gd")
var g
func _initialize() -> void: call_deferred("_run")

func _tap(name:String) -> void:
	var b:Button=g.ui.get_node("TravelPhone/"+name)
	assert(b.is_visible_in_tree() and not b.disabled)
	b.pressed.emit()

func _run() -> void:
	if OS.get_environment("PUDONG_TEST")!="1" or FileAccess.file_exists("user://pudong_words.cfg"):quit(2);return
	change_scene_to_file("res://scenes/shared/journey.tscn")
	await scene_changed
	g=current_scene;g._choose(0)
	for word in ["打车","外卖","自行车"]:g.book.learn(word)
	for pair in [[4,"四元"],[6,"六元"],[8,"八元"],[10,"十元"],[12,"十二元"],[14,"十四元"],[40,"四十元"],[50,"五十元"]]:
		assert(Amount.text(pair[0])==pair[1] and Amount.reading(pair[0]).split(" ").size()==pair[1].length())
	for i in g.book.route.stops.size():
		if g.book.route.stops[i].source=="S07":g.stop=i;break
	g._enter();g._fare()
	assert(price_button("五十元") and price_button("四十元"))
	price_button("五十元").pressed.emit()
	assert(price_button("五十元") and price_button("四十元"))
	price_button("四十元").pressed.emit()
	assert(not price_button("四十元"))
	g._phone();assert(not g.ui.has_node("TravelPhone/Home/Pay"))
	assert(not g.ui.get_node("TravelPhone/Home/Taxi").visible and not g.ui.get_node("TravelPhone/Home/Bike").visible)
	_tap("Home/Food");g._typed("waimai");_tap("Detail/First")
	assert(g.phone_apps.meal=="Bread delivered")
	assert(not g.book.file.has_section_key("phone","spent") and not g.book.file.has_section_key("phone","recent"))
	g.art.room="S09-curb";g.art.cab_time=0.0;g._phone()
	_tap("Home/Taxi");g._typed("dache");_tap("Detail/First")
	assert(g.art.cab_time>=4.1)
	g._phone();assert(not g.ui.get_node("TravelPhone/Home/Taxi").visible)
	g.art.room="S09-night-street";g.art.feet=Vector2(600,240)
	g._phone();assert(not g.ui.get_node("TravelPhone/Home/Bike").visible and g.ui.get_node("TravelPhone/Home/Taxi").visible)
	g.art.feet=Vector2(440,300)
	g._night_walk("S12-night-street","SHANGHAI","Walk to the store",1680,240)
	g._phone();_tap("Home/Bike");g._typed("zixingche");_tap("Detail/Back")
	assert(g.art.mounted_bike==-1)
	_tap("Home/Bike");g._typed("zixingche");_tap("Detail/First")
	assert(g.art.mounted_bike==0)
	g._phone()
	assert(g.ui.get_node("TravelPhone/Home/Bike").text=="End ride" and not g.ui.get_node("TravelPhone/Home/Taxi").visible)
	_tap("Home/Bike");assert(g.art.mounted_bike==-1)
	g._phone();_tap("Home/Taxi");g._typed("dache");_tap("Detail/First")
	await create_timer(1.0).timeout
	assert(g.art.feet.x==1680)
	g.book.file.set_value("phone","spent",32);g.book.file.set_value("phone","recent",["old receipt"]);g.book.save()
	g._phone()
	assert(g.ui.get_node("TravelPhone/Home/Food").text=="Delivery ready")
	_tap("Home/Food");g._typed("waimai");_tap("Detail/First")
	var saved=g.book.get_script().new()
	assert(saved.file.get_value("phone","spent")==32 and saved.file.get_value("phone","recent")==["old receipt"])
	assert(saved.file.get_value("phone","delivery","")=="")
	print("PASS: Hanzi fares and wrong-answer retry, phone food, bike back/unlock/dismount, street taxi, no new ledger and legacy save reload.")
	unload_current_scene();await process_frame;await process_frame;quit()

func price_button(value:String) -> Button:
	for b in g.ui.find_children("*","Button",true,false):
		if b.text==value:return b
	return null
