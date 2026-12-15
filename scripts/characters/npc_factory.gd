extends RefCounted
## Creates pixel-art NPCs with a proximity bubble and independent dialogue logic.

const NPC_SCENE := preload("res://scenes/shared/service_npc.tscn")

static func create_npc(
		display_name: String,
		texture: Texture2D,
		at: Vector2,
		player: Node2D,
		line: String,
		kind: int,
		scene_id: String = ""
	) -> Node2D:
	var npc := NPC_SCENE.instantiate()
	npc.name = display_name.replace(" ", "")
	npc.position = at
	var sprite := npc.get_node("Sprite2D") as Sprite2D
	sprite.texture = texture
	sprite.position.y = -sprite.texture.get_height() * sprite.scale.y * 0.5
	var bubble := npc.get_node("Bubble") as Node2D
	bubble.position.y = -sprite.texture.get_height() * sprite.scale.y - 6.0
	var dialogue = npc.get_node("Dialogue")
	dialogue.set("npc_title", display_name)
	dialogue.set("bubble_text", line)
	dialogue.set("kind", kind)
	dialogue.set("curriculum_scene_id", scene_id)
	dialogue.configure(player, bubble)
	return npc
