extends Node2D
## Keep the original exterior with its live Dongjin mesh; then move to the rail.
signal arrived
var running := false
var shot: Tween
var started := 0

func sail() -> void:
	if running: return
	running = true
	started = Time.get_ticks_msec()
	var boat := $Ferry as Sprite2D
	var origin := boat.position
	var sky := $Environment/Skyline as Sprite2D
	var bank := sky.position
	var pan: Vector2 = $Environment/PanEnd.position
	var vessel := $FerryView/Dongjin as Node3D
	var departure := vessel.rotation
	var docking: Vector3 = $FerryView/Docking.rotation
	var stop := origin.lerp($Arrival.position,0.88)
	var passenger_bank: Vector2 = $Balcony/RiverView.position
	var passenger_pan: Vector2 = $Balcony/PassengerPanEnd.position
	shot = create_tween()
	shot.tween_method(func(t: float):
		boat.position = (origin.lerp(stop,t)+Vector2(0,1.4*sin(t*13))).round()
		vessel.rotation = departure.lerp(docking,t*0.7)
		vessel.rotation.z += 0.008*sin(t*13)
		sky.position = bank.lerp(pan,t*0.55).round()
	,0.0,1.0,3.05)
	shot.tween_property($Cut,"modulate:a",1.0,0.13)
	shot.tween_callback(func():
		$Balcony.show()
		$Ferry.hide()
		$FerryView.render_target_update_mode = SubViewport.UPDATE_DISABLED
	)
	shot.tween_property($Cut,"modulate:a",0.0,0.16)
	shot.tween_method(func(t: float):
		$Balcony/RiverView.position = passenger_bank.lerp(passenger_pan,t).round()
		$Balcony/Foreground.position = Vector2(-8+round(3*t),round(1.2*sin(t*6.28)))
	,0.0,1.0,2.78)
	shot.tween_callback(_finish)
	await arrived

func _finish() -> void:
	if not running: return
	running = false
	arrived.emit()

func _input(event: InputEvent) -> void:
	if not running or Time.get_ticks_msec()-started<450: return
	var tap: bool = (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if tap or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		shot.kill()
		_finish()
