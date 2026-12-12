extends RefCounted
## Creates pixel-art NPCs with a proximity bubble and independent dialogue logic.

const NPC_DIALOGUE := preload("res://scripts/npc/npc_dialogue.gd")
const BUBBLE_SCRIPT := preload("res://scripts/npc/npc_speech_bubble.gd")

static func create_npc(
		display_name: String,
		texture: Texture2D,
		at: Vector2,
		player: Node2D,
		line: String,
		kind: int,
		scene_id: String = ""
	) -> Node2D:
	var npc := Node2D.new()
	npc.name = display_name.replace(" ", "")
	npc.position = at
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.scale = Vector2(0.52, 0.52)
	sprite.position.y = -sprite.texture.get_height() * sprite.scale.y * 0.5
	npc.add_child(sprite)
	var bubble := Node2D.new()
	bubble.position.y = -sprite.texture.get_height() * sprite.scale.y - 6.0
	bubble.set_script(BUBBLE_SCRIPT)
	npc.add_child(bubble)
	var dialogue := Node.new()
	dialogue.name = "Dialogue"
	dialogue.set_script(NPC_DIALOGUE)
	dialogue.set("npc_title", display_name)
	dialogue.set("bubble_text", line)
	dialogue.set("kind", kind)
	dialogue.set("curriculum_scene_id", scene_id)
	npc.add_child(dialogue)
	dialogue.configure(player, bubble)
	return npc
