@tool
extends SceneTree
## Explicit authoring of the single camera used by all landward Bund props.
const SPEC := "res://tools/recipes/bund_live_props.json"
const OUT := "res://scenes/chapter_02_shanghai/parts/bund_live_props.tscn"
const MODEL_DIR := "res://assets/models/shanghai/bund/"
const PX := 24.0
const PITCH := PI * 24.0 / 180.0

func _initialize() -> void:
	if FileAccess.file_exists(OUT) and not "--replace" in OS.get_cmdline_user_args():
		print("Keeping authored Bund prop layer.")
		quit()
		return
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	var span := Vector2i(int(spec.size[0]),int(spec.size[1]))
	var top_left := Vector2(spec.origin[0],spec.origin[1])
	var view := Node2D.new()
	view.name = "BundLiveProps"
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.set_meta("map_origin", top_left)
	view.set_meta("original_placement_count", spec.items.size())
	var frame := SubViewportContainer.new()
	frame.name = "StreetModelRender"
	frame.size = Vector2(span)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.stretch = true
	frame.stretch_shrink = 1
	_attach(view,frame,view)
	var world := SubViewport.new()
	world.name = "SharedStreetWorld"
	world.size = span
	world.own_world_3d = true
	world.transparent_bg = true
	world.gui_disable_input = true
	# Fixed scenery: Godot rasterizes the live meshes on location load, then retains
	# the frame while the 2D walking camera scrolls, avoiding a full pass every tick.
	world.render_target_update_mode = SubViewport.UPDATE_ONCE
	_attach(frame,world,view)
	var env := WorldEnvironment.new()
	env.name = "BundClearDay"
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#dbe3dd")
	env.environment.ambient_light_energy = 0.79
	_attach(world,env,view)
	var sun := DirectionalLight3D.new()
	sun.name = "SoftNorthwestSun"
	sun.light_color = Color("#fff4ca")
	sun.light_energy = 0.79
	sun.rotation_degrees = Vector3(-61,-25,0)
	_attach(world,sun,view)
	var camera := Camera3D.new()
	camera.name = "SharedStreetCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.near = 0.1
	camera.far = 180
	camera.size = float(span.y)/PX
	camera.transform = Transform3D(Basis.IDENTITY,Vector3(0,sin(PITCH)*90,cos(PITCH)*90)).looking_at(Vector3.ZERO)
	_attach(world,camera,view)
	var art := Node3D.new()
	art.name = "VehiclesAndStreetscape"
	_attach(world,art,view)
	for spot in spec.items:
		var asset := load(MODEL_DIR+String(spot.model)+".tscn") as PackedScene
		var prop := asset.instantiate() as Node3D
		prop.name = spot.name
		var at := Vector2(spot.at[0],spot.at[1])
		var local := at-top_left-Vector2(span)*0.5
		prop.position = Vector3(local.x/PX,0,local.y/(PX*sin(PITCH)))
		prop.scale = Vector3(spot.scale[0],spot.scale[1],spot.scale[2])
		prop.rotation_degrees.y = float(spot.yaw)
		prop.set_meta("authored_foot_2d",at)
		prop.set_meta("footprint_node",String(spot.get("footprint","")))
		_attach(art,prop,view)
	var packed := PackedScene.new()
	var error := packed.pack(view)
	if error==OK: error = ResourceSaver.save(packed,OUT)
	view.free()
	print("Bund shared layer: ",error)
	quit(error)

func _attach(parent: Node, child: Node, root_node: Node) -> void:
	parent.add_child(child)
	child.owner = root_node
