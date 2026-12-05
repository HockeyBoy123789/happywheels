extends Node
## Renders the death overlay and gore for review.
## Godot --path . res://tests/scenario.tscn -- death

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := str(args[0]) if args.size() > 0 else "death"
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = 1
	add_child(g)
	for i in 12:
		await get_tree().process_frame
	if mode == "win":
		g._on_finish()
	else:
		g._player.kill_rider("tested gravity")
	for i in 50:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://tests/out/scenario_%s.png" % mode)
	print("saved scenario_%s.png" % mode)
	get_tree().quit(0)
