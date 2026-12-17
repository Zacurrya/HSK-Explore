extends RefCounted
## Visuals only. Feet, prompt reach and interaction priority belong to the
## original hosts. Never derive a cue from translated HUD / dialogue text.
const GLINT := preload("res://assets/art/ui/interaction_glint.png")
const PATH := preload("res://assets/art/ui/interaction_path.png")
const INTERACTABLES := [
	"S05","S07","S10-hotel-phone","S12-night-minibar","S12-night-bread","S12-night-water",
	"J-bed","J-potters_room","J-bund","J-tower_view","J-suzhou_pond","J-suzhou_waiting_room",
]

static func objective(stop: Dictionary, art) -> Texture2D:
	# An NPC's speech bubble always takes precedence in WorldRenderer.
	if stop.source=="S02-water":
		return PATH if stop.get("filled",false) else GLINT
	if art.room in art.reader.ROOMS and art.reader.state in ["machine","ticket"]:
		return GLINT
	return GLINT if stop.source in INTERACTABLES else PATH

static func clear_of_player(center: Vector2, feet: Vector2) -> bool:
	# Leave the avatar and the handle of the suitcase readable. A nearby
	# interact prompt takes over when a marker would cover the player.
	return absf(center.x-feet.x)>28 or center.y<feet.y-64 or center.y>feet.y+12

static func paint(canvas: CanvasItem, center: Vector2, texture: Texture2D) -> void:
	canvas.draw_texture(texture,(center-texture.get_size()*0.5).round())

static func attach(anchor: Marker2D, texture: Texture2D) -> void:
	var cue := Sprite2D.new()
	cue.name = "InteractionCue"
	cue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cue.texture = texture
	cue.position = Vector2(0,-18)
	cue.z_index = 4
	anchor.add_child(cue)

static func refresh(anchor: Marker2D, feet: Vector2, enabled := true) -> void:
	var cue := anchor.get_node_or_null("InteractionCue") as Sprite2D
	if cue!=null:
		cue.visible = enabled and clear_of_player(anchor.position+cue.position,feet)
