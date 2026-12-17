extends Sprite2D
## The tourist lowers the camera to check the last picture, then frames another.
@export var shutter_offset := 0.0
@onready var hand := position
var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	var t := fposmod(elapsed + shutter_offset, 5.4)
	var raised := smoothstep(1.18, 1.72, t) - smoothstep(3.85, 4.55, t)
	position = hand + (Vector2(0, -10) * raised).round()
	$Glint.visible = t >= 3.0 and t < 3.14
