extends Control
## UI audit: instantiates every screen and event HUD with worst-case names and reports
## text overflowing its box, text off-screen, and characters missing from the fonts.
## Run: godot --headless --path . res://tests/ui_audit.tscn

const SCENES := [
	"res://scenes/menus/main_menu.tscn", "res://scenes/menus/lobby.tscn", "res://scenes/menus/setup.tscn",
	"res://scenes/menus/championship.tscn", "res://scenes/menus/instructions.tscn", "res://scenes/menus/results.tscn",
	"res://scenes/menus/leaderboard.tscn", "res://scenes/menus/coronation.tscn", "res://scenes/menus/settings.tscn",
	"res://scenes/menus/how_to_play.tscn", "res://scenes/menus/records.tscn",
	"res://scenes/minigames/royal_joust.tscn", "res://scenes/minigames/knight_fight.tscn",
	"res://scenes/minigames/kings_archery.tscn", "res://scenes/minigames/capture_crown.tscn",
	"res://scenes/minigames/castle_clash.tscn",
]
const SCREEN := Rect2(-1, -1, 642, 362)

var issues: int = 0


func _ready() -> void:
	Profile.save_enabled = false
	_prepare_state()
	for path in SCENES:
		var inst: Node = (load(path) as PackedScene).instantiate()
		add_child(inst)
		for i in 6:
			await get_tree().process_frame
		_audit(inst, path.get_file())
		inst.queue_free()
		await get_tree().process_frame
		get_tree().paused = false
	print("UI AUDIT: %d issue(s)" % issues)
	get_tree().quit(1 if issues > 0 else 0)


func _prepare_state() -> void:
	var h := PlayerInfo.new()
	h.device = Inputs.KB_A
	h.color_idx = 0
	Game.humans = [h]
	Game.mode = Game.Mode.TOURNAMENT
	Game.build_roster(4, 0.5, [6, 1, 3])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	Game.tournament = Tournament.new([0, 1, 2, 3], 5, rng)
	Game.event_players = Game.roster.duplicate()
	Game.last_rankings = [[2], [0, 1], [3]]
	Game.last_points = Game.tournament.record(Game.last_rankings)
	Game.last_event = "joust"
	Game.last_trophies = ["first_win", "tier0"]


func _audit(n: Node, scene: String) -> void:
	if n is Control and (n as Control).is_visible_in_tree():
		_check_control(n as Control, scene)
	for c in n.get_children():
		_audit(c, scene)


func _report(scene: String, what: String, node: Node, text: String) -> void:
	issues += 1
	print("  [%s] %s: \"%s\" (%s)" % [scene, what, text.replace("\n", " / ").left(70), node.get_path()])


func _check_control(c: Control, scene: String) -> void:
	var text := ""
	var font: Font = null
	var fs := 8
	if c is Label:
		var l := c as Label
		text = l.text
		font = l.get_theme_font("font")
		fs = l.get_theme_font_size("font_size")
		if text != "" and l.autowrap_mode == TextServer.AUTOWRAP_OFF and not l.clip_text:
			for line in text.split("\n"):
				var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				if w > l.size.x + 1.0:
					_report(scene, "OVERFLOW %dpx > box %dpx" % [w, l.size.x], c, line)
	elif c is Button:
		text = (c as Button).text
		font = c.get_theme_font("font")
	elif c is OutlineText:
		text = (c as OutlineText).text
		font = UiTheme.display if (c as OutlineText).font_size >= 16 else UiTheme.font
	if text == "":
		return
	var r := c.get_global_rect()
	if c is Label:
		var lines := text.split("\n").size()
		r.size.y = minf(r.size.y, lines * (fs + 3))
	if r.position.x < -300 or r.position.x > 900:
		return  # deliberately parked off-screen (e.g. ribbon between uses)
	if not SCREEN.encloses(r) and not (c.get_parent() is ScrollContainer):
		_report(scene, "OFF-SCREEN %s" % str(r), c, text)
	if font is FontFile:
		for ch in text:
			if ch == " " or ch == "\n":
				continue
			if not (font as FontFile).has_char(ch.unicode_at(0)) and not UiTheme.font.has_char(ch.unicode_at(0)):
				_report(scene, "MISSING GLYPH '%s'" % ch, c, text)
				break
