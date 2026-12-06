class_name Game
extends Node2D
## One level session: builds the level, player, camera and HUD.

signal restart_requested(level_id: int)
signal next_requested(level_id: int)
signal exit_requested
signal levels_requested

var level_id := 1
var state := "playing"
var elapsed := 0.0
var level_info: Dictionary = {}
var level_data: Dictionary = {}

var _builder: LevelBuilder
var _player: Vehicle
var _camera: GameCamera
var _blood: BloodSystem
var _hud: HUD
var _level_width := 8000.0
var _death_recorded := false
var _hud_tick := 0.0


func _ready() -> void:
	add_to_group("game")
	process_mode = Node.PROCESS_MODE_ALWAYS
	var level := Global.level_by_id(level_id)
	level_data = _load_json(str(level.file))
	if level_data.is_empty():
		_show_error("Missing or invalid level file:\n" + str(level.file))
		return

	var bg := LevelBackground.new()
	add_child(bg)
	bg.process_mode = Node.PROCESS_MODE_PAUSABLE
	bg.build(str(level.theme))

	_blood = BloodSystem.new()
	_blood.name = "Blood"
	_blood.add_to_group("blood")
	add_child(_blood)
	_blood.process_mode = Node.PROCESS_MODE_PAUSABLE

	_builder = LevelBuilder.new()
	add_child(_builder)
	_builder.process_mode = Node.PROCESS_MODE_PAUSABLE
	level_info = _builder.build(level_data)
	_level_width = float(level_info.width)
	_builder.finished.connect(_on_finish)

	_player = Vehicle.new()
	_player.setup(str(level_data.get("vehicle", "bmx")), level_info.spawn)
	_player.blood = _blood
	add_child(_player)
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player.died.connect(_on_death)
	_player.ejected.connect(_on_ejected)

	_camera = GameCamera.new()
	add_child(_camera)
	_camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	_camera.target = _player.chassis
	_camera.ground_y = level_info.spawn.y
	_camera.limit_left = 0
	_camera.limit_right = int(_level_width)
	_camera.limit_top = -1200
	_camera.limit_bottom = 1800
	_camera.snap_to_target()

	_hud = HUD.new()
	add_child(_hud)
	_hud.setup(self, level, level_data)
	_hud.restart_pressed.connect(restart)
	_hud.next_pressed.connect(next_level)
	_hud.menu_pressed.connect(func(): exit_requested.emit())
	_hud.levels_pressed.connect(func(): levels_requested.emit())
	_hud.resume_pressed.connect(resume)
	_hud.set_deaths(Global.death_count(level_id))
	_hud.set_time(0.0)

	state = "playing"
	elapsed = 0.0
	Engine.time_scale = 1.0
	get_tree().paused = false


func _process(delta: float) -> void:
	if state == "playing":
		elapsed += delta
		# The timer only needs to refresh a few times a second; re-shaping the
		# label every frame is measurable CPU work.
		_hud_tick += delta
		if _hud != null and _hud_tick >= 0.05:
			_hud_tick = 0.0
			_hud.set_time(elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state == "paused":
			resume()
		elif state == "playing":
			pause()
		return
	if event.is_action_pressed("restart") and state in ["playing", "dead", "won"]:
		restart()
		return
	if event.is_action_pressed("eject") and state == "playing" and _player != null:
		_player.eject_rider()
		return
	if event.is_action_pressed("toggle_gore"):
		Global.data.gore = not Global.data.gore
		Global.save_data()


func _on_death(reason: String) -> void:
	if state != "playing":
		return
	state = "dead"
	Engine.time_scale = 0.35
	_death_recorded = true
	Global.record_death(level_id)
	if _hud != null:
		_hud.set_deaths(Global.death_count(level_id))
		_hud.show_death(reason)
	if _camera != null:
		_camera.add_trauma(1.0)
		if _player != null and _player.rider != null:
			var torso: Node2D = _player.rider.get_torso()
			if torso != null:
				_camera.target = torso
	if _player != null:
		_player.control_enabled = false


func _on_ejected() -> void:
	if _player != null and _player.rider != null and _camera != null:
		var torso: Node2D = _player.rider.get_torso()
		if torso != null:
			_camera.target = torso


func _on_finish() -> void:
	if state != "playing":
		return
	state = "won"
	if _player != null:
		_player.control_enabled = false
	var is_best := Global.record_win(level_id, elapsed)
	var has_next := level_id < Global.LEVELS.size() and Global.is_unlocked(level_id + 1)
	if _hud != null:
		_hud.show_win(elapsed, is_best, has_next)
	if _camera != null:
		_camera.add_trauma(0.25)
	Global.play_sfx("win", -4.0, 1.0)


func pause() -> void:
	if state != "playing":
		return
	state = "paused"
	get_tree().paused = true
	if _hud != null:
		_hud.show_pause()


func resume() -> void:
	if state != "paused":
		return
	get_tree().paused = false
	state = "playing"
	if _hud != null:
		_hud.hide_pause()


func restart() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	restart_requested.emit(level_id)


func next_level() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	var n := level_id + 1
	if n <= Global.LEVELS.size() and Global.is_unlocked(n):
		next_requested.emit(n)


func to_menu() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	exit_requested.emit()


func to_levels() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	levels_requested.emit()


func shake(amount: float) -> void:
	if _camera != null:
		_camera.add_trauma(amount)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		return parsed
	return {}


func _show_error(msg: String) -> void:
	push_error(msg)
	var l := UIKit.label(msg, 22, Color("ff6b5e"))
	l.position = Vector2(80, 120)
	add_child(l)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
