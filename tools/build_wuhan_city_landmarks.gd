@tool
extends SceneTree
## Explicit build of original editable 3D city prop groups and their shared views.
const PARTS := "res://scenes/chapter_07_wuhan/parts/"
const MODELS := "res://assets/models/wuhan/"
const SPEC := "res://tools/recipes/wuhan_city_landmarks.json"
const PX := 20.0
const PITCH := PI*31/180.0
var model: Node3D
var swatches := {}

func _initialize() -> void:
	var replace := "--replace" in OS.get_cmdline_user_args()
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	for kind in spec.models:
		var path := MODELS+str(kind)+".tscn"
		if not replace and FileAccess.file_exists(path): continue
		model = Node3D.new()
		model.name = String(kind).to_pascal_case()
		match kind:
			"optics_ribbon_heart": _heart()
			"spanish_pavilion_arcade": _arcade()
			"italian_street_duomo": _duomo()
			"spanish_court_fountain": _fountain()
			"optics_bridge_span": _bridge()
			"dream_finless_porpoise": _porpoise()
			"dream_atrium_egg": _atrium()
			"dream_glass_guard": _guard()
		var error := _save(model,path)
		model.free()
		if error!=OK: quit(error);return
	for part in spec.scenes:
		var path := PARTS+String(part.part)+".tscn"
		if not replace and FileAccess.file_exists(path): continue
		var error := _view(part,path)
		if error!=OK: quit(error);return
	quit()

func _save(node: Node,path: String) -> int:
	var p := PackedScene.new()
	var error := p.pack(node)
	return ResourceSaver.save(p,path) if error==OK else error

func _attach(parent: Node, child: Node, root_node: Node) -> void:
	parent.add_child(child,true)
	child.owner = root_node

func _mat(hex: String) -> StandardMaterial3D:
	if swatches.has(hex): return swatches[hex]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.83
	m.metallic_specular = 0.22
	swatches[hex] = m
	return m

func _item(label: String,mesh: Mesh,color: String,at: Vector3=Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = label
	i.mesh = mesh
	i.material_override = _mat(color)
	i.position = at
	_attach(model,i,model)
	return i

func _box(label: String, at: Vector3, extent: Vector3, color: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = extent
	return _item(label,mesh,color,at)

func _tube(label: String,a: Vector3,b: Vector3,r0: float,r1: float,color: String,n := 12) -> void:
	var mesh := CylinderMesh.new()
	mesh.height = a.distance_to(b)
	mesh.top_radius = r1
	mesh.bottom_radius = r0
	mesh.radial_segments = n
	mesh.rings = 1
	var part := _item(label,mesh,color,(a+b)*0.5)
	part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _tris(label: String, faces: Array, pigment: String) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in faces:
		for i in ([0,1,2,0,2,3] if q.size()==4 else [0,1,2]):
			s.add_vertex(q[i])
	s.generate_normals()
	_item(label,s.commit(),pigment)

func _heart_point(k: float) -> Vector2:
	return Vector2(16.0*pow(sin(k),3.0),13.0*cos(k)-5.0*cos(2*k)-2.0*cos(3*k)-cos(4*k))*0.078

func _heart() -> void:
	_tube("CastConcreteBase",Vector3.ZERO,Vector3.UP*0.14,1.12,1.08,"#979a8c",24)
	_tube("DarkPedestalRing",Vector3.UP*0.14,Vector3.UP*0.23,0.91,0.88,"#4c5660",24)
	_box("SteelSculptureStand",Vector3(0,0.40,0),Vector3(0.44,0.37,0.39),"#874047")
	var faces := []
	var edges := []
	for j in range(38):
		var a := _heart_point(TAU*j/38.0)+Vector2(0,2.06)
		var b := _heart_point(TAU*(j+1)/38.0)+Vector2(0,2.06)
		var inner_a := (a-Vector2(0,2.06))*0.88+Vector2(0,2.06)
		var inner_b := (b-Vector2(0,2.06))*0.88+Vector2(0,2.06)
		for z in [-0.27,0.27]:
			faces.append([Vector3(0,2.0,z),Vector3(inner_a.x,inner_a.y,z),Vector3(inner_b.x,inner_b.y,z)])
			edges.append([Vector3(inner_a.x,inner_a.y,z),Vector3(inner_b.x,inner_b.y,z),Vector3(b.x,b.y,z*0.65),Vector3(a.x,a.y,z*0.65)])
		edges.append([Vector3(a.x,a.y,-0.176),Vector3(b.x,b.y,-0.176),Vector3(b.x,b.y,0.176),Vector3(a.x,a.y,0.176)])
	_tris("PuffedRedRibbonHeart",faces,"#a92c47")
	_tris("FoldedEnamelEdge",edges,"#d65c63")
	for a in range(5):
		var x := -0.69+a*0.14
		var y := 2.49+sin(a/4.0*PI*0.78)*0.29
		_tube("CurvedHighlightStreak",Vector3(x,y,0.276),Vector3(x+0.12,y+0.07,0.276),0.024,0.018,"#e98679",6)

func _arch(label: String, center: Vector3, r: float, thick: float, color: String, pointed := false) -> void:
	var quads := []
	for j in range(18):
		var a := PI*float(j)/18.0
		var b := PI*float(j+1)/18.0
		var h := 1.48 if pointed else 1.0
		quads.append([center+Vector3(cos(a)*r,sin(a)*r*h,0),center+Vector3(cos(b)*r,sin(b)*r*h,0),
			center+Vector3(cos(b)*(r+thick),sin(b)*(r+thick)*h,0.024),center+Vector3(cos(a)*(r+thick),sin(a)*(r+thick)*h,0.024)])
	_tris(label,quads,color)

func _arcade() -> void:
	_box("RusticatedPlazaBase",Vector3(0,.09,0),Vector3(6.8,.18,2.45),"#93846d")
	_box("TerracottaArcadeBack",Vector3(0,1.83,-0.36),Vector3(6.6,3.42,1.45),"#ad7c62")
	for i in range(3):
		var x: float = (i-1)*2.12
		_box("RecessedShopBay",Vector3(x,1.04,.42),Vector3(1.56,1.85,.15),"#534c4a")
		_arch("CarvedSandstoneArch",Vector3(x,1.47,.55),.81,.13,"#d4b297")
		for x_offset: float in [-.92,.92]:
			_box("StoneArchUpright",Vector3(x+x_offset,.78,.62),Vector3(.22,1.55,.22),"#c5a58b")
			_box("UprightCapital",Vector3(x+x_offset,1.54,.66),Vector3(.33,.16,.26),"#e0c3aa")
		_box("ArchedUpperWindow",Vector3(x,2.73,.41),Vector3(.86,.93,.15),"#4b6e72")
		_arch("UpperBead",Vector3(x,3.04,.51),.42,.065,"#d8bb9a")
		_box("BalconySill",Vector3(x,2.24,.75),Vector3(1.23,.19,.69),"#c8a78d")
		_box("WroughtIronCap",Vector3(x,2.66,1.06),Vector3(1.08,.055,.071),"#59444a")
		for j in range(7):
			_box("BalconyRailing",Vector3(x+(j-3)*.16,2.44,1.05),Vector3(.043,.37,.05),"#69494b")
	for i in range(22):
		var x := (i-10.5)*.303
		_tube("ClayRoofTile",Vector3(x,3.75,-.72),Vector3(x,3.48,.69),.062,.080,"#914c40")
	_box("EaveMoulding",Vector3(0,3.43,.58),Vector3(6.75,.17,.28),"#c8a182")

func _duomo() -> void:
	for step in range(3):
		var depth: float = 2.60-float(step)*.21
		_box("LayeredLimestoneStep",Vector3(0,.055+step*.077,0.15-step*.10),Vector3(6.42-step*.12,.115,depth),"#b6b3a1" if step%2 else "#a79f8e")
	_box("BasilicaNave",Vector3(0,2.35,-.14),Vector3(5.75,4.56,1.89),"#ddd4be")
	_box("RibbedCentralBay",Vector3(0,2.96,.54),Vector3(2.13,5.72,.67),"#d8cdb7")
	_box("EntryShadow",Vector3(0,1.02,.93),Vector3(1.41,1.82,.084),"#544c50")
	_arch("ThreeRingsPointedEntry",Vector3(0,1.43,.987),.72,.12,"#efe1c8",true)
	_arch("InnerJamb",Vector3(0,1.40,1.007),.61,.063,"#a89d8a",true)
	for side: float in [-1.0,1.0]:
		_box("Pier",Vector3(side*1.15,1.68,.82),Vector3(.27,3.15,.62),"#eaddc8")
		_box("LateralRoseRecess",Vector3(side*1.94,2.73,.825),Vector3(.71,1.05,.10),"#68878d")
		_arch("LateralLancet",Vector3(side*1.94,3.04,.893),.38,.066,"#ede2cd",true)
		_box("StoneButtress",Vector3(side*2.76,1.72,.88),Vector3(.32,3.13,.73),"#bbb8a6")
		_box("RecessedButtressRun",Vector3(side*2.64,1.78,1.12),Vector3(.10,2.86,.13),"#a59b8c")
		_box("StatueNiche",Vector3(side*.86,3.77,.944),Vector3(.23,.74,.070),"#988d7a")
		_arch("CarvedNicheDome",Vector3(side*.86,3.96,.996),.14,.039,"#e5d4b4",true)
		for y in [1.60,3.50,4.21]:
			_box("CarvedHorizontalStoneCourse",Vector3(side*1.92,y,.858),Vector3(1.46,.09,.23),"#c3ae95")
		for j in range(3):
			var x: float = side*(.90+j*.86)
			var h: float = 4.32-.40*j
			_box("CarvedPinnacleBase",Vector3(x,h,.62),Vector3(.41,.65,.49),"#e5dbc6")
			_tube("GothicPinnacle",Vector3(x,h+.23,.62),Vector3(x,h+1.48,.62),.23,.023,"#d3c7ae",4)
			_tube("CrowningFlower",Vector3(x,h+1.48,.62),Vector3(x,h+1.66,.62),.08,.017,"#ab9e8a",5)
	_tube("BlueRoseWindow",Vector3(0,3.84,.83),Vector3(0,3.84,.921),.63,.59,"#486f80",24)
	_tube("RoseWindowInset",Vector3(0,3.84,.93),Vector3(0,3.84,.956),.37,.36,"#978566",24)
	for j in range(10):
		var t := TAU*j/10.0
		_tube("RoseTracery",Vector3(0,3.84,.968),Vector3(cos(t)*.53,3.84+sin(t)*.53,.968),.030,.026,"#e1cda7",6)
	_tris("PointedCentralGable",[[Vector3(-1.27,4.63,.64),Vector3(0,6.46,.57),Vector3(1.27,4.63,.64)]],"#e1d5bd")
	_tube("CentralSpire",Vector3(0,6.10,.18),Vector3(0,7.36,.18),.29,.02,"#ccc4b1",6)

func _fountain() -> void:
	_tube("RoundStoneBasin",Vector3.ZERO,Vector3.UP*.24,1.33,1.35,"#baad9a",24)
	_tube("WetStoneBand",Vector3.UP*.25,Vector3.UP*.30,1.26,1.22,"#e0c8a5",24)
	_tube("Water",Vector3.UP*.302,Vector3.UP*.315,1.13,1.11,"#5f9c9d",24)
	_tube("TallFountainStem",Vector3.UP*.26,Vector3.UP*1.26,.25,.13,"#b7a585")
	_tube("ScallopedBowl",Vector3.UP*1.16,Vector3.UP*1.46,.24,.58,"#c0b09c",17)
	for i in range(7):
		var a := TAU*i/7.0
		var side := Vector3(cos(a),0,sin(a))
		for j in range(3):
			var u0 := j/3.0
			var u1 := (j+1)/3.0
			var q0 := Vector3.UP*(1.46+sin(u0*PI)*.18-u0*.85)+side*(.28+u0*.63)
			var q1 := Vector3.UP*(1.46+sin(u1*PI)*.18-u1*.85)+side*(.28+u1*.63)
			_tube("FallingFountainThread",q0,q1,.012,.012,"#c4dbd1",5)

func _bridge() -> void:
	# This parapet/support block lives on an existing nonwalkable edge beside the deck.
	_box("StoneBeam",Vector3(0,.35,0),Vector3(14.00,.66,2.32),"#aa9983")
	_box("DeepTrussWeb",Vector3(0,-.23,.85),Vector3(13.83,1.04,.19),"#707977")
	for i in range(13):
		var x: float = (i-6)*1.08
		_box("StoneNewel",Vector3(x,.94,.91),Vector3(.22,.88,.32),"#d1bda3")
		if i<12:
			_tube("MetalDiagonals",Vector3(x,-.60,1.0),Vector3(x+1.08,.24,1.0),.044,.044,"#adb5a2",6)
	_box("ContinuousParapet",Vector3(0,1.38,.96),Vector3(14.08,.20,.43),"#c7b49e")

func _porpoise() -> void:
	_tube("RippleStonePlinth",Vector3(0,.0,0),Vector3(0,.19,0),1.87,1.85,"#a0a5a6",31)
	_tube("SilverSplashFoot",Vector3(0,.19,0),Vector3(0,.35,0),1.26,1.19,"#5f8d9b",28)
	# Rounded head, short flippers, forked horizontal fluke and no dorsal fin.
	var centers := [Vector3(-1.15,.62,0),Vector3(-.78,.89,0),Vector3(-.42,1.29,0),Vector3(-.1,1.88,0),Vector3(.24,2.52,0),Vector3(.56,3.08,0),Vector3(.94,3.45,0),Vector3(1.36,3.65,0),Vector3(1.55,3.73,0)]
	var radii := [.105,.17,.28,.45,.57,.61,.49,.31,.098]
	var back := []; var belly := []
	for i in range(centers.size()-1):
		var a: Vector3=centers[i]
		var b: Vector3=centers[i+1]
		var axis := (b-a).normalized()
		var left := Vector3(-axis.y,axis.x,0)
		for j in range(24):
			var q := TAU*float(j)/24.0
			var r := TAU*float(j+1)/24.0
			var u := left*cos(q)+Vector3.BACK*sin(q)*.89
			var v := left*cos(r)+Vector3.BACK*sin(r)*.89
			var face := [a+u*radii[i],a+v*radii[i],b+v*radii[i+1],b+u*radii[i+1]]
			(back if j in range(0,8) or j>=17 else belly).append(face)
	_tris("SweptSilverPorpoiseBack",back,"#75a6b2")
	_tris("SmoothBrightUnderside",belly,"#b1c9c8")
	for side: float in [-1.0,1.0]:
		_tris("PectoralFin",[[Vector3(.44,2.61,side*.45),Vector3(.09,2.28,side*.47),Vector3(-.43,2.43,side*.91),Vector3(-.34,2.67,side*.84)]],"#65919b")
		_tris("TwinFluke",[[Vector3(-1.06,.70,0),Vector3(-1.56,.62,side*.55),Vector3(-1.65,.70,side*.92),Vector3(-1.19,.82,side*.54)]],"#6f99a5")
		_tube("SubtleEye",Vector3(1.28,3.60,side*.257),Vector3(1.28,3.60,side*.288),.039,.036,"#2e424a",7)
	for n in range(10):
		var ang := TAU*n/10.0
		var u := Vector3(cos(ang),0,sin(ang))
		_tris("SculptedSplashDroplet",[[u*.67+Vector3.UP*.33,u*1.30+Vector3.UP*(.51+.13*(n%2)),u*1.64+Vector3.UP*(.65+.21*(n%3)),u*1.32+Vector3.UP*.29]],"#a3bfc2")

func _atrium() -> void:
	# The public venue has an egg-shaped atrium and a transparent vertical display.
	# Rear gallery arc only so the open circulation remains visible.
	for level in range(3):
		var yy := 2.0+level*1.45
		for i in range(17):
			var a := PI*(.10+.80*i/17.0)
			var b := PI*(.10+.80*(i+1)/17.0)
			var x:=Vector3(cos(a)*7.2,yy,-sin(a)*2.15)
			var z:=Vector3(cos(b)*7.2,yy,-sin(b)*2.15)
			_tube("ChampagneGalleryBands",x,z,.105,.105,"#ab9978",6)
			_tube("PaleMarbleSoffit",x-Vector3.UP*.19,z-Vector3.UP*.19,.21,.21,"#e2d5bb",6)
			if i%2==0:
				_tube("NarrowGalleryStanchion",x,x+Vector3.UP*.54,.037,.030,"#9b9179",6)
				_tube("UpperRail",x+Vector3.UP*.54,z+Vector3.UP*.54,.034,.034,"#b6b79f",6)
	for i in range(11):
		var x: float = (i-5)*.34
		var length: float = 4.9-absf(x)*.70
		_box("WaterfallLEDStrip",Vector3(x,length*.5+.41,-1.96),Vector3(.22,length,.060),["#7da7a8","#93bbb3","#aec7ba"][i%3])
	for x: float in [-6.35,6.35]:
		_tube("BronzeCladAtriumColumn",Vector3(x,0,-.64),Vector3(x,5.77,-.64),.39,.24,"#b5a180")
		_box("ColumnMarbleShoe",Vector3(x,.10,-.64),Vector3(.98,.2,1.05),"#d4c7ad")

func _guard() -> void:
	for z in [-3.1,3.1]:
		var side: float = z
		_box("IvoryGalleryThreshold",Vector3(0,.12,side),Vector3(6.96,.24,.28),"#c8bdab")
		_box("BrushedHandrail",Vector3(0,.88,side),Vector3(6.95,.092,.17),"#a5957e")
		for i in range(11):
			_box("GlazedDeckMullion",Vector3((i-5)*.65,.43,side),Vector3(.08,.68,.091),"#ae9e89")
		for i in range(10):
			var x: float = (i-4.5)*.65
			_box("SlimMetalGuardRung",Vector3(x,.48,side),Vector3(.055,.67,.080),"#869a95")
	for x in [-3.4,3.4]:
		_box("SideGalleryGuard",Vector3(x,.87,0),Vector3(.145,.10,6.35),"#a5957e")

func _view(spec: Dictionary,path: String) -> int:
	var view := Node2D.new()
	view.name = String(spec.part).to_pascal_case()
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var origin := Vector2(spec.origin[0],spec.origin[1])
	var size := Vector2i(spec.size[0],spec.size[1])
	var frame := SubViewportContainer.new()
	frame.name = "StreetRender"
	frame.size = Vector2(size)
	frame.stretch = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attach(view,frame,view)
	var viewport := SubViewport.new()
	viewport.name = "SharedWuhanWorld"
	viewport.size = size
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_attach(frame,viewport,view)
	var env := WorldEnvironment.new()
	env.name = "SoftLocalLight"
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#e3e4db")
	env.environment.ambient_light_energy = .73
	_attach(viewport,env,view)
	var sun := DirectionalLight3D.new()
	sun.name = "DirectionalHighlights"
	sun.light_color = Color("#fff1ce")
	sun.light_energy = .73
	sun.rotation_degrees = Vector3(-58,-28,0)
	_attach(viewport,sun,view)
	var camera := Camera3D.new()
	camera.name = "SharedLocalCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.near = .10
	camera.far = 380.0
	camera.size = size.y/PX
	camera.transform = Transform3D(Basis.IDENTITY,Vector3(0,sin(PITCH)*170,cos(PITCH)*170)).looking_at(Vector3.ZERO)
	_attach(viewport,camera,view)
	var models := Node3D.new()
	models.name = "EditableLandmarks"
	_attach(viewport,models,view)
	for item in spec.items:
		var part := (load(MODELS+String(item.key)+".tscn") as PackedScene).instantiate() as Node3D
		part.name = item.name
		var delta := Vector2(item.at[0],item.at[1])-origin-Vector2(size)*.5
		part.position = Vector3(delta.x/PX,0,delta.y/(PX*sin(PITCH)))
		part.scale = Vector3(item.scale[0],item.scale[1],item.scale[2])
		part.rotation_degrees.y = float(item.get("yaw",0))
		part.set_meta("original_foot",Vector2(item.at[0],item.at[1]))
		part.set_meta("footprint_name",String(item.get("footprint","")))
		_attach(models,part,view)
	var status := _save(view,path)
	view.free()
	return status
