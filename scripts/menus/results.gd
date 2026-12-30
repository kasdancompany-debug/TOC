extends Control
## Event results: placements, points earned and any trophies unlocked.

var _t: float = 0.0
var _rows: Array = []


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.6)
	var ev: Dictionary = Game.EVENTS[Game.last_event]
	MenuKit.title(self, ev["name"] + " RESULTS", 10, 24)
	var y := 52
	var pos := 0
	var shown_tie := false
	for group in Game.last_rankings:
		for slot in group:
			var p: PlayerInfo = Game.player(slot)
			if p == null:
				continue
			var row := MenuKit.panel(self, Rect2(120, y, 400, 40), true)
			var sb := UiTheme.dark_panel()
			sb.border_color = p.ui_color()
			row.add_theme_stylebox_override("panel", sb)
			var place := UiTheme.label(Scoring.ordinal(pos) + ((" (TIE)") if (group as Array).size() > 1 else ""), 16, [UiTheme.GOLD, Color(0.85, 0.85, 0.95), Color(0.85, 0.55, 0.3), Color(0.7, 0.7, 0.7)][mini(pos, 3)])
			place.position = Vector2(10, 12)
			place.size = Vector2(120, 18)
			row.add_child(place)
			var kv := MenuKit.knight_preview(row, p, Vector2(150, 34), 1)
			if pos == 0:
				kv.set_meta("winner", true)
			var nm := UiTheme.label(p.full_name(), 8, p.ui_color())
			nm.position = Vector2(170, 10)
			nm.size = Vector2(170, 10)
			row.add_child(nm)
			var tag := UiTheme.label(p.tag(), 8, Color(1, 1, 1, 0.6))
			tag.position = Vector2(170, 22)
			tag.size = Vector2(100, 10)
			row.add_child(tag)
			if Game.last_points.has(slot) and Game.mode != Game.Mode.QUICK:
				var pts := UiTheme.label("+%d" % int(Game.last_points[slot]), 16, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
				pts.position = Vector2(300, 12)
				pts.size = Vector2(90, 18)
				row.add_child(pts)
			row.modulate.a = 0.0
			row.position.x = 160
			_rows.append({"row": row, "kv": kv, "delay": 0.12 * _rows.size()})
			y += 46
			if (group as Array).size() > 1:
				shown_tie = true
		pos += (group as Array).size()
	var by := 250
	if Game.tiebreak or (Game.tournament != null and Game.tournament.tiebreak_place.size() > 0 and Game.last_event == "joust" and Game.last_points.is_empty()):
		var tb := UiTheme.label("TIE-BREAK DECIDED!", 8, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		tb.position = Vector2(0, 236)
		tb.size = Vector2(640, 10)
		add_child(tb)
	_show_trophies()
	var v := MenuKit.vbox(self, Vector2(220, maxi(by, y + 6)), 200, 3)
	var first: Button
	if Game.mode == Game.Mode.QUICK:
		first = MenuKit.button(v, "REMATCH!", func(): Game.rematch())
		MenuKit.button(v, "CHOOSE EVENT", func(): Game.goto("setup"))
		MenuKit.button(v, "MAIN MENU", func(): Game.goto("menu"))
	else:
		first = MenuKit.button(v, "CONTINUE", func(): Game.after_results())
	first.grab_focus()
	Sound.play("fanfare_short")
	Sound.music("menu")
	if Game.auto_test:
		Game.after_results()


func _show_trophies() -> void:
	var y := 300
	for id in Game.last_trophies:
		for t in Profile.TROPHIES:
			if t["id"] == id:
				var l := UiTheme.label("TROPHY: %s!" % t["name"] + (("  NEW: " + Profile.reward_text(t)) if Profile.reward_text(t) != "" else ""), 8, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
				l.autowrap_mode = TextServer.AUTOWRAP_WORD
				l.position = Vector2(0, y)
				l.size = Vector2(640, 10)
				add_child(l)
				y -= 12
				Sound.play("crown")


func _process(delta: float) -> void:
	_t += delta
	for r in _rows:
		var row: Control = r["row"]
		var k := clampf((_t - float(r["delay"])) / 0.2, 0.0, 1.0)
		row.modulate.a = k
		row.position.x = lerpf(160.0, 120.0, k)
		var kv: KnightVisual = r["kv"]
		if kv.has_meta("winner"):
			kv.pose_cheer(_t)
		else:
			kv.animate(delta, Vector2.ZERO, true)
