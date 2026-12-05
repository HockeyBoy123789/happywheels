extends Node
## One-level screenshot for quick visual iteration.
## Godot --path . res://tests/shot_one.tscn -- <level_id> [drive_frames]

const OUT_DIR := "res://tests/out"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var args := OS.get_cmdline_user_args()
	var id := int(args[0]) if args.size() > 0 else 1
	var drive := int(args[1]) if args.size() > 1 else 120
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = id
	add_child(g)
	for i in 8:
		await get_tree().process_frame
	if drive > 0:
		Input.action_press("throttle")
		for i in drive:
			await get_tree().physics_frame
		Input.action_release("throttle")
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/one_%02d.png" % [OUT_DIR, id])
	print("saved one_%02d.png at x=%.0f state=%s" % [id, g._player.chassis.global_position.x, g.state])
	get_tree().quit(0)
