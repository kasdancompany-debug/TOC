class_name MinigameBase
extends Node2D
## Shared round framework for every event: intro + countdown, timer, controllers
## (human or CPU), pause, controller loss, hit-stop/shake/flash and the ending.

var players: Array = []
var controllers: Dictionary = {}   # slot -> KnightController
var state: String = "intro"        # intro, play, ending
var round_time: float = 60.0
var time_left: float = 60.0
var use_timer: bool = true
var title_text: String = "EVENT"
var start_line: String = ""

var world: Node2D
var fx: PixelFx
var hud: Hud
var crowd: Crowd
var crows: Crows
var pause_menu: PauseMenu
var rng := RandomNumberGenerator.new()
var elapsed: float = 0.0

var _shake: float = 0.0
var _flash: ColorRect
var _ended: bool = false
var _resume_guard: float = 0.0
var _zoom: float = 1.0
var _zoom_center := Vector2(320, 180)
var _zoom_tween: Tween
var _kick := Vector2.ZERO
var _kick_vel := Vector2.ZERO
var _shake_t: float = 0.0


func _ready() -> void:
	rng.randomize()
	players = Game.event_players.duplicate()
	if players.is_empty():
		_make_test_players()
	world = Node2D.new()
	add_child(world)
	hud = Hud.new()
	add_child(hud)
	for p in players:
		controllers[p.slot] = make_controller(p)
	build()
	crows = Crows.new()
	crows.z_index = 5
	world.add_child(crows)
	fx = PixelFx.new()
	world.add_child(fx)
	setup_decor()
	hud.setup(players)
	if not use_timer:
		hud.hide_timer()
	time_left = round_time
	hud.set_timer(time_left)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	var fl := CanvasLayer.new()
	fl.layer = 30
	fl.add_child(_flash)
	add_child(fl)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resumed.connect(func(): _resume_guard = 0.25)
	pause_menu.restart_requested.connect(func(): Game.start_event())
	pause_menu.quit_requested.connect(func(): Game.goto("menu"))
	pause_menu.cpu_takeover_requested.connect(_cpu_takeover)
	Fx.shake_requested.connect(_on_shake)
	Fx.flash_requested.connect(_on_flash)
	Fx.kick_requested.connect(func(d: Vector2): _kick_vel += d * 60.0)
	_add_vignette()
	Inputs.device_disconnected.connect(_on_device_disconnected)
	Inputs.device_connected.connect(_on_device_connected)
	if Game.EVENTS.has(Game.current_event()):
		Sound.music(Game.event_info()["music"])
	_intro()


func _make_test_players() -> void:
	# Allows running a minigame scene directly from the editor.
	Game.humans = []
	var h := PlayerInfo.new()
	h.device = Inputs.KB_A
	Game.humans.append(h)
	Game.build_roster(4, 0.55)
	players = Game.roster.duplicate()
	Game.event_players = players.duplicate()


## Override points ------------------------------------------------------------
func build() -> void:
	pass


func setup_decor() -> void:
	pass


func make_ai(_p: PlayerInfo) -> KnightController:
	return KnightController.new()


func tick(_delta: float) -> void:
	pass


func on_play_started() -> void:
	pass


func on_time_up() -> void:
	pass


func on_controller_replaced(_slot: int) -> void:
	pass


## ---------------------------------------------------------------------------
func make_controller(p: PlayerInfo) -> KnightController:
	if p.is_ai or Game.auto_test:
		if p.ai == null:
			p.ai = AiProfile.make(CpuRoster.get_knight(maxi(p.cpu_id, 0)), CpuRoster.SKILL_FOR_DIFFICULTY[Game.cpu_difficulty])
		return make_ai(p)
	return HumanController.new(p.device)


func _intro() -> void:
	state = "intro"
	var fast := Game.auto_test
	hud.announce(title_text, UiTheme.GOLD, Game.EVENTS.get(Game.current_event(), {}).get("goal", ""), 0.9 if not fast else 0.1)
	Sound.play("fanfare_short")
	await _wait(1.4 if not fast else 0.2)
	for n in [3, 2, 1]:
		if not fast:
			hud.announce(str(n), Color.WHITE, "", 0.5, 32)
			Sound.play("count")
		await _wait(0.6 if not fast else 0.05)
	hud.announce(start_line if start_line != "" else Announcer.line("start"), UiTheme.GOLD, "", 0.7)
	Sound.play("go")
	if crowd:
		crowd.cheer(0.8)
	state = "play"
	on_play_started()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, false).timeout


func _physics_process(delta: float) -> void:
	elapsed += delta
	if _resume_guard > 0.0:
		_resume_guard -= delta
	elif state != "ending":
		for p in players:
			if not p.is_ai and not Game.auto_test and Inputs.just_pressed(p.device, "pause"):
				pause_menu.open()
				return
	for slot in controllers:
		var c: KnightController = controllers[slot]
		if state == "play":
			c.update(delta)
		else:
			c.clear()
	if state == "play" and use_timer:
		time_left -= delta
		hud.set_timer(time_left)
		if time_left <= 0.0:
			time_left = 0.0
			on_time_up()
	tick(delta)
	# safety net: no round may run forever
	if state == "play" and elapsed > round_time + 120.0:
		push_warning("Round exceeded safety limit; forcing end")
		force_end()
	# trauma shake (smooth noise, quadratic falloff) + spring-damped directional kick
	var off := Vector2.ZERO
	_shake_t += delta * 40.0
	if _shake > 0.0:
		_shake = move_toward(_shake, 0.0, delta * 18.0)
		var amt := _shake * _shake / 6.0
		off = Vector2(sin(_shake_t * 1.7) + sin(_shake_t * 3.1) * 0.5, cos(_shake_t * 1.3) + sin(_shake_t * 2.7) * 0.5) * amt * 0.7
	_kick_vel += -_kick * 900.0 * delta
	_kick_vel *= maxf(0.0, 1.0 - 14.0 * delta)
	_kick += _kick_vel * delta
	_apply_camera((off + _kick).round())


func _apply_camera(off: Vector2) -> void:
	world.scale = Vector2(_zoom, _zoom)
	var half := Vector2(320, 180) / _zoom
	var c := Vector2(clampf(_zoom_center.x, half.x, 640.0 - half.x), clampf(_zoom_center.y, half.y, 360.0 - half.y))
	world.position = (Vector2(320, 180) - c * _zoom + off).round()


## Smash-style dramatic punch-in on a big moment (2x keeps pixels crisp).
func punch_zoom(point: Vector2, hold: float = 0.45) -> void:
	if not Settings.screen_shake or Game.auto_test:
		return
	if _zoom_tween:
		_zoom_tween.kill()
	_zoom = 2.0
	_zoom_center = point
	_zoom_tween = create_tween().set_ignore_time_scale(true)
	_zoom_tween.tween_interval(hold)
	_zoom_tween.tween_property(self, "_zoom", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Fallback ranking used by the safety net; minigames can override.
func force_end() -> void:
	var all: Array = []
	for p in players:
		all.append(p.slot)
	end_round([all], "TIME!")


func end_round(rankings: Array, headline: String = "", winner_pos: Vector2 = Vector2(-1, -1)) -> void:
	if _ended:
		return
	_ended = true
	state = "ending"
	if not Game.auto_test:
		Fx.slowmo(0.3, 0.8)
	var wtext := headline
	var sub := ""
	if wtext == "":
		if rankings.size() > 0 and (rankings[0] as Array).size() == 1:
			var w: PlayerInfo = Game.player(rankings[0][0])
			wtext = Announcer.line("win")
			sub = "%s TAKES THE EVENT!" % (w.full_name() if w else "?")
		else:
			wtext = Announcer.line("tie")
	hud.announce(wtext, UiTheme.GOLD, sub, 2.0)
	Sound.play("fanfare")
	Sound.play("cheer", -3.0)
	if crowd:
		crowd.cheer(1.5)
	if crows:
		crows.scare(Vector2(320, 180))
	if winner_pos.x >= 0:
		fx.confetti(winner_pos, 50)
	await get_tree().create_timer(2.6 if not Game.auto_test else 0.1, false, false, true).timeout
	Fx.reset()
	Game.finish_event(rankings)


func ctrl(slot: int) -> KnightController:
	return controllers[slot]


func shake(amount: float) -> void:
	Fx.shake(amount)


func _add_vignette() -> void:
	var v := Node2D.new()
	v.draw.connect(func():
		for i in 6:
			var a := 0.05 * (6 - i) / 6.0
			v.draw_rect(Rect2(0, 0, 640, 2 + i * 2), Color(0.05, 0.02, 0.08, a))
			v.draw_rect(Rect2(0, 358 - i * 2, 640, 2 + i * 2), Color(0.05, 0.02, 0.08, a))
			v.draw_rect(Rect2(0, 0, 3 + i * 3, 360), Color(0.05, 0.02, 0.08, a))
			v.draw_rect(Rect2(637 - i * 3, 0, 3 + i * 3, 360), Color(0.05, 0.02, 0.08, a)))
	var cl := CanvasLayer.new()
	cl.layer = 9
	cl.add_child(v)
	add_child(cl)


func _on_shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func _on_flash(color: Color, duration: float) -> void:
	_flash.color = color
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_flash, "color:a", 0.0, duration)


func _on_device_disconnected(device: int) -> void:
	if Game.auto_test:
		return
	for p in players:
		if not p.is_ai and p.device == device:
			pause_menu.open("%s'S CONTROLLER DISCONNECTED. RECONNECT IT TO CONTINUE, OR LET A CPU KNIGHT TAKE OVER." % p.tag(), p.slot)
			return


func _on_device_connected(device: int) -> void:
	var waiting := pause_menu.waiting_slot()
	if waiting < 0:
		return
	var p: PlayerInfo = Game.player(waiting)
	if p == null:
		return
	# Same controller returning, or a fresh pad that nobody else is using.
	var in_use := false
	for o in players:
		if not o.is_ai and o.device == device and o.slot != waiting:
			in_use = true
	if not in_use:
		p.device = device
		for h in Game.humans:
			if h.slot == waiting:
				h.device = device
		controllers[waiting] = HumanController.new(device)
		pause_menu.device_reconnected()


func _cpu_takeover(slot: int) -> void:
	var p: PlayerInfo = Game.player(slot)
	if p == null:
		return
	p.is_ai = true
	p.ai = AiProfile.make(CpuRoster.get_knight(0), CpuRoster.SKILL_FOR_DIFFICULTY[Game.cpu_difficulty])
	controllers[slot] = make_ai(p)
	on_controller_replaced(slot)
	_resume_guard = 0.25


func _notification(what: int) -> void:
	# Auto-pause when the window loses focus or the OS suspends the app.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == "play" and not Game.auto_test and pause_menu and not pause_menu.visible:
			pause_menu.open()


func add_background(tex_name: String, clouds: String = "") -> Sprite2D:
	var bg := Art.sprite(tex_name, 1, false)
	bg.z_index = -100
	world.add_child(bg)
	if clouds != "":
		add_clouds(world, clouds)
	return bg


## Slowly drifting, wrapping cloud layer (lightweight parallax).
static func add_clouds(parent: Node, tex_name: String, speed: float = 4.0) -> void:
	for i in 2:
		var c := Art.sprite(tex_name, 1, false)
		c.z_index = -99
		c.position = Vector2(i * 640, 0)
		c.set_meta("speed", speed)
		parent.add_child(c)
	var mover := Node.new()
	mover.set_script(load("res://scripts/components/cloud_drift.gd"))
	mover.set_meta("speed", speed)
	mover.set_meta("tex", tex_name)
	parent.add_child(mover)
