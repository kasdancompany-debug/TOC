extends Control
## Settings: audio, display, accessibility and CPU skill. Saved automatically.

const PCT := ["0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"]
const ONOFF := ["OFF", "ON"]


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.6)
	MenuKit.title(self, "SETTINGS", 12, 24)
	var v := MenuKit.vbox(self, Vector2(160, 50), 320, 4)
	var master := _row(v, "MASTER VOLUME", PCT, roundi(Settings.master_volume * 10), func(i): Settings.master_volume = i / 10.0)
	_row(v, "MUSIC VOLUME", PCT, roundi(Settings.music_volume * 10), func(i): Settings.music_volume = i / 10.0)
	_row(v, "SOUND EFFECTS", PCT, roundi(Settings.sfx_volume * 10), func(i):
		Settings.sfx_volume = i / 10.0
		Sound.play("clang"))
	_row(v, "DISPLAY", ["WINDOWED", "FULLSCREEN"], int(Settings.fullscreen), func(i): Settings.fullscreen = i == 1)
	_row(v, "SCREEN SHAKE", ONOFF, int(Settings.screen_shake), func(i): Settings.screen_shake = i == 1)
	_row(v, "FLASHING EFFECTS", ONOFF, int(Settings.flashing), func(i): Settings.flashing = i == 1)
	_row(v, "CPU SKILL", CpuRoster.DIFFICULTY_NAMES, Settings.ai_difficulty, func(i):
		Settings.ai_difficulty = i
		Game.cpu_difficulty = i)
	MenuKit.button(v, "CONTROLS & HOW TO PLAY", func(): Game.goto("howto"))
	MenuKit.button(v, "BACK", _back)
	master.grab_focus()
	var note := UiTheme.label("SCREEN SHAKE OFF ALSO DISABLES CAMERA PUNCH-INS.  F11 / ALT+ENTER TOGGLES FULLSCREEN.", 8, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	note.position = Vector2(0, 330)
	note.size = Vector2(640, 10)
	add_child(note)


func _row(parent: Node, cap: String, vals: Array, start: int, cb: Callable) -> CycleRow:
	var r := CycleRow.new().setup(cap, vals, start, 320)
	r.value_changed.connect(func(i):
		cb.call(i)
		Settings.apply()
		Settings.save_settings())
	parent.add_child(r)
	return r


func _back() -> void:
	Settings.save_settings()
	Game.goto("menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Sound.play("menu_back")
		_back()
