extends "res://tests/support/game_test.gd"


# Run with --fixed-fps 30. Record one complete movement and handling cycle.
func _initialize():
	run.call_deferred()


func run():
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game = current_scene
	var folder := ProjectSettings.globalize_path("res://build/handling")
	DirAccess.make_dir_recursive_absolute(folder)
	game.set_process_input(false)
	seed(818)
	press(game, "fire")
	var rifle = game.rifle
	var initial_grip: Transform3D = rifle.glove.transform
	var previous_lens := Vector2.ZERO
	var previous_wrist := Vector2.ZERO
	var log_file = FileAccess.open(folder + "/pose.csv", FileAccess.WRITE)
	log_file.store_line(
		"frame,lens_x,lens_y,hand_x,hand_y,wrist_x,wrist_y,barrel_x,barrel_y,planted"
	)
	for i in 240:
		match i:
			12:
				Input.action_press("lean_left")
			26:
				Input.action_release("lean_left")
			32:
				Input.action_press("aim")
			48:
				game.fire()
			51:
				Input.action_release("aim")
			76:
				game.weapon.reload()
			129:
				Input.action_press("move_back")
			147:
				Input.action_release("move_back")
				Input.action_press("move_right")
			155:
				Input.action_release("move_right")
			161:
				Input.action_press("inspect")
			185:
				Input.action_release("inspect")
			198:
				press(game, "crouch")
			209:
				press(game, "crouch")
			215:
				Input.action_press("move_forward")
			233:
				Input.action_release("move_forward")
		var motion = InputEventMouseMotion.new()
		motion.relative = Vector2(15 * sin(i * 0.19), 12 * cos(i * 0.14))
		if i < 32 or i >= 125:
			game._input(motion)
		await RenderingServer.frame_post_draw
		# Check every rendered pose, including transitions between actions.
		var camera = game.cam
		var viewport_size := root.get_visible_rect().size
		var lens: Vector2 = camera.unproject_position(rifle.lens.global_position) / viewport_size
		var wrist_world = rifle.glove.to_global(Vector3.DOWN * 0.115)
		var wrist: Vector2 = camera.unproject_position(wrist_world) / viewport_size
		assert(rifle.glove.global_transform.is_finite())
		assert(not camera.is_position_behind(wrist_world))
		if i > 0:
			assert(lens.distance_to(previous_lens) < 0.1)
			assert(wrist.distance_to(previous_wrist) < 0.1)
		if i < 76 or i > 127:
			assert(rifle.glove.transform.is_equal_approx(initial_grip))
			assert(
				wrist.x < camera.unproject_position(rifle.glove.global_position).x / viewport_size.x
			)
		if game.session.zoom == 1.0:
			assert(lens.distance_to(Vector2(0.5, 0.5)) < 0.001)
		previous_lens = lens
		previous_wrist = wrist
		var frame = root.get_texture().get_image()
		assert(frame.save_jpg(folder + "/%03d.jpg" % i, 0.94) == OK)
		var row = PackedStringArray([str(i)])
		for point in [
			rifle.lens.global_position,
			rifle.glove.global_position,
			rifle.glove.to_global(Vector3.DOWN * 0.115),
			rifle.flash.global_position
		]:
			var screen = game.cam.unproject_position(point) / root.get_visible_rect().size
			row.append(str(screen.x))
			row.append(str(screen.y))
		row.append(str(rifle.planted))
		log_file.store_csv_line(row)
	log_file.close()
	await unload_game()
	quit()
