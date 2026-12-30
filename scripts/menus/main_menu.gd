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
	world.add_child(Ambience.new().setup("pollen", 18))
	_build_cast()
	_logo = Node2D.new()
	add_child(_logo)
	var logo := Art.sprite("logo", 1, false)
	logo.position = Vector2(90, -6)
	_logo.add_child(logo)
	_logo.add_child(OutlineText.make("FOUR KNIGHTS. ONE CROWN. ABSOLUTELY NO DIGNITY.", 8, Color(1, 0.92, 0.75), Rect2(0, 140, 640, 12)))
	var frame := MenuKit.panel(self, Rect2(226, 156, 188, 174), true)
	var v := MenuKit.vbox(self, Vector2(240, 164), 160, 3)
	var first := MenuKit.button(v, "PLAY TOURNAMENT", func(): _go_mode(Game.Mode.TOURNAMENT))
	MenuKit.button(v, "ROYAL CHAMPIONSHIP", func(): _go_mode(Game.Mode.CHAMPIONSHIP))
	MenuKit.button(v, "QUICK PLAY", func(): _go_mode(Game.Mode.QUICK))
	MenuKit.button(v, "HOW TO PLAY", func(): Game.goto("howto"))
	MenuKit.button(v, "TROPHIES & RECORDS", func(): Game.goto("records"))
	MenuKit.button(v, "SETTINGS", func(): Game.goto("settings"))
	MenuKit.button(v, "CREDITS", func(): Game.goto("credits"))
	MenuKit.button(v, "EXIT", func(): get_tree().quit())
	v.resized.connect(func(): frame.size.y = v.size.y + 16)
	first.grab_focus()
	var ver := UiTheme.label("V" + str(ProjectSettings.get_setting("application/config/version")), 8, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_RIGHT)
	ver.position = Vector2(560, 348)
	ver.size = Vector2(76, 10)
	add_child(ver)
	Sound.music("menu")


## Two mounted champions face off across the lists, flanked by knights on foot.
func _build_cast() -> void:
	var looks: Array = Cosmetics.SIGNATURE
	var riders := [[2, 4, 92.0, 1], [6, 1, 548.0, -1]]
	for rd in riders:
		var p := PlayerInfo.new()
		p.color_idx = rd[0]
		p.helmet_idx = rd[1]
		var r := JoustRider.new()
		r.setup(p)
		r.position = Vector2(rd[2], 340)
		r.set_facing(rd[3])
		r.reset_for_pass()
		r.z_index = -5
		add_child(r)
		_riders.append(r)
	var xs := [30.0, 160.0, 480.0, 610.0]
	for i in 4:
		var p := PlayerInfo.new()
		p.color_idx = looks[i][0]
		p.helmet_idx = looks[i][1]
		p.emblem_idx = looks[i][2]
		var kv := MenuKit.knight_preview(self, p, Vector2(xs[i], 358), 2)
		kv.set_facing(1 if xs[i] < 320 else -1)
		_heroes.append(kv)


func _process(delta: float) -> void:
	_t += delta
	for r in _riders:
		var rider: JoustRider = r
		rider.target_lance_angle = JoustRider.LANCE_RAISED + sin(_t * 1.5 + rider.position.x) * 6.0
		rider.animate(delta)
	for i in _heroes.size():
		var kv: KnightVisual = _heroes[i]
		if fmod(_t + i * 1.3, 7.0) < 1.2:
			kv.pose_cheer(_t * 1.5 + i)
		else:
			kv.animate(delta, Vector2.ZERO, true)
	if fmod(_t, 9.0) < delta and _deco["crowd"]:
		(_deco["crowd"] as Crowd).cheer(0.9)
		Sound.play("cheer", -14.0)


func _go_mode(m: int) -> void:
	Game.mode = m
	Game.goto("lobby")
