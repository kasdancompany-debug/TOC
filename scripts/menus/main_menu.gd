extends Control
## Title screen: castle lists at golden hour, a joust looping behind the menu.

var _deco: Dictionary
var _fx: PixelFx
var _riders: Array = []
var _phase_t: float = 0.0
var _clashed: bool = false
var _t: float = 0.0
var _logo: Node2D
var _heroes: Array = []


func _ready() -> void:
	_deco = MenuKit.backdrop(self, "bg_menu")
	var world := Node2D.new()
	add_child(world)
	_fx = PixelFx.new()
	_fx.floor_y = 352.0
	world.add_child(_fx)
	for x in [10.0, 602.0]:
		var b := Banner.new()
		b.position = Vector2(x, 60)
		b.w = 28
		b.h = 70
		world.add_child(b)
	for x in [56.0, 584.0]:
		var tor := Torch.new()
		tor.position = Vector2(x, 112)
		world.add_child(tor)
	_spawn_riders()
	_build_logo()
	# four colourful knights in the foreground
	var looks := [[0, 0], [1, 2], [3, 3], [4, 5]]
	var xs := [44.0, 108.0, 532.0, 596.0]
	for i in 4:
		var p := PlayerInfo.new()
		p.color_idx = looks[i][0]
		p.helmet_idx = looks[i][1]
		p.emblem_idx = i % 4
		var kv := MenuKit.knight_preview(self, p, Vector2(xs[i], 356), 2)
		kv.set_facing(1 if xs[i] < 320 else -1)
		_heroes.append(kv)
	var v := MenuKit.vbox(self, Vector2(220, 128), 200, 3)
	var first := MenuKit.button(v, "PLAY TOURNAMENT", func(): _go_mode(Game.Mode.TOURNAMENT))
	MenuKit.button(v, "ROYAL CHAMPIONSHIP", func(): _go_mode(Game.Mode.CHAMPIONSHIP))
	MenuKit.button(v, "QUICK PLAY", func(): _go_mode(Game.Mode.QUICK))
	MenuKit.button(v, "HOW TO PLAY", func(): Game.goto("howto"))
	MenuKit.button(v, "TROPHIES & RECORDS", func(): Game.goto("records"))
	MenuKit.button(v, "SETTINGS", func(): Game.goto("settings"))
	MenuKit.button(v, "CREDITS", func(): Game.goto("credits"))
	MenuKit.button(v, "EXIT", func(): get_tree().quit())
	first.grab_focus()
	var ver := UiTheme.label("V" + str(ProjectSettings.get_setting("application/config/version")) + "  KASDAN STUDIOS", 8, Color(1, 1, 1, 0.6), HORIZONTAL_ALIGNMENT_RIGHT)
	ver.position = Vector2(400, 4)
	ver.size = Vector2(236, 10)
	add_child(ver)
	Sound.music("menu")


func _build_logo() -> void:
	_logo = Node2D.new()
	add_child(_logo)
	var crown := Art.sprite("crown")
	crown.position = Vector2(320, 18)
	crown.scale = Vector2(2, 2)
	_logo.add_child(crown)
	var l1 := UiTheme.label("TOURNAMENT", 32, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	l1.position = Vector2(0, 32)
	l1.size = Vector2(640, 36)
	l1.add_theme_color_override("font_shadow_color", Color(0.45, 0.06, 0.12))
	l1.add_theme_constant_override("shadow_offset_x", 3)
	l1.add_theme_constant_override("shadow_offset_y", 3)
	_logo.add_child(l1)
	var l2 := UiTheme.label("OF CROWS", 40, Color(1, 0.88, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	l2.position = Vector2(0, 68)
	l2.size = Vector2(640, 44)
	l2.add_theme_color_override("font_shadow_color", Color(0.1, 0.05, 0.12))
	l2.add_theme_constant_override("shadow_offset_x", 4)
	l2.add_theme_constant_override("shadow_offset_y", 4)
	_logo.add_child(l2)
	# a crow perched on the logo, and two crows flanking it
	var perch := Art.sprite("crow_perch")
	perch.position = Vector2(470, 62)
	perch.scale = Vector2(3, 3)
	perch.name = "PerchCrow"
	_logo.add_child(perch)
	for x in [150.0, 490.0]:
		var c := Art.sprite("crow_fly", 2)
		c.position = Vector2(x, 92)
		c.scale = Vector2(2, 2)
		c.flip_h = x > 320
		c.name = "Flap%d" % int(x)
		_logo.add_child(c)
	var tag := UiTheme.label("FOUR KNIGHTS. ONE CROWN. ABSOLUTELY NO DIGNITY.", 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	tag.position = Vector2(0, 114)
	tag.size = Vector2(640, 10)
	_logo.add_child(tag)


func _spawn_riders() -> void:
	for r in _riders:
		r.queue_free()
	_riders.clear()
	var a := PlayerInfo.new()
	a.color_idx = randi() % 8
	a.helmet_idx = randi() % 6
	a.emblem_idx = 0
	var b := PlayerInfo.new()
	b.color_idx = (a.color_idx + 1 + randi() % 7) % 8
	b.helmet_idx = randi() % 6
	for i in 2:
		var r := JoustRider.new()
		r.setup(a if i == 0 else b)
		r.position = Vector2(-50 if i == 0 else 690, 352)
		r.set_facing(1 if i == 0 else -1)
		r.reset_for_pass()
		add_child(r)
		r.z_index = -10
		_riders.append(r)
	_clashed = false
	_phase_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	_phase_t += delta
	var flap := _logo.get_children()
	for n in flap:
		if n is Sprite2D and String(n.name).begins_with("Flap"):
			(n as Sprite2D).frame = int(_t * 5.0) % 2
			(n as Sprite2D).position.y = 92 + sin(_t * 2.0 + n.position.x) * 2.0
	var speed := 150.0
	for i in _riders.size():
		var r: JoustRider = _riders[i]
		r.speed = speed
		r.position.x += r.facing * speed * delta
		if absf(_riders[0].position.x - _riders[1].position.x) < 160 and not _clashed:
			r.target_lance_angle = 0.0
		r.animate(delta)
	if not _clashed and absf(_riders[0].position.x - _riders[1].position.x) < 60:
		_clashed = true
		var loser: JoustRider = _riders[randi() % 2]
		var winner: JoustRider = _riders[0] if loser == _riders[1] else _riders[1]
		winner.break_lance()
		var mid: Vector2 = (_riders[0].position + _riders[1].position) * 0.5 + Vector2(0, -44)
		for k in 6:
			_fx.debris("splinter", mid, Vector2(randf_range(-80, 80), randf_range(-180, -60)), randf_range(-15, 15), 1.5)
		loser.knight.pop_helmet(_fx, Vector2(-loser.facing * 70, -200))
		_fx.sparks(mid, 8)
		Sound.play("splinter", -6.0)
		if _deco["crowd"]:
			(_deco["crowd"] as Crowd).cheer(1.0)
		(_deco["crows"] as Crows).scare(mid)
	if _phase_t > 6.0:
		_spawn_riders()
	for i in _heroes.size():
		var kv: KnightVisual = _heroes[i]
		if _clashed and _phase_t < 3.0:
			kv.pose_cheer(_t + i * 0.7)
		else:
			kv.animate(delta, Vector2.ZERO, true)


func _go_mode(m: int) -> void:
	Game.mode = m
	Game.goto("lobby")
