extends Control
## Tournament standings between events, with animated point bars.

var _bars: Array = []
var _t: float = 0.0


func _ready() -> void:
	MenuKit.backdrop(self, "bg_menu", true, 0.6)
	var t: Tournament = Game.tournament
	var done := t.is_finished()
	MenuKit.title(self, "FINAL STANDINGS" if done else "TOURNAMENT STANDINGS", 10, 24)
	var sub := UiTheme.label("EVENT %d OF %d COMPLETE" % [t.index, t.events.size()], 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 38)
	sub.size = Vector2(640, 10)
	add_child(sub)
	var max_pts := 1
	for s in t.scores:
		max_pts = maxi(max_pts, int(t.scores[s]))
	var y := 60
	var pos := 0
	for group in t.standings():
		for slot in group:
			var p: PlayerInfo = Game.player(slot)
			var row := MenuKit.panel(self, Rect2(70, y, 500, 42), true)
			var place := UiTheme.label(Scoring.ordinal(pos), 16, UiTheme.GOLD if pos == 0 else Color.WHITE)
			place.position = Vector2(8, 12)
			place.size = Vector2(50, 18)
			row.add_child(place)
			MenuKit.knight_preview(row, p, Vector2(76, 36), 1)
			var nm := UiTheme.label(p.full_name(), 8, p.ui_color())
			nm.position = Vector2(92, 6)
			nm.size = Vector2(260, 10)
			row.add_child(nm)
			var bar := ColorRect.new()
			bar.color = p.tint()
			bar.position = Vector2(92, 20)
			bar.size = Vector2(0, 12)
			row.add_child(bar)
			var pts := UiTheme.label("%d" % int(t.scores[slot]), 16, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
			pts.position = Vector2(400, 12)
			pts.size = Vector2(90, 18)
			row.add_child(pts)
			if pos == 0 and not done:
				var crown := Art.sprite("crown", 1, false)
				crown.position = Vector2(64, 2)
				row.add_child(crown)
			_bars.append({"bar": bar, "w": 300.0 * float(t.scores[slot]) / float(max_pts)})
			y += 48
		pos += (group as Array).size()
	var next_text := ""
	if not done:
		next_text = "NEXT EVENT: " + Game.EVENTS[t.current_event()]["name"]
	elif t.champions().size() > 1 and t.tiebreak_place.is_empty():
		next_text = "A TIE AT THE TOP! A SUDDEN-DEATH JOUST WILL DECIDE IT!"
	else:
		next_text = "THE CROWN AWAITS ITS CHAMPION..."
	var nl := UiTheme.label(next_text, 8, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	nl.position = Vector2(0, 312)
	nl.size = Vector2(640, 10)
	add_child(nl)
	var b := MenuKit.button(self, "CONTINUE", func(): Game.after_leaderboard())
	b.position = Vector2(250, 326)
	b.size = Vector2(140, 22)
	b.grab_focus()
	if Game.auto_test:
		Game.after_leaderboard()


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / 0.8, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	for b in _bars:
		(b["bar"] as ColorRect).size.x = roundf(float(b["w"]) * k)
