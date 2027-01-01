extends RefCounted
# Original compact districts: housing, offices, shopfronts and a landscaped park.
var rng:=RandomNumberGenerator.new()

func build(t) -> void:
	rng.seed=180927
	for side in [-1,1]:
		for z in [-127.0,-114.0,-79.0,-65.0,-24.0,-12.0,18.0,31.0,65.0,79.0,115.0,128.0]:
			t.house(Vector3(side*111.0,0,z),-PI/2 if side==1 else PI/2,rng.randf()>0.45)
			if z not in [-127.0,128.0]:
				t.tree(Vector3(side*126.0,0,z+2))
		for x in [-78.0,-65.0,-30.0,-17.0,17.0,30.0,65.0,78.0]:
			t.house(Vector3(x,0,side*111.0),PI if side==-1 else 0,rng.randf()>0.6)
			t.tree(Vector3(x+3.0,0,side*127.0))
	office(t,Vector3(74,0,-69),Vector3(13,17,13),5)
	office(t,Vector3(74,0,-18),Vector3(14,24,15),7)
	office(t,Vector3(-73,0,-69),Vector3(16,19,14),6)
	office(t,Vector3(-75,0,67),Vector3(13,15,12),4)
	office(t,Vector3(24,0,-77),Vector3(14,13,12),4)
	office(t,Vector3(-23,0,-77),Vector3(12,21,11),6)
	t.commercial(Vector3(74,0,20),-PI/2,"MARCHÉ DU RIVAGE",t.mats.cream)
	t.commercial(Vector3(-74,0,18),PI/2,"CAFÉ DES JARDINS",t.mats.brick)
	t.commercial(Vector3(24,0,77),PI,"ATELIER RIVAGE",t.mats.teal)
	parking_lot(t,Vector3(75,0,32),3)
	parking_lot(t,Vector3(-74,0,31),3)
	park(t,Vector3(73,0,73))
	park(t,Vector3(-72,0,-25),false)
	for road in [-96.0,-42.0,0.0,42.0,96.0]:
		for v in [-129.0,-78.0,-23.0,23.0,78.0,129.0]:
			t.lamp(Vector3(v,0,road+6.3))
		for v in [-123.0,-73.0,-24.0,24.0,73.0,123.0]:
			t.lamp(Vector3(road-6.3,0,v))
	for z in [-130,-110,-85,86,111,130]:
		for x in [-132,132]:
			t.tree(Vector3(x,0,z))
	_hills(t)
	for side in [-1,1]:
		grass_patch(t,Vector3(74+side*4.8,0,-58.7),Vector2(4,4),125)
		for z in [-21,16,28,69]:
			grass_patch(t,Vector3(side*6.92,0,z),Vector2(1.26,9),90)
		for j in range(6):
			t.shrub(t,Vector3(73+side*13.8,.05,69+j*1.34),1.32)
	# Detail batches only near places where the player can visually appreciate them.
	grass_patch(t,Vector3(73,0,73),Vector2(23,23),320)
	grass_patch(t,Vector3(-72,0,-25),Vector2(20,18),240)
	for p in [Vector3(-29,0,19),Vector3(31,0,27),Vector3(-31,0,-29),Vector3(30,0,-31),Vector3(-120,0,69),Vector3(120,0,-65)]:
		grass_patch(t,p,Vector2(9,8),110)

func office(t,p: Vector3,dims: Vector3,floors: int) -> void:
	var n:=Node3D.new()
	n.position=p
	t.add_child(n)
	var floor_h:=dims.y/float(floors)
	var cladding: Material=t.mats.brick if floors==4 else t.mats.cream if floors==5 else t.mats.concrete
	t.box(n,Vector3(0,dims.y/2,0),dims,cladding,true)
	t.box(n,Vector3(0,0.25,0),Vector3(dims.x+1.6,0.5,dims.z+1.6),t.mats.pavement)
	t.box(n,Vector3(0,dims.y+0.18,0),Vector3(dims.x+0.36,0.36,dims.z+0.36),t.mats.metal)
	t.box(n,Vector3(0,dims.y+0.68,0),Vector3(3.0,1.0,3.8),t.mats.concrete)
	var front_glass: Array[Transform3D]=[]
	var back_glass: Array[Transform3D]=[]
	var side_glass: Array[Transform3D]=[]
	var side_glow: Array[Transform3D]=[]
	var cols:=floori(dims.x/2.1)
	var rows:=floori(dims.z/2.1)
	for level in range(floors):
		var y: float=float(level)*floor_h+floor_h*0.55
		for i in range(cols):
			var x: float=(float(i)-float(cols-1)/2.0)*2.1
			for side in [-1,1]:
				var tr:=Transform3D(Basis.IDENTITY,Vector3(x,y,side*(dims.z/2+0.035)))
				if rng.randf()<0.15: back_glass.append(tr)
				else: front_glass.append(tr)
		for j in range(rows):
			var z: float=(float(j)-float(rows-1)/2.0)*2.1
			for side in [-1,1]:
				var tr:=Transform3D(Basis.IDENTITY,Vector3(side*(dims.x/2+0.035),y,z))
				if rng.randf()<0.13: side_glow.append(tr)
				else: side_glass.append(tr)
		if level>0:
			t.box(n,Vector3(0,level*floor_h,0),Vector3(dims.x+0.13,0.1,dims.z+0.13),t.mats.frame)
	t.multibox(n,Vector3(1.70,floor_h*0.65,0.11),t.mats.glazing,front_glass)
	t.multibox(n,Vector3(1.70,floor_h*0.65,0.11),t.mats.window_glow,back_glass)
	t.multibox(n,Vector3(0.11,floor_h*0.65,1.70),t.mats.glazing,side_glass)
	t.multibox(n,Vector3(0.11,floor_h*0.65,1.70),t.mats.window_glow,side_glow)
	# Recessed window bays, sills, fins, rooftop ventilation and balcony rails.
	var fins:Array[Transform3D]=[]
	var ledges:Array[Transform3D]=[]
	var rails:Array[Transform3D]=[]
	var decks:Array[Transform3D]=[]
	var posts:Array[Transform3D]=[]
	for side in [-1,1]:
		for i in range(cols+1):
			var x:float=(float(i)-cols*.5)*2.1
			fins.append(Transform3D(Basis.IDENTITY,Vector3(x,dims.y*.5,side*(dims.z*.5+.12))))
		for j in range(rows+1):
			var z:float=(float(j)-rows*.5)*2.1
			fins.append(Transform3D(Basis(Vector3.UP,PI*.5),Vector3(side*(dims.x*.5+.12),dims.y*.5,z)))
		for level in range(floors):
			var y:float=level*floor_h+.204*floor_h
			for i in range(cols):
				var x:float=(i-(cols-1)*.5)*2.1
				ledges.append(Transform3D(Basis.IDENTITY,Vector3(x,y,side*(dims.z*.5+.15))))
			if level>0 and floors<=6:
				var x:float=side*2.1
				var z:float=side*(dims.z*.5+1.24)
				decks.append(Transform3D(Basis.IDENTITY,Vector3(x,y-.07,z-side*.54)))
				for h in [.32,.62,.94]:
					rails.append(Transform3D(Basis.IDENTITY,Vector3(x,y+h,z)))
				for k in range(6):
					posts.append(Transform3D(Basis.IDENTITY,Vector3(x-1.98+.792*k,y+.47,z)))
	t.multibox(n,Vector3(.115,dims.y,.31),t.mats.metal,fins,130)
	t.multibox(n,Vector3(1.86,.079,.35),t.mats.frame,ledges,85)
	if not decks.is_empty():
		t.multibox(n,Vector3(4.14,.16,1.44),t.mats.concrete,decks,120)
		t.multibox(n,Vector3(4.03,.047,.05),t.mats.metal,rails,85)
		t.multibox(n,Vector3(.056,.96,.056),t.mats.metal,posts,85)
	for side in [-1,1]:
		t.box(n,Vector3(side*3.3,dims.y+.6,-1.7),Vector3(1.6,.88,2.1),t.mats.metal)
		t.cylinder(n,Vector3(side*3.3,dims.y+1.09,-1.7),.58,.14,t.mats.rubber)
		for j in range(3):
			t.shrub(n,Vector3(side*(3.25+j*1.13),.04,dims.z*.5+1.18),1.25)
	t.box(n,Vector3(0,1.13,dims.z/2+0.13),Vector3(2.4,2.25,0.15),t.mats.glass)
	t.box(n,Vector3(0,2.48,dims.z/2+1.0),Vector3(3.8,0.20,2.1),t.mats.metal)
	# Detail the entrance and keep small fittings local to the street.
	for side in [-1,1]:
		var frame_x:float=side*1.24
		t.box(n,Vector3(frame_x,1.14,dims.z*.5+.26),Vector3(.09,2.29,.17),t.mats.metal)
		t.box(n,Vector3(side*.14,1.05,dims.z*.5+.28),Vector3(.033,.61,.039),t.mats.frame).visibility_range_end=32
		t.box(n,Vector3(side*1.19,2.35,dims.z*.5+1.15),Vector3(.72,.04,.12),t.mats.lamp).visibility_range_end=58
	t.box(n,Vector3(0,1.14,dims.z*.5+.24),Vector3(.05,2.27,.05),t.mats.metal)
	for j in range(3):
		t.box(n,Vector3(0,.35-.11*j,dims.z*.5+1.18+.36*j),Vector3(3.13,.14,.41),t.mats.concrete)
	for x in [-1.6,1.6]:
		t.cylinder(n,Vector3(x,1.2,dims.z/2+1.75),0.075,2.4,t.mats.metal)

func parking_lot(t,p: Vector3,count: int) -> void:
	t.box(t,p+Vector3(0,0.07,0),Vector3(count*4+1,0.14,7.0),t.mats.asphalt)
	for i in range(count):
		var x: float=(i-float(count-1)*0.5)*4.0
		for edge in [-1,1]:
			t.box(t,p+Vector3(x+edge*1.65,0.15,0),Vector3(0.08,0.018,5.6),t.mats.marking)
		if i<2:
			var car: Node3D=t.car_model(Color(0.45+0.12*i,0.48,0.50),i+2)
			car.position=p+Vector3(x,0.15,0)
			t.add_child(car)

func park(t,p: Vector3,pond: bool=true) -> void:
	t.box(t,p+Vector3(0,0.022,0),Vector3(31,0.044,30),t.turf)
	for side in [-1,1]:
		t.box(t,p+Vector3(side*12.0,0.08,0),Vector3(1.6,0.13,28),t.mats.pavement)
		t.box(t,p+Vector3(0,0.08,side*12.0),Vector3(26,0.13,1.6),t.mats.pavement)
	for i in range(10):
		var angle:=float(i)*TAU/10
		t.tree(p+Vector3(cos(angle)*10.0,0,sin(angle)*10.0))
	for side in [-1,1]:
		bench(t,p+Vector3(side*7,0,8),0.0)
		bench(t,p+Vector3(side*7,0,-8),PI)
	if pond:
		t.box(t,p+Vector3(0,0.09,0),Vector3(12.8,0.18,8.8),t.mats.concrete)
		var water:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2(12,8)
		water.mesh=plane
		water.layers=2
		t.pond=water
		var m:=ShaderMaterial.new()
		m.shader=preload("res://shaders/pond.gdshader")
		water.material_override=m
		water.position=p+Vector3(0,0.205,0)
		t.add_child(water)
		for i in range(12):
			var a:=i*TAU/12
			var rock: MeshInstance3D=t.sphere(t,p+Vector3(cos(a)*6.13,0.18,sin(a)*4.15),Vector3(0.65,0.4,0.57),t.mats.concrete)
			rock.rotation.y=a

func bench(t,p: Vector3,yaw: float) -> void:
	var n:=Node3D.new()
	n.position=p
	n.rotation.y=yaw
	t.add_child(n)
	for side in [-1,1]:
		t.box(n,Vector3(side*.72,0.25,0),Vector3(.12,.5,.5),t.mats.metal)
	for i in range(4):
		t.box(n,Vector3(0,0.52,-0.23+i*.15),Vector3(1.85,.075,.13),t.mats.wood)
	for i in range(3):
		t.box(n,Vector3(0,.68+i*.16,.28),Vector3(1.85,.13,.06),t.mats.wood)
	t.box(n,Vector3(-.72,.80,.25),Vector3(.08,.58,.08),t.mats.metal)
	t.box(n,Vector3(.72,.80,.25),Vector3(.08,.58,.08),t.mats.metal)

func grass_patch(t,p: Vector3,area: Vector2,count: int) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in range(7):
		var angle:=float(blade)*2.39996
		var h:=.14+.112*absf(sin(angle*3.3))
		var origin:=Vector3(.033*blade,0,0).rotated(Vector3.UP,angle)
		var width:=Vector3(.018,0,0).rotated(Vector3.UP,angle)
		var bend:=Vector3(0,0,.095).rotated(Vector3.UP,angle)
		var mid:=origin+Vector3.UP*h*.58+bend*.23
		var tip:=origin+Vector3.UP*h+bend
		var a:=origin-width
		var b:=origin+width
		var c:=mid-width*.57
		var d:=mid+width*.57
		var points:=[a,b,c,d,tip]
		var coords:=[Vector2.ZERO,Vector2.RIGHT,Vector2(0,.58),Vector2(1,.58),Vector2(.5,1)]
		for index in [0,1,2,1,3,2,2,3,4]:
			st.set_uv(coords[index])
			st.add_vertex(points[index])
	st.generate_normals()
	var mesh:=st.commit()
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/grass.gdshader")
	material.set_shader_parameter("pattern",load("res://textures/veins.png"))
	mesh.surface_set_material(0,material)
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=count*4
	for i in range(mm.instance_count):
		var scale_value:=rng.randf_range(.65,1.35)
		var pos:=p+Vector3(rng.randf_range(-area.x/2,area.x/2),.0,rng.randf_range(-area.y/2,area.y/2))
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale_value),pos))
	var inst:=MultiMeshInstance3D.new()
	inst.multimesh=mm
	inst.visibility_range_end=38
	inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(inst)
	t.foliage_batches.append(inst)

func _hills(t) -> void:
	var noise:=FastNoiseLite.new()
	noise.seed=81318
	noise.frequency=0.018
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step_size:=12.0
	for ix in range(-23,23):
		for iz in range(-23,23):
			var x:=float(ix)*step_size
			var z:=float(iz)*step_size
			if maxf(absf(x),absf(z))<139.0:
				continue
			var a:=_hill_pos(x,z,noise)
			var b:=_hill_pos(x+step_size,z,noise)
			var c:=_hill_pos(x,z+step_size,noise)
			var d:=_hill_pos(x+step_size,z+step_size,noise)
			for v in [a,c,b,b,c,d]:
				st.add_vertex(v)
	st.generate_normals()
	var m:=MeshInstance3D.new()
	m.mesh=st.commit()
	m.material_override=t.mats.grass
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(m)

func _hill_pos(x: float,z: float,noise: FastNoiseLite) -> Vector3:
	var border:=clampf((maxf(absf(x),absf(z))-147.0)/90.0,0,1)
	var y: float=-0.16+border*(8.0+noise.get_noise_2d(x,z)*21.0)
	return Vector3(x,y,z)

func infill(t)->void:
	# Leave mission access, pedestrian strips, vehicle bays and roads clear.
	var excluded:Array[Rect2]=[]
	for shape in t.find_children("*","CollisionShape3D",true,false):
		if not shape.shape is BoxShape3D or shape.shape.size.y<1.5:continue
		var dims:Vector3=shape.shape.size
		var aabb:AABB=shape.global_transform*AABB(-dims*.5,dims)
		excluded.append(Rect2(aabb.position.x,aabb.position.z,aabb.size.x,aabb.size.z).grow(1.6))
	for job in t.jobs:
		for p in [job.pos,job.get("drop",job.pos)]:
			excluded.append(Rect2(p.x-5,p.z-5,10,10))
	for point in t.get_meta("tree_points"): excluded.append(Rect2(point.x-1,point.z-1,2,2))
	excluded.append(Rect2(55,55,36,36))
	excluded.append(Rect2(-90,-43,36,36))
	var added:=0
	var blocks:=0
	for side in [-1,1]:
		for z in [-115,-76,-59,-23,-10,14,30,57,79,111]:
			var x:float=side*137.0
			var plot:=Rect2(x-6,z-6,12,12)
			if not clear_plot(plot,excluded):continue
			office(t,Vector3(x,0,z),Vector3(10,14+blocks%4*3,10),4+blocks%4)
			excluded.append(plot.grow(2))
			blocks+=1
		for x in [-118,-86,-63,-51,-32,-14,12,29,53,68,85,110]:
			var z:float=side*138.0
			var plot:=Rect2(x-4,z-4,8,8)
			if not clear_plot(plot,excluded):continue
			t.house(Vector3(x,0,z),PI if side>0 else 0,added%3!=0)
			excluded.append(plot.grow(1))
			added+=1
		for x in [-84,-55,-28,-12,12,28,55,84]:
			for depth in [52,81]:
				var z:float=side*depth
				var plot:=Rect2(x-4,z-4,8,8)
				if not clear_plot(plot,excluded):continue
				t.house(Vector3(x,0,z),PI if side>0 else 0,added%2==0)
				excluded.append(plot.grow(1))
				added+=1
	print("INFILL_OK houses ",added," towers ",blocks)

func clear_plot(plot:Rect2,excluded:Array[Rect2])->bool:
	for r in excluded:
		if plot.intersects(r):return false
	return true
