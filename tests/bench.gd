extends Node
## Frame-rate benchmark. Run:
##   Godot --path . --resolution 1280x720 res://tests/bench.tscn -- 120
## The optional argument overrides physics ticks per second.

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		Engine.physics_ticks_per_second = maxi(30, int(args[0]))
	var mode := str(args[1]) if args.size() > 1 else "ride"
	if mode == "death_nogore":
		Global.data.gore = false
	print("BENCH ticks=%d mode=%s window=%s viewport=%s" % [
		Engine.physics_ticks_per_second, mode,
		str(DisplayServer.window_get_size()),
		str(get_viewport().get_visible_rect().size),
	])

	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = 1
	add_child(g)
	for i in 40:
		await get_tree().process_frame

	Input.action_press("throttle")
	var deltas: Array[float] = []
	var last := Time.get_ticks_usec()
	var start := last
	var killed := false
	while Time.get_ticks_usec() - start < 6_000_000:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		deltas.append(ms)
		last = now
		var elapsed := float(now - start) / 1000000.0
		if mode == "death" and not killed and elapsed > 2.0:
			killed = true
			g._player.kill_rider("bench")
		if mode == "death_nogore" and not killed and elapsed > 2.0:
			killed = true
			g._player.kill_rider("bench")
		if ms > 25.0 and g._player != null and g._player.chassis != null:
			print("HITCH t=%.2f ms=%.1f x=%.0f state=%s splats=%d/%d fx=%d proc=%.1f phys=%.1f" % [
				elapsed, ms,
				g._player.chassis.global_position.x, g.state,
				g._blood.visible_splats(), g._blood._splats.size(), g._blood.active_particles(),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			])
	Input.action_release("throttle")

	deltas.sort()
	var total := 0.0
	for d in deltas:
		total += d
	var avg_ms := total / float(maxi(1, deltas.size()))
	var p50 := deltas[int(deltas.size() * 0.50)]
	var p99 := deltas[mini(deltas.size() - 1, int(deltas.size() * 0.99))]
	var worst := deltas[deltas.size() - 1]
	print("BENCH frames=%d avg=%.1fms (%.0f fps)  p50=%.1fms  p99=%.1fms (%.0f fps)  worst=%.1fms" % [
		deltas.size(), avg_ms, 1000.0 / avg_ms, p50, p99, 1000.0 / p99, worst,
	])
	print("BENCH draws=%d prims=%d video_mem=%.1fMB static_mem=%.1fMB" % [
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
	])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://tests/out/bench.png")
	if mode == "death_nogore":
		Global.data.gore = true
		Global.save_data()
	get_tree().quit(0)
