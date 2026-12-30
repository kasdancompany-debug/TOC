extends Control
## Royal Championship tier select: three five-event tournaments against named CPU rivals.


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.6)
	MenuKit.title(self, "ROYAL CHAMPIONSHIP", 8, 24)
	var sub := UiTheme.label("WIN A TIER TO UNLOCK THE NEXT. EACH VICTORY EARNS A TROPHY AND COSMETIC REWARDS.", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 36)
	sub.size = Vector2(640, 10)
	add_child(sub)
	var first: Button
	for t in CpuRoster.TIERS.size():
		var tier: Dictionary = CpuRoster.TIERS[t]
		var y := 54 + t * 92
		var unlocked := Profile.is_tier_unlocked(t)
		var rec: Dictionary = Profile.championship[t]
		var panel := MenuKit.panel(self, Rect2(40, y, 560, 86), true)
		var b := Button.new()
		b.text = ("%d. %s" % [t + 1, tier["name"]]) if unlocked else "%d. LOCKED - WIN THE PREVIOUS TIER" % (t + 1)
		b.disabled = not unlocked
		b.position = Vector2(8, 6)
		b.size = Vector2(380, 24)
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_ALL if unlocked else Control.FOCUS_NONE
		b.pressed.connect(func():
			Sound.play("menu_select")
			Game.start_championship(t))
		b.focus_entered.connect(func(): Sound.play("menu_move", -4.0))
		panel.add_child(b)
		if unlocked and (first == null or not rec["cleared"]):
			if first == null or not bool(Profile.championship[t]["cleared"]):
				first = b
		var diff := UiTheme.label(CpuRoster.DIFFICULTY_NAMES[tier["difficulty"]], 16, [Color(0.5, 0.9, 0.5), UiTheme.GOLD, Color(1, 0.4, 0.4)][tier["difficulty"]], HORIZONTAL_ALIGNMENT_RIGHT)
		diff.position = Vector2(400, 8)
		diff.size = Vector2(150, 18)
		panel.add_child(diff)
		var desc := UiTheme.label(tier["desc"], 8, Color(0.9, 0.9, 0.95))
		desc.position = Vector2(10, 36)
		desc.size = Vector2(380, 10)
		panel.add_child(desc)
		var names: Array = []
		for r in tier["rivals"]:
			names.append(CpuRoster.get_knight(r)["name"])
		var riv := UiTheme.label("RIVALS: " + ", ".join(names), 8, Color(1, 0.8, 0.6))
		riv.position = Vector2(10, 50)
		riv.size = Vector2(540, 10)
		panel.add_child(riv)
		var status := "NOT YET ATTEMPTED"
		if rec["cleared"]:
			status = "CHAMPION!  CLEARED %s  BEST: %d PTS" % [rec["date"], rec["best_points"]]
		elif int(rec["best_place"]) > 0:
			status = "BEST FINISH: %s  (%d PTS)" % [Scoring.ordinal(int(rec["best_place"]) - 1), rec["best_points"]]
		var st := UiTheme.label(status, 8, UiTheme.GOLD if rec["cleared"] else Color(0.8, 0.8, 0.8))
		st.position = Vector2(10, 66)
		st.size = Vector2(440, 10)
		panel.add_child(st)
		if rec["cleared"]:
			var tro := Art.sprite("trophy", 1, false)
			tro.position = Vector2(520, 30)
			tro.scale = Vector2(2, 2)
			panel.add_child(tro)
		# rival portraits
		for i in tier["rivals"].size():
			var k := CpuRoster.get_knight(tier["rivals"][i])
			var info := PlayerInfo.new()
			info.color_idx = k["color"]
			info.helmet_idx = k["helmet"]
			info.emblem_idx = k["emblem"]
			var kv := MenuKit.knight_preview(panel, info, Vector2(420 + i * 30, 80), 1)
			kv.set_facing(-1)
	var back := MenuKit.button(self, "BACK", func(): Game.goto("lobby"))
	back.position = Vector2(270, 332)
	back.size = Vector2(100, 22)
	if first:
		first.grab_focus()
	else:
		back.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Sound.play("menu_back")
		Game.goto("lobby")
