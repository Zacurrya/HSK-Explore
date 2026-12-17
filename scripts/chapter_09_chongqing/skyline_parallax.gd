extends Node2D
## The district camera translates its Node2D parent. Cancel only part of that
## translation at each painted depth, leaving all placement in the editor.
## No building is generated, repeated or reassigned at runtime.
const FOLLOW := {
	"Far": Vector2(.46, .83),
	"Mid": Vector2(.68, .91),
	"Near": Vector2(.86, .97),
}

func _ready() -> void:
	set_notify_transform(true)
	_align_depth()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_align_depth()

func _align_depth() -> void:
	var camera := -global_position
	for band in get_children():
		var layer := band as Node2D
		if layer == null:
			continue
		var depth := String(layer.name)
		if FOLLOW.has(depth):
			var amount: Vector2 = FOLLOW[depth]
			layer.position = (camera*(Vector2.ONE-amount)).round()
