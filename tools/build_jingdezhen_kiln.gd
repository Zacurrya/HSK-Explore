@tool
extends SceneTree
## Explicit offline authoring tool. No runtime mesh generation.
const DIR := "res://assets/models/jingdezhen/"
const SUBSCENE := "res://scenes/chapter_06_jingdezhen/parts/kiln_courtyard_live_models.tscn"
const CONFIG := "res://tools/recipes/jingdezhen_kiln_courtyard.json"
const SCALE := 24.0
const CAMERA_PITCH := PI*37.0/180.0
const BRICK := "res://assets/art/props/jingdezhen/clinker_kiln_brick.png"
var mats := {}
var model: Node3D

func _initialize() -> void:
	var replace := "--replace" in OS.get_cmdline_user_args()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	for item in d.models:
		var key:=String(item)
		var path:=DIR+key+".tscn"
		if FileAccess.file_exists(path) and not replace: continue
		model = Node3D.new()
		model.name = key.to_pascal_case()
		match key:
			"ming_gourd_kiln": _kiln()
			"timber_kiln_shelter": _shed()
			"stacked_saggar_store": _stacked()
			"porcelain_sorting_bench": _bench()
			"split_firewood_rack": _wood_rack()
		var err := _save(model,path)
		model.free()
		if err!=OK: quit(err); return
	var status := OK
	if replace or not FileAccess.file_exists(SUBSCENE):
		status=_view(d)
	print("Jingdezhen native kiln courtyard models: ",status)
	quit(status)

func _save(node: Node,path: String) -> int:
	var packed := PackedScene.new()
	var status := packed.pack(node)
	return ResourceSaver.save(packed,path) if status==OK else status

func _attach(p: Node,o: Node,root_node: Node) -> void:
	p.add_child(o,true)
	o.owner=root_node

func _mat(hex: String, brick := false) -> StandardMaterial3D:
	var key:=hex+str(brick)
	if mats.has(key):return mats[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.roughness=0.9
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if brick:
		var tex:=load(BRICK) as Texture2D
		if is_instance_valid(tex):m.albedo_texture=tex
	mats[key]=m
	return m

func _mesh(label: String,mesh: Mesh, at: Vector3,color: String,brick:=false) -> MeshInstance3D:
	var part:=MeshInstance3D.new()
	part.name=label
	part.mesh=mesh
	part.position=at
	part.material_override=_mat(color,brick)
	_attach(model,part,model)
	return part

func _box(label: String,at: Vector3,size: Vector3,color: String,brick:=false) -> MeshInstance3D:
	var b:=BoxMesh.new()
	b.size=size
	return _mesh(label,b,at,color,brick)

func _rod(label: String,a: Vector3,b: Vector3,r0: float,r1: float,color: String,n:=10) -> void:
	var mesh:=CylinderMesh.new()
	mesh.height=a.distance_to(b)
	mesh.bottom_radius=r0
	mesh.top_radius=r1
	mesh.radial_segments=n
	mesh.rings=1
	var part:=_mesh(label,mesh,(a+b)/2.0,color)
	part.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func _s() -> SurfaceTool:
	var out:=SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	return out

func _vertices(st: SurfaceTool,points: Array,uv: Array = []) -> void:
	var order := [0,1,2,0,2,3] if points.size()==4 else [0,1,2]
	for j in order:
		if not uv.is_empty(): st.set_uv(uv[j])
		st.add_vertex(points[j])

func _surfaces(label: String,st: SurfaceTool,color: String,brick:=false) -> void:
	st.generate_normals()
	_mesh(label,st.commit(),Vector3.ZERO,color,brick)

func _vault(pos: Array,j: int, steps: int) -> Vector3:
	var a:=PI*float(j)/float(steps)
	return Vector3(cos(a)*float(pos[1]),0.50+sin(a)*float(pos[2]),float(pos[0]))

func _kiln() -> void:
	model.set_meta("reference","https://whc.unesco.org/en/documents/225876")
	_box("WornStoneExhibitPlinth",Vector3(0,.115,.13),Vector3(3.65,.23,6.43),"#938571")
	_box("BrickApron",Vector3(0,.265,2.66),Vector3(2.30,.14,1.28),"#c3ac98",true)
	# A larger front chamber, constricted waist, and lower rear chamber with its own rise.
	var rings: Array = [[-2.86,.43,.36],[-2.51,.71,.53],[-1.89,1.06,1.17],[-1.28,1.17,1.31],[-.65,1.01,1.02],
		[-.06,.91,.89],[.45,1.26,1.37],[1.12,1.68,1.68],[1.78,1.69,1.70],[2.34,1.38,1.49],
		[2.77,1.06,1.24],[3.08,.91,1.08]]
	var brick:=_s()
	for k in range(rings.size()-1):
		var row: Array = rings[k]
		var next: Array = rings[k+1]
		var u0 := float(row[0])*1.15
		var u1 := float(next[0])*1.15
		for j in range(28):
			var v0:=j*0.095
			var v1:=(j+1)*0.095
			_vertices(brick,[_vault(row,j,28),_vault(next,j,28),_vault(next,j+1,28),_vault(row,j+1,28)],
				[Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)])
		for j in [0,28]:
			var a:=_vault(row,j,28)
			var b:=_vault(next,j,28)
			_vertices(brick,[a,b,b-Vector3.UP*.30,a-Vector3.UP*.30],[Vector2(u0,0),Vector2(u1,0),Vector2(u1,.28),Vector2(u0,.28)])
	_surfaces("TwoChamberVaultedClinkerSkin",brick,"#edbfa3",true)
	# Open firemouth: individually editable wedge bricks around a recessed, cold throat.
	var z:=3.085
	var mouth: float = .64
	for j in range(13):
		var a:=PI*j/13.0+.017
		var b:=PI*(j+1)/13.0-.017
		var inside1:=Vector3(cos(a)*mouth,.55+sin(a)*.80,z)
		var inside2:=Vector3(cos(b)*mouth,.55+sin(b)*.80,z)
		var outer1:=Vector3(cos(a)*.90,.55+sin(a)*1.08,z+.035)
		var outer2:=Vector3(cos(b)*.90,.55+sin(b)*1.08,z+.035)
		var s:=_s()
		_vertices(s,[inside1,inside2,outer2,outer1])
		_vertices(s,[inside1,inside2,inside2-Vector3.BACK*.28,inside1-Vector3.BACK*.28])
		_surfaces("HandSetFiremouthVoussoir",s,["#a27058","#ba8360","#93624f","#c28d63"][j%4])
	var cavity:=_s()
	for j in range(14):
		var a:=PI*j/14.0
		var b:=PI*(j+1)/14.0
		_vertices(cavity,[Vector3(0,.54,2.68),Vector3(cos(a)*mouth,.54+sin(a)*.80,2.68),Vector3(cos(b)*mouth,.54+sin(b)*.80,2.68)])
	_surfaces("CooledFireboxDarkInterior",cavity,"#372924")
	for side in [-1.0,1.0]:
		_box("SquareBrickMouthJamb",Vector3(side*.785,.39,3.09),Vector3(.28,.34,.40),"#b28669",true)
	_box("RefractorySill",Vector3(0,.27,3.12),Vector3(1.30,.13,.34),"#927565")
	_box("CoolThroatFloor",Vector3(0,.265,2.89),Vector3(1.24,.10,.38),"#56433a")
	# Rear draft throat is low; no invented industrial-height chimney in the Ming exhibit.
	_box("RearFlueCollar",Vector3(0,1.04,-2.45),Vector3(.76,.36,.63),"#b58c77",true)
	_box("FlueLip",Vector3(0,1.27,-2.45),Vector3(.80,.16,.76),"#987964",true)
	_box("FlueDarkOpening",Vector3(0,1.36,-2.45),Vector3(.52,.036,.48),"#4b3934")
	_box("SupportSlabFront",Vector3(0,.008,2.92),Vector3(3.66,.05,.24),"#61564b")

func _shed() -> void:
	_box("ShallowBrickBackWall",Vector3(0,.55,-1.78),Vector3(14.7,1.10,.36),"#ca9d82",true)
	_box("BrickPavingThreshold",Vector3(0,.055,0),Vector3(15.3,.11,3.74),"#928470")
	for j in range(7):
		var x:float=(j-3)*2.35
		for z: float in [-1.40,1.42]:
			_box("StonePostPlinth",Vector3(x,.15,z),Vector3(.42,.30,.42),"#98917d")
			_box("WeatheredTimberColumn",Vector3(x,1.34,z),Vector3(.26,2.15,.27),"#665040")
			_box("KneeBrace",Vector3(x+.22,2.04,z),Vector3(.17,.64,.18),"#785941").rotation.z=-.48
	_box("DarkEaveTie",Vector3(0,2.31,1.49),Vector3(15.46,.23,.34),"#685243")
	_box("LowBrickBench",Vector3(0,.43,-1.12),Vector3(11.54,.68,.57),"#c3a999",true)
	var left:=_s()
	var right:=_s()
	for i in range(32):
		var x0:float=-7.81+i*.49
		var x1:=x0+.49
		_vertices(left,[Vector3(x0,2.46,2.08),Vector3(x1,2.46,2.08),Vector3(x1,3.48,0),Vector3(x0,3.48,0)])
		_vertices(right,[Vector3(x0,2.47,-2.08),Vector3(x1,2.47,-2.08),Vector3(x1,3.48,0),Vector3(x0,3.48,0)])
		for z: float in [-2.09,2.09]:
			_rod("ThinBarrelRoofTile",Vector3(x0,2.51,z),Vector3(x0+.013,3.51,0),.047,.044,"#657379" if i%3 else "#4d626c",6)
	_surfaces("FrontSlateRoofPanes",left,"#465862")
	_surfaces("BackSlateRoofPanes",right,"#394b56")
	_box("LongRidge",Vector3(0,3.54,0),Vector3(15.82,.16,.25),"#596870")
	for peak:float in [-7.87,7.87]:
		_rod("RidgeStop",Vector3(peak,3.54,0),Vector3(peak*1.025,3.75,0),.095,.030,"#536774",8)

func _vessel(label: String,at: Vector3,profile: Array, colors: Array) -> void:
	for i in range(profile.size()-1):
		var s:=_s()
		for k in range(20):
			var a:=TAU*k/20.0
			var b:=TAU*(k+1)/20.0
			var p:Vector2=profile[i]
			var q:Vector2=profile[i+1]
			_vertices(s,[Vector3(cos(a)*p.x,p.y,sin(a)*p.x),Vector3(cos(b)*p.x,p.y,sin(b)*p.x),
				Vector3(cos(b)*q.x,q.y,sin(b)*q.x),Vector3(cos(a)*q.x,q.y,sin(a)*q.x)])
		s.generate_normals()
		_mesh(label+"Band",s.commit(),at,colors[i%colors.size()])

func _saggar(at: Vector3,r: float) -> void:
	_vessel("RefractorySaggar",at,[Vector2(r,.0),Vector2(r*1.03,.23),Vector2(r*1.06,.25),Vector2(r*.86,.25),Vector2(r*.78,.06),Vector2(0,.06)],
		["#a3856b","#ba997c","#d3af85","#8d6d55","#775a49"])

func _stacked() -> void:
	_box("ExhibitStoneBase",Vector3(0,.095,0),Vector3(2.12,.19,2.60),"#9f917f")
	_box("WoodKilnLoadingPallet",Vector3(0,.22,0),Vector3(1.96,.14,2.33),"#795d49")
	for i in range(3):
		for j in range(2+(i%2)):
			_saggar(Vector3(-.53+i*.51,.29+j*.245,.40-.25*(i%2)),.248+.034*(i%2))
	for i in range(3):
		_saggar(Vector3(-.51+i*.51,.29,-.55),.22+.025*(i%2))
	_box("RefractorySetter",Vector3(.50,.33,-.97),Vector3(.42,.084,.35),"#b79778")

func _bench() -> void:
	_box("WeatheredSortingBench",Vector3(0,.89,0),Vector3(2.45,.17,1.18),"#6f5140")
	for x in [-.97,.97]:
		for z in [-.43,.43]:
			_box("BenchLeg",Vector3(x,.45,z),Vector3(.18,.90,.20),"#735847")
	_box("IndigoLinenMat",Vector3(.14,.984,0),Vector3(1.93,.03,.98),"#67829a")
	var dish: Array = [Vector2(.23,0),Vector2(.37,.12),Vector2(.33,.15),Vector2(.22,.06),Vector2(0,.06)]
	var vase: Array = [Vector2(.16,0),Vector2(.25,.12),Vector2(.27,.37),Vector2(.12,.56),Vector2(.12,.70),Vector2(.144,.73),Vector2(.092,.73),Vector2(.09,.62)]
	_vessel("CobaltRimSaucer",Vector3(-.65,1.01,.17),dish,["#ddd9c1","#557bb0","#ebe7cd","#d4dfd7"])
	_vessel("WhiteBlueBottle",Vector3(.59,1.005,-.03),vase,["#e5e3cd","#567baa","#e6e4d2","#a5bbc5","#547fae","#dbe1d4","#5581ad"])
	for j in range(3):
		_saggar(Vector3(-.32+j*.18,.005+j*.218,-.13),.24)

func _wood_rack() -> void:
	_box("SlattedRackBase",Vector3(0,.17,0),Vector3(3.38,.29,1.92),"#90745a")
	for x in [-1.52,1.52]:
		_box("FuelStackRetainingPost",Vector3(x,.64,0),Vector3(.22,1.17,.24),"#614d42")
	for i in range(5):
		for j in range(3):
			var x:float=-1.10+i*.53+(.11 if j%2 else 0.0)
			var y:float=.36+j*.26
			_rod("SplitFuelwood",Vector3(x,y,-.79+j*.027),Vector3(x+.10,y+.043,.79-j*.03),.13,.12,["#9c7959","#a88662","#795c4a"][(i+j)%3],7)
			_rod("PaleCutEnd",Vector3(x+.10,y+.043,.799-j*.03),Vector3(x+.10,y+.044,.811-j*.03),.103,.10,"#c4a374",7)

func _view(d: Dictionary) -> int:
	var part:=Node2D.new()
	part.name="KilnCourtyardLiveModels"
	part.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var origin:=Vector2(d.origin[0],d.origin[1])
	var size:=Vector2i(d.size[0],d.size[1])
	var container:=SubViewportContainer.new()
	container.name="HeritageModelLayer"
	container.size=Vector2(size)
	container.mouse_filter=Control.MOUSE_FILTER_IGNORE
	container.stretch=true
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://assets/models/jingdezhen/porcelain_ink.gdshader")
	container.material=ink
	_attach(part,container,part)
	var vp:=SubViewport.new()
	vp.name="SharedKilnCourtyard"
	vp.own_world_3d=true
	vp.transparent_bg=true
	vp.gui_disable_input=true
	vp.size=size
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	_attach(container,vp,part)
	var day:=WorldEnvironment.new()
	day.name="KilnDaylight"
	day.environment=Environment.new()
	day.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	day.environment.ambient_light_color=Color("#d6dedb")
	day.environment.ambient_light_energy=.68
	_attach(vp,day,part)
	var lamp:=DirectionalLight3D.new()
	lamp.name="WarmCourtyardSun"
	lamp.light_color=Color("#fbe3c2")
	lamp.light_energy=.82
	lamp.rotation_degrees=Vector3(-53,-28,0)
	_attach(vp,lamp,part)
	var cam:=Camera3D.new()
	cam.name="CourtyardCamera"
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.current=true
	cam.near=.1
	cam.far=175
	cam.size=size.y/SCALE
	cam.transform=Transform3D(Basis.IDENTITY,Vector3(0,sin(CAMERA_PITCH)*70,cos(CAMERA_PITCH)*70)).looking_at(Vector3.ZERO)
	_attach(vp,cam,part)
	var group:=Node3D.new()
	group.name="EditableExhibits"
	_attach(vp,group,part)
	for spot in d.items:
		var obj: Node3D=(load(DIR+String(spot.key)+".tscn") as PackedScene).instantiate()
		obj.name=spot.name
		var p:=Vector2(spot.at[0],spot.at[1])
		var delta:=p-origin-Vector2(size)*.5
		obj.position=Vector3(delta.x/SCALE,0,delta.y/(SCALE*sin(CAMERA_PITCH)))
		obj.scale=Vector3(spot.scale[0],spot.scale[1],spot.scale[2])
		obj.rotation_degrees.y=float(spot.get("yaw",0))
		obj.set_meta("map_foot",p)
		obj.set_meta("footprint_node",String(spot.footprint))
		_attach(group,obj,part)
	var status:=_save(part,SUBSCENE)
	part.free()
	return status
