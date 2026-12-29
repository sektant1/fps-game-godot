extends SceneTree


func unload_game() -> void:
	unload_current_scene()
	# The audio driver runs on wall time even under --fixed-fps.
	# Allow several mixes after releasing the last player.
	var deadline = Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < deadline:
		await process_frame
		OS.delay_msec(3)


func press(game: Node, action: StringName):
	var event = InputMap.action_get_events(action)[0].duplicate()
	event.pressed = true
	assert(event.is_action_pressed(action))
	game._input(event)
