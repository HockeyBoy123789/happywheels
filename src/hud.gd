class_name HUD
extends CanvasLayer
## In-game HUD: timer, deaths, restart, death/win/pause overlays.

signal restart_pressed
signal next_pressed
signal menu_pressed
signal resume_pressed
signal levels_pressed

var game: Node = null
var _root: Control
var _timer_label: Label
var _deaths_label: Label
var _hint: Label
var _hint_time := 8.0
var _message: Control
var _msg_vb: VBoxContainer
var _msg_title: Label
var _msg_sub: Label
var _msg_buttons: HBoxContainer
var _death_banner: Control
var _death_reason: Label
var _pause: Control


func setup(game_node: Node, level: Dictionary, _data: Dictionary) -> void:
	game = game_node
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Global.build_theme()
	add_child(_root)

	var bar := UIKit.panel(Color(0.05, 0.06, 0.07, 0.86), Color(0.02, 0.02, 0.03, 0.9), 8, 2)
	bar.position = Vector2(16, 12)
	var hb := UIKit.hbox(20)
	bar.add_child(hb)
	hb.add_child(UIKit.label(str(level.get("name", "LEVEL")).to_upper(), 26, Global.COLORS.paper, Global.font_title))
	_timer_label = UIKit.label("00:00.00", 22, Global.COLORS.gold)
	hb.add_child(_timer_label)
	_deaths_label = UIKit.label("DEATHS 0", 16, Global.COLORS.paper_dim)
	hb.add_child(_deaths_label)
	_root.add_child(bar)

	var right := HBoxContainer.new()
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.offset_left = -340.0
	right.offset_top = 12.0
	right.offset_right = -16.0
	right.offset_bottom = 68.0
	right.alignment = BoxContainer.ALIGNMENT_END
	right.add_theme_constant_override("separation", 10)
	var rb := UIKit.button("RESTART", 17, 140)
	rb.custom_minimum_size = Vector2(140, 48)
	rb.pressed.connect(func(): restart_pressed.emit())
	right.add_child(rb)
	var mb := UIKit.button("MENU", 17, 120)
	mb.custom_minimum_size = Vector2(120, 48)
	mb.pressed.connect(func(): menu_pressed.emit())
	right.add_child(mb)
	_root.add_child(right)

	_hint = UIKit.label(
		"→/D THROTTLE    ←/A BRAKE    ↑/W ↓/S LEAN    SPACE EJECT    R RESTART    ESC PAUSE",
		15, Global.COLORS.paper_dim
	)
	_hint.position = Vector2(24, 678)
	_root.add_child(_hint)

	_build_message()
	_build_death_banner()
	_build_pause()


func _build_message() -> void:
	_message = Control.new()
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.mouse_filter = Control.MOUSE_FILTER_STOP
	_message.visible = false
	_root.add_child(_message)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.62)
	_message.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.add_child(cc)
	var panel := UIKit.panel(Color(0.07, 0.08, 0.09, 0.97), Color("0a0a0b"), 12, 3)
	panel.custom_minimum_size = Vector2(640, 0)
	cc.add_child(panel)
	_msg_vb = VBoxContainer.new()
	_msg_vb.add_theme_constant_override("separation", 14)
	_msg_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(_msg_vb)
	_msg_title = UIKit.title("YOU DIED", 76, Global.COLORS.blood_bright)
	_msg_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_vb.add_child(_msg_title)
	_msg_sub = UIKit.label("", 20, Global.COLORS.paper)
	_msg_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg_vb.add_child(_msg_sub)
	_msg_buttons = HBoxContainer.new()
	_msg_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_msg_buttons.add_theme_constant_override("separation", 12)
	_msg_vb.add_child(_msg_buttons)


func _build_death_banner() -> void:
	_death_banner = Control.new()
	_death_banner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_banner.visible = false
	_root.add_child(_death_banner)

	var wrap := CenterContainer.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.anchor_top = 1.0
	wrap.anchor_bottom = 1.0
	wrap.offset_top = -140.0
	wrap.offset_bottom = -16.0
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_banner.add_child(wrap)

	var panel := UIKit.panel(Color(0.05, 0.06, 0.07, 0.82), Color(0.02, 0.02, 0.03, 0.9), 8, 2)
	wrap.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)
	var title := UIKit.title("YOU DIED", 28, Global.COLORS.blood_bright)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	_death_reason = UIKit.label("", 14, Global.COLORS.paper)
	_death_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_death_reason)
	var hint := UIKit.label("PRESS  R  TO RESTART", 15, Global.COLORS.gold)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)


func _build_pause() -> void:
	_pause = Control.new()
	_pause.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause.visible = false
	_root.add_child(_pause)
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.7)
	_pause.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause.add_child(cc)
	var panel := UIKit.panel(Color(0.07, 0.08, 0.09, 0.97), Color("0a0a0b"), 12, 3)
	panel.custom_minimum_size = Vector2(420, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var t := UIKit.title("PAUSED", 64, Global.COLORS.paper)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	vb.add_child(_pause_button("RESUME", func(): resume_pressed.emit()))
	vb.add_child(_pause_button("RESTART", func(): restart_pressed.emit()))
	vb.add_child(_pause_button("LEVEL SELECT", func(): levels_pressed.emit()))
	vb.add_child(_pause_button("MAIN MENU", func(): menu_pressed.emit()))


func _pause_button(text: String, cb: Callable) -> Button:
	var b := UIKit.button(text, 22, 320)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	return b


func _show_message(title: String, color: Color, sub: String, buttons: Array) -> void:
	_msg_title.text = title
	_msg_title.add_theme_color_override("font_color", color)
	_msg_sub.text = sub
	if _msg_buttons != null:
		_msg_buttons.queue_free()
	_msg_buttons = HBoxContainer.new()
	_msg_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_msg_buttons.add_theme_constant_override("separation", 12)
	_msg_vb.add_child(_msg_buttons)
	for def in buttons:
		var b := UIKit.button(str(def.text), 20, 180)
		b.pressed.connect(def.cb)
		_msg_buttons.add_child(b)
	_message.visible = true


func show_death(reason: String) -> void:
	# Keep the death UI small so the ragdoll and gore stay visible.
	_message.visible = false
	if _hint != null:
		_hint.visible = false
	_death_reason.text = reason.to_upper()
	_death_banner.visible = true


func show_win(time: float, is_best: bool, has_next: bool) -> void:
	_death_banner.visible = false
	var sub := "TIME  %s" % Global.format_time(time)
	if is_best:
		sub += "    —    NEW BEST!"
	var buttons: Array = []
	if has_next:
		buttons.append({"text": "NEXT LEVEL", "cb": func(): next_pressed.emit()})
	buttons.append({"text": "RETRY", "cb": func(): restart_pressed.emit()})
	buttons.append({"text": "LEVEL SELECT", "cb": func(): levels_pressed.emit()})
	_show_message("LEVEL COMPLETE", Global.COLORS.green_bright, sub, buttons)


func show_pause() -> void:
	_pause.visible = true


func hide_pause() -> void:
	_pause.visible = false


func hide_message() -> void:
	_message.visible = false
	_death_banner.visible = false


func set_time(t: float) -> void:
	_timer_label.text = Global.format_time(t)


func set_deaths(n: int) -> void:
	_deaths_label.text = "DEATHS %d" % n


func _process(delta: float) -> void:
	if _hint != null and _hint.visible:
		_hint_time -= delta
		if _hint_time < 1.0:
			_hint.modulate.a = clampf(_hint_time, 0.0, 1.0)
		if _hint_time <= 0.0:
			_hint.visible = false
