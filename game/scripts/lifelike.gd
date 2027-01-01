extends RefCounted

var anim:AnimationPlayer
var clips:Dictionary={}
var current:=""
var surfaces:Array[ShaderMaterial]=[]
var cycle:Array=preload("res://scripts/stride.gd").DATA
var phase:=0.0
func actor(parent:Node3D) -> bool:
	if not ResourceLoader.exists("res://people/player.glb"): return false
	var asset:PackedScene=load("res://people/player.glb")
	var model:Node3D=asset.instantiate()
	parent.add_child(model)
	model.rotation.y=PI
	anim=model.find_child("*AnimationPlayer*",true,false) as AnimationPlayer
	if anim==null:
		for node in model.find_children("*","AnimationPlayer",true,false):anim=node
	if anim!=null:
		for key in anim.get_animation_list():
			var lower:=key.to_lower()
			var action:=""
			for category in ["idle","carry","brisk","relax","jog","run","walk"]:
				if lower.contains(category):
					action=category
					break
			if action!="":
				clips[action]=key
				anim.get_animation(key).loop_mode=Animation.LOOP_LINEAR
	if not clips.has("idle") or not clips.has("run"):
		print("CLIP_NAMES ",anim.get_animation_list() if anim else [])
		anim=null
		return fit_motion(parent,model)
	print("ACTOR_OK ",clips)
	update(0,false)
	return true

func fit_motion(parent:Node3D,model:Node3D)->bool:
	var parts:=model.find_children("*","MeshInstance3D",true,false)
	var bounds:=AABB()
	for obj in parts:
		var mesh_part:=obj as MeshInstance3D
		if mesh_part.mesh==null:continue
		var b:AABB=(parent.global_transform.affine_inverse()*mesh_part.global_transform)*mesh_part.get_aabb()
		bounds=b if bounds.size==Vector3.ZERO else bounds.merge(b)
	if bounds.size.y<1.6 or bounds.size.y>2.05 or bounds.size.x>.87 or bounds.size.x<.34 or bounds.size.z<.18 or bounds.size.z>.68:
		model.queue_free()
		return false
	var factor:=1.79/bounds.size.y
	model.scale*=factor
	model.position-=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	for obj in parts:
		var part:=obj as MeshInstance3D
		if part.mesh==null:continue
		var rest:Transform3D=(parent.global_transform.affine_inverse()*part.global_transform).scaled(Vector3.ONE/1.79)
		for index in range(part.mesh.get_surface_count()):
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/stride.gdshader")
			mat.set_shader_parameter("to_body",rest)
			mat.set_shader_parameter("from_body",rest.affine_inverse())
			var original:=part.get_active_material(index) as BaseMaterial3D
			if original!=null:
				mat.set_shader_parameter("base_color",original.albedo_color)
				mat.set_shader_parameter("painted",true)
				if original.albedo_texture!=null:
					mat.set_shader_parameter("cloth",original.albedo_texture)
					mat.set_shader_parameter("textured",true)
			part.set_surface_override_material(index,mat)
			surfaces.append(mat)
		part.extra_cull_margin=.8
	print("ACTOR_OK fitted ",surfaces.size()," surfaces, source bounds ",bounds," motion ",cycle.size())
	return not surfaces.is_empty()

func update(speed:float,carrying:bool,delta:float=0.0)->void:
	if anim==null:
		var amount:=clampf(speed/4.0,0,1)
		phase=fposmod(phase+delta*(4.9+speed*1.39),TAU)
		var angles:=Vector4.ZERO
		for i in range(2):
			var t:=phase+i*PI
			var idx:=int(t*64.0/TAU)%64
			var swing:float=cycle[idx][0] if cycle.size()==64 else sin(t)
			var bend:float=cycle[idx][1] if cycle.size()==64 else maxf(0,cos(t))
			angles[i]=amount*(.085+.49*swing)
			angles[i+2]=-amount*.82*bend
		for mat in surfaces:
			mat.set_shader_parameter("joints",angles)
			mat.set_shader_parameter("carry",1.0 if carrying else 0.0)
			mat.set_shader_parameter("bob",amount*.012*(1.0-cos(phase*2)))
		return
	var action:="idle"
	if speed>.15:
		if carrying and clips.has("carry"):action="carry"
		elif speed<1.6 and clips.has("relax"):action="relax"
		elif speed<2.6 and clips.has("brisk"):action="brisk"
		elif speed<4 and clips.has("jog"):action="jog"
		else:action="run"
	if current!=action:
		anim.play(clips[action],.16)
		current=action
	var rate:float={"carry":1.55,"jog":3.1,"relax":1.2,"brisk":2.0,"run":4.65,"idle":1.0}[action]
	anim.speed_scale=1.0 if action=="idle" else clampf(speed/rate,.65,1.42)
