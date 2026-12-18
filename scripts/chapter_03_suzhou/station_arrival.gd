extends RefCounted
## Local station services. The PIN is a memory exercise, never a mastery score.
const SECTION := "visited_suzhou"
const ENTRANCE := preload("res://assets/art/cinematics/suzhou/pingjiang_entrance.png")
var pin := ""
var reading := ""
var digits := ""

func _screen(g, title: String) -> void:
	g._clear()
	g._panel(Rect2(205,13,230,334),false)
	g._label("SUZHOU  •  "+title,Rect2(215,31,210,21),13,g.MINT)
	g._button("Close",Rect2(248,302,144,28),g.chapter.hud)

func locker(g) -> void:
	var known := []
	for word in g.chapter.stops.suzhou_station.digits:
		if g.book.records.has(word) and g.book.words.has(word):
			known.append(word)
	if known.size()<2:
		g._queue_vocab(["一","三"],0,locker.bind(g))
		return
	pin = g.book.file.get_value(SECTION,"pin","")
	if pin.is_empty():
		known.shuffle()
		for i in 4:
			pin += known[i%known.size()]
		g.book.file.set_value(SECTION,"pin",pin)
		g.book.save()
	digits = ""
	var tones := PackedStringArray()
	for word in pin:
		digits += str(g.chapter.stops.suzhou_station.digits.find(word))
		tones.append(g.book.words[word][0])
	reading = " ".join(tones)
	if g.chapter.suzhou.visited("stored"):
		_entry(g)
	else:
		_show_pin(g)

func _show_pin(g) -> void:
	_screen(g,"LOCKER A12")
	g._label("Your four-digit PIN",Rect2(217,77,206,26),14)
	g._ruby(pin,Rect2(218,109,204,56),28,14,reading)
	g._label("Remember these numbers.\nYou can check again later.",Rect2(212,172,216,54),13)
	g._button("Try from memory",Rect2(226,237,188,29),_entry.bind(g),true)
	g._button("Use saved PIN",Rect2(226,270,188,26),_toggle.bind(g))

func _entry(g, retry := false) -> void:
	_screen(g,"LOCKER A12")
	var action := "Unlock" if g.chapter.suzhou.visited("stored") else "Lock"
	g._label(action+" suitcase",Rect2(215,65,210,23),15)
	g._label("Try again or check your PIN." if retry else "Read the digits in Mandarin.",Rect2(210,93,220,26),12)
	g._label("  ".join(digits.split("")),Rect2(214,119,212,36),24,g.GOLD)
	var field := LineEdit.new()
	field.position = Vector2(220,168)
	field.size = Vector2(200,34)
	field.placeholder_text = "Pinyin or Hanzi"
	field.text_submitted.connect(_submit.bind(g))
	g.ui.add_child(field)
	field.grab_focus()
	g._button(action,Rect2(225,217,190,30),func(): _submit(field.text,g))
	g._button("Show my PIN",Rect2(225,257,190,27),_show_pin.bind(g))

func _submit(value: String, g) -> void:
	var typed: String = g.book.normalize(value)
	if typed==pin or typed==g.book.normalize(reading):
		_toggle(g)
	else:
		_entry(g,true)

func _toggle(g) -> void:
	var store: bool = not g.chapter.suzhou.visited("stored")
	g.book.file.set_value(SECTION,"stored",store)
	if not store:
		g.book.file.erase_section_key(SECTION,"pin")
	g.book.save()
	g.art.picked = not store
	Sound.play("gate")
	g._note("LOCKER A12","Suitcase stored. Return here to collect it." if store else "Unlocked. I have my suitcase again.",g.chapter.hud)

func book_taxi(g) -> void:
	_screen(g,"PICK-UP")
	g._label("South Square · Ride-hail\n↓\nPingjiang Road\nSouth entrance",Rect2(217,69,206,123),14)
	g._button("Request car",Rect2(229,222,182,32),travel.bind(g,true),true)

func travel(g, taxi: bool) -> void:
	g._clear()
	if taxi:
		g.art.day.started = g.art.elapsed
		g.art.day.pose = "taxi"
		await g.get_tree().create_timer(2.9).timeout
	var target: String = "together" if g.chapter.suzhou.visited("reunited") else g.chapter.data.next
	if not taxi:
		g.chapter._transition(target)
		return
	var shot := TextureRect.new()
	shot.texture = ENTRANCE
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shot.size = Vector2(640,360)
	shot.pivot_offset = Vector2(356,182)
	shot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.ui.add_child(shot)
	shot.modulate.a = 0
	var camera: Tween = g.create_tween()
	camera.tween_property(shot,"modulate:a",1.0,.45)
	camera.parallel().tween_property(shot,"scale",Vector2(1.07,1.07),4.5).set_trans(Tween.TRANS_SINE)
	g._button("Continue",Rect2(510,309,110,30),g.chapter._transition.bind(target),true)

func map(g) -> void:
	_screen(g,"OLD TOWN")
	var layout: Dictionary = g.art.day.walks.layout
	var scale := Vector2(194,185)/Vector2(layout.size[0],layout.size[1])
	var origin := Vector2(223,68)
	# Keep the schematic crossings and live marker in the same space as the walk grid.
	var chart := Control.new()
	chart.position = origin
	g.ui.add_child(chart)
	var position: Vector2 = g.art.feet*scale
	chart.draw.connect(func():
		chart.draw_rect(Rect2(0,0,194,185),Color("#423d3c"))
		var water := Color("#317d86")
		chart.draw_rect(Rect2(Vector2(0,250)*scale,Vector2(1536,187)*scale),water)
		chart.draw_rect(Rect2(Vector2(640,437)*scale,Vector2(192,875)*scale),water)
		for x in layout.bridges:
			chart.draw_rect(Rect2(Vector2(x-32,240)*scale,Vector2(64,210)*scale),g.GOLD)
		for y in layout.crossings:
			chart.draw_rect(Rect2(Vector2(608,y-26)*scale,Vector2(256,52)*scale),g.GOLD)
		chart.draw_circle(position,6,g.INK)
		chart.draw_circle(position,4,g.MINT)
	)
	for item in [["Market",224,73],["Bridge",290,73],["Garden",351,73],["Xuanqiao",225,165],["Dingxiang",225,205],["Station ↓",346,230]]:
		g._label(item[0],Rect2(item[1],item[2],64,18),11)
	g._label("●  You   ·   Gold bridges",Rect2(211,265,218,23),12,g.MINT)
