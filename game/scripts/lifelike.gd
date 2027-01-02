extends RefCounted

var anim:AnimationPlayer
var clips:Dictionary={}
var current:=""
var surfaces:Array[ShaderMaterial]=[]
var cycle:Array=preload("res://scripts/stride.gd").DATA
var phase:=0.0
var effort:=0.0
var run:=0.0
var load_weight:=0.0
var breath:=0.0
var bob:=0.0
var sway:=0.0
var lean:=0.0
var bank:=0.0
var gaze:=0.0
var previous_speed:=0.0
var joints:=Vector4.ZERO
var feet:=Vector4.ZERO
var arms:=Vector4.ZERO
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
		for index in range(part.mesh.get_surface_count()):
			var mat:=ShaderMaterial.new()
			mat.shader=preload("res://shaders/stride.gdshader")
			mat.set_shader_parameter("height_tex",load("res://textures/fabric_height.png"))
			mat.set_shader_parameter("weave_tex",load("res://textures/fabric_albedo.png"))
			mat.set_shader_parameter("fabric_orm",load("res://textures/fabric_orm.png"))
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

# One cycle is two steps. The support foot travels backwards at ground speed.
# Two 40 cm segments from hip to ankle, in the generated mesh's local metres.
func _pose(speed:float,carrying:bool,dt:float,turn:float)->void:
	var ease:=1.0-exp(-12.0*dt)
	effort=lerpf(effort,smoothstep(.02,.85,speed),ease)
	run=lerpf(run,smoothstep(1.7,4.7,speed),ease)
	load_weight=lerpf(load_weight,float(carrying),ease)
	var accel:=clampf((speed-previous_speed)/maxf(.001,dt),-12,12)
	previous_speed=speed
	bank=lerpf(bank,clampf(turn*.025,-.13,.13)*effort,ease)
	gaze=lerpf(gaze,clampf(turn*.055,-.29,.29),ease)
	lean=lerpf(lean,.042*effort+.15*run+.006*accel-.05*load_weight,ease)
	breath=fposmod(breath+dt*lerpf(1.55,3.8,run),TAU)
	var stride:=lerpf(.72,1.30,smoothstep(0,1.6,speed))+1.68*run
	var span:=minf(stride*.57,lerpf(.57,.72,run))
	var stance:=span/stride
	phase=fposmod(phase+dt*speed/stride,1.0)
	var beat:=TAU*(phase-stance*.5)
	bob=effort*lerpf(-.044+.029*cos(2.0*beat),-.055-.057*cos(2.0*beat),run)
	sway=effort*cos(beat)*lerpf(-.028,-.013,run)
	var wave:=sin(beat)
	for i in range(2):
		var t:=fposmod(phase+i*.5,1.0)
		var u:=clampf((t-stance)/(1.0-stance),0,1)
		var arc:=sin(PI*u)
		var forward:=span*(.5-t/stance) if t<=stance else span*(smoothstep(.0,.84,u)-.5)
		var lift:=arc*arc*lerpf(.113,.39,run)*(1.0+.45*cos(PI*u))
		var pitch:=arc*(.26+.54*run)*cos(PI*u)
		if t<=stance:
			var contact:=t/stance
			pitch=.28*smoothstep(.73,1.0,contact)-.12*(1.0-smoothstep(.0,.22,contact))
			lift=maxf(.0,pitch*.19)-minf(.0,pitch*.092)
		else:
			pitch+=.28*(1.0-smoothstep(.0,.19,u))-.12*smoothstep(.82,1.,u)
			lift=maxf(lift,maxf(.0,pitch*.19)-minf(.0,pitch*.092))
		var down:=.80+bob-lift*effort
		forward*=effort
		var knee:=2.0*acos(clampf(Vector2(forward,down).length()/.80,.15,1.0))
		var hip:=-atan2(forward,down)-knee*.5
		joints[i]=hip
		joints[i+2]=knee
		feet[i]=pitch*effort-hip-knee
		feet[i+2]=lift*effort
		var swing:=wave if i==0 else -wave
		var sample_pos:=t*cycle.size()
		var detail:=.0
		if cycle.size()==64:
			var idx:=int(sample_pos)%64
			detail=lerpf(cycle[idx][0],cycle[(idx+1)%64][0],sample_pos-floorf(sample_pos))
		arms[i]=lerpf(.055+.35*run-effort*(swing*(.31+.31*run)+.06*detail),-.34,load_weight)
		arms[i+2]=lerpf(-.16-.16*effort-.93*run+.11*swing*effort,-1.03,load_weight)
	var twist:=wave*effort*(.085+.065*run)*(1.0-load_weight*.88)
	for mat in surfaces:
		mat.set_shader_parameter("joints",joints)
		mat.set_shader_parameter("arms",arms)
		mat.set_shader_parameter("ankles",Vector2(feet.x,feet.y))
		mat.set_shader_parameter("body",Vector4(bob,sway,lean,bank))
		mat.set_shader_parameter("torso",Vector4(twist,gaze,sin(breath)*.006,load_weight))

func update(speed:float,carrying:bool,delta:float=0.0,turn:float=0.0)->void:
	if anim==null:
		_pose(speed,carrying,delta,turn)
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
