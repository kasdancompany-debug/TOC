extends Control
## Brief "how to win" card before each event. Humans press ATTACK when ready
## (or it starts by itself after a few seconds).

var _ready_slots: Dictionary = {}
var _marks: Dictionary = {}
var _t: float = 0.0
var _started: bool = false
const AUTO_START := 12.0


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.6)
	var ev: Dictionary = Game.event_info()
	var header := ""
	if Game.tiebreak:
		header = "TIE-BREAK!  A SUDDEN-DEATH JOUST DECIDES THE CHAMPION"
	elif Game.tournament != null:
		header = "EVENT %d OF %d" % [Game.tournament.index + 1, Game.tournament.events.size()]
		if Game.mode == Game.Mode.CHAMPIONSHIP:
			header = CpuRoster.TIERS[Game.champ_tier]["name"] + "  -  " + header
	else:
		header = "QUICK PLAY"
	var h := UiTheme.label(header, 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	h.position = Vector2(0, 14)
	h.size = Vector2(640, 10)
	add_child(h)
	MenuKit.title(self, ev["name"], 28, 32)
	var goal := UiTheme.label(ev["goal"], 16, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	goal.position = Vector2(0, 70)
	goal.size = Vector2(640, 18)
	add_child(goal)
	var panel := MenuKit.panel(self, Rect2(80, 98, 480, 104), false)
	var y := 10
	for line in ev["how"]:
		var l := UiTheme.label(line, 8, UiTheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		l.position = Vector2(0, y)
		l.size = Vector2(480, 10)
		panel.add_child(l)
		y += 18
	var ctl := UiTheme.label("PAD: STICK MOVE  A JUMP  X ATTACK  B BLOCK  START PAUSE\nKEYS: WASD  SPACE JUMP  F/CLICK ATTACK  G/R-CLICK BLOCK  ESC PAUSE   |   P2 KEYS: ARROWS  . JUMP  , ATTACK  M BLOCK", 8, Color(0.35, 0.2, 0.12), HORIZONTAL_ALIGNMENT_CENTER)
	ctl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	ctl.position = Vector2(0, 66)
	ctl.size = Vector2(480, 30)
	panel.add_child(ctl)
	var n: int = Game.event_players.size()
	var spacing := 640.0 / (n + 1)
	var i := 0
	for p in Game.event_players:
		var x := spacing * (i + 1)
		var kv := MenuKit.knight_preview(self, p, Vector2(x, 290), 2, false)
		kv.set_facing(1 if x < 320 else -1)
		var nm := UiTheme.label(p.display_name(), 8, p.ui_color(), HORIZONTAL_ALIGNMENT_CENTER)
		nm.position = Vector2(x - 60, 296)
		nm.size = Vector2(120, 10)
		add_child(nm)
		var mark := UiTheme.label("CPU" if p.is_ai else "PRESS ATTACK", 8, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_CENTER)
		mark.position = Vector2(x - 60, 308)
		mark.size = Vector2(120, 10)
		add_child(mark)
		_marks[p.slot] = {"label": mark, "kv": kv}
		if p.is_ai:
			_ready_slots[p.slot] = true
		i += 1
	MenuKit.hint(self, "ALL HUMANS PRESS ATTACK TO BEGIN")
	if Game.auto_test:
		_go()


func _physics_process(delta: float) -> void:
	_t += delta
	for p in Game.event_players:
		if p.is_ai or _ready_slots.has(p.slot):
			continue
		if _t > 0.25 and (Inputs.just_pressed(p.device, "attack") or Inputs.just_pressed(p.device, "jump")):
			_ready_slots[p.slot] = true
			var m: Dictionary = _marks[p.slot]
			(m["label"] as Label).text = "READY!"
			(m["label"] as Label).add_theme_color_override("font_color", UiTheme.GOLD)
			(m["kv"] as KnightVisual).flash(0.1)
			Sound.play("menu_select")
	for s in _marks:
		var kv: KnightVisual = _marks[s]["kv"]
		if _ready_slots.has(s):
			kv.pose_cheer(_t + s)
		else:
			kv.animate(delta, Vector2.ZERO, true)
	if _ready_slots.size() >= Game.event_players.size() or _t > AUTO_START:
		_go()


func _go() -> void:
	if _started:
		return
	_started = true
	Game.start_event()
