class_name CastleClash
extends PlatformArena
## CASTLE CLASH - knock rivals off the crumbling bridge into the moat.
## Damage % increases knockback; the bridge crumbles from the ends inward; cannonballs
## start falling as the round goes on. 2 lives. Last knight standing wins.

const SEG_W := 80.0
const BRIDGE_Y := 250.0
const CRUMBLE_ORDER := [0, 5, 1, 4]
const CRUMBLE_START := 18.0
const CRUMBLE_EVERY := 11.0

var segments: Array = []       # {body, x, alive, shake}
var _crumbled: int = 0
var _cannon_t: float = 12.0
var _warnings: Array = []      # {x, t, node}
var _balls: Array = []         # {node, vel}


func build_arena() -> void:
	title_text = "CASTLE CLASH"
	start_line = "TO THE BRIDGE! MIND THE MOAT!"
	round_time = 90.0
	damage_mode = Knight.DamageMode.PERCENT
	start_lives = 2
	respawn_delay = 1.2
	ai_mode = "clash"
	add_background("bg_chasm")
	for i in 6:
		var x := 80.0 + i * SEG_W
		var b := ArenaBuilder.solid(world, Rect2(x, BRIDGE_Y, SEG_W, 24), "tile_stone", "tile_stone_top")
		var sup := Art.sprite("bridge_arch", 1, false)
		sup.position = Vector2(0, 24)
		sup.z_index = -1
		b.add_child(sup)
		segments.append({"body": b, "x": x, "alive": true, "shake": -1.0})
	# battlement towers at the ends of the bridge (decor) and floating platforms
	ArenaBuilder.oneway(world, Rect2(128, 188, 96, 8))
	ArenaBuilder.oneway(world, Rect2(416, 188, 96, 8))
	ArenaBuilder.oneway(world, Rect2(272, 126, 96, 8))
	for x in [96.0, 544.0]:
		var bn := Banner.new()
		bn.position = Vector2(x, 274)
		bn.w = 14
		bn.h = 26
		world.add_child(bn)
	spawn_points = [Vector2(150, 246), Vector2(490, 246), Vector2(260, 246), Vector2(380, 246)]
	kill_y = 400.0


func setup_decor() -> void:
	world.add_child(Ambience.new().setup("fireflies"))
	fx.floor_y = 400.0
	crows.add_perch(Vector2(27, 96), false)
	crows.add_perch(Vector2(613, 96), true)


func respawn_point(_k: Knight) -> Vector2:
	return Vector2(320, 100)


func safe_point(p: Vector2) -> Vector2:
	var best := Vector2(320, BRIDGE_Y)
	var bd := INF
	for s in segments:
		if s["alive"]:
			var c := Vector2(float(s["x"]) + SEG_W * 0.5, BRIDGE_Y)
			var d := absf(c.x - p.x)
			if d < bd:
				bd = d
				best = c
	return best


func is_hazard_near(p: Vector2) -> bool:
	for w in _warnings:
		if absf(float(w["x"]) - p.x) < 26.0:
			return true
	return false


func arena_tick(delta: float) -> void:
	if state != "play":
		return
	# crumbling bridge
	var due := CRUMBLE_START + _crumbled * CRUMBLE_EVERY
	if _crumbled < CRUMBLE_ORDER.size() and elapsed - 0.0 >= due + _intro_offset():
		var seg: Dictionary = segments[CRUMBLE_ORDER[_crumbled]]
		seg["shake"] = 2.0
		_crumbled += 1
		Sound.play("crumble", -4.0)
		hud.announce("THE BRIDGE CRUMBLES!", Color(1, 0.6, 0.4), "", 0.8, 16)
	for seg in segments:
		if float(seg["shake"]) > 0.0:
			seg["shake"] = float(seg["shake"]) - delta
			var b: StaticBody2D = seg["body"]
			b.position = Vector2(float(seg["x"]) + randf_range(-1, 1), BRIDGE_Y + randf_range(-1, 1)).round()
			if randf() < 0.3:
				fx.burst(Vector2(float(seg["x"]) + randf_range(0, SEG_W), BRIDGE_Y + 24), 1, [Color(0.5, 0.48, 0.6)], 0, 20, 300.0, 0.6, 2)
			if float(seg["shake"]) <= 0.0:
				_drop_segment(seg)
	# cannon fire, faster as the round goes on
	_cannon_t -= delta
	if _cannon_t <= 0.0:
		_cannon_t = maxf(1.6, 4.5 - elapsed / 25.0)
		_spawn_warning()
	var i := 0
	while i < _warnings.size():
		var w: Dictionary = _warnings[i]
		w["t"] = float(w["t"]) - delta
		(w["node"] as Node2D).modulate.a = 0.5 + 0.5 * sin(elapsed * 20.0)
		if float(w["t"]) <= 0.0:
			_fire_ball(float(w["x"]))
			(w["node"] as Node).queue_free()
			_warnings.remove_at(i)
			continue
		i += 1
	var j := 0
	while j < _balls.size():
		var bd: Dictionary = _balls[j]
		var n: Sprite2D = bd["node"]
		n.position += (bd["vel"] as Vector2) * delta
		n.rotation += 8.0 * delta
		var g := ground_below(n.position + Vector2(0, -6), 12.0)
		var hit_knight := false
		for k in knights:
			var kn: Knight = k
			if kn.is_alive() and kn.hurt_box().grow(4).has_point(n.position):
				hit_knight = true
		if hit_knight or (g != INF and n.position.y + 5 >= g) or n.position.y > 420.0:
			_explode(n.position)
			n.queue_free()
			_balls.remove_at(j)
			continue
		j += 1


func _intro_offset() -> float:
	return 3.0  # elapsed includes the intro countdown


func _drop_segment(seg: Dictionary) -> void:
	seg["alive"] = false
	var b: StaticBody2D = seg["body"]
	b.collision_layer = 0
	var t := create_tween()
	t.tween_property(b, "position:y", 460.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(b, "rotation", randf_range(-0.4, 0.4), 0.9)
	shake(4.0)
	Sound.play("boom", -6.0)
	crows.scare(Vector2(float(seg["x"]), BRIDGE_Y))
	for k in knights:
		var kn: Knight = k
		if kn.is_alive() and absf(kn.global_position.x - (float(seg["x"]) + SEG_W * 0.5)) < SEG_W * 0.5 + 6.0:
			kn.velocity.y = -60.0


func _spawn_warning() -> void:
	var alive_k := alive_knights().filter(func(k): return (k as Knight).is_alive())
	var x := randf_range(100, 540)
	if not alive_k.is_empty() and randf() < 0.75:
		x = clampf((alive_k[randi() % alive_k.size()] as Knight).global_position.x + randf_range(-40, 40), 40, 600)
	var mark := Node2D.new()
	mark.position = Vector2(x, 0)
	mark.z_index = 40
	mark.draw.connect(func():
		mark.draw_rect(Rect2(-6, 30, 12, 2), Color(1, 0.3, 0.2))
		mark.draw_rect(Rect2(-1, 26, 2, 10), Color(1, 0.3, 0.2))
		mark.draw_string(UiTheme.font, Vector2(-3, 24), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.4, 0.3)))
	world.add_child(mark)
	_warnings.append({"x": x, "t": 1.1, "node": mark})
	Sound.play("count", -10.0, 0.0, 0.6)


func _fire_ball(x: float) -> void:
	var s := Art.sprite("cannonball")
	s.position = Vector2(x, -10)
	s.z_index = 30
	world.add_child(s)
	_balls.append({"node": s, "vel": Vector2(0, 420)})


func _explode(p: Vector2) -> void:
	Sound.play("boom")
	shake(5.0)
	fx.burst(p, 26, [Color(1, 0.7, 0.2), Color(1, 0.4, 0.1), Color(0.3, 0.28, 0.3)], 40, 180, 200.0, 0.6, 2)
	fx.explosion(p, 1.6, Color(1, 0.55, 0.2))
	fx.smoke(p, 6, Color(0.35, 0.32, 0.38, 0.8), 9.0)
	Fx.kick(Vector2(0, 1.4))
	fx.dust(p, 10)
	for k in knights:
		var kn: Knight = k
		if not kn.is_alive():
			continue
		var d := kn.global_position + Vector2(0, -10) - p
		if d.length() < 30.0:
			var dir := signf(d.x) if absf(d.x) > 1.0 else (1.0 if randf() < 0.5 else -1.0)
			kn.hazard_hit(Vector2(dir * (160.0 + kn.percent * 2.2), -260.0 - kn.percent))
			fx.text(kn.global_position + Vector2(0, -40), "KABOOM!", kn.info.ui_color())


func check_end() -> void:
	var standing := standing_slots()
	if standing.size() <= 1:
		var wpos := Vector2(-1, -1)
		if standing.size() == 1:
			wpos = (by_slot[standing[0]] as Knight).global_position + Vector2(0, -20)
		end_round(elimination_rankings(), "", wpos)


func on_time_up() -> void:
	var vals := {}
	for s in standing_slots():
		var k: Knight = by_slot[s]
		vals[s] = k.lives * 1000 - int(k.percent)
	var rankings := Scoring.rank_by_value(vals, true)
	for i in range(eliminated_groups.size() - 1, -1, -1):
		rankings.append(eliminated_groups[i])
	end_round(rankings, "TIME!")


func force_end() -> void:
	on_time_up()
