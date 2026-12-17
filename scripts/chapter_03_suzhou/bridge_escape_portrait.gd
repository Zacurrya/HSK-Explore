extends Node2D
## Editor-authored camera, background and two close portrait cels. Wind moves
## only the loose silhouette; face, eye line and dialogue remain stable.
@onready var framing: Node2D = $CameraPush
@onready var plate: Sprite2D = $CameraPush/CanalDusk
# Some compositions keep the rail painted into the canal plate.
@onready var rail := get_node_or_null("CameraPush/ForegroundRail") as Sprite2D
@onready var calm: Sprite2D = $CameraPush/CalmTao
@onready var cloak: Sprite2D = $CameraPush/CloakedTao
@onready var plate_origin: Vector2 = plate.position
@onready var rail_origin: Vector2 = rail.position if rail != null else Vector2.ZERO
@onready var camera_scale: Vector2 = framing.scale

func _ready() -> void:
	var size: Vector2 = cloak.texture.get_size()
	cloak.material.set_shader_parameter("frame_start",cloak.region_rect.position/size)
	cloak.material.set_shader_parameter("sheet_uv_to_frame",size/cloak.region_rect.size)

func sync(time: float, push: float, gust: float, revealed: bool) -> void:
	framing.scale = camera_scale * (1.0+push*.048)
	var tremor := roundf(sin(time*14.0)*gust*1.5)
	plate.position.x = plate_origin.x+tremor
	if rail != null:
		rail.position.x = rail_origin.x+tremor
	calm.visible = not revealed
	cloak.visible = revealed
	if revealed:
		cloak.material.set_shader_parameter("phase",time)
		cloak.material.set_shader_parameter("wind",gust)
