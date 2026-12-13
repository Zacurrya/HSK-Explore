extends CharacterBody2D
## Player composition root. Keep movement logic in player_movement.gd.

const MOVEMENT_SCRIPT := preload("res://scripts/player/player_movement.gd")
const PLAYER_ART := preload("res://assets/art/characters/traveller_legacy.png")


func _ready() -> void:
	set_script(MOVEMENT_SCRIPT)
	if get_node_or_null("Sprite2D") == null:
		var sprite := Sprite2D.new()
		sprite.name = "Sprite2D"
		sprite.texture = PLAYER_ART
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
