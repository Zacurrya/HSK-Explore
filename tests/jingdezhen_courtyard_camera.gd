extends SceneTree

const COURTYARD_SCENE := "res://scenes/chapter_06_jingdezhen/cinematics/jingdezhen_courtyard.tscn"
const TOLERANCE := 0.1

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load(COURTYARD_SCENE) as PackedScene
	assert(packed != null, "Jingdezhen courtyard cinematic must load")
	var scene := packed.instantiate() as CanvasLayer
	var camera := scene.get_node("View/Viewport/Rig/Camera") as Camera3D
	var end_camera := scene.get_node("View/Viewport/Rig/CameraEnd") as Camera3D

	assert(camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
	assert(end_camera.projection == Camera3D.PROJECTION_ORTHOGONAL)
	assert(absf(camera.rotation_degrees.y) <= TOLERANCE, "Opening courtyard camera should face squarely across the kiln façade")
	assert(absf(end_camera.rotation_degrees.y) <= TOLERANCE, "Closing courtyard camera should face squarely across the kiln façade")
	assert(absf(camera.rotation_degrees.z) <= TOLERANCE)
	assert(absf(end_camera.rotation_degrees.z) <= TOLERANCE)
	assert(camera.size > end_camera.size, "The cutscene should gently tighten its frame")

	scene.free()
	print("Jingdezhen courtyard cameras stay orthographic and level through the gentle push-in.")
	quit(0)
