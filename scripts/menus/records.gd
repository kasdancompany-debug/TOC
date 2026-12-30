extends Control
## Trophy cabinet, career statistics, personal bests and championship records.


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.7)
	MenuKit.title(self, "TROPHIES & RECORDS", 6, 24)
	var tp := MenuKit.panel(self, Rect2(10, 36, 372, 290), true)
	var y := 6
	for t in Profile.TROPHIES:
		var has := Profile.has_trophy(t["id"])
		var icon := Art.sprite("trophy", 1, false)
		icon.position = Vector2(6, y + 2)
		icon.modulate = Color.WHITE if has else Color(0.2, 0.2, 0.25)
		icon.scale = Vector2(0.75, 0.75) if false else Vector2.ONE
		tp.add_child(icon)
		var n := UiTheme.label(t["name"], 8, UiTheme.GOLD if has else Color(0.6, 0.6, 0.65))
		n.position = Vector2(26, y)
		n.size = Vector2(340, 10)
		tp.add_child(n)
		var r := Profile.reward_text(t)
		var d := UiTheme.label(t["desc"] + (("  REWARD: " + r) if r != "" else ""), 8, Color.WHITE if has else Color(0.55, 0.55, 0.6))
		d.position = Vector2(26, y + 11)
		d.size = Vector2(340, 10)
		d.clip_text = true
		tp.add_child(d)
		y += 28
	var sp := MenuKit.panel(self, Rect2(390, 36, 240, 290), true)
	var s := Profile.stats
	var lines := [
		["CAREER", UiTheme.GOLD],
		["TOURNAMENTS PLAYED: %d" % s["tournaments_played"], Color.WHITE],
		["TOURNAMENTS WON: %d" % s["tournaments_won"], Color.WHITE],
		["EVENTS PLAYED: %d" % s["events_played"], Color.WHITE],
		["EVENT VICTORIES: %d" % s["events_won"], Color.WHITE],
		["JOUSTS WON: %d" % s["jousts_won"], Color.WHITE],
		["KNIGHTS UNHORSED: %d" % s["unhorsings"], Color.WHITE],
		["PERFECT STRIKES: %d" % s["perfect_strikes"], Color.WHITE],
		["KNOCKOUTS: %d" % s["knockouts"], Color.WHITE],
		["RING-OUTS: %d" % s["ring_outs"], Color.WHITE],
		["TARGETS HIT: %d / %d ARROWS" % [s["targets_hit"], s["arrows_fired"]], Color.WHITE],
		["CROWN HELD: %d SEC" % s["crown_seconds"], Color.WHITE],
		["", Color.WHITE],
		["PERSONAL BESTS", UiTheme.GOLD],
		["ARCHERY HIGH SCORE: %d" % Profile.high_scores["archery"], Color.WHITE],
		["LONGEST CROWN HOLD: %d SEC" % Profile.high_scores["crown"], Color.WHITE],
		["COLOURS %d/%d   HELMS %d/%d" % [Profile.colors.size(), Cosmetics.COLORS.size(), Profile.helmets.size(), Cosmetics.HELMETS.size()], Color(1, 0.85, 0.7)],
		["SHIELDS %d/%d" % [Profile.emblems.size(), Cosmetics.EMBLEMS.size()], Color(1, 0.85, 0.7)],
		["", Color.WHITE],
		["ROYAL CHAMPIONSHIP", UiTheme.GOLD],
	]
	for t in CpuRoster.TIERS.size():
		var rec: Dictionary = Profile.championship[t]
		var st := "CLEARED " + str(rec["date"]) if rec["cleared"] else ("BEST: " + Scoring.ordinal(int(rec["best_place"]) - 1) if int(rec["best_place"]) > 0 else "-")
		lines.append(["%s: %s" % [CpuRoster.TIERS[t]["short"], st], Color.WHITE])
	var yy := 6
	for l in lines:
		var lab := UiTheme.label(l[0], 8, l[1])
		lab.position = Vector2(8, yy)
		lab.size = Vector2(228, 10)
		sp.add_child(lab)
		yy += 13
	var b := MenuKit.button(self, "BACK", func(): Game.goto("menu"))
	b.position = Vector2(280, 334)
	b.size = Vector2(100, 22)
	b.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Sound.play("menu_back")
		Game.goto("menu")
