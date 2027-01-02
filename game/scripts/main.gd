extends Node3D

const Economy = preload("res://scripts/economy.gd")
const Vehicles = preload("res://scripts/vehicles.gd")
const Town = preload("res://scripts/town.gd")
const Joystick = preload("res://scripts/joystick.gd")
const Minimap = preload("res://scripts/minimap.gd")
const WEATHER_NAMES := ["Ensoleillé","Nuageux","Pluie"]
const NIGHT_DURATION := 210.0
const TARGET := 1000000.0

var econ: Economy = Economy.new()
var town: Town = Town.new()
var player: CharacterBody3D
var person: Node3D
var limbs: Array[Node3D] = []
var car_visual: Node3D
var parked_cars: Dictionary = {}
var walking_collision: CollisionShape3D
var driving_collision: CollisionShape3D
var fleet_detail_id: int = -1
var vehicle_speed: float = 0.0
var dust: GPUParticles3D
var camera: Camera3D
var camera_yaw := 0.0
var camera_pitch := 0.32
var look_pad: Joystick
var camera_blur: MeshInstance3D
var camera_blur_mat: ShaderMaterial
var driving_lights: Array[SpotLight3D] = []
var joystick: Joystick
var drive_mode := false
var clock := 8.0
var weather := 0
var weather_timer := 0.0
var market_timer := 0.0
var save_timer := 0.0
var light_timer := 0.0
var ui_timer := 0.0
var rng := RandomNumberGenerator.new()
var job_index := -1
var job_step := 0
var lawn_done: Array[int] = []
var cooldowns: Array[float] = [0,0,0,0,0]
var mission_target := Vector3.ZERO
var has_target := false
const Assembly=preload("res://scripts/assembly.gd")
var board:Assembly
var installed:Array[int]=[]
var beacon:Node3D
var parcel:Node3D
var playing_time := 0.0
var modal_kind := ""
var last_note := ""
var note_time := 0.0
var goal_shown := false
var cash_label: Label
var worth_label: Label
var stats_label: Label
var guide_label: Label
var mission_label: Label
var toast_label: Label
var context_button: Button
var car_button: Button
var job_bar: ProgressBar
var ui: Control
var modal: PanelContainer
var modal_scroll: ScrollContainer
var modal_list: VBoxContainer
var blur_rect: ColorRect
var blur_mat: ShaderMaterial
var knees: Array[Node3D]=[]
var elbows: Array[Node3D]=[]
var avatar:=preload("res://scripts/lifelike.gd").new()
var has_avatar:=false
var gait:=0.0
var walk_cycle:Array=preload("res://scripts/stride.gd").DATA
var uhd_view: SubViewport
var uhd_screen: TextureRect
var perf_label: Label
var render_scale:=.8
const MAX_SCALE:Array[float]=[.60,.70,.82]
var adaptive:=false
var orbit_yaw:=0.0
var orbit_pitch:=0.0
var arm_length:=6.5
var focus_y:=0.0

func _fixed_uhd()->bool:
	return is_instance_valid(uhd_view) and not adaptive

func _reset_orbit()->void:
	var focus:=player.global_position+Vector3.UP*1.3
	var offset:=camera.global_position-focus
	focus_y=focus.y
	arm_length=maxf(.32,offset.length())
	orbit_yaw=atan2(offset.x,offset.z)
	orbit_pitch=atan2(offset.y,Vector2(offset.x,offset.z).length())

func _orbit_direction(dt:float)->Vector3:
	# Filter angles on the shortest arc, including the wrap at 360 degrees.
	var weight:=1.0-exp(-14.0*dt)
	orbit_yaw=wrapf(lerp_angle(orbit_yaw,camera_yaw,weight),-PI,PI)
	orbit_pitch=lerpf(orbit_pitch,camera_pitch,weight)
	return Vector3(0,sin(orbit_pitch),cos(orbit_pitch)).rotated(Vector3.UP,orbit_yaw)

func _safe_arm(limit:float,dt:float)->float:
	# Retract before the wall. Ease out to avoid jumps between adjacent faces.
	limit=maxf(.32,limit)
	arm_length=minf(limit,lerpf(arm_length,limit,1.0-exp(-5.0*dt)))
	return arm_length

var frame_elapsed:=0.0
var frame_count:=0
var smooth_windows:=0
var scale_step:=0
const SIZES: Array[Vector2i]=[Vector2i(3840,2160),Vector2i(3200,1800),Vector2i(2560,1440),Vector2i(1920,1080),Vector2i(1600,900),Vector2i(1280,720)]
var compass: Label
var minimap: Minimap
var underground:=preload("res://scripts/underground.gd").new()

func _ready() -> void:
	rng.randomize()
	econ.load_game()
	add_child(town)
	town.build()
	cooldowns.resize(town.jobs.size())
	cooldowns.fill(0.0)
	_build_player()
	_build_ui()
	underground.setup(self)
	_apply_quality()
	_refresh_cars()
	town.update_weather(clock,weather,econ.quality,player.global_position)
	_refresh_hud()
	_pick_target(0)
	_note("Tu as hérité de 500 € ! Rejoins le jardin pour ton premier travail." if econ.jobs==0 else "Bon retour dans LIFE MONEY.",8)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Joueur"
	player.position = Vector3(0,0.2,17)
	player.floor_snap_length = 0.3
	player.floor_max_angle = deg_to_rad(50)
	add_child(player)
	var coll := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.37
	shape.height = 1.8
	coll.shape = shape
	coll.position.y = 0.90
	player.add_child(coll)
	walking_collision=coll
	driving_collision=CollisionShape3D.new()
	var drive_shape:=BoxShape3D.new()
	drive_shape.size=Vector3(1.7,1.05,3.3)
	driving_collision.shape=drive_shape
	driving_collision.position.y=0.58
	driving_collision.disabled=true
	player.add_child(driving_collision)
	person = Node3D.new()
	player.add_child(person)
	has_avatar=avatar.actor(person)
	if not has_avatar: _fallback_body()
	camera = Camera3D.new()
	camera.fov = 68
	camera.near = 0.15
	camera.far = Town.VIEW_DISTANCE[econ.quality]
	add_child(camera)
	camera.current = true
	camera.position = player.position+Vector3(0,5.5,8)
	camera.look_at(player.position+Vector3(0,1.5,0))
	_build_camera_blur()
	dust = town.particles(player.position)
	dust.local_coords = false

func _fallback_body() -> void:
	var shirt:=town.fabric_color(Color(0.18,0.30,0.35))
	var skin := town.material(Color(0.68,0.42,0.29),0.88)
	var pants:=town.fabric_color(Color(0.19,0.23,0.27))
	var shoes := town.material(Color(0.10,0.10,0.11),0.88)
	_jacket(shirt,shoes)
	town.sphere(person,Vector3(0,1.74,.073),Vector3(.277,.249,.19),shoes)
	town.sphere(person,Vector3(0,1.627,-.139),Vector3(.07,.009,.009),town.material(Color(.35,.15,.105),.8))
	town.sphere(person,Vector3(0,.92,0),Vector3(.42,.30,.29),pants)
	town.cylinder(person,Vector3(0,1.53,0),.085,.15,skin)
	_sculpt_head(skin,shoes)
	town.sphere(person,Vector3(0,1.67,-.143),Vector3(.075,.086,.073),skin)
	town.sphere(person,Vector3(0,1.82,.018),Vector3(.29,.145,.29),shoes)
	for x in [-.103,.103]:
		var leg:=Node3D.new()
		leg.position=Vector3(x,.91,0)
		person.add_child(leg)
		town.capsule_part(leg,Vector3(0,-.183,0),.099,.505,Vector3(.93,1,1.16),pants)
		var knee:=Node3D.new()
		knee.position=Vector3(0,-.394,0)
		leg.add_child(knee)
		town.capsule_part(knee,Vector3(0,-.18,.007),.078,.485,Vector3(1,1,1.1),pants)
		town.cylinder(knee,Vector3(0,-.355,0),.081,.047,pants)
		town.sphere(knee,Vector3(0,-.403,-.053),Vector3(.168,.163,.304),shoes)
		town.sphere(knee,Vector3(0,-.455,-.056),Vector3(.173,.061,.312),town.mats.frame)
		for j in range(3):
			town.box(knee,Vector3(0,-.336-j*.006,-.047-j*.024),Vector3(.093,.008,.009),town.mats.frame)
		knees.append(knee)
		limbs.append(leg)
	for x in [-.235,.235]:
		var arm:=Node3D.new()
		arm.position=Vector3(x,1.404,0)
		person.add_child(arm)
		town.capsule_part(arm,Vector3(0,-.115,0),.078,.385,Vector3(1,1,1.14),shirt)
		var elbow:=Node3D.new()
		elbow.position=Vector3(0,-.283,0)
		arm.add_child(elbow)
		town.capsule_part(elbow,Vector3(0,-.103,0),.067,.298,Vector3.ONE,shirt)
		town.cylinder(elbow,Vector3(0,-.213,0),.059,.049,shoes)
		town.sphere(elbow,Vector3(0,-.292,0),Vector3(.093,.166,.117),skin)
		town.sphere(elbow,Vector3(-signf(x)*.038,-.281,-.042),Vector3(.036,.077,.037),skin)
		elbows.append(elbow)
		limbs.append(arm)
	# Quilted daypack, shoulder straps, rubber soles and facial landmarks.
	var canvas:=town.fabric_color(Color(.29,.215,.145))
	var trim:=town.fabric_color(Color(.105,.092,.08))
	town.capsule_part(person,Vector3(0,1.235,.163),.163,.438,Vector3(1,.99,.54),canvas)
	town.capsule_part(person,Vector3(0,1.165,.227),.125,.228,Vector3(.98,1,.41),trim)
	town.box(person,Vector3(0,1.248,.269),Vector3(.185,.008,.007),town.mats.metal)
	town.box(person,Vector3(.071,1.231,.275),Vector3(.012,.036,.009),town.mats.metal)
	for side in [-1,1]:
		var strap:=town.capsule_part(person,Vector3(side*.145,1.373,0),.026,.34,Vector3(1,.99,.78),trim)
		strap.rotation.x=PI*.5
		town.sphere(person,Vector3(side*.136,1.688,0),Vector3(.043,.078,.052),skin)
		town.sphere(person,Vector3(side*.057,1.722,-.132),Vector3(.033,.016,.012),shoes)
		town.sphere(person,Vector3(side*.058,1.745,-.127),Vector3(.061,.012,.014),shoes)

func _refresh_cars() -> void:
	for node in parked_cars.values():
		if is_instance_valid(node):
			node.queue_free()
	parked_cars.clear()
	for i in range(econ.owned_cars.size()):
		if not econ.owned_cars[i]:
			continue
		var node:=town.car_model(Vehicles.PAINTS[i],i)
		var slot: int=econ.car_slots[i]
		node.position=Vehicles.SLOT_POSITIONS[slot] if econ.car_at_slot[i] else econ.car_positions[i]
		node.rotation.y=0.0 if econ.car_at_slot[i] else econ.car_angles[i]
		add_child(node)
		parked_cars[i]=node
		if drive_mode and econ.car==i:
			node.hide()
	var counts: Array[int]=[]
	for g in range(econ.garages.size()):
		counts.append(econ.garage_used(g))
	town.update_garages(econ.garages,counts)

func _nearest_vehicle() -> int:
	var found: int=-1
	var distance: float=4.5
	for i in parked_cars.keys():
		var node: Node3D=parked_cars[i]
		if not node.visible:
			continue
		var d:=player.global_position.distance_to(node.global_position)
		if d<distance:
			distance=d
			found=int(i)
	return found

func _toggle_car() -> void:
	if modal_kind!="":
		return
	if underground.site>=0:
		underground.toggle_loan()
		return
	if job_index>=0 and job_step>0:
		_note("Termine ton activité à pied.")
		return
	if drive_mode:
		if vehicle_speed>2.0:
			_note("Arrête la voiture avant de descendre.")
			return
		var node: Node3D=parked_cars[econ.car]
		node.position=Vector3(player.position.x,0.0,player.position.z)
		node.rotation.y=car_visual.rotation.y
		node.show()
		econ.car_at_slot[econ.car]=false
		econ.car_positions[econ.car]=node.position
		econ.car_angles[econ.car]=node.rotation.y
		drive_mode=false
		person.rotation.y=car_visual.rotation.y
		person.show()
		car_visual.queue_free()
		driving_lights.clear()
		car_visual=null
		walking_collision.set_deferred("disabled",false)
		driving_collision.set_deferred("disabled",true)
		player.position+=Vector3(1.8,0,0).rotated(Vector3.UP,person.rotation.y)
		player.position.x=clampf(player.position.x,-146.0,146.0)
		player.position.z=clampf(player.position.z,-146.0,146.0)
		player.velocity=Vector3.ZERO
		_note("Voiture garée. Retrouve-la dans Ma collection.")
	else:
		if econ.fleet_count()==0:
			_note("Achète d'abord une voiture au concessionnaire.")
			_target(town.garage_position)
			return
		var near_id:=_nearest_vehicle()
		if near_id<0:
			if econ.car>=0 and parked_cars.has(econ.car):
				var selected: Node3D=parked_cars[econ.car]
				_target(selected.global_position)
			_note("Approche-toi d'une voiture de ta collection.")
			return
		econ.car=near_id
		if econ.fuel<=0:
			_note("Réservoir vide : utilise le bouton Faire le plein dans Ma collection.")
			return
		var node: Node3D=parked_cars[econ.car]
		car_visual=town.car_model(Vehicles.PAINTS[econ.car],econ.car)
		player.add_child(car_visual)
		_add_headlights()
		car_visual.rotation.y=node.rotation.y
		player.position=node.position+Vector3(0,0.12,0)
		player.velocity=Vector3.ZERO
		node.hide()
		person.hide()
		drive_mode=true
		var drive_shape: BoxShape3D=driving_collision.shape as BoxShape3D
		drive_shape.size=Vector3(1.65+float(econ.car)*0.023,1.05,3.25+float(econ.car)*0.11)
		driving_collision.rotation.y=car_visual.rotation.y
		walking_collision.set_deferred("disabled",true)
		driving_collision.set_deferred("disabled",false)
		_note(Vehicles.NAMES[econ.car]+" • %d ch • %d km/h max" % [Vehicles.HORSEPOWER[econ.car],Vehicles.actual_kmh(econ.car)])
	econ.save_game()
	_refresh_hud()

func _input(event: InputEvent) -> void:
	if modal_kind!="" or not is_instance_valid(camera):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_E:
			_interact()
		elif event.keycode==KEY_C:
			_toggle_car()
		elif event.keycode==KEY_R:
			camera_yaw+=PI/4

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var old_camera_projection:=camera.get_camera_projection()*Projection(camera.get_camera_transform().affine_inverse())
	var turn:=Vector2.ZERO
	if modal_kind=="":
		turn=look_pad.axis
		camera_yaw=fposmod(camera_yaw-turn.x*delta*2.7,TAU)
		camera_pitch=clampf(camera_pitch+turn.y*delta*1.3,-.31,1.10)
	var movement := Vector2.ZERO
	if modal_kind=="":
		movement = joystick.axis
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_UP): movement.y-=1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): movement.y+=1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_LEFT): movement.x-=1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): movement.x+=1
	movement = movement.limit_length()
	# Recompute after look input on every tick, including uninterrupted drags.
	var direction:=Vector3(movement.x,0,movement.y).rotated(Vector3.UP,camera_yaw)
	var walk_speed := 3.95 if underground.inside() else 3.25 if is_instance_valid(parcel) else 5.6
	var borrowed:=drive_mode and is_instance_valid(underground.loan)
	var model_id:int=underground.LOAN_MODEL if borrowed else econ.car
	var max_speed: float = float(Vehicles.TOP_SPEED[model_id]) if drive_mode else walk_speed
	if drive_mode and not borrowed and econ.fuel<=0:
		max_speed=0.0
	var acceleration: float=float(Vehicles.ACCELERATION[model_id]) if drive_mode else 21.0
	if direction.length()<0.05:
		acceleration=maxf(acceleration,18.0)
	# Vector movement limits diagonal speed to the vehicle's actual top speed.
	var motion:=Vector2(player.velocity.x,player.velocity.z)
	motion=motion.move_toward(Vector2(direction.x,direction.z)*max_speed,delta*acceleration)
	player.velocity.x=motion.x
	player.velocity.z=motion.y
	if player.is_on_floor():
		player.velocity.y = -0.5
	else:
		player.velocity.y -= delta*22.0
	player.move_and_slide()
	var yaw_before:=person.rotation.y
	var pace := Vector2(player.velocity.x,player.velocity.z).length()
	vehicle_speed=pace if drive_mode else 0.0
	if direction.length()>0.05:
		var angle := atan2(-direction.x,-direction.z)
		person.rotation.y = lerp_angle(person.rotation.y,angle,minf(1,delta*11))
		if is_instance_valid(car_visual):
			car_visual.rotation.y = lerp_angle(car_visual.rotation.y,angle,minf(1,delta*6))
			driving_collision.rotation.y=car_visual.rotation.y
	if drive_mode and not borrowed:
		econ.fuel = maxf(0.0,econ.fuel-pace*delta*float(Vehicles.FUEL_RATE[econ.car]))
		econ.car_at_slot[econ.car]=false
		econ.car_positions[econ.car]=Vector3(player.position.x,0.0,player.position.z)
		econ.car_angles[econ.car]=car_visual.rotation.y
	elif borrowed:
		pass
	elif has_avatar:
		var travel:=player.get_position_delta()
		var actual:=minf(pace,Vector2(travel.x,travel.z).length()/maxf(delta,.001))
		var turn_rate:=angle_difference(yaw_before,person.rotation.y)/maxf(delta,.001)
		avatar.update(actual,is_instance_valid(parcel),delta,turn_rate)
		if is_instance_valid(parcel):
			parcel.position=Vector3(-avatar.sway,avatar.bob,-avatar.lean*.32)
			parcel.rotation.z=-avatar.bank*.5
	else:
		var amount:=clampf(pace/4.5,0,1)
		gait=fposmod(gait+delta*(5.2+pace*1.38),TAU)
		for i in range(2):
			var phase:=gait+i*PI
			var swing:=sin(phase)
			var bend:=pow(maxf(0,cos(phase)),2.0)
			if walk_cycle.size()==64:
				var pos:=fposmod(phase,TAU)*64.0/TAU
				var sample_a:Array=walk_cycle[int(pos)]
				var sample_b:Array=walk_cycle[(int(pos)+1)%64]
				swing=lerpf(sample_a[0],sample_b[0],pos-floorf(pos))
				bend=lerpf(sample_a[1],sample_b[1],pos-floorf(pos))
			var stride:=swing*amount
			limbs[i].rotation.x=.1+stride*.57
			knees[i].rotation.x=-.16-amount*.85*bend
			limbs[i+2].rotation.x=-.13-stride*.46
			elbows[i].rotation.x=.26+amount*.48+.14*stride
		person.position.y=.018+amount*(.018-.028*cos(2.0*gait))
		person.rotation.z=amount*sin(gait)*.028
	if player.position.y<-5:
		player.position = Vector3(0,1,17)
	var target := player.global_position+Vector3(0,1.3,0)
	var distance := 2.45 if underground.inside() else 6.5 if not drive_mode else 9.0
	var offset := Vector3(0,sin(camera_pitch)*distance,cos(camera_pitch)*distance).rotated(Vector3.UP,camera_yaw)
	var fixed:=_fixed_uhd() or underground.inside()
	if fixed:
		focus_y=lerpf(focus_y,target.y,1.0-exp(-13.0*delta)) if absf(focus_y-target.y)<1.0 else target.y
		target.y=focus_y
		offset=_orbit_direction(delta)*distance
	# Keep the orbit clear of the pavement, then pitch the view above the horizon.
	var lift:=maxf(0.0,.62-target.y-offset.y)
	offset.y+=lift
	var query := PhysicsRayQueryParameters3D.create(target,target+offset)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var desired := target+offset
	if fixed:
		var limit:=offset.length()
		if not hit.is_empty():
			limit=target.distance_to(hit.position)-.38
		var axis:=offset.normalized()
		camera.global_position=target+axis*_safe_arm(limit,delta)
		# Keep the look direction independent of collision distance.
		camera.look_at(camera.global_position-offset+Vector3.UP*lift,Vector3.UP)
	else:
		if not hit.is_empty():
			desired = hit.position + hit.normal*0.45
		camera.global_position = camera.global_position.lerp(desired,minf(1.0,delta*7.0))
		camera.look_at(target+Vector3.UP*lift)
	town.optics.sync(camera,econ.quality)
	if is_instance_valid(camera_blur):
		var mobile_render:=RenderingServer.get_current_rendering_method()!="gl_compatibility"
		var moving_camera:=turn.length()>0.05 or pace>4.5
		camera_blur.visible=econ.quality==2 and mobile_render and moving_camera and render_scale>=.75 and not is_instance_valid(uhd_view)
		camera_blur_mat.set_shader_parameter("previous_view_projection",old_camera_projection)
		camera_blur_mat.set_shader_parameter("strength",(.35 if drive_mode else .18) if moving_camera else 0.0)
	dust.position = player.position
	dust.emitting = econ.quality>0 and (drive_mode and pace>7.5 or job_index==0 and job_step>0 and pace>0.8)
	if blur_rect:
		blur_rect.visible = econ.quality==2 and not fixed and RenderingServer.get_current_rendering_method()=="gl_compatibility" and drive_mode and pace>7.5
		blur_mat.set_shader_parameter("strength",clampf((pace-7.5)/550.0,0.0,0.026))
	if job_index==0 and job_step>0:
		for i in range(town.lawn_tiles.size()):
			if not lawn_done.has(i) and player.position.distance_to(town.lawn_tiles[i].position)<1.02:
				lawn_done.append(i)
				town.lawn_tiles[i].material_override=town.mats.grass
		if lawn_done.size()==town.lawn_tiles.size():
			_finish_job()

func _performance(delta:float) -> void:
	frame_elapsed+=delta
	frame_count+=1
	if frame_elapsed<1.0: return
	var fps:=Engine.get_frames_per_second()
	var observed:=float(frame_count)/frame_elapsed
	frame_count=0
	frame_elapsed=0
	if is_instance_valid(uhd_view):
		if adaptive and modal_kind=="":
			var before:=scale_step
			if observed<53.0:
				scale_step=mini(scale_step+1,SIZES.size()-1)
				smooth_windows=0
			elif observed>58.0:
				smooth_windows+=1
				if smooth_windows>=8:
					scale_step=maxi(0,scale_step-1)
					smooth_windows=0
			else:
				smooth_windows=0
			if before!=scale_step: uhd_view.size=SIZES[scale_step]
		perf_label.text="%d FPS\n%d × %d" % [fps,uhd_view.size.x,uhd_view.size.y]
	else:
		if modal_kind=="" and econ.quality>0 and RenderingServer.get_current_rendering_method()!="gl_compatibility":
			_adjust_scale(observed)
		perf_label.text="%d FPS" % fps

func _adjust_scale(observed:float) -> void:
	var target:=float(Engine.max_fps)
	var previous:=render_scale
	if observed<target*.89:
		render_scale=maxf(.50,render_scale-.08)
		smooth_windows=0
	elif observed>=target*.97:
		smooth_windows+=1
		if smooth_windows>=10:
			render_scale=minf(MAX_SCALE[econ.quality],render_scale+.04)
			smooth_windows=0
	else:
		smooth_windows=0
	if not is_equal_approx(previous,render_scale):
		get_viewport().scaling_3d_scale=render_scale

func _process(delta: float) -> void:
	_performance(delta)
	playing_time+=delta
	for i in range(cooldowns.size()):
		cooldowns[i]=maxf(0.0,cooldowns[i]-delta)
	if modal_kind=="":
		underground.tick(delta)
		clock+=delta*24.0/NIGHT_DURATION
		if clock>=24:
			clock-=24
			econ.next_day()
			_note(econ.last_day_report,6)
		weather_timer+=delta
		if weather_timer>55:
			weather_timer=0
			weather=rng.randi_range(0,2)
		market_timer+=delta
		if market_timer>=12:
			market_timer=0
			econ.market_tick()
	note_time=maxf(0.0,note_time-delta)
	light_timer+=delta
	if light_timer>0.7:
		light_timer=0
		town.update_weather(clock,weather,econ.quality,player.position)
		if underground.inside():town.rain.emitting=false
		for beam in driving_lights:
			beam.visible=clock<6.5 or clock>18.8 or weather==2
	save_timer+=delta
	if save_timer>18:
		save_timer=0
		econ.save_game()
	ui_timer+=delta
	if ui_timer>0.15:
		ui_timer=0
		_refresh_hud()
	if econ.net_worth()>=TARGET and not goal_shown:
		goal_shown=true
		_note("Objectif atteint ! Millionnaire. Continue à développer ton patrimoine.",10)
		econ.save_game()

func _pick_target(i: int) -> void:
	_target(town.jobs[i].pos)

func _target(p: Vector3) -> void:
	mission_target=p
	has_target=true

func _near(p: Vector3,r: float=4.0) -> bool:
	return Vector2(player.position.x-p.x,player.position.z-p.z).length()<=r

func _nearest_job() -> int:
	var result := -1
	var dist := 4.5
	for i in range(town.jobs.size()):
		var p: Vector3 = town.jobs[i].pos
		var d := Vector2(player.position.x-p.x,player.position.z-p.z).length()
		if d<dist:
			dist=d
			result=i
	return result

func _interact() -> void:
	if modal_kind!="":
		return
	if drive_mode:
		_note("Descends de la voiture pour interagir.")
		return
	if job_index>=0:
		_job_action()
		return
	if underground.site>=0 or underground.nearby()>=0:
		underground.interact()
		return
	var j := _nearest_job()
	if j>=0:
		_start_job(j)
	elif town.nearest_garage(player.position)>=0:
		_open_modal("garage")
	elif _near(town.estate_position):
		_open_modal("estate")
	elif _near(town.home_position):
		_open_modal("home")
	else:
		_note("Approche-toi d'un repère dans la ville.")

func _board_open() -> void:
	modal_kind="assembly"
	joystick.reset_pad()
	look_pad.reset_pad()
	joystick.hide()
	look_pad.hide()
	context_button.hide()
	car_button.hide()
	board=preload("res://scripts/assembly.gd").new()
	board.fixed=installed
	board.placed.connect(_piece)
	board.exit_board.connect(_board_close)
	ui.add_child(board)

func _board_close() -> void:
	if is_instance_valid(board):
		board.hide()
		board.queue_free()
		board=null
	context_button.show()
	car_button.show()
	_close_modal()

func _piece(i:int) -> void:
	job_step=installed.size()+1
	if job_index==1: town.furniture_parts[i].hide()
	if installed.size()==4:
		_board_close()
		_finish_job()

func _zone(p:Vector3,title:String) -> void:
	_target(p)
	minimap.zone=title
	if is_instance_valid(beacon): beacon.queue_free()
	beacon=Node3D.new()
	town.add_child(beacon)
	beacon.position=p
	var color:=Color("3efeb5") if title=="DÉPÔT" else Color("ffdb47")
	var glow:=StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=color
	glow.emission_enabled=true
	glow.emission=color
	glow.emission_energy_multiplier=.65
	var fill:StandardMaterial3D=glow.duplicate()
	fill.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	fill.albedo_color=Color(color,.27)
	fill.emission_enabled=false
	var circle:=town.cylinder(beacon,Vector3(0,.207,0),2.25,.017,fill)
	var disc:=circle.mesh as CylinderMesh
	disc.radial_segments=48
	var ring:=TorusMesh.new()
	ring.inner_radius=2.14
	ring.outer_radius=2.31
	var rim:=MeshInstance3D.new()
	rim.mesh=ring
	rim.material_override=glow
	rim.position.y=.23
	beacon.add_child(rim)
	var label:=Label3D.new()
	label.text="▼  "+title
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.position=Vector3(0,2.4,0)
	label.pixel_size=.012
	label.font_size=42
	label.outline_size=12
	label.modulate=color
	beacon.add_child(label)
	if title=="POMME":
		town.sphere(beacon,Vector3(0,.53,0),Vector3(.55,.53,.55),town.material(Color("d83620"),.32))
		town.cylinder(beacon,Vector3(0,.86,0),.029,.17,town.mats.wood)
	elif title=="TRI":
		town.cylinder(beacon,Vector3(0,.48,0),.16,.5,town.mats.metal)
	if is_instance_valid(parcel): parcel.queue_free()
	if title=="DÉPÔT":
		parcel=Node3D.new()
		person.add_child(parcel)
		town.box(parcel,Vector3(0,1.08,-.41),Vector3(.57,.48,.46),town.mats.cardboard)
		town.box(parcel,Vector3(0,1.325,-.41),Vector3(.08,.013,.47),town.mats.cream)
	_refresh_hud()

func _clear_job() -> void:
	if is_instance_valid(beacon): beacon.queue_free()
	if is_instance_valid(parcel): parcel.queue_free()
	minimap.zone=""
	installed=[]
	job_index=-1
	job_step=0
	has_target=false
	_refresh_hud()

func _kind() -> String:
	return town.jobs[job_index].kind if job_index>=0 else ""

func _collect_next() -> void:
	var j:Dictionary=town.jobs[job_index]
	var spots:=[Vector3(-3,0,2),Vector3(0,0,3.3),Vector3(3,0,2)]
	_zone(j.pos+spots[job_step-1],"POMME" if j.kind=="harvest" else "TRI")

func _start_job(i:int) -> void:
	if cooldowns[i]>0:
		_note("Client occupé. Choisis un autre repère.")
		return
	job_index=i
	job_step=1
	var j:Dictionary=town.jobs[i]
	_target(j.pos)
	match j.kind:
		"lawn":
			lawn_done.clear()
			for tile in town.lawn_tiles: tile.material_override=town.mats.long_grass
			_target(Vector3(-21,0,26))
			_note("Marche sur les 12 carrés d'herbe.")
		"furniture":
			installed=[]
			if i==1:
				for part in town.furniture_parts: part.show()
			_board_open()
		"wash": _note("Nettoie la voiture en 8 passages.")
		"moving","delivery":
			_zone(j.drop,"DÉPÔT")
			_note("Entre dans le cercle vert et touche Déposer.")
		"harvest","recycle":
			_collect_next()
			_note("Ramasse les trois objets signalés en jaune.")

func _job_action() -> void:
	var j:Dictionary=town.jobs[job_index]
	match j.kind:
		"lawn": _note("Passe sur les carrés encore foncés.")
		"furniture":
			if _near(j.pos,5): _board_open()
			else: _note("Retourne à l'atelier.")
		"wash":
			if not _near(j.pos,5):
				_note("Retourne à la voiture.")
				return
			job_step+=1
			if job_step>=9: _finish_job()
		"delivery","moving","harvest","recycle":
			if not _near(mission_target,2.25):
				_note("Entre dans le cercle indiqué sur la carte.")
				return
			if j.kind=="delivery" or (j.kind=="moving" and job_step==5):
				_finish_job()
			elif j.kind=="moving":
				job_step+=1
				if job_step%2==0:
					_zone(j.pos,"RETRAIT")
					_note("Retourne au cercle jaune pour le prochain carton.")
				else:
					_zone(j.drop,"DÉPÔT")
			elif job_step==3: _finish_job()
			else:
				job_step+=1
				_collect_next()

func _finish_job() -> void:
	if job_index<0:
		return
	var j: Dictionary=town.jobs[job_index]
	var bonus := minf(1.5,1.0+float(econ.reputation)*0.006)
	var reward := roundf(float(j.reward)*bonus)
	econ.earned(reward)
	cooldowns[job_index]=25
	_note("%s terminé : +%.0f €" % [j.name,reward],5)
	_clear_job()
	econ.save_game()

func _note(t: String,seconds: float=4.0) -> void:
	last_note=t
	note_time=seconds
	if is_instance_valid(toast_label):
		toast_label.text=t

func _money(n: float) -> String:
	return "%d €" % roundi(n)

func _refresh_hud() -> void:
	cash_label.text=_money(econ.cash)
	worth_label.text="Patrimoine : "+_money(econ.net_worth())
	var h:=floori(clock)
	var minute:=floori((clock-h)*60)
	stats_label.text="Jour %d   %02d:%02d   •   %s\nRéputation %d  |  Objectif : 1 000 000 €  (%.1f %%)" % [econ.day,h,minute,WEATHER_NAMES[weather],econ.reputation,clampf(econ.net_worth()/TARGET*100,0,100)]
	var nearby := _nearest_job()
	if drive_mode:
		context_button.text="Descends pour agir"
	elif job_index>=0:
		context_button.text={"lawn":"Tondre","furniture":"Assembler","wash":"Nettoyer","delivery":"Déposer","moving":"Déposer" if job_step%2==1 else "Prendre","recycle":"Ramasser","harvest":"Récolter"}[_kind()]
	elif underground.site>=0 or underground.nearby()>=0:
		context_button.text=underground.action()
	elif nearby>=0:
		context_button.text="Travailler • %d €" % town.jobs[nearby].reward
	elif town.nearest_garage(player.position)>=0:
		context_button.text="Garage"
	elif _near(town.estate_position):
		context_button.text="Agence"
	elif _near(town.home_position):
		context_button.text="Maison"
	else:
		context_button.text="Interagir"
	if is_instance_valid(underground.loan):
		car_button.text="Descendre • %d km/h" % roundi(vehicle_speed*3.6) if drive_mode else "Voiture de prêt"
	elif drive_mode:
		car_button.text="Descendre • %d km/h\nCarburant %d%%" % [roundi(vehicle_speed*3.6),roundi(econ.fuel)]
	elif econ.fleet_count()>0:
		car_button.text="Monter • %d voiture%s" % [econ.fleet_count(),"s" if econ.fleet_count()>1 else ""]
	else:
		car_button.text="Voiture"
	toast_label.text=last_note if note_time>0 else ""
	mission_label.text="Explore la ville • Téléphone pour trouver une activité."
	job_bar.visible=job_index>=0
	var progress:=0.0
	match _kind():
		"lawn":
			mission_label.text="Pelouse • %d / 12" % lawn_done.size()
			progress=lawn_done.size()/12.0
		"furniture":
			mission_label.text="Étagère • %d / 4 pièces" % installed.size()
			progress=installed.size()/4.0
		"wash":
			mission_label.text="Lavage • %d / 8" % (job_step-1)
			progress=(job_step-1)/8.0
		"delivery","moving":
			mission_label.text=("Colis" if _kind()=="delivery" else "Carton %d / 3" % (int(job_step/2.0)+1)) + (" • Dépose dans le cercle vert" if job_step%2==1 else " • Retrait au cercle jaune")
			progress=.5 if _kind()=="delivery" else job_step/6.0
		"recycle","harvest":
			mission_label.text=("Déchets" if _kind()=="recycle" else "Pommes")+" • %d / 3" % (job_step-1)
			progress=(job_step-1)/3.0
		_:
			if nearby>=0: mission_label.text=town.jobs[nearby].name
	if underground.site>=0:
		mission_label.text=underground.hud()
		job_bar.visible=true
		progress=underground.timer/underground.duration
	minimap.yaw=camera_yaw
	job_bar.value=progress*100
	minimap.player_pos=player.position
	minimap.objective=mission_target
	minimap.objective_visible=has_target
	minimap.vehicle_markers.clear()
	if is_instance_valid(underground.loan) and not drive_mode:
		minimap.vehicle_markers.append(underground.loan.position)
	for node in parked_cars.values():
		if is_instance_valid(node) and node.visible:
			minimap.vehicle_markers.append(node.position)
	minimap.queue_redraw()
	if has_target:
		var d := mission_target-player.position
		var local_d := d.rotated(Vector3.UP,-camera_yaw)
		var heading := "↑" if local_d.z<0 else "↓"
		if absf(local_d.x)>absf(local_d.z)*1.3:
			heading="→" if local_d.x>0 else "←"
		guide_label.text="%s  REPÈRE  •  %d m" % [heading,roundi(Vector2(d.x,d.z).length())]
	else:
		guide_label.text="LIFE MONEY  •  Quartier Rivage"
	compass.text=["N","E","S","O"][posmod(roundi(-camera_yaw/(PI/2)),4)]

func _style(bg: Color, radius: int=13, border: Color=Color(0.25,0.44,0.48,0.8)) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left=15
	s.content_margin_right=15
	s.content_margin_top=8
	s.content_margin_bottom=8
	return s

func _text(parent: Control, content: String, font_size: int=20, color: Color=Color.WHITE) -> Label:
	var l:=Label.new()
	l.text=content
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

func _button(parent: Control, title: String, fn: Callable, strong: bool=false) -> Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(0,48)
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_stylebox_override("normal",_style(Color(0.10,0.46,0.39,0.96) if strong else Color(0.09,0.17,0.21,0.94)))
	b.add_theme_stylebox_override("hover",_style(Color(0.15,0.35,0.39)))
	b.add_theme_stylebox_override("pressed",_style(Color(0.20,0.58,0.48)))
	b.add_theme_stylebox_override("focus",_style(Color(0.12,0.23,0.30),13,Color(0.4,0.8,0.7)))
	b.pressed.connect(fn)
	parent.add_child(b)
	return b

func _panel(parent: Control,p: Vector2,d: Vector2) -> PanelContainer:
	var panel:=PanelContainer.new()
	panel.position=p
	panel.size=d
	panel.add_theme_stylebox_override("panel",_style(Color(0.025,0.075,0.11,0.89)))
	parent.add_child(panel)
	return panel

func _build_ui() -> void:
	var fx:=CanvasLayer.new()
	fx.layer=1
	add_child(fx)
	blur_rect=ColorRect.new()
	blur_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	blur_mat=ShaderMaterial.new()
	blur_mat.shader=preload("res://shaders/blur.gdshader")
	blur_rect.material=blur_mat
	fx.add_child(blur_rect)
	blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur_rect.hide()
	var hud:=CanvasLayer.new()
	hud.layer=2
	add_child(hud)
	ui=Control.new()
	hud.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var left:=_panel(ui,Vector2(22,18),Vector2(310,105))
	var money_v:=VBoxContainer.new()
	left.add_child(money_v)
	_text(money_v,"LIFE MONEY   /   SOLDE",15,Color(0.53,0.84,0.77))
	cash_label=_text(money_v,"500 €",32,Color(0.55,1,0.77))
	worth_label=_text(money_v,"Patrimoine",17)
	var top:=_panel(ui,Vector2(350,18),Vector2(540,93))
	var topv:=VBoxContainer.new()
	top.add_child(topv)
	stats_label=_text(topv,"",18)
	guide_label=_text(topv,"",22,Color(1,0.86,0.48))
	var phone:=_button(ui,"Téléphone",func(): _open_modal("phone"),true)
	phone.position=Vector2(1045,18)
	phone.size=Vector2(211,58)
	perf_label=_text(ui,"",17,Color(.91,1,.97))
	perf_label.position=Vector2(902,36)
	perf_label.add_theme_color_override("font_outline_color",Color(.02,.04,.05,.95))
	perf_label.add_theme_constant_override("outline_size",5)
	compass=_text(ui,"N",23)
	compass.position=Vector2(1209,90)
	var note:=_panel(ui,Vector2(345,124),Vector2(555,57))
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	toast_label=_text(note,"",18,Color(1,0.9,0.63))
	var task:=_panel(ui,Vector2(345,592),Vector2(555,108))
	task.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var task_v:=VBoxContainer.new()
	task.add_child(task_v)
	mission_label=_text(task_v,"",20)
	job_bar=ProgressBar.new()
	job_bar.max_value=100
	job_bar.show_percentage=false
	job_bar.custom_minimum_size.y=15
	job_bar.add_theme_stylebox_override("background",_style(Color(0.15,0.22,0.26),4))
	job_bar.add_theme_stylebox_override("fill",_style(Color(0.32,0.84,0.63),4))
	task_v.add_child(job_bar)
	joystick=Joystick.new()
	joystick.pad_label="DÉPLACEMENT"
	joystick.position=Vector2(24,480)
	joystick.size=Vector2(200,200)
	ui.add_child(joystick)
	var nav:=_button(ui,"Missions",func(): _open_modal("jobs"))
	nav.position=Vector2(22,137)
	nav.size=Vector2(182,46)
	minimap=Minimap.new()
	minimap.position=Vector2(22,195)
	minimap.size=Vector2(220,220)
	ui.add_child(minimap)
	minimap.setup(town,Vehicles.GARAGE_CENTERS)
	minimap.select_point.connect(_map_pick)
	context_button=_button(ui,"Interagir",_interact,true)
	context_button.position=Vector2(1013,322)
	context_button.size=Vector2(242,69)
	car_button=_button(ui,"Voiture",_toggle_car)
	car_button.position=Vector2(1013,399)
	car_button.size=Vector2(242,68)
	look_pad=Joystick.new()
	look_pad.pad_label="CAMÉRA"
	look_pad.pad_color=Color(1.0,.72,.28,.96)
	look_pad.position=Vector2(1033,480)
	look_pad.size=Vector2(200,200)
	ui.add_child(look_pad)
	modal=_panel(ui,Vector2(205,96),Vector2(870,530))
	modal.add_theme_stylebox_override("panel",_style(Color(0.025,0.08,0.115,0.99),20,Color(0.36,0.71,0.65)))
	var modal_v:=VBoxContainer.new()
	modal.add_child(modal_v)
	var close:=_button(modal_v,"FERMER  ×",_close_modal)
	close.size_flags_horizontal=Control.SIZE_SHRINK_END
	modal_scroll=ScrollContainer.new()
	modal_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	modal_scroll.custom_minimum_size=Vector2(800,420)
	modal_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	modal_v.add_child(modal_scroll)
	modal_list=VBoxContainer.new()
	modal_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	modal_list.add_theme_constant_override("separation",10)
	modal_scroll.add_child(modal_list)
	modal.hide()

func _close_modal() -> void:
	modal_kind=""
	modal.hide()
	joystick.reset_pad()
	joystick.show()
	look_pad.reset_pad()
	look_pad.show()

func _open_modal(kind: String) -> void:
	if modal_kind=="assembly": return
	if underground.site>=0:kind="underground"
	minimap.expanded=false
	minimap.position=Vector2(22,195)
	minimap.size=Vector2(220,220)
	modal_kind=kind
	joystick.reset_pad()
	joystick.hide()
	look_pad.reset_pad()
	look_pad.hide()
	for c in modal_list.get_children():
		modal_list.remove_child(c)
		c.queue_free()
	modal.show()
	modal_scroll.scroll_vertical=0
	match kind:
		"underground":
			underground.menu()
		"phone":
			_title("TON TÉLÉPHONE","Solde : "+_money(econ.cash)+"   •   Patrimoine : "+_money(econ.net_worth()))
			_button(modal_list,"Missions et carte",func(): _open_modal("jobs"),true)
			_button(modal_list,"Marché noir • Cambriolages et vente de Nox",func(): _open_modal("underground"))
			_button(modal_list,"Bourse et portefeuille",func(): _open_modal("market"))
			_button(modal_list,"Immobilier et loyers",func(): _open_modal("estate"))
			_button(modal_list,"Voitures et garages • %d/%d places" % [econ.fleet_count(),econ.capacity()],func(): _open_modal("garage"))
			_button(modal_list,"Journal de progression",func(): _open_modal("progress"))
			_button(modal_list,"Réglages graphiques et sauvegarde",func(): _open_modal("settings"))
		"jobs":
			_title("MISSIONS","Orange : transport   •   Violet : atelier   •   Vert : nature   •   Bleu : services")
			if job_index>=0:
				_button(modal_list,"Annuler la mission en cours",_cancel_job)
			var order:=range(town.jobs.size())
			order.sort_custom(func(a,b):return player.position.distance_squared_to(town.jobs[a].pos)<player.position.distance_squared_to(town.jobs[b].pos))
			for i in order:
				var j: Dictionary=town.jobs[i]
				_button(modal_list,"%s   •   %d m   •   +%d €   %s" % [j.name,roundi(player.position.distance_to(j.pos)),j.reward,"(client occupé)" if cooldowns[i]>0 else ""],_navigate.bind(town.jobs[i].pos))
			_button(modal_list,"Repère : agence immobilière",_navigate.bind(town.estate_position))
			_button(modal_list,"Repère : garage",_navigate.bind(town.garage_position))
			_button(modal_list,"Repère : maison",_navigate.bind(town.home_position))
		"market":
			_title("BOURSE • MARCHÉ FICTIF",econ.market_news+" Les cours évoluent toutes les 12 secondes de jeu.")
			for i in range(3):
				_text(modal_list,"%s   |   Cours %.2f €   |   Actions : %d   |   Valeur %s" % [Economy.COMPANIES[i],econ.prices[i],econ.shares[i],_money(econ.prices[i]*econ.shares[i])],20,Color(0.75,0.93,0.88))
				var line:=HBoxContainer.new()
				modal_list.add_child(line)
				for qty in [1,5,25]:
					var b:=_button(line,"Acheter %d" % qty,_buy_stock.bind(i,qty))
					b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				var sell:=_button(line,"Tout vendre",_sell_stock.bind(i))
				sell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			_text(modal_list,"Simulation uniquement : les performances futures ne sont pas garanties.",16,Color(0.7,0.8,0.83))
		"estate":
			_title("PATRIMOINE IMMOBILIER","Achète, rénove, perçois des loyers chaque jour. Les prix fluctuent et les logements peuvent rester vacants.")
			for i in range(econ.homes.size()):
				var price: float=econ.property_value(i)
				var cost:=roundf(float(Economy.PRICES[i])*0.12)
				_text(modal_list,"%s   |   %s   |   Loyer %.0f €/jour %s" % [Economy.IDENTITIES[i],_money(price),econ.rent(i),"• Possédé" if econ.homes[i] else ""],20,Color(0.75,0.93,0.88))
				if not econ.homes[i]:
					_button(modal_list,"Acheter "+_money(price),_buy_home.bind(i))
				else:
					var line:=HBoxContainer.new()
					modal_list.add_child(line)
					if not econ.renovated[i]:
						var b:=_button(line,"Rénover "+_money(cost),_renovate.bind(i))
						b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
					var sell:=_button(line,"Revendre "+_money(price*0.95),_sell_home.bind(i))
					sell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		"garage":
			_title("CENTRE AUTOMOBILE","Collection : %d véhicules • %d places • %s disponibles" % [econ.fleet_count(),econ.capacity(),_money(econ.cash)])
			_button(modal_list,"Concessionnaire • 12 voitures",func(): _open_modal("dealer"),true)
			_button(modal_list,"Ma collection • conduire, ranger, vendre",func(): _open_modal("fleet"))
			_button(modal_list,"Acheter et gérer mes garages",func(): _open_modal("garages"))
			_button(modal_list,"Se rendre au concessionnaire",_navigate.bind(town.garage_position))
		"dealer":
			_title("CONCESSIONNAIRE","Plus une voiture coûte cher, plus elle accélère fort et atteint une vitesse élevée. Les places de rangement sont limitées.")
			_button(modal_list,"Retour au centre automobile",func(): _open_modal("garage"))
			for i in range(Vehicles.NAMES.size()):
				_text(modal_list, "%s • %s • %s" % [Vehicles.NAMES[i],Vehicles.TYPES[i],_money(Vehicles.PRICES[i])],22,Color(0.75,0.96,0.89))
				_text(modal_list,"%d ch   |   %d km/h max   |   %.1f m/s²   |   %.0f €/jour" % [Vehicles.HORSEPOWER[i],Vehicles.actual_kmh(i),Vehicles.ACCELERATION[i],Vehicles.daily_cost(i)],18)
				var b:=_button(modal_list,"Déjà dans ta collection" if econ.owned_cars[i] else "Acheter "+_money(Vehicles.PRICES[i]),_buy_vehicle.bind(i),not econ.owned_cars[i] and econ.cash>=Vehicles.PRICES[i] and econ.free_slot()>=0)
				b.disabled=econ.owned_cars[i]
		"fleet":
			_title("MA COLLECTION","%d/%d places utilisées. Choisis une voiture pour la retrouver, la ravitailler ou la ranger." % [econ.fleet_count(),econ.capacity()])
			_button(modal_list,"Retour au centre automobile",func(): _open_modal("garage"))
			if econ.fleet_count()==0:
				_text(modal_list,"Aucune voiture pour le moment.",22)
				_button(modal_list,"Voir les voitures à vendre",func(): _open_modal("dealer"),true)
			for i in range(econ.owned_cars.size()):
				if not econ.owned_cars[i]:
					continue
				var g:=Vehicles.garage_for_slot(econ.car_slots[i])
				_text(modal_list,"%s • %d ch • %s  %s" % [Vehicles.NAMES[i],Vehicles.HORSEPOWER[i],Vehicles.GARAGE_NAMES[g],"(en conduite)" if drive_mode and econ.car==i else ""],20,Color(0.75,0.96,0.89))
				_button(modal_list,"Gérer • carburant %d%%" % roundi(econ.car_fuels[i]),_vehicle_detail.bind(i))
		"vehicle":
			var i:=fleet_detail_id
			if i<0 or not econ.owned_cars[i]:
				_open_modal("fleet")
				return
			var g:=Vehicles.garage_for_slot(econ.car_slots[i])
			_title(Vehicles.NAMES[i],"%s • %d ch • %d km/h max • carburant %d%%" % [Vehicles.TYPES[i],Vehicles.HORSEPOWER[i],Vehicles.actual_kmh(i),roundi(econ.car_fuels[i])])
			_text(modal_list,"Place réservée : "+Vehicles.GARAGE_NAMES[g]+" • n°"+str(econ.car_slots[i]+1),20)
			_button(modal_list,"Retour à ma collection",func(): _open_modal("fleet"))
			_button(modal_list,"Localiser et rejoindre",_locate_vehicle.bind(i),true)
			_button(modal_list,"Faire le plein • "+_money(Vehicles.fuel_cost(i,econ.car_fuels[i])),_refuel_vehicle.bind(i))
			_text(modal_list,"Rangement : le service de voiturier ramène la voiture à la place sélectionnée.",18)
			for k in range(econ.garages.size()):
				if econ.garages[k]:
					var available:=econ.free_slot(k,i)>=0
					var b:=_button(modal_list,"Ranger • %s (%d/%d)" % [Vehicles.GARAGE_NAMES[k],econ.garage_used(k),Vehicles.GARAGE_CAPACITIES[k]],_store_vehicle.bind(i,k))
					b.disabled=not available or drive_mode
			_button(modal_list,"Revendre • "+_money(float(Vehicles.PRICES[i])*0.70),func(): _open_modal("sell_vehicle"))
		"sell_vehicle":
			var i:=fleet_detail_id
			_title("REVENDRE CE VÉHICULE ?","%s • %s crédités sur ton compte • la place sera libérée." % [Vehicles.NAMES[i],_money(roundf(float(Vehicles.PRICES[i])*0.70))])
			_button(modal_list,"Confirmer la revente",_sell_vehicle.bind(i))
			_button(modal_list,"Annuler",func(): _open_modal("vehicle"),true)
		"garages":
			_title("MES GARAGES","%d places au total, %d utilisées. Chaque voiture occupe une place même en circulation." % [econ.capacity(),econ.fleet_count()])
			_button(modal_list,"Retour au centre automobile",func(): _open_modal("garage"))
			for i in range(Vehicles.GARAGE_NAMES.size()):
				_text(modal_list,"%s • %d places • %s" % [Vehicles.GARAGE_NAMES[i],Vehicles.GARAGE_CAPACITIES[i],"Possédé" if econ.garages[i] else _money(Vehicles.GARAGE_PRICES[i])],24,Color(0.75,0.96,0.89))
				if econ.garages[i]:
					_text(modal_list,"%d / %d occupées" % [econ.garage_used(i),Vehicles.GARAGE_CAPACITIES[i]],18)
					for car_id in range(econ.owned_cars.size()):
						if econ.owned_cars[car_id] and Vehicles.garage_for_slot(econ.car_slots[car_id])==i:
							_button(modal_list,"Gérer "+Vehicles.NAMES[car_id],_vehicle_detail.bind(car_id))
				else:
					_button(modal_list,"Acheter "+_money(Vehicles.GARAGE_PRICES[i]),_buy_garage.bind(i),econ.cash>=Vehicles.GARAGE_PRICES[i])
				_button(modal_list,"Localiser ce garage",_navigate.bind(Vehicles.GARAGE_CENTERS[i]))
		"home":
			_title("TA MAISON","Repose-toi jusqu'au prochain jour, ou continue d'explorer.")
			_button(modal_list,"Dormir jusqu'à demain",_sleep,true)
			_button(modal_list,"Sauvegarder",_save_and_close)
		"progress":
			_title("DE 500 € À MILLIONNAIRE","Patrimoine : "+_money(econ.net_worth())+"   |   Missions : "+str(econ.jobs))
			for amount in [1000,5000,10000,50000,100000,500000,1000000]:
				_text(modal_list,("✓  " if econ.net_worth()>=amount else "○  ")+_money(amount),26)
			if econ.last_day_report!="":
				_text(modal_list,econ.last_day_report,18)
		"settings":
			_title("RÉGLAGES","4K fixe et Fluidité sont actifs pour cette session.")
			for i in range(3):
				_button(modal_list,["Économie • 30 FPS • 48 m","Équilibré • 45 FPS • 64 m • résolution auto","Ultra • 60 FPS • 80 m • résolution auto"][i]+("  ✓" if econ.quality==i and not is_instance_valid(uhd_view) else ""),_set_quality.bind(i))
			_button(modal_list,"4K fixe • caméra stabilisée • 60 FPS max"+("  ✓" if is_instance_valid(uhd_view) and not adaptive else ""),_set_quality.bind(3))
			_button(modal_list,"Fluidité • 720p à 4K • cible 60 FPS"+("  ✓" if adaptive else ""),_set_quality.bind(4))
			_button(modal_list,"Sauvegarder la partie",_save_and_close)
			_button(modal_list,"Retour au téléphone",func(): _open_modal("phone"))

func _title(title: String,subtitle: String) -> void:
	_text(modal_list,title,29,Color(0.51,0.94,0.78))
	_text(modal_list,subtitle,19,Color(0.77,0.86,0.88))
	if last_note!="" and note_time>0:
		_text(modal_list,last_note,17,Color(1.0,0.86,0.48))

func _buy_stock(i: int, qty: int) -> void:
	var price: float=econ.prices[i]*qty*1.005
	if econ.pay(price):
		econ.shares[i]+=qty
		_note("Achat effectué : "+_money(price))
		econ.save_game()
	else:
		_note("Solde insuffisant.")
	_open_modal("market")

func _sell_stock(i: int) -> void:
	if econ.shares[i]>0:
		var total: float=econ.prices[i]*econ.shares[i]*0.995
		econ.cash+=total
		econ.shares[i]=0
		_note("Vente : +"+_money(total))
		econ.save_game()
	else:
		_note("Aucune action à vendre.")
	_open_modal("market")

func _buy_home(i: int) -> void:
	if not econ.homes[i] and econ.pay(econ.property_value(i)):
		econ.homes[i]=true
		econ.renovated[i]=false
		_note("Bien acheté ! Les loyers arrivent à chaque nouveau jour.")
		econ.save_game()
	else:
		_note("Achat impossible : solde insuffisant ou bien déjà possédé.")
	_open_modal("estate")

func _sell_home(i: int) -> void:
	if econ.homes[i]:
		var value: float=econ.property_value(i)*0.95
		econ.cash+=value
		econ.homes[i]=false
		econ.renovated[i]=false
		econ.save_game()
		_note("Bien revendu : "+_money(value))
	_open_modal("estate")

func _renovate(i: int) -> void:
	if econ.homes[i] and not econ.renovated[i] and econ.pay(roundf(float(Economy.PRICES[i])*0.12)):
		econ.renovated[i]=true
		econ.save_game()
		_note("Rénovation terminée : valeur et loyers augmentés.")
	else:
		_note("Solde insuffisant ou rénovation indisponible.")
	_open_modal("estate")

func _buy_vehicle(i: int) -> void:
	if econ.owned_cars[i]:
		_note("Tu possèdes déjà ce modèle.")
	elif drive_mode:
		_note("Descends de ta voiture avant un nouvel achat.")
	elif econ.free_slot()<0:
		_note("Toutes tes places sont occupées. Achète un garage ou vends un véhicule.")
	elif econ.buy_vehicle(i):
		_refresh_cars()
		var node: Node3D=parked_cars[i]
		if job_index<0: _target(node.position)
		_note(Vehicles.NAMES[i]+" achetée ! Retrouve-la dans Ma collection.")
	else:
		_note("Solde insuffisant.")
	_open_modal("dealer")

func _buy_garage(i: int) -> void:
	if econ.buy_garage(i):
		_refresh_cars()
		_note(Vehicles.GARAGE_NAMES[i]+" acheté : +%d places." % Vehicles.GARAGE_CAPACITIES[i])
	else:
		_note("Garage déjà possédé ou solde insuffisant.")
	_open_modal("garages")

func _vehicle_detail(i: int) -> void:
	fleet_detail_id=i
	_open_modal("vehicle")

func _locate_vehicle(i: int) -> void:
	if drive_mode:
		_note("Tu dois descendre de ta voiture pour changer de véhicule.")
		_open_modal("vehicle")
		return
	if not parked_cars.has(i):
		return
	econ.car=i
	econ.save_game()
	var node: Node3D=parked_cars[i]
	_navigate(node.position)

func _store_vehicle(i: int,g: int) -> void:
	if drive_mode:
		_note("Arrête-toi et descends d'abord de la voiture.")
	elif econ.store_vehicle(i,g):
		_refresh_cars()
		_note(Vehicles.NAMES[i]+" rangée dans "+Vehicles.GARAGE_NAMES[g]+".")
	else:
		_note("Garage plein ou inaccessible.")
	_open_modal("vehicle")

func _sell_vehicle(i: int) -> void:
	if drive_mode:
		_note("Descends d'abord de ta voiture.")
		_open_modal("vehicle")
		return
	econ.sell_vehicle(i)
	_refresh_cars()
	_note("Voiture revendue : "+Vehicles.NAMES[i]+". Une place a été libérée.")
	_open_modal("fleet")

func _refuel_vehicle(i: int) -> void:
	if econ.owned_cars[i] and econ.pay(Vehicles.fuel_cost(i,econ.car_fuels[i])):
		econ.car_fuels[i]=100
		econ.save_game()
		_note("Réservoir plein : "+Vehicles.NAMES[i]+".")
	else:
		_note("Solde insuffisant.")
	_open_modal("vehicle")

func _sleep() -> void:
	if job_index>=0:
		_note("Termine ou annule la mission avant de dormir.")
		_close_modal()
		return
	econ.next_day()
	clock=8.0
	weather=rng.randi_range(0,2)
	_close_modal()
	_note(econ.last_day_report,7)

func _apply_quality() -> void:
	camera.far=Town.VIEW_DISTANCE[econ.quality]
	render_scale=MAX_SCALE[econ.quality]
	Engine.max_fps=[30,45,60][econ.quality]
	town.update_weather(clock,weather,econ.quality,player.position)
	var mobile_render:=RenderingServer.get_current_rendering_method()!="gl_compatibility"
	if mobile_render:
		get_viewport().scaling_3d_scale=render_scale
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED
		get_viewport().screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if econ.quality>0 else Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		get_viewport().msaa_3d=Viewport.MSAA_DISABLED

func _build_camera_blur() -> void:
	camera_blur=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(2,2)
	camera_blur.mesh=quad
	camera_blur.layers=2
	camera_blur_mat=ShaderMaterial.new()
	camera_blur_mat.shader=preload("res://shaders/camera_motion.gdshader")
	camera_blur_mat.render_priority=10
	camera_blur.material_override=camera_blur_mat
	camera_blur.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera_blur.extra_cull_margin=1000
	camera.add_child(camera_blur)
	camera_blur.hide()

func _add_headlights() -> void:
	driving_lights.clear()
	for side in [-1,1]:
		var beam:=SpotLight3D.new()
		beam.position=Vector3(side*0.6,0.70,-1.92)
		beam.rotation_degrees=Vector3(-6,side*3,0)
		beam.light_color=Color(1.0,0.92,0.77)
		beam.light_energy=2.3
		beam.spot_range=28.0
		beam.spot_angle=28.0
		beam.shadow_enabled=false
		beam.visible=clock<6.5 or clock>18.8 or weather==2
		car_visual.add_child(beam)
		driving_lights.append(beam)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_instance_valid(joystick): joystick.reset_pad()
		if is_instance_valid(look_pad): look_pad.reset_pad()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_WM_CLOSE_REQUEST:
		econ.save_game()

func _map_pick(p:Vector3) -> void:
	if job_index>=0 or underground.site>=0:
		_note("Mission en cours. Son repère reste actif.")
		return
	_target(p)
	var stop:=underground.STOPS.find(p)
	if stop>=0:
		_note(underground.NAMES[stop]+" • Marché noir")
		return
	for j in town.jobs:
		if j.pos==p:
			_note(j.name+" • "+_money(j.reward))
			return
	_note("Destination sélectionnée.")

func _navigate(p: Vector3) -> void:
	if job_index>=0:
		_note("Termine ou annule la mission en cours pour changer de destination.")
		_close_modal()
		return
	_target(p)
	_close_modal()

func _cancel_job() -> void:
	_clear_job()
	_close_modal()

func _save_and_close() -> void:
	econ.save_game()
	_note("Progression sauvegardée.")
	_close_modal()

func _render_uhd(enabled: bool) -> void:
	if enabled:
		camera_blur.hide()
		blur_rect.hide()
		if not adaptive: _reset_orbit()
	if enabled==is_instance_valid(uhd_view):
		return
	if enabled:
		uhd_view=SubViewport.new()
		uhd_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		uhd_view.size=Vector2i(3840,2160)
		uhd_view.world_3d=get_world_3d()
		uhd_view.scaling_3d_scale=1.0
		uhd_view.msaa_3d=Viewport.MSAA_DISABLED
		uhd_view.handle_input_locally=false
		add_child(uhd_view)
		camera.reparent(uhd_view,false)
		camera.current=true
		get_viewport().disable_3d=true
		uhd_screen=TextureRect.new()
		uhd_screen.mouse_filter=Control.MOUSE_FILTER_IGNORE
		uhd_screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		uhd_screen.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
		uhd_screen.texture=uhd_view.get_texture()
		add_child(uhd_screen)
		uhd_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		Engine.max_fps=60
	else:
		get_viewport().disable_3d=false
		camera.reparent(self,false)
		camera.current=true
		uhd_screen.texture=null
		uhd_screen.queue_free()
		uhd_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		uhd_view.queue_free()
		uhd_view=null
		Engine.max_fps=[30,45,60][econ.quality]

func _set_quality(i: int) -> void:
	econ.quality=mini(i,2)
	_apply_quality()
	adaptive=i==4
	scale_step=3 if adaptive else 0
	frame_elapsed=0.0
	frame_count=0
	smooth_windows=0
	_render_uhd(i>=3)
	if i>=3:
		uhd_view.size=SIZES[scale_step]
		Engine.max_fps=60
	econ.save_game()
	_open_modal("settings")

func _jacket(cloth:Material,trim:Material) -> void:
	# Elliptical sections from waistband to neck, with a separate collar and zip.
	var rings: Array[Vector3]=[Vector3(.91,.18,.123),Vector3(.97,.197,.137),Vector3(1.035,.188,.128),Vector3(1.12,.181,.121),Vector3(1.30,.215,.147),Vector3(1.4,.239,.132),Vector3(1.458,.211,.108),Vector3(1.51,.098,.09)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(rings.size()-1):
		var r:=rings[i]
		var q:=rings[i+1]
		for k in range(32):
			var u:=float(k)*TAU/32
			var v:=float(k+1)*TAU/32
			var a:=Vector3(cos(u)*r.y,r.x,sin(u)*r.z)
			var b:=Vector3(cos(v)*r.y,r.x,sin(v)*r.z)
			var c:=Vector3(cos(u)*q.y,q.x,sin(u)*q.z)
			var d:=Vector3(cos(v)*q.y,q.x,sin(v)*q.z)
			for vertex in [a,b,c,b,d,c]:
				st.add_vertex(vertex)
		var zip:=town.box(person,Vector3(0,(r.x+q.x)*.5,-(r.z+q.z)*.5-.003),Vector3(.012,Vector2(q.x-r.x,q.z-r.z).length(),.007),trim)
		zip.rotation.x=atan2(r.z-q.z,q.x-r.x)
	st.index()
	st.generate_normals()
	var jacket:=MeshInstance3D.new()
	jacket.mesh=st.commit()
	jacket.material_override=cloth
	person.add_child(jacket)
	town.cylinder(person,Vector3(0,1.505,0),.106,.084,cloth)
	town.box(person,Vector3(0,1.405,-.146),Vector3(.016,.047,.01),town.mats.metal)

func _sculpt_head(skin:Material,hair:Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections: Array[Vector4]=[Vector4(1.553,.021,.036,-.072),Vector4(1.573,.069,.083,-.045),Vector4(1.61,.105,.118,-.017),Vector4(1.658,.128,.139,0),Vector4(1.687,.136,.142,.003),Vector4(1.722,.135,.138,.005),Vector4(1.753,.137,.146,.003),Vector4(1.795,.131,.14,.006),Vector4(1.84,.113,.11,.012),Vector4(1.86,.015,.022,.01)]
	for i in range(sections.size()-1):
		var r:=sections[i]
		var q:=sections[i+1]
		for k in range(40):
			var u:=float(k)*TAU/40
			var v:=float(k+1)*TAU/40
			var a:=Vector3(cos(u)*r.y,r.x,sin(u)*r.z+r.w)
			var b:=Vector3(cos(v)*r.y,r.x,sin(v)*r.z+r.w)
			var c:=Vector3(cos(u)*q.y,q.x,sin(u)*q.z+q.w)
			var d:=Vector3(cos(v)*q.y,q.x,sin(v)*q.z+q.w)
			for vertex in [a,b,c,b,d,c]:
				st.add_vertex(vertex)
	st.index()
	st.generate_normals()
	var face:=MeshInstance3D.new()
	face.mesh=st.commit()
	face.material_override=skin
	person.add_child(face)
	var locks:Array[Transform3D]=[]
	for i in range(54):
		var theta:=i*2.39996
		var h:=float(i)/54.0
		var radius:=sqrt(1.0-h*h)
		var pos:=Vector3(.128*cos(theta)*radius,1.797+.082*h,.021+.127*sin(theta)*radius)
		locks.append(Transform3D(Basis(Vector3.UP,theta).scaled(Vector3(.039,.039,.068)),pos))
	var curls:=MultiMesh.new()
	curls.transform_format=MultiMesh.TRANSFORM_3D
	var strand:=SphereMesh.new()
	strand.radial_segments=8
	strand.rings=4
	strand.material=hair
	curls.mesh=strand
	curls.instance_count=locks.size()
	for i in range(locks.size()): curls.set_instance_transform(i,locks[i])
	var cut:=MultiMeshInstance3D.new()
	cut.multimesh=curls
	cut.visibility_range_end=12
	person.add_child(cut)
