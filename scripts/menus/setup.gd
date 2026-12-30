extends Control
## Tournament configuration, or the Quick Play event picker. Controller navigable.

var _knights: CycleRow
var _skill: CycleRow
var _length: CycleRow
var _knight_counts: Array = []


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.55)
	var quick := Game.mode == Game.Mode.QUICK
	MenuKit.title(self, "QUICK PLAY" if quick else "TOURNAMENT SETUP", 10, 24)
	var humans := Game.human_count()
	for n in range(maxi(2, humans), 5):
		_knight_counts.append(n)
	var v := MenuKit.vbox(self, Vector2(150, 50), 340, 4)
	var first: Control
	if quick:
		var sub := UiTheme.label("PICK AN EVENT", 8, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		sub.custom_minimum_size = Vector2(340, 10)
		v.add_child(sub)
		for id in Tournament.ALL_EVENTS:
			var ev: Dictionary = Game.EVENTS[id]
			var b := MenuKit.button(v, ev["name"], func(): _start_quick(id))
			if first == null:
				first = b
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 4)
		v.add_child(gap)
	else:
		var sub2 := UiTheme.label("ALL KNIGHTS COMPETE IN EVERY EVENT. 5 / 3 / 2 / 1 POINTS PER PLACE.", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		sub2.custom_minimum_size = Vector2(340, 12)
		v.add_child(sub2)
		_length = CycleRow.new().setup("EVENTS", ["ALL 5", "QUICK 3"], 0 if Game.tournament_length == 5 else 1, 340)
		v.add_child(_length)
		first = _length
	_knights = CycleRow.new().setup("KNIGHTS", _knight_counts.map(func(n): return "%d  (%d CPU)" % [n, n - humans]), maxi(0, _knight_counts.find(clampi(Game.total_knights, _knight_counts[0], 4))), 340)
	v.add_child(_knights)
	_skill = CycleRow.new().setup("CPU SKILL", CpuRoster.DIFFICULTY_NAMES, Game.cpu_difficulty, 340)
	v.add_child(_skill)
	if not quick:
		MenuKit.button(v, "BEGIN THE TOURNAMENT!", _start_tournament)
	MenuKit.button(v, "BACK", func(): Game.goto("lobby"))
	first.grab_focus()
	MenuKit.hint(self, "UP/DOWN: SELECT   LEFT/RIGHT: CHANGE   A / ENTER: CONFIRM")


func _apply() -> void:
	Game.total_knights = _knight_counts[_knights.index]
	Game.cpu_difficulty = _skill.index
	Settings.ai_difficulty = _skill.index
	if _length:
		Game.tournament_length = 5 if _length.index == 0 else 3
		Settings.tournament_length = Game.tournament_length
	Settings.save_settings()


func _start_quick(id: String) -> void:
	_apply()
	Game.start_quick(id)


func _start_tournament() -> void:
	_apply()
	Game.start_tournament()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Sound.play("menu_back")
		Game.goto("lobby")
