extends Control
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Actions take place before the corresponding word practice. They never grade language.
var kind: String
var copy: Dictionary
var done: Callable
var message: Label
var action: Button
var boat: Sprite2D
var home: Vector2
var elapsed := 0.0
var selection := -1
var packets: Array[Button] = []
var pouring := false
var amount := 0.0
var prints := [0, 1, 2, 0, 1, 2]
var album: Array[Button] = []
var pairs := 0
var turning := false
const YuanAmount := preload("res://scripts/ui/yuan_amount.gd")
var market_tag: HBoxContainer
const PORTRAITS := preload("res://assets/art/characters/crowds/local_residents.png")
const ROWS := [5, 6, 2]

func begin(game, activity:String, next:Callable) -> void:
	kind = activity
	done = next
	copy = DialogueData.document("chapter_04_hangzhou/activities")[kind]
	get_node(kind).show()
	game._panel(Rect2(86,12,468,40),false)
	game._label(copy.goal,Rect2(92,18,456,28),14,game.GOLD)
	message = game.ui.get_child(-1)
	if kind=="Album":
		prints.shuffle()
		for i in prints.size():
			var b: Button = game._button("?",Rect2(128+132*(i%3),68+136*floori(i/3.0),120,124),_turn.bind(i))
			b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
			b.accessibility_name="Family photo %d"%(i+1)
			album.append(b)
		album[0].grab_focus()
		return
	if kind=="Market":
		message.position.x=89
		message.size.x=320
		_market_amount(int(copy.target))
		var prices: Array = copy.prices.map(func(price):return int(price))
		prices.shuffle()
		copy.prices = prices
		for i in prices.size():
			var b:Button = game._word_button(YuanAmount.text(prices[i]),Rect2(123+140*i,218,114,40),_pick.bind(i),false,"",YuanAmount.reading(prices[i]))
			b.toggle_mode = true
			packets.append(b)
		packets[0].grab_focus()
		return
	action = game._button(copy.action,Rect2(240,294,160,42),_act,true)
	game.chat_primary = action
	if kind=="Photo":
		boat = game.art.locations.current.get_node("Environment/District/CoveredHandRowedBoat")
		home = boat.position

func _exit_tree() -> void:
	if is_instance_valid(boat):boat.position = home

func _process(delta:float) -> void:
	if kind=="Photo":
		elapsed += delta
		boat.position.x = home.x - 136.0*cos(elapsed*1.12)
		var ready := _framed()
		$Photo.modulate = Color("7affe1") if ready else Color.WHITE
	elif pouring:
		amount += delta*0.40
		if amount>=1.0:
			amount=0
			pouring=false
			message.text=copy.retry
			action.text=copy.action
		var height:float = round(amount*$Pour/Inside.size.y)
		$Pour/Tea.position.y = $Pour/Inside.get_rect().end.y-height
		$Pour/Tea.size.y = height

func _framed() -> bool:
	var center := boat.get_global_transform_with_canvas().origin.x
	return center-80 >= $Photo/Focus0.points[1].x and center+80 <= $Photo/Focus1.points[1].x

func _act() -> void:
	if kind=="Photo":
		if not _framed():
			message.text = copy.retry
			return
		done.call()
	elif not pouring:
		pouring=true
		action.text=copy.stop
		message.text=copy.goal
	elif $Pour/Tea.position.y>$Pour/Target.get_rect().end.y:
		message.text=copy.early
	elif $Pour/Tea.position.y<$Pour/Target.position.y:
		amount=0
		pouring=false
		$Pour/Tea.size.y=0
		action.text=copy.action
		message.text=copy.retry
	else:
		done.call()

func _market_amount(value:int) -> void:
	if is_instance_valid(market_tag):
		remove_child(market_tag)
		market_tag.queue_free()
	market_tag=YuanAmount.Ruby.new(YuanAmount.text(value),YuanAmount.reading(value),15,10)
	market_tag.position=Vector2(411,14)
	market_tag.size=Vector2(116,36)
	add_child(market_tag)
	# Above the header panel added by the session, but still owned by this activity.
	market_tag.z_index=1

func _pick(i:int) -> void:
	if selection==i:
		selection=-1
		_market_amount(int(copy.target))
		message.text=copy.goal
	elif selection<0:
		selection=i
		message.text=copy.cart
		_market_amount(int(copy.target)-int(copy.prices[i]))
	else:
		var cost := int(copy.prices[i])+int(copy.prices[selection])
		if cost==int(copy.target):
			done.call()
			return
		message.text=copy.retry
		_market_amount(cost)
		selection=-1
		for packet in packets:packet.button_pressed=false

func _turn(i:int) -> void:
	if turning or album[i].icon!=null:return
	var face := AtlasTexture.new()
	face.atlas = PORTRAITS
	face.region = Rect2(0,ROWS[prints[i]]*384,64,96)
	album[i].text=""
	album[i].icon=face
	if selection<0:
		selection=i
		return
	var first := selection
	selection=-1
	turning=true
	if prints[first]==prints[i]:
		pairs+=1
		message.text=copy.matched%pairs
		for card in [album[first],album[i]]:card.modulate=Color("93ffcc")
		if pairs==3:
			done.call()
			return
	else:
		await get_tree().create_timer(.78).timeout
		for card in [album[first],album[i]]:
			card.icon=null
			card.text="?"
	turning=false
