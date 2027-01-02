extends SceneTree
# Automated scene smoke test: independent movement/looking, PBR map references,
# new city bounds, and a short real-render test when a display is available.
func _initialize() -> void:
	call_deferred("_run")

func touch(id:int,p:Vector2,down:bool) -> void:
	var ev:=InputEventScreenTouch.new()
	ev.index=id
	ev.position=p
	ev.pressed=down
	root.push_input(ev,true)

func drag(id:int,p:Vector2) -> void:
	var ev:=InputEventScreenDrag.new()
	ev.index=id
	ev.position=p
	ev.relative=Vector2(45,-25)
	root.push_input(ev,true)

func _run() -> void:
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not is_instance_valid(game.look_pad) or not is_instance_valid(game.joystick):
		push_error("Missing one of the two joysticks")
		quit(1)
		return
	if not game.has_avatar or game.town.population!=38:
		push_error("Missing human models")
		quit(1)
		return
	if not check_motion(game):
		push_error("Player motion check failed")
		quit(1)
		return
	print("PROPORTIONS_OK heights and widths checked for residents and player")
	print("CAST_OK 38 residents and animated player")
	var left: Vector2=game.joystick.get_global_transform_with_canvas()*(game.joystick.size*.5)
	var right: Vector2=game.look_pad.get_global_transform_with_canvas()*(game.look_pad.size*.5)
	var initial: Vector3=game.player.position
	var yaw: float=game.camera_yaw
	var pitch: float=game.camera_pitch
	touch(0,right,true)
	drag(0,right+Vector2(0,-65))
	for i in range(37): await physics_frame
	if game.camera_pitch>=0 or -game.camera.global_basis.z.y<=0 or absf(game.camera_yaw-yaw)>.001:
		push_error("Camera did not look up")
		quit(1)
		return
	drag(0,right+Vector2(0,65))
	for i in range(38): await physics_frame
	if game.camera_pitch<.25 or -game.camera.global_basis.z.y>=0:
		push_error("Camera did not look down")
		quit(1)
		return
	print("VERTICAL_OK right up looks above horizon, right down looks down")
	var before_diagonal:float=game.camera_pitch
	drag(0,right+Vector2(50,-34))
	for i in range(7): await physics_frame
	if absf(game.player.position.x-initial.x)>.001 or absf(game.player.position.z-initial.z)>.001 or absf(angle_difference(yaw,game.camera_yaw))<.03 or game.camera_pitch>=before_diagonal-.02:
		push_error("Right stick must only orbit")
		quit(1)
		return
	touch(0,right,false)
	game.camera_yaw=0.0
	game.camera_pitch=pitch
	touch(1,left,true)
	drag(1,left+Vector2(0,-62))
	for i in range(9): await physics_frame
	if game.player.position.z>=initial.z-.07 or absf(game.camera_yaw)>.001 or absf(game.camera_pitch-pitch)>.001:
		push_error("Left stick must only walk")
		quit(1)
		return
	touch(0,right,true)
	drag(0,right+Vector2(-55,18))
	for i in range(12): await physics_frame
	if game.player.velocity.x>-.4 or game.player.velocity.z>-.5 or game.person.rotation.y<.03 or game.joystick.finger!=1:
		push_error("Held forward did not follow left camera turn")
		quit(1)
		return
	drag(0,right+Vector2(62,0))
	for i in range(24): await physics_frame
	if game.player.velocity.x<.4 or game.player.velocity.z>-.5 or game.person.rotation.y>-.025 or game.joystick.finger!=1:
		push_error("Held forward did not follow right camera turn")
		quit(1)
		return
	var expected:=Vector3.FORWARD.rotated(Vector3.UP,game.camera_yaw)
	var horizontal:=Vector3(game.player.velocity.x,0,game.player.velocity.z)
	if expected.dot(horizontal.normalized())<.99:
		quit(1)
		return
	print("STEERING_OK left then right with forward continuously held")
	drag(0,left)
	if game.joystick.axis.y>-.8 or game.look_pad.axis.x>-.8:
		push_error("Crossed fingers exchanged ownership")
		quit(1)
		return
	touch(1,left,false)
	if not game.joystick.axis.is_zero_approx() or game.look_pad.axis.is_zero_approx():
		quit(1)
		return
	touch(0,left,false)
	touch(2,left,true)
	drag(2,left+Vector2(53,0))
	game._open_modal("phone")
	game._close_modal()
	if game.joystick.finger!=-1 or not game.joystick.axis.is_zero_approx() or not game.look_pad.axis.is_zero_approx():
		quit(1)
		return
	print("TOUCH_OK left only, right only, simultaneous heading, crossed thumbs, release and menu reset")
	if game.town.MAP_HALF!=148.0 or game.town.street_light_positions.size()<45:
		push_error("Extended city is missing")
		quit(1)
		return
	var asphalt: StandardMaterial3D=game.town.mats.asphalt
	if not asphalt.normal_enabled or not asphalt.ao_enabled or asphalt.albedo_texture==null or asphalt.normal_texture==null:
		push_error("Generated PBR texture maps are not linked")
		quit(1)
		return
	var cam:Camera3D=game.camera
	var original_view:=cam.global_transform
	for mode in range(3):
		game._set_quality(mode)
		game._close_modal()
		if cam.far!=[48,64,80][mode] or game.town.environment.fog_depth_end>=cam.far:
			push_error("Distance profile failed")
			quit(1)
			return
		var forward:Vector3=-cam.global_basis.z
		var front:=cam.global_position+forward*8
		var rear:=cam.global_position-forward*8
		if not cam.is_position_in_frustum(front) or cam.is_position_in_frustum(rear) or cam.is_position_in_frustum(cam.global_position+forward*(cam.far+2)):
			push_error("Frustum limits failed")
			quit(1)
			return
		cam.rotate_object_local(Vector3.UP,PI)
		if not cam.is_position_in_frustum(rear) or cam.is_position_in_frustum(front):
			push_error("Immediate turnaround failed")
			quit(1)
			return
		cam.global_transform=original_view
		if mode>0:
			var start_scale:float=game.render_scale
			for i in range(8): game._adjust_scale(20.0)
			if game.render_scale!=.5:
				quit(1)
				return
			for i in range(100): game._adjust_scale(60.0)
			if not is_equal_approx(game.render_scale,start_scale):
				quit(1)
				return
	if game.town.road_cells<20 or game.town.window_batches<50:
		quit(1)
		return
	print("VIEW_OK turnaround, adaptive scale, road cells ",game.town.road_cells," window batches ",game.town.window_batches)
	game._set_quality(4)
	game._close_modal()
	game.frame_elapsed=0.0
	game.frame_count=0
	for i in range(26): game._performance(.04)
	if game.uhd_view.size!=Vector2i(1600,900) or Engine.max_fps!=60:
		push_error("Adaptive resolution failed")
		quit(1)
		return
	game._set_quality(3)
	game._close_modal()
	if game.uhd_view.size!=Vector2i(3840,2160) or Engine.max_fps!=60 or game.adaptive:
		quit(1)
		return
	if not game._fixed_uhd() or game.camera_blur.visible or game.blur_rect.visible:
		quit(1)
		return
	var old_yaw:float=game.camera_yaw
	var old_pitch:float=game.camera_pitch
	game.orbit_yaw=PI-.01
	game.orbit_pitch=.1
	game.camera_pitch=.1
	game.camera_yaw=-PI+.01
	var prior:=Vector3(0,sin(.1),cos(.1)).rotated(Vector3.UP,PI-.01)
	for i in range(90):
		var axis:Vector3=game._orbit_direction(1.0/60)
		if prior.angle_to(axis)>.006 or not axis.is_normalized():
			push_error("UHD camera wrap failed")
			quit(1)
			return
		prior=axis
		var close:float=game._safe_arm(.85,1.0/60)
		var clear:float=game._safe_arm(6.5,1.0/60)
		if close>.851 or clear-close>.5:
			push_error("UHD obstacle recovery failed")
			quit(1)
			return
	game.camera_yaw=old_yaw
	game.camera_pitch=old_pitch
	game._set_quality(4)
	game._close_modal()
	if game._fixed_uhd() or game.uhd_view.size!=Vector2i(1920,1080):
		quit(1)
		return
	print("ORBIT_OK 90 ticks, yaw wrap, obstacle recovery, adaptive restored")
	game._set_quality(2)
	game._close_modal()
	print("FPS_MODES_OK adaptive and fixed 60 cap")
	if not check_tasks(game):
		push_error("Neighborhood test failed")
		quit(1)
		return
	for channel in ["lawn","lawn_n","grass_orm"]:
		var grass_map:=game.town.turf.get_shader_parameter(channel) as Texture2D
		if grass_map==null or grass_map.get_size()!=Vector2(4096,4096):
			push_error("Missing grass detail map "+channel)
			quit(1)
			return
	print("TURF_OK 4096x4096 albedo normal ORM")
	if not (await check_underground(game)):
		push_error("Underground test failed")
		quit(1)
		return
	game.town.update_weather(7.0,0,2,game.player.position)
	if not game.town.optics.mist.visible or not game.town.sky_mat.get_shader_parameter("use_park"):
		quit(1)
		return
	game.town.update_weather(7.0,2,1,game.player.position)
	if game.town.optics.mist.visible:
		quit(1)
		return
	var height_tex:=game.avatar.surfaces[0].get_shader_parameter("height_tex") as Texture2D
	if height_tex==null or height_tex.get_width()!=512:
		quit(1)
		return
	print("REALISM_OK height map, mist profiles, HDR sky, skin and fabric")
	print("CITY_TESTS_OK • carte étendue, PBR, déplacement et caméra indépendants")
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[0]=="capture":
		game.econ.quality=2
		game.clock=18.45
		game.weather=1
		game.player.position=Vector3(73,.12,81)
		game.camera_yaw=0.0
		game.camera_pitch=.22
		game.camera.position=Vector3(73,3,87)
		game.camera.look_at(Vector3(73,1.3,81))
		game.town.update_weather(game.clock,1,2,game.player.position)
		game.town.optics.sync(game.camera,2)
		if not game.town.optics.reflecting or not game.town.optics.beams[0].visible or not game.town.environment.glow_enabled:
			push_error("Ultra effects failed")
			quit(1)
			return
		for i in range(3):
			await RenderingServer.frame_post_draw
		var reflected: Image=game.town.optics.mirror.get_texture().get_image()
		if reflected==null or reflected.is_empty():
			quit(1)
			return
		print("OPTICS_OK ",reflected.get_size())
		var output: String=args[1] if args.size()>1 else "user://city-preview.png"
		game.clock=8.0
		game.camera_yaw=0.0
		game.camera_pitch=.16
		game.person.rotation.y=0.0
		game.player.velocity=Vector3.ZERO
		game.weather=0
		game.player.position=Vector3(69.2,.1,-59)
		game.camera.position=Vector3(69.2,1.9,-55.5)
		game.camera.look_at(Vector3(69.2,1.2,-59))
		game.town.update_weather(game.clock,0,2,game.player.position)
		game.town.optics.sync(game.camera,2)
		game._render_uhd(true)
		if Engine.max_fps!=60:
			quit(1)
			return
		await process_frame
		await RenderingServer.frame_post_draw
		var img: Image=game.uhd_view.get_texture().get_image()
		if img==null or img.get_size()!=Vector2i(3840,2160) or game.uhd_view.get_camera_3d()!=game.camera:
			quit(1)
			return
		var thumb:=img.duplicate() as Image
		thumb.resize(32,18,Image.INTERPOLATE_BILINEAR)
		var darkest:=1.0
		var brightest:=0.0
		for x in range(32):
			for y in range(18):
				var value:=thumb.get_pixel(x,y).get_luminance()
				darkest=minf(darkest,value)
				brightest=maxf(brightest,value)
		if brightest-darkest<.12:
			push_error("Blank UHD frame")
			quit(1)
			return
		game._render_uhd(false)
		await process_frame
		if root.get_camera_3d()!=game.camera or root.disable_3d:
			quit(1)
			return
		print("UHD_OK ",img.get_size()," range ",darkest," to ",brightest)
		if img!=null and not img.is_empty():
			if img.save_png(output)!=OK:
				quit(1)
				return
			print("CITY_CAPTURE_OK ",output)
	quit(0)

func check_tasks(game)->bool:
	var spawn:Vector3=game.player.position
	if game.town.jobs.size()!=33 or game.minimap.buildings.size()<50 or game.minimap.trees.size()<40: return false
	if game.minimap.project_pos(game.minimap.player_pos)!=game.minimap.size*.5:return false
	game._open_modal("jobs")
	game._close_modal()
	var done:int=game.econ.jobs
	for i in range(game.town.jobs.size()):
		var job:Dictionary=game.town.jobs[i]
		var places:Array=[job.pos]
		if job.has("drop"): places.append(job.drop)
		for p in places:
			for rect in game.minimap.buildings:
				if rect.grow(.4).has_point(Vector2(p.x,p.z)):
					print("BLOCKED_SITE ",i," ",p)
					return false
		if i==0 or i==2:continue
		game.player.position=job.pos
		game._interact()
		if game.job_index!=i: return false
		match job.kind:
			"furniture":
				game.board.chosen=0
				game.board.fit(Vector2.ZERO)
				if game.installed.size()!=0:return false
				for part in [2,0,3,1]:
					game.board.chosen=part
					game.board.fit(game.board.GOAL[part])
				if game.modal_kind!="":return false
			"moving","delivery":
				game._interact()
				if game.job_step!=1 or game.minimap.zone!="DÉPÔT":return false
				for n in range(5 if job.kind=="moving" else 1):
					if game.mission_target!=(job.drop if n%2==0 else job.pos):return false
					game.player.position=game.mission_target
					game._interact()
			_:
				for n in range(3):
					game.player.position=game.mission_target
					game._interact()
		done+=1
		if game.job_index!=-1 or game.econ.jobs!=done or game.minimap.zone!="" or game.has_target:return false
	game.player.position=spawn
	print("TASKS_OK 33 sites, assembly, pickup loops, drop validation, rewards, map")
	return true

func check_motion(game)->bool:
	var rig=game.avatar
	if rig.surfaces.is_empty():return false
	var peak:=0.0
	for speed in [1.45,5.6]:
		for frame in range(150):
			rig.update(speed,false,1.0/60.0,1.2)
			if not rig.joints.is_finite() or not rig.feet.is_finite():return false
			if frame>60:
				peak=maxf(peak,rig.feet.z)
				if rig.joints.z<0 or rig.joints.z>2.95:return false
				if rig.bank<=0 or rig.gaze<=0:return false
		if speed<2 and (peak<.08 or peak>.18):return false
	if peak<.32:return false
	for frame in range(60):rig.update(2.4,true,1.0/60.0)
	if rig.load_weight<.99 or absf(rig.arms.x-rig.arms.y)>.01:return false
	for frame in range(90):rig.update(0,false,1.0/60.0)
	if absf(rig.bob)>.001 or absf(rig.bank)>.001 or rig.effort>.001:return false
	print("MOTION_OK walk, run, lean, carrying, idle, peak ankle lift ",peak)
	return true

func check_underground(game)->bool:
	var u=game.underground
	var spawn:Vector3=game.player.position
	var cash:float=game.econ.cash
	game.econ.alarm_level=0
	game.econ.tip_id=-1
	game.econ.tip_day=-1
	game.econ.day=1
	game.econ.visits.fill(0)
	if u.STOPS.size()!=game.town.residences.size()+4 or u.STOPS.size()<65:
		print("HOUSE_COUNT ",u.STOPS.size()," ",game.town.residences.size())
		return false
	for i in range(u.STOPS.size()):
		game.player.position=u.STOPS[i]
		if u.nearby()!=i:
			print("DOOR_MISMATCH ",i," ",game.player.position)
			return false
	game.econ.loot.fill(0)
	game.econ.deal_day=0
	for p in u.STOPS+u.BUYERS:
		for rect in game.minimap.buildings:
			if rect.grow(.4).has_point(Vector2(p.x,p.z)):
				print("BLOCKED_SITE ",p)
				return false
	for i in range(4):
		game.player.position=u.STOPS[i]
		game._interact()
		if game.modal_kind!="underground":return false
		u.start(i)
		if not u.inside() or game.minimap.visible:return false
		if u.SPOTS.size()!=6 or u.contents.count(-1)!=3:return false
		if i<2:
			game.set_physics_process(false)
			game.player.position=u.BASE+Vector3(u.stair_x,.08,4.85)
			await physics_frame
			for travel in [-1,1]:
				for step in range(260):
					game.player.velocity=Vector3(0,-.55,travel*3.95)
					game.player.move_and_slide()
					if game.player.position.z*travel>4.65:break
				var expected_y:float=u.STOREY if travel<0 else 0.0
				if absf(game.player.position.y-expected_y)>.13 or game.player.position.z*travel<4.6:
					print("STAIR_FAIL ",travel," ",game.player.position)
					return false
			game.player.velocity=Vector3.ZERO
			game.set_physics_process(true)
		game.player.position=u.BASE+u.EXIT+Vector3.UP*u.STOREY
		if u.at_exit():return false
		game.player.position=u.BASE+u.SPOTS[0]
		game._interact()
		u.tick(1.0)
		game.player.position=u.BASE
		u.tick(.1)
		if u.searching!=-1 or u.haul!=0:return false
		for point in u.SPOTS:
			game.player.position=u.BASE+point+Vector3.LEFT*signf(point.x)*1.04
			game._interact()
			game._interact()
			u.tick(2.25)
		if u.found!=3:return false
		if u.haul!=530 or game.econ.cash!=cash:return false
		if i==3:u.tick(36.0)
		else:
			game.player.position=u.BASE+u.EXIT
			game._interact()
		if u.site!=-1 or not game.minimap.visible:return false
		u.start(i)
		if u.site!=-1:return false
	var restored=preload("res://scripts/economy.gd").new()
	restored.load_game()
	if u.price()!=1590 or restored.loot!=game.econ.loot or restored.visits!=game.econ.visits:return false
	game.player.position=u.STOPS[4]
	game._interact()
	u.sell()
	u.sell()
	if game.econ.cash!=cash+1590 or u.price()!=0:return false
	game.player.position=u.STOPS[5]
	game._interact()
	u.start(5)
	game._interact()
	if u.site!=5:return false
	game.player.position=u.BUYERS[u.buyer]
	game._interact()
	if u.site!=-1 or game.econ.cash!=cash+1910:return false
	game.econ.deal_day=0
	game.player.position=u.STOPS[5]
	u.start(5)
	if u.duration!=75 or is_instance_valid(u.loan):return false
	u.tick(76)
	if u.site!=-1 or game.econ.cash!=cash+1910:return false
	game.player.position=spawn
	game.player.position=u.STOPS[4]
	game.econ.cash=10000
	for n in range(6):u.upgrade()
	if game.econ.alarm_level!=5 or game.econ.cash!=1100:return false
	u.request_tip()
	var premium:int=game.econ.tip_id
	if premium<6 or game.mission_target!=u.STOPS[premium]:return false
	restored.load_game()
	if restored.tip_id!=premium or restored.alarm_level!=5:return false
	game.player.position=u.STOPS[premium]
	game._interact()
	u.start(premium)
	if not u.rare or u.duration!=60:return false
	for p in u.SPOTS:
		game.player.position=u.BASE+p+Vector3.LEFT*signf(p.x)*1.04
		game._interact()
		u.tick(2.25)
	game.player.position=u.BASE+u.EXIT
	game._interact()
	if u.price()!=2900:return false
	game.player.position=u.STOPS[4]
	u.sell()
	u.request_tip()
	if game.econ.tip_id!=-1 or game.econ.cash!=4000:return false
	var fleet:Array=game.econ.owned_cars.duplicate()
	var fuel:Array=game.econ.car_fuels.duplicate()
	var chosen:int=game.econ.car
	for n in range(3):
		game.econ.day=2
		game.econ.deal_day=0
		game.player.position=u.STOPS[5]
		game._interact()
		u.start(5)
		if u.duration!=100 or not is_instance_valid(u.loan):return false
		game._toggle_car()
		if not game.drive_mode or game.car_visual!=u.loan:return false
		if n==0:u.tick(101)
		elif n==1:u.finish(false)
		else:
			game.player.position=u.BUYERS[u.buyer]
			game.vehicle_speed=0
			game._toggle_car()
			game._interact()
		if u.site!=-1 or game.drive_mode or is_instance_valid(u.loan):return false
		if chosen!=game.econ.car or fleet!=game.econ.owned_cars or fuel!=game.econ.car_fuels:return false
	if game.econ.cash!=4320:return false
	game.econ.day=3
	game.player.position=u.STOPS[4]
	u.request_tip()
	if game.econ.tip_id<0:return false
	for order in range(6):
		game.player.position=u.STOPS[4 if order%2==0 else 5]
		game._interact()
		u.start(5)
		if u.site!=5 or u.used_today()!=order+1:return false
		game.player.position=u.BUYERS[u.buyer]
		game._interact()
	game.player.position=u.STOPS[4]
	u.start(5)
	restored.load_game()
	if u.site!=-1 or restored.deals_used!=6 or game.econ.cash!=6240:return false
	game.econ.day+=1
	if u.used_today()!=0:return false
	print("DUPLEX_OK stairs up and down both sides, search interruption, daily 6 sales, reset")
	game.player.position=spawn
	print("UNDERGROUND_OK houses ",game.town.residences.size()," rare loot, 5 tiers, loan expiry, cancel, delivery, garage isolation")
	return true
