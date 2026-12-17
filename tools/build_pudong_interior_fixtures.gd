@tool
extends SceneTree
## Explicit editor-side bake of the editable interior props; no gameplay generator.
const PARTS := "res://scenes/chapter_01_arrival/parts/"
const MODELS := "res://assets/models/pudong/"
var edit: Node3D
var palette := {}

func _initialize() -> void:
	var replace := "--replace" in OS.get_cmdline_user_args()
	for id in ["drinking_station", "escalator_edges"]:
		var source := MODELS+String(id)+".tscn"
		var part := PARTS+"pudong_"+String(id)+".tscn"
		if not replace and (FileAccess.file_exists(source) or FileAccess.file_exists(part)):
			continue
		edit = Node3D.new()
		edit.name = String(id).to_pascal_case()
		if id=="drinking_station":
			_station()
		else:
			_escalator()
		var packed := _save(edit,source)
		edit.free()
		if packed == null:
			quit(ERR_CANT_CREATE)
			return
		var projection := _viewport(id,ResourceLoader.load(source,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene)
		var rendered := _save(projection,part)
		projection.free()
		if rendered == null:
			quit(ERR_CANT_CREATE)
			return
	print("Baked native Pudong drinking station and escalator edges")
	quit()

func _save(owner: Node, path: String) -> PackedScene:
	var packed := PackedScene.new()
	if packed.pack(owner)!=OK or ResourceSaver.save(packed,path,ResourceSaver.FLAG_CHANGE_PATH)!=OK:
		push_error("Could not write "+path)
		return null
	return packed

func _own(parent: Node, node: Node, root_node: Node) -> void:
	parent.add_child(node,true)
	node.owner = root_node

func _material(tint: String) -> StandardMaterial3D:
	if not palette.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(tint)
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if mat.albedo_color.a < 1.0:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		palette[tint] = mat
	return palette[tint]

func _mesh(id: String, at: Vector3, shape: Mesh, tint: String) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = id
	mesh.mesh = shape
	mesh.material_override = _material(tint)
	mesh.position = at
	_own(edit,mesh,edit)
	return mesh

func _box(id: String, at: Vector3, size: Vector3, tint: String) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(id,at,box,tint)

func _bar(id: String, start: Vector3, end: Vector3, radius: float, tint: String) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = start.distance_to(end)
	cylinder.radial_segments = 8
	cylinder.rings = 1
	var mesh := _mesh(id,(start+end)/2.0,cylinder,tint)
	mesh.quaternion = Quaternion(Vector3.UP,(end-start).normalized())

func _panel(id: String, face: PackedVector2Array, depth: float, tint: String) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [depth, depth-1.8]:
		for j in Geometry2D.triangulate_polygon(face):
			surface.add_vertex(Vector3(face[j].x,face[j].y,side))
	for i in face.size():
		var a := face[i]
		var b := face[(i+1)%face.size()]
		for p in [Vector3(a.x,a.y,depth),Vector3(b.x,b.y,depth),Vector3(a.x,a.y,depth-1.8),Vector3(b.x,b.y,depth),Vector3(b.x,b.y,depth-1.8),Vector3(a.x,a.y,depth-1.8)]:
			surface.add_vertex(p)
	surface.generate_normals()
	_mesh(id,Vector3.ZERO,surface.commit(),tint)

func _station() -> void:
	# Steel public filling station: no grid billboard or baked flat texture.
	_box("DarkCabinetOutline",Vector3(0,1,0),Vector3(47,75,17),"#253249")
	_box("BrushedSteelBody",Vector3(-1,1,1),Vector3(42,70,17),"#748da1")
	_box("RightHousingShade",Vector3(19,1,9.7),Vector3(3,68,2),"#475e7a")
	_box("LeftBrightFold",Vector3(-20,1,9.7),Vector3(2.4,68,2),"#a9c0ce")
	_box("PaleCappedRoof",Vector3(-1,36,1),Vector3(43,3,18),"#afc5ce")
	_box("RaisedBackWall",Vector3(-1,2,11),Vector3(34,26,5),"#253d59")
	_box("InsetBackPanel",Vector3(-1,2,13.6),Vector3(30,23,1),"#344e68")
	_box("ReceiverBasins",Vector3(-1,-11,16),Vector3(35,4,10),"#798e9e")
	_box("ReceiverTrough",Vector3(-1,-9.1,15),Vector3(30,1,7),"#3e536a")
	for x in [-13.5,-10.0,-6.5,-3.0,.5,4.0,7.5,11.0]:
		_box("DripGrateSlat",Vector3(x,-9,15),Vector3(1.2,1.15,7),"#b6c0bc")
	for i in 2:
		var x := -10.0 if i==0 else 9.0
		var name := "Hot" if i==0 else "Cold"
		_bar(name+"TapMetalStem",Vector3(x,11,13),Vector3(x,11,23),2.15,"#92a8ba")
		_bar(name+"Spout",Vector3(x,11,22),Vector3(x,7,22),2.0,"#bcc6c5")
		_box(name+"TapControl",Vector3(x,14,15),Vector3(7,3.3,5),"#e07c6d" if i==0 else "#6fc4e2")
		_box(name+"ControlShade",Vector3(x,12.6,18),Vector3(6,1.4,2),"#a04e51" if i==0 else "#4a82af")
	_box("TopEnamelPlate",Vector3(-1,25,11),Vector3(34,15,4),"#436d89")
	_panel("RaisedDropletEmblem",PackedVector2Array([Vector2(-1,32),Vector2(3.8,25),Vector2(3,21),Vector2(0,19.5),Vector2(-4,21),Vector2(-5,25)]),13.2,"#a3e1e7")
	_box("SmallStatusLight",Vector3(13,26,13.4),Vector3(3,2,1),"#97e6c6")
	_box("BottleCompartmentSkirt",Vector3(-1,-23,10.4),Vector3(37,16,2),"#6f869c")
	for y in [-24,-27,-30]:
		_box("VentRib",Vector3(-1,y,11.7),Vector3(30,1,1),"#5a738b")
	_box("FootPlinth",Vector3(0,-35,0),Vector3(44,4,21),"#3b4c64")

func _escalator() -> void:
	# Existing animated treads fill the open centre. These rails and casing
	# make the slope and entry throat physically visible without changing it.
	for side: float in [-1.0, 1.0]:
		var glass := PackedVector2Array()
		for v: Vector2 in [Vector2(37,80),Vector2(40,72),Vector2(42,-47),Vector2(47,-64),Vector2(40,-72),Vector2(34,-64),Vector2(32,-54),Vector2(34,70)]:
			glass.append(Vector2(side*v.x,v.y))
		_panel("TintedGlassBalustrade",glass,6.0,"#5b9fac85")
		_bar("RubberHandrail",Vector3(side*37,75,8),Vector3(side*38,-48,8),2.7,"#24374e")
		_bar("AmberHandrailReturn",Vector3(side*38,-48,8),Vector3(side*44,-65,8),2.7,"#283b52")
		_bar("TopCatchLight",Vector3(side*36.5,74,10.5),Vector3(side*37.5,-43,10.5),.65,"#a4c9c3")
		_bar("SteelLandingNose",Vector3(side*34,-72,7),Vector3(side*44,-67,7),3.3,"#7898a7")
		for y in [-51,-20,11,42,67]:
			_box("BalustradePost",Vector3(side*37,y,7),Vector3(4,2,4),"#799eab")
		_box("DirectionStatusLamp",Vector3(side*43,-62,11),Vector3(3,3,2),"#8de0c1")
	_box("CombPlateFrame",Vector3(0,-73,1),Vector3(86,8,4),"#2f4965")
	_box("CreamSafetyLedge",Vector3(0,-75,3),Vector3(73,3,2),"#e5bb74")
	for x in range(-35,36,3):
		_box("CombPlateRib",Vector3(x,-69,3),Vector3(1,5,2),"#6b8598")
	_box("UpperLintelShadow",Vector3(0,79,1),Vector3(81,12,4),"#24364e")

func _viewport(id: String, scene: PackedScene) -> Node2D:
	var station := id=="drinking_station"
	var root_node := Node2D.new()
	root_node.name = "WaterDispenser" if station else "EscalatorEdges"
	root_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var size := Vector2i(96,116) if station else Vector2i(104,176)
	var layer := SubViewportContainer.new()
	layer.name = "NativeModelProjection"
	layer.size = Vector2(size)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_own(root_node,layer,root_node)
	var view := SubViewport.new()
	view.name = "EditableFixtures"
	view.size = size
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_own(layer,view,root_node)
	var model := scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE) as Node3D
	_own(view,model,root_node)
	var camera := Camera3D.new()
	camera.name = "OrthographicViewport"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = float(size.y)
	camera.position = Vector3(11,20,250) if station else Vector3(0,0,250)
	if station:
		camera.rotation = Vector3(-0.064,0.042,0.0)
	camera.current = true
	_own(view,camera,root_node)
	if station:
		_marker(root_node,"Approach",Vector2(48,136))
		_marker(root_node,"Indicator",Vector2(48,13))
	else:
		_marker(root_node,"Tunnel",Vector2(52,31))
	return root_node

func _marker(root_node: Node2D, id: String, at: Vector2) -> void:
	var marker := Marker2D.new()
	marker.name = id
	marker.position = at
	_own(root_node,marker,root_node)
