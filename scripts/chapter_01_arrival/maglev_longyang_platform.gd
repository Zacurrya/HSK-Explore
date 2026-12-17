extends Node2D
## Motion only. The walkable platform, cues, floor, clearances and exits
## belong to the authored scene. Reuse the moving, editable Transrapid stock.
const ROLL_IN := 2.65
const DOOR_TIME := .48
var traveller_visible := false
var docked := false
var done := false
var motion: Tween
var rail_centre := Vector3.ZERO
@onready var stock := $Environment/RollingStock
@onready var train := $Environment/RollingStock/Render/Maglev as Node3D
@onready var section := $Environment/RollingStock/Render/Maglev/Section2 as Node3D
@onready var leaf := section.get_node("DepartureDoor") as MeshInstance3D

func _ready() -> void:
	stock.track_map(Vector2.ZERO)
	var fitted := sill()
	var berth: Vector2 = $Objectives/CarTwoSill.position
	var per_metre: float = stock.size.y/stock.camera.size
	train.position.x += (berth.x-fitted.x)/per_metre
	train.position.y += (fitted.y-berth.y)/(per_metre*stock.camera.basis.z.z)
	rail_centre = train.position
	leaf.show()

func sill() -> Vector2:
	var anchor: Vector3 = section.get_meta("door_at")
	# Project the real threshold, not the middle of a scripted prompt.
	anchor.y = 1.09
	return stock.camera.unproject_position(section.to_global(anchor))

func animate(exit_train: Callable) -> void:
	train.position.x = rail_centre.x+44.0
	motion = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	motion.tween_interval(.2)
	motion.tween_property(train,"position:x",rail_centre.x,ROLL_IN)
	motion.tween_callback(_begin_doors)
	motion.tween_method(_door_open,0.0,1.0,DOOR_TIME)
	motion.tween_callback(_finish.bind(exit_train))

func _begin_doors() -> void:
	docked = true

func _door_open(amount: float) -> void:
	leaf.position.x = -2.25*amount
	leaf.position.z = -.24*amount

func settled() -> void:
	if is_instance_valid(motion) and motion.is_running():
		motion.kill()
	train.position = rail_centre
	docked = true
	done = true
	_door_open(1.0)
	leaf.hide()

func _finish(exit_train: Callable) -> void:
	if done:
		return
	settled()
	exit_train.call()
