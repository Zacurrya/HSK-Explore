@tool
extends SceneTree
## Explicit author's tool; output is editable native geometry, not generated on scene load.
const PATH := "res://assets/models/hangzhou/west_lake_pavilion.tscn"
const REFERENCE := "https://commons.wikimedia.org/wiki/File:Jixianting,_West_Lake,_Hangzhou,_China.jpg"
const FORM := "https://hznews.hangzhou.com.cn/chengshi/content/2021-09/03/content_8045793_0.htm"
const LOCATION := "https://eng.hangzhou.gov.cn/col/col811217/art/2026/art_c0ec5a9502aa4c4c9a5972e2427595f0.html"
var pavilion := Node3D.new()
var cedar := material("#834e3a")
var lacquer := material("#66342a")
var wood_edge := material("#b47d4d")
var foundation := material("#686e65")
var flagstone := material("#aaa99a")
var stair := material("#8c968a")
var ridge := material("#5d6967", true)
var end_tile := material("#252f33", true)
var roof_edge := material("#4e5754", true)
var inner := material("#3e594f")

func _initialize() -> void:
	if FileAccess.file_exists(PATH) and not "--replace" in OS.get_cmdline_user_args():
		print("Preserving the existing West Lake pavilion scene.")
		pavilion.free()
		quit()
		return
	pavilion.name = "WestLakePavilion"
	pavilion.set_meta("reference_photo",REFERENCE)
	pavilion.set_meta("location_reference",LOCATION)
	pavilion.set_meta("form_reference",FORM)
	_build_plinth()
	_build_columns()
	_build_roof("LowerRoof",2.31,2.04,0.70)
	_build_roof("UpperRoof",3.57,1.65,0.88)

	var packed := PackedScene.new()
	var error := packed.pack(pavilion)
	if error==OK:
		error = ResourceSaver.save(packed,PATH)
	pavilion.free()
	print("West Lake pavilion authored: ",error)
	quit(error)

func material(hex: String, unshaded := false) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = Color(hex)
	out.roughness = 0.91
	if unshaded:
		out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		out.cull_mode = BaseMaterial3D.CULL_DISABLED
	return out

func _group(label: String) -> Node3D:
	var out := Node3D.new()
	out.name = label
	pavilion.add_child(out)
	out.owner = pavilion
	return out

func _mesh(parent: Node3D, label: String, model: Mesh, pigment: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = model
	part.material_override = pigment
	parent.add_child(part,true)
	part.owner = pavilion
	return part

func _box(parent: Node3D,label: String, at: Vector3, extent: Vector3, pigment: Material) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = extent
	var part := _mesh(parent,label,m,pigment)
	part.position = at
	return part

func _disc(parent: Node3D,label: String,at: Vector3, r_top: float, r_bottom: float,h: float,pigment: Material) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	_mesh(parent,label,m,pigment).position = at

func _build_plinth() -> void:
	var base := _group("StonePlatform")
	_box(base,"LowerFooting",Vector3(0,0.10,0),Vector3(3.50,0.20,3.08),foundation)
	_box(base,"MouldedPlinth",Vector3(0,0.22,0),Vector3(3.40,0.13,2.95),stair)
	_box(base,"PavedDeck",Vector3(0,0.30,-0.03),Vector3(3.30,0.10,2.78),flagstone)
	# Deep stone pier continues to the camera-aligned entrance on the lakeside walk.
	_box(base,"StoneJetty",Vector3(0,0.075,2.20),Vector3(1.42,0.15,1.45),foundation)
	_box(base,"StoneJettyTop",Vector3(0,0.158,2.23),Vector3(1.40,0.045,1.39),flagstone)
	for i in range(3):
		_box(base,"ApproachTread",Vector3(0,0.19+0.020*(2-i),1.61+0.16*i),
			Vector3(1.34,0.12+0.04*(2-i),0.20),stair)
	var threshold := Marker3D.new()
	threshold.name = "JettyToe"
	threshold.position = Vector3(0,0.16,2.92)
	base.add_child(threshold)
	threshold.owner = pavilion
	for side in [-1,1]:
		for z in [-0.95,0.89]:
			_box(base,"RailingPost",Vector3(1.57*side,0.57,z),Vector3(0.13,0.44,0.13),flagstone)
		_box(base,"RailingHandrail",Vector3(1.57*side,0.73,-0.03),Vector3(0.13,0.095,1.96),flagstone)
		_box(base,"RailingSill",Vector3(1.57*side,0.44,-0.03),Vector3(0.13,0.07,1.96),foundation)
		for j in range(4):
			_box(base,"Baluster",Vector3(1.57*side,0.58,-0.6+j*0.38),Vector3(0.071,0.25,0.07),stair)

func _build_columns() -> void:
	var frame := _group("TimberFrame")
	for x in [-1.22, 1.22]:
		for z in [-1.10,0.0,1.10]:
			_disc(frame,"StoneShoe",Vector3(x,0.40,z),0.16,0.19,0.10,stair)
			_disc(frame,"LacquerColumn",Vector3(x,1.25,z),0.109,0.129,1.69,cedar)
			_disc(frame,"ColumnBrace",Vector3(x,2.06,z),0.17,0.13,0.13,lacquer)
			_box(frame,"BracketBlock",Vector3(x,2.19,z),Vector3(0.36,0.14,0.36),wood_edge)
			_box(frame,"UpperPost",Vector3(x*0.69,2.90,z*0.69),Vector3(0.17,1.06,0.17),lacquer)
	for x in [-1.22,1.22]:
		_box(frame,"BottomSideLintel",Vector3(x,2.12,0),Vector3(0.16,0.18,2.57),lacquer)
		_box(frame,"UpperSideLintel",Vector3(x*0.70,3.43,0),Vector3(0.16,0.17,1.88),cedar)
	for z in [-1.10,1.10]:
		_box(frame,"BottomFaceLintel",Vector3(0,2.12,z),Vector3(2.75,0.17,0.16),lacquer)
		_box(frame,"UpperFaceLintel",Vector3(0,3.43,z*0.70),Vector3(1.93,0.15,0.16),cedar)
		_box(frame,"CarvedFrieze",Vector3(0,3.31,z*0.70),Vector3(1.53,0.13,0.08),inner)
		for i in range(7):
			_box(frame,"FriezeMullion",Vector3((i-3)*0.18,3.30,z*0.71),Vector3(0.031,0.17,0.05),wood_edge)
	_box(frame,"NameBoard",Vector3(0,1.97,1.19),Vector3(1.17,0.31,0.08),lacquer)
	_box(frame,"PlaqueInset",Vector3(0,1.97,1.235),Vector3(1.04,0.22,0.018),inner)
	# The nameboard faces the same way as the stone entry, rather than the camera billboard.
	var nameboard := Label3D.new()
	nameboard.name = "JixianName"
	nameboard.position = Vector3(0,1.965,1.250)
	nameboard.text = "集贤亭"
	nameboard.font = preload("res://assets/art/ui/fonts/noto_sc.otf")
	nameboard.font_size = 32
	nameboard.pixel_size = 0.009
	nameboard.outline_size = 0
	nameboard.modulate = Color("#d5ac65")
	nameboard.double_sided = false
	frame.add_child(nameboard)
	nameboard.owner = pavilion
	_box(frame,"BenchBack",Vector3(0,0.78,-1.10),Vector3(1.86,0.20,0.074),cedar)
	_box(frame,"BenchSeat",Vector3(0,0.63,-0.99),Vector3(1.85,0.11,0.36),wood_edge)

func _panel_point(side: int, u: float, t: float, level: float, radius: float, rise: float) -> Vector3:
	var half_x := lerpf(radius*1.08,radius*0.46,t)
	var half_z := lerpf(radius*0.88,0.015,t)
	# Two ridged, hipped-gable tiers; neither converges to a pyramid point.
	var height := level+rise*(0.34*t+0.66*t*t)
	height += pow(absf(u),5.0)*(0.28*(1.0-t)*(1.0-t)+0.020*t)
	match side:
		0: return Vector3(u*half_x,height,half_z)
		1: return Vector3(half_x,height,-u*half_z)
		2: return Vector3(-u*half_x,height,-half_z)
		_: return Vector3(-half_x,height,u*half_z)

func _triangle(st: SurfaceTool, p: Vector3,q: Vector3,r: Vector3) -> void:
	st.add_vertex(p)
	st.add_vertex(q)
	st.add_vertex(r)

func _quad(st: SurfaceTool,p: Vector3,q: Vector3,r: Vector3,s: Vector3) -> void:
	_triangle(st,p,q,r)
	_triangle(st,p,r,s)

func _build_roof(label: String, level: float, radius: float, rise: float) -> void:
	var frame := _group(label)
	var lead := SurfaceTool.new()
	lead.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ribs := SurfaceTool.new()
	ribs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side_palette := ["#455762","#354953","#3a4e58","#3d505a"]
	for side in range(4):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for step in range(7):
			var t := float(step)/7.0
			var tt := float(step+1)/7.0
			for lane in range(16):
				var u := float(lane)/8.0-1.0
				var uu := float(lane+1)/8.0-1.0
				var p := _panel_point(side,u,t,level,radius,rise)
				var q := _panel_point(side,uu,t,level,radius,rise)
				var r := _panel_point(side,uu,tt,level,radius,rise)
				var s := _panel_point(side,u,tt,level,radius,rise)
				_quad(surface,p,q,r,s)
				var lip := Vector3.UP*0.009
				if lane%2==0:
					_quad(ribs,p+lip,p.lerp(q,0.10)+lip,s.lerp(r,0.10)+lip,s+lip)
				if step==0:
					_quad(lead,p-Vector3.UP*0.102,q-Vector3.UP*0.102,q,p)
					_quad(trim,p,p.lerp(s,0.31)+lip,q.lerp(r,0.31)+lip,q)
			var a := _panel_point(side,0.984,t,level,radius,rise)+Vector3.UP*0.038
			var b := _panel_point(side,1.0,t,level,radius,rise)+Vector3.UP*0.085
			var c := _panel_point(side,1.0,tt,level,radius,rise)+Vector3.UP*0.085
			var d := _panel_point(side,0.984,tt,level,radius,rise)+Vector3.UP*0.038
			_quad(trim,a,b,c,d)
		var roof_tiles := ShaderMaterial.new()
		roof_tiles.shader = preload("res://assets/shaders/hangzhou/pan_tiles.gdshader")
		roof_tiles.set_shader_parameter("clay",Color(side_palette[side]))
		_mesh(frame,"CurvedRoofFace",surface.commit(),roof_tiles)
	_mesh(frame,"TileCourses",ribs.commit(),ridge)
	_mesh(frame,"EaveUnderside",lead.commit(),end_tile)
	_mesh(frame,"UpturnedHipAndEaveTrim",trim.commit(),roof_edge)
	_box(frame,"RidgeCap",Vector3(0,level+rise+0.037,0),Vector3(radius*0.94,0.090,0.123),end_tile)
	for direction in [-1.0,1.0]:
		var tip := _box(frame,"RaisedRidgeEnd",Vector3(direction*radius*0.46,level+rise+0.075,0),
			Vector3(0.145,0.06,0.113),roof_edge)
		tip.rotation.z = direction*0.29
