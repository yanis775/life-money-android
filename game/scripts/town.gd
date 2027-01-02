extends Node3D
const Vehicles = preload("res://scripts/vehicles.gd")
const District = preload("res://scripts/district.gd")
const MAP_HALF := 148.0
const ROADS := [-96.0,-42.0,0.0,42.0,96.0]
# Ville originale construite à partir de volumes, de matériaux et d'une graine fixe.
var pond: MeshInstance3D
var optics:=preload("res://scripts/optics.gd").new()
var road_finish:=ShaderMaterial.new()
var mats: Dictionary = {}
var rng := RandomNumberGenerator.new()
var sun: DirectionalLight3D
var environment: Environment
var sky_mat: ShaderMaterial
var rain: GPUParticles3D
var street_light_positions: Array[Vector3] = []
var street_light_pool: Array[OmniLight3D] = []
var box_mesh_cache: Dictionary = {}
var sphere_mesh_cache: Dictionary = {}
const VIEW_DISTANCE: Array[float]=[48.0,64.0,80.0]
var last_foliage_quality:=-1
var road_cells:=0
var window_batches:=0
var window_groups: Dictionary={}
var foliage_batches: Array[MultiMeshInstance3D] = []
var turf:=ShaderMaterial.new()
var locals:Array[PackedScene]=[]
var population:=0
var residences:Array[Vector3]=[]

var leaf_card_mesh: QuadMesh
var shrub_rng:=RandomNumberGenerator.new()
var leaves: GPUParticles3D
var cloud_clock := 0.0
var garage_position := Vector3(12,0,9)
var garage_signs: Array[Label3D] = []
var estate_position := Vector3(-12,0,-13)
var home_position := Vector3(-12,0,17)
var jobs: Array[Dictionary] = [
	{"name":"Jardinage", "pos":Vector3(-19,0,26), "reward":110, "kind":"lawn"},
	{"name":"Montage de meuble", "pos":Vector3(19,0,26), "reward":140, "kind":"furniture"},
	{"name":"Lavage automobile", "pos":Vector3(17,0,-23), "reward":90, "kind":"wash"},
	{"name":"Livraison de colis", "pos":Vector3(-17,0,-24), "reward":125, "kind":"delivery"},
	{"name":"Déménagement", "pos":Vector3(18,0,46), "reward":170, "kind":"moving"}
]
var lawn_tiles: Array[MeshInstance3D] = []
var points: Array[Label3D] = []
var furniture_parts: Array[MeshInstance3D] = []
var delivery_target := Vector3(-15,0,47)

func build() -> void:
	rng.seed = 8275
	shrub_rng.seed=29382
	for key in ["avery","riley"]:
		var path:String="res://people/"+key+".glb"
		if ResourceLoader.exists(path): locals.append(load(path))
	_make_materials()
	_setup_sky()
	box(self,Vector3(0,-0.5,0),Vector3(300,1,300),turf,true)
	_build_streets()
	for side in [-1,1]:
		for z in [-62.0,-29.0,-17.0,16.0,32.0,58.0]:
			for band in [1,2]:
				var pos := Vector3(side*(12.0 if band==1 else 55.0),0,z)
				if (band == 1 and (z == -17.0 or z == 16.0 or z == 32.0)) or (side==1 and band==2 and (z==16.0 or z==32.0)):
					continue
				house(pos,-PI/2.0 if side==1 else PI/2.0,band==2 and rng.randf()>0.6)
	for p in [Vector3(-30,0,-30),Vector3(30,0,-30),Vector3(-30,0,30),Vector3(30,0,30),Vector3(30,0,57),Vector3(-30,0,57)]:
		for i in range(5):
			tree(p+Vector3(rng.randf_range(-5,5),0,rng.randf_range(-5,5)))
	for x in [-65,-33,33,65]:
		for z in [-62,-17,17,62]:
			tree(Vector3(x,0,z))
	house(home_position+Vector3(-6,0,0),PI/2,false)
	commercial(garage_position+Vector3(5,0,0),-PI/2,"GARAGE",mats.teal)
	commercial(estate_position+Vector3(-5,0,0),PI/2,"IMMOBILIER",mats.cream)
	marker("Maison • repos",home_position,Color(0.35,0.82,1))
	marker("Concessionnaire",garage_position,Color(0.33,0.83,0.95))
	_build_garages()
	marker("Agence immobilière",estate_position,Color(0.33,0.83,0.95))
	preload("res://scripts/neighborhoods.gd").new().build(self)
	for j in jobs:
		marker(j.name+" • "+str(j.reward)+" €",j.pos,Color(1.0,0.83,0.32))
		resident(j.pos+Vector3(1.7,0,0.7))
	for ix in range(4):
		for iz in range(3):
			lawn_tiles.append(box(self,Vector3(-23+ix*1.35,0.035,25+iz*1.35),Vector3(1.2,0.08,1.2),mats.long_grass))
	# Zone d'assemblage.
	box(self,Vector3(22,0.45,26),Vector3(2,0.9,1.3),mats.wood)
	for i in range(4):
		var part := box(self,Vector3(23.8,0.2+i*0.18,26),Vector3(1.7,0.14,0.7),mats.wood)
		furniture_parts.append(part)
	# Véhicule du client et cartons à livrer.
	var client := car_model(Color(0.85,0.62,0.22))
	client.position = Vector3(21,0,-23)
	add_child(client)
	for i in range(4):
		box(self,Vector3(-19+i*0.65,0.4,-26),Vector3(0.56,0.8,0.65),mats.cardboard)
		box(self,Vector3(21+i*0.65,0.4,47),Vector3(0.56,0.8,0.65),mats.cardboard)
	for p in [Vector3(-12,0,5),Vector3(12,0,35),Vector3(-36,0,-5),Vector3(36,0,5),Vector3(-12,0,-35)]:
		lamp(p)
	var district:=District.new()
	district.build(self)
	district.infill(self)
	print("STREET_OK residents ",population)
	_meadow()
	_build_light_pool()
	add_child(optics)
	optics.setup(self)
	_road_details()
	# Bordures invisibles pour rester dans la carte.
	for s in [-1,1]:
		var b := box(self,Vector3(s*148,1,0),Vector3(1,2,296),mats.grass,true)
		b.hide()
		b = box(self,Vector3(0,1,s*148),Vector3(296,2,1),mats.grass,true)
		b.hide()
	rain = particles(Vector3(0,11,0),true)
	leaves=_leaf_particles()

func _make_materials() -> void:
	mats = {
		"grass": material(Color(0.37,0.55,0.28),0.96),
		"long_grass": material(Color(0.25,0.46,0.12),0.98),
		"asphalt": material(Color(0.16,0.19,0.22),0.92),
		"pavement": material(Color(0.67,0.69,0.66),0.94),
		"marking": material(Color(0.95,0.93,0.79),0.7),
		"cream": material(Color(0.86,0.81,0.69),0.84),
		"brick": material(Color(0.60,0.36,0.25),0.88),
		"teal": material(Color(0.27,0.48,0.52),0.56),
		"roof": material(Color(0.29,0.24,0.22),0.86),
		"wood": material(Color(0.48,0.29,0.13),0.76),
		"glass": material(Color(0.24,0.43,0.58),0.20,0.38),
		"frame": material(Color(0.91,0.91,0.84),0.68),
		"leaf": material(Color(0.22,0.43,0.20),0.95),
		"leaf2": material(Color(0.31,0.52,0.24),0.95),
		"metal": material(Color(0.31,0.35,0.38),0.30,0.65),
		"rubber": material(Color(0.04,0.05,0.06),0.92),
		"cardboard": material(Color(0.72,0.54,0.32),0.95),
		"lamp": material(Color(1.0,0.82,0.49),0.4)
	}
	mats["concrete"]=material(Color(0.63,0.64,0.62),0.83)
	mats["bark"]=material(Color(0.34,0.25,0.17),0.92)
	mats["fabric"]=material(Color(0.61,0.61,0.61),0.89)
	mats["window_glow"]=material(Color(0.88,0.69,0.37),0.35)
	mats.window_glow.emission_enabled=true
	mats.window_glow.emission=Color(1.0,0.70,0.34)
	mats.window_glow.emission_energy_multiplier=0.0
	turf.shader=preload("res://shaders/ground.gdshader")
	for pair in [["lawn","grass_albedo"],["lawn_n","grass_normal"],["grass_orm","grass_orm"],["mask","road_weather"]]:
		turf.set_shader_parameter(pair[0],load("res://textures/"+pair[1]+".png"))
	_apply_pbr(mats.grass,"grass",0.56)
	_apply_pbr(mats.long_grass,"grass",0.8,Color(0.74,0.85,0.64))
	_apply_pbr(mats.asphalt,"asphalt",0.35)
	road_finish.shader=preload("res://shaders/road.gdshader")
	road_finish.set_shader_parameter("diffuse_map",mats.asphalt.albedo_texture)
	road_finish.set_shader_parameter("bump_map",mats.asphalt.normal_texture)
	road_finish.set_shader_parameter("surface_map",mats.asphalt.roughness_texture)
	road_finish.set_shader_parameter("weather_map",load("res://textures/road_weather.png"))
	_apply_pbr(mats.pavement,"paving",0.6)
	_apply_pbr(mats.cream,"plaster",0.85,Color(1.0,0.98,0.91))
	_apply_pbr(mats.brick,"brick",.52)
	_apply_pbr(mats.roof,"roof",1.30)
	_apply_pbr(mats.wood,"wood",0.7)
	_apply_pbr(mats.concrete,"concrete",0.65)
	_apply_pbr(mats.bark,"bark",1.0)
	_apply_pbr(mats.fabric,"fabric",0.8)
	_apply_pbr(mats.metal,"alloy",1.3)
	mats.metal.metallic=.84
	mats["tail"]=material(Color(.72,.018,.009),.22)
	mats.tail.emission_enabled=true
	mats.tail.emission=Color(1.0,.025,.006)
	var canopy:=ShaderMaterial.new()
	canopy.shader=preload("res://shaders/canopy.gdshader")
	mats["canopy"]=canopy
	var glazing:=ShaderMaterial.new()
	glazing.shader=preload("res://shaders/residential.gdshader")
	mats["glazing"]=glazing
	mats.glass.roughness=0.105
	mats.glass.metallic=0.62
	mats.glass.albedo_color=Color(0.23,0.32,0.38)
	mats.lamp.emission_enabled = true
	mats.lamp.emission = Color(1.0,0.73,0.35)
	mats.lamp.emission_energy_multiplier = 0.6

func material(col: Color, roughness: float, metallic: float=0.0, textured: bool=false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if textured:
		_apply_pbr(m,"plaster",0.8,col)
	return m

func _apply_pbr(m: StandardMaterial3D,key: String,repeat: float,tint: Color=Color.WHITE) -> void:
	var prefix: String="res://textures/"+key
	if ResourceLoader.exists(prefix+"_albedo.png"):
		m.albedo_texture=load(prefix+"_albedo.png")
		m.normal_texture=load(prefix+"_normal.png")
		var orm: Texture2D=load(prefix+"_orm.png")
		m.roughness_texture=orm
		m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.roughness=1.0
		m.ao_enabled=true
		m.ao_texture=orm
		m.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_light_affect=0.12
		m.albedo_color=tint
		m.normal_enabled=true
		m.normal_scale=0.8
	else:
		var noise:=FastNoiseLite.new()
		noise.seed=key.hash()
		noise.frequency=0.18
		var tex:=NoiseTexture2D.new()
		tex.width=128
		tex.height=128
		tex.seamless=true
		tex.noise=noise
		var ramp:=Gradient.new()
		ramp.colors=PackedColorArray([Color(0.72,0.72,0.72),Color.WHITE])
		tex.color_ramp=ramp
		m.albedo_texture=tex
	m.uv1_triplanar=true
	m.uv1_world_triplanar=true
	m.uv1_scale=Vector3.ONE*repeat

func fabric_color(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D=mats.fabric.duplicate()
	m.albedo_color=col
	m.uv1_world_triplanar=false
	return m

func box(parent: Node3D, p: Vector3, dims: Vector3, mat: Material, solid: bool=false) -> MeshInstance3D:
	var root := parent
	if solid:
		var b := StaticBody3D.new()
		b.position = p
		parent.add_child(b)
		var c := CollisionShape3D.new()
		var s := BoxShape3D.new()
		s.size = dims
		c.shape = s
		b.add_child(c)
		root = b
	var v := MeshInstance3D.new()
	if not box_mesh_cache.has(dims):
		var shape:=BoxMesh.new()
		shape.size=dims
		box_mesh_cache[dims]=shape
	v.mesh=box_mesh_cache[dims]
	v.material_override = mat
	if not solid and dims.length()<2.5:
		v.visibility_range_end=26.0 if dims.length()<.8 else 46.0
		v.visibility_range_end_margin=1.5
		if dims.length()<.8: v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.position = Vector3.ZERO if solid else p
	root.add_child(v)
	if p.y+dims.y*.5<.21: v.layers=2
	return v

func sphere(parent: Node3D,p: Vector3, size: Vector3,mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	if not sphere_mesh_cache.has("unit"):
		var mesh:=SphereMesh.new()
		mesh.radial_segments=18
		mesh.rings=10
		sphere_mesh_cache["unit"]=mesh
	m.mesh=sphere_mesh_cache["unit"]
	m.material_override = mat
	m.position = p
	m.scale = size
	parent.add_child(m)
	return m

func cylinder(parent: Node3D,p: Vector3,r: float,h: float,mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mesh.radial_segments = 12
	m.mesh = mesh
	m.material_override = mat
	m.position = p
	parent.add_child(m)
	return m

func house(p: Vector3,rot: float,tall: bool) -> void:
	if not p.is_equal_approx(home_position+Vector3(-6,0,0)):
		residences.append(p+Vector3(0,0,4.7).rotated(Vector3.UP,rot))
	var n:=Node3D.new()
	n.position=p
	n.rotation.y=rot
	add_child(n)
	var height:=5.15 if tall else 3.15
	var facade: StandardMaterial3D=mats.cream if rng.randf()>0.45 else mats.brick
	box(n,Vector3(0,height/2,0),Vector3(6.6,height,6.0),facade,true)
	box(n,Vector3(0,0.22,0),Vector3(6.7,0.44,6.1),mats.concrete)
	box(n,Vector3(0,0.10,3.8),Vector3(2.2,0.20,1.66),mats.pavement)
	box(n,Vector3(0,0.22,3.44),Vector3(1.7,0.22,0.78),mats.concrete)
	box(n,Vector3(0,1.12,3.03),Vector3(1.20,2.24,0.13),mats.frame)
	box(n,Vector3(0,1.12,3.12),Vector3(0.98,2.08,0.11),mats.wood)
	box(n,Vector3(.34,1.10,3.20),Vector3(0.08,0.08,0.12),mats.metal)
	box(n,Vector3(0,2.44,3.52),Vector3(2.4,0.16,1.13),mats.roof)
	for x in [-2.0,2.0]:
		window(n,Vector3(x,1.65,3.04),1.25,1.25)
		window(n,Vector3(x,1.65,-3.04),1.25,1.25)
		if tall:
			window(n,Vector3(x,3.94,3.04),1.25,1.15)
			window(n,Vector3(x,3.94,-3.04),1.25,1.15)
	for side in [-1,1]:
		var wall:=Transform3D(Basis(Vector3.UP,side*PI/2),Vector3.ZERO)
		window(n,Vector3(-1.35,1.65,3.34),1.16,1.20,wall)
		window(n,Vector3(1.35,1.65,3.34),1.16,1.20,wall)
		if tall:
			window(n,Vector3(0,3.94,3.34),1.3,1.13,wall)
		var roof := box(n,Vector3(side*1.76,height+0.65,0),Vector3(3.9,0.22,6.6),mats.roof)
		roof.rotation.z=-side*0.34
		var gutter:=cylinder(n,Vector3(side*3.59,height+0.045,0),0.065,6.7,mats.metal)
		gutter.rotation.x=PI/2
		var pipe:=cylinder(n,Vector3(side*3.50,height/2,-2.62),0.055,height,mats.metal)
		pipe.visibility_range_end=36
	# Terracotta ridge caps and recessed soffit boards.
	var tiles:Array[Transform3D]=[]
	for ridge in range(19):
		tiles.append(Transform3D(Basis.IDENTITY,Vector3(0,height+1.32,-3.15+.35*ridge)))
	multibox(n,Vector3(.32,.115,.33),mats.roof,tiles,40)
	for side in [-1,1]:
		box(n,Vector3(side*3.48,height+.005,0),Vector3(.17,.18,6.59),mats.wood)
	_finish_windows(n)
	_gable(n,height,facade)
	box(n,Vector3(1.9,height+1.0,-1.7),Vector3(0.65,1.25,0.65),mats.brick)
	box(n,Vector3(1.9,height+1.68,-1.7),Vector3(.75,.11,.75),mats.concrete)
	box(n,Vector3(0,0.04,4.35),Vector3(2.0,0.07,2.3),mats.pavement)
	if tall and rng.randf()>.45:
		box(n,Vector3(0,2.92,3.75),Vector3(2.55,.18,1.4),mats.concrete)
		for x in [-1.12,-.56,0,.56,1.12]:
			box(n,Vector3(x,3.40,4.36),Vector3(.065,.8,.065),mats.metal)
		box(n,Vector3(0,3.80,4.36),Vector3(2.35,.065,.065),mats.metal)
	# Planters, flowerbeds and a neat trim along the facade.
	for side in [-1,1]:
		box(n,Vector3(side*2.35,.18,3.38),Vector3(1.25,.25,.64),mats.concrete)
		shrub(n,Vector3(side*2.35,.31,3.40),.94)
	n.set_meta("residential",true)

func _gable(parent: Node3D,h: float,mat: Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-3.02,3.02]:
		var left:=Vector3(-3.3,h,z)
		var right:=Vector3(3.3,h,z)
		var peak:=Vector3(0,h+1.26,z)
		var verts = [left,peak,right] if z>0 else [right,peak,left]
		for v in verts:
			st.set_normal(Vector3(0,0,signf(z)))
			st.add_vertex(v)
	var mesh:=MeshInstance3D.new()
	mesh.mesh=st.commit()
	mesh.material_override=mat
	parent.add_child(mesh)

func window(n:Node3D,p:Vector3,w:float,h:float,local:Transform3D=Transform3D.IDENTITY) -> void:
	var side:=signf(p.z)
	var pane:Material=mats.glazing if rng.randf()>.18 else mats.window_glow
	for piece in [[mats.frame,p,Vector3(w+.16,h+.16,.12)],
			[pane,p+Vector3(0,0,.082*side),Vector3(w,h,.08)],
			[mats.frame,p+Vector3(0,0,.146*side),Vector3(.065,h,.06)],
			[mats.concrete,p+Vector3(0,-h/2-.09,.18*side),Vector3(w+.24,.10,.26)],
			[mats.frame,p+Vector3(0,.03,.148*side),Vector3(w,.052,.045)]]:
		var mat:Material=piece[0]
		if not window_groups.has(mat):
			var items:Array[Transform3D]=[]
			window_groups[mat]=items
		window_groups[mat].append(local*Transform3D(Basis.from_scale(piece[2]),piece[1]))

func _finish_windows(n:Node3D) -> void:
	for mat in window_groups:
		var group:=multibox(n,Vector3.ONE,mat,window_groups[mat],62.0)
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		window_batches+=1
	window_groups.clear()

func commercial(p: Vector3,rot: float,title: String,mat: Material) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	add_child(n)
	box(n,Vector3(0,1.8,0),Vector3(8.5,3.6,6),mat,true)
	box(n,Vector3(0,3.69,0),Vector3(9,0.22,6.5),mats.metal)
	box(n,Vector3(0,1.05,3.05),Vector3(2.2,2.1,0.15),mats.glass)
	for s in [-1,1]:
		window(n,Vector3(s*2.8,1.45,3.05),1.8,1.5)
	_finish_windows(n)
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 70
	sign.pixel_size = 0.013
	sign.position = Vector3(0,3.0,3.16)
	sign.modulate = Color.WHITE
	n.add_child(sign)

func tree(p: Vector3) -> void:
	set_meta("tree_points",get_meta("tree_points",[]) + [p])
	var n:=Node3D.new()
	n.position=p
	n.rotation.y=rng.randf()*TAU
	add_child(n)
	var height:=rng.randf_range(3.6,6.3)
	var spread:=shrub_rng.randf_range(.8,1.18)
	n.scale=Vector3(spread,shrub_rng.randf_range(.93,1.15),spread)
	for j in range(4):
		var theta:=float(j)*PI*.5+.32
		_branch(n,Vector3(0,.4,0),Vector3(cos(theta)*.46,.015,sin(theta)*.46),.107,.023,mats.bark)
	_branch(n,Vector3.ZERO,Vector3(0,height*.71,0),.19,.075,mats.bark)
	for i in range(4):
		var angle:=float(i)*TAU/4+rng.randf_range(-.25,.25)
		var end:=Vector3(cos(angle)*height*.20,height*.77,sin(angle)*height*.20)
		_branch(n,Vector3(0,height*.44,0),end,.08,.026,mats.bark)
		var tip:=end+Vector3(cos(angle+.74)*.61,.39,sin(angle+.74)*.61)
		_branch(n,end.lerp(Vector3(0,height*.44,0),.37),tip,.043,.012,mats.bark)
		var crown:=sphere(n,end+Vector3(0,height*.10,0),Vector3(height*.52,height*.45,height*.49),mats.canopy)
		crown.rotation_degrees=Vector3(0,angle*180/PI,0)
	sphere(n,Vector3(0,height*.91,0),Vector3(height*.57,height*.46,height*.53),mats.canopy)
	# Small, irregular leaf cards break up the silhouette in the near field.
	_ensure_leaves()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=leaf_card_mesh
	mm.instance_count=460
	for i in range(mm.instance_count):
		var angle:=rng.randf()*TAU
		var y:=rng.randf_range(-1,1)
		var radius:=sqrt(maxf(0.0,1.0-y*y))*rng.randf_range(.85,1.18)
		var pos:=Vector3(cos(angle)*height*.438*radius,height*.853+y*height*.318,sin(angle)*height*.438*radius)
		var basis:=Basis.from_euler(Vector3(rng.randf()*TAU,rng.randf()*TAU,rng.randf()*TAU)).scaled(Vector3.ONE*rng.randf_range(.52,1.1))
		mm.set_instance_transform(i,Transform3D(basis,pos))
	var cards:=MultiMeshInstance3D.new()
	cards.multimesh=mm
	cards.visibility_range_end=32
	cards.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(cards)
	foliage_batches.append(cards)

func _branch(n: Node3D,a: Vector3,b: Vector3,lower: float,upper: float,mat: Material) -> void:
	var mesh:=CylinderMesh.new()
	mesh.bottom_radius=lower
	mesh.top_radius=upper
	mesh.height=a.distance_to(b)
	mesh.radial_segments=9
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=mat
	node.position=(a+b)*.5
	node.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	n.add_child(node)

func lamp(p: Vector3) -> void:
	cylinder(self,p+Vector3(0,1.8,0),0.09,3.6,mats.metal)
	box(self,p+Vector3(0.45,3.5,0),Vector3(0.9,0.12,0.25),mats.metal)
	box(self,p+Vector3(0.75,3.43,0),Vector3(0.3,0.1,0.25),mats.lamp)
	street_light_positions.append(p+Vector3(0.75,3.30,0))

func marker(title: String,p: Vector3,col: Color) -> void:
	var label := Label3D.new()
	label.position = p+Vector3(0,2.75,0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = title
	label.font_size = 42
	label.visibility_range_end=28
	label.pixel_size = 0.012
	label.modulate = col
	label.outline_size = 10
	label.no_depth_test = false
	add_child(label)
	points.append(label)
	var m := material(col,0.65)
	m.emission_enabled = true
	m.emission = col*0.25
	cylinder(self,p+Vector3(0,0.045,0),1.0,0.06,m)

func car_model(col: Color, model: int=0) -> Node3D:
	var root := Node3D.new()
	var paint := material(col,0.19,0.53)
	_apply_pbr(paint,"lacquer",2.0,col)
	paint.uv1_world_triplanar=false
	paint.metallic=.62
	paint.clearcoat_enabled=true
	paint.clearcoat=0.93
	paint.clearcoat_roughness=0.075
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	var id:=clampi(model,0,Vehicles.NAMES.size()-1)
	var length: float=[3.35,3.55,4.10,4.18,4.38,4.45,4.32,4.40,4.55,4.45,4.63,4.72][id]
	var width: float=[1.61,1.67,1.75,1.78,1.97,1.85,1.85,1.92,1.94,1.99,2.01,2.07][id]
	var height: float=[1.43,1.48,1.44,1.30,1.82,1.40,1.25,1.20,1.24,1.16,1.13,1.09][id]
	var wheel: float=0.36 if id>=4 else 0.32
	var base_y: float=0.43 if id>=6 else 0.48
	var body_height: float=0.57 if id>=6 else 0.67
	if id==4:
		base_y=0.59
		body_height=0.80
	var belt:=base_y+body_height*.50
	_loft(root,[
		Vector4(-length*.50,width*.36,.20,belt*.73),
		Vector4(-length*.45,width*.47,.18,belt*.87),
		Vector4(-length*.31,width*.50,.16,belt*.95),
		Vector4(-length*.13,width*.49,.16,belt),
		Vector4(length*.17,width*.49,.16,belt),
		Vector4(length*.32,width*.50,.18,belt*.97),
		Vector4(length*.46,width*.46,.20,belt*.88),
		Vector4(length*.50,width*.34,.24,belt*.77)
	],paint)
	var cabin_len: float=length*(0.62 if id==4 else 0.48 if id<6 else 0.40)
	var cabin_y: float=base_y+body_height*0.50+(height-base_y-body_height*0.50)*0.43
	var cabin_h: float=maxf(0.25,height-base_y-body_height*0.50)
	var center_z:=length*.055
	_loft(root,[
		Vector4(center_z-cabin_len*.58,width*.38,belt-.04,belt+.07),
		Vector4(center_z-cabin_len*.33,width*.39,belt-.02,height*.88),
		Vector4(center_z-cabin_len*.12,width*.40,belt-.01,height),
		Vector4(center_z+cabin_len*.24,width*.40,belt-.01,height),
		Vector4(center_z+cabin_len*.46,width*.37,belt-.02,height*.89),
		Vector4(center_z+cabin_len*.61,width*.34,belt-.04,belt+.08)
	],mats.glass)
	_loft(root,[
		Vector4(center_z-cabin_len*.31,width*.27,height*.89,height*.92),
		Vector4(center_z-cabin_len*.12,width*.33,height-.055,height+.015),
		Vector4(center_z+cabin_len*.24,width*.33,height-.055,height+.015),
		Vector4(center_z+cabin_len*.45,width*.27,height*.87,height*.91)
	],paint)
	for side in [-1,1]:
		var x: float=side*width*0.51
		box(root,Vector3(x,base_y+0.53,-length*.10),Vector3(0.19,0.11,0.21),paint)
		box(root,Vector3(x*.96,belt-.20,0.31),Vector3(.035,.045,.22),mats.metal)
		box(root,Vector3(x*.96,.32,0),Vector3(.035,.045,length*.45),mats.rubber)
		for z in [-length*0.32,length*0.32]:
			var w:=cylinder(root,Vector3(x,wheel,z),wheel,0.28,mats.rubber)
			w.rotation.z=PI/2
			var tyre: CylinderMesh=w.mesh as CylinderMesh
			tyre.radial_segments=28
			var torus:=TorusMesh.new()
			torus.inner_radius=wheel*.63
			torus.outer_radius=wheel
			torus.rings=18
			torus.ring_segments=12
			var rounded:=MeshInstance3D.new()
			rounded.mesh=torus
			rounded.material_override=mats.rubber
			rounded.position=Vector3(x+side*.095,wheel,z)
			rounded.rotation.z=PI/2
			root.add_child(rounded)
			var rim:=cylinder(root,Vector3(x+side*0.16,wheel,z),wheel*0.64,0.045,mats.metal)
			rim.rotation.z=PI/2
			var cap:=cylinder(root,Vector3(x+side*0.19,wheel,z),wheel*0.21,0.045,mats.rubber)
			cap.rotation.z=PI/2
			for i in range(6):
				var angle:=i*TAU/6
				var spoke:=box(root,Vector3(x+side*.185,wheel+cos(angle)*wheel*.34,z+sin(angle)*wheel*.34),Vector3(.035,wheel*.53,.045),mats.metal)
				spoke.rotation.x=angle
		# Smoked lamp housing with a thin running light, projector and side trim.
		var front:=Vector3(x*.61,belt*.73-.063,-length*.502)
		box(root,front,Vector3(width*.232,.108,.073),mats.rubber)
		box(root,front+Vector3(0,.034,-.04),Vector3(width*.213,.017,.017),mats.lamp)
		for j in range(2):
			var projector:=cylinder(root,front+Vector3(side*(.045-j*.095),-.012,-.044),.032,.023,mats.lamp)
			projector.rotation.x=PI*.5
			projector.visibility_range_end=45
		box(root,Vector3(x*.784,belt+cabin_h*.43,center_z+.03),Vector3(.044,cabin_h*.89,.076),mats.rubber)
		box(root,Vector3(x*.98,.244,0),Vector3(.035,.056,length*.49),mats.metal)
		for z in [-length*.32,length*.32]:
			var disc:=cylinder(root,Vector3(x+side*.151,wheel,z),wheel*.57,.024,mats.metal)
			disc.rotation.z=PI*.5
			disc.visibility_range_end=38
			var caliper:=box(root,Vector3(x+side*.168,wheel,z+wheel*.42),Vector3(.022,.137,.063),mats.brick)
			caliper.visibility_range_end=32
		box(root,Vector3(x*.585,belt*.77-.065,length*.505),Vector3(width*.197,.113,.065),mats.rubber)
		for y in [-.025,.025]:
			box(root,Vector3(x*.585,belt*.77-.065+y,length*.505+.034),Vector3(width*.18,.022,.015),mats.tail)
		box(root,Vector3(x*0.83,0.23,length*0.507),Vector3(0.22,0.13,0.10),mats.metal)
	box(root,Vector3(0,0.30,-length*0.505),Vector3(width*0.68,0.19,0.09),mats.rubber)
	for i in range(3):
		box(root,Vector3(0,.27+i*.05,-length*.523),Vector3(width*.65,.014,.025),mats.metal)
	box(root,Vector3(0,0.42,length*.508),Vector3(.47,.13,.06),mats.frame)
	# Rear diffuser fins, exhaust bezels and a fine steering-wheel emblem.
	var fins:Array[Transform3D]=[]
	for k in range(-3,4):
		fins.append(Transform3D(Basis.IDENTITY,Vector3(k*.115,.171,length*.477)))
	multibox(root,Vector3(.025,.107,.36),mats.rubber,fins,24)
	for side in [-1,1]:
		var end:=Vector3(side*width*.295,.222,length*.53)
		var surround:=cylinder(root,end,.066,.136,mats.metal)
		surround.rotation.x=PI/2
		var bore:=cylinder(root,end+Vector3(0,0,.07),.051,.012,mats.rubber)
		bore.rotation.x=PI/2
	var badge:=cylinder(root,Vector3(0,belt*.63,-length*.512),.045,.025,mats.metal)
	badge.rotation.x=PI/2
	var plate:=Label3D.new()
	plate.text="LM • %03d" % (model+107)
	plate.font_size=28
	plate.pixel_size=.0041
	plate.position=Vector3(0,.42,length*.523)
	plate.modulate=Color(.11,.13,.17)
	root.add_child(plate)
	box(root,Vector3(0,0.27,length*0.505),Vector3(width*0.87,0.16,0.09),mats.metal)
	if id>=6:
		for side in [-1,1]:
			box(root,Vector3(side*width*0.28,base_y+0.50,length*0.39),Vector3(0.09,0.28,0.15),mats.metal)
		box(root,Vector3(0,base_y+0.68,length*0.39),Vector3(width*0.91,0.09,0.32),mats.metal)
		box(root,Vector3(0,0.19,-length*0.47),Vector3(width*1.03,0.09,0.40),mats.rubber)
	if id==4:
		for side in [-1,1]:
			box(root,Vector3(side*width*0.34,height+0.09,0.13),Vector3(0.09,0.12,cabin_len*0.80),mats.metal)
	return root

func _build_garages() -> void:
	for g in range(Vehicles.GARAGE_NAMES.size()):
		var center: Vector3=Vehicles.GARAGE_CENTERS[g]
		if g>0:
			var span: float=float(Vehicles.GARAGE_CAPACITIES[g])*4.0+1.6
			box(self,center+Vector3(0,0.08,0),Vector3(span,0.14,8.0),mats.pavement)
			box(self,center+Vector3(0,3.0,0),Vector3(span,0.24,6.6),mats.metal)
			box(self,center+Vector3(0,1.5,3.15),Vector3(span,3.0,0.23),mats.teal,true)
			for side in [-1,1]:
				box(self,center+Vector3(side*(span/2-0.2),1.5,-2.9),Vector3(0.30,3.0,0.30),mats.metal,true)
			if g==3:
				box(self,center+Vector3(0,3.35,0),Vector3(span,0.25,0.65),mats.lamp)
		var sign:=Label3D.new()
		sign.text=Vehicles.GARAGE_NAMES[g]
		sign.font_size=42
		sign.pixel_size=0.012
		sign.position=center+Vector3(0,3.8,-1.7)
		sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		sign.modulate=Color(0.6,0.95,1.0)
		sign.outline_size=8
		add_child(sign)
		garage_signs.append(sign)
	for slot in range(Vehicles.SLOT_POSITIONS.size()):
		var p: Vector3=Vehicles.SLOT_POSITIONS[slot]
		for sx in [-1,1]:
			box(self,p+Vector3(sx*1.55,0.17,0),Vector3(0.08,0.02,5.25),mats.marking)
		box(self,p+Vector3(0,0.17,2.62),Vector3(3.1,0.02,0.08),mats.marking)
		var number:=Label3D.new()
		number.text="%02d" % (slot+1)
		number.font_size=30
		number.pixel_size=0.012
		number.position=p+Vector3(0,0.20,-2.40)
		number.rotation_degrees.x=-90
		number.modulate=Color(0.9,0.91,0.81)
		add_child(number)

func update_garages(owned: Array[bool], counts: Array[int]) -> void:
	for i in range(garage_signs.size()):
		garage_signs[i].text=Vehicles.GARAGE_NAMES[i]+("\n%d / %d places" % [counts[i],Vehicles.GARAGE_CAPACITIES[i]] if owned[i] else "\nÀ vendre • %d €" % Vehicles.GARAGE_PRICES[i])
		garage_signs[i].modulate=Color(0.4,1.0,0.75) if owned[i] else Color(1.0,0.81,0.42)

func nearest_garage(p: Vector3, radius: float=5.0) -> int:
	for g in range(Vehicles.GARAGE_CENTERS.size()):
		var center: Vector3=Vehicles.GARAGE_CENTERS[g]
		if Vector2(p.x-center.x,p.z-center.z).length()<=radius:
			return g
	return -1

func _setup_sky() -> void:
	var we := WorldEnvironment.new()
	environment = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	if ResourceLoader.exists("res://textures/park.hdr"):
		sky_mat.set_shader_parameter("park_light",load("res://textures/park.hdr"))
		sky_mat.set_shader_parameter("use_park",true)
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.74,0.83,0.97)
	environment.ambient_light_sky_contribution=0.45
	environment.ambient_light_energy = 0.72
	environment.fog_enabled = true
	environment.fog_density = 0.0028
	environment.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure=1.0
	environment.adjustment_enabled=true
	environment.adjustment_contrast=1.035
	environment.adjustment_saturation=0.92
	environment.fog_light_color = Color(0.65,0.75,0.86)
	we.environment = environment
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	sun.shadow_blur=1.65
	sun.directional_shadow_split_1=.065
	sun.directional_shadow_split_2=.20
	sun.directional_shadow_split_3=.49
	sun.directional_shadow_max_distance = 110.0
	sun.light_energy = 1.15
	add_child(sun)

func particles(p: Vector3,is_rain: bool=false) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.position = p
	gp.amount = 700 if is_rain else 42
	gp.lifetime = 1.4 if is_rain else 0.65
	gp.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0,-1,0) if is_rain else Vector3(0,1,0)
	pm.spread = 5.0 if is_rain else 50.0
	pm.gravity = Vector3(0,-12,0) if is_rain else Vector3(0,-2,0)
	pm.initial_velocity_min = 6.0 if is_rain else 0.8
	pm.initial_velocity_max = 12.0 if is_rain else 2.0
	if is_rain:
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(14,3,14)
	gp.process_material = pm
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.018,0.38,0.018) if is_rain else Vector3(0.06,0.06,0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.65,0.80,0.96) if is_rain else Color(0.77,0.69,0.44)
	mesh.material = mat
	gp.draw_pass_1 = mesh
	add_child(gp)
	return gp

func update_weather(clock: float,weather: int,quality: int,position_player: Vector3) -> void:
	var angle: float=(clock-6.0)/24.0*TAU
	var daylight: float=clampf(sin(angle)*1.65+0.15,.025,1.0)
	var direction:=Vector3(cos(angle)*.82,sin(angle),-.42).normalized()
	sun.look_at_from_position(direction*35.0,Vector3.ZERO,Vector3.UP)
	var sunset:=1.0-smoothstep(.05,.42,maxf(direction.y,0))
	sun.light_color=Color(1.0,.94,.85).lerp(Color(1.0,.64,.34),sunset*.70)
	sun.light_energy=1.65*daylight*(.53 if weather==2 else 1.0)
	sun.shadow_enabled=quality>0 and daylight>0.1
	sun.directional_shadow_max_distance=[16.0,24.0,34.0][quality]
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1=.32
	environment.ambient_light_energy=.16+daylight*.58
	environment.ambient_light_color=Color(.44,.55,.78).lerp(Color(.75,.83,.97),daylight)
	environment.fog_mode=Environment.FOG_MODE_DEPTH
	environment.fog_density=1.0
	environment.fog_depth_begin=VIEW_DISTANCE[quality]*(.30 if weather==2 else .57)
	environment.fog_depth_end=VIEW_DISTANCE[quality]-.5
	environment.fog_depth_curve=1.55
	environment.fog_light_color=Color(.27,.34,.45).lerp(Color(.72,.79,.87),daylight)
	var wet: bool=weather==2
	var morning:=1.0-smoothstep(.35,2.4,absf(clock-7.1))
	optics.mist.visible=quality==2 and position_player.x<160 and (wet or morning>.02)
	optics.volume_mat.set_shader_parameter("density",.018 if wet else .012*morning)
	optics.volume_mat.set_shader_parameter("sun_dir",direction)
	optics.volume_mat.set_shader_parameter("tint",environment.fog_light_color)
	turf.set_shader_parameter("wet",1.0 if wet else 0.0)
	road_finish.set_shader_parameter("wetness",1.0 if wet else 0.0)
	road_finish.set_shader_parameter("detailed",quality==2)
	mats.asphalt.roughness=.38 if wet else 1.0
	mats.asphalt.albedo_color=Color(.73,.76,.78) if wet else Color.WHITE
	mats.pavement.roughness=.56 if wet else 1.0
	# Terrain remains visible; high-frequency grass and leaf cards scale down on low quality.
	if quality!=last_foliage_quality:
		last_foliage_quality=quality
		for batch in foliage_batches:
			batch.visible=quality>0
			batch.visibility_range_end=20.0 if quality==1 else 30.0
			batch.visibility_range_end_margin=1.5
	rain.position=position_player+Vector3(0,10,0)
	var rain_amount:=1000 if quality==2 else 500
	if rain.amount!=rain_amount:
		rain.amount=rain_amount
	rain.emitting=wet and quality>0
	if is_instance_valid(leaves):
		leaves.position=position_player+Vector3(0,2,0)
		leaves.emitting=weather==1 and quality>0
	cloud_clock+=.12
	sky_mat.set_shader_parameter("daylight",daylight)
	sky_mat.set_shader_parameter("sun_direction",direction)
	sky_mat.set_shader_parameter("cloudiness",[.20,.53,.92][weather])
	sky_mat.set_shader_parameter("cloud_quality",[0.0,.24,.68][quality])
	sky_mat.set_shader_parameter("cloud_offset",cloud_clock)
	_update_street_lighting(position_player,daylight,quality)
	optics.lighting(self,quality,wet,clampf(1.0-daylight*1.65,0,1))
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		environment.glow_enabled=quality==2
		environment.glow_intensity=.55
		environment.glow_bloom=.045
		environment.glow_hdr_threshold=1.15

func resident(pos: Vector3) -> void:
	if not locals.is_empty():
		var human:Node3D=locals[population%locals.size()].instantiate()
		human.position=pos
		human.rotation.y=-1.96+sin(population*3.1)*.35
		human.scale=Vector3.ONE*(.97+.052*sin(population*2.35))
		for surface in human.find_children("*","MeshInstance3D",true,false):
			var bounds:Vector3=surface.get_aabb().size
			if bounds.y<1.6 or bounds.y>2.05 or bounds.x>.87 or bounds.x<.34 or bounds.z<.18 or bounds.z>.68:
				human.free()
				push_error("Proportions invalides")
				return
			surface.visibility_range_end=45
			surface.lod_bias=.56
		add_child(human)
		population+=1
		return
	var n:=Node3D.new()
	n.position=pos
	add_child(n)
	var skin:=material(Color(0.69,0.47,0.32),0.9)
	var cloth:=material(Color.from_hsv(rng.randf(),0.45,0.74),0.9)
	box(n,Vector3(0,1.10,0),Vector3(0.48,0.60,0.28),cloth)
	sphere(n,Vector3(0,1.65,0),Vector3(0.36,0.4,0.35),skin)
	for x in [-0.13,0.13]:
		box(n,Vector3(x,0.44,0),Vector3(0.21,0.76,0.23),mats.metal)
	for x in [-0.31,0.31]:
		box(n,Vector3(x,1.11,0),Vector3(0.13,0.53,0.15),cloth)

func _build_streets() -> void:
	var stripes_x: Array[Transform3D]=[]
	var stripes_z: Array[Transform3D]=[]
	var crossing_x: Array[Transform3D]=[]
	var crossing_z: Array[Transform3D]=[]
	for road in ROADS:
		box(self,Vector3(0,0.036,road),Vector3(292,0.072,8.0),road_finish)
		box(self,Vector3(road,0.039,0),Vector3(8,0.078,292),road_finish)
		for index in range(-138,139,7):
			var at_intersection:=false
			for cross in ROADS:
				if absf(float(index)-float(cross))<7.0:
					at_intersection=true
			if not at_intersection:
				stripes_x.append(Transform3D(Basis.IDENTITY,Vector3(index,0.082,road)))
				stripes_z.append(Transform3D(Basis.IDENTITY,Vector3(road,0.086,index)))
		var edges: Array[float]=[-146.0]
		for cross in ROADS:
			edges.append(float(cross)-6.2)
			edges.append(float(cross)+6.2)
		edges.append(146.0)
		for k in range(0,edges.size()-1,2):
			var start: float=edges[k]
			var finish: float=edges[k+1]
			var length:=finish-start
			var center: float=(start+finish)*0.5
			for side in [-1,1]:
				box(self,Vector3(center,0.088,road+side*5.25),Vector3(length,0.17,2.2),mats.pavement)
				box(self,Vector3(road+side*5.25,0.09,center),Vector3(2.2,0.18,length),mats.pavement)
				box(self,Vector3(center,0.115,road+side*4.12),Vector3(length,0.23,0.20),mats.concrete)
				box(self,Vector3(road+side*4.12,0.115,center),Vector3(0.20,0.23,length),mats.concrete)
		for cross in ROADS:
			for side in [-1,1]:
				for stripe in range(-3,4):
					crossing_x.append(Transform3D(Basis.IDENTITY,Vector3(road+side*5.0,0.095,cross+stripe*0.9)))
					crossing_z.append(Transform3D(Basis.IDENTITY,Vector3(cross+stripe*0.9,0.095,road+side*5.0)))
	_road_batches(Vector3(2.8,0.018,0.13),mats.marking,stripes_x)
	_road_batches(Vector3(0.13,0.018,2.8),mats.marking,stripes_z)
	_road_batches(Vector3(1.8,0.018,0.48),mats.marking,crossing_x)
	_road_batches(Vector3(0.48,0.018,1.8),mats.marking,crossing_z)

# Keep bounds local. An intersection outside the view no longer submits all its decals.
func _road_batches(dims:Vector3,mat:Material,items:Array[Transform3D],reach:float=65.0) -> void:
	var cells:Dictionary={}
	for item in items:
		var cell:=Vector2i(roundi(item.origin.x/48.0),roundi(item.origin.z/48.0))
		if not cells.has(cell):
			var bucket:Array[Transform3D]=[]
			cells[cell]=bucket
		cells[cell].append(item)
	for cell in cells:
		var group:=multibox(self,dims,mat,cells[cell],reach+32.0)
		group.layers=2
		group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		road_cells+=1

func multibox(parent: Node3D,dims: Vector3,mat: Material,transforms: Array[Transform3D],max_distance: float=0.0) -> MultiMeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=dims
	mesh.material=mat
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
	var inst:=MultiMeshInstance3D.new()
	inst.multimesh=mm
	if max_distance>0.0:
		inst.visibility_range_end=max_distance
	parent.add_child(inst)
	return inst

func _build_light_pool() -> void:
	for i in range(9):
		var light:=OmniLight3D.new()
		light.omni_range=14.0
		light.omni_attenuation=1.25
		light.light_color=Color(1.0,0.79,0.51)
		light.light_energy=2.2
		light.shadow_enabled=false
		light.hide()
		add_child(light)
		street_light_pool.append(light)

func _update_street_lighting(pos: Vector3,daylight: float,quality: int) -> void:
	var selected:=street_light_positions.duplicate()
	selected.sort_custom(func(a: Vector3,b: Vector3): return a.distance_squared_to(pos)<b.distance_squared_to(pos))
	var brightness:=clampf(1.0-daylight*1.65,0,1)
	mats.lamp.emission_energy_multiplier=0.15+brightness*5.2
	mats.window_glow.emission_energy_multiplier=brightness*1.35
	mats.tail.emission_energy_multiplier=.12+brightness*3.2
	for i in range(street_light_pool.size()):
		var light: OmniLight3D=street_light_pool[i]
		var count:=3 if quality==0 else 6 if quality==1 else 9
		light.visible=i<selected.size() and i<count and brightness>0.1
		if i<selected.size():
			light.position=selected[i]
			light.light_energy=2.2*brightness

func _leaf_particles() -> GPUParticles3D:
	var gp:=GPUParticles3D.new()
	gp.amount=35
	gp.lifetime=5.0
	gp.emitting=false
	var pm:=ParticleProcessMaterial.new()
	pm.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents=Vector3(10,4,10)
	pm.direction=Vector3(1,-0.3,0.4)
	pm.spread=24.0
	pm.gravity=Vector3(0,-0.32,0)
	pm.initial_velocity_min=0.25
	pm.initial_velocity_max=1.8
	pm.angular_velocity_min=-48
	pm.angular_velocity_max=70
	gp.process_material=pm
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(0.09,0.06)
	var mat:=material(Color(0.46,0.35,0.12),0.87)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material=mat
	gp.draw_pass_1=mesh
	add_child(gp)
	return gp

func _loft(parent: Node3D,sections: Array,mat: Material) -> void:
	# Interpolate longitudinal profiles while keeping wheelbase and endpoints fixed.
	var rings: Array=[]
	var profiles: Array[Vector4]=[]
	for i in range(sections.size()-1):
		var a0: Vector4=sections[maxi(i-1,0)]
		var a1: Vector4=sections[i]
		var a2: Vector4=sections[i+1]
		var a3: Vector4=sections[mini(i+2,sections.size()-1)]
		for step in range(4):
			var t:=float(step)*.25
			var q: Vector4=a1+((a2-a0)*t+(a0*2.0-a1*5.0+a2*4.0-a3)*t*t+(a1*3.0-a0-a2*3.0+a3)*t*t*t)*.5
			q.x=lerpf(a1.x,a2.x,t)
			q.w=maxf(q.z+.01,q.w)
			profiles.append(q)
	profiles.append(sections.back())
	for section in profiles:
		var w: float=section.y
		var low: float=section.z
		var top: float=section.w
		var z: float=section.x
		var edge: float=minf(.115,(top-low)*.25)
		rings.append([Vector3(-w*.72,low,z),Vector3(-w*.96,low+edge,z),
			Vector3(-w,top-edge,z),Vector3(-w*.78,top,z),Vector3(w*.78,top,z),
			Vector3(w,top-edge,z),Vector3(w*.96,low+edge,z),Vector3(w*.72,low,z)])
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(rings.size()-1):
		for k in range(8):
			var next: int=(k+1)%8
			var a: Vector3=rings[j][k]
			var b: Vector3=rings[j+1][k]
			var c: Vector3=rings[j][next]
			var d: Vector3=rings[j+1][next]
			for v in [a,c,b,c,d,b]:
				st.add_vertex(v)
	for end in [0,rings.size()-1]:
		for i in range(1,7):
			var verts: Array=[rings[end][0],rings[end][i+1],rings[end][i]] if end==0 else [rings[end][0],rings[end][i],rings[end][i+1]]
			for v in verts:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var node:=MeshInstance3D.new()
	node.mesh=st.commit()
	node.material_override=mat
	parent.add_child(node)

func capsule_part(parent: Node3D,p: Vector3,r: float,h: float,scale_xyz: Vector3,mat: Material) -> MeshInstance3D:
	var mesh:=CapsuleMesh.new()
	mesh.radius=r
	mesh.height=maxf(h,r*2)
	mesh.radial_segments=16
	mesh.rings=8
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=p
	node.scale=scale_xyz
	node.material_override=mat
	parent.add_child(node)
	return node

func _road_details() -> void:
	var studs: Array[Transform3D]=[]
	var grates: Array[Transform3D]=[]
	for road in ROADS:
		for i in range(-23,24):
			var along:=float(i)*6.0
			var crossing:=false
			for r in ROADS:
				if absf(along-r)<6: crossing=true
			if crossing: continue
			for side in [-1,1]:
				var edge: float=road+side*3.58
				studs.append(Transform3D(Basis.IDENTITY,Vector3(along,.091,edge)))
				studs.append(Transform3D(Basis.IDENTITY,Vector3(edge,.091,along)))
				if i%4==0:
					for k in range(6):
						var u:=along+float(k)*.085
						grates.append(Transform3D(Basis.IDENTITY,Vector3(u,.078,edge)))
						grates.append(Transform3D(Basis(Vector3.UP,PI/2),Vector3(edge,.078,u)))
	_road_batches(Vector3(.105,.026,.105),mats.marking,studs,25)
	_road_batches(Vector3(.052,.009,.38),mats.rubber,grates,22)

func _ensure_leaves() -> void:
	if not is_instance_valid(leaf_card_mesh):
		leaf_card_mesh=QuadMesh.new()
		leaf_card_mesh.size=Vector2(.40,.27)
		var leaf_mat:=ShaderMaterial.new()
		leaf_mat.shader=preload("res://shaders/leaf.gdshader")
		leaf_mat.set_shader_parameter("pattern",load("res://textures/veins.png"))
		leaf_mat.set_shader_parameter("leaf_diff",load("res://textures/leaves_diff.png"))
		leaf_mat.set_shader_parameter("leaf_normal",load("res://textures/leaves_nor_gl.png"))
		leaf_card_mesh.material=leaf_mat

func shrub(parent:Node3D,p:Vector3,size_factor:float) -> void:
	_ensure_leaves()
	var root:=Node3D.new()
	root.position=p
	root.scale=Vector3.ONE*size_factor
	parent.add_child(root)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=leaf_card_mesh
	mm.instance_count=96
	for i in range(3):
		var center:=Vector3(float(i-1)*.34,shrub_rng.randf_range(.17,.24),0)
		var bush:=sphere(root,center,Vector3(.57,.48,.51),mats.canopy)
		bush.visibility_range_end=43
		for j in range(32):
			var angle:=shrub_rng.randf()*TAU
			var y:=shrub_rng.randf_range(-.46,1.0)
			var radius:=sqrt(1.0-y*y)
			var pos:=center+Vector3(cos(angle)*radius*.283,y*.25,sin(angle)*radius*.257)
			var basis:=Basis.from_euler(Vector3(shrub_rng.randf()*PI,angle,shrub_rng.randf()*PI))
			mm.set_instance_transform(i*32+j,Transform3D(basis.scaled(Vector3.ONE*shrub_rng.randf_range(.26,.46)),pos))
	var foliage:=MultiMeshInstance3D.new()
	foliage.multimesh=mm
	foliage.visibility_range_end=34
	foliage.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(foliage)
	foliage_batches.append(foliage)

func _meadow() -> void:
	if not ResourceLoader.exists("res://meadow/grass.gltf"): return
	var asset:PackedScene=load("res://meadow/grass.gltf")
	var sample:=asset.instantiate()
	var clusters:=0
	for child in sample.find_children("*","MeshInstance3D",true,false):
		var src:=child as MeshInstance3D
		if src.mesh==null or clusters>=2: continue
		var bounds:=src.mesh.get_aabb()
		var height:=maxf(.001,bounds.size.y)
		for zone in range(4):
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.mesh=src.mesh
			mm.instance_count=12 if zone<2 else 24
			for i in range(mm.instance_count):
				var side:=1.0 if i%2==0 else -1.0
				var p:=Vector3(6.92 if zone==0 else -6.92,0,9.0+float(i)*1.46)
				if zone==2: p=Vector3(74+side*(2.5+float(i%7)*.54),0,-60.8+float(i%13)*.32)
				if zone==3: p=Vector3(73+side*7.5,0,66.0+float(i%24)*.61)
				var scale_value:float=(.19+.13*absf(sin(i*1.41)))/height
				var basis:=Basis(Vector3.UP,i*2.4).scaled(Vector3.ONE*scale_value)
				var base_point:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
				mm.set_instance_transform(i,Transform3D(basis,p-basis*base_point))
			var group:=MultiMeshInstance3D.new()
			group.multimesh=mm
			group.visibility_range_end=34
			group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(group)
			foliage_batches.append(group)
		clusters+=1
	sample.free()
	print("GRASS_INSTANCES_OK ",clusters*72)

