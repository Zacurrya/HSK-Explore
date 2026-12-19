extends Control
const DialogueData := preload("res://scripts/journey/dialogue_catalog.gd")
## Native foreground actors on three authored, original location plates. Bidirectional
## films do not write story state. All locomotion/checkpoint changes stay with Journey.
signal finished
@export_enum("Riverfront taxi", "Metro Line 2", "Snake Hill taxi") var leg := 0
var copy: Dictionary = DialogueData.document("chapter_07_wuhan/district_rides")
const TO := ["optics_valley_pedestrian_street","dream_plaza_ground_floor","yellow_crane_approach"]
const CARS := [preload("res://assets/art/vehicles/wuchang_cab.png"),preload("res://assets/art/cinematics/wuhan/line2_car.png")]
const SECONDS := 6.4
var elapsed := 0.0
var leaving := false
var backwards := false
var endpoints: Array
var rightward := true

func _ready() -> void:
	var game = get_parent()
	if "chapter" in game:
		var stage: String = game.chapter.stage
		backwards = stage==TO[leg]
		$Traveller.texture = game.art.traveller
	endpoints = copy.endpoints[leg].duplicate()
	if backwards: endpoints.reverse()
	rightward = (leg==0) != backwards
	$Vehicle.texture = CARS[int(leg==1)]
	$Vehicle.offset.y = -$Vehicle.texture.get_height()/2.0
	$PlatformLip.visible = leg==1
	$Route/Origin.text = endpoints[0]
	$Route/Destination.text = endpoints[1]
	$Route/Mode.text = ("METRO  /  LINE 2" if leg==1 else "WUCHANG  /  TAXI")
	if leg==1: $Route/Progress.default_color=Color("#d782aa")
	$Skip.pressed.connect(skip_shot)
	$Skip.grab_focus()
	_pose()

func _process(delta: float) -> void:
	if leaving: return
	elapsed=minf(elapsed+delta,SECONDS)
	_pose()
	if elapsed>=SECONDS: skip_shot()

func _pose() -> void:
	var p := clampf((elapsed-1.05)/4.15,0,1)
	var progress := smoothstep(0,1,p)
	var board := 235.0 if not rightward else 275.0
	var finish := 333.0 if rightward else 270.0
	var entry := lerpf(board+(-73 if rightward else 73),board,smoothstep(0,.53,elapsed))
	var exit := lerpf(finish,finish+(75 if rightward else -75),smoothstep(5.4,6.25,elapsed))
	var x:float = lerpf(entry,exit,progress)
	$Vehicle.position=Vector2(roundf(x),199 if leg==1 else 193)
	$Vehicle.flip_h = not rightward and leg!=1
	$Scenery.position.x=roundf(lerpf(0,-96.0,progress if rightward else 1.0-progress))
	# Approach the stationary car before boarding; step back onto the destination kerb.
	var depart := elapsed < 1.05
	var visible_actor := elapsed < 1.05 or elapsed > 5.23
	$Traveller.visible = $Traveller.texture!=null and visible_actor
	var door:float = board if depart else finish
	var dx := -28.0 if rightward else 28.0
	var t := smoothstep(.3,1.05,elapsed) if depart else 1.0-smoothstep(5.23,6.19,elapsed)
	$Traveller.position=Vector2(roundf(door+dx*(1-t)),roundf(208-12*t))
	$Traveller.frame_coords=Vector2i(2 if depart else (3 if rightward else 1),int(elapsed*6)%4)
	$Route/Dot.position.x = roundf(lerpf(27,611,progress))
	$Route/Progress.points=PackedVector2Array([Vector2(27,62),Vector2($Route/Dot.position.x,62)])
	if elapsed<1.05:
		$Route/Caption.text = (copy.park if leg==0 and not backwards else copy.board % endpoints[0])
	elif elapsed>5.1:
		$Route/Caption.text = copy.arrival[leg] if not backwards else copy["return"] % endpoints[1]
	elif leg==1:
		var index:=clampi(roundi(progress*5),0,5)
		$Route/Caption.text = "Line 2   /   "+str(copy.stops_west_to_east[index if backwards else 5-index])
	else:
		$Route/Caption.text = copy.road[leg]

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_E):
		get_viewport().set_input_as_handled()
		skip_shot()

func skip_shot() -> void:
	if leaving:return
	leaving=true
	$Skip.disabled=true
	finished.emit()
