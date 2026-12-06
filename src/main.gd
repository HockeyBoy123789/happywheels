class_name Main
extends Control
## Menu flow and scene switching.

var _bg: TextureRect
var _vignette: TextureRect
var _game_holder: Node2D
var _screens: Control
var _menu_screen: Control
var _levels_screen: Control
var _settings_screen: Control
var _current_game: Node = null
var _music: AudioStreamPlayer = null


func _ready() -> void:
	theme = Global.build_theme()
	_build_background()
	_setup_music()
	_game_holder = Node2D.new()
	_game_holder.name = "GameHolder"
	add_child(_game_holder)
	_screens = Control.new()
	_screens.name = "Screens"
	_screens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screens)
	_build_menu()
	_build_settings()
	show_menu()


func _setup_music() -> void:
	var stream := Global.get_stream("music")
	if stream == null:
		return
	_music = AudioStreamPlayer.new()
	_music.stream = stream
	_music.volume_db = -21.0
	add_child(_music)
	_music.finished.connect(_loop_music)
	_apply_music()


func _loop_music() -> void:
	if bool(Global.data.music) and _music != null:
		_music.play()


func _apply_music() -> void:
	if _music == null:
		return
	if bool(Global.data.music):
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


func _build_background() -> void:
	_bg = TextureRect.new()
	_bg.texture = load("res://art/ui/menu_bg.svg")
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_vignette = TextureRect.new()
	_vignette.texture = load("res://art/ui/vignette.svg")
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vignette.stretch_mode = TextureRect.STRETCH_SCALE
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vignette)


func _build_menu() -> void:
	_menu_screen = Control.new()
	_menu_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screens.add_child(_menu_screen)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_screen.add_child(cc)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	cc.add_child(vb)

	var emblem := TextureRect.new()
	emblem.texture = load("res://art/ui/logo_emblem.svg")
	emblem.custom_minimum_size = Vector2(300, 180)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(emblem)

	var t := UIKit.title("HAPPY WHEELS", 104)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var sub := UIKit.label("P A I N   E D I T I O N", 26, Global.COLORS.gold)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 26)
	vb.add_child(gap)

	_add_menu_button(vb, "PLAY", func():
		start_level(clampi(int(Global.data.unlocked), 1, Global.LEVELS.size())))
	_add_menu_button(vb, "LEVEL SELECT", show_levels)
	_add_menu_button(vb, "SETTINGS", show_settings)
	_add_menu_button(vb, "QUIT", func(): get_tree().quit())

	var foot := UIKit.label("ORIGINAL HOMAGE  •  GODOT 4  •  v1.0", 14, Global.COLORS.paper_dim)
	foot.anchor_left = 1.0
	foot.anchor_top = 1.0
	foot.anchor_right = 1.0
	foot.anchor_bottom = 1.0
	foot.offset_left = -380.0
	foot.offset_top = -40.0
	foot.offset_right = -20.0
	foot.offset_bottom = -14.0
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_menu_screen.add_child(foot)


func _add_menu_button(vb: VBoxContainer, text: String, cb: Callable) -> void:
	var b := UIKit.button(text, 26, 320)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	vb.add_child(b)


func _build_settings() -> void:
	_settings_screen = Control.new()
	_settings_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_screen.visible = false
	_screens.add_child(_settings_screen)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.72)
	_settings_screen.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_screen.add_child(cc)
	var panel := UIKit.panel(Color(0.07, 0.08, 0.09, 0.97), Color("0a0a0b"), 12, 3)
	panel.custom_minimum_size = Vector2(580, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var t := UIKit.title("SETTINGS", 56, Global.COLORS.paper)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	_toggle_row(vb, "GORE", "gore")
	_toggle_row(vb, "SCREEN SHAKE", "shake")
	_toggle_row(vb, "SOUND EFFECTS", "sound")
	_toggle_row(vb, "MUSIC", "music")
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	vb.add_child(gap)
	var reset := UIKit.button("RESET PROGRESS", 18, 300)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	reset.pressed.connect(func():
		Global.reset_progress()
		show_menu())
	vb.add_child(reset)
	var back := UIKit.button("BACK", 22, 300)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(show_menu)
	vb.add_child(back)


func _toggle_row(vb: VBoxContainer, text: String, key: String) -> void:
	var h := UIKit.hbox(20)
	h.add_child(UIKit.label(text, 22))
	var cb := CheckButton.new()
	cb.button_pressed = bool(Global.data.get(key, true))
	cb.toggled.connect(func(v: bool):
		Global.data[key] = v
		Global.save_data()
		if key == "music":
			_apply_music())
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cb.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(cb)
	vb.add_child(h)


func show_levels() -> void:
	_clear_game()
	_hide_screens()
	if is_instance_valid(_levels_screen):
		_levels_screen.queue_free()
	_levels_screen = _build_levels_screen()
	_levels_screen.visible = true
	_bg.visible = true
	_vignette.visible = true


func _build_levels_screen() -> Control:
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	_screens.add_child(screen)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.66)
	screen.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(cc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	cc.add_child(vb)

	var t := UIKit.title("SELECT LEVEL", 64, Global.COLORS.paper)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)

	var cards := GridContainer.new()
	cards.columns = 4
	cards.add_theme_constant_override("h_separation", 12)
	cards.add_theme_constant_override("v_separation", 12)
	cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(cards)
	for level in Global.LEVELS:
		var lid := int(level.id)
		cards.add_child(_level_card(lid, level))

	var back := UIKit.button("BACK", 22, 240)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(show_menu)
	vb.add_child(back)
	return screen


func _level_card(lid: int, level: Dictionary) -> PanelContainer:
	var unlocked := Global.is_unlocked(lid)
	var card := UIKit.panel(Color(0.08, 0.09, 0.11, 0.96), Color("0a0a0b"), 10, 3)
	card.custom_minimum_size = Vector2(272, 252)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var num := UIKit.title("%02d" % lid, 40, Global.COLORS.gold if unlocked else Global.COLORS.paper_dim)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(num)

	var nm := UIKit.label(str(level.name).to_upper(), 17, Global.COLORS.paper if unlocked else Global.COLORS.paper_dim)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size = Vector2(228, 40)
	vb.add_child(nm)

	var blurb := UIKit.label(str(level.blurb), 12, Global.COLORS.paper_dim)
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(228, 38)
	vb.add_child(blurb)

	var best_text := "BEST " + Global.format_time(Global.best_time(lid)) if unlocked else "LOCKED"
	var best := UIKit.label(best_text, 13, Global.COLORS.gold if unlocked else Global.COLORS.paper_dim)
	best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(best)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var b := UIKit.button("PLAY" if unlocked else "LOCKED", 16, 146)
	b.custom_minimum_size = Vector2(146, 34)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.disabled = not unlocked
	if unlocked:
		b.pressed.connect(func(): start_level(lid))
	vb.add_child(b)
	return card


func show_settings() -> void:
	_clear_game()
	_hide_screens()
	_settings_screen.visible = true
	_bg.visible = true
	_vignette.visible = true


func show_menu() -> void:
	_clear_game()
	_hide_screens()
	_menu_screen.visible = true
	_bg.visible = true
	_vignette.visible = true


func _hide_screens() -> void:
	_menu_screen.visible = false
	_settings_screen.visible = false
	if is_instance_valid(_levels_screen):
		_levels_screen.visible = false


func start_level(id: int) -> void:
	if id < 1 or id > Global.LEVELS.size():
		return
	if not Global.is_unlocked(id):
		return
	_clear_game()
	_hide_screens()
	_bg.visible = false
	_vignette.visible = false
	var g: Node = load("res://scenes/game.tscn").instantiate()
	g.level_id = id
	_game_holder.add_child(g)
	g.restart_requested.connect(_on_restart)
	g.next_requested.connect(_on_next)
	g.exit_requested.connect(_on_exit)
	g.levels_requested.connect(_on_levels)
	_current_game = g


func _clear_game() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if is_instance_valid(_current_game):
		_current_game.queue_free()
	_current_game = null


func _on_restart(id: int) -> void:
	call_deferred("start_level", id)


func _on_next(id: int) -> void:
	call_deferred("start_level", id)


func _on_exit() -> void:
	call_deferred("show_menu")


func _on_levels() -> void:
	call_deferred("show_levels")


func _unhandled_input(event: InputEvent) -> void:
	if _current_game == null and event.is_action_pressed("pause"):
		if _settings_screen.visible or (_levels_screen != null and _levels_screen.visible):
			show_menu()
