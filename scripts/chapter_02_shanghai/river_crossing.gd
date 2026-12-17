extends Node2D

func sail() -> void:
	var boat := $Ferry as Sprite2D
	var origin := boat.position
	var sky := $Environment/Skyline as Sprite2D
	var bank := sky.position
	var pan: Vector2 = $Environment/PanEnd.position
	var end: Vector2 = $Arrival.position
	var vessel := $FerryView/Dongjin as Node3D
	var departure := vessel.rotation
	var docking: Vector3 = $FerryView/Docking.rotation
	var move := create_tween()
	move.tween_method(func(t: float):
		boat.position = (origin.lerp(end,t)+Vector2(0,2*sin(t*24))).round()
		vessel.rotation = departure.lerp(docking, smoothstep(0.0, 1.0, t))
		vessel.rotation.z += 0.016 * sin(t*24.0)
		sky.position = bank.lerp(pan,t).round()
	,0.0,1.0,6.0)
	await move.finished
