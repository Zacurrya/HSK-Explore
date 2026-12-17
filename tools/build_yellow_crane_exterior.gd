extends SceneTree
## Offline editor builder for editable, surfaced 3D meshes. It never runs in gameplay.
## Sources: https://english.wuhan.gov.cn/travel/tourist4attractions4an4incomplete4list/202110/t20211026_1819226.shtml
## Morning aerial: https://english.wuhan.gov.cn/H_1/NWP/202508/t20250825_2637791.shtml
const MODEL := "res://assets/models/wuhan/yellow_crane_tower.tscn"
const VIEW := "res://scenes/chapter_07_wuhan/parts/yellow_crane_exterior_view.tscn"
var palette := {}
var box_meshes := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if FileAccess.file_exists(MODEL) and FileAccess.file_exists(VIEW) and "--rebake-wuhan-tower" not in OS.get_cmdline_user_args():
		print("Preserving the saved Yellow Crane Tower scenes.")
		quit()
		return
	for pair in [
		["Granite","#a8ae9c"],["Foundation","#818e7f"],["StoneRelief","#c5c3ad"],["TimberRed","#973f30"],
		["SideRed","#713d36"],["PanelIvory","#cfb58b"],["LatticeShadow","#59404a"],["Glazing","#586e68"],
		["Balustrade","#ceb48a"],["BracketGreen","#4c6260"],["GoldFrame","#a67c3f"],
		["GoldenGlaze","#d5a252"],["GlazeEdge","#8f5a36"],["GlazeHighlights","#e4b365"],["RoofShade","#b48146"],
		["SignBlue","#2d4e5b"],["FinialGold","#d7b85f"]]:
		var material := StandardMaterial3D.new()
		material.resource_name = pair[0]
		material.albedo_color = Color(pair[1])
		material.roughness = 0.90
		material.metallic_specular = 0.12
		# Some of the faceted eaves show their underside from ground level.
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		palette[pair[0]] = material

	var model := Node3D.new()
	model.name = "YellowCraneTower"
	model.set_meta("art_reference", "Yellow Crane Tower, seen from Snake Hill; original simplified exterior.")
	_terrace(model)
	var lower_metrics := [[3.1,12.0,15.0],[12.1,19.9,13.4],[20.0,27.5,12.0],[27.6,34.7,10.5],[34.8,42.6,9.0]]
	for i in 5:
		var tier := Node3D.new()
		_attach(model,model,tier,"Storey%02d" % (i+1))
		_storey(model,tier,i,lower_metrics[i])
	_finial(model)
	if not _save(model,MODEL):
		model.free()
		quit(1)
		return
	model.free()
	var view_scene := _view()
	var ok := _save(view_scene,VIEW)
	view_scene.free()
	quit(0 if ok else 1)

func _save(node: Node, path: String) -> bool:
	var packed := PackedScene.new()
	var error := packed.pack(node)
	if error == OK:
		error = ResourceSaver.save(packed,path)
	if error != OK:
		push_error(path + ": " + error_string(error))
	return error == OK

func _attach(root_node: Node, parent: Node, item: Node, item_name: String) -> void:
	item.name = item_name
	parent.add_child(item)
	item.owner = root_node

func _mesh(root_node: Node, parent: Node, item_name: String, at: Vector3, body: Mesh, swatch: String = "") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = body
	instance.position = at
	if not swatch.is_empty(): instance.material_override = palette[swatch]
	_attach(root_node,parent,instance,item_name)
	return instance

func _box(root_node: Node, parent: Node, item_name: String, at: Vector3, size: Vector3, swatch: String) -> MeshInstance3D:
	if not box_meshes.has(size):
		var shape := BoxMesh.new()
		shape.size = size
		box_meshes[size] = shape
	return _mesh(root_node,parent,item_name,at,box_meshes[size],swatch)

func _terrace(root_node: Node3D) -> void:
	var terrace := Node3D.new()
	_attach(root_node,root_node,terrace,"GraniteTerraces")
	_box(root_node,terrace,"LowerPlinth",Vector3(0,0.48,0),Vector3(32.9,0.96,32.4),"Foundation")
	_box(root_node,terrace,"UpperPlinth",Vector3(0,1.52,0),Vector3(30.3,1.12,29.9),"Granite")
	_box(root_node,terrace,"StoneDeck",Vector3(0,2.24,0),Vector3(29.2,0.34,29.2),"StoneRelief")
	for i in 5:
		_box(root_node,terrace,"FrontStair"+str(i),Vector3(0,0.20+0.20*i,19.8-0.78*i),
			Vector3(7.8,0.40+0.40*i,0.80),"Granite")
	for side in 4:
		var rail := Node3D.new()
		rail.rotation_degrees.y = side*90.0
		_attach(root_node,terrace,rail,"StoneRail"+str(side))
		for wing in [-1,1]:
			_box(root_node,rail,"Cap"+str(wing),Vector3(wing*8.9,3.04,14.2),Vector3(10.0,0.19,0.30),"StoneRelief")
			for i in 7:
				_box(root_node,rail,"Post%d_%d" % [wing,i],Vector3(wing*(4.1+i*1.54),2.72,14.20),
					Vector3(0.32,0.78,0.32),"StoneRelief")

func _storey(root_node: Node3D, tier: Node3D, index: int, data: Array) -> void:
	var floor_y: float = data[0]
	var roof_y: float = data[1]
	var roof_radius: float = data[2]
	var wall_radius := roof_radius*0.66
	var height := roof_y-floor_y-0.55
	var center := floor_y+height*0.5
	_box(root_node,tier,"EnclosedCore",Vector3(0,center,0),Vector3(wall_radius*1.84,height,wall_radius*1.84),"SideRed")
	_box(root_node,tier,"GalleryDeck",Vector3(0,floor_y,0),Vector3(roof_radius*1.61,0.46,roof_radius*1.61),"PanelIvory")
	for side in 4:
		var elevation := Node3D.new()
		elevation.rotation_degrees.y = side*90.0
		_attach(root_node,tier,elevation,"Elevation"+str(side))
		var span := wall_radius*1.79
		for j in 5:
			var x := (j-2)*span/4.0
			_box(root_node,elevation,"CinnabarPier"+str(j),Vector3(x,center,wall_radius*0.94),Vector3(0.70,height,0.78),"TimberRed")
			if j<4:
				var bay_x := x + span/8.0
				var bay := span/4.0-0.66
				var deep := roof_radius*0.77
				var rail_y := floor_y+0.92
				var panel_y := floor_y+height*0.52
				_box(root_node,elevation,"WallBay"+str(j),Vector3(bay_x,center,wall_radius*0.93),Vector3(bay,height*0.84,0.31),"PanelIvory")
				_box(root_node,elevation,"WindowFrame"+str(j),Vector3(bay_x,panel_y+0.06,wall_radius*0.99),Vector3(bay*0.64,height*0.53,0.17),"LatticeShadow")
				_box(root_node,elevation,"GlazedBay"+str(j),Vector3(bay_x,panel_y+0.08,wall_radius*1.001),Vector3(bay*0.52,height*0.46,0.13),"Glazing")
				for bar in [-1,0,1]:
					_box(root_node,elevation,"Lattice%d_%d" % [j,bar],Vector3(bay_x+bar*bay*0.125,panel_y,wall_radius*1.016),
						Vector3(0.08,height*0.47,0.10),"GoldFrame")
				_box(root_node,elevation,"PaneCrossbar"+str(j),Vector3(bay_x,panel_y,wall_radius*1.019),
					Vector3(bay*0.53,0.09,0.10),"GoldFrame")
				_box(root_node,elevation,"Baluster"+str(j),Vector3(bay_x,rail_y-0.27,deep),
					Vector3(0.24,0.77,0.24),"TimberRed")
				_box(root_node,elevation,"EaveBracket"+str(j),Vector3(bay_x,roof_y-0.65,wall_radius*1.14),
					Vector3(0.68,0.45,2.28),"BracketGreen")
		_box(root_node,elevation,"RailCap",Vector3(0,floor_y+1.05,roof_radius*0.77),
			Vector3(roof_radius*1.52,0.14,0.24),"Balustrade")
		_box(root_node,elevation,"BeltBeam",Vector3(0,roof_y-0.81,wall_radius),
			Vector3(roof_radius*1.47,0.30,0.39),"TimberRed")
		if (index==0 or index==2) and side==0:
			_box(root_node,elevation,"EnamelPlaque",Vector3(0,roof_y-2.0,wall_radius*1.040),
				Vector3(4.1,1.23,0.16),"GoldFrame")
			_box(root_node,elevation,"PlaqueField",Vector3(0,roof_y-2.0,wall_radius*1.051),
				Vector3(3.8,1.02,0.12),"SignBlue")
	_roof(root_node,tier,index,roof_radius,roof_y)

func _outline(i: int) -> Vector2:
	var corners := [Vector2(-0.74,-1),Vector2(0.74,-1),Vector2(1,-0.74),Vector2(1,0.74),
		Vector2(0.74,1),Vector2(-0.74,1),Vector2(-1,0.74),Vector2(-1,-0.74)]
	return corners[i/2] if i%2==0 else corners[i/2].lerp(corners[(i/2+1)%8],0.5)

func _roof_point(roof_r: float, y: float, k: int, segment: int, top: bool) -> Vector3:
	var scales := [1.0, 0.88, 0.70, 0.34 if top else 0.50]
	var elevations := [0.0, -0.06, 0.61, 4.3 if top else 2.0]
	var tip := 1.07 if segment%2==0 else (0.81 if segment%4==3 else 0.0)
	var xy := _outline(segment)*roof_r*float(scales[k])
	return Vector3(xy.x,y+float(elevations[k])+tip*[1.0,0.37,0.16,0.0][k],xy.y)

func _vertex(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)

func _panel(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_vertex(s,a,c,b)
	_vertex(s,a,d,c)

func _roof(root_node: Node3D, parent: Node3D, index: int, r: float, y: float) -> void:
	var is_top := index==4
	var roof := Node3D.new()
	_attach(root_node,parent,roof,"UpturnedGoldenEaves")
	var panels := []
	for name in ["GoldenGlaze","RoofShade","GlazeEdge","GlazeHighlights"]:
		var s := SurfaceTool.new()
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
		s.set_material(palette[name])
		panels.append(s)
	for i in 16:
		var j := (i+1)%16
		for k in 3:
			var a := _roof_point(r,y,k,i,is_top)
			var b := _roof_point(r,y,k,j,is_top)
			var c := _roof_point(r,y,k+1,j,is_top)
			var d := _roof_point(r,y,k+1,i,is_top)
			_panel(panels[0 if i%8<4 else 1],a,b,c,d)
			# Visible rows of glazed tiles, narrow tapered raised seams.
			for rib in range(1,5):
				var t := float(rib)/5.0
				var tip_a := a.lerp(b,t) + Vector3.UP*0.05
				var tip_b := d.lerp(c,t) + Vector3.UP*0.05
				var width := (b-a).normalized()*0.063
				_panel(panels[3],tip_a-width,tip_a+width,tip_b+width,tip_b-width)
		var rim := _roof_point(r,y,0,i,is_top)
		var next_rim := _roof_point(r,y,0,j,is_top)
		_panel(panels[2],rim,next_rim,next_rim-Vector3.UP*0.24,rim-Vector3.UP*0.24)
		var c := _roof_point(r,y,3,i,is_top)
		var d := _roof_point(r,y,3,j,is_top)
		_vertex(panels[0],c,Vector3(0,c.y+0.43,0),d)
	var mesh := ArrayMesh.new()
	mesh.resource_name = "Five divided roof pitches"
	for surface: SurfaceTool in panels:
		surface.generate_normals()
		surface.commit(mesh)
	_mesh(root_node,roof,"GlazedFacetsAndRidges",Vector3.ZERO,mesh)

func _finial(root_node: Node3D) -> void:
	for i in 4:
		var ball := SphereMesh.new()
		ball.radius = [0.81,0.59,0.38,0.20][i]
		ball.height = ball.radius*1.62
		ball.radial_segments = 12
		ball.rings = 6
		_mesh(root_node,root_node,"GoldenFinial"+str(i),Vector3(0,47.51+0.73*i,0),ball,"FinialGold")
	var spike := CylinderMesh.new()
	spike.top_radius = 0.025
	spike.bottom_radius = 0.24
	spike.height = 1.72
	spike.radial_segments = 10
	_mesh(root_node,root_node,"FinialPoint",Vector3(0,50.53,0),spike,"FinialGold")

func _view() -> Node2D:
	var view_root := Node2D.new()
	view_root.name = "YellowCraneExterior"
	view_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var panel := SubViewportContainer.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(344,304)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.stretch = true
	_attach(view_root,view_root,panel,"LiveTowerView")
	var viewport := SubViewport.new()
	viewport.size = Vector2i(344,304)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_attach(view_root,panel,viewport,"ModelViewport")
	var tower := (load(MODEL) as PackedScene).instantiate()
	_attach(view_root,viewport,tower,"YellowCraneTower")
	var daylight := WorldEnvironment.new()
	var ambience := Environment.new()
	ambience.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambience.ambient_light_color = Color("#d7e5e6")
	ambience.ambient_light_energy = 0.61
	daylight.environment = ambience
	_attach(view_root,viewport,daylight,"Ambience")
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-49,-31,0)
	sunlight.light_color = Color("#fff0cf")
	sunlight.light_energy = 0.99
	_attach(view_root,viewport,sunlight,"Sun")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 62.0
	camera.transform = Transform3D(Basis(),Vector3(68,65,113)).looking_at(Vector3(0,24,0))
	camera.near = 0.25
	camera.far = 350
	camera.current = true
	_attach(view_root,viewport,camera,"ElevationCamera")
	return view_root
