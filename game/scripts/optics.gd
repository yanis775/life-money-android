extends Node
var mirror: SubViewport
var lens: Camera3D
var pond: MeshInstance3D
var water: ShaderMaterial
var beams: Array[MeshInstance3D]=[]
var haze:=ShaderMaterial.new()
var grade:=GradientTexture1D.new()
var mist:=MeshInstance3D.new()
var volume_mat:=ShaderMaterial.new()
var reflecting:=false
var center:=Vector3.ZERO

func setup(t) -> void:
	var screen:=QuadMesh.new()
	screen.size=Vector2(2,2)
	mist.mesh=screen
	mist.layers=2
	mist.extra_cull_margin=1000
	mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volume_mat.shader=preload("res://shaders/mist.gdshader")
	volume_mat.render_priority=5
	volume_mat.set_shader_parameter("turbulence",load("res://textures/road_weather.png"))
	mist.material_override=volume_mat
	mist.hide()
	t.add_child(mist)
	pond=t.pond
	center=pond.global_position
	water=pond.material_override
	mirror=SubViewport.new()
	mirror.size=Vector2i(480,270)
	mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
	mirror.world_3d=t.get_world_3d()
	mirror.positional_shadow_atlas_size=0
	add_child(mirror)
	lens=Camera3D.new()
	lens.cull_mask=1
	lens.far=55.0
	mirror.add_child(lens)
	lens.current=true
	water.set_shader_parameter("planar",mirror.get_texture())
	haze.shader=preload("res://shaders/beam.gdshader")
	haze.render_priority=15
	var volume:=BoxMesh.new()
	volume.size=Vector3(4.8,3.3,4.8)
	for i in range(5):
		var beam:=MeshInstance3D.new()
		beam.mesh=volume
		beam.layers=2
		beam.material_override=haze
		beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.hide()
		t.add_child(beam)
		beams.append(beam)
	var curve:=Gradient.new()
	curve.offsets=PackedFloat32Array([0,.17,.48,.8,1])
	curve.colors=PackedColorArray([Color(.009,.014,.025),Color(.15,.168,.185),Color(.48,.484,.478),Color(.835,.811,.778),Color(1,.986,.96)])
	grade.gradient=curve
	grade.width=256
	t.environment.adjustment_color_correction=grade

func lighting(t,quality:int,wet:bool,brightness:float) -> void:
	haze.set_shader_parameter("power",brightness*(.42 if wet else .16))
	for i in range(beams.size()):
		var lamp: OmniLight3D=t.street_light_pool[i]
		beams[i].visible=quality==2 and lamp.visible
		beams[i].position=lamp.position-Vector3.UP*1.65
	t.environment.adjustment_enabled=quality>0

func sync(cam: Camera3D,quality:int) -> void:
	var dist:=cam.global_position.distance_to(center)
	var active:=quality==2 and dist<42.0 and cam.global_position.y>center.y and cam.is_position_in_frustum(center)
	if not active:
		if reflecting:
			mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
			water.set_shader_parameter("reflection_mix",0.0)
		reflecting=false
		return
	reflecting=true
	var aspect:=cam.get_viewport().get_visible_rect().size.aspect()
	mirror.size=Vector2i(roundi(270.0*aspect),270)
	var eye:=cam.global_position
	eye.y=2.0*center.y-eye.y
	var forward:=(-cam.global_basis.z).bounce(Vector3.UP)
	var up:=-cam.global_basis.y.bounce(Vector3.UP)
	lens.fov=cam.fov
	lens.look_at_from_position(eye,eye+forward,up)
	mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	water.set_shader_parameter("reflection_mix",1.0-smoothstep(30.0,42.0,dist))
