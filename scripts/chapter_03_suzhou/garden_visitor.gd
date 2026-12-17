@tool
extends Sprite2D
## Keep the same hanfu and body sheet in the editor and in play.
const Traveller = preload("res://scripts/characters/traveller.gd")
const HANFU = preload("res://assets/art/characters/traditional/garden_hanfu.png")

func _ready() -> void:
	texture = Traveller.sheet(3,[1,0,3,0,0,1,1],HANFU)
