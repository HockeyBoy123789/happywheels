extends Node
## Automated "can a simple bot finish?" pass. Holds throttle and counter-steers
## to keep the chassis roughly level. Not a substitute for a human, just a
## regression check that levels are not accidentally impossible.

var failures: Array[String] = []


func _ready() -> void:
	await get_tree().process_frame
	var args := OS.get_cmdline_user_args()
	var only := int(args[0]) if args.size() > 0 else 0
	var clean := args.size() > 1 and args[1] == "clean"
	var first := only if only > 0 else 1
	var last := only if only > 0 else Global.LEVELS.size()
	for id in range(first, last + 1):
		await _run_level(id, clean)
	Input.action_release("throttle")
	Input.action_release("lean_forward")
	Input.action_release("lean_back")
	if failures.is_empty():
		print("AUTORUN OK — every level can be finished by the test bot")
		get_tree().quit(0)
	else:
		for f in failures:
			printerr("AUTORUN FAIL: " + f)
		get_tree().quit(1)


func _run_level(id: int, clean: bool) -> void:
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = id
	add_child(g)
	for i in 8:
		await get_tree().physics_frame
	if g._player == null:
		failures.append("level %d has no player" % id)
		g.queue_free()
		return
	if clean:
		for n in g._builder.get_children():
			if n is Spikes or n is Saw or n is Crusher or n is Cannon or n is Mine or n is Crate or n is Barrel:
				n.queue_free()
		for i in 2:
			await get_tree().physics_frame
	var chassis: RigidBody2D = g._player.chassis
	Input.action_press("throttle")
	var frames := 0
	while frames < 2400 and g.state == "playing":
		var rot := wrapf(chassis.rotation, -PI, PI)
		Input.action_release("lean_forward")
		Input.action_release("lean_back")
		if rot > 0.9:
			Input.action_press("lean_back")
		elif rot < -0.9:
			Input.action_press("lean_forward")
		if frames % 240 == 0:
			print("    t=%d x=%.0f y=%.0f rot=%.2f vel=%.0f" % [
				frames, chassis.global_position.x, chassis.global_position.y,
				rot, chassis.linear_velocity.length(),
			])
		await get_tree().physics_frame
		frames += 1
	Input.action_release("throttle")
	Input.action_release("lean_forward")
	Input.action_release("lean_back")
	var where := ""
	if g.state != "won":
		where = " at x=%.0f y=%.0f speed=%.0f rider_alive=%s (finish %.0f)" % [
			chassis.global_position.x, chassis.global_position.y, chassis.linear_velocity.length(),
			str(g._player.rider.alive), g.level_info.finish.x,
		]
	if g.state == "won":
		print("  level %d '%s' finished in %.2fs" % [id, Global.LEVELS[id - 1].name, g.elapsed])
	else:
		failures.append("level %d '%s' not finished (%s)%s" % [id, Global.LEVELS[id - 1].name, g.state, where])
	g.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
