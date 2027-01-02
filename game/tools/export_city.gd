extends SceneTree
# Export the assembled scene, including baked transforms of the procedural batches.
var game
var out:FileAccess
var written:Dictionary={}
var folder:String
var catalogue:Array=[]
var instances:=0

func _initialize()->void:
	call_deferred("_export")

func _export()->void:
	folder=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(folder)
	game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.econ.day=1
	await process_frame
	write_set(game.town,"Ville","Rivage",Vector3.ZERO)
	for i in range(game.Vehicles.NAMES.size()):
		var vehicle:Node3D=game.town.car_model(game.Vehicles.PAINTS[i],i)
		game.add_child(vehicle)
		write_set(vehicle,"Auto%02d"%i,game.Vehicles.NAMES[i],Vector3.ZERO)
		vehicle.free()
	var u=game.underground
	for i in range(u.STOPS.size()):
		if not u.housing(i):continue
		u.site=i
		u.build_room()
		write_set(u.room,"Logement%03d"%i,u.NAMES[i],u.STOPS[i])
		u.props.clear()
		u.room.free()
	u.site=-1
	var index:=FileAccess.open(folder+"/Index.json",FileAccess.WRITE)
	index.store_string(JSON.stringify({"sets":catalogue},"  "))
	index.close()
	print("RIVAGE_SETS ",catalogue.size()," parts ",instances)
	if catalogue.size()!=106 or instances<8000:
		quit(1)
		return
	quit(0)

func write_set(parent:Node3D,key:String,title:String,door:Vector3)->void:
	written.clear()
	out=FileAccess.open(folder+"/"+key+".bytes",FileAccess.WRITE)
	out.store_32(2903)
	var before:=instances
	var base:=parent.global_transform.affine_inverse()
	for node in parent.find_children("*","MeshInstance3D",true,false):
		var obj:=node as MeshInstance3D
		if not obj.is_visible_in_tree() or obj.mesh==null or obj==game.town.optics.mist or obj in game.town.optics.beams:continue
		# People use the separate Rivage avatar pipeline.
		if obj.mesh.resource_path.contains("res://people/"):continue
		for surface in range(obj.mesh.get_surface_count()):
			part(obj.mesh,surface,obj.get_active_material(surface),base*obj.global_transform,null)
	for node in parent.find_children("*","MultiMeshInstance3D",true,false):
		var obj:=node as MultiMeshInstance3D
		if not obj.is_visible_in_tree() or obj in game.town.foliage_batches:continue
		var mm:=obj.multimesh
		if mm==null or mm.mesh==null or mm.instance_count==0:continue
		for surface in range(mm.mesh.get_surface_count()):
			var mat:Material=obj.material_override if obj.material_override else mm.mesh.surface_get_material(surface)
			part(mm.mesh,surface,mat,base*obj.global_transform,mm)
	out.store_32(0xffffffff)
	out.close()
	catalogue.append({"id":key,"title":title,"x":door.x,"z":-door.z,"count":instances-before})

func part(mesh:Mesh,surface:int,mat:Material,tr:Transform3D,mm:MultiMesh)->void:
	var key:=[mesh,surface]
	var fresh:=not written.has(key)
	if fresh:written[key]=written.size()
	out.store_32(written[key])
	if fresh:
		var data:=mesh.surface_get_arrays(surface)
		var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normal:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var faces:=PackedInt32Array()
		if data[Mesh.ARRAY_INDEX]!=null:faces=data[Mesh.ARRAY_INDEX]
		if faces.is_empty():
			for i in range(pos.size()):faces.append(i)
		out.store_32(pos.size())
		out.store_buffer(pos.to_byte_array())
		out.store_buffer(normal.to_byte_array())
		out.store_32(faces.size())
		out.store_buffer(faces.to_byte_array())
	else:out.store_32(0)
	var label:Variant=game.town.mats.find_key(mat)
	var kind:String=str(label) if label!=null else "detail"
	var c:=Color.WHITE
	var rough:=.72
	var metal:=.0
	if mat is StandardMaterial3D:
		c=mat.albedo_color
		rough=mat.roughness
		metal=mat.metallic
		if mat.clearcoat_enabled:kind="lacquer"
	if mat==game.town.turf:kind="grass"
	if mat==game.town.road_finish:kind="asphalt"
	if mat==game.town.pond.material_override:kind="water"
	match kind:
		"water":
			c=Color("397d88")
			rough=.085
			metal=.31
		"glazing":
			c=Color("507287")
			rough=.14
			metal=.58
		"canopy":c=Color("426332")
	out.store_pascal_string(kind)
	out.store_buffer(PackedFloat32Array([c.r,c.g,c.b,rough,metal]).to_byte_array())
	var count:=mm.instance_count if mm else 1
	out.store_32(count)
	instances+=count
	for i in range(count):
		var pose:=tr*mm.get_instance_transform(i) if mm else tr
		out.store_buffer(PackedVector3Array([pose.basis.x,pose.basis.y,pose.basis.z,pose.origin]).to_byte_array())
