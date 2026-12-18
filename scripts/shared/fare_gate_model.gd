extends Node2D
## Visual-only linkage; the shared MetroGate owns ticket validation, anchors and collision.
@onready var assembly := $Frame/Render/Assembly
@onready var north_leaf := assembly.get_node("NorthLeaf") as Node3D
@onready var south_leaf := assembly.get_node("SouthLeaf") as Node3D
@onready var status_ready := assembly.get_node("StatusClosed") as MeshInstance3D
@onready var status_open := assembly.get_node("StatusOpen") as MeshInstance3D
@onready var far_status_ready := assembly.get_node("NorthStatusClosed") as MeshInstance3D
@onready var far_status_open := assembly.get_node("NorthStatusOpen") as MeshInstance3D

func set_aperture(fraction: float, paid: bool) -> void:
	north_leaf.rotation_degrees.z = clampf(fraction,0,1)*88.0
	south_leaf.rotation_degrees.z = -north_leaf.rotation_degrees.z
	status_ready.visible = not paid
	status_open.visible = paid
	far_status_ready.visible = not paid
	far_status_open.visible = paid
