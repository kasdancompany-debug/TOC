class_name KingsArchery
extends MinigameBase
## KING'S ARCHERY - fixed shooting positions, shared target field, 45 seconds.
## Standard +1 (bullseye +2), moving +2 (+3), golden +5, King's portrait -3.
## A tie for first goes to a short sudden-death on golden targets.

const ARCHER_Y := 318.0
const ARROW_SPEED := 430.0
const ARROW_GRAVITY := 260.0
const COOLDOWN := 0.42
const AIM_SPEED := 120.0
const FIELD := Rect2(30, 44, 580, 200)

var archers: Dictionary = {}     # slot -> {kv, bow, angle, cd, pos}
var arrows: Array = []           # {node, pos, vel, slot, life}
var targets: Array = []          # {node, kind, pos, vel, r, life, phase}
var scores: Dictionary = {}
var guide: Node2D
var sudden: bool = false
var sudden_slots: Array = []
var _spawn_t: float = 0.0
var _gold_t: float = 6.0


func build() -> void:
	title_text = "KING'S ARCHERY"
	start_line = "LOOSE!"
	round_time = 45.0
	add_background("bg_courtyard", "clouds_day")
	crowd = Crowd.new()
	crowd.z_index = -60
	crowd.setup([Rect2(0, 196, 640, 18)], 1.0, 31)
	world.add_child(crowd)
	# hay bales and the shooting line
	var deco := Node2D.new()
	deco.z_index = -40
	deco.draw.connect(func():
		deco.draw_rect(Rect2(0, 326, 640, 34), Color(0.45, 0.32, 0.2))
		deco.draw_rect(Rect2(0, 326, 640, 2), Color(0.7, 0.55, 0.3))
		for x in [16.0, 160.0, 320.0, 480.0, 612.0]:
			deco.draw_rect(Rect2(x - 12, 300, 24, 16), Color(0.85, 0.7, 0.3))
			deco.draw_rect(Rect2(x - 12, 300, 24, 2), Color(0.98, 0.88, 0.5))
			for i in 4:
				deco.draw_rect(Rect2(x - 10 + i * 6, 303, 1, 12), Color(0.68, 0.52, 0.2))
			deco.draw_rect(Rect2(x - 12, 316, 24, 2), Color(0.5, 0.36, 0.14)))
	world.add_child(deco)
	for x in [110.0, 270.0, 370.0, 530.0]:
		var b := Banner.new()
		b.position = Vector2(x, 224)
		b.w = 14
		b.h = 28
		b.z_index = -50
		world.add_child(b)
	var spots := _archer_spots(players.size())
	var i := 0
	for p in players:
		var kv := KnightVisual.new()
		world.add_child(kv)
		kv.setup(p, true)
		kv.position = Vector2(spots[i], ARCHER_Y)
		kv.z_index = 10
		var bow := Art.sprite("bow")
		bow.z_index = 11
		world.add_child(bow)
		var start_angle := -60.0 if spots[i] < 320 else -120.0
		archers[p.slot] = {"kv": kv, "bow": bow, "angle": start_angle, "cd": 0.0, "pos": Vector2(spots[i], ARCHER_Y - 16)}
		scores[p.slot] = 0
		i += 1
	guide = Node2D.new()
	guide.z_index = 12
	guide.draw.connect(_draw_guides)
	world.add_child(guide)


func _archer_spots(n: int) -> Array:
	match n:
		2:
			return [220.0, 420.0]
		3:
			return [160.0, 320.0, 480.0]
	return [90.0, 240.0, 400.0, 550.0]


func setup_decor() -> void:
	world.add_child(Ambience.new().setup("pollen"))
	fx.floor_y = 326.0
	for x in [40.0, 600.0]:
		crows.add_perch(Vector2(x, 210), x > 320)


func make_ai(p: PlayerInfo) -> KnightController:
	return ArcheryAI.new(self, p.slot, p.ai)


func on_play_started() -> void:
	for n in 3:
		_spawn_target("standard")
	_spawn_target("moving")


func can_shoot(slot: int) -> bool:
	return state == "play" and (not sudden or sudden_slots.has(slot))


func tick(delta: float) -> void:
	for slot in archers:
		var a: Dictionary = archers[slot]
		var kv: KnightVisual = a["kv"]
		var c: KnightController = controllers[slot]
		a["cd"] = maxf(0.0, float(a["cd"]) - delta)
		if can_shoot(slot):
			var stick := c.move
			if stick.length() > 0.7 and stick.y < -0.2 and not (controllers[slot] is ArcheryAI):
				var want := rad_to_deg(stick.angle())
				a["angle"] = move_toward(float(a["angle"]), want, AIM_SPEED * 2.0 * delta)
			else:
				a["angle"] = float(a["angle"]) + c.move.x * AIM_SPEED * delta
			a["angle"] = clampf(float(a["angle"]), -172.0, -8.0)
			if c.attack_pressed and float(a["cd"]) <= 0.0:
				_fire(slot)
		var ang := deg_to_rad(float(a["angle"]))
		kv.set_facing(1 if cos(ang) >= 0.0 else -1)
		var bow: Sprite2D = a["bow"]
		bow.position = (a["pos"] as Vector2) + Vector2.from_angle(ang) * 9.0
		bow.rotation = ang
		bow.flip_v = false
		kv.sword_angle = 120.0
		kv.shield_pos = Vector2(-2, -8)
		kv.animate(delta, Vector2.ZERO, true)
		if float(a["cd"]) > COOLDOWN - 0.1:
			kv.rig.position.x = -kv.facing  # recoil
		else:
			kv.rig.position.x = 0
	_update_arrows(delta)
	_update_targets(delta)
	guide.queue_redraw()
	for slot in scores:
		hud.set_value(slot, str(int(scores[slot])), UiTheme.GOLD if sudden and sudden_slots.has(slot) else Color.WHITE, "PTS")
	if state == "play":
		_spawn_t -= delta
		_gold_t -= delta
		var std := 0
		var mov := 0
		var pen := 0
		for t in targets:
			match t["kind"]:
				"standard":
					std += 1
				"moving":
					mov += 1
				"penalty":
					pen += 1
		if sudden:
			if targets.size() < 3 and _spawn_t <= 0.0:
				_spawn_t = 0.5
				_spawn_target("gold")
		elif _spawn_t <= 0.0:
			_spawn_t = 0.7
			if std < 3:
				_spawn_target("standard")
			elif mov < 2:
				_spawn_target("moving")
			elif pen < 1 and randf() < 0.4:
				_spawn_target("penalty")
		if not sudden and _gold_t <= 0.0:
			_gold_t = randf_range(5.0, 8.0)
			_spawn_target("gold")


func _fire(slot: int) -> void:
	var a: Dictionary = archers[slot]
	a["cd"] = COOLDOWN
	var ang := deg_to_rad(float(a["angle"]))
	var s := Art.sprite("arrow")
	s.z_index = 15
	var f := Art.sprite("arrow_fletch")
	f.modulate = Game.player(slot).tint()
	s.add_child(f)
	world.add_child(s)
	var start: Vector2 = (a["pos"] as Vector2) + Vector2.from_angle(ang) * 10.0
	arrows.append({"node": s, "pos": start, "vel": Vector2.from_angle(ang) * ARROW_SPEED, "slot": slot, "life": 3.0})
	Sound.play("bow", -2.0)
	Game.add_stat(slot, "arrows")


func _update_arrows(delta: float) -> void:
	var i := 0
	while i < arrows.size():
		var ar: Dictionary = arrows[i]
		var v: Vector2 = ar["vel"]
		v.y += ARROW_GRAVITY * delta
		ar["vel"] = v
		var p: Vector2 = (ar["pos"] as Vector2) + v * delta
		ar["pos"] = p
		ar["life"] = float(ar["life"]) - delta
		var n: Sprite2D = ar["node"]
		n.position = p.round()
		fx.burst(p, 1, [Game.player(int(ar["slot"])).ui_color()], 0, 0, 0.0, 0.18, 1)
		n.rotation = v.angle()
		var hit := false
		for t in targets:
			if (t["pos"] as Vector2).distance_to(p) <= float(t["r"]):
				_hit_target(t, ar, (t["pos"] as Vector2).distance_to(p))
				hit = true
				break
		if hit or p.y > 330.0 or p.x < -20 or p.x > 660 or float(ar["life"]) <= 0.0:
			if not hit and p.y > 320.0:
				fx.dust(Vector2(p.x, 326), 3)
			n.queue_free()
			arrows.remove_at(i)
			continue
		i += 1


func _hit_target(t: Dictionary, ar: Dictionary, dist: float) -> void:
	var slot: int = ar["slot"]
	var p: PlayerInfo = Game.player(slot)
	var pts := 0
	var label := ""
	var col := p.ui_color()
	match t["kind"]:
		"standard":
			pts = 2 if dist < 4.5 else 1
			label = "BULLSEYE! +2" if pts == 2 else "+1"
		"moving":
			pts = 3 if dist < 4.5 else 2
			label = "BULLSEYE! +3" if pts == 3 else "+2"
		"gold":
			pts = 5
			label = "GOLDEN! +5"
			col = UiTheme.GOLD
		"penalty":
			pts = -3
			label = "-3  " + Announcer.line("penalty")
			col = Color(1, 0.4, 0.35)
	scores[slot] = int(scores[slot]) + pts
	Game.add_stat(slot, "targets")
	var pos: Vector2 = t["pos"]
	fx.text(pos + Vector2(0, -16), label, p.ui_color(), 8 if pts < 5 else 16, 20, 1.0)
	if pts < 0:
		Sound.play("penalty")
		Sound.play("aww", -6.0)
		shake(2.0)
		if crowd:
			crowd.cheer(0.3)
		crows.scare(pos, 200)
	else:
		Sound.play("thunk")
		Sound.play("point", -4.0 + pts, 0.02, 1.0 + pts * 0.06)
		if pts >= 3:
			Fx.hitstop(0.05)
			if crowd:
				crowd.cheer(0.6)
	for k in 5:
		fx.debris("splinter", pos, Vector2(randf_range(-90, 90), randf_range(-160, -40)), randf_range(-15, 15), 1.0)
	fx.burst(pos, 12 if pts < 5 else 26, [Color.WHITE, col, UiTheme.GOLD], 40, 130, 200.0, 0.5, 1)
	fx.explosion(pos, 0.7 if pts < 5 else 1.3, col)
	Fx.kick(Vector2(0, -0.4 if pts < 5 else -0.9))
	(t["node"] as Node).queue_free()
	targets.erase(t)


func _spawn_target(kind: String) -> void:
	var tex := "target"
	var r := 11.0
	var pos := Vector2(randf_range(FIELD.position.x + 20, FIELD.end.x - 20), randf_range(FIELD.position.y + 20, FIELD.end.y - 10))
	var vel := Vector2.ZERO
	var life := randf_range(5.0, 7.5)
	match kind:
		"moving":
			var left := randf() < 0.5
			pos = Vector2(-10 if left else 650, randf_range(60, 150))
			vel = Vector2(randf_range(50, 90) * (1 if left else -1), 0)
			life = 14.0
		"gold":
			tex = "target_gold"
			r = 8.5
			vel = Vector2(randf_range(-110, 110), randf_range(-60, 60))
			life = 4.0 if not sudden else 6.0
		"penalty":
			tex = "target_king"
			r = 12.0
			vel = Vector2(randf_range(-30, 30), 0)
			life = 7.0
	# keep targets from overlapping
	for t in targets:
		if (t["pos"] as Vector2).distance_to(pos) < 30.0 and kind != "moving":
			pos.x = fmod(pos.x + 120.0, FIELD.size.x) + FIELD.position.x
	var s := Art.sprite(tex)
	s.position = pos
	s.z_index = 5
	s.scale = Vector2(0.2, 0.2)
	world.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	targets.append({"node": s, "kind": kind, "pos": pos, "vel": vel, "r": r, "life": life, "phase": randf() * TAU})
	if kind == "gold":
		Sound.play("crown", -6.0)


func _update_targets(delta: float) -> void:
	var i := 0
	while i < targets.size():
		var t: Dictionary = targets[i]
		t["life"] = float(t["life"]) - delta
		t["phase"] = float(t["phase"]) + delta
		var p: Vector2 = t["pos"]
		var v: Vector2 = t["vel"]
		if t["kind"] == "gold":
			v = v.rotated(sin(float(t["phase"]) * 3.0) * delta * 2.0)
			if p.x < FIELD.position.x or p.x > FIELD.end.x:
				v.x = -v.x
			if p.y < FIELD.position.y or p.y > FIELD.end.y - 20:
				v.y = -v.y
			if randf() < 0.2:
				fx.burst(p, 1, [UiTheme.GOLD, Color.WHITE], 5, 20, 0.0, 0.4, 1)
		elif t["kind"] == "standard":
			p.y += sin(float(t["phase"]) * 2.0) * 4.0 * delta
		t["vel"] = v
		p += v * delta
		t["pos"] = p
		var n: Sprite2D = t["node"]
		n.position = p.round()
		var gone: bool = float(t["life"]) <= 0.0 or (t["kind"] == "moving" and (p.x < -30 or p.x > 670))
		if float(t["life"]) < 1.0 and t["kind"] != "moving":
			n.visible = fmod(float(t["life"]), 0.2) < 0.13
		if gone:
			n.queue_free()
			targets.remove_at(i)
			continue
		i += 1


func _draw_guides() -> void:
	if state != "play":
		return
	for slot in archers:
		if not can_shoot(slot):
			continue
		var a: Dictionary = archers[slot]
		var col: Color = Game.player(slot).ui_color()
		col.a = 0.75
		var ang := deg_to_rad(float(a["angle"]))
		var p: Vector2 = (a["pos"] as Vector2) + Vector2.from_angle(ang) * 10.0
		var v := Vector2.from_angle(ang) * ARROW_SPEED
		for k in 9:
			var dt := 0.025
			for s in 2:
				v.y += ARROW_GRAVITY * dt
				p += v * dt
			guide.draw_rect(Rect2(p.round(), Vector2(1, 1)), col)


func on_time_up() -> void:
	var r := Scoring.rank_by_value(scores, true)
	if not sudden and (r[0] as Array).size() > 1:
		sudden = true
		sudden_slots = (r[0] as Array).duplicate()
		time_left = 10.0
		for t in targets:
			(t["node"] as Node).queue_free()
		targets.clear()
		hud.announce("SUDDEN DEATH!", Color(1, 0.4, 0.3), "TIED ARCHERS ONLY - GOLDEN TARGETS!", 1.2)
		Sound.play("fanfare_short")
		return
	var wpos := Vector2(-1, -1)
	if (r[0] as Array).size() == 1:
		wpos = (archers[r[0][0]]["pos"] as Vector2)
	for s in scores:
		Game.add_stat(s, "score", int(scores[s]))
	end_round(r, "", wpos)


func force_end() -> void:
	sudden = true
	on_time_up()
