extends SceneTree
## Offline editor builder for editable, surfaced 3D meshes. It never runs in gameplay.
## Sources: https://english.wuhan.gov.cn/travel/tourist4attractions4an4incomplete4list/202110/t20211026_1819226.shtml
## Morning aerial: https://english.wuhan.gov.cn/H_1/NWP/202508/t20250825_2637791.shtml
const MODEL := "res://assets/models/wuhan/yellow_crane_tower.tscn"
const VIEW := "res://scenes/chapter_07_wuhan/parts/yellow_crane_exterior_view.tscn"
const SIGNS := preload("res://assets/art/ui/fonts/noto_sc.otf")
const INK := preload("res://scripts/chapter_07_wuhan/tower_ink_contour.gdshader")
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
		["Granite","#a49d89"],["Foundation","#777264"],["StoneRelief","#c6bba2"],["TimberRed","#984334"],
		["SideRed","#713d36"],["PanelIvory","#cfb58b"],["LatticeShadow","#3f3539"],["Glazing","#435451"],
		["Balustrade","#ceb48a"],["BracketGreen","#4c6260"],["GoldFrame","#a67c3f"],
		["GoldenGlaze","#b98123"],["GlazeEdge","#563620"],["GlazeHighlights","#e5ad42"],["RoofShade","#8e5b26"],["GableRed","#693422"],
		["SignBlue","#2d4e5b"],["FinialGold","#d7b85f"],["WarmInk","#57371f"],["BrushedBeam","#674a32"],
		["VestibuleDark","#332833"],["ThresholdWarm","#b49a70"],["PagodaShade","#918879"],["WhiteStone","#c9c4b0"],
		["BronzePatina","#66877a"],["BronzeGold","#9d8050"],["BronzeShade","#4f6158"]]:
		var material := StandardMaterial3D.new()
		material.resource_name = pair[0]
		material.albedo_color = Color(pair[1])
		material.roughness = 0.90
		material.metallic_specular = 0.12
		# Some of the faceted eaves show their underside from ground level.
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		palette[pair[0]] = material

	var model := Node3D.new()
	model.set_meta("design_height_metres",51.41)
	model.set_meta("lower_roof_width_metres",30.0)
	model.name = "YellowCraneTower"
	model.set_meta("art_reference", "Qing-derived 1985 Yellow Crane Tower on Snake Hill. Clipped corners, split golden eaves and four principal gables per tier; original game-scale interpretation.")
	_terrace(model)
	var lower_metrics := [[3.1,11.1,15.0],[13.1,18.65,13.6],[21.0,26.3,12.15],[28.9,33.8,10.64],[36.55,43.10,9.5]]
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

func _terrace(root_node: Node) -> void:
	var terrace := Node3D.new()
	_attach(root_node,root_node,terrace,"GraniteTerraces")
	_box(root_node,terrace,"LowerPlinth",Vector3(0,0.48,0),Vector3(32.9,0.96,32.4),"Foundation")
	_box(root_node,terrace,"UpperPlinth",Vector3(0,1.52,0),Vector3(30.3,1.12,29.9),"Granite")
	_box(root_node,terrace,"StoneDeck",Vector3(0,2.24,0),Vector3(29.2,0.34,29.2),"StoneRelief")
	# Wide west stair reaches the raised floor. Open lane matches the door.
	for i in 7:
		var front := 25.8-float(i)*1.55
		var riser := 0.35+float(i)*0.43
		var deep := front-14.05
		_box(root_node,terrace,"FrontStair"+str(i),Vector3(0,riser*0.50,(front+14.05)*0.50),
			Vector3(10.3,riser,deep),"Granite")
		_box(root_node,terrace,"TreadLip"+str(i),Vector3(0,riser-0.03,front-0.15),
			Vector3(10.40,0.16,0.29),"StoneRelief")
	for side: float in [-1.0,1.0]:
		_box(root_node,terrace,"StairWingNewel"+str(side),Vector3(side*5.50,0.62,25.37),Vector3(0.98,1.24,0.95),"StoneRelief")
		_box(root_node,terrace,"CappedNewel"+str(side),Vector3(side*5.50,1.24,25.37),Vector3(1.14,0.18,1.12),"ThresholdWarm")
		_rod(root_node,terrace,"InclinedStoneWing"+str(side),Vector3(side*5.50,0.70,24.99),Vector3(side*5.50,3.10,14.50),0.31,0.29,"Granite")
	for side in 4:
		var rail := Node3D.new()
		rail.rotation_degrees.y = side*90.0
		_attach(root_node,terrace,rail,"StoneRail"+str(side))
		for wing in [-1,1]:
			_box(root_node,rail,"Cap"+str(wing),Vector3(wing*8.9,3.04,14.2),Vector3(10.0,0.19,0.30),"StoneRelief")
			for i in 7:
				_box(root_node,rail,"Post%d_%d" % [wing,i],Vector3(wing*(4.1+i*1.54),2.72,14.20),
					Vector3(0.32,0.78,0.32),"StoneRelief")

func _storey(root_node: Node, tier: Node3D, index: int, data: Array) -> void:
	var floor_y: float = data[0]
	var roof_y: float = data[1]
	var roof_radius: float = data[2]
	var wall_radius := roof_radius*0.66
	var height := roof_y-floor_y-0.55
	var center := floor_y+height*0.5
	_octagonal_prism(root_node,tier,"OctagonalEnclosedCore",Vector3(0,center,0),height,wall_radius*0.92,"SideRed",index==0)
	_octagonal_prism(root_node,tier,"OctagonalGalleryDeck",Vector3(0,floor_y,0),0.46,roof_radius*0.81,"PanelIvory")
	for side in 4:
		var elevation := Node3D.new()
		elevation.rotation_degrees.y = side*90.0
		_attach(root_node,tier,elevation,"Elevation"+str(side))
		var front_entrance := index==0 and side==0
		var span := wall_radius*1.79
		for j in 5:
			var x := (j-2)*span/4.0
			if front_entrance and j==2:
				continue
			_rod(root_node,elevation,"CinnabarPier"+str(j),Vector3(x,floor_y,wall_radius*0.94),Vector3(x,floor_y+height,wall_radius*0.94),0.37,0.32,"TimberRed")
			_box(root_node,elevation,"PierShoe"+str(j),Vector3(x,floor_y+0.18,wall_radius*0.94),Vector3(0.85,0.36,0.84),"Balustrade")
			if j<4 and not (front_entrance and j==1):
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
					Vector3(0.72,0.46,2.55),"BracketGreen")
				_box(root_node,elevation,"SecondBracket"+str(j),Vector3(bay_x,roof_y-1.13,wall_radius*1.08),Vector3(0.56,0.35,1.44),"GoldFrame")
		if front_entrance:
			for wing: float in [-1.0,1.0]:
				_box(root_node,elevation,"SplitGalleryRail"+str(wing),Vector3(wing*8.40,floor_y+1.05,roof_radius*0.77),
					Vector3(5.80,0.17,0.26),"Balustrade")
			_front_entrance(root_node,elevation,floor_y,wall_radius)
		else:
			_box(root_node,elevation,"RailCap",Vector3(0,floor_y+1.05,roof_radius*0.77),
				Vector3(roof_radius*1.52,0.14,0.24),"Balustrade")
		_box(root_node,elevation,"BeltBeam",Vector3(0,roof_y-0.81,wall_radius),
			Vector3(roof_radius*1.47,0.30,0.39),"TimberRed")
		if not front_entrance:
			_box(root_node,elevation,"RecessedGalleryShadowLine",Vector3(0,floor_y+0.18,roof_radius*0.79),
				Vector3(roof_radius*1.44,0.18,0.27),"BrushedBeam")
		if index==2 and side==0:
			_box(root_node,elevation,"EnamelPlaque",Vector3(0,roof_y-2.0,wall_radius*1.040),
				Vector3(4.1,1.23,0.16),"GoldFrame")
			_box(root_node,elevation,"PlaqueField",Vector3(0,roof_y-2.0,wall_radius*1.051),
				Vector3(3.8,1.02,0.12),"SignBlue")
	_roof(root_node,tier,index,roof_radius,roof_y)

func _front_entrance(root_node: Node, face: Node3D, base: float, width: float) -> void:
	var portal := Node3D.new()
	portal.position = Vector3(0,base,width*1.04)
	_attach(root_node,face,portal,"WestFrontEntrance")
	_box(root_node,portal,"RecessedInterior",Vector3(0,2.60,-3.06),Vector3(8.4,5.2,0.18),"VestibuleDark")
	_box(root_node,portal,"StoneThreshold",Vector3(0,0.08,1.95),Vector3(9.14,0.22,7.4),"StoneRelief")
	_box(root_node,portal,"WarmInnerSill",Vector3(0,0.21,1.00),Vector3(8.1,0.11,0.44),"ThresholdWarm")
	for side: float in [-1.0,1.0]:
		_box(root_node,portal,"CinnabarJamb"+str(side),Vector3(side*4.40,2.65,0.56),Vector3(0.64,5.3,1.22),"TimberRed")
		_box(root_node,portal,"GoldJambEdge"+str(side),Vector3(side*4.04,2.64,1.15),Vector3(0.19,5.16,0.18),"GoldFrame")
		var leaf := Node3D.new()
		leaf.position = Vector3(side*3.68,0,0.78)
		leaf.rotation_degrees.y=48.0*side
		_attach(root_node,portal,leaf,"OpenRedDoor"+str(side))
		_box(root_node,leaf,"TimberLeaf",Vector3(-side*0.87,2.48,0),Vector3(1.74,4.88,0.26),"TimberRed")
		for y: float in [1.14,2.30,3.46]:
			_box(root_node,leaf,"RecessedRedPanel"+str(y),Vector3(-side*0.87,y,0.15),Vector3(1.32,0.92,0.13),"SideRed")
		_box(root_node,leaf,"SmallBrassDoorPull",Vector3(-side*1.45,2.54,0.21),Vector3(0.22,0.36,0.13),"FinialGold")
	_box(root_node,portal,"DeepDoorLintel",Vector3(0,5.38,0.60),Vector3(9.66,0.67,1.30),"TimberRed")
	_box(root_node,portal,"LintelGlazeShadow",Vector3(0,5.10,1.28),Vector3(8.77,0.28,0.19),"WarmInk")
	_box(root_node,portal,"MainPlaqueGoldFrame",Vector3(0,6.09,1.34),Vector3(6.60,1.21,0.23),"GoldFrame")
	_box(root_node,portal,"MainPlaqueLacquer",Vector3(0,6.09,1.48),Vector3(6.17,0.95,0.17),"SignBlue")
	var plaque := Label3D.new()
	plaque.text = "气吞云梦"
	plaque.font = SIGNS
	plaque.font_size = 32
	plaque.pixel_size = 0.028
	plaque.position = Vector3(0,6.10,1.60)
	plaque.modulate = Color("#e6bc66")
	plaque.outline_size = 0
	_attach(root_node,portal,plaque,"WestPlaque")
	# Human doors sit within the much taller ceremonial timber opening.
	for side: float in [-1.0,1.0]:
		_box(root_node,portal,"HumanSideLight"+str(side),Vector3(side*2.85,1.60,0.31),Vector3(1.95,3.20,0.26),"SideRed")
		_box(root_node,portal,"HumanSideLattice"+str(side),Vector3(side*2.85,2.18,0.50),Vector3(1.54,1.62,0.16),"LatticeShadow")
		for x in [-.52,0.0,.52]:
			_box(root_node,portal,"HumanVertical"+str(side)+str(x),Vector3(side*2.85+x,2.18,.62),Vector3(.085,1.62,.12),"BrushedBeam")
		for yy in [1.63,2.17,2.7]:
			_box(root_node,portal,"HumanHorizontal"+str(side)+str(yy),Vector3(side*2.85,yy,.64),Vector3(1.53,.10,.12),"GoldFrame")
	_box(root_node,portal,"PedestrianLintel",Vector3(0,3.32,.4),Vector3(7.65,.21,.45),"TimberRed")
	for j in range(17):
		_box(root_node,portal,"TransomBar%d"%j,Vector3((j-8)*.43,4.18,.42),Vector3(.10,1.4,.14),"BrushedBeam")
	_box(root_node,portal,"TransomStretcher",Vector3(0,4.15,.48),Vector3(7.67,.11,.14),"GoldFrame")
	var threshold := Marker3D.new()
	threshold.position = Vector3(0,0.12,3.9)
	_attach(root_node,portal,threshold,"ThresholdCentre")
	var stair_foot := Marker3D.new()
	stair_foot.position = Vector3(0,-base,31.0-portal.position.z)
	_attach(root_node,portal,stair_foot,"StairFootCentre")

func _outline(i: int) -> Vector2:
	var corners := [Vector2(-0.74,-1),Vector2(0.74,-1),Vector2(1,-0.74),Vector2(1,0.74),
		Vector2(0.74,1),Vector2(-0.74,1),Vector2(-1,0.74),Vector2(-1,-0.74)]
	return corners[i/2] if i%2==0 else corners[i/2].lerp(corners[(i/2+1)%8],0.5)

func _vertex(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)

func _panel(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_vertex(s,a,c,b)
	_vertex(s,a,d,c)

func _roof_surface(r: float, y: float, outline: Vector2, t: float, top: bool) -> Vector3:
	var axis := outline * r * lerpf(1.0,0.04 if top else 0.55,pow(t,0.85))
	var curved_hip := maxf(0.0,minf(absf(outline.x),absf(outline.y))-0.34)*3.65
	var pitch := 6.2 if top else 2.7
	var roll := pitch*(0.14*t+0.86*t*t)+pow(1.0-t,3.1)*curved_hip
	return Vector3(axis.x,y+roll,axis.y)

func _roof(root_node: Node,parent: Node3D,index: int,r: float,y: float) -> void:
	var top := index==4
	var roof := Node3D.new()
	_attach(root_node,parent,roof,"UpturnedGoldenEaves")
	var panels := _surfaces(["GoldenGlaze","RoofShade","GlazeEdge","GlazeHighlights"])
	for side in 16:
		var next := (side+1)%16
		var p0 := _outline(side)
		var p1 := _outline(next)
		for j in range(6):
			var t0 := float(j)/6.0
			var t1 := float(j+1)/6.0
			var a := _roof_surface(r,y,p0,t0,top)
			var b := _roof_surface(r,y,p1,t0,top)
			var c := _roof_surface(r,y,p1,t1,top)
			var d := _roof_surface(r,y,p0,t1,top)
			_panel(panels[0 if side in range(6,13) else 1],a,b,c,d)
			for rib in range(1,6):
				var u := float(rib)/6.0
				var width := (b-a).normalized()*0.075
				var aa := a.lerp(b,u)+Vector3.UP*0.045
				var bb := d.lerp(c,u)+Vector3.UP*0.045
				_panel(panels[3],aa-width,aa+width,bb+width,bb-width)
			if j==0:
				_panel(panels[2],a,b,b-Vector3.UP*0.35,a-Vector3.UP*0.35)
				_rod(root_node,roof,"EaveInkEdge%d"%side,a-Vector3.UP*0.19,b-Vector3.UP*0.19,0.108,0.108,"WarmInk")
				var ra := Vector3(a.x*0.63,y-0.65,a.z*0.63)
				var rb := Vector3(b.x*0.63,y-0.65,b.z*0.63)
				_panel(panels[2],ra,rb,b-Vector3.UP*0.32,a-Vector3.UP*0.32)
				# Dark, recessed rafters break the front edge without texture shimmer.
				for step in range(1,6):
					var c_a := (a-Vector3.UP*0.32).lerp(b-Vector3.UP*0.32,step/6.0)
					var c_b := ra.lerp(rb,step/6.0)
					_rod(root_node,roof,"ExposedRafter%d_%d"%[side,step],c_a,c_b,0.085,0.095,"SideRed")
		if side%2==0:
			var start := _roof_surface(r,y,p0,0.0,top)+Vector3.UP*0.10
			var end := _roof_surface(r,y,p0,0.18,top)+Vector3.UP*0.09
			_rod(root_node,roof,"RaisedHip%d"%side,start,end,0.12,0.17,"GlazeHighlights")
			_rod(root_node,roof,"AntennaTip%d"%side,start,start+Vector3(p0.x*0.59,0.62,p0.y*0.59),0.16,0.05,"GlazeEdge")
	_mesh(root_node,roof,"GlazedFacetsAndRidges",Vector3.ZERO,_commit_surfaces(panels,"Tier apron, hip tile ribs and dark eave underside"))
	# Four pronounced outward gables provide the other points in the real silhouette.
	for heading in range(4):
		var face := Node3D.new()
		face.rotation_degrees.y = float(heading)*90.0
		_attach(root_node,roof,face,"CardinalGable%d"%heading)
		_gable(root_node,face,r,y,top)

func _surfaces(names: Array) -> Array[SurfaceTool]:
	var result: Array[SurfaceTool] = []
	for name in names:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(palette[name])
		result.append(tool)
	return result

func _commit_surfaces(panels: Array[SurfaceTool], label: String) -> ArrayMesh:
	var out := ArrayMesh.new()
	out.resource_name = label
	for tool in panels:
		tool.generate_normals()
		tool.commit(out)
	return out

func _gable(root_node: Node,parent: Node3D,r: float,y: float,peak: bool) -> void:
	var panels := _surfaces(["GoldenGlaze","RoofShade","GableRed","GlazeHighlights"])
	for side: float in [-1.0,1.0]:
		var outline := r*0.48*side
		var ridge := Vector3(0,y+3.7+(1.5 if peak else 0.0),r*0.85)
		var crest := Vector3(0,y+4.05+(1.5 if peak else 0.0),r*0.44)
		var edge := Vector3(outline,y+0.98,r*1.075)
		var return_edge := Vector3(outline*0.83,y+1.62,r*0.55)
		var eave := edge+Vector3(side*0.54,0.76,0.42)
		_panel(panels[0 if side<0.0 else 1],ridge,eave,return_edge,crest)
		_vertex(panels[2],ridge,eave,eave.lerp(Vector3(0,y-0.33,r*0.90),0.86))
		_panel(panels[3],ridge+Vector3.UP*0.06,eave+Vector3.UP*0.06,eave-Vector3.UP*0.10,ridge-Vector3.UP*0.08)
		for n in range(1,9):
			var t := float(n)/9.0
			var a := ridge.lerp(eave,t)+Vector3.UP*0.035
			var b := crest.lerp(return_edge,t)+Vector3.UP*0.035
			var x := Vector3.RIGHT*0.065
			_panel(panels[3],a-x,a+x,b+x,b-x)
		_rod(root_node,parent,"RaisedEnd"+str(side),eave,eave+Vector3(side*0.47,0.46,0.10),0.16,0.045,"GlazeEdge")
		_rod(root_node,parent,"GableTrim"+str(side),ridge,eave,0.12,0.15,"GlazeHighlights")
		_rod(root_node,parent,"LowerGableContour"+str(side),ridge-Vector3.UP*0.16,eave-Vector3.UP*0.16,0.11,0.11,"WarmInk")
	_rod(root_node,parent,"AxialRidge",Vector3(0,y+4.05+(1.5 if peak else 0.0),r*0.44),Vector3(0,y+3.7+(1.5 if peak else 0.0),r*0.85),0.22,0.16,"GlazeEdge")
	_mesh(root_node,parent,"IntersectingGableTiles",Vector3.ZERO,_commit_surfaces(panels,"Separate gable planes and verge trim"))

func _rod(root_node: Node,parent: Node3D,label: String,a: Vector3,b: Vector3,bottom: float,top: float,swatch: String) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.height = a.distance_to(b)
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.radial_segments = 8
	cylinder.rings = 1
	var part := _mesh(root_node,parent,label,(a+b)*0.5,cylinder,swatch)
	part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return part

func _octagonal_prism(root_node: Node,parent: Node3D,label: String,at: Vector3,height: float,r: float,swatch: String,open_front := false) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,16,2):
		var a := _outline(i)*r
		var b := _outline((i+2)%16)*r
		var aa := Vector3(a.x,height*0.5,a.y)
		var bb := Vector3(b.x,height*0.5,b.y)
		var dz := Vector3.UP*height
		if open_front and i==8:
			# Front face is actually cut open, not a doorway painted over solid mesh.
			var upper := height*0.5
			var floor_y := -upper
			var lintel := floor_y+5.25
			var left := Vector3(4.04,upper,r)
			var right := Vector3(-4.04,upper,r)
			_panel(s,aa,left,left-dz,aa-dz)
			_panel(s,right,bb,bb-dz,right-dz)
			_panel(s,left,right,Vector3(-4.04,lintel,r),Vector3(4.04,lintel,r))
		else:
			_panel(s,aa,bb,bb-dz,aa-dz)
		_vertex(s,aa,bb,Vector3.UP*height*0.5)
	s.generate_normals()
	return _mesh(root_node,parent,label,at,s.commit(),swatch)

func _finial(root_node: Node) -> void:
	for i in 4:
		var ball := SphereMesh.new()
		ball.radius = [0.81,0.59,0.38,0.20][i]
		ball.height = ball.radius*1.62
		ball.radial_segments = 12
		ball.rings = 6
		_mesh(root_node,root_node,"GoldenFinial"+str(i),Vector3(0,49.05+0.47*i,0),ball,"FinialGold")
	var spike := CylinderMesh.new()
	spike.top_radius = 0.025
	spike.bottom_radius = 0.24
	spike.height = 1.72
	spike.radial_segments = 10
	_mesh(root_node,root_node,"FinialPoint",Vector3(0,50.55,0),spike,"FinialGold")

func _view() -> Node2D:
	var view_root := Node2D.new()
	view_root.name = "YellowCraneExterior"
	view_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var panel := SubViewportContainer.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(1024,640)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.stretch = true
	var ink := ShaderMaterial.new()
	ink.shader = INK
	panel.material = ink
	_attach(view_root,view_root,panel,"LiveTowerView")
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1024,640)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_attach(view_root,panel,viewport,"ModelViewport")
	var tower := (load(MODEL) as PackedScene).instantiate()
	tower.scale = Vector3.ONE
	_attach(view_root,viewport,tower,"YellowCraneTower")
	var daylight := WorldEnvironment.new()
	var ambience := Environment.new()
	ambience.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambience.ambient_light_color = Color("#d7e5e6")
	ambience.ambient_light_energy = 0.67
	daylight.environment = ambience
	_attach(view_root,viewport,daylight,"Ambience")
	var sunlight := DirectionalLight3D.new()
	sunlight.rotation_degrees = Vector3(-49,-31,0)
	sunlight.light_color = Color("#fff0cf")
	sunlight.light_energy = 0.68
	_attach(view_root,viewport,sunlight,"Sun")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	# 1 model unit = 1 m. At the west door, a 49 px visitor reads as ~1.85 m.
	# Retain the fixed orthographic yaw, roll and pitch. The close approach
	# shows the ground storey; the far taxi view shows the whole silhouette.
	const PX_PER_METRE := 26.5
	camera.size = 640.0/PX_PER_METRE
	var orientation := Transform3D(Basis(),Vector3(0,41,140)).looking_at(Vector3(0,25,0)).basis
	# These are node-local points: this freshly authored scene is not yet in a tree.
	var threshold := tower.get_node("Storey01/Elevation0/WestFrontEntrance/ThresholdCentre") as Marker3D
	var sill := threshold.position+(threshold.get_parent() as Node3D).position
	var focus := sill+orientation.y*((520.0-320.0)/PX_PER_METRE)
	camera.transform = Transform3D(orientation,focus+orientation.z*140.0)
	view_root.set_meta("projection_px_per_metre",PX_PER_METRE)
	camera.near = 0.25
	camera.far = 350
	camera.current = true
	_attach(view_root,viewport,camera,"ElevationCamera")
	_park_gate(view_root,viewport,camera)
	_stone_stupa(view_root,viewport,camera)
	_crane_pair(view_root,viewport,camera)
	# The old miniature landmarks were placed beside the doorway in projection.
	# The actual park landmarks now stand independently on the walking route.
	for landmark in ["ShengxiangStupa","RidgeEntranceGate","BronzeCraneCourt"]:
		(viewport.get_node(landmark) as Node3D).visible = false
	return view_root

func _park_gate(root_node: Node, viewport: SubViewport, camera: Camera3D) -> void:
	var gate := Node3D.new()
	_attach(root_node,viewport,gate,"RidgeEntranceGate")
	var look := camera.transform.basis
	var plane := look.x*30.3 + look.y*22.0
	var direction := -look.z
	var along := -plane.y/direction.y
	gate.position = plane+direction*along
	gate.rotation_degrees.y = 3.0
	# This is a secondary park landmark, not the interactive tower entrance.
	for x: float in [-7.3,7.3]:
		_box(root_node,gate,"StoneGateShoe"+str(x),Vector3(x,0.46,0),Vector3(2.7,0.92,3.2),"Granite")
		_rod(root_node,gate,"RedGateColumn"+str(x),Vector3(x,0.45,0),Vector3(x,5.55,0),0.63,0.52,"TimberRed")
		_box(root_node,gate,"BracketCorbel"+str(x),Vector3(x,5.10,0),Vector3(2.35,0.75,3.60),"BracketGreen")
	_box(root_node,gate,"TallLintel",Vector3(0,5.45,0),Vector3(18.0,0.74,4.1),"TimberRed")
	_box(root_node,gate,"GoldLintelRail",Vector3(0,5.12,2.22),Vector3(13.2,0.23,0.38),"GoldFrame")
	_box(root_node,gate,"GlazedNamePanel",Vector3(0,5.61,2.17),Vector3(5.6,0.99,0.20),"SignBlue")
	var pitch := _surfaces(["BracketGreen","SideRed","RoofShade"])
	for side: float in [-1.0,1.0]:
		var front := Vector3(-10.4,6.16,3.50*side)
		var back := Vector3(10.4,6.16,3.50*side)
		var top := Vector3(-8.45,8.40,0)
		var opposite := Vector3(8.45,8.40,0)
		_panel(pitch[0],front,back,opposite,top)
		_panel(pitch[1],front,back,back-Vector3.UP*0.29,front-Vector3.UP*0.29)
		_vertex(pitch[2],top,front,Vector3(-10.4,6.16,0))
	_mesh(root_node,gate,"ShelteringHipRoof",Vector3.ZERO,_commit_surfaces(pitch,"Quiet gray-green tiles at the side gate"))
	for n in range(21):
		var f := n/20.0
		for side in [-1.0,1.0]:
			var a := Vector3(lerpf(-10.3,10.3,f),6.17,3.46*side)
			var b := Vector3(lerpf(-8.38,8.38,f),8.41,0)
			_rod(root_node,gate,"RakedTile%d_%s"%[n,side],a,b,0.091,0.065,"BracketGreen")

func _stone_stupa(root_node: Node, viewport: SubViewport, camera: Camera3D) -> void:
	var stupa := Node3D.new()
	_attach(root_node,viewport,stupa,"ShengxiangStupa")
	var look := camera.transform.basis
	var plane := look.x*(-31.0)+look.y*19.5
	var ray := -look.z
	stupa.position = plane+ray*(-plane.y/ray.y)
	stupa.set_meta("art_reference","https://ylj.wuhan.gov.cn/zwgk/zwxxgkzl_12298/jggk_12304/xsdwszjzz_12308/202001/t20200110_726398.shtml")
	_octagonal_prism(root_node,stupa,"StonePlinth",Vector3(0,.38,0),.76,2.72,"PagodaShade")
	_octagonal_prism(root_node,stupa,"CarvedLotusBase",Vector3(0,.91,0),.52,2.25,"WhiteStone")
	_octagonal_prism(root_node,stupa,"SquareStarterCourse",Vector3(0,1.27,0),.28,1.89,"StoneRelief")
	var rows: Array[Vector2] = [Vector2(1.48,1.36),Vector2(1.92,2.0),Vector2(2.14,2.6),Vector2(2.00,3.45),
		Vector2(1.53,4.13),Vector2(1.02,4.54),Vector2(.59,4.75)]
	var shell := _surfaces(["WhiteStone"])[0]
	for j in range(rows.size()-1):
		for k in 24:
			var a := TAU*float(k)/24.0
			var b := TAU*float(k+1)/24.0
			var row: Vector2 = rows[j]
			var next: Vector2 = rows[j+1]
			_panel(shell,Vector3(cos(a)*row.x,row.y,sin(a)*row.x),Vector3(cos(b)*row.x,row.y,sin(b)*row.x),
				Vector3(cos(b)*next.x,next.y,sin(b)*next.x),Vector3(cos(a)*next.x,next.y,sin(a)*next.x))
	_mesh(root_node,stupa,"BellShapedStoneBody",Vector3.ZERO,_commit_surfaces([shell],"Rounded stone body"))
	_rod(root_node,stupa,"RingedFinialCore",Vector3(0,4.65,0),Vector3(0,7.19,0),.51,.21,"PagodaShade")
	for i in 8:
		var y := 4.79+i*.24
		var r := 0.83-i*.061
		_rod(root_node,stupa,"CarvedFinialRing"+str(i),Vector3(0,y,0),Vector3(0,y+.14,0),r,r*.89,"WhiteStone")
	_rod(root_node,stupa,"FinialCanopy",Vector3(0,6.86,0),Vector3(0,7.22,0),.64,.16,"StoneRelief")

func _crane_pair(root_node: Node, viewport: SubViewport, camera: Camera3D) -> void:
	var sculpture := Node3D.new()
	_attach(root_node,viewport,sculpture,"BronzeCraneCourt")
	var look := camera.transform.basis
	var plane := look.x*(-22.7)+look.y*1.25
	var ray := -look.z
	sculpture.position = plane+ray*(-plane.y/ray.y)
	_octagonal_prism(root_node,sculpture,"DarkRockPlinth",Vector3(0,0.34,0),0.68,3.06,"Foundation")
	_octagonal_prism(root_node,sculpture,"BronzeMount",Vector3(0,.76,0),.29,2.71,"BronzeShade")
	for side: float in [-1.0,1.0]:
		var bird := Node3D.new()
		bird.position = Vector3(side*1.42,.9,.35*side)
		bird.rotation_degrees.y = side*17.0
		_attach(root_node,sculpture,bird,"BronzeCrane"+str(side))
		for foot: float in [-.27,.22]:
			var heel := Vector3(foot,0,.05)
			var knee := Vector3(foot*.73,.65,-.15)
			var body_point := Vector3(foot*.52,1.41,.05)
			_rod(root_node,bird,"CraneLowerLeg",heel,knee,.05,.045,"BronzeGold")
			_rod(root_node,bird,"CraneThigh",knee,body_point,.055,.06,"BronzePatina")
		var body := SphereMesh.new()
		body.radius = .59
		body.height = .75
		body.radial_segments = 10
		body.rings = 5
		_mesh(root_node,bird,"CastCraneBody",Vector3(0,1.55,0),body,"BronzePatina")
		var n0 := Vector3(0,1.55,.34)
		var n1 := Vector3(-side*.10,2.12,.57)
		var n2 := Vector3(-side*.19,2.75,.34)
		var n3 := Vector3(-side*.29,2.84,.56)
		_rod(root_node,bird,"CurvedLowerNeck",n0,n1,.145,.11,"BronzePatina")
		_rod(root_node,bird,"CurvedUpperNeck",n1,n2,.11,.081,"BronzeGold")
		_rod(root_node,bird,"CrestAndBeak",n2,n3+Vector3(0,0,.36),.10,.023,"BronzeGold")
		for wing: float in [-1.0,1.0]:
			var s := _surfaces(["BronzePatina","BronzeShade"])
			var a := Vector3(wing*.22,1.67,.20)
			var b := Vector3(wing*.52,1.78,-.23)
			var c := Vector3(wing*(1.22 if side<0 else .65),2.13 if side<0 else 1.52,-.74)
			var d := Vector3(wing*.26,1.37,-.45)
			_panel(s[0],a,b,c,d)
			_panel(s[1],a-Vector3.UP*.05,d-Vector3.UP*.06,c-Vector3.UP*.03,b-Vector3.UP*.05)
			_mesh(root_node,bird,"FeatheredCastWing"+str(wing),Vector3.ZERO,_commit_surfaces(s,"Slim native bronze wing"))
