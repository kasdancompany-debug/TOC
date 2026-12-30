extends Control
## Controls and a one-line summary of every event.


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.7)
	MenuKit.title(self, "HOW TO PLAY", 8, 24)
	var p := MenuKit.panel(self, Rect2(30, 40, 580, 112), false)
	var rows := [
		["", "GAMEPAD", "KEYBOARD (P1)", "KEYBOARD (P2)"],
		["MOVE / AIM", "STICK / D-PAD", "W A S D", "ARROW KEYS"],
		["JUMP / CONFIRM", "A  (CROSS)", "SPACE", ". (PERIOD)"],
		["ATTACK", "X  (SQUARE)", "F / LEFT CLICK", ", (COMMA)"],
		["BLOCK / BACK", "B  (CIRCLE) / BUMPERS", "G / RIGHT CLICK", "M"],
		["PAUSE", "START / OPTIONS", "ESC", "BACKSPACE"],
	]
	var y := 8
	for r in rows:
		for c in 4:
			var l := UiTheme.label(r[c], 8, UiTheme.CRIMSON if y == 8 or c == 0 else UiTheme.INK)
			l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
			l.position = Vector2(10 + c * 142, y)
			l.size = Vector2(140, 10)
			p.add_child(l)
		y += 16
	var y2 := 160
	for id in Tournament.ALL_EVENTS:
		var ev: Dictionary = Game.EVENTS[id]
		var n := UiTheme.label(ev["name"], 8, UiTheme.GOLD)
		n.position = Vector2(36, y2)
		n.size = Vector2(150, 10)
		add_child(n)
		var g := UiTheme.label(ev["goal"] + "  " + ev["how"][0], 8, Color.WHITE)
		g.position = Vector2(170, y2)
		g.size = Vector2(450, 10)
		g.clip_text = true
		add_child(g)
		y2 += 22
	var tour := UiTheme.label("TOURNAMENT: EVERY KNIGHT PLAYS EVERY EVENT. 1ST = 5 PTS, 2ND = 3, 3RD = 2, 4TH = 1. MOST POINTS IS CROWNED.\nTIES SHARE THE BETTER PLACE. A TIE FOR THE CROWN IS SETTLED BY A SUDDEN-DEATH JOUST.", 8, Color(1, 0.85, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	tour.position = Vector2(0, 278)
	tour.size = Vector2(640, 24)
	add_child(tour)
	var b := MenuKit.button(self, "BACK", func(): Game.goto("menu"))
	b.position = Vector2(270, 318)
	b.size = Vector2(100, 22)
	b.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Sound.play("menu_back")
		Game.goto("menu")
