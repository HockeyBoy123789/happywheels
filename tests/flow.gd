extends Node
## Integration test for the menu → level → pause → restart → menu flow.
## Run: Godot --headless --path . res://tests/flow.tscn

var failures: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 3:
		await get_tree().process_frame

	main.start_level(1)
	for i in 4:
		await get_tree().process_frame
	if main._current_game == null:
		failures.append("start_level did not create a game")
	else:
		var g: Node = main._current_game
		if g.state != "playing":
			failures.append("game did not start in playing state (%s)" % g.state)
		g.pause()
		if not get_tree().paused:
			failures.append("pause did not pause the tree")
		var frozen_from: Vector2 = g._player.chassis.global_position
		for i in 24:
			await get_tree().process_frame
		if g._player.chassis.global_position.distance_to(frozen_from) > 1.0:
			failures.append("pause did not freeze the vehicle")
		g.resume()
		if get_tree().paused:
			failures.append("resume did not unpause the tree")
		g.restart()
		for i in 4:
			await get_tree().process_frame
		if main._current_game == null or main._current_game == g:
			failures.append("restart did not replace the game")
		if main._current_game != null and main._current_game.state != "playing":
			failures.append("restarted game not playing")

	main.show_levels()
	await get_tree().process_frame
	if main._levels_screen == null or not main._levels_screen.visible:
		failures.append("level select did not open")
	if main._current_game != null:
		failures.append("level select did not free the running game")

	main.show_settings()
	await get_tree().process_frame
	if not main._settings_screen.visible:
		failures.append("settings did not open")

	main.show_menu()
	await get_tree().process_frame
	if not main._menu_screen.visible:
		failures.append("menu did not reopen")

	if failures.is_empty():
		print("FLOW OK — menu, level, pause, restart and level select all work")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("FLOW FAIL: " + f)
		get_tree().quit(1)
