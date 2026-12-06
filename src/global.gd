extends Node
## Global autoload: input map, save data, level registry, palette, fonts, UI sound.

const SAVE_PATH := "user://happywheels.cfg"

const LEVELS := [
	{
		"id": 1, "name": "Welcome to Pain", "theme": "suburb",
		"file": "res://levels/level_01.json",
		"blurb": "Learn the ropes. Try not to eat them.",
	},
	{
		"id": 2, "name": "Construction Site", "theme": "construction",
		"file": "res://levels/level_02.json",
		"blurb": "Hard hats recommended. They will not help.",
	},
	{
		"id": 3, "name": "Sewer Slide", "theme": "sewer",
		"file": "res://levels/level_03.json",
		"blurb": "Low ceilings, high stakes, questionable water.",
	},
	{
		"id": 4, "name": "Rooftop Rush", "theme": "rooftop",
		"file": "res://levels/level_04.json",
		"blurb": "The city looks better from above. Briefly.",
	},
	{
		"id": 5, "name": "The Meat Grinder", "theme": "industrial",
		"file": "res://levels/level_05.json",
		"blurb": "Everything you have learned, all at once.",
	},
	{
		"id": 6, "name": "Junkyard Jaunt", "theme": "construction",
		"file": "res://levels/level_06.json",
		"blurb": "Short gaps, loose junk, questionable brakes.",
	},
	{
		"id": 7, "name": "Canal Crawl", "theme": "sewer",
		"file": "res://levels/level_07.json",
		"blurb": "A gentle cruise through everyone's least favourite canal.",
	},
	{
		"id": 8, "name": "Sunset Spiral", "theme": "rooftop",
		"file": "res://levels/level_08.json",
		"blurb": "One last ride into the sunset. Probably literally.",
	},
]

const COLORS := {
	"ink": Color("17181c"),
	"ink_soft": Color("24262c"),
	"paper": Color("e9e3d5"),
	"paper_dim": Color("b9b2a3"),
	"rust": Color("b04a2f"),
	"rust_light": Color("d9694a"),
	"blood": Color("7e1616"),
	"blood_bright": Color("c62828"),
	"skin": Color("d9b48f"),
	"skin_shadow": Color("b98f6a"),
	"steel": Color("5c6672"),
	"steel_dark": Color("39414a"),
	"gold": Color("e0a83c"),
	"green": Color("5b8c4a"),
	"green_bright": Color("7fbf5f"),
	"sky": Color("1b2029"),
}

var font_title: Font = null
var font_ui: Font = null

var data := {
	"unlocked": 1,
	"best": {},
	"deaths": {},
	"gore": true,
	"shake": true,
	"sound": true,
	"music": true,
	"seen_intro": false,
}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index := 0
var _sfx_cache := {}


func _enter_tree() -> void:
	_setup_input()
	load_data()
	_load_fonts()
	_setup_sfx()


# ---------------------------------------------------------------- input map
func _setup_input() -> void:
	_bind("throttle", [KEY_RIGHT, KEY_D])
	_bind("brake", [KEY_LEFT, KEY_A])
	_bind("lean_forward", [KEY_DOWN, KEY_S])
	_bind("lean_back", [KEY_UP, KEY_W])
	_bind("eject", [KEY_SPACE])
	_bind("restart", [KEY_R])
	_bind("pause", [KEY_ESCAPE])
	_bind("confirm", [KEY_ENTER, KEY_KP_ENTER])
	_bind("toggle_gore", [KEY_G])


func _bind(action: String, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# ---------------------------------------------------------------- save data
func load_data() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	data.unlocked = int(cf.get_value("progress", "unlocked", 1))
	data.best = cf.get_value("progress", "best", {})
	data.deaths = cf.get_value("progress", "deaths", {})
	data.seen_intro = bool(cf.get_value("progress", "seen_intro", false))
	data.gore = bool(cf.get_value("settings", "gore", true))
	data.shake = bool(cf.get_value("settings", "shake", true))
	data.sound = bool(cf.get_value("settings", "sound", true))
	data.music = bool(cf.get_value("settings", "music", true))


func save_data() -> void:
	var cf := ConfigFile.new()
	cf.set_value("progress", "unlocked", data.unlocked)
	cf.set_value("progress", "best", data.best)
	cf.set_value("progress", "deaths", data.deaths)
	cf.set_value("progress", "seen_intro", data.seen_intro)
	cf.set_value("settings", "gore", data.gore)
	cf.set_value("settings", "shake", data.shake)
	cf.set_value("settings", "sound", data.sound)
	cf.set_value("settings", "music", data.music)
	cf.save(SAVE_PATH)


func is_unlocked(id: int) -> bool:
	return id <= int(data.unlocked)


func best_time(id: int) -> float:
	return float(data.best.get(str(id), -1.0))


func death_count(id: int) -> int:
	return int(data.deaths.get(str(id), 0))


func record_death(id: int) -> void:
	data.deaths[str(id)] = death_count(id) + 1
	save_data()


func record_win(id: int, time: float) -> bool:
	## Returns true if this run set a new best time.
	var prev := best_time(id)
	var is_best := prev < 0.0 or time < prev
	if is_best:
		data.best[str(id)] = time
	if id >= int(data.unlocked) and id < LEVELS.size():
		data.unlocked = id + 1
	save_data()
	return is_best


func reset_progress() -> void:
	data.unlocked = 1
	data.best = {}
	data.deaths = {}
	data.seen_intro = false
	save_data()


func level_by_id(id: int) -> Dictionary:
	for l in LEVELS:
		if int(l.id) == id:
			return l
	return LEVELS[0]


func next_level_id(id: int) -> int:
	return id + 1 if id < LEVELS.size() else -1


func format_time(t: float) -> String:
	if t < 0.0:
		return "--:--.--"
	var m := int(t) / 60
	var s := fmod(t, 60.0)
	return "%02d:%05.2f" % [m, s]


# ---------------------------------------------------------------- fonts/theme
func _load_fonts() -> void:
	if ResourceLoader.exists("res://art/ui/Bangers-Regular.ttf"):
		font_title = load("res://art/ui/Bangers-Regular.ttf")
	if ResourceLoader.exists("res://art/ui/Oswald.ttf"):
		font_ui = load("res://art/ui/Oswald.ttf")
	if font_title == null:
		font_title = ThemeDB.fallback_font
	if font_ui == null:
		font_ui = ThemeDB.fallback_font


func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font_ui
	t.default_font_size = 20

	var btn_normal := _style(Color("2a2d34"), Color("0e0f12"), 3, 10)
	var btn_hover := _style(Color("3a3e47"), Color("0e0f12"), 3, 10)
	var btn_press := _style(Color("b04a2f"), Color("0e0f12"), 3, 10)
	var btn_disabled := _style(Color("1d1f24"), Color("111214"), 3, 10)

	t.set_stylebox("normal", "Button", btn_normal)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("disabled", "Button", btn_disabled)
	t.set_stylebox("focus", "Button", _style(Color(0, 0, 0, 0), Color("e0a83c"), 2, 10))
	t.set_color("font_color", "Button", COLORS.paper)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.55, 0.55))
	t.set_font_size("font_size", "Button", 24)
	t.set_font("font", "Button", font_ui)

	t.set_color("font_color", "Label", COLORS.paper)
	t.set_font_size("font_size", "Label", 20)
	t.set_font("font", "Label", font_ui)

	return t


func _style(fill: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


# ---------------------------------------------------------------- UI sound
func _setup_sfx() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)


func play_sfx(name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not data.sound:
		return
	var stream: AudioStream = _sfx_cache.get(name)
	if stream == null:
		var path := "res://audio/%s.wav" % name
		if ResourceLoader.exists(path):
			stream = load(path)
			_sfx_cache[name] = stream
		else:
			return
	if _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_index % _sfx_pool.size()]
	_sfx_index += 1
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func get_stream(name: String) -> AudioStream:
	if _sfx_cache.has(name):
		return _sfx_cache[name]
	var path := "res://audio/%s.wav" % name
	if ResourceLoader.exists(path):
		var s: AudioStream = load(path)
		_sfx_cache[name] = s
		return s
	return null
