extends SceneTree
# Automated scene smoke test: independent movement/looking, PBR map references,
# new city bounds, and a short real-render test when a display is available.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game=load("res://Main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	if not is_instance_valid(game.look_pad) or not is_instance_valid(game.joystick):
		push_error("Missing one of the two joysticks")
		quit(1)
		return
	var initial_position: Vector3=game.player.position
	var initial_yaw: float=game.camera_yaw
	var initial_pitch: float=game.camera_pitch
	game.joystick.axis=Vector2(0,-.7)
	game.look_pad.axis=Vector2(.5,-.4)
	for i in range(22):
		await physics_frame
	game.joystick.axis=Vector2.ZERO
	game.look_pad.axis=Vector2.ZERO
	if absf(angle_difference(initial_yaw,game.camera_yaw))<.03 or absf(initial_pitch-game.camera_pitch)<.01 or game.player.position.distance_to(initial_position)<.20:
		push_error("Camera and movement pads must operate simultaneously")
		quit(1)
		return
	if game.town.MAP_HALF!=148.0 or game.town.street_light_positions.size()<45:
		push_error("Extended city is missing")
		quit(1)
		return
	var asphalt: StandardMaterial3D=game.town.mats.asphalt
	if not asphalt.normal_enabled or not asphalt.ao_enabled or asphalt.albedo_texture==null or asphalt.normal_texture==null:
		push_error("Generated PBR texture maps are not linked")
		quit(1)
		return
	print("CITY_TESTS_OK • carte étendue, PBR, déplacement et caméra indépendants")
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[0]=="capture":
		await RenderingServer.frame_post_draw
		var output: String=args[1] if args.size()>1 else "user://city-preview.png"
		var img:=root.get_texture().get_image()
		if img!=null and not img.is_empty():
			img.save_png(output)
			print("CITY_CAPTURE_OK ",output)
	quit(0)
