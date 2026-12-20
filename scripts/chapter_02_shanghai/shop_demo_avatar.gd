@tool
extends Node3D
## Shared editable low-poly avatar for the store pilot, facing local +Z.

@export var jacket_material: Material:
	set(value):
		jacket_material = value
		if is_node_ready():
			_apply_jacket()

@export var skin_material: Material:
	set(value):
		skin_material = value
		if is_node_ready():
			_apply_skin()

@onready var torso: MeshInstance3D = $Torso
@onready var arms: Array[Node3D] = [$LeftArm, $RightArm]
@onready var legs: Array[Node3D] = [$LeftLeg, $RightLeg]

func _ready() -> void:
	_apply_jacket()
	_apply_skin()

func _apply_jacket() -> void:
	torso.material_override = jacket_material
	for arm in arms:
		arm.get_node("Sleeve").material_override = jacket_material

func _apply_skin() -> void:
	for node: MeshInstance3D in [$Head, $Nose, $LeftEar, $RightEar, $LeftArm/Hand, $RightArm/Hand]:
		node.material_override = skin_material

func pose_walk(phase: float, weight: float) -> void:
	var swing := sin(phase) * weight
	arms[0].rotation.x = swing * 0.55
	arms[1].rotation.x = -swing * 0.55
	legs[0].rotation.x = -swing * 0.48
	legs[1].rotation.x = swing * 0.48
