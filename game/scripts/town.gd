extends Node3D
const Vehicles = preload("res://scripts/vehicles.gd")
# Ville originale construite à partir de volumes, de matériaux et d'une graine fixe.
var mats: Dictionary = {}
var rng := RandomNumberGenerator.new()
var sun: DirectionalLight3D
var environment: Environment
var sky_mat: ShaderMaterial
var rain: GPUParticles3D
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
	_make_materials()
	_setup_sky()
	box(self,Vector3(0,-0.5,0),Vector3(156,1,156),mats.grass,true)
	for z in [-42.0,0.0,42.0]:
		box(self,Vector3(0,0.035,z),Vector3(146,0.07,8),mats.asphalt)
		for x in range(-70,71,7):
			if abs(x) > 5 and abs(x-42) > 5 and abs(x+42) > 5:
				box(self,Vector3(x,0.08,z),Vector3(2.6,0.025,0.12),mats.marking)
		for side in [-1,1]:
			box(self,Vector3(0,0.10,z+side*5.2),Vector3(146,0.19,2.1),mats.pavement)
	for x in [-42.0,0.0,42.0]:
		box(self,Vector3(x,0.041,0),Vector3(8,0.082,146),mats.asphalt)
		for z in range(-70,71,7):
			if abs(z) > 5 and abs(z-42) > 5 and abs(z+42) > 5:
				box(self,Vector3(x,0.095,z),Vector3(0.13,0.025,2.6),mats.marking)
		for side in [-1,1]:
			box(self,Vector3(x+side*5.2,0.105,0),Vector3(2.1,0.19,146),mats.pavement)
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
	marker("Dépôt de livraison",delivery_target,Color(0.64,1,0.44))
	for p in [Vector3(-12,0,5),Vector3(12,0,35),Vector3(-36,0,-5),Vector3(36,0,5),Vector3(-12,0,-35)]:
		lamp(p)
	# Bordures invisibles pour rester dans la carte.
	for s in [-1,1]:
		var b := box(self,Vector3(s*76,1,0),Vector3(1,2,152),mats.grass,true)
		b.hide()
		b = box(self,Vector3(0,1,s*76),Vector3(152,2,1),mats.grass,true)
		b.hide()
	rain = particles(Vector3(0,11,0),true)

func _make_materials() -> void:
	mats = {
		"grass": material(Color(0.37,0.55,0.28),0.96,0,true),
		"long_grass": material(Color(0.25,0.46,0.12),0.98,0,true),
		"asphalt": material(Color(0.16,0.19,0.22),0.92,0,true),
		"pavement": material(Color(0.67,0.69,0.66),0.94,0,true),
		"marking": material(Color(0.95,0.93,0.79),0.7),
		"cream": material(Color(0.86,0.81,0.69),0.84,0,true),
		"brick": material(Color(0.60,0.36,0.25),0.88,0,true),
		"teal": material(Color(0.27,0.48,0.52),0.56),
		"roof": material(Color(0.29,0.24,0.22),0.86,0,true),
		"wood": material(Color(0.48,0.29,0.13),0.76,0,true),
		"glass": material(Color(0.24,0.43,0.58),0.20,0.38),
		"frame": material(Color(0.91,0.91,0.84),0.68),
		"leaf": material(Color(0.22,0.43,0.20),0.95),
		"leaf2": material(Color(0.31,0.52,0.24),0.95),
		"metal": material(Color(0.31,0.35,0.38),0.30,0.65),
		"rubber": material(Color(0.04,0.05,0.06),0.92),
		"cardboard": material(Color(0.72,0.54,0.32),0.95),
		"lamp": material(Color(1.0,0.82,0.49),0.4)
	}
	mats.lamp.emission_enabled = true
	mats.lamp.emission = Color(1.0,0.73,0.35)
	mats.lamp.emission_energy_multiplier = 0.6

func material(col: Color, roughness: float, metallic: float=0.0, textured: bool=false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if textured:
		var noise := FastNoiseLite.new()
		noise.seed = 22
		noise.frequency = 0.15
		var tex := NoiseTexture2D.new()
		tex.width = 128
		tex.height = 128
		tex.seamless = true
		tex.noise = noise
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([Color(0.65,0.65,0.65),Color.WHITE])
		tex.color_ramp = ramp
		m.albedo_texture = tex
		var normals := NoiseTexture2D.new()
		normals.width = 128
		normals.height = 128
		normals.noise = noise
		normals.seamless = true
		normals.as_normal_map = true
		normals.bump_strength = 2.2
		m.normal_enabled = true
		m.normal_texture = normals
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.65,0.65,0.65)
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
	var shape := BoxMesh.new()
	shape.size = dims
	v.mesh = shape
	v.material_override = mat
	v.position = Vector3.ZERO if solid else p
	root.add_child(v)
	return v

func sphere(parent: Node3D,p: Vector3, size: Vector3,mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	m.mesh = mesh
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

func house(p: Vector3, rot: float, tall: bool) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = rot
	add_child(n)
	var height := 4.8 if tall else 3.1
	box(n,Vector3(0,height/2,0),Vector3(6.6,height,6),mats.cream if rng.randf()>0.4 else mats.brick,true)
	box(n,Vector3(0,0.15,3.8),Vector3(2.0,0.25,1.6),mats.pavement)
	box(n,Vector3(0,1.03,3.03),Vector3(1.08,2.06,0.10),mats.wood)
	for x in [-2.0,2.0]:
		window(n,Vector3(x,1.65,3.04),1.25,1.25)
		window(n,Vector3(x,1.65,-3.04),1.25,1.25)
		if tall:
			window(n,Vector3(x,3.65,3.04),1.25,1.1)
	# Toit triangulaire modélisé en deux pans.
	for s in [-1,1]:
		var roof := box(n,Vector3(s*1.76,height+0.65,0),Vector3(3.9,0.22,6.6),mats.roof)
		roof.rotation.z = -s*0.34
	box(n,Vector3(1.9,height+1.0,-1.7),Vector3(0.65,1.25,0.65),mats.brick)
	box(n,Vector3(0,0.04,4.35),Vector3(2.0,0.07,2.3),mats.pavement)

func window(n: Node3D,p: Vector3,w: float,h: float) -> void:
	box(n,p,Vector3(w+0.16,h+0.16,0.12),mats.frame)
	box(n,p+Vector3(0,0,0.075 if p.z>0 else -0.075),Vector3(w,h,0.08),mats.glass)
	box(n,p+Vector3(0,0,0.14 if p.z>0 else -0.14),Vector3(0.065,h,0.06),mats.frame)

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
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 70
	sign.pixel_size = 0.013
	sign.position = Vector3(0,3.0,3.16)
	sign.modulate = Color.WHITE
	n.add_child(sign)

func tree(p: Vector3) -> void:
	cylinder(self,p+Vector3(0,1.15,0),0.22,2.3,mats.wood)
	sphere(self,p+Vector3(0,3.1,0),Vector3(2.8,3.2,2.8),mats.leaf)
	sphere(self,p+Vector3(0.9,2.8,0.2),Vector3(1.9,2.1,1.9),mats.leaf2)
	sphere(self,p+Vector3(-0.65,3.5,0.25),Vector3(1.9,2.1,1.9),mats.leaf2)

func lamp(p: Vector3) -> void:
	cylinder(self,p+Vector3(0,1.8,0),0.09,3.6,mats.metal)
	box(self,p+Vector3(0.45,3.5,0),Vector3(0.9,0.12,0.25),mats.metal)
	box(self,p+Vector3(0.75,3.43,0),Vector3(0.3,0.1,0.25),mats.lamp)

func marker(title: String,p: Vector3,col: Color) -> void:
	var label := Label3D.new()
	label.position = p+Vector3(0,2.75,0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.text = title
	label.font_size = 42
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
	var paint := material(col,0.20,0.64)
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
	box(root,Vector3(0,base_y,0),Vector3(width,body_height,length),paint)
	box(root,Vector3(0,base_y+0.12,-length*0.36),Vector3(width*0.95,body_height*0.55,length*0.27),paint)
	var cabin_len: float=length*(0.62 if id==4 else 0.48 if id<6 else 0.40)
	var cabin_y: float=base_y+body_height*0.50+(height-base_y-body_height*0.50)*0.43
	var cabin_h: float=maxf(0.25,height-base_y-body_height*0.50)
	box(root,Vector3(0,cabin_y,length*0.045),Vector3(width*0.84,cabin_h,cabin_len),mats.glass)
	box(root,Vector3(0,height-0.045,length*0.045),Vector3(width*0.85,0.09,cabin_len*0.81),paint)
	for side in [-1,1]:
		var x: float=side*width*0.51
		box(root,Vector3(x,base_y+0.53,0),Vector3(0.12,0.12,0.35),paint)
		for z in [-length*0.32,length*0.32]:
			var w:=cylinder(root,Vector3(x,wheel,z),wheel,0.29,mats.rubber)
			w.rotation.z=PI/2
			var rim:=cylinder(root,Vector3(x+side*0.16,wheel,z),wheel*0.64,0.045,mats.metal)
			rim.rotation.z=PI/2
			var cap:=cylinder(root,Vector3(x+side*0.19,wheel,z),wheel*0.21,0.045,mats.rubber)
			cap.rotation.z=PI/2
		box(root,Vector3(x*0.66,base_y+0.16,-length*0.506),Vector3(width*0.25,0.13,0.065),mats.lamp)
		box(root,Vector3(x*0.70,base_y+0.18,length*0.506),Vector3(width*0.23,0.12,0.065),material(Color(0.82,0.045,0.035),0.29))
		box(root,Vector3(x*0.83,0.23,length*0.507),Vector3(0.22,0.13,0.10),mats.metal)
	box(root,Vector3(0,0.30,-length*0.505),Vector3(width*0.83,0.21,0.09),mats.rubber)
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
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.68,0.80,0.95)
	environment.ambient_light_energy = 0.72
	environment.reflected_light_source = Environment.REFLECTED_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_density = 0.005
	environment.fog_light_color = Color(0.65,0.75,0.86)
	we.environment = environment
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-35,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	sun.light_energy = 1.15
	add_child(sun)

func particles(p: Vector3,is_rain: bool=false) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.position = p
	gp.amount = 400 if is_rain else 24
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

func update_weather(clock: float, weather: int, quality: int, position_player: Vector3) -> void:
	var angle := (clock-6.0)/24.0*TAU
	var daylight := clampf(sin(angle)*1.8+0.15,0.04,1.0)
	var direction := Vector3(cos(angle)*0.82,sin(angle),-0.42).normalized()
	sun.rotation_degrees = Vector3(-clampf(sin(angle)*68.0,5.0,68.0),-clock*15.0,0)
	sun.light_energy = 1.25*daylight*(0.6 if weather==2 else 1.0)
	sun.shadow_enabled = quality>0
	environment.ambient_light_energy = 0.23+daylight*0.52
	environment.fog_density = 0.013 if weather==2 else 0.004
	sky_mat.set_shader_parameter("daylight",daylight)
	sky_mat.set_shader_parameter("sun_direction",direction)
	sky_mat.set_shader_parameter("cloudiness",[0.18,0.55,0.93][weather])
	sky_mat.set_shader_parameter("cloud_quality",[0.0,0.5,1.0][quality])
	rain.position = position_player+Vector3(0,10,0)
	rain.emitting = weather==2 and quality>0

func resident(pos: Vector3) -> void:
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
