extends Control
## The royal coronation: the champion is crowned with the Crow's Crown while the
## other knights react with varying degrees of dignity.

var _fx: PixelFx
var _champ_kv: Array = []
var _others: Array = []
var _crowns: Array = []
var _t: float = 0.0
var _crow_landed: bool = false
var _deco: Dictionary
var _confetti_t: float = 0.0


func _ready() -> void:
	_deco = MenuKit.backdrop(self, "bg_joust", true)
	var world := Node2D.new()
	add_child(world)
	_fx = PixelFx.new()
	_fx.floor_y = 340.0
	world.add_child(_fx)
	var t: Tournament = Game.tournament
	var standings := t.standings()
	var champs: Array = standings[0]
	# podium
	_podium(world, Rect2(270, 262, 100, 78), "1", UiTheme.GOLD)
	_podium(world, Rect2(170, 290, 90, 50), "2", Color(0.8, 0.8, 0.9))
	_podium(world, Rect2(380, 302, 90, 38), "3", Color(0.8, 0.5, 0.3))
	var rest: Array = []
	for g in standings.slice(1):
		rest.append_array(g)
	var cx := 320.0 - (champs.size() - 1) * 14.0
	for i in champs.size():
		var kv := MenuKit.knight_preview(world, Game.player(champs[i]), Vector2(cx + i * 28, 262), 2)
		_champ_kv.append(kv)
		var crown := Art.sprite("crown")
		crown.scale = Vector2(2, 2)
		crown.position = Vector2(kv.position.x, -40)
		world.add_child(crown)
		_crowns.append(crown)
	var spots := [Vector2(215, 290), Vector2(425, 302), Vector2(540, 340), Vector2(100, 340)]
	for i in rest.size():
		var kv2 := MenuKit.knight_preview(world, Game.player(rest[i]), spots[mini(i, 3)], 2)
		kv2.set_facing(1 if kv2.position.x < 320 else -1)
		_others.append({"kv": kv2, "kind": i})
	var names: Array = []
	for s in champs:
		names.append(Game.player(s).full_name())
	MenuKit.title(self, "ALL HAIL THE CHAMPION" + ("S!" if champs.size() > 1 else "!"), 40, 32)
	var nl := UiTheme.label(" & ".join(names), 16, Game.player(champs[0]).ui_color(), HORIZONTAL_ALIGNMENT_CENTER)
	nl.position = Vector2(0, 78)
	nl.size = Vector2(640, 18)
	add_child(nl)
	var sub := UiTheme.label("WEARER OF THE CROW'S CROWN OF CROWNHAVEN", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 98)
	sub.size = Vector2(640, 10)
	add_child(sub)
	# final standings box
	var box := MenuKit.panel(self, Rect2(8, 116, 150, 20 + 12 * t.slots.size()), true)
	var yy := 6
	var pos := 0
	for g in standings:
		for s in g:
			var p: PlayerInfo = Game.player(s)
			var l := UiTheme.label("%s %s  %d" % [Scoring.ordinal(pos), p.display_name(), int(t.scores[s])], 8, p.ui_color())
			l.position = Vector2(6, yy)
			l.size = Vector2(140, 10)
			box.add_child(l)
			yy += 12
		pos += (g as Array).size()
	if Game.mode == Game.Mode.CHAMPIONSHIP:
		var human_won := false
		for s in champs:
			if not Game.player(s).is_ai:
				human_won = true
		var msg := ("%s CONQUERED!" % CpuRoster.TIERS[Game.champ_tier]["name"]) if human_won else "THE CROWN ELUDES YOU... THIS TIME."
		var cm := UiTheme.label(msg, 8, UiTheme.GOLD if human_won else Color(1, 0.6, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
		cm.position = Vector2(0, 108)
		cm.size = Vector2(640, 10)
		add_child(cm)
		if human_won:
			var tro := Art.sprite("trophy")
			tro.position = Vector2(560, 160)
			tro.scale = Vector2(3, 3)
			add_child(tro)
	var ty := 150
	for id in Game.last_trophies:
		for tr in Profile.TROPHIES:
			if tr["id"] == id:
				var l2 := UiTheme.label("TROPHY: " + tr["name"], 8, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
				l2.position = Vector2(400, ty)
				l2.size = Vector2(232, 10)
				add_child(l2)
				ty += 11
				var rw := Profile.reward_text(tr)
				if rw != "":
					var l3 := UiTheme.label("NEW: " + rw, 8, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
					l3.autowrap_mode = TextServer.AUTOWRAP_WORD
					l3.position = Vector2(400, ty)
					l3.size = Vector2(232, 10)
					ty += 10
					add_child(l3)
					ty += 13
	var v := MenuKit.vbox(self, Vector2(486, 300), 146, 3)
	var again := MenuKit.button(v, "PLAY AGAIN", func(): Game.new_tournament_same_players(), 8)
	MenuKit.button(v, "MAIN MENU", func(): Game.goto("menu"), 8)
	again.grab_focus()
	Sound.music("victory")
	Sound.play("fanfare")
	Sound.play("cheer")
	if _deco["crowd"]:
		(_deco["crowd"] as Crowd).cheer(1.5)
	if Game.auto_test:
		Game.goto("menu")


func _podium(parent: Node, r: Rect2, n: String, c: Color) -> void:
	var p := ColorRect.new()
	p.position = r.position
	p.size = r.size
	p.color = Color(0.45, 0.28, 0.14)
	parent.add_child(p)
	var top := ColorRect.new()
	top.position = r.position
	top.size = Vector2(r.size.x, 4)
	top.color = c
	parent.add_child(top)
	var l := UiTheme.label(n, 24, c, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = r.position + Vector2(0, 12)
	l.size = Vector2(r.size.x, 28)
	parent.add_child(l)


func _process(delta: float) -> void:
	_t += delta
	for i in _crowns.size():
		var crown: Sprite2D = _crowns[i]
		var kv: KnightVisual = _champ_kv[i]
		var target_y := kv.position.y - 72
		if _t < 1.6:
			crown.position.y = lerpf(-40.0, target_y, smoothstep(0.0, 1.6, _t))
			crown.rotation = sin(_t * 6.0) * 0.15 * (1.6 - _t)
		else:
			crown.position.y = target_y + sin(_t * 4.0) * 1.0
			crown.rotation = 0
			if not _crow_landed:
				_crow_landed = true
				_fx.confetti(Vector2(320, 230), 90, 260)
				_fx.sparks(Vector2(kv.position.x, target_y), 20)
				Sound.play("crown")
				Sound.play("cheer")
				(_deco["crows"] as Crows).scare(Vector2(320, 200))
		kv.pose_cheer(_t + i)
	_confetti_t -= delta
	if _t > 1.6 and _confetti_t <= 0.0:
		_confetti_t = 0.7
		_fx.confetti(Vector2(randf_range(120, 520), 120), 18, 120)
	for o in _others:
		var kv2: KnightVisual = o["kv"]
		match int(o["kind"]):
			0:
				kv2.pose_cheer(_t * 0.6)  # polite applause
			1:
				kv2.pose_sad(_t)
			2:
				if _t > 2.0 and not kv2.helmet_off:
					kv2.pop_helmet(_fx, Vector2(60, -220))  # helmet flies off in dismay
				kv2.animate(delta, Vector2.ZERO, true)
			_:
				kv2.rotation = lerp_angle(kv2.rotation, -PI * 0.5, minf(1.0, delta * 3.0)) if _t > 2.5 else 0.0  # faints
