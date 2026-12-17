@tool
extends SceneTree
## Explicit authoring tool for these original native Godot models.
## No runtime modelling; model parts and materials are editable in the Local tree.
const DIR := "res://assets/models/shanghai/bund/"
var model: Node3D
var mats: Dictionary = {}
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	if FileAccess.file_exists(DIR+"taxi.tscn") and not "--replace" in OS.get_cmdline_user_args():
		print("Keeping the authored Bund models. Pass -- --replace to explicitly rebuild them.")
		quit()
		return
	var error := OK
	for kind in ["saloon","taxi","city_bus","plane_tree","globe_lamp"]:
		model = Node3D.new()
		model.name = kind.to_pascal_case()
		rng.seed = 764113
		match kind:
			"saloon", "taxi": _car(kind=="taxi")
			"city_bus": _bus()
			"plane_tree": _tree()
			"globe_lamp": _lamp()
		var packed := PackedScene.new()
		error = packed.pack(model)
		if error==OK: error = ResourceSaver.save(packed,DIR+kind+".tscn")
		model.free()
		if error!=OK: break
	print("Bund live model bake: ",error)
	quit(error)

func _mat(hex: String) -> StandardMaterial3D:
	if mats.has(hex): return mats[hex]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.94
	mats[hex] = m
	return m

func _part(parent: Node3D, label: String, mesh: Mesh, color: String, at: Vector3) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.name = label
	i.mesh = mesh
	i.material_override = _mat(color)
	i.position = at
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(i,true)
	i.owner = model
	return i

func _box(parent: Node3D, label: String, at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent,label,mesh,color,at)

func _tube(parent: Node3D, label: String, a: Vector3,b: Vector3, bottom: float, top: float, color: String, sides := 9) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.height = a.distance_to(b)
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.radial_segments = sides
	mesh.rings = 1
	var i := _part(parent,label,mesh,color,(a+b)/2.0)
	i.quaternion = Quaternion(Vector3.UP,(b-a).normalized())
	return i

func _facets(parent: Node3D, label: String, rows: Array, color: String) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in rows:
		for index in ([0,1,2,0,2,3] if q.size()==4 else [0,1,2]):
			mesh.add_vertex(q[index])
	mesh.generate_normals()
	_part(parent,label,mesh.commit(),color,Vector3.ZERO)

func _chamfer(parent: Node3D,label: String, rings: Array, color: String) -> void:
	var all: Array = []
	var faces := []
	for row in rings:
		var x: float = row[0]
		var w: float = row[1]
		var y: float = row[2]
		var d: float = row[3]
		all.append([Vector3(-x+d,y,-w),Vector3(x-d,y,-w),Vector3(x,y,-w+d),Vector3(x,y,w-d),
			Vector3(x-d,y,w),Vector3(-x+d,y,w),Vector3(-x,y,w-d),Vector3(-x,y,-w+d)])
	for h in range(all.size()-1):
		for p in range(8):
			var next := (p+1)%8
			faces.append([all[h][p],all[h+1][p],all[h+1][next],all[h][next]])
	for j in range(1,7):
		faces.append([all.back()[0],all.back()[j],all.back()[j+1]])
		faces.append([all.front()[0],all.front()[j+1],all.front()[j]])
	_facets(parent,label,faces,color)

func _wheel(x: float,z: float, r: float) -> void:
	var face := signf(z)
	_tube(model,"Tyre",Vector3(x,r,z-0.14),Vector3(x,r,z+0.14),r,r,"#20242a",20)
	_tube(model,"Hub",Vector3(x,r,z+face*0.140),Vector3(x,r,z+face*0.154),r*0.73,r*0.67,"#a6b4b8",18)
	_tube(model,"CentreCap",Vector3(x,r,z+face*0.156),Vector3(x,r,z+face*0.175),r*0.27,r*0.25,"#435052",9)
	for j in range(5):
		var theta := TAU*float(j)/5.0
		_box(model,"Spoke",Vector3(x+cos(theta)*r*0.42,r+sin(theta)*r*0.42,z+face*0.16),Vector3(r*0.27,r*0.1,0.012),"#d2d1bb").rotation.z=theta

func _car(taxi: bool) -> void:
	var enamel := "#cd3026" if taxi else "#d2d9d8"
	var rocker := "#9a271c" if taxi else "#9caeb1"
	var roof := "#de4438" if taxi else "#e1e5df"
	_chamfer(model,"LowerBumpers",[[2.31,0.91,0.28,0.21],[2.49,0.99,0.49,0.22],[2.51,1.00,0.64,0.23]],rocker)
	_chamfer(model,"PressedBody",[[2.51,1.0,0.61,0.23],[2.51,1.03,0.80,0.28],[2.39,0.94,1.01,0.26],[2.23,0.88,1.09,0.23]],enamel)
	# Three-dimensional cabin tapers from a generous shoulder line to a narrower standing-seam roof.
	for side in [-1.0,1.0]:
		var b: float = side*0.86
		var a: float = side*0.66
		var pairs := [[-1.38,-0.37,-1.06,-0.30],[-0.28,1.36,-0.22,0.72]]
		for k in range(pairs.size()):
			var pair: Array = pairs[k]
			var bl := Vector3(pair[0],1.105,b)
			var br := Vector3(pair[1],1.105,b)
			var tl := Vector3(pair[2],1.66,a)
			var tr := Vector3(pair[3],1.66,a)
			_facets(model,"InsetRubberWindowFrame",[[bl,br,tr,tl]],"#293844")
			var low_left := bl.lerp(br,0.055).lerp(tl,0.09)
			var low_right := br.lerp(bl,0.042).lerp(tr,0.09)
			var high_left := tl.lerp(tr,0.061).lerp(bl,0.085)
			var high_right := tr.lerp(tl,0.048).lerp(br,0.085)
			var on_face := Vector3(0,0,side*0.010)
			_facets(model,"LowerSideGlass",[[low_left+on_face,low_right+on_face,low_right.lerp(high_right,0.71)+on_face,low_left.lerp(high_left,0.64)+on_face]],"#2a5069" if k==0 else "#365b70")
			_facets(model,"ReflectedSkyBand",[[low_left.lerp(high_left,0.64)+on_face,low_right.lerp(high_right,0.71)+on_face,high_right+on_face,high_left+on_face]],"#6091ac")
		_tube(model,"CentrePillar",Vector3(-0.31,1.06,b),Vector3(-0.26,1.66,a),0.027,0.029,"#282c34",6)
		_tube(model,"BrightworkSill",Vector3(-1.66,1.067,b),Vector3(1.51,1.067,b),0.022,0.022,"#c2c9b8",6)
		_tube(model,"SillPanel",Vector3(-1.96,0.55,side*0.96),Vector3(1.99,0.55,side*0.96),0.016,0.016,"#e1b198" if taxi else "#767e84",6)
		_tube(model,"PaintedFrontPillar",Vector3(1.45,1.08,b),Vector3(0.77,1.67,a),0.047,0.041,enamel,6)
		_tube(model,"PaintedRearPillar",Vector3(-1.42,1.07,b),Vector3(-1.08,1.67,a),0.045,0.040,enamel,6)
		for dx in [-1.23,0.07]:
			_box(model,"DoorHandle",Vector3(dx,0.98,side*0.97),Vector3(0.23,0.033,0.035),"#adb9bf")
		_box(model,"SideMirror",Vector3(1.14,1.15,side*1.02),Vector3(0.23,0.12,0.22),enamel)
		_box(model,"MirrorInset",Vector3(1.16,1.16,side*1.13),Vector3(0.17,0.07,0.021),"#536c82")
		_box(model,"Headlamp",Vector3(2.39,0.82,side*0.70),Vector3(0.16,0.102,0.37),"#eae6c7")
		_box(model,"TailLamp",Vector3(-2.40,0.82,side*0.69),Vector3(0.13,0.084,0.39),"#84272c")
		for x in [-1.59,1.54]:
			_wheel(x,side*0.965,0.38)
			for d in range(7):
				var a0 := PI*float(d)/7.0
				var a1 := PI*float(d+1)/7.0
				var a_mid := Vector3(x+0.42*cos(a0),0.38+0.42*sin(a0),side*1.089)
				var b_mid := Vector3(x+0.42*cos(a1),0.38+0.42*sin(a1),side*1.089)
				_tube(model,"WheelArchLip",a_mid,b_mid,0.021,0.021,"#6f2d22" if taxi else "#a1afb6",5)
	_facets(model,"SlopedWindshield",[[Vector3(1.48,1.10,-0.855),Vector3(1.48,1.10,0.855),Vector3(0.73,1.67,0.65),Vector3(0.73,1.67,-0.65)]],"#577c90")
	_facets(model,"WindshieldBounce",[[Vector3(1.12,1.38,-0.74),Vector3(1.12,1.38,0.74),Vector3(0.75,1.67,0.63),Vector3(0.75,1.67,-0.63)]],"#7b98a8")
	_tube(model,"Wiper",Vector3(1.47,1.13,-0.50),Vector3(1.43,1.15,0.16),0.013,0.013,"#2c383b",4)
	_facets(model,"SlopedRearGlass",[[Vector3(-1.39,1.10,0.855),Vector3(-1.39,1.10,-0.855),Vector3(-1.05,1.67,-0.65),Vector3(-1.05,1.67,0.65)]],"#435c74")
	_chamfer(model,"CurvedRoofPanel",[[0.89,0.68,1.665,0.075],[0.84,0.64,1.74,0.12],[0.75,0.57,1.768,0.11]],roof)
	_box(model,"BonnetBodyCrease",Vector3(1.77,1.085,0.49),Vector3(0.79,0.018,0.023),"#f96352" if taxi else "#eff2ed")
	_box(model,"AirIntake",Vector3(2.486,0.60,0),Vector3(0.064,0.19,0.84),"#262c30")
	_box(model,"LicencePlate",Vector3(2.526,0.56,0),Vector3(0.03,0.09,0.34),"#4c83ba")
	if taxi:
		_box(model,"TaxiSignBase",Vector3(-0.06,1.79,0),Vector3(0.77,0.07,0.35),"#93271d")
		_box(model,"TaxiSign",Vector3(-0.06,1.88,0),Vector3(0.63,0.15,0.27),"#fff2bc")
		_box(model,"FarePanel",Vector3(-0.48,0.86,1.02),Vector3(0.85,0.17,0.04),"#f5d4a5")

func _bus() -> void:
	_chamfer(model,"BusShell",[[3.96,1.03,0.39,0.21],[4.06,1.16,0.55,0.22],[4.05,1.17,2.47,0.24],[3.92,1.11,2.72,0.22]],"#20a19d")
	_chamfer(model,"CreamRoofCap",[[3.93,1.12,2.61,0.25],[3.84,1.07,2.75,0.25],[3.76,1.00,2.81,0.26]],"#c7c6b4")
	for side in [-1.0,1.0]:
		var z: float = side*1.175
		_box(model,"DeepBlueBelt",Vector3(0,1.83,z),Vector3(7.71,1.06,0.04),"#1d394b")
		_box(model,"LiveryStripe",Vector3(0,1.16,z),Vector3(7.76,0.15,0.05),"#cbd883")
		for i in 6:
			var window_x := -3.34+float(i)*1.29
			_box(model,"InsetGlazingGasket",Vector3(window_x,1.87,z+0.032*side),Vector3(1.21,0.85,0.041),"#243c49")
			_box(model,"Glazing",Vector3(window_x,1.87,z+0.055*side),Vector3(1.12,0.75,0.03),"#518698" if i%2==0 else "#3e748c")
			_box(model,"PassengersAndSeatsTint",Vector3(window_x,1.625,z+0.074*side),Vector3(1.09,0.23,0.028),"#315a70")
			_box(model,"WindowCentrePost",Vector3(window_x-0.23,1.87,z+0.081*side),Vector3(0.044,0.78,0.03),"#293e4a")
			_box(model,"SkyReflection",Vector3(window_x+0.20,2.09,z+0.077*side),Vector3(0.14,0.25,0.024),"#77a4ad").rotation.z=0.50
			_box(model,"WindowGlint",Vector3(-3.34+float(i)*1.29,2.23,z+0.048*side),Vector3(1.14,0.07,0.02),"#83a7a9")
		for x in [-2.58,2.43]: _wheel(x,side*1.045,0.55)
		for i in range(2):
			var x := 2.77+float(i)*0.45
			_box(model,"PassengerDoor",Vector3(x,1.37,z+0.062*side),Vector3(0.41,1.72,0.055),"#183844")
			_box(model,"DoorGlass",Vector3(x,1.64,z+0.101*side),Vector3(0.32,1.03,0.027),"#517f90")
			_box(model,"DoorSafetyStrip",Vector3(x,0.66,z+0.1*side),Vector3(0.35,0.075,0.03),"#e5bf54")
		_box(model,"MirrorBracket",Vector3(3.73,2.28,z*1.09),Vector3(0.38,0.052,0.20),"#2b494d")
		_box(model,"Mirror",Vector3(3.90,2.20,z*1.15),Vector3(0.12,0.22,0.17),"#aacec6")
	_box(model,"Windscreen",Vector3(4.048,1.89,0),Vector3(0.027,0.98,1.86),"#457688")
	_box(model,"DestinationPanel",Vector3(4.054,2.44,0),Vector3(0.04,0.19,1.45),"#283a42")
	for side in [-1.0,1.0]:
		_box(model,"Headlamp",Vector3(4.055,0.81,side*0.79),Vector3(0.05,0.16,0.28),"#f8edbd")
		_box(model,"TailLamp",Vector3(-4.05,0.93,side*0.80),Vector3(0.05,0.19,0.14),"#962923")
	_chamfer(model,"RecessedClimatePod",[[1.51,0.75,2.82,0.15],[1.45,0.7,3.00,0.17]],"#afbdab")
	for side in [-1.0,1.0]:
		_box(model,"RoofGutter",Vector3(0,2.748,side*0.95),Vector3(7.45,0.043,0.071),"#909b91")
	for h in [-2.58,2.26]:
		_box(model,"EmergencyHatch",Vector3(h,2.82,0),Vector3(1.04,0.062,0.93),"#a8afa9")
		_box(model,"HatchMetalSeam",Vector3(h,2.861,0),Vector3(0.86,0.018,0.72),"#c5c9b8")
	for j in range(7):
		_box(model,"RoofVentFin",Vector3(-0.96+float(j)*0.28,3.007,0),Vector3(0.07,0.028,1.12),"#648080")

func _ball(parent: Node3D,label: String, at: Vector3, extent: Vector3, pigment: String, segments := 8) -> MeshInstance3D:
	var globe := SphereMesh.new()
	globe.radius = 1.0
	globe.height = 2.0
	globe.radial_segments = segments
	globe.rings = 5
	var m := _part(parent,label,globe,pigment,at)
	m.scale = extent
	return m

func _tree() -> void:
	var greens := ["#315b39","#3c743b","#4a863a","#68974a","#42783a","#80a948","#37693e"]
	var leaf_detail: Array = [[],[],[],[]]
	var leaf_tones := ["#5c8e42","#70a14a","#87a951","#4d7e3f"]
	var forks := [Vector3(-0.60,4.85,0.24),Vector3(0.88,5.1,-0.21),Vector3(-1.35,5.27,-0.59),
		Vector3(1.43,4.85,0.04),Vector3(-0.03,6.04,-0.25),Vector3(0.22,5.11,0.88)]
	_box(model,"CastIronGrate",Vector3(0,0.035,0),Vector3(1.6,0.07,0.95),"#3e4742")
	_box(model,"GrateLip",Vector3(0,0.064,0),Vector3(1.69,0.035,1.0),"#82867a")
	for i in range(9):
		_box(model,"GrateSlot",Vector3(-0.72+float(i)*0.18,0.084,0.0),Vector3(0.046,0.016,0.86),"#303937")
	var joint := Vector3(0.06,2.40,0)
	_tube(model,"MottledPlaneTrunk",Vector3.ZERO,joint,0.28,0.21,"#a38a5f")
	for i in range(28):
		var ang := rng.randf_range(0,TAU)
		var y := rng.randf_range(0.25,2.35)
		var radius := lerpf(0.27,0.21,y/2.4)
		var p := Vector3(cos(ang),0,sin(ang))
		var twig := _box(model,"ExfoliatingBarkPlate",p*radius+Vector3(0.025*y,y,0),Vector3(0.09,rng.randf_range(0.11,0.34),0.029),"#d7c7a1" if i%3==0 else "#746248")
		twig.rotation.y = PI/2-ang
	for j in range(forks.size()):
		var tip: Vector3 = forks[j]
		var elbow := joint.lerp(tip,0.50)+Vector3(0.07,0.14,0.10)
		_tube(model,"SpreadingLimb",joint,elbow,0.16,0.10,"#bba57c")
		_tube(model,"HighBough",elbow,tip,0.101,0.039,"#8d7c57")
		for i in range(5):
			var theta := TAU*float(i)/5.0+float(j)*0.71
			var lobe := tip+Vector3(cos(theta)*rng.randf_range(0.32,0.82),rng.randf_range(-0.14,0.62),sin(theta)*rng.randf_range(0.37,0.76))
			var scale := Vector3(rng.randf_range(0.46,0.79),rng.randf_range(0.42,0.71),rng.randf_range(0.48,0.81))
			_ball(model,"BroadleafCrown",lobe,scale,greens[(i+2*j)%greens.size()],10).rotation.y = theta
			var sprig := lobe+Vector3(-0.31,0.46,0.27)
			_ball(model,"SunlitSprig",sprig,scale*0.53,greens[2+(i%4)],7)
			for leaf_cluster in range(3):
				var side_shift := Vector3(cos(theta)*0.30,0.07*float(leaf_cluster),sin(theta)*0.26)
				var accent_at := lobe+Vector3(cos(theta)*scale.x*(0.63+0.32*float(leaf_cluster)),rng.randf_range(-0.21,0.38),sin(theta)*scale.z)+side_shift
				_ball(model,"FringeLeafCluster",accent_at,Vector3(0.24,0.21,0.31)*rng.randf_range(0.8,1.55),greens[(j+leaf_cluster)%greens.size()],7)
			for k in range(13):
				var latitude := rng.randf_range(-0.36,1.42)
				var polar := rng.randf_range(0.0,TAU)
				var normal := Vector3(cos(latitude)*cos(polar),sin(latitude),cos(latitude)*sin(polar))
				var p := lobe+normal*scale*1.011
				var tangent := Vector3.UP.cross(normal).normalized()
				var bitangent := normal.cross(tangent).normalized()
				var size := rng.randf_range(0.10,0.30)
				var top := p+normal*size*0.36
				var rail_l := p+tangent*size
				var rail_r := p-tangent*size*0.78
				var rear := p+bitangent*size*0.80
				var front := p-bitangent*size*0.68
				leaf_detail[(j+i+k)%4].append([rear,rail_l,top])
				leaf_detail[(j+i+k)%4].append([top,rail_r,rear])
				leaf_detail[(j+i+k+2)%4].append([rail_l,front,top])
				leaf_detail[(j+i+k+2)%4].append([top,front,rail_r])
	for tone in range(4):
		_facets(model,"ClusteredLeafHighlights",leaf_detail[tone],leaf_tones[tone])
	for t in [Vector3(-0.55,3.72,0.55),Vector3(0.70,3.74,0.47),Vector3(0.04,3.65,-0.65)]:
		_ball(model,"LowerShadedCrown",t,Vector3(0.83,0.61,0.74),"#32613b",9)

func _lamp() -> void:
	var dark := "#353c35"
	_box(model,"StoneSocket",Vector3(0,0.07,0),Vector3(0.64,0.14,0.59),"#7e7c67")
	for i in range(5):
		var low := 0.14+float(i)*0.14
		_tube(model,"CastBaseMoulding",Vector3(0,low,0),Vector3(0,low+0.14,0),0.25-float(i)*0.034,0.24-float(i)*0.032,dark if i%2 else "#60624c")
	_tube(model,"TaperedColumn",Vector3(0,0.73,0),Vector3(0,5.40,0),0.10,0.077,dark,10)
	for band in [0.84,1.62,3.84,4.82,5.21]:
		_tube(model,"GiltCollar",Vector3(0,band,0),Vector3(0,band+0.08,0),0.139,0.132,"#958259")
	for i in range(4):
		var angle := (float(i)+0.125)*TAU/4.0
		var ortho := Vector3(cos(angle),0,sin(angle))
		var points := [Vector3(0,4.45,0),Vector3(0,4.28,0)+ortho*0.38,Vector3(0,4.35,0)+ortho*0.69,
			Vector3(0,4.63,0)+ortho*0.91,Vector3(0,4.90,0)+ortho*0.96]
		for j in range(points.size()-1):
			_tube(model,"ScrolledArm",points[j],points[j+1],0.062,0.057,dark,7)
		_tube(model,"GiltSeat",points[-1],points[-1]+Vector3.UP*0.12,0.12,0.14,"#af9463")
		_ball(model,"OpalSideGlobe",points[-1]+Vector3.UP*0.25,Vector3(0.30,0.31,0.30),"#fff0c8",10)
	_ball(model,"OpalCrownGlobe",Vector3(0,5.68,0),Vector3(0.34,0.38,0.34),"#ffefc9",12)
